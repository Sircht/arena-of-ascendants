extends RefCounted
# Configurações: uma aba por categoria (a de admin só para quem tem cargo), lista única vinda de data/configuracoes.json, % ao lado de todo ajuste contínuo,
# arrastar muda na hora, salvar e reabrir volta igual; no Dojo o ESC abre só a aba do Dojo.

const CFG := preload("res://interface/ui_config.gd")
const UIPA := preload("res://interface/ui_pause.gd")
const GUARDAR := ["state", "mode", "pause_open", "pause_page", "pick_open", "settings", "accounts", "slider_ativo",
	"view_zoom_target", "dojo_ult_cheia", "tr_god", "tr_nocd", "dojo_inimigo_modo", "P", "my_cls", "hub_tab",
	"acc_name", "admin_cargo_servidor"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Configurações: " + s)
	var antes := {}
	var aba_antes: String = CFG.aba
	for k in GUARDAR:
		antes[k] = sim.get(k)
	_dados(falha)
	_abas(sim, falha)
	_geral(sim, falha)
	_graficos(sim, falha)
	_dojo(sim, falha)
	CFG.aba = aba_antes
	for k in GUARDAR:
		sim.set(k, antes[k])
	UIPA.apply(sim)
	return problemas


# cada linha uma vez só, com tipo, texto e padrão
static func _dados(falha: Callable) -> void:
	var vistas := {}
	var lista: Array = []
	for grupo in CFG.dados()["grupos"]:
		lista.append_array(grupo["linhas"])
	for id in lista + CFG.dados()["dojo"]:
		if vistas.has(id):
			falha.call("controle duplicado " + id)
		vistas[id] = true
		if not str(CFG.info(id).get("tipo", "")) in ["porcento", "liga", "opcoes", "botao", "info"]:
			falha.call("controle sem tipo " + id)
		if CFG.TX.t("config.linhas." + id).begins_with("config."):
			falha.call("controle sem texto " + id)
		if id in lista and not CFG.info(id)["tipo"] in ["botao", "info"] and id != "idioma" and not CFG.padroes().has(id):
			falha.call("controle sem padrão " + id)


# a faixa troca de aba no clique; admin só aparece com cargo e some se o cargo sair
static func _abas(sim, falha: Callable) -> void:
	sim.state = "hub"
	sim.pause_open = true
	sim.pause_page = "config"
	sim.admin_cargo_servidor = ""
	var ids := func(l): return l["id"]
	sim.acc_name = "Jogador"
	if "admin" in CFG.abas(sim.admin_tem_cargo()).map(ids):
		falha.call("jogador comum vê a aba Admin")
	for conta in ["Saint", "Jogador"]:
		sim.acc_name = conta
		sim.admin_cargo_servidor = "" if conta == "Saint" else "moderador"
		if not "admin" in CFG.abas(sim.admin_tem_cargo()).map(ids):
			falha.call("quem tem cargo não vê a aba Admin (%s)" % conta)
	var p := UIPA.painel(sim, "config")
	var lista := CFG.abas(true)
	for i in range(lista.size()):
		UIPA.click(sim, CFG.aba_rect(UIPA.origem_lista(sim), i).get_center())
		if CFG.aba != lista[i]["id"]:
			falha.call("clique não abriu a aba " + lista[i]["id"])
		var linhas := UIPA.linhas(sim)
		if linhas.map(ids) != lista[i]["linhas"]:
			falha.call("aba %s com linhas trocadas" % lista[i]["id"])
		for l in linhas:
			if not p.grow(-20.0).encloses(l["r"]) or l["r"].end.y > UIPA.buttons(sim)[0][0].position.y:
				falha.call("linha %s fora do painel" % l["id"])
		if not ResourceLoader.exists(CFG.C.DIR_ICONES + lista[i]["icone"] + ".svg"):
			falha.call("aba sem ícone " + lista[i]["id"])
	sim.admin_cargo_servidor = ""   # perdeu o cargo com a aba de admin aberta
	if CFG.aberta(sim.admin_tem_cargo())["id"] == "admin":
		falha.call("aba Admin continuou aberta sem cargo")


# todas as linhas, aba por aba: chama f(linha) com a aba dela aberta
static func _cada_linha(sim, f: Callable) -> void:
	for grupo in CFG.abas():
		CFG.aba = grupo["id"]
		for l in UIPA.linhas(sim):
			f.call(l)


static func _mouse(sim, tipo: String, pos: Vector2) -> void:
	var ev: InputEventMouse
	if tipo == "move":
		ev = InputEventMouseMotion.new()
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = tipo == "aperta"
	ev.position = sim.get_canvas_transform() * pos
	sim._input(ev)


static func _tecla(sim, code: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	sim._input(ev)


# arrasta de verdade cada ajuste contínuo, fecha, lê o arquivo de novo e confere
static func _geral(sim, falha: Callable) -> void:
	var arq := "user://teste_config_%d.cfg" % OS.get_process_id()
	sim.accounts = sim.ACC.new(arq)
	sim.settings = {}
	UIPA.load_settings(sim)
	sim.state = "login"
	sim.pause_open = true
	sim.pause_page = "config"
	var esperado := {}
	_cada_linha(sim, func(l):
		if l["tipo"] != "porcento":
			return
		var r: Rect2 = CFG.trilho_de(l)
		_mouse(sim, "aperta", r.get_center())
		var meio: int = CFG.porcento(sim, l["id"])
		_mouse(sim, "move", r.position + Vector2(r.size.x * 0.3, 40.0))
		var pct: int = CFG.porcento(sim, l["id"])
		if pct >= meio:
			falha.call("%% de %s não mudou enquanto arrastava (%d, %d)" % [l["id"], meio, pct])
		_mouse(sim, "solta", r.position)
		if CFG.porcento(sim, l["id"]) != pct or sim.slider_ativo != "":
			falha.call("soltar mudou ou prendeu " + l["id"])
		esperado[l["id"]] = pct)
	if esperado.size() < 7:
		falha.call("faltam ajustes com porcentagem: " + str(esperado.keys()))
	_cada_linha(sim, func(l):
		if l["tipo"] == "liga" and l["id"] != "tela_cheia":
			var era: bool = CFG.valor(sim, l["id"])
			UIPA.click(sim, l["c"].get_center())
			if CFG.valor(sim, l["id"]) == era:
				falha.call("interruptor não mudou " + l["id"])
			esperado[l["id"]] = not era)
	# reabrir o jogo
	sim.accounts = sim.ACC.new(arq)
	sim.settings = {}
	UIPA.load_settings(sim)
	sim.view_zoom_target = float(sim.accounts.cf.get_value("meta", "zoom", 0.0))
	for id in esperado:
		var volta = CFG.porcento(sim, id) if esperado[id] is int else CFG.valor(sim, id)
		if volta != esperado[id]:
			falha.call("%s não voltou igual ao reabrir (%s, %s)" % [id, esperado[id], volta])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))


# nível pronto manda em todas as opções; mexer em uma só guarda as outras como estavam e vira manual
static func _graficos(sim, falha: Callable) -> void:
	var G := CFG.GRAFICOS
	var niveis: Dictionary = G.dados()["niveis"]
	var na_aba: Array = CFG.dados()["grupos"].filter(func(x): return x["id"] == "graficos")[0]["linhas"]
	for n in niveis:
		if niveis[n].keys() != niveis["media"].keys():
			falha.call("nível %s não diz o valor de todas as opções" % n)
		for id in niveis[n]:
			if not id in na_aba:
				falha.call("opção de gráficos sem linha na aba: " + id)
			if CFG.info(id)["tipo"] == "opcoes" and not niveis[n][id] in CFG.info(id)["opcoes"]:
				falha.call("nível %s usa opção que não existe em %s" % [n, id])
	sim.settings = CFG.padroes().duplicate()
	CFG.mudar(sim, "qualidade", "baixa")
	for id in niveis["baixa"]:
		if CFG.valor(sim, id) != niveis["baixa"][id] or G.em_uso(id) != niveis["baixa"][id]:
			falha.call("qualidade baixa não mudou " + id)
	var antes: int = G.mudancas
	CFG.mudar(sim, "sombras", "completas")
	if CFG.valor(sim, "qualidade") != "manual" or G.em_uso("sombras") != "completas" or G.mudancas == antes:
		falha.call("mexer em uma opção não valeu na hora ou não virou manual")
	if G.em_uso("resolucao_3d") != niveis["baixa"]["resolucao_3d"] or G.em_uso("tecido"):
		falha.call("mexer em uma opção mudou as outras")
	if G.efeitos("camadas") >= 1.0:
		falha.call("poucos efeitos não reduz as camadas")
	CFG.mudar(sim, "qualidade", "alta")
	if G.em_uso("resolucao_3d") != 1.0 or G.efeitos("camadas") != 1.0:
		falha.call("qualidade alta não voltou tudo")


static func _dojo(sim, falha: Callable) -> void:
	sim.pause_open = false
	sim.pick_open = false
	sim.mode = "treino"
	sim.start_training()
	_tecla(sim, KEY_ESCAPE)
	if not sim.pause_open or sim.pause_page != "dojo":
		falha.call("ESC no Dojo não abriu a aba do Dojo")
		return
	var ids: Array = UIPA.linhas(sim).map(func(l): return l["id"])
	if not "dojo_ult" in ids or not "dojo_heroi" in ids:
		falha.call("aba do Dojo sem ult cheia ou troca de herói")
	sim.P[0].ult = 0.0
	sim.dojo_ult_cheia = false
	for l in UIPA.linhas(sim):
		if l["id"] == "dojo_ult":
			_mouse(sim, "aperta", l["c"].get_center())
	if not sim.dojo_ult_cheia or sim.P[0].ult != 100.0:
		falha.call("ult cheia não encheu a ult")
	_tecla(sim, KEY_ESCAPE)
	if sim.pause_open or sim.state != "play" or sim.mode != "treino":
		falha.call("ESC não fechou a aba do Dojo ou saiu do treino")
	_tecla(sim, KEY_H)
	if not sim.pick_open or sim.pause_open:
		falha.call("H não abriu a escolha de herói")
	var outro: String = "atlas" if sim.my_cls != "atlas" else "war"
	sim.UIP.choose(sim, outro)
	sim.UIP.confirm(sim)
	if sim.pick_open or sim.P[0].cls != outro:
		falha.call("H não trocou de herói")
	_tecla(sim, KEY_ESCAPE)
	_tecla(sim, KEY_H)
	if not sim.pick_open or sim.pause_open:
		falha.call("H com a aba aberta não abriu a escolha de herói")
