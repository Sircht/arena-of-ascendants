extends RefCounted
# Guild: a tag vem do servidor, fica antes do nome e viaja para a sala, a seleção, o loading, o chat e o
# lutador. As regras do servidor são provadas à parte, num banco de verdade: supabase/testes/testar_guild.py.

const UIH := preload("res://interface/ui_hub.gd")
const GUILD := preload("res://nucleo/guild.gd")
const VAL := preload("res://rede/validacao.gd")
const EU := "eu"

static var _p: Array = []


static func _falha(m: String) -> void:
	_p.append("Guild: " + m)


static func _sem() -> Dictionary:
	return {"ok": true, "guild": null, "cargo": "", "convites": [{"id": "g1", "nome": "Arena of Ascendants", "tag": "AOA", "de": "Nara"}]}


static func _com(cargo: String) -> Dictionary:
	return {"ok": true, "guild": {"id": "g1", "nome": "Arena of Ascendants", "tag": "AOA"}, "cargo": cargo, "convites": [], "enviados": [],
		"membros": [{"conta": EU, "nome": "Saint", "cargo": cargo}, {"conta": "b", "nome": "Nara", "cargo": "membro"}]}


# servidor de mentira: responde na hora, na ordem da lista; vazia = rede caiu
static func _servidor(sim, respostas: Array) -> Array:
	var pedidos: Array = []
	sim.supabase.sessao = {"access_token": "teste", "user_id": EU}
	sim.supabase.transporte = func(_m: String, caminho: String, corpo: Dictionary, _a: bool) -> Dictionary:
		pedidos.append([caminho.get_file(), corpo])
		return {"codigo": 200, "dados": respostas.pop_front()} if not respostas.is_empty() else {"codigo": 0, "dados": {}}
	return pedidos


static func rodar(sim) -> Array:
	_p = []
	var antes := {"acc_name": sim.acc_name, "state": sim.state}
	var supa := {"transporte": sim.supabase.transporte, "sessao": sim.supabase.sessao}
	sim.acc_name = "Saint"
	sim.state = "hub"
	GUILD.limpar(sim)
	_nome_e_rede(sim)
	_janela(sim)
	_quedas(sim)
	GUILD.limpar(sim)
	UIH.GUILD.aberto = false
	for k in antes:
		sim.set(k, antes[k])
	for k in supa:
		sim.supabase.set(k, supa[k])
	print("   guild: ok = ", _p.is_empty())
	return _p


static func _nome_e_rede(sim) -> void:
	if GUILD.nome("AOA", "Saint") != "[AOA] Saint" or GUILD.nome("", "Saint") != "Saint":
		_falha("nome com tag errado: %s" % GUILD.nome("AOA", "Saint"))
	for par in [["aoa", "AOA"], [" X1 ", "X1"], ["A", ""], ["ABCDEF", ""], ["A]B", ""], ["ÁB", ""], [7, ""], [null, ""]]:
		if VAL.limpar_tag(par[0]) != par[1]:
			_falha("tag vinda da rede: %s virou '%s'" % [str(par[0]), VAL.limpar_tag(par[0])])
	var m = load("res://nucleo/lutador.gd").new()
	m.pname = "Saint"
	m.guild_tag = "AOA"
	if m.nome_tela() != "[AOA] Saint" or m.pname != "Saint":
		_falha("lutador com nome errado: %s" % m.nome_tela())
	if "guild_tag" in sim.net.SKIP:
		_falha("a tag não vai no snapshot da partida")
	sim.acc_guild = "AOA"
	if sim.net.my_info()["guild"] != "AOA":
		_falha("a tag não vai para a sala")
	var loading: Array = load("res://nucleo/dados_loading.gd").da_partida({"mode": "treino", "acc_name": "Saint", "acc_guild": "AOA", "my_cls": "war"})["jogadores"]
	if loading[0]["guild"] != "AOA" or loading[0]["n"] != "Saint":
		_falha("loading sem a tag")
	var sel = load("res://rede/selecao_herois.gd").new()
	sel.iniciar([{"id": 1, "n": "Saint", "guild": "AOA", "team": 0}, {"id": 2, "n": "Nara", "guild": "LUA", "team": 1}], ["war"], 30.0)
	var pub: Dictionary = sel.publico(0)
	if pub["jogadores"][0]["guild"] != "AOA" or pub["inimigos_resumo"][0]["guild"] != "LUA":
		_falha("seleção de heróis sem a tag")
	var chat = load("res://rede/chat.gd").new()
	var j := {1: {"n": "Saint", "team": 0, "guild": "AOA"}, 2: {"n": "Nara", "team": 1, "guild": ""}}
	if sim.UICHAT.linha(chat.receber(1, "geral", "oi", "", j, 0.0)["msg"]) != "[AOA] Saint: oi":
		_falha("chat sem a tag antes do nome")
	if sim.UICHAT.linha(chat.receber(2, "geral", "opa", "", j, 5.0)["msg"]) != "Nara: opa":
		_falha("chat de quem não tem guild mudou")
	sim.acc_guild = ""


static func _janela(sim) -> void:
	var J = UIH.GUILD
	var pedidos := _servidor(sim, [_sem(), _com("lider"), {"ok": false, "motivo": "jogador_nao_existe"}, _com("lider"), _com("lider"), _sem()])
	J.abrir(sim)
	if UIH.janela(sim) != J or GUILD.estado != "ok" or sim.acc_guild != "":
		_falha("janela não abriu sem guild")
	if UIH.D.convites_guild() != 1:
		_falha("convite recebido não aparece no rodapé")
	J.click(sim, J.acao_rect(0, 1).get_center())                # aceitar
	if pedidos[-1] != ["guild_responder", {"p_guild": "g1", "p_aceitar": true}] or sim.acc_guild != "AOA":
		_falha("aceitar o convite não pôs a tag: %s" % str(pedidos[-1]))
	UIH.CAMPOS.de(sim, "guild_convite").text = "Ninguem"
	J.click(sim, J.convidar_rect().get_center())
	if pedidos[-2][0] != "guild_convidar" or UIH.CAMPOS.texto(sim, "guild_convite") != "Ninguem" or sim.acc_guild != "AOA":
		_falha("convite recusado apagou o que foi digitado ou a tag")
	UIH.CAMPOS.limpar(sim, "guild_convite")
	var n := pedidos.size()
	J.click(sim, J.acao_rect(1, 0).get_center())                # expulsar pede certeza
	if pedidos.size() != n:
		_falha("expulsou com um clique só")
	J.click(sim, J.acao_rect(1, 0).get_center())
	if pedidos[-1] != ["guild_expulsar", {"p_conta": "b"}]:
		_falha("o segundo clique não expulsou")
	J.click(sim, J.sair_rect().get_center())
	J.click(sim, J.sair_rect().get_center())
	if pedidos[-1][0] != "guild_sair" or sim.acc_guild != "":
		_falha("sair da guild não tirou a tag")
	# cada cargo só vê os botões que pode usar
	for caso in [["lider", 3], ["oficial", 1], ["membro", 0]]:
		GUILD.dados = _com(caso[0])
		if GUILD.acoes(GUILD.dados["membros"][1], EU).size() != caso[1] or not GUILD.acoes(GUILD.dados["membros"][0], EU).is_empty():
			_falha("botões errados para o cargo %s" % caso[0])
	for r in [J.PAINEL, UIH.JOGAR.rodape_rect(4)]:
		if not Rect2(0, 0, 960, 600).encloses(r):
			_falha("%s sai da tela" % str(r))


static func _quedas(sim) -> void:
	_servidor(sim, [_com("membro")])
	GUILD.limpar(sim)
	GUILD.carregar(sim)
	GUILD.carregar(sim)                                         # rede caiu: a última resposta continua valendo
	if sim.acc_guild != "AOA" or GUILD.estado != "ok":
		_falha("queda de rede apagou a tag")
	sim.acc_name = "Outra"
	sim.supabase.sessao = {}
	GUILD.carregar(sim)
	if sim.acc_guild != "" or GUILD.tem() or GUILD.estado != "sem_conta":
		_falha("a tag passou para outra conta")
