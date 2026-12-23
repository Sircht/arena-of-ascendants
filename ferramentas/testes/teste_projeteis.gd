extends RefCounted
# Projéteis: origem na mão, direção para o ponto da mira, colisão varrida e
# esfera de energia redonda (sem atlas duplicado parado e sem quadradinho).


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Projéteis: " + s)
	var salvo_p: Array = sim.P.duplicate()
	var salvo_proj: Array = sim.proj.duplicate()
	var salvo_obs: Array = sim.obstacles.duplicate()
	var salvo_obs_tiro: Array = sim.obstacles_tiro.duplicate()
	var a = sim.make_fighter("dk", sim.CENTER.x - 100.0, false)
	var b = sim.make_fighter("war", sim.CENTER.x + 100.0, true)
	a.team = 0
	b.team = 1
	a.y = sim.CENTER.y
	b.y = sim.CENTER.y
	a.inv = 0.0
	b.inv = 0.0
	a.mods = {}
	b.mods = {}
	sim.P = [a, b]
	sim.proj = []
	sim.obstacles = []
	sim.obstacles_tiro = []

	# 1. origem na mão (frente + lado) e reta passando pelo ponto mirado
	a.ax = a.x + 240.0
	a.ay = a.y + 80.0
	a.f = 0.0  # direção velha de propósito: a mira atual manda
	sim.shoot(a, {"velocidade": 650.0, "alcance": 400.0, "raio": 12.0, "dano": 10.0}, 0.0, {"col": Color(0.72, 0.4, 1.0)}, "b")
	if sim.proj.size() != 1:
		falha.call("tiro não nasceu")
	else:
		var p: Dictionary = sim.proj[0]
		var origem := Vector2(float(p["x"]), float(p["y"]))
		if origem.distance_to(Vector2(a.x, a.y)) < 20.0:
			falha.call("origem no centro do corpo, não na mão")
		var erro: float = sim.distancia_segmento(a.ax, a.ay, origem.x, origem.y,
			origem.x + float(p["vx"]), origem.y + float(p["vy"]))
		if erro > 0.5:
			falha.call("reta do tiro passa %.1f px longe do cursor" % erro)
		if not p.has("id"):
			falha.call("projétil sem id para previsão de rede")

	# 2. colisão varrida: passo rápido atravessando o corpo ainda acerta
	sim.proj = []
	sim.gtime += sim.DT
	b.x = a.x + 60.0
	b.y = a.y
	var hp0: float = b.hp
	sim.spawn_proj(a, 0.0, 6000.0, 500.0, 6.0, 10.0, {"origem_x": a.x, "origem_y": a.y, "src": "b"})
	sim.step_proj()
	if b.hp >= hp0:
		falha.call("projétil rápido tunelou pelo corpo sem acertar")

	# 3. parede fina no caminho também para o tiro rápido
	sim.proj = []
	sim.gtime += sim.DT
	sim.obstacles = [Rect2(a.x + 34.0, a.y - 30.0, 4.0, 60.0)]
	sim.obstacles_tiro = sim.obstacles.duplicate()
	sim.spawn_proj(a, 0.0, 6000.0, 500.0, 6.0, 10.0, {"origem_x": a.x, "origem_y": a.y, "src": "b"})
	sim.step_proj()
	if not sim.proj.is_empty():
		falha.call("projétil rápido tunelou pela parede fina")
	sim.obstacles = []
	sim.obstacles_tiro = []

	# 4. visual: único atlas pintado, sem render procedural ou atlas paralelo
	var main_txt := FileAccess.get_file_as_string("res://main.gd")
	var fx_txt := FileAccess.get_file_as_string("res://mundo/fx.gd")
	if main_txt.contains("_desenhar_esfera_energia") or not main_txt.contains("proj_visual.desenhar"):
		falha.call("render legado ainda presente ou arte modular ausente")
	if fx_txt.contains("partícula em pixel: quadradinho"):
		falha.call("partícula quadradinha ainda no fx")
	for fn in ["res://herois/skills_dk.gd", "res://herois/skills_arc.gd", "res://herois/skills_mag.gd"]:
		if FileAccess.get_file_as_string(fn).contains("atlas_frente"):
			falha.call("atlas duplicado do projétil ainda em " + fn)
	if FileAccess.get_file_as_string("res://herois/skills_dk.gd").contains("orbe_roxo"):
		falha.call("textura deslocada do orbe ainda no Nyxar")

	# 5. cartas de tamanho (Bolhas Gigantes): a arte cresce o mesmo que o acerto, também para o convidado
	var bolhas: float = float(sim.card_by_id("bolhas")["efeitos"]["tamanho_projetil"])
	for par in [["arc", "b"], ["mag", "q"], ["dk", "b"]]:   # o básico do Boreas não é projétil: vale a Lança (Q)
		var cls: String = par[0]
		var h = sim.make_fighter(cls, sim.CENTER.x, false)
		h.ax = h.x + 240.0
		h.ay = h.y
		var tiros: Array = []
		for bonus in [0.0, bolhas]:
			h.mods = {"tamanho_projetil": bonus} if bonus > 0.0 else {}
			sim.proj = []
			sim.gtime += sim.DT
			sim.shoot(h, sim.sk(h, par[1]), 0.0, {}, par[1])
			# o mesmo caminho da rede (enc) e da apresentação (amostra)
			tiros.append(sim.proj_visual.amostra(sim.net.enc(sim.proj[0], {})))
		var acerto: float = float(tiros[1]["r"]) / float(tiros[0]["r"])
		var arte: float = sim.proj_visual.escala_do_raio(tiros[1]) / sim.proj_visual.escala_do_raio(tiros[0])
		if not is_equal_approx(acerto, 1.0 + bolhas):
			falha.call("%s: Bolhas Gigantes mudou o acerto em %.2f (esperado %.2f)" % [cls, acerto, 1.0 + bolhas])
		if not is_equal_approx(arte, acerto):
			falha.call("%s: Bolhas Gigantes cresce %.2f no acerto e %.2f no desenho" % [cls, acerto, arte])

	sim.P = salvo_p
	sim.proj = salvo_proj
	sim.obstacles = salvo_obs
	sim.obstacles_tiro = salvo_obs_tiro
	if problemas.is_empty():
		print("   projeteis: mao, mira, colisao varrida e visual unico ok")
	return problemas
