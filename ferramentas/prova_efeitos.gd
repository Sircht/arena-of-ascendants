extends SceneTree
# Prova de skill com VFX + SFX: câmera real da partida, skills acionadas pelo caminho do teclado.
# Grava os quadros e anota cada som que o jogo tocou (arquivo, volume, tom, instante) e cada camada
# de efeito. Depois ferramentas/montar_prova_efeitos.py faz o GIF, o MP4 COM ÁUDIO e a tabela de sincronia.
#
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/prova_efeitos.gd -- <pasta> <heroi> <cenas> [opções]
#   cenas (vírgula): idle, corrida, giro, basico, q, qqq, e, r, rr, shift, luta, multidao
#     ou uma receita direto: daiken/q1, exemplo/area, exemplo/embalo
#   opções: dojo | n=60 (lutadores) | impacto=0.3 (receita direto) | variante=ampliado
#           forma=1 (Aion no Ponteiro do Ocaso) | alvo=war (herói do alvo) | mira_x=60 mira_y=30 (px, a partir do herói)
#           skin=espectral (skin do herói, id em data/skins_<heroi>.json)
#           recorte=0.4 (fração do quadro na foto, 1 = tela inteira) | seg=2.0 | parados (multidao) | junto=exemplo/mao (receita por cima da animação)

const CTRL := preload("res://nucleo/controles.gd")
const FPS := 30.0
var cena
var sim
var m
var outro
var op := {}
var base := Vector2.ZERO
var olho: SubViewport
var cam: Camera3D
var aquecido := false
var relogio := 0.0


func _initialize() -> void:
	seed(7)
	var args := OS.get_cmdline_user_args()
	for a in args.slice(3):
		op[a.get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	var cfg := {"acc_name": args[1].capitalize(), "f_name": "Alvo", "acc_title": "", "my_cls": args[1], "diff": 1, "ffa_n": int(op.get("n", 2))}
	if op.has("dojo"):
		cfg["mode"] = "treino"
	Engine.set_meta("arena3d_partida", cfg)
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar(args[0], args[2])


func _rodar(pasta: String, cenas: String) -> void:
	RenderingServer.render_loop_enabled = false
	for i in range(8000):
		await process_frame
		sim = cena.sim
		if sim == null or cena.carregando:   # o ensaio do carregamento também põe lutadores em jogo
			continue
		if op.has("alvo") and sim.P.is_empty() and not sim.foe_cls.is_empty():
			sim.foe_cls[0] = op["alvo"]   # troca o herói sorteado antes de montar os lutadores
		if sim.state == "vs" and i > 150 and cena.mapa != null:
			sim.start_round()
		sim.card_open = false
		if sim.state == "play" and sim.P.size() >= 2:
			break
	m = sim.P[0]
	outro = sim.P[1]
	sim.sfx.enabled = true
	m.bot = false
	m.skin_eq = str(op.get("skin", ""))
	base = cena.CENTRO + (Vector2(0, 40) if op.has("dojo") else Vector2(-60.0, 90.0))
	var mira := Vector2(float(op.get("mira_x", 110.0)), float(op.get("mira_y", 60.0)))
	sim.mira3d = func() -> Vector2: return Vector2(m.x, m.y) + mira
	await _montar_olho()
	print("prova: pronta em ", Time.get_ticks_msec() / 1000.0, " s, lutadores ", sim.P.size())
	for c in cenas.split(","):
		await _preparar()
		await _cena(pasta, c)
		print("prova: ", c, " ok")
	quit(0)


func _montar_olho() -> void:
	olho = SubViewport.new()
	olho.size = Vector2i(720, 540) if float(op.get("recorte", 0.42)) < 0.95 else Vector2i(960, 540)
	olho.msaa_3d = Viewport.MSAA_2X
	olho.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(olho)
	olho.world_3d = root.world_3d
	cam = Camera3D.new()
	olho.add_child(cam)
	root.disable_3d = true
	for i in range(40):
		await process_frame
		_segurar()
		if i % 4 == 0:
			_foto()


func _foto() -> void:
	var c: Camera3D = cena.cam
	var recorte := float(op.get("recorte", 0.42))
	cam.global_transform = c.global_transform
	if recorte < 0.95:
		cam.global_position += cena._mundo(base.x + 30.0, base.y) + Vector3(0, 0.8, 0) - cena.cam_alvo
	cam.near = c.near
	cam.far = c.far
	cam.environment = c.environment
	cam.attributes = c.attributes
	var meia := tan(deg_to_rad(c.fov) * 0.5) * recorte
	cam.fov = rad_to_deg(2.0 * atan(meia if c.keep_aspect == Camera3D.KEEP_HEIGHT else meia * 9.0 / 16.0))
	olho.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false, 2.0 / FPS)   # o tempo das partículas vem daqui


func _segurar() -> void:
	sim.card_open = false
	sim.rodada_t = 0.0
	if sim.zone_manager != null:
		sim.zone_manager.tempo = 0.0
	if not op.has("n"):
		outro.bot = false
		outro.root = 9.0
		outro.lock = 9.0


func _preparar() -> void:
	_andar(0, 0)
	Input.action_release(CTRL.A("ataque"))
	m.hp = m.maxhp
	m.x = base.x
	m.y = base.y
	m.vx = 0.0
	m.vy = 0.0
	m.combo_t = 0.0
	if op.has("forma"):
		m.aion_forma = int(op["forma"])
	m.stun = 0.0
	for k in m.cd:
		m.cd[k] = 0.0
	outro.hp = outro.maxhp
	outro.stun = 0.0
	outro.x = base.x + 62.0
	outro.y = base.y + 30.0
	for i in range(400):
		await process_frame
		_segurar()
		if i > (45 if aquecido else 240) and cena.cam_alvo.distance_to(cena._mundo(m.x, m.y)) < 4.0:
			break
	aquecido = true


func _andar(x: float, y: float) -> void:
	for par in [["dir", x > 0.0], ["esq", x < 0.0], ["baixo", y > 0.0], ["cima", y < 0.0]]:
		if par[1]:
			Input.action_press(CTRL.A(par[0]))
		else:
			Input.action_release(CTRL.A(par[0]))


func _tecla(id: String) -> void:
	sim.play_press(id, true, false)
	await process_frame
	sim.play_press(id, false, false)


func _cena(pasta: String, nome: String) -> void:
	var seg := float(op.get("seg", 0.0))
	var dir := pasta.path_join(nome.replace("/", "_"))
	DirAccess.make_dir_recursive_absolute(dir)
	var log := {"nome": nome, "fps": FPS / 2.0, "sons": [], "camadas": []}
	relogio = 0.0
	sim.sfx.registro = []
	sim.fx.skills.registro = []
	log["n"] = 0
	await _gravar(dir, log, 0.3)
	log["inicio"] = relogio
	if nome.contains("/"):
		var o := {"impacto": float(op.get("impacto", 0.45)), "x": m.x + 45.0, "y": m.y + 25.0, "raio_px": float(op.get("raio", 100.0)), "variante": str(op.get("variante", ""))}
		if nome.ends_with("embalo"):
			for i in range(int(maxf(seg, 2.0) * FPS)):
				sim.fx.skill_nivel(nome, m, clampf(i / (1.4 * FPS), 0.05, 1.0), o)
				await _gravar(dir, log, 1.0 / FPS)
			await _gravar(dir, log, 0.6)
		else:
			sim.fx.skill(nome, m, o)
			await _gravar(dir, log, float(o["impacto"]))
			sim.fx.skill_acerto(nome, m, outro, o)   # a vítima sente no mesmo quadro do impacto
			await _gravar(dir, log, maxf(seg, 1.4))
	else:
		if op.has("junto"):   # receita de teste por cima da animação de verdade (camada presa em osso)
			sim.fx.skill(str(op["junto"]), m, {"impacto": float(op.get("impacto", 0.25)), "raio_px": 72.0})
		match nome:
			"idle":
				await _gravar(dir, log, maxf(seg, 2.4))
			"corrida", "giro":
				var rumos := [[-1, 0], [0, -1], [1, 0], [0, 1]] if nome == "corrida" else [[1, 0], [-1, 0], [1, 0], [-1, 0], [0, -1], [0, 1]]
				for d in rumos:
					_andar(d[0], d[1])
					await _gravar(dir, log, 0.8 if nome == "corrida" else 0.4)
				_andar(0, 0)
				await _gravar(dir, log, 0.6)
			"basico":
				# toque rápido: o golpe sai ao soltar o botão (nucleo/clique_basico.gd)
				for i in range(int(maxf(seg, 1.8) / 0.3)):
					Input.action_press(CTRL.A("ataque"))
					await _gravar(dir, log, 0.07)
					Input.action_release(CTRL.A("ataque"))
					await _gravar(dir, log, 0.23)
				await _gravar(dir, log, 0.6)
			"shift":
				_andar(1, 0)
				await _gravar(dir, log, 0.2)
				await _tecla("dash")
				await _gravar(dir, log, maxf(seg, 0.9))
				_andar(0, 0)
				await _gravar(dir, log, 0.4)
			"multidao":
				# pior caso: 24 lutadores juntos, cada um soltando receitas sem parar (confere os tetos)
				# com "parados" os bots não atacam: sobra só o que a base desenha
				var roda: Array = sim.P.slice(1, 25)
				if op.has("parados"):
					for p in sim.P:
						p.bot = false
						p.root = 99.0
						p.lock = 99.0
					await _gravar(dir, log, 1.0)
				for i in range(int(maxf(seg, 3.0) * FPS)):
					for j in range(roda.size()):
						var p = roda[j]
						var a := TAU * j / 12.0 + (0.26 if j >= 12 else 0.0)
						var d := 85.0 if j < 12 else 150.0
						p.x = m.x + cos(a) * d
						p.y = m.y + sin(a) * d
						p.hp = p.maxhp
						if (i + j * 5) % 24 == 0:
							var receita: String = ["exemplo/golpe_2d", "exemplo/golpe", "exemplo/area"][(i + j) % 3]
							sim.fx.skill(receita, p, {"impacto": 0.25, "x": p.x, "y": p.y, "angulo": a + PI, "raio_px": 80.0})
							sim.fx.skill_acerto(receita, p, roda[(j + 1) % roda.size()])
					m.hp = m.maxhp
					await _gravar(dir, log, 1.0 / FPS)
			"luta":
				# briga de verdade: os outros lutadores são bots e brigam em volta
				Input.action_press(CTRL.A("ataque"))
				for t in ["q", "e", "q", "dash", "r", "q"]:
					m.hp = m.maxhp
					m.ult = 100.0
					await _tecla(t)
					await _gravar(dir, log, maxf(seg, 6.0) / 6.0)
				Input.action_release(CTRL.A("ataque"))
			_:
				# letras em sequência: "q", "qqq" (Daiken Q1 Q2 Q3), "rr" (aura e onda)
				m.ult = 100.0
				for letra in nome:
					await _tecla(letra)
					await _gravar(dir, log, 0.75 if nome.length() > 1 else maxf(seg, 1.6))
				await _gravar(dir, log, 0.7)
	var vfx = cena.vfx_camadas
	log["vivos_max"] = log.get("vivos_max", 0)
	log["descartadas"] = vfx.descartadas
	var f := FileAccess.open(dir.path_join("registro.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(log, " "))
	sim.sfx.registro = null
	sim.fx.skills.registro = null


func _gravar(dir: String, log: Dictionary, seg: float) -> void:
	for i in range(maxi(1, int(round(seg * FPS)))):
		await process_frame
		_segurar()
		for s in sim.sfx.registro:
			var caminho := str(s["arquivo"])
			if caminho == "" and s["stream"] is AudioStreamWAV:   # som sintetizado no jogo: salva para o vídeo
				caminho = dir.path_join("sint_%s.wav" % s["som"])
				s["stream"].save_to_wav(caminho)
			log["sons"].append({"t": relogio, "som": s["som"], "arquivo": ProjectSettings.globalize_path(caminho), "db": s["db"], "tom": s["tom"], "bus": s["bus"]})
		sim.sfx.registro.clear()
		for r in sim.fx.skills.registro:
			var c: Dictionary = r["c"]
			log["camadas"].append({"t": relogio, "na_skill": r["t"], "impacto": r["imp"], "chave": r["chave"], "fase": r["fase"], "tipo": c["tipo"],
				"som": c.get("som", ""), "arte": str(c.get("textura", c.get("forma", ""))), "db": c.get("vol_db", 0.0), "tom": c.get("tom", 1.0)})
		sim.fx.skills.registro.clear()
		log["vivos_max"] = maxi(int(log.get("vivos_max", 0)), cena.vfx_camadas.vivos())
		if int(round(relogio * FPS)) % (1 if OS.get_environment("PROVA_PASSO1") == "1" else 2) == 0:
			_foto()
			(root.get_texture().get_image() if OS.get_environment("PROVA_RAIZ") == "1" else olho.get_texture().get_image()).save_jpg(dir.path_join("%04d.jpg" % log["n"]), 0.92)
			log["n"] += 1
		relogio += 1.0 / FPS
