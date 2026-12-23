extends RefCounted
# Simulador do Dojo (nucleo/dojo.gd): trazer herói com vida e defesas reais, medidor de dano,
# carga suprema e dummies aliados e inimigos.

const DOJO := preload("res://nucleo/dojo.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Simulador do Dojo: " + s)
	var antes := {}
	for campo in ["mode", "match_vs", "state", "P", "my_cls", "tr_god", "tr_nocd", "dojo_ult_cheia", "dojo_inimigo_modo",
			"dojo_sim_cls", "dojo_sim_skin", "pick_open", "pause_open", "obstacles", "gtime"]:
		antes[campo] = sim.get(campo)
	sim.mode = "treino"
	sim.match_vs = "treino"
	sim.my_cls = "war"
	sim.dojo_sim_cls = ""
	sim.dojo_sim_skin = ""
	sim.dojo_ult_cheia = false
	sim.dojo_inimigo_modo = "parado"
	sim.start_training()
	_times(sim, falha)
	_trazer(sim, falha)
	_medidor(sim, falha)
	_carga(sim, falha)
	_terminal(sim, falha)
	for campo in antes:
		sim.set(campo, antes[campo])
	return problemas


static func _times(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var palha: Array = sim.P.filter(func(m): return m.dummy and not m.dojo_sim)
	var aliados: Array = palha.filter(func(m): return m.team == eu.team)
	if aliados.is_empty() or aliados.size() == palha.size():
		falha.call("faltou dummy aliado ou dummy inimigo")
	for a in aliados:
		if a in sim.enemies(eu):
			falha.call("dummy aliado conta como inimigo: o golpe do jogador acertaria nele")
	# bonecos atacando: o aliado fica quieto
	sim.dojo_inimigo_modo = "atacando"
	for a in aliados:
		a.x = eu.x + 40.0
		a.y = eu.y
		sim.dummy_ai(a)
		if a.fire:
			falha.call("dummy aliado atacou o jogador")
		a.x = a.dhome.x
		a.y = a.dhome.y
	sim.dojo_inimigo_modo = "parado"
	# empurrado, volta para casa
	var b = palha[0]
	b.x = b.dhome.x + 60.0
	b.dlast_t = -99.0
	sim.dummy_ai(b)
	if b.mx >= 0.0:
		falha.call("dummy empurrado não volta para o lugar dele")
	b.x = b.dhome.x


static func _trazer(sim, falha: Callable) -> void:
	for cls in sim.ORDER:
		DOJO.trazer(sim, cls)
		var m = DOJO.boneco_simulado(sim)
		if m == null or m.cls != cls or m.maxhp != float(sim.CLS[cls]["hp"]) or m.hp != m.maxhp:
			falha.call("%s não veio com a vida dele" % cls)
			continue
		if sim.P.filter(func(o): return o.dojo_sim).size() != 1:
			falha.call("ficou mais de um herói na plataforma")
		if not m in sim.enemies(sim.P[0]):
			falha.call("%s simulado não é inimigo do jogador" % cls)
		# o dano que entra passa pela defesa do herói escolhido
		var r: Dictionary = sim.dmg(m, 100.0, sim.P[0], {"src": "b", "tipo_dano": "fisico", "sem_escala": true, "snd": ""})
		var defesa := maxf(0.0, float(sim.BAL[cls]["defesa_fisica"]) - float(sim.BAL["war"].get("penetracao_fisica", 0.0)))   # Valeron fura um pouco
		var k := float(sim.gv("constante_defesa", 100.0))
		if absf(float(r["aplicado"]) - 100.0 * k / (k + defesa)) > 0.1:
			falha.call("%s tomou %.1f de 100: não usou a defesa dele" % [cls, r["aplicado"]])
	DOJO.trazer(sim, "atlas", "beta")
	if sim.SKINS_HEROI.na_luta(sim, DOJO.boneco_simulado(sim)) != "beta":
		falha.call("skin escolhida não vai para o herói simulado")


static func _medidor(sim, falha: Callable) -> void:
	DOJO.trazer(sim, "mag")
	var m = DOJO.boneco_simulado(sim)
	var o := {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true, "snd": ""}
	sim.gtime = 100.0
	sim.dmg(m, 100.0, sim.P[0], o)
	sim.gtime = 101.0
	sim.dmg(m, 300.0, sim.P[0], o)
	if m.dtotal != 400.0 or m.dbig != 300.0 or m.dgolpes != 2 or m.dqueda_t >= 0.0:
		falha.call("medidor errou a conta: total %s, maior %s, golpes %s" % [m.dtotal, m.dbig, m.dgolpes])
	sim.gtime = 102.5
	sim.dmg(m, m.maxhp, sim.P[0], o)
	if absf(m.dqueda_t - 2.5) > 0.01 or m.hp != m.maxhp or m.dgolpes != 3:
		falha.call("queda errada: %s s, vida %s, golpes %s" % [m.dqueda_t, m.hp, m.dgolpes])
	sim.gtime = 103.0
	sim.dmg(m, 50.0, sim.P[0], o)
	if m.dtotal != 50.0 or m.dgolpes != 1 or m.dqueda_t >= 0.0:
		falha.call("sequência nova não zerou o medidor depois da queda")
	sim.gtime = 120.0
	sim.training_step()
	if m.hp != m.maxhp:
		falha.call("herói simulado não curou depois da pausa")
	sim.dmg(m, 70.0, sim.P[0], o)
	if m.dtotal != 70.0:
		falha.call("sequência nova não zerou o medidor depois da pausa")


static func _carga(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var c := DOJO.ponto(sim, DOJO.bloco(sim, "carga_suprema"))
	eu.dash = 0.0
	eu.lock = 0.0
	sim.dojo_carga_t = 0.0
	eu.ult = 10.0
	eu.x = c.x + 200.0
	eu.y = c.y
	DOJO.passo(sim)
	if eu.ult != 10.0:
		falha.call("carga suprema encheu a ult de longe")
	eu.x = c.x
	eu.cd["r"] = 30.0
	DOJO.passo(sim)
	if not sim.ult_ready(eu) or sim.dojo_carga_t <= 0.0:
		falha.call("carga suprema não deixou a ult pronta na hora")
	eu.ult = 0.0
	DOJO.passo(sim)
	if eu.ult != 0.0:
		falha.call("carga suprema não respeitou a recarga")
	for i in range(int(3.0 / sim.DT)):
		DOJO.passo(sim)
	if eu.ult != 100.0:
		falha.call("carga suprema não voltou depois da recarga")


static func _terminal(sim, falha: Callable) -> void:
	var eu = sim.P[0]
	var t := DOJO.ponto(sim, DOJO.bloco(sim, "simulador"))
	# o jogador só chega até a borda do tatame: dali o terminal tem que funcionar
	eu.x = t.x
	eu.y = sim.CENTER.y - float(sim.dojo_cfg()["mapa"]["tatame_profundidade_m"]) * 12.0 + 14.0
	if not DOJO.perto_terminal(sim):
		falha.call("terminal fora do alcance de quem está dentro do tatame")
	_tecla(sim, DOJO.TECLA)
	if not sim.pick_open or sim.pick_alvo != "simulador":
		falha.call("F no terminal não abriu a escolha do simulador")
	var meu: String = eu.cls
	sim.UIP.choose(sim, "brom")
	sim.UIP.confirm(sim)
	if sim.pick_open or DOJO.boneco_simulado(sim).cls != "brom" or sim.P[0].cls != meu:
		falha.call("a escolha do simulador não trouxe o herói ou trocou o do jogador")
	eu.x = sim.CENTER.x
	eu.y = sim.CENTER.y
	_tecla(sim, DOJO.TECLA)
	if sim.pick_open:
		falha.call("F longe do terminal abriu o simulador")
	sim.pick_open = false


static func _tecla(sim, codigo: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	sim._input(ev)
