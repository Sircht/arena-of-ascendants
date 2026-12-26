extends RefCounted
# Cérebro dos bots (nucleo/bot_decisao.gd): cada situação é um estado montado na mão e uma ação esperada.
# Confere também data/ia_bots.json e o modo "lutando" do Dojo.
# Rodar só este: godot --headless --path . -s res://ferramentas/testar_um.gd -- teste_bot_cerebro

const C := preload("res://nucleo/bot_decisao.gd")
const E := preload("res://nucleo/bot_estado.gd")
const TRACOS := ["troca", "alcance", "mobilidade", "burst", "controle"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Cérebro do bot: " + s)
	_dados(sim, falha)
	var p: Dictionary = C.perfil("dificil").duplicate()
	p["nocao_ult_inimiga"] = 1.0   # sem sorteio: o teste é sempre igual
	var espera := func(nome: String, e: Dictionary, acao: String):
		var d := C.decidir(e, p)
		if d["acao"] != acao:
			falha.call("%s: esperava %s, veio %s (%s, saldo %.2f)" % [nome, acao, d["acao"], d["motivo"], d["saldo"]])
	# recuo
	espera.call("vida baixa contra alvo cheio", _estado({"heroi": "arc", "longe": true, "vida": 0.15}, {}), "recuar")
	if C.decidir(_estado({"heroi": "arc", "longe": true, "vida": 0.15}, {"vida": 0.1, "dist": 90.0}), p)["acao"] == "recuar":
		falha.call("fugiu de um alvo quase caindo ao alcance")
	var tres := _estado({"heroi": "ves", "vida": 0.6}, {})
	for i in range(2):
		tres["inimigos"].append(_inimigo({"heroi": "war"}))
	espera.call("três contra um", tres, "recuar")
	espera.call("vantagem de vida", _estado({"vida": 1.0}, {"vida": 0.35}), "cacar")
	# zona
	var fora := _estado({}, {})
	fora["zona"] = {"ativa": true, "u": 1.1, "dentro": false, "margem": -50.0, "fecha_em": 0.0, "dano": 0.02, "centro": Vector2.ZERO}
	espera.call("fora da zona", fora, "zona")
	# buff
	var b := {"tipo": "regen", "pos": Vector2(90, 0), "dist": 90.0, "rival": INF, "rival_vida": 0.0, "seguro": true}
	var com := _estado({"vida": 0.5}, {"dist": 400.0})
	com["buffs"] = [b]
	if C.melhor_buff(com, p, 0.0) != b["pos"]:
		falha.call("ferido, ignorou cura livre a 90 px")
	com["buffs"] = [b.merged({"dist": 260.0, "rival": 30.0}, true)]
	if C.melhor_buff(com, p, -0.2) != Vector2.INF:
		falha.call("foi disputar, perdendo, um buff que o rival pega bem antes")
	com["buffs"] = [b.merged({"seguro": false}, true)]
	if C.melhor_buff(com, p, 0.0) != Vector2.INF:
		falha.call("foi atrás de buff fora da zona")
	# ult
	var so := _estado({}, {})
	if C.decidir(so, p)["ult"]:
		falha.call("gastou a ult em alvo sozinho e com vida cheia")
	so["agrupados"] = 3
	if not C.decidir(so, p)["ult"]:
		falha.call("guardou a ult com três inimigos agrupados")
	so["agrupados"] = 1
	so["ult_espera"] = 99.0
	if not C.decidir(so, p)["ult"]:
		falha.call("segurou a ult para sempre")
	# confronto e cartas
	var bom := ""
	var ruim := ""
	for h in sim.ORDER:
		if bom == "" or C.confronto("mag", h) > C.confronto("mag", bom):
			bom = h
		if ruim == "" or C.confronto("mag", h) < C.confronto("mag", ruim):
			ruim = h
	if C.peso_alvo("mag", bom, p) >= C.peso_alvo("mag", ruim, p):
		falha.call("não prefere o confronto bom ao ruim")
	var ctx := {"morre": 1.0, "atras": 0.0, "multidao": 0.0}
	if C.nota_carta({"roubo_de_vida": 0.1}, ctx, p) <= C.nota_carta({"dano": 0.1}, ctx, p):
		falha.call("quem só cai deveria preferir cura a dano")
	if not C.decidir(so, C.perfil("classico")).is_empty():
		falha.call("o perfil clássico não deveria decidir nada")
	_dojo(sim, falha)
	return problemas


static func _dados(sim, falha: Callable) -> void:
	var d: Dictionary = C.dados()
	var chaves: Array = C.perfil("dificil").keys()
	chaves.sort()
	for nome in ["facil", "normal", "dificil"]:
		var k: Array = C.perfil(nome).keys()
		k.sort()
		if k != chaves or chaves.is_empty():
			falha.call("ia_bots.json: perfil %s com campos diferentes do dificil" % nome)
	for h in sim.ORDER:
		for t in TRACOS:
			if not d["herois"].get(h, {}).has(t):
				falha.call("ia_bots.json: %s sem o traço %s" % [h, t])
		for o in sim.ORDER:
			if o != h and (not d["confrontos"].get(h, {}).has(o) or absf(C.confronto(h, o) + C.confronto(o, h)) > 0.011):
				falha.call("ia_bots.json: confronto %s x %s falta ou não é espelhado" % [h, o])
	for grupo in ["sobreviver", "agrupamento", "fuga", "dano"]:
		for k in d["cartas"].get(grupo, []):
			if not sim.CARD_INFO.has(k):
				falha.call("ia_bots.json: efeito de carta '%s' não existe" % k)


# o herói simulado sai do altar e briga; de volta a outro modo, volta ao lugar
static func _dojo(sim, falha: Callable) -> void:
	var guarda := {}
	for k in ["mode", "match_vs", "auto_play", "dojo_inimigo_modo", "dojo_bot", "dojo_sim_cls", "obstacles", "buffs", "tr_god", "P", "state"]:
		guarda[k] = sim.get(k)
	sim.mode = "treino"
	sim.match_vs = "treino"
	sim.auto_play = false
	sim.dojo_sim_cls = "war"
	sim.start_training()
	sim.dojo_bot = {}
	sim.dojo_acao("agressividade", 0.9)
	sim.dojo_acao("inimigo", "lutando")
	var m = sim.DOJO.boneco_simulado(sim)
	if float(sim.BOT.perfil(sim, m)["agressividade"]) != 0.9:
		falha.call("o controle do Dojo não chegou ao bot")
	var longe := 0.0
	for i in range(150):
		sim.tick(1.0 / 30.0)
		longe = maxf(longe, m.dhome.distance_to(Vector2(m.x, m.y)))
	if longe < 40.0:
		falha.call("no modo lutando o herói do Dojo não saiu do altar")
	sim.dojo_acao("inimigo", "parado")
	sim.tick(1.0 / 30.0)
	if m.dhome.distance_to(Vector2(m.x, m.y)) > 2.0:
		falha.call("o herói do Dojo não voltou ao altar")
	for k in guarda:
		sim.set(k, guarda[k])


static func _inimigo(muda: Dictionary) -> Dictionary:
	return {"heroi": "war", "pos": Vector2(100, 0), "dist": 100.0, "vida": 1.0, "longe": false, "alcance": 80.0,
		"prontas": 2, "ult_pronta": false, "parado": false, "em_mim": true}.merged(muda, true)


static func _estado(eu: Dictionary, alvo: Dictionary) -> Dictionary:
	var f := _inimigo(alvo)
	return {"heroi": "war", "pos": Vector2.ZERO, "vida": 1.0, "escudo": 0.0, "longe": false, "alcance": 80.0, "prontas": 2,
		"dash_pronto": true, "ult_pronta": true, "ult_espera": 0.0, "pocao_pronta": true, "transformado": false,
		"zona": E.SEM_ZONA, "cartas": [], "efeitos": {}, "pontos": 0, "tem_buff_dano": false, "tem_buff_vel": false,
		"tem_regen": false, "alvo": f, "inimigos": [f], "aliados": [], "inimigos_na_zona": 0, "buffs": [],
		"agrupados": 1, "alvo_coroa": false}.merged(eu, true)
