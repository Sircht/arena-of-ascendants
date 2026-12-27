extends RefCounted
# GUILD: nome, tag, membros e convites. Quem guarda e decide é o servidor (supabase/guild.sql);
# aqui fica só uma cópia para desenhar. A tag da conta mora em g.acc_guild e aparece antes do nome
# em todo lugar: [AOA] Saint. Tela: interface/hub/painel_guild.gd. Guia: docs/GUILD.md.

static var estado := "parado"     # parado, carregando, ok, sem_conta, indisponivel, rede ou erro
static var dados := {}            # última resposta: guild, cargo, membros, enviados, convites
static var ocupado := false       # pedido esperando o servidor
static var _conta := ""


## O nome como aparece na tela. Sem guild, é só o nome. Mudar o formato da tag? É aqui.
static func nome(tag: String, n: String) -> String:
	return "[%s] %s" % [tag, n] if tag != "" else n


static func tem() -> bool:
	return dados.get("guild") is Dictionary


static func cargo() -> String:
	return str(dados.get("cargo", ""))


static func administra() -> bool:
	return cargo() in ["lider", "oficial"]


## O que posso fazer com este membro. O servidor confere de novo.
static func acoes(m: Dictionary, eu: String) -> Array:
	if str(m["conta"]) == eu:
		return []
	if cargo() == "lider":
		return ["expulsar", "rebaixar" if m["cargo"] == "oficial" else "promover", "liderar"]
	return ["expulsar"] if cargo() == "oficial" and m["cargo"] == "membro" else []


static func limpar(g) -> void:
	estado = "parado"
	dados = {}
	ocupado = false
	_conta = ""
	g.acc_guild = ""


# ---------------------------------------------------------------- servidor
static func carregar(g) -> void:
	if _conta != g.acc_name:
		var tag: String = g.acc_guild     # veio da partida: vale até o servidor responder
		limpar(g)
		g.acc_guild = tag
		_conta = g.acc_name
	if g.supabase == null or not g.supabase.logado_online():
		limpar(g)
		_conta = g.acc_name
		estado = "sem_conta"
		return
	if ocupado or estado == "carregando":
		return
	if estado != "ok":
		estado = "carregando"
	await _pedir(g, "ver", {})


## Pede uma mudança: criar, convidar, cancelar_convite, responder, sair, expulsar ou cargo.
## Devolve o motivo da recusa ("" = deu certo).
static func agir(g, funcao: String, corpo := {}) -> String:
	if ocupado:
		return "espere"
	if g.supabase == null or not g.supabase.logado_online():
		return "sem_conta"
	ocupado = true
	var motivo := await _pedir(g, funcao, corpo)
	return motivo


static func _pedir(g, funcao: String, corpo: Dictionary) -> String:
	var conta: String = g.acc_name
	var r: Dictionary = await g.supabase.guild_chamar(funcao, corpo)
	if conta != g.acc_name:
		return ""                 # trocou de conta na espera
	if funcao != "ver":
		ocupado = false
	g.queue_redraw()
	var http := int(r.get("codigo", 0))
	var d: Variant = r.get("dados")
	if http < 200 or http >= 300 or not d is Dictionary or not d.has("ok"):
		var falha := "rede" if http == 0 else ("indisponivel" if http == 404 else "erro")
		if estado != "ok":
			estado = falha
		return falha
	if not d["ok"]:
		return str(d.get("motivo", "erro"))
	if funcao == "ver" and ocupado:
		return ""                 # uma mudança está a caminho: a resposta dela é mais nova
	estado = "ok"
	dados = d
	var tag := str(d["guild"].get("tag", "")) if tem() else ""
	if tag != g.acc_guild:
		g.acc_guild = tag
		if g.net != null:
			g.net.avisar_visual()     # quem está na mesma sala vê a tag mudar na hora
	return ""
