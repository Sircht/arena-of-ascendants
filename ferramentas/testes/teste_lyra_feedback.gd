extends RefCounted
# Lyra e feedback de combate: mira antes do corpo, tiro andando, dash cancela,
# hit confirm, Q marcadora, armadilha sensor, ult legivel, tracer, pegada e
# zona so visual. Numeros em data/feedback_combate.json.

const STEP := 1.0 / 30.0
const FB := preload("res://combate/feedback.gd")


static func _lutador(sim, cls: String, team: int, x: float, y: float):
	var m = sim.make_team_fighter(cls, team, 0)
	m.x = x
	m.y = y
	m.ax = x + 200.0
	m.ay = y
	m.f = 0.0
	m.mira_f = 0.0
	m.corpo_f = 0.0
	m.mx = 0.0
	m.my = 0.0
	m.peer = 99
	m.mods = {}
	return m


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Lyra feedback: " + s)
	var estado_antes: String = sim.state
	var mode_antes: String = sim.mode
	sim.mode = "3x3"
	sim.state = "play"
	sim.DT = STEP
	sim.areas.clear()
	sim.proj.clear()
	sim.traps.clear()
	sim.pegadas.clear()
	sim.txt.clear()
	var c: Vector2 = sim.CENTER
	var lyra = _lutador(sim, "arc", 0, c.x, c.y)
	var foe = _lutador(sim, "war", 1, c.x + 120.0, c.y)
	sim.P = [lyra, foe]

	# campos novos vao no snapshot da rede
	for campo in ["mira_f", "corpo_f", "lyra_marca_t", "lyra_marca_time"]:
		if not campo in sim.net.fields():
			falha.call(campo + " fora do snapshot da rede")

	# mira responde na hora, corpo gira atras com teto
	lyra.ax = lyra.x
	lyra.ay = lyra.y + 200.0
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	if absf(sim.adiff(lyra.mira_f, PI * 0.5)) > 0.01:
		falha.call("mira_f nao respondeu na hora")
	if absf(sim.adiff(lyra.corpo_f, PI * 0.5)) < 0.05:
		falha.call("corpo virou junto com a mira, sem atraso")
	if lyra.corpo_f <= 0.0:
		falha.call("corpo nao comecou a girar atras da mira")

	# tiro andando: carregar nao lentifica a Lyra
	lyra.ax = lyra.x + 200.0
	lyra.ay = lyra.y
	lyra.mx = 1.0
	lyra.my = 0.0
	lyra.ch = 0.5
	var x0: float = lyra.x
	sim.andar(lyra, 0.5)
	var esperado: float = float(sim.CLS["arc"]["spd"]) * 0.5
	if lyra.x - x0 < esperado * 0.92:
		falha.call("carregar lentificou a Lyra andando")
	lyra.ch = 0.0
	lyra.mx = 0.0

	# disparar planta os pes: basico e Q travam movimento, mira andando nao
	lyra.cd["b"] = 0.0
	lyra.lock = 0.0
	lyra.sx = 1.0
	lyra.ch = 0.2
	lyra.fire = false
	sim.SK["arc"].basic_shot(sim, lyra)
	if lyra.lock <= 0.0 or lyra.lmv != 0.0 or lyra.sx != 0.0:
		falha.call("basico nao plantou os pes da Lyra")
	lyra.mx = 1.0
	x0 = lyra.x
	sim.andar(lyra, 0.2)
	if absf(lyra.x - x0) > 0.01:
		falha.call("Lyra andou durante a trava do basico")
	lyra.lock = 0.0
	lyra.cd["q"] = 0.0
	lyra.sx = 1.0
	sim.SK["arc"].q_pierce(sim, lyra)
	if lyra.lock <= 0.0 or lyra.lmv != 0.0 or lyra.sx != 0.0:
		falha.call("Q nao plantou os pes da Lyra")
	x0 = lyra.x
	sim.andar(lyra, 0.2)
	if absf(lyra.x - x0) > 0.01:
		falha.call("Lyra andou durante a trava do Q")
	lyra.lock = 0.0
	lyra.mx = 0.0

	# dash cancela mira aberta, carga e sequencia
	lyra.aim = "q"
	lyra.ch = 0.7
	lyra.lock = 0.3
	sim.set_sp(lyra, ["pierce2"], 0.4)
	lyra.cd["s"] = 0.0
	sim.do_shift(lyra)
	if lyra.aim != "" or lyra.ch != 0.0 or lyra.lock != 0.0 or "pierce2" in lyra.seq:
		falha.call("dash nao cancelou a acao em curso")
	if lyra.dash <= 0.0:
		falha.call("dash nao comecou depois de cancelar")
	lyra.dash = 0.0

	# hit confirm: X na mira, flash no alvo e numero com pop
	sim.acerto_x_t = 0.0
	sim.txt.clear()
	sim.dmg(foe, 80.0, lyra, {"src": "b"})
	if sim.acerto_x_t <= 0.0:
		falha.call("acerto do jogador nao ligou o X na mira")
	if foe.flash <= 0.0:
		falha.call("alvo nao piscou ao apanhar")
	var tem_pop := false
	for tx in sim.txt:
		if tx.get("numero", false) and float(tx.get("pop", 0.0)) > 0.2:
			tem_pop = true
	if not tem_pop:
		falha.call("numero de dano sem pop")

	# Q marcadora: projétil marca, time da Lyra enxerga longe, outro time nao ganha
	lyra.x = c.x
	lyra.y = c.y
	foe.x = c.x + 120.0
	foe.y = c.y
	foe.hp = foe.maxhp
	lyra.ax = foe.x
	lyra.ay = foe.y
	lyra.mira_f = 0.0
	lyra.cd["q"] = 0.0
	sim.proj.clear()
	# avanca o tempo: a Q da trava acima saiu neste mesmo instante e a trava
	# de projetil unico barraria um segundo disparo no mesmo gtime
	sim.gtime += STEP
	sim.SK["arc"].q_pierce(sim, lyra)
	if sim.proj.is_empty() or not sim.proj[0].get("marca_lyra", false):
		falha.call("Q nao saiu como marcadora")
	if sim.proj.is_empty() or sim.proj[0].get("pele") != "arc" or sim.proj[0].get("tracer_lyra", false):
		falha.call("Q nao saiu com a flecha/rastro unificados")
	for i in range(12):
		sim.step_proj()
		if foe.lyra_marca_t > 0.0:
			break
	if foe.lyra_marca_t <= 0.0 or foe.lyra_marca_time != 0:
		falha.call("Q acertou e nao marcou o alvo para o time da Lyra")
	foe.x = c.x + 900.0
	if not sim.seen_by(0, foe):
		falha.call("time da Lyra nao enxerga o marcado longe")
	foe.lyra_marca_t = 0.0

	# armadilha sensor: enxerga perto dela e revela quem pisar
	foe.x = c.x + 500.0
	foe.y = c.y
	foe.hp = foe.maxhp
	sim.traps = [{"o": lyra, "x": foe.x, "y": foe.y, "t": 2.0, "dead": false,
		"arm": 0.6, "rad": 50.0, "dmg": 10.0, "root": 1.0,
		"visao_raio": FB.num("armadilha_visao_raio_px", 170.0), "revela": 2.5}]
	if not sim.seen_by(0, foe):
		falha.call("armadilha sensor nao concedeu visao do local")
	sim.step_traps()
	if foe.reveal_t < 2.0:
		falha.call("quem pisou na armadilha nao ficou revelado")
	sim.traps.clear()

	# ult sem texto e sem barra: estado so carrega pronta e carga, icone avisa
	var e1: Dictionary = FB.estado_ult(73.0, 0.0, 40.0)
	var e2: Dictionary = FB.estado_ult(100.0, 0.0, 40.0)
	var e3: Dictionary = FB.estado_ult(0.0, 12.2, 40.0)
	if bool(e1["pronta"]) or not bool(e2["pronta"]) or bool(e3["pronta"]) or e2.has("texto"):
		falha.call("estado da ult errado ou com texto: %s %s %s" % [e1, e2, e3])
	var fonte_ui := FileAccess.get_file_as_string("res://interface/ui.gd")
	if fonte_ui.contains("ult_barra") or fonte_ui.contains("ULT PRONTA"):
		falha.call("HUD ainda tem barra ou texto de ult pronta")
	if not fonte_ui.contains("ult_som") or not fonte_ui.contains("ult_anel_pulso_px"):
		falha.call("HUD sem som curto e anel dourado da ult pronta")

	# tracer com snap e deserto no quadrante certo
	var pts: Array = FB.pontos_tracer(Vector2(100, 100), Vector2(600, 0), 72.0, 5.0)
	if pts.size() != 3 or pts[2] != Vector2(100, 100) or pts[0].x >= pts[2].x:
		falha.call("pontos do tracer errados")
	if not FB.no_deserto(c + Vector2(-100, 100), c) or FB.no_deserto(c + Vector2(100, 100), c):
		falha.call("quadrante do deserto errado")

	# pegada andando na areia
	lyra.x = c.x - 200.0
	lyra.y = c.y + 200.0
	lyra.ax = lyra.x + 200.0
	lyra.ay = lyra.y
	lyra.mx = 1.0
	lyra.my = 0.0
	lyra.dash = 0.0
	lyra.lock = 0.0
	sim.pegadas.clear()
	for i in range(30):
		sim.gtime += STEP
		sim.upd(lyra, STEP)
	if sim.pegadas.is_empty():
		falha.call("andar no deserto nao deixou pegada")
	lyra.mx = 0.0

	# Skilled Sniper: tiro rapido continua e bonus so cresce com a carga
	lyra.x = c.x
	lyra.y = c.y
	lyra.ax = lyra.x + 200.0
	lyra.ay = lyra.y
	lyra.mira_f = 0.0
	lyra.mx = 0.0
	lyra.my = 0.0
	lyra.lock = 0.0
	lyra.dash = 0.0
	lyra.cd["b"] = 0.0
	lyra.ch = 0.0
	lyra.tiro_carregado_carga = 0.0
	lyra.tiro_carregado_buf = 0.0
	lyra.mods = {"dano_tiro_carregado": 0.45, "alcance_tiro_carregado": 0.25, "precisao_tiro_carregado": 0.2}
	sim.proj.clear()
	lyra.fire = true
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	lyra.fire = false
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	if sim.proj.size() != 1 or lyra.ch != 0.0:
		falha.call("Skilled Sniper quebrou o tiro rapido sem carga cheia")
	elif float(sim.proj[0]["dmg"]) > 80.0:
		falha.call("bonus da Skilled Sniper entrou quase todo no tiro rapido")

	# soltar completo durante lock guarda no buffer e sai antes do Q guardado
	sim.proj.clear()
	lyra.cd["b"] = 0.0
	lyra.cd["q"] = 0.0
	lyra.ch = float(sim.sk(lyra, "b").get("carga_max", 1.0))
	lyra.fire = true
	lyra.fire_antes = true
	lyra.lock = 0.2
	lyra.fire = false
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	if not sim.proj.is_empty() or lyra.tiro_carregado_carga < 0.98 or lyra.ch != 0.0:
		falha.call("soltar completo durante animacao nao entrou no buffer")
	lyra.lock = 0.0
	lyra.pq = true
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	lyra.pq = false
	if sim.proj.size() != 1 or str(sim.proj[0].get("src", "")) != "b":
		falha.call("tiro completo guardado nao saiu antes do Q")
	else:
		var tiro = sim.proj[0]
		if absf(float(tiro["dmg"]) - 217.5) > 0.1 or absf(float(tiro["rng"]) - 525.0) > 0.1 or absf(Vector2(float(tiro["vx"]), float(tiro["vy"])).length() - 1560.0) > 0.1 or absf(float(tiro["r"]) - 6.6) > 0.1:
			falha.call("bonus completo da Skilled Sniper errado: dano %.1f alcance %.1f velocidade %.1f raio %.1f" % [float(tiro["dmg"]), float(tiro["rng"]), float(tiro["vx"]), float(tiro["r"])])

	# buffer vencido durante lock longo ainda nao engole o tiro completo
	sim.proj.clear()
	lyra.cd["b"] = 0.0
	lyra.ch = float(sim.sk(lyra, "b").get("carga_max", 1.0))
	lyra.fire_antes = true
	lyra.fire = false
	lyra.lock = 1.0
	for i in range(20):
		sim.gtime += STEP
		sim.upd(lyra, STEP)
	lyra.lock = 0.0
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	if sim.proj.size() != 1:
		falha.call("buffer vencido engoliu o tiro completo")

	# soltar incompleto durante lock zera e nao guarda progresso
	sim.proj.clear()
	lyra.cd["b"] = 0.0
	lyra.ch = 0.5
	lyra.fire_antes = true
	lyra.fire = false
	lyra.lock = 0.2
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	if lyra.ch != 0.0 or lyra.tiro_carregado_carga != 0.0 or not sim.proj.is_empty():
		falha.call("soltar incompleto guardou progresso da carga")
	lyra.lock = 0.0
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	if not sim.proj.is_empty():
		falha.call("carga incompleta cancelada virou tiro atrasado")
	lyra.fire = true
	sim.gtime += STEP
	sim.upd(lyra, STEP)
	if lyra.ch > STEP + 0.001:
		falha.call("proximo clique herdou progresso da carga incompleta")
	lyra.fire = false
	lyra.ch = 0.0
	lyra.mods = {}

	# zona: regra intacta, so leitura visual mudou
	var zona: Dictionary = sim.BAL.get("zona", {})
	if float(zona.get("duracao_total", 0.0)) != 90.0:
		falha.call("duracao da zona mudou")
	var fonte_main := FileAccess.get_file_as_string("res://main.gd")
	if not fonte_main.contains("draw_zona_vinheta") or not fonte_main.contains("acerto_x_t"):
		falha.call("main.gd sem vinheta da zona ou X de acerto")

	sim.state = estado_antes
	sim.mode = mode_antes
	return problemas
