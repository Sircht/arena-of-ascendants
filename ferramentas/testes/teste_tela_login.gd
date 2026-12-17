extends RefCounted
# Testes da tela de login nova (interface/tela_login.gd) e do login por e-mail (nucleo/accounts.gd).
# Confere: peças e textos modulares, e-mail + senha, conta antiga por nome de herói (migração),
# vincular e-mail, criar conta, esqueci a senha, lembrar de mim, entrar automaticamente, olhinho e voltar.
# Usa um arquivo de contas só do teste (as suas contas não são tocadas).
# Devolve a lista de problemas (vazia = tudo certo).

const ACC := preload("res://nucleo/accounts.gd")
const TELA := preload("res://interface/tela_login.gd")
const SESSAO := preload("res://nucleo/sessao_login.gd")
const ARQ := "user://teste_tela_login_contas.cfg"
const PECAS := ["fundo.png", "estandarte.png", "logo.png", "mascote.png", "campo.png", "botao-principal.png",
	"botao-secundario.png", "botao-voltar.png", "check-vazio.png", "check-marcado.png", "icone-email.png",
	"icone-cadeado.png", "icone-olho.png", "icone-configuracoes.png", "gema.png", "logo-estudio.png"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Tela de login: " + s)
	_dados(falha)
	_contas(falha)
	_tela(sim, falha)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	print("   tela de login: ok = %s" % str(problemas.is_empty()))
	return problemas


# ---------------------------------------------------------------- arquivos modulares
static func _dados(falha: Callable) -> void:
	var t := TELA.new()
	var L: Dictionary = t.L
	var T: Dictionary = t.T
	t.free()
	if L.is_empty():
		falha.call("data/login_layout.json não abriu")
		return
	if T.is_empty():
		falha.call("data/textos_login.json não abriu")
		return
	var pasta := str(L.get("pasta", ""))
	for p in PECAS:
		if not ResourceLoader.exists(pasta.path_join(p)):
			falha.call("faltou a peça " + pasta.path_join(p))
	# toda peça do layout que aponta para um PNG precisa existir
	for nome in L:
		var d = L[nome]
		if d is Dictionary:
			for campo in ["arquivo", "arquivo_vazio", "arquivo_marcado"]:
				if d.has(campo) and not ResourceLoader.exists(pasta.path_join(str(d[campo]))):
					falha.call("%s aponta para %s, que não existe" % [nome, d[campo]])
			for k in ["x", "y", "largura"]:
				if d.has("arquivo") and not d.has(k):
					falha.call("%s sem o número '%s'" % [nome, k])
	# português e inglês com as mesmas chaves (nenhum texto some ao trocar a bandeira)
	for lang in ["pt", "en"]:
		if not T.has(lang):
			falha.call("textos sem o idioma " + lang)
			return
	for k in T["pt"]:
		if not T["en"].has(k):
			falha.call("texto '%s' sem inglês" % k)
	for k in T["pt"]["erros"]:
		if not T["en"]["erros"].has(k):
			falha.call("erro '%s' sem inglês" % k)
	for k in ["titulo", "email", "senha", "lembrar", "entrar_automatico", "esqueci", "entrar", "criar_conta", "frase"]:
		if not T["pt"].has(k):
			falha.call("faltou o texto '%s'" % k)
	# versão do canto vem de data/versao.json (fonte única), não de texto fixo
	var vj := JSON.new()
	if vj.parse(FileAccess.get_file_as_string("res://data/versao.json")) != OK or not (vj.data is Dictionary) or str(vj.data.get("versao", "")) == "":
		falha.call("data/versao.json sem campo versao")
	if T["pt"].has("versao"):
		falha.call("versao voltou para textos_login.json (tem que ser variavel)")


# ---------------------------------------------------------------- contas por e-mail e migração
static func _contas(falha: Callable) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var a = ACC.new(ARQ)
	# conta antiga: criada pelo jeito velho (só nome do herói)
	if a.register("Veterano", "antiga123", "antiga123") != "":
		falha.call("não criou a conta antiga de teste")
	a.set_title("Veterano", "Lenda")
	if a.register_email("nova@arena.gg", "Novata", "nova1234", "nova1234") != "":
		falha.call("não criou conta por e-mail")
	if a.register_email("NOVA@arena.gg", "Outra", "nova1234", "nova1234") != "email_em_uso":
		falha.call("aceitou e-mail repetido (maiúsculas)")
	if a.register_email("sem-arroba", "Outra2", "nova1234", "nova1234") != "email_invalido":
		falha.call("aceitou e-mail inválido")
	if a.register_email("x@arena.gg", "Veterano", "nova1234", "nova1234") != "nome_em_uso":
		falha.call("aceitou nome de herói repetido")
	if a.register_email("y@arena.gg", "Nome3", "123", "123") != "senha_curta":
		falha.call("aceitou senha curta")
	if a.register_email("z@arena.gg", "Nome4", "abcdef1", "abcdef2") != "senhas_diferentes":
		falha.call("aceitou senhas diferentes")
	# entrar por e-mail (sem diferenciar maiúsculas)
	var r: Dictionary = a.login_ident(" Nova@Arena.GG ", "nova1234")
	if r["erro"] != "" or r["nome"] != "Novata" or r["sem_email"]:
		falha.call("login por e-mail falhou: %s" % str(r))
	if a.login_ident("nova@arena.gg", "errada99")["erro"] != "senha_incorreta":
		falha.call("senha errada não deu 'senha_incorreta'")
	if a.login_ident("ninguem@arena.gg", "nova1234")["erro"] != "conta_nao_existe":
		falha.call("e-mail sem conta não deu 'conta_nao_existe'")
	# migração: conta antiga entra pelo nome e é marcada para vincular e-mail, sem perder nada
	r = a.login_ident("veterano", "antiga123")
	if r["erro"] != "" or r["nome"] != "Veterano" or not r["sem_email"]:
		falha.call("conta antiga por nome não entrou ou não pediu e-mail: %s" % str(r))
	if a.link_email("Veterano", "nova@arena.gg") != "email_em_uso":
		falha.call("vinculou e-mail que já é de outra conta")
	if a.link_email("Veterano", "vet@arena.gg") != "":
		falha.call("não vinculou o e-mail da conta antiga")
	r = a.login_ident("vet@arena.gg", "antiga123")
	if r["erro"] != "" or r["nome"] != "Veterano" or r["sem_email"]:
		falha.call("conta antiga não entrou pelo e-mail vinculado")
	if a.login_ident("Veterano", "antiga123")["erro"] != "":
		falha.call("conta antiga parou de entrar pelo nome")
	if a.get_title("Veterano") != "Lenda":
		falha.call("a conta antiga perdeu o título na migração")
	# bloqueio depois de 5 erros
	for i in range(ACC.MAX_TRIES):
		r = a.login_ident("vet@arena.gg", "errada99")
	if r["erro"] != "muitas_tentativas" or int(r["espera"]) <= 0:
		falha.call("não bloqueou depois de %d senhas erradas" % ACC.MAX_TRIES)
	a.locked.clear()
	# esqueci a senha pelo e-mail
	if a.reset_by_ident("vet@arena.gg", "nova5678", "nova5678") != "":
		falha.call("não redefiniu a senha pelo e-mail")
	if a.login_ident("vet@arena.gg", "nova5678")["erro"] != "":
		falha.call("senha nova não entrou")
	if a.reset_by_ident("ninguem@arena.gg", "nova5678", "nova5678") != "conta_nao_existe":
		falha.call("redefiniu senha de e-mail sem conta")
	# entrar automaticamente: só com o lembrar valendo; sair da conta apaga os dois
	a.remember("Novata")
	a.set_auto_login(true)
	if a.auto_login_user() != "Novata":
		falha.call("entrar automaticamente não achou a conta lembrada")
	a.forget()
	if a.auto_login_user() != "" or a.auto_login_on():
		falha.call("sair da conta não desligou o entrar automaticamente")
	# senha nunca em texto puro
	var txt := FileAccess.get_file_as_string(ARQ)
	for s in ["nova1234", "antiga123", "nova5678"]:
		if s in txt:
			falha.call("a senha '%s' apareceu em texto puro no arquivo" % s)


# ---------------------------------------------------------------- a tela de verdade
static func _tela(sim, falha: Callable) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var a = ACC.new(ARQ)
	a.register_email("heroi@arena.gg", "Heroi", "senha123", "senha123")
	a.register("Antigo", "senha123", "senha123")
	var entrou := []
	var t = TELA.new(sim, a)
	# Este teste é do fluxo local da tela (contas do arquivo de teste): sem rede,
	# senão o Supabase de produção sequestra o login e o teste vira assíncrono.
	# O fluxo online é provado com transporte falso em ferramentas/testar_supabase.gd.
	if "supabase" in sim and sim.supabase != null and sim.supabase.configurado() and t._online() == null:
		falha.call("online ligado no JSON tinha que estar fiado na tela")
	t.online_permitido = false
	if t._online() != null:
		falha.call("online_permitido desligado tinha que voltar ao fluxo local")
	t.ao_entrar = func(n): entrou.append(n)
	t.size = Vector2(1066, 600)
	sim.add_child(t)
	t.abrir()
	if t.modo != "login" or t.campos.size() != 2:
		falha.call("não abriu no modo login com E-mail e Senha")
	# botão desativado sem e-mail/senha
	if t.pode_enviar():
		falha.call("ENTRAR NA ARENA ativo com os campos vazios")
	t._set_campo("email", "heroi@arena.gg")
	t._set_campo("senha", "senha123")
	if not t.pode_enviar():
		falha.call("ENTRAR NA ARENA desativado com e-mail e senha")
	# olhinho mostra e esconde a senha
	if not t._le("senha").secret:
		falha.call("senha aparecendo sem apertar o olhinho")
	t.clicar("olho")
	if t._le("senha").secret:
		falha.call("olhinho não mostrou a senha")
	t.clicar("olho")
	if not t._le("senha").secret:
		falha.call("olhinho não escondeu a senha de novo")
	# checks: automático liga o lembrar; desligar lembrar desliga o automático
	t.clicar("check_automatico")
	if not (t.automatico and t.lembrar):
		falha.call("Entrar automaticamente não marcou o Lembrar de mim junto")
	t.clicar("check_lembrar")
	if t.lembrar or t.automatico:
		falha.call("desmarcar Lembrar de mim não desmarcou o automático")
	t.clicar("check_automatico")
	# entrar de verdade
	t._set_campo("senha", "senha123")
	t.clicar("entrar")
	if entrou != ["Heroi"]:
		falha.call("login certo não entrou (%s)" % str(entrou))
	if a.remembered_user() != "Heroi" or not a.auto_login_on():
		falha.call("Lembrar de mim / Entrar automaticamente não ficaram guardados")
	# reabrir: já vem com o e-mail e a senha lembrada
	t.abrir()
	if t.campo("email") != "heroi@arena.gg" or not t.lembrar or not t.automatico or not t.pode_enviar():
		falha.call("reabrir não trouxe a conta lembrada")
	# entrar automaticamente: conta regressiva e entra sozinho
	# O login manual acima travou esta abertura. Simula abrir o jogo de novo,
	# que é quando o automático pode disparar uma única vez.
	SESSAO.reiniciar_abertura()
	entrou.clear()
	t.iniciar_auto("Heroi")
	t._process(5.0)
	if entrou != ["Heroi"]:
		falha.call("Entrar automaticamente não entrou sozinho")
	t.iniciar_auto("Heroi")
	if t.auto_t > 0.0:
		falha.call("Entrar automaticamente disparou duas vezes na mesma abertura")
	# senha errada mostra o erro e não entra
	a.forget()
	t.abrir()
	entrou.clear()
	t._set_campo("email", "heroi@arena.gg")
	t._set_campo("senha", "errada99")
	t.clicar("entrar")
	if not entrou.is_empty() or t.msg != t.erro_tx("senha_incorreta"):
		falha.call("senha errada entrou ou não avisou")
	# conta antiga pelo nome: pede para vincular e-mail
	t._set_campo("email", "Antigo")
	t._set_campo("senha", "senha123")
	t.clicar("entrar")
	if t.modo != "vincular" or not entrou.is_empty():
		falha.call("conta antiga não foi para Vincular e-mail")
	t._set_campo("email", "antigo@arena.gg")
	t.clicar("entrar")
	if entrou != ["Antigo"] or a.email_of("Antigo") != "antigo@arena.gg":
		falha.call("vincular e-mail não entrou ou não salvou")
	# Criar conta
	t.abrir()
	t.clicar("criar_conta")
	if t.modo != "criar" or t.campos.size() != 4:
		falha.call("Criar conta não abriu o cadastro com 4 campos")
	entrou.clear()
	t._set_campo("email", "novo@arena.gg")
	t._set_campo("nome", "Novo_Heroi")
	t._set_campo("senha", "abcdef1")
	t._set_campo("senha2", "abcdef1")
	t.clicar("entrar")
	if entrou != ["Novo_Heroi"] or a.name_by_email("novo@arena.gg") != "Novo_Heroi":
		falha.call("Criar conta não criou e entrou")
	# Esqueci a senha
	t.abrir()
	t.clicar("esqueci")
	if t.modo != "esqueci":
		falha.call("Esqueci a senha não abriu a redefinição")
	t._set_campo("email", "novo@arena.gg")
	t._set_campo("senha", "trocada1")
	t._set_campo("senha2", "trocada1")
	t.clicar("entrar")
	if t.modo != "login" or a.login_ident("novo@arena.gg", "trocada1")["erro"] != "":
		falha.call("Esqueci a senha não trocou a senha")
	# voltar: de qualquer sub-tela volta ao login; no login pede um segundo clique para fechar
	t.clicar("criar_conta")
	t.clicar("voltar")
	if t.modo != "login":
		falha.call("voltar não voltou para o login")
	t.clicar("voltar")
	if t.voltar_t <= 0.0 or t.msg != t.tx("voltar_fechar"):
		falha.call("voltar no login não avisou antes de fechar o jogo")
	# idioma: os textos vêm do arquivo em PT e EN
	var antes = sim.settings.get("idioma", "pt")
	sim.settings["idioma"] = "en"
	if t.tx("entrar") != "ENTER THE ARENA":
		falha.call("inglês não veio de data/textos_login.json")
	sim.settings["idioma"] = antes
	# desenho não quebra com nenhuma das telas
	for m in ["login", "criar", "esqueci", "vincular"]:
		t.mudar_modo(m)
		t.queue_redraw()
	SESSAO.reiniciar_abertura()
	t.queue_free()
