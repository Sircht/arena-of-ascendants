extends Node
# Cliente da conta online (Supabase): cadastro, login, nome único, perfil,
# progresso, inventário e ranking público.
#
# COMO FUNCIONA, em português claro:
# - Login e senha são do Supabase Auth (o jogo nunca guarda a senha).
# - O nome do herói fica na tabela "perfis" com índice único sem diferenciar
#   maiúsculas: o BANCO recusa nome repetido, mesmo se dois jogadores tentarem
#   ao mesmo tempo. É isso que garante nome único de verdade.
# - Perfil e progresso ficam na mesma linha de "perfis", protegidos por RLS:
#   cada jogador só lê e só escreve a própria linha (ver supabase/schema.sql).
# - Depois de salvar, o cliente espelha o mesmo progresso nas tabelas
#   "progresso", "inventario" (owned/equip/gold) e "ranking" (xp/vitórias/
#   partidas/abates). O ranking público lê a view "ranking_publico", que só
#   expõe nome e números. Espelho que falha não derruba login nem progresso:
#   avisa no log e tenta de novo no próximo salvamento.
# - Configuração em data/supabase.json (URL + chave publishable, que é pública).
#   NUNCA coloque chave service_role/secret no jogo: ela ignora o RLS.
# - Conta local apenas com o online desligado explicitamente (ambiente de desenvolvimento).
#   Em produção exige Auth e carrega o perfil remoto; o PC é cache/fila, não outra conta.
#
# Todas as funções devolvem Dictionary: {"ok": bool, "erro": código, "modo":
# "online"|"offline", "nome": nome do herói, "perfil": {...}, "aviso": código}.
# Os códigos de erro viram texto na tela (data/textos_login.json -> "erros").

signal estado_mudou(modo: String)

const ARQ_CONFIG := "res://data/supabase.json"
const ARQ_FILA := "user://supabase_pendente.cfg"
const ARQ_SESSAO := "user://sessao_online.cfg"   # só com "Lembrar de mim": renova o login sem a senha

var config := {}
var contas_locais = null          # nucleo/accounts.gd (fallback offline e espelho local)
var transporte: Callable          # teste injeta um transporte falso aqui
var modo := "offline"             # online | offline
# Estáticos: a partida 3D troca de cena e recria este cliente; a conta online continua aberta.
static var senha_recusada := false   # o servidor recusou a senha e a entrada valeu so neste PC (aba Admin)
static var sessao := {}           # {access_token, refresh_token, user_id, email}
static var _geracao := 0           # invalida respostas de uma sessão anterior
var _renovando := false
var _retomando := false
static var perfil := {}           # linha da tabela perfis da conta logada
var fila_path := ARQ_FILA
var sessao_path := ARQ_SESSAO


func _init(contas = null, config_extra: Dictionary = {}) -> void:
	contas_locais = contas
	config = _ler_config()
	config.merge(config_extra, true)
	if logado_online():
		modo = "online"


static func _ler_config() -> Dictionary:
	var base := {"ligado": true, "url": "", "chave_publica": "", "timeout_s": 8,
		"fallback_offline": false, "url_recuperacao": "", "tabela_perfis": "perfis", "tabela_progresso": "progresso",
		"tabela_inventario": "inventario", "tabela_ranking": "ranking", "view_ranking": "ranking_publico",
		"nomes_reservados": ["admin", "administrador", "moderador", "gm", "sistema", "bot", "voce", "you"],
		"nome_min": 3, "nome_max": 16, "senha_min": 6, "senha_max": 32}
	var j := JSON.new()
	if FileAccess.file_exists(ARQ_CONFIG) and j.parse(FileAccess.get_file_as_string(ARQ_CONFIG)) == OK and j.data is Dictionary:
		base.merge(j.data, true)
	return base


# Ligado de verdade? URL https + chave pública presente. Chave secreta é recusada:
# se alguém colar service_role aqui por engano, o cliente não usa e avisa no log.
func configurado() -> bool:
	if not bool(config.get("ligado", false)):
		return false
	var url := str(config.get("url", "")).strip_edges()
	var chave := str(config.get("chave_publica", "")).strip_edges()
	if not url.begins_with("https://") or chave == "":
		return false
	if chave.begins_with("sb_secret_") or _jwt_papel(chave) == "service_role":
		push_warning("supabase: chave secreta recusada. Use a chave publishable/anon em data/supabase.json.")
		return false
	return true


# papel dentro de um JWT antigo do Supabase (anon ou service_role), sem validar assinatura
static func _jwt_papel(token: String) -> String:
	var partes := token.split(".")
	if partes.size() != 3:
		return ""
	var cru := partes[1].replace("-", "+").replace("_", "/")
	while cru.length() % 4 != 0:
		cru += "="
	var dados := Marshalls.base64_to_raw(cru)
	if dados.is_empty():
		return ""
	var j := JSON.new()
	if j.parse(dados.get_string_from_utf8()) == OK and j.data is Dictionary:
		return str(j.data.get("role", ""))
	return ""


func _url_base() -> String:
	return str(config.get("url", "")).strip_edges().trim_suffix("/")


func _tabela() -> String:
	return str(config.get("tabela_perfis", "perfis"))


func _fallback() -> bool:
	return bool(config.get("fallback_offline", true)) and contas_locais != null


# ---------------------------------------------------------------- validação (mesma regra da tela e do banco)
func validar_nome(n: String) -> String:
	n = n.strip_edges()
	var re := RegEx.new()
	re.compile("^[\\p{L}0-9_\\-]{%d,%d}$" % [int(config.get("nome_min", 3)), int(config.get("nome_max", 16))])
	if re.search(n) == null:
		return "nome_invalido"
	if n.to_lower() in config.get("nomes_reservados", []):
		return "nome_reservado"
	return ""


func validar_email(e: String) -> String:
	e = e.strip_edges()
	if e == "":
		return "preencha_email"
	var re := RegEx.new()
	re.compile("^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9\\-]+(\\.[A-Za-z0-9\\-]+)*\\.[A-Za-z]{2,}$")
	return "" if e.length() <= 80 and re.search(e) != null else "email_invalido"


func validar_senha(p: String, p2: String = "") -> String:
	if p.length() < int(config.get("senha_min", 6)):
		return "senha_curta"
	if p.length() > int(config.get("senha_max", 72)):
		return "senha_longa"
	if p2 != "" and p != p2:
		return "senhas_diferentes"
	return ""


static func _resultado(ok: bool, erro: String, modo_: String, nome: String = "", perfil_: Dictionary = {}, aviso: String = "", sem_email: bool = false) -> Dictionary:
	return {"ok": ok, "erro": erro, "modo": modo_, "nome": nome, "perfil": perfil_, "aviso": aviso, "sem_email": sem_email}


# ---------------------------------------------------------------- transporte HTTP
# Devolve {"codigo": HTTP (0 = sem rede), "dados": Variant}. O teste troca o transporte.
# O login do Supabase vence em uma hora: pedido da conta recusado com 401 renova e tenta uma vez.
func _requisicao(metodo: String, caminho: String, corpo: Dictionary = {}, autenticado := false, preferencia := "return=representation") -> Dictionary:
	var geracao := _geracao
	var token := str(sessao.get("access_token", ""))
	if autenticado and not logado_online():
		return {"codigo": 401, "dados": {}}
	var r := await _enviar(metodo, caminho, corpo, autenticado, preferencia)
	if autenticado and geracao != _geracao:
		return {"codigo": 401, "dados": {}}
	if autenticado and int(r["codigo"]) == 401:
		if await _renovar_sessao(token) and geracao == _geracao:
			r = await _enviar(metodo, caminho, corpo, autenticado, preferencia)
		if geracao != _geracao:
			return {"codigo": 401, "dados": {}}
	if autenticado and int(r["codigo"]) == 0:
		_mudar_modo("offline")
	elif autenticado and int(r["codigo"]) >= 200 and int(r["codigo"]) < 300:
		_mudar_modo("online")
	return r


func _enviar(metodo: String, caminho: String, corpo: Dictionary, autenticado: bool, preferencia: String) -> Dictionary:
	if transporte.is_valid():
		return await transporte.call(metodo, caminho, corpo, autenticado)
	var http := HTTPRequest.new()
	http.timeout = float(config.get("timeout_s", 8))
	add_child(http)
	var chave := str(config.get("chave_publica", "")).strip_edges()
	var token := str(sessao.get("access_token", "")) if autenticado else chave
	var cabecalhos := PackedStringArray([
		"apikey: " + chave,
		"Content-Type: application/json",
		"Prefer: " + preferencia,
	])
	# Chave publishable não é JWT; o gateway a recebe no apikey.
	if autenticado or not chave.begins_with("sb_publishable_"):
		cabecalhos.append("Authorization: Bearer " + token)
	var metodos := {"GET": HTTPClient.METHOD_GET, "POST": HTTPClient.METHOD_POST,
		"PATCH": HTTPClient.METHOD_PATCH, "DELETE": HTTPClient.METHOD_DELETE}
	var texto := "" if corpo.is_empty() else JSON.stringify(corpo)
	var erro := http.request(_url_base() + caminho, cabecalhos, metodos.get(metodo, HTTPClient.METHOD_GET), texto)
	if erro != OK:
		http.queue_free()
		return {"codigo": 0, "dados": {}}
	var resp: Array = await http.request_completed
	http.queue_free()
	var codigo := int(resp[1])
	var corpo_txt := (resp[3] as PackedByteArray).get_string_from_utf8()
	var dados: Variant = {}
	if corpo_txt.strip_edges() != "":
		var j := JSON.new()
		dados = j.data if j.parse(corpo_txt) == OK else {"mensagem": corpo_txt}
	return {"codigo": codigo, "dados": dados}


# Traduz a resposta do Supabase para o código de erro que a tela já conhece.
static func codigo_de_erro(codigo_http: int, dados: Variant) -> String:
	if codigo_http == 0:
		return "sem_conexao"
	var texto := ""
	var cod := ""
	if dados is Dictionary:
		texto = str(dados.get("msg", dados.get("message", dados.get("error_description", dados.get("mensagem", ""))))).to_lower()
		cod = str(dados.get("code", ""))
	if cod == "23505" or codigo_http == 409:
		return "nome_em_uso" if "nome" in texto or "perfis" in texto else "email_em_uso"
	if "already registered" in texto or "already been registered" in texto or "user_already_exists" in cod:
		return "email_em_uso"
	if "invalid login" in texto or "invalid_credentials" in cod:
		return "senha_incorreta"
	if "email not confirmed" in texto:
		return "confirme_email"
	if "password" in texto and ("weak" in texto or "short" in texto or "least" in texto):
		return "senha_curta"
	if codigo_http == 429:
		return "muitas_tentativas"
	if codigo_http >= 500:
		return "servidor_indisponivel"
	return "erro_servidor"


func _guardar_sessao(dados: Dictionary) -> void:
	var usuario: Dictionary = dados.get("user", {}) if dados.get("user", {}) is Dictionary else {}
	sessao = {
		"access_token": str(dados.get("access_token", "")),
		"refresh_token": str(dados.get("refresh_token", "")),
		"user_id": str(usuario.get("id", dados.get("id", ""))),
		"email": str(usuario.get("email", dados.get("email", ""))),
		"nome_pendente": str(usuario.get("user_metadata", {}).get("nome", "")) if usuario.get("user_metadata", {}) is Dictionary else "",
	}


func logado_online() -> bool:
	return configurado() and str(sessao.get("access_token", "")) != "" and str(sessao.get("user_id", "")) != ""


# ---------------------------------------------------------------- nome único
# Pergunta ao banco (função nome_disponivel do schema). Offline, olha só este PC
# e avisa que a garantia de verdade só vem quando sincronizar.
func nome_disponivel(n: String) -> Dictionary:
	var e := validar_nome(n)
	if e != "":
		return _resultado(false, e, modo, n.strip_edges())
	if not configurado():
		if bool(config.get("ligado", true)):
			return _resultado(false, "servidor_indisponivel", "offline", n.strip_edges())
		var livre_local: bool = contas_locais == null or not contas_locais.exists(n)
		return _resultado(livre_local, "" if livre_local else "nome_em_uso", "offline", n.strip_edges(), {}, "nome_pendente")
	var r := await _requisicao("POST", "/rest/v1/rpc/nome_disponivel", {"p_nome": n.strip_edges()})
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		return _resultado(false, codigo_de_erro(int(r["codigo"]), r["dados"]), "online", n.strip_edges())
	var livre := bool(r["dados"]) if r["dados"] is bool else false
	return _resultado(livre, "" if livre else "nome_em_uso", "online", n.strip_edges())


# ---------------------------------------------------------------- cadastro e login
func cadastrar(email: String, nome: String, senha: String, senha2: String) -> Dictionary:
	email = email.strip_edges().to_lower()
	nome = nome.strip_edges()
	for e in [validar_email(email), validar_nome(nome), validar_senha(senha, senha2)]:
		if e != "":
			return _resultado(false, e, modo, nome)
	# Permite ativar a mesma conta local, por escolha explícita em Criar conta.
	# Nunca troca e-mail/nome nem cria outra identidade para um cadastro local.
	if contas_locais != null:
		var dono: String = contas_locais.name_by_email(email)
		var existe: bool = contas_locais.exists(nome)
		if dono != "" and dono.to_lower() != nome.to_lower():
			return _resultado(false, "email_em_uso", modo, nome)
		if existe:
			if not configurado() or dono == "" or str(contas_locais.email_of(nome)).to_lower() != email:
				return _resultado(false, "nome_em_uso", modo, nome)
			var local: Dictionary = contas_locais.login_ident(email, senha)
			if local.get("erro", "") != "":
				return _resultado(false, str(local["erro"]), modo, nome)
	if not configurado():
		if bool(config.get("ligado", true)):
			return _resultado(false, "servidor_indisponivel", "offline", nome)
		return _cadastrar_local(email, nome, senha, senha2, "nome_pendente")
	var disp := await nome_disponivel(nome)
	if not disp["ok"]:
		return disp
	_limpar_sessao()
	esquecer_sessao()
	var r := await _requisicao("POST", "/auth/v1/signup",
		{"email": email, "password": senha, "data": {"nome": nome}})
	if int(r["codigo"]) == 0:
		return _resultado(false, "sem_conexao", "offline", nome)
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		return _resultado(false, codigo_de_erro(int(r["codigo"]), r["dados"]), "online", nome)
	_guardar_sessao(r["dados"] if r["dados"] is Dictionary else {})
	_espelhar_local(email, nome, senha)
	if not logado_online():
		# Projeto com confirmação de e-mail ligada: a conta existe, falta confirmar.
		# O nome fica guardado nos metadados e o perfil nasce no primeiro login.
		_mudar_modo("online")
		return _resultado(true, "", "online", nome, {}, "confirme_email")
	var p := await _garantir_perfil(nome)
	if not p["ok"]:
		_limpar_sessao()
		return p
	_espelhar_progresso_local()
	_mudar_modo("online")
	return _resultado(true, "", "online", nome, perfil)


func entrar(email: String, senha: String) -> Dictionary:
	senha_recusada = false
	_limpar_sessao()
	esquecer_sessao()
	email = email.strip_edges()
	if email == "":
		return _resultado(false, "preencha_email", modo)
	if senha == "":
		return _resultado(false, "digite_senha", modo)
	if not configurado():
		if bool(config.get("ligado", true)):
			return _resultado(false, "servidor_indisponivel", "offline")
		return _entrar_local(email, senha)
	if not ("@" in email):
		# Nome de conta espelhada: autentica com o e-mail vinculado, não com o hash local.
		var vinculado: String = contas_locais.email_of(email) if contas_locais != null else ""
		if vinculado == "":
			return _resultado(false, "email_invalido", "offline")
		email = vinculado
	var e := validar_email(email)
	if e != "":
		return _resultado(false, e, "online")
	var geracao := _geracao
	var r := await _requisicao("POST", "/auth/v1/token?grant_type=password",
		{"email": email.to_lower(), "password": senha})
	if geracao != _geracao:
		return _resultado(false, "erro_servidor", "offline")
	if int(r["codigo"]) == 0:
		return _resultado(false, "sem_conexao", "offline")
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		return _resultado(false, codigo_de_erro(int(r["codigo"]), r["dados"]), "offline")
	_guardar_sessao(r["dados"] if r["dados"] is Dictionary else {})
	if not logado_online():
		_limpar_sessao()
		return _resultado(false, "erro_servidor", "offline")
	var p := await carregar_perfil()
	if not p["ok"] and p["erro"] == "perfil_sem_nome":
		var pendente := str(sessao.get("nome_pendente", ""))
		if pendente != "":
			p = await _garantir_perfil(pendente)
	if geracao != _geracao:
		return _resultado(false, "erro_servidor", "offline")
	if not p["ok"]:
		_limpar_sessao()
		return p
	var nome := str(perfil.get("nome", ""))
	_espelhar_local(email.to_lower(), nome, senha)
	_acertar_progresso()
	_mudar_modo("online")
	await sincronizar_pendente()
	if perfil.get("progresso", {}) is Dictionary and not perfil.get("progresso", {}).is_empty():
		await _espelhar_tabelas(perfil["progresso"])
	if geracao != _geracao or not logado_online():
		return _resultado(false, "erro_servidor", "offline")
	return _resultado(true, "", "online", nome, perfil)


func sair() -> void:
	esquecer_sessao()
	if logado_online():
		# sem esperar a resposta: quem entrar logo depois não pode perder a sessão nova.
		# scope=local: sair aqui não derruba a conta em outro computador.
		_enviar("POST", "/auth/v1/logout?scope=local", {}, true, "return=minimal")
	_limpar_sessao()


func _limpar_sessao() -> void:
	_geracao += 1
	sessao = {}
	perfil = {}
	_mudar_modo("offline")


# ---------------------------------------------------------------- lembrar de mim (conta online)
# A senha nunca é guardada: fica só o código de renovação do Supabase, cifrado para este computador.
func lembrar_sessao(nome: String) -> void:
	if not logado_online() or str(sessao.get("refresh_token", "")) == "":
		return
	var cf := ConfigFile.new()
	cf.set_value("sessao", "nome", nome)
	cf.set_value("sessao", "refresh_token", str(sessao["refresh_token"]))
	if cf.save_encrypted_pass(sessao_path, _cifra()) != OK:
		push_warning("supabase: não foi possível guardar a sessão online neste PC")


func esquecer_sessao() -> void:
	if FileAccess.file_exists(sessao_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(sessao_path))


func tem_sessao_lembrada(nome: String) -> bool:
	return str(_sessao_lembrada().get("nome", "")).to_lower() == nome.to_lower() and nome != ""


func _sessao_lembrada() -> Dictionary:
	var cf := ConfigFile.new()
	if not FileAccess.file_exists(sessao_path) or cf.load_encrypted_pass(sessao_path, _cifra()) != OK:
		return {}
	return {"nome": str(cf.get_value("sessao", "nome", "")), "refresh_token": str(cf.get_value("sessao", "refresh_token", ""))}


static func _cifra() -> String:
	return "arena-of-ascendants-" + OS.get_unique_id()


## Chamado quando a conta entra no hub (main.gd, entrar_conta). Guarda a sessão se "Lembrar de mim"
## está marcado; se entrou sem senha, reabre a conta online. true = reabriu agora (recarregar o perfil).
func ao_entrar_conta(nome: String) -> bool:
	var lembrada: bool = contas_locais != null and str(contas_locais.remembered_user()).to_lower() == nome.to_lower()
	if not lembrada:
		esquecer_sessao()
		return false
	if logado_online() and str(perfil.get("nome", "")).to_lower() == nome.to_lower():
		lembrar_sessao(nome)
		return false
	return await retomar_sessao(nome)


## Entrada sem senha ("Lembrar de mim" ou automática): reabre a conta online. false = segue só neste PC.
func retomar_sessao(nome: String) -> bool:
	return await _retomar_sessao_motivo(nome) == ""


## Tenta deixar a conta online pronta para um pedido que exige login (resgate de código, correio).
## Não precisa de servidor dedicado: a sessão é do Supabase Auth, retomada pelo código de renovação
## guardado com "Lembrar de mim". Devolve {ok, motivo} com o motivo real quando não dá:
## sem_sessao_salva (entrou só neste PC), sessao_vencida, conta_diferente, rede, indisponivel ou erro.
func tentar_sessao_online(nome: String) -> Dictionary:
	if _retomando:
		var retomada := await _retomar_sessao_motivo(nome)
		return {"ok": retomada == "", "motivo": retomada}
	if logado_online():
		var dono := str(perfil.get("nome", ""))
		if dono != "" and dono.to_lower() == nome.to_lower():
			return {"ok": true, "motivo": ""}
		return {"ok": false, "motivo": "conta_diferente"}
	if not configurado():
		return {"ok": false, "motivo": "indisponivel"}
	var salva := str(_sessao_lembrada().get("nome", ""))
	if salva != "" and salva.to_lower() != nome.to_lower():
		return {"ok": false, "motivo": "conta_diferente"}
	if nome == "" or not tem_sessao_lembrada(nome):
		return {"ok": false, "motivo": "sem_sessao_salva"}
	var motivo := await _retomar_sessao_motivo(nome)
	return {"ok": motivo == "", "motivo": motivo}


func _retomar_sessao_motivo(nome: String) -> String:
	var geracao := _geracao
	while _retomando:
		await get_tree().process_frame
		if geracao != _geracao:
			return "conta_diferente"
	if logado_online():
		return "" if str(perfil.get("nome", "")).to_lower() == nome.to_lower() else "conta_diferente"
	_retomando = true
	var motivo := await _retomar_sessao_impl(nome)
	_retomando = false
	return motivo


func _retomar_sessao_impl(nome: String) -> String:
	if not configurado():
		return "indisponivel"
	if not tem_sessao_lembrada(nome):
		return "sem_sessao_salva"
	var salva := _sessao_lembrada()
	var geracao := _geracao
	var r := await _requisicao("POST", "/auth/v1/token?grant_type=refresh_token", {"refresh_token": salva["refresh_token"]})
	var http := int(r["codigo"])
	if geracao != _geracao or _sessao_lembrada() != salva or logado_online():
		return "conta_diferente"            # saiu ou trocou de conta enquanto esperava
	if http == 0:
		return "rede"
	if http in [400, 401, 403]:
		esquecer_sessao()   # vencida ou cancelada: só a senha abre de novo
		return "sessao_vencida"
	if http != 200 or not r["dados"] is Dictionary:
		return "erro"
	_guardar_sessao(r["dados"])
	if not logado_online() or str(sessao.get("refresh_token", "")) == "":
		_limpar_sessao()
		return "erro"
	lembrar_sessao(nome)    # o Supabase troca o código a cada uso
	var p := await carregar_perfil()
	if not logado_online():
		return "conta_diferente"            # saiu da conta enquanto esperava
	if not p["ok"]:
		_limpar_sessao()
		return "rede" if str(p.get("erro", "")) == "sem_conexao" else "erro"
	if str(p["nome"]).to_lower() != nome.to_lower():
		esquecer_sessao()
		_limpar_sessao()
		return "conta_diferente"
	_acertar_progresso()
	_mudar_modo("online")
	await sincronizar_pendente()
	return "" if geracao == _geracao and logado_online() else "conta_diferente"


# Esqueci a senha online: o Supabase manda o e-mail de redefinição.
# (A troca de senha acontece na página oficial que o link do e-mail abre.)
func recuperar_senha(email: String) -> Dictionary:
	var e := validar_email(email)
	if e != "":
		return _resultado(false, e, modo)
	if not configurado():
		return _resultado(false, "sem_conexao", "offline")
	# redirect_to: sem ele o Supabase usa a Site URL do projeto (localhost no
	# padrão) e o link do e-mail abre página morta. A página oficial recebe a
	# sessão de recuperação e troca a senha. Precisa estar liberada no painel
	# do Supabase, Authentication, URL Configuration, Redirect URLs.
	var caminho := "/auth/v1/recover"
	var destino := str(config.get("url_recuperacao", "")).strip_edges()
	if destino.begins_with("https://"):
		caminho += "?redirect_to=" + destino.uri_encode()
	var r := await _requisicao("POST", caminho, {"email": email.strip_edges().to_lower()})
	if int(r["codigo"]) >= 200 and int(r["codigo"]) < 300:
		return _resultado(true, "", "online", "", {}, "email_recuperacao")
	return _resultado(false, codigo_de_erro(int(r["codigo"]), r["dados"]), "online")


# Escolhe o nome depois (conta confirmada por e-mail sem perfil ainda).
func definir_nome(nome: String) -> Dictionary:
	if not logado_online():
		return _resultado(false, "sem_conexao", modo, nome.strip_edges())
	var e := validar_nome(nome)
	if e != "":
		return _resultado(false, e, "online", nome.strip_edges())
	return await _garantir_perfil(nome.strip_edges())


# ---------------------------------------------------------------- perfil e progresso
func carregar_perfil() -> Dictionary:
	if not logado_online():
		return _resultado(false, "sem_conexao", modo)
	var caminho := "/rest/v1/%s?select=*&id=eq.%s" % [_tabela(), str(sessao["user_id"]).uri_encode()]
	var r := await _requisicao("GET", caminho, {}, true, "")
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		return _resultado(false, codigo_de_erro(int(r["codigo"]), r["dados"]), "online")
	var linhas: Array = r["dados"] if r["dados"] is Array else []
	if linhas.is_empty():
		return _resultado(false, "perfil_sem_nome", "online")
	var linha: Dictionary = linhas[0] if linhas[0] is Dictionary else {}
	if str(linha.get("nome", "")) == "":
		return _resultado(false, "perfil_sem_nome", "online")
	if str(linha.get("id", sessao.get("user_id", ""))) != str(sessao.get("user_id", "")):
		return _resultado(false, "erro_servidor", "offline")
	perfil = linha
	return _resultado(true, "", "online", str(perfil.get("nome", "")), perfil)


# Cria a linha do perfil se ainda não existe. O índice único do banco é quem
# decide corrida de nome: quem perder recebe nome_em_uso, sem duplicar.
func _garantir_perfil(nome: String) -> Dictionary:
	var atual := await carregar_perfil()
	if atual["ok"]:
		return atual
	if atual["erro"] != "perfil_sem_nome":
		return atual
	var progresso_inicial := {}
	var corpo := {"id": str(sessao["user_id"]), "nome": nome,
		"titulo": "", "progresso": progresso_inicial}
	var r := await _requisicao("POST", "/rest/v1/" + _tabela(), corpo, true)
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		return _resultado(false, codigo_de_erro(int(r["codigo"]), r["dados"]), "online", nome)
	var linhas: Array = r["dados"] if r["dados"] is Array else []
	perfil = linhas[0] if not linhas.is_empty() and linhas[0] is Dictionary else corpo
	await _espelhar_tabelas(progresso_inicial)
	return _resultado(true, "", "online", nome, perfil)


# Salva o progresso: primeiro no PC (nunca perde), depois tenta subir.
# Sem rede, fica na fila e sincronizar_pendente() manda quando voltar.
func salvar_progresso(progresso: Dictionary, titulo: String = "") -> Dictionary:
	var nome := str(perfil.get("nome", ""))
	if bool(config.get("ligado", true)) and (nome == "" or not logado_online()):
		return _resultado(false, "sem_conexao", "offline")
	if nome == "" and contas_locais != null:
		nome = str(contas_locais.last_user)   # jogando sem a conta online: a fila guarda de quem é
	if contas_locais != null and nome != "" and contas_locais.exists(nome):
		contas_locais.save_profile(nome, progresso)
		if titulo != "":
			contas_locais.set_title(nome, titulo)
	_guardar_pendente(nome, progresso, titulo)
	if not logado_online():
		return _resultado(true, "", "offline", nome, perfil, "progresso_pendente")
	return await sincronizar_pendente()


func sincronizar_pendente() -> Dictionary:
	var pendente := _ler_pendente()
	if pendente.is_empty():
		return _resultado(true, "", modo, str(perfil.get("nome", "")), perfil)
	if not logado_online():
		return _resultado(true, "", "offline", str(pendente.get("nome", "")), perfil, "progresso_pendente")
	if perfil.is_empty():
		var p := await carregar_perfil()
		if not p["ok"]:
			return _resultado(true, "", "offline", str(pendente.get("nome", "")), perfil, "progresso_pendente")
	if not _fila_e_minha(pendente):
		return _resultado(true, "", modo, str(perfil.get("nome", "")), perfil)   # nunca sobe o progresso de outra conta
	var versao := int(perfil.get("versao", 1))
	if str(pendente.get("user_id", "")) != str(sessao.get("user_id", "")) or int(pendente.get("base_versao", -1)) != versao:
		# Não substitui a conta online por um cache antigo, inclusive após resgate de skin.
		_arquivar_pendente()
		_espelhar_progresso_local()
		return _resultado(false, "progresso_conflito", "online", str(perfil.get("nome", "")), perfil)
	var corpo := {"progresso": pendente.get("progresso", {}), "versao": versao + 1}
	if str(pendente.get("titulo", "")) != "":
		corpo["titulo"] = str(pendente["titulo"])
	var caminho := "/rest/v1/%s?id=eq.%s&versao=eq.%d" % [_tabela(), str(sessao["user_id"]).uri_encode(), versao]
	var r := await _requisicao("PATCH", caminho, corpo, true)
	if int(r["codigo"]) == 0:
		_mudar_modo("offline")
		return _resultado(true, "", "offline", str(perfil.get("nome", "")), perfil, "progresso_pendente")
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		return _resultado(false, codigo_de_erro(int(r["codigo"]), r["dados"]), "online", str(perfil.get("nome", "")))
	var linhas: Array = r["dados"] if r["dados"] is Array else []
	if linhas.is_empty():
		# Outra sessão salvou antes (versão mudou): recarrega e avisa, sem sobrescrever.
		await carregar_perfil()
		_arquivar_pendente()
		_espelhar_progresso_local()
		return _resultado(false, "progresso_conflito", "online", str(perfil.get("nome", "")), perfil)
	perfil = linhas[0] if linhas[0] is Dictionary else perfil
	_espelhar_progresso_local()
	await _espelhar_tabelas(pendente.get("progresso", {}) if pendente.get("progresso", {}) is Dictionary else {})
	_apagar_pendente()
	_mudar_modo("online")
	return _resultado(true, "", "online", str(perfil.get("nome", "")), perfil)


# ---------------------------------------------------------------- progresso, inventário e ranking (espelho)
# A fonte da verdade continua sendo perfis.progresso, com controle de versão.
# Estas tabelas são o espelho consultável: progresso inteiro, inventário
# (owned/equip/gold do perfil local) e os números do ranking público.
# Falha aqui nunca derruba o salvamento principal, só avisa no log.
func _upsert(tabela: String, corpo: Dictionary) -> bool:
	var r := await _requisicao("POST", "/rest/v1/" + tabela + "?on_conflict=id", corpo, true,
		"resolution=merge-duplicates,return=minimal")
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		push_warning("supabase: espelho em " + tabela + " falhou (" + str(r["codigo"]) + "), tenta no próximo salvamento.")
		return false
	return true


func _espelhar_tabelas(progresso: Dictionary) -> void:
	if not logado_online():
		return
	var uid := str(sessao["user_id"])
	var nome := str(perfil.get("nome", ""))
	await _upsert(str(config.get("tabela_progresso", "progresso")),
		{"id": uid, "dados": progresso, "versao": int(perfil.get("versao", 1))})
	await salvar_inventario(progresso.get("owned", []) if progresso.get("owned", []) is Array else [],
		progresso.get("equip", {}) if progresso.get("equip", {}) is Dictionary else {},
		int(progresso.get("gold", 0)))
	await _upsert(str(config.get("tabela_ranking", "ranking")),
		{"id": uid, "nome": nome, "xp": int(progresso.get("xp", 0)),
		"vitorias": int(progresso.get("wins", 0)), "partidas": int(progresso.get("games", 0)),
		"abates": int(progresso.get("kills", 0))})


# Inventário sozinho, para quando a coleção mudar sem partida no meio.
func salvar_inventario(itens: Array, equipado: Dictionary, ouro: int) -> bool:
	if not logado_online():
		return false
	return await _upsert(str(config.get("tabela_inventario", "inventario")),
		{"id": str(sessao["user_id"]), "itens": itens, "equipado": equipado, "ouro": ouro})


# Ranking público: lê a view ranking_publico (nome e números, nada de e-mail
# nem progresso). Funciona deslogado, a chave publishable basta. Sem rede ou
# desligado, devolve ok=false e lista vazia, a tela mostra o ranking local.
func ler_ranking_publico(limite := 50) -> Dictionary:
	if not configurado():
		return {"ok": false, "erro": "sem_conexao", "modo": "offline", "ranking": []}
	var caminho := "/rest/v1/%s?select=nome,xp,vitorias,partidas,abates&order=xp.desc,vitorias.desc&limit=%d" % [
		str(config.get("view_ranking", "ranking_publico")), clampi(limite, 1, 200)]
	var r := await _requisicao("GET", caminho)
	if int(r["codigo"]) < 200 or int(r["codigo"]) >= 300:
		return {"ok": false, "erro": codigo_de_erro(int(r["codigo"]), r["dados"]), "modo": "online", "ranking": []}
	return {"ok": true, "erro": "", "modo": "online", "ranking": r["dados"] if r["dados"] is Array else []}


# ---------------------------------------------------------------- fallback e espelho local
func _cadastrar_local(email: String, nome: String, senha: String, senha2: String, aviso: String) -> Dictionary:
	if contas_locais == null:
		return _resultado(false, "sem_conexao", "offline", nome)
	var c: String = contas_locais.register_email(email, nome, senha, senha2)
	if c != "":
		return _resultado(false, c, "offline", nome)
	_mudar_modo("offline")
	return _resultado(true, "", "offline", nome, contas_locais.get_profile(nome), aviso)


func _entrar_local(ident: String, senha: String, aviso: String = "") -> Dictionary:
	if contas_locais == null:
		return _resultado(false, "sem_conexao", "offline")
	var r: Dictionary = contas_locais.login_ident(ident, senha)
	if str(r.get("erro", "")) != "":
		return _resultado(false, str(r["erro"]), "offline")
	_mudar_modo("offline")
	var nome := str(r.get("nome", ""))
	return _resultado(true, "", "offline", nome, contas_locais.get_profile(nome), aviso, bool(r.get("sem_email", false)))


# Espelho local da conta online: permite entrar offline depois (hash local,
# nunca a senha em texto) e mantém perfil/histórico funcionando sem rede.
func _espelhar_local(email: String, nome: String, senha: String) -> void:
	if contas_locais == null or nome == "":
		return
	if not contas_locais.exists(nome):
		contas_locais.register_email(email, nome, senha, senha)
	elif contas_locais.email_of(nome) == "":
		contas_locais.link_email(nome, email)


func _fila_e_minha(pendente: Dictionary) -> bool:
	return str(pendente.get("nome", "")).to_lower() == str(perfil.get("nome", "")).to_lower()


# Ao entrar, o perfil do servidor é a fonte de verdade. Só a fila de uma sessão
# autenticada, com a MESMA versão do servidor, pode completar uma gravação interrompida.
func _acertar_progresso() -> void:
	_espelhar_progresso_local()


func _espelhar_progresso_local() -> void:
	if contas_locais == null or perfil.is_empty():
		return
	var nome := str(perfil.get("nome", ""))
	var progresso = perfil.get("progresso", {})
	if nome != "" and contas_locais.exists(nome) and progresso is Dictionary:
		contas_locais.save_profile(nome, progresso)
	if nome != "" and contas_locais.exists(nome):
		contas_locais.set_title(nome, str(perfil.get("titulo", "")))


func _mudar_modo(novo: String) -> void:
	if modo != novo:
		modo = novo
		estado_mudou.emit(modo)


# ---------------------------------------------------------------- fila offline (sem senha, só progresso)
func _guardar_pendente(nome: String, progresso: Dictionary, titulo: String) -> void:
	var cf := ConfigFile.new()
	cf.set_value("pendente", "nome", nome)
	cf.set_value("pendente", "user_id", str(sessao.get("user_id", "")))
	cf.set_value("pendente", "base_versao", int(perfil.get("versao", -1)))
	cf.set_value("pendente", "progresso", progresso)
	cf.set_value("pendente", "titulo", titulo)
	cf.set_value("pendente", "quando", int(Time.get_unix_time_from_system()))
	cf.save(fila_path)


func _ler_pendente() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(fila_path) != OK or not cf.has_section("pendente"):
		return {}
	return {"nome": str(cf.get_value("pendente", "nome", "")),
		"user_id": str(cf.get_value("pendente", "user_id", "")),
		"base_versao": int(cf.get_value("pendente", "base_versao", -1)),
		"progresso": cf.get_value("pendente", "progresso", {}),
		"titulo": str(cf.get_value("pendente", "titulo", ""))}


func _arquivar_pendente() -> void:
	var origem := ProjectSettings.globalize_path(fila_path)
	var destino := origem + ".conflito-" + str(Time.get_unix_time_from_system()) + "-" + str(Time.get_ticks_usec())
	if DirAccess.copy_absolute(origem, destino) == OK:
		_apagar_pendente()
	else:
		push_warning("supabase: não foi possível arquivar progresso em conflito")


func _apagar_pendente() -> void:
	if FileAccess.file_exists(fila_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(fila_path))

func correio_listar() -> Dictionary:
	return await _requisicao("GET", "/rest/v1/correio?select=id,titulo,corpo,recompensas,lido,resgatado_em,expira_em,criado_em&order=criado_em.desc", {}, true, "")

func correio_resgatar(id_msg: String) -> Dictionary:
	return await _requisicao("POST", "/rest/v1/rpc/resgatar_correio", {"p_id": id_msg}, true, "")

func correio_marcar_lido(id_msg: String) -> Dictionary:
	return await _requisicao("PATCH", "/rest/v1/correio?id=eq." + id_msg.uri_encode(), {"lido": true}, true, "")


# ---------------------------------------------------------------- códigos promocionais (nucleo/codigos.gd)
func codigo_resgatar(texto: String, pedido: String) -> Dictionary:
	return await _requisicao("POST", "/rest/v1/rpc/resgatar_codigo", {"p_codigo": texto, "p_pedido": pedido}, true, "")


func codigo_entregas() -> Dictionary:
	return await _requisicao("POST", "/rest/v1/rpc/minhas_entregas_codigo", {}, true, "")


# ---------------------------------------------------------------- guild (nucleo/guild.gd)
func guild_chamar(funcao: String, corpo: Dictionary) -> Dictionary:
	return await _requisicao("POST", "/rest/v1/rpc/guild_" + funcao, corpo, true, "")


# ---------------------------------------------------------------- loja de Gold (nucleo/loja_gold.gd)
func loja_gold_ver() -> Dictionary:
	return await _requisicao("POST", "/rest/v1/rpc/loja_gold_ver", {}, true, "")


func loja_gold_comprar(conjunto: String, preco: int, pedido: String) -> Dictionary:
	return await _requisicao("POST", "/rest/v1/rpc/loja_gold_comprar", {"p_conjunto": conjunto, "p_preco": preco, "p_pedido": pedido}, true, "")


func pagamento_pedir(meio: String, pacote: String, maior: bool) -> Dictionary:
	return await _requisicao("POST", "/functions/v1/pagamento", {"meio": meio, "pacote": pacote, "maior_ou_responsavel": maior}, true, "")


## Cargo do console admin validado no servidor (Saint/admin/moderador/"").
func email_online() -> String:
	return str(sessao.get("email", "")).strip_edges().to_lower() if logado_online() else ""

func meu_cargo() -> Dictionary:
	if not configurado() or not logado_online():
		return {"ok": false, "cargo": "", "erro": "offline"}
	var r: Dictionary = await _requisicao("POST", "/rest/v1/rpc/meu_cargo", {}, true, "")
	if int(r.get("codigo", 0)) < 200 or int(r.get("codigo", 0)) >= 300:
		return {"ok": false, "cargo": "", "erro": codigo_de_erro(int(r.get("codigo", 0)), r.get("dados", {}))}
	return {"ok": true, "cargo": str(r.get("dados", "")).to_lower()}

func cargos_listar() -> Dictionary:
	var r: Dictionary = await _requisicao("POST", "/rest/v1/rpc/admin_listar_cargos", {}, true, "")
	if int(r.get("codigo", 0)) < 200 or int(r.get("codigo", 0)) >= 300:
		return {"ok": false, "erro": codigo_de_erro(int(r.get("codigo", 0)), r.get("dados", {}))}
	return {"ok": true, "cargos": r.get("dados", [])}

func cargo_definir(nome: String, cargo: String) -> Dictionary:
	var r: Dictionary = await _requisicao("POST", "/rest/v1/rpc/admin_definir_cargo", {"p_nome": nome, "p_cargo": cargo}, true, "")
	if int(r.get("codigo", 0)) < 200 or int(r.get("codigo", 0)) >= 300:
		return {"ok": false, "erro": codigo_de_erro(int(r.get("codigo", 0)), r.get("dados", {}))}
	return {"ok": true, "msg": str(r.get("dados", ""))}

func _renovar_sessao(token_anterior: String = "") -> bool:
	var geracao := _geracao
	while _renovando:
		await get_tree().process_frame
		if geracao != _geracao:
			return false
	# Outro pedido já renovou o mesmo token: não rotaciona novamente.
	if token_anterior != "" and token_anterior != str(sessao.get("access_token", "")):
		return logado_online()
	var conta := str(sessao.get("user_id", ""))
	var refresh := str(sessao.get("refresh_token", ""))
	if conta == "" or refresh == "":
		return false
	_renovando = true
	var r := await _requisicao("POST", "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh})
	_renovando = false
	if geracao != _geracao or conta != str(sessao.get("user_id", "")):
		return false
	if int(r["codigo"]) in [400, 401, 403]:
		esquecer_sessao()
		_limpar_sessao()
		return false
	if int(r["codigo"]) != 200 or not r["dados"] is Dictionary:
		return false
	var dados: Dictionary = r["dados"]
	var usuario: Dictionary = dados.get("user", {}) if dados.get("user", {}) is Dictionary else {}
	if str(usuario.get("id", "")) != conta or str(dados.get("access_token", "")) == "" or str(dados.get("refresh_token", "")) == "":
		return false
	sessao["access_token"] = str(dados["access_token"])
	sessao["refresh_token"] = str(dados["refresh_token"])
	if tem_sessao_lembrada(str(perfil.get("nome", ""))):
		lembrar_sessao(str(perfil["nome"]))
	return true
