extends SceneTree
# Fluxo completo do cliente Supabase com transporte falso, sem rede e sem
# tocar nas contas reais: cadastro reserva nome, nome repetido é recusado,
# login baixa perfil, progresso sobe e, sem rede, preserva a fila da sessão.
# Rode: godot --headless --path . -s res://ferramentas/testar_supabase.gd

const SUPA := preload("res://nucleo/supabase_cliente.gd")
const ACC := preload("res://nucleo/accounts.gd")
const COD := preload("res://nucleo/codigos.gd")

var banco := {}        # nome em minúsculas -> linha do perfil (imita o índice único)
var espelho := {}      # tabela -> id -> linha (progresso, inventario, ranking)
var usuarios := {}     # email -> {senha, id, nome}
var sem_rede := false
var vencido := false      # o login de uma hora venceu
var problemas: Array = []
var resgates := 0
var renovacoes := 0
var atrasar_refresh := false
var retorno_codigo := {"codigo": 200, "dados": {"ok": true, "entrega": "recibo-skin", "recompensa": {"colecao": ["skin_atlas_alpha"]}, "versao": 2}}
class HubTeste extends RefCounted:
	var supabase
	var acc_name := "Saint"
	var prof := {"colecao": []}
	var accounts = null
	var net = null
	func queue_redraw() -> void:
		pass


func _checar(cond: bool, msg: String) -> void:
	if not cond:
		problemas.append(msg)


func _transporte(metodo: String, caminho: String, corpo: Dictionary, _autenticado: bool) -> Dictionary:
	if sem_rede:
		return {"codigo": 0, "dados": {}}
	if caminho.ends_with("/rpc/resgatar_codigo"):
		resgates += 1
		return retorno_codigo
	if caminho.ends_with("/rpc/nome_disponivel"):
		return {"codigo": 200, "dados": not banco.has(str(corpo.get("p_nome", "")).to_lower())}
	if caminho.ends_with("/auth/v1/signup"):
		var email := str(corpo.get("email", ""))
		if usuarios.has(email):
			return {"codigo": 422, "dados": {"msg": "User already registered"}}
		var id := "user-" + str(usuarios.size() + 1)
		usuarios[email] = {"senha": str(corpo.get("password", "")), "id": id,
			"nome": str(corpo.get("data", {}).get("nome", ""))}
		return {"codigo": 200, "dados": {"access_token": "tok-" + id, "refresh_token": "ref",
			"user": {"id": id, "email": email, "user_metadata": {"nome": usuarios[email]["nome"]}}}}
	if "grant_type=refresh_token" in caminho:
		renovacoes += 1
		if atrasar_refresh:
			await process_frame
			await process_frame
		for email in usuarios:
			var u: Dictionary = usuarios[email]
			if str(u.get("renova", "ref")) == str(corpo.get("refresh_token", "")) and str(u["nome"]) == "Saint":
				u["renova"] = str(corpo["refresh_token"]) + "+"   # o código troca a cada uso
				return {"codigo": 200, "dados": {"access_token": "tok-novo", "refresh_token": u["renova"],
					"user": {"id": u["id"], "email": email, "user_metadata": {"nome": u["nome"]}}}}
		return {"codigo": 400, "dados": {"msg": "Invalid Refresh Token"}}
	if vencido and _autenticado and str(SUPA.sessao.get("access_token", "")) != "tok-novo":
		return {"codigo": 401, "dados": {"message": "JWT expired"}}
	if "grant_type=password" in caminho:
		var email := str(corpo.get("email", ""))
		var u: Dictionary = usuarios.get(email, {})
		if u.is_empty() or str(u.get("senha", "")) != str(corpo.get("password", "")):
			return {"codigo": 400, "dados": {"msg": "Invalid login credentials"}}
		return {"codigo": 200, "dados": {"access_token": "tok-" + str(u["id"]), "refresh_token": "ref",
			"user": {"id": u["id"], "email": email, "user_metadata": {"nome": u["nome"]}}}}
	if "/auth/v1/logout" in caminho or caminho.ends_with("/auth/v1/recover"):
		return {"codigo": 200, "dados": {}}
	if metodo == "GET" and "/rest/v1/perfis" in caminho:
		for chave in banco:
			if "id=eq." + str(banco[chave]["id"]) in caminho:
				return {"codigo": 200, "dados": [banco[chave]]}
		return {"codigo": 200, "dados": []}
	if metodo == "POST" and caminho.ends_with("/rest/v1/perfis"):
		var chave := str(corpo.get("nome", "")).to_lower()
		if banco.has(chave):
			return {"codigo": 409, "dados": {"code": "23505",
				"message": "duplicate key value violates unique constraint perfis_nome_unico"}}
		var linha := corpo.duplicate(true)
		linha["versao"] = 1
		banco[chave] = linha
		return {"codigo": 201, "dados": [linha]}
	if metodo == "GET" and "/rest/v1/ranking_publico" in caminho:
		var linhas: Array = []
		for uid in espelho.get("ranking", {}):
			var l: Dictionary = espelho["ranking"][uid]
			linhas.append({"nome": l.get("nome", ""), "xp": l.get("xp", 0),
				"vitorias": l.get("vitorias", 0), "partidas": l.get("partidas", 0), "abates": l.get("abates", 0)})
		linhas.sort_custom(func(a, b): return int(a["xp"]) > int(b["xp"]))
		return {"codigo": 200, "dados": linhas}
	if metodo == "POST" and ("/rest/v1/progresso" in caminho or "/rest/v1/inventario" in caminho or "/rest/v1/ranking" in caminho):
		var tabela := caminho.split("/rest/v1/")[1].split("?")[0]
		if not espelho.has(tabela):
			espelho[tabela] = {}
		espelho[tabela][str(corpo.get("id", ""))] = corpo.duplicate(true)
		return {"codigo": 201, "dados": {}}
	if metodo == "PATCH" and "/rest/v1/perfis" in caminho:
		for chave in banco:
			if "id=eq." + str(banco[chave]["id"]) in caminho and "versao=eq." + str(banco[chave]["versao"]) in caminho:
				banco[chave]["progresso"] = corpo.get("progresso", {})
				banco[chave]["versao"] = int(corpo.get("versao", 1))
				if corpo.has("titulo"):
					banco[chave]["titulo"] = corpo["titulo"]
				return {"codigo": 200, "dados": [banco[chave]]}
		return {"codigo": 200, "dados": []}
	return {"codigo": 404, "dados": {"message": "rota falsa desconhecida: " + caminho}}


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	await process_frame # a árvore precisa estar pronta para testar concorrência
	# sobra de uma rodada anterior faria o cadastro ser recusado
	for sobra in ["contas", "contas2", "fila", "fila2", "sessao"]:
		var arq := "user://teste_supabase_%s.cfg" % sobra
		if FileAccess.file_exists(arq):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
	var caminho_contas := "user://teste_supabase_contas.cfg"
	var contas = ACC.new(caminho_contas)
	var cliente = SUPA.new(contas, {"ligado": true, "url": "https://teste.supabase.co",
		"chave_publica": "sb_publishable_teste", "fallback_offline": false})
	cliente.fila_path = "user://teste_supabase_fila.cfg"
	cliente.sessao_path = "user://teste_supabase_sessao.cfg"
	cliente.esquecer_sessao()
	cliente.transporte = _transporte
	root.add_child(cliente)

	var r: Dictionary = await cliente.cadastrar("saint@teste.com", "Saint", "senha123", "senha123")
	_checar(bool(r["ok"]) and r["modo"] == "online" and banco.has("saint"), "cadastro online tinha que reservar o nome")

	var outro = SUPA.new(ACC.new("user://teste_supabase_contas2.cfg"),
		{"ligado": true, "url": "https://teste.supabase.co", "chave_publica": "sb_publishable_teste"})
	outro.fila_path = "user://teste_supabase_fila2.cfg"
	outro.transporte = _transporte
	root.add_child(outro)
	r = await outro.cadastrar("outro@teste.com", "SAINT", "senha123", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "nome_em_uso", "nome repetido em maiúsculas tinha que ser recusado")

	r = await cliente.salvar_progresso({"xp": 500, "gold": 200, "wins": 3, "games": 5, "kills": 21,
		"owned": ["capa_teste"], "equip": {"capa": "capa_teste"}}, "Pioneiro da Ascensão")
	_checar(bool(r["ok"]) and int(banco["saint"]["progresso"].get("xp", 0)) == 500, "progresso tinha que subir")
	var uid := str(banco["saint"]["id"])
	_checar(int(espelho.get("progresso", {}).get(uid, {}).get("dados", {}).get("xp", 0)) == 500,
		"espelho de progresso tinha que subir")
	_checar(int(espelho.get("inventario", {}).get(uid, {}).get("ouro", 0)) == 200
		and espelho.get("inventario", {}).get(uid, {}).get("itens", []) == ["capa_teste"],
		"inventário tinha que subir com itens e ouro")
	_checar(int(espelho.get("ranking", {}).get(uid, {}).get("vitorias", 0)) == 3,
		"ranking tinha que subir com as vitórias")
	r = await cliente.ler_ranking_publico(10)
	_checar(bool(r["ok"]) and r["ranking"].size() == 1 and str(r["ranking"][0].get("nome", "")) == "Saint"
		and not r["ranking"][0].has("id"), "ranking público tinha que listar nome e números, sem id")

	await cliente.sair()
	r = await cliente.entrar("saint@teste.com", "errada1")
	_checar(not bool(r["ok"]) and r["erro"] == "senha_incorreta", "senha errada tinha que ser recusada")
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(bool(r["ok"]) and r["nome"] == "Saint" and int(r["perfil"]["progresso"].get("xp", 0)) == 500,
		"login tinha que baixar perfil e progresso")

	# conta criada antes do Supabase, só local: com rede ligada o online recusa,
	# mas a senha certa local entra pelo fallback, e a errada continua recusada
	contas.register_email("local@teste.com", "LocalHeroi", "senha123", "senha123")
	r = await cliente.entrar("local@teste.com", "errada1")
	_checar(not bool(r["ok"]) and r["erro"] == "senha_incorreta", "conta só local com senha errada tinha que ser recusada")
	r = await cliente.entrar("local@teste.com", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "senha_incorreta" and not cliente.logado_online(),
		"senha local correta não pode mascarar recusa online")
	# Conta antiga sem e-mail não entra na build online.
	contas.register("AntigoTeste", "senha123", "senha123")
	r = await cliente.entrar("AntigoTeste", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "email_invalido" and not cliente.logado_online(),
		"conta antiga sem e-mail não pode abrir o hub online")
	# Configuração offline explícita permanece disponível só para desenvolvimento.
	cliente.config["ligado"] = false
	r = await cliente.entrar("AntigoTeste", "senha123")
	_checar(bool(r["ok"]) and r["modo"] == "offline", "build offline de desenvolvimento deve continuar funcionando")
	cliente.config["ligado"] = true
	cliente.config["chave_publica"] = ""
	r = await cliente.entrar("local@teste.com", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "servidor_indisponivel", "configuração inválida não deve abrir conta local")
	cliente.config["chave_publica"] = "sb_publishable_teste"
	# cadastro não cria segunda identidade para e-mail ou nome que já existem neste PC
	r = await cliente.cadastrar("local@teste.com", "OutroNome", "senha123", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "email_em_uso", "cadastro com e-mail local tinha que ser recusado")
	r = await cliente.cadastrar("novo@teste.com", "LocalHeroi", "senha123", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "nome_em_uso", "cadastro com nome local tinha que ser recusado")

	r = await cliente.cadastrar("local@teste.com", "LocalHeroi", "senha123", "senha123")
	_checar(bool(r["ok"]) and cliente.logado_online() and banco.has("localheroi"),
		"conta local deve poder ativar explicitamente a mesma identidade no servidor")
	r = await cliente.entrar("Saint", "senha123")
	_checar(bool(r["ok"]) and cliente.logado_online(), "nome vinculado deve autenticar online")
	sem_rede = true
	r = await cliente.salvar_progresso({"xp": 900, "gold": 260}, "Pioneiro da Ascensão")
	_checar(bool(r["ok"]) and r["modo"] == "offline", "sem rede, progresso tinha que ficar na fila")
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(not bool(r["ok"]) and r["erro"] == "sem_conexao" and not cliente.logado_online(),
		"sem rede, login online precisa mostrar erro e não abrir perfil local")
	sem_rede = false
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(bool(r["ok"]) and int(banco["saint"]["progresso"].get("xp", 0)) == 900,
		"ao voltar a rede, a fila tinha que sincronizar o progresso")

	# "Lembrar de mim": abrir o jogo de novo sem senha volta para a conta online
	contas.remember("Saint")
	_checar(not await cliente.ao_entrar_conta("Saint") and cliente.tem_sessao_lembrada("Saint"), "entrar com senha tinha que guardar a sessão")
	SUPA.sessao = {}
	SUPA.perfil = {}
	_checar(await cliente.ao_entrar_conta("Saint") and cliente.logado_online() and str(SUPA.perfil.get("nome", "")) == "Saint",
		"lembrar de mim tinha que reabrir a conta online")
	SUPA.sessao = {}
	_checar(await cliente.retomar_sessao("Saint"), "o código trocado na renovação tinha que ser guardado")
	_checar(not await cliente.retomar_sessao("LocalHeroi"), "a sessão lembrada não serve para outra conta")
	# voltar da partida 3D recria o cliente: a conta continua online
	var recriado = SUPA.new(contas, {"ligado": true, "url": "https://teste.supabase.co", "chave_publica": "sb_publishable_teste"})
	_checar(recriado.logado_online() and recriado.modo == "online", "cliente recriado tinha que continuar online")
	recriado.free()
	# login vencido no meio do jogo renova sozinho
	SUPA.sessao["access_token"] = "velho"
	vencido = true
	_checar(bool((await cliente.carregar_perfil())["ok"]), "login vencido tinha que renovar sozinho")
	# Dois pedidos simultâneos com o mesmo JWT expirado só podem rotacionar uma vez.
	SUPA.sessao["access_token"] = "velho-outra-vez"
	var renovacoes_antes := renovacoes
	atrasar_refresh = true
	var resultados: Array = []
	(func(): resultados.append(await cliente.carregar_perfil())).call()
	(func(): resultados.append(await cliente.carregar_perfil())).call()
	for i in range(20):
		if resultados.size() == 2:
			break
		await process_frame
	_checar(resultados.size() == 2 and resultados.all(func(x): return x["ok"]) and renovacoes == renovacoes_antes + 1,
		"dois pedidos simultâneos precisam compartilhar uma única renovação")
	atrasar_refresh = false
	vencido = false
	# Cache local nunca vence o servidor, nem por XP maior ou empatado.
	contas.save_profile("Saint", {"xp": 1500, "gold": 70})
	cliente._apagar_pendente()
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(int(contas.get_profile("Saint").get("xp", 0)) == 900 and int(banco["saint"]["progresso"].get("xp", 0)) == 900,
		"XP local maior não pode substituir a nuvem")
	# O servidor recebeu uma skin em outro PC, enquanto existe gravação antiga pendente neste.
	cliente._guardar_pendente("Saint", {"xp": 1500, "gold": 70, "colecao": []}, "")
	banco["saint"]["progresso"]["colecao"] = ["skin_atlas_alpha"]
	banco["saint"]["versao"] += 1
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar("skin_atlas_alpha" in contas.get_profile("Saint").get("colecao", []) and "skin_atlas_alpha" in banco["saint"]["progresso"].get("colecao", []),
		"fila antiga não pode apagar skin entregue pelo servidor")
	# e com a nuvem adiantada (jogou em outro PC) vale a nuvem
	banco["saint"]["progresso"] = {"xp": 2000, "gold": 5}
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(int(contas.get_profile("Saint").get("xp", 0)) == 2000, "nuvem adiantada tinha que valer neste PC")
	# fila de outra conta nunca sobe nesta
	cliente._guardar_pendente("LocalHeroi", {"xp": 99999}, "")
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(int(banco["saint"]["progresso"].get("xp", 0)) == 2000, "progresso de outra conta subiu nesta")
	cliente._apagar_pendente()
	contas.forget()
	await cliente.ao_entrar_conta("Saint")
	_checar(not cliente.tem_sessao_lembrada("Saint"), "sem Lembrar de mim a sessão não pode ficar guardada")
	_checar(cliente.logado_online(), "sem Lembrar de mim não pode perder a sessão ativa")
	var hub := HubTeste.new()
	hub.supabase = cliente
	var presente: Dictionary = await COD.resgatar(hub, "CODIGO-TESTE")
	_checar(presente["ok"] and "skin_atlas_alpha" in hub.prof["colecao"] and resgates == 1,
		"presente de skin deve resgatar sem Lembrar de mim")
	await COD.resgatar(hub, "CODIGO-TESTE")
	_checar(hub.prof["colecao"].count("skin_atlas_alpha") == 1 and hub.prof["entregas_codigo"].size() == 1,
		"recibo repetido não pode duplicar a skin")
	hub.acc_name = "OutraConta"
	var antes := resgates
	presente = await COD.resgatar(hub, "OUTRO-CODIGO")
	_checar(not presente["ok"] and presente["motivo"] == "conta_diferente" and resgates == antes,
		"token de outra conta não pode consumir um presente")
	hub.acc_name = "Saint"
	cliente.lembrar_sessao("Saint")
	SUPA.sessao["refresh_token"] = "revogado"
	SUPA.sessao["access_token"] = "expirado"
	vencido = true
	var revogado: Dictionary = await cliente.carregar_perfil()
	_checar(not revogado["ok"] and not cliente.logado_online() and not cliente.tem_sessao_lembrada("Saint"),
		"refresh revogado deve encerrar sessão e remover a persistência")
	vencido = false
	r = await cliente.entrar("saint@teste.com", "senha123")
	_checar(bool(r["ok"]), "novo login após refresh revogado")
	cliente.lembrar_sessao("Saint")
	await cliente.sair()
	_checar(not cliente.tem_sessao_lembrada("Saint") and not cliente.logado_online(), "sair tinha que esquecer a conta online")

	if problemas.is_empty():
		print("SUPABASE OK")
		quit(0)
	else:
		for p in problemas:
			print("PROBLEMA: " + p)
		quit(1)
