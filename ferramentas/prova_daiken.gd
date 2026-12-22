extends SceneTree
# Prova do Daiken DENTRO do jogo: câmera real, luz do mapa e as skills de verdade, acionadas pelo
# mesmo caminho do teclado (play_press). Grava quadros JPG por cena.
# Uso: xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/prova_daiken.gd -- <pasta> <cenas> [modo=dojo|1x1|ffa60] [recorte=0.36]
#   cenas: idle,corrida,lados,giro,basico,q,q_livre,e,r,r_combo,r2,shift,dano,atordoado,morte,luta,tela
#   recorte = fração da altura do quadro da partida que entra na foto (1 = quadro inteiro).
#   passo=1 grava os 30 quadros por segundo (padrão 2 = metade). Cada som e camada fica anotado em registro.json:
#   python3 ferramentas/montar_prova_efeitos.py <pasta> monta GIF, MP4 com áudio e a tabela de sincronia.
#   q = as três badaladas seguidas; r_combo = básico e Q com a aura ligada; luta = bots soltos em volta.

const CTRL := preload("res://nucleo/controles.gd")
var cena
var sim
var m
var outro
var base := Vector2.ZERO
var olho: SubViewport
var cam: Camera3D
var recorte := 0.36
var modo := "dojo"
var aquecido := false
var alvo_mira := Vector2(110.0, 90.0)
var solto := false
var tam := Vector2i(540, 440)
var passo := 2
var regs := {}   # cena -> o que tocou e apareceu, com o instante


func _initialize() -> void:
	seed(7)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("modo="):
			modo = a.trim_prefix("modo=")
		if a.begins_with("passo="):
			passo = int(a.trim_prefix("passo="))
		if a.begins_with("recorte="):
			recorte = float(a.trim_prefix("recorte="))
	var cfg := {"acc_name": "Daiken", "f_name": "Alvo", "acc_title": "", "my_cls": "daiken", "diff": 1, "ffa_n": 2}
	match modo:
		"dojo":
			cfg["mode"] = "treino"
		"ffa60":
			cfg["mode"] = "ffa"
			cfg["ffa_n"] = 60
			tam = Vector2i(960, 540)
		_:
			cfg["mode"] = "1x1"
			cfg["enemy_cls"] = "war"
	Engine.set_meta("arena3d_partida", cfg)
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


# segunda câmera colada na câmera da partida (mesmo mundo, ângulo e lente), com imagem menor
func _montar_olho() -> void:
	olho = SubViewport.new()
	olho.size = tam
	olho.msaa_3d = Viewport.MSAA_4X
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
	cam.global_transform = c.global_transform
	cam.global_position += cena._mundo(m.x, m.y) + Vector3(0, 1.0, 0) - cena.cam_alvo
	cam.near = c.near
	cam.far = c.far
	cam.environment = c.environment
	cam.attributes = c.attributes
	var meia := tan(deg_to_rad(c.fov) * 0.5) * recorte
	cam.fov = rad_to_deg(2.0 * atan(meia if c.keep_aspect == Camera3D.KEEP_HEIGHT else meia * 9.0 / 16.0))
	olho.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)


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


func _preparar() -> void:
	_andar(0, 0)
	Input.action_release(CTRL.A("ataque"))
	m.hp = m.maxhp
	m.x = base.x
	m.y = base.y
	m.vx = 0.0
	m.vy = 0.0
	m.f = PI * 0.25
	m.combo_t = 0.0
	m.combo = 0
	m.stun = 0.0
	m.chg_t["dq_n"] = 0.0
	m.chg_t["resson"] = 0.0
	m.chg_t["dult"] = 0.0
	alvo_mira = Vector2(110.0, 90.0)
	for k in m.cd:
		m.cd[k] = 0.0
	if outro != null and modo != "ffa60":
		outro.hp = outro.maxhp
		outro.x = base.x + 260.0
		outro.y = base.y - 170.0
	for i in range(600):
		await process_frame
		_segurar()
		if i > (40 if aquecido else 200) and _visual() != null and cena.cam_alvo.distance_to(cena._mundo(m.x, m.y)) < 4.0:
			aquecido = true
			break


func _segurar() -> void:
	sim.card_open = false
	sim.rodada_t = 0.0
	sim.zone_manager.tempo = 0.0
	m.hp = maxf(m.hp, m.maxhp * 0.5) if solto else m.hp
	if solto or outro == null:
		return
	for o in sim.P:
		if o != m:
			o.stun = 0.0
			o.root = 9.0
			o.lock = 9.0


func _gravar(pasta: String, nome: String, seg: float, a_cada := Callable()) -> void:
	var dir := pasta.path_join(nome)
	DirAccess.make_dir_recursive_absolute(dir)
	if not regs.has(nome):
		regs[nome] = {"nome": nome, "fps": 30.0 / passo, "n": 0, "t": 0.0, "inicio": 0.0, "sons": [], "camadas": [], "vivos_max": 0}
	var reg: Dictionary = regs[nome]
	for i in range(int(seg * 30.0)):
		if a_cada.is_valid():
			a_cada.call(i)
		await process_frame
		_segurar()
		for s in sim.sfx.registro:
			var caminho := str(s["arquivo"])
			if caminho == "" and s["stream"] is AudioStreamWAV:
				caminho = dir.path_join("sint_%s.wav" % s["som"])
				s["stream"].save_to_wav(caminho)
			reg["sons"].append({"t": reg["t"], "som": s["som"], "arquivo": ProjectSettings.globalize_path(caminho), "db": s["db"], "tom": s["tom"], "bus": s["bus"]})
		for r in sim.fx.skills.registro:
			var c: Dictionary = r["c"]
			reg["camadas"].append({"t": reg["t"], "na_skill": r["t"], "impacto": r["imp"], "chave": r["chave"], "fase": r["fase"], "tipo": c["tipo"],
				"som": c.get("som", ""), "arte": str(c.get("textura", c.get("forma", ""))), "db": c.get("vol_db", 0.0), "tom": c.get("tom", 1.0)})
		sim.sfx.registro.clear()
		sim.fx.skills.registro.clear()
		reg["vivos_max"] = maxi(int(reg["vivos_max"]), cena.vfx_camadas.vivos())
		if int(round(float(reg["t"]) * 30.0)) % passo == 0:
			_foto()
			olho.get_texture().get_image().save_jpg(dir.path_join("%04d.jpg" % reg["n"]), 0.93)
			reg["n"] += 1
		reg["t"] += 1.0 / 30.0
	var f := FileAccess.open(dir.path_join("registro.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(reg, " "))


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0]
	RenderingServer.render_loop_enabled = false
	for i in range(9000):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.state == "vs" and i > 150 and cena.mapa != null:
			sim.start_round()
		if sim.card_open and i % 15 == 0:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		if sim.state == "play" and sim.P.size() >= 1 and not cena.carregando:
			break
	print("prova: pronta em ", Time.get_ticks_msec() / 1000.0, " s, modo ", sim.mode, ", lutadores ", sim.P.size())
	m = sim.P[0]
	outro = sim.P[1] if sim.P.size() > 1 else null
	if modo != "ffa60" and outro != null:
		outro.bot = false
	if modo == "ffa60":
		# bots soltos o tempo todo, e o Daiken começa onde há mais gente por perto
		solto = true
		var melhor := -1
		for o in sim.P:
			var n := sim.P.filter(func(q): return Vector2(q.x - o.x, q.y - o.y).length() < 420.0).size() as int
			if o != m and n > melhor:
				melhor = n
				base = Vector2(o.x + 60.0, o.y + 40.0)
	else:
		base = cena.CENTRO + Vector2(-90.0, -60.0)
	await _montar_olho()
	sim.mira3d = func() -> Vector2: return Vector2(m.x, m.y) + alvo_mira
	for c in args[1].split(","):
		await _preparar()
		# anota daqui em diante, sem buraco entre a tecla e o primeiro quadro (a preparação começa nele)
		sim.sfx.registro = []
		sim.fx.skills.registro = []
		if modo != "ffa60" and outro != null and c in ["basico", "q", "e", "r_combo", "r2"]:
			outro.x = m.x + (95.0 if c == "r2" else 62.0)   # alvo na frente: aparece o acerto
			outro.y = m.y + (78.0 if c == "r2" else 51.0)
		match c:
			"idle":
				await _gravar(pasta, c, 2.6)
			"corrida":
				# corre na direção da mira: a corrida ninja
				for d in [[-1, 0], [0, -1], [1, 0], [0, 1]]:
					_andar(d[0], d[1])
					alvo_mira = Vector2(d[0], d[1]) * 160.0
					await _gravar(pasta, c, 0.8)
				_andar(0, 0)
				await _gravar(pasta, c, 0.5)
			"lados":
				# mira parada, corpo andando em volta: de lado e recuando
				for d in [[1, 0], [0, -1], [-1, 0], [0, 1]]:
					_andar(d[0], d[1])
					await _gravar(pasta, c, 0.7)
			"giro":
				await _gravar(pasta, c, 2.4, func(i: int) -> void:
					alvo_mira = Vector2(150.0, 0.0).rotated(PI * 0.25 + PI * 0.5 * float(i / 15)))
			"basico":
				Input.action_press(CTRL.A("ataque"))
				await _gravar(pasta, c, 1.3)
				Input.action_release(CTRL.A("ataque"))
				await _gravar(pasta, c, 0.6)
			"q", "q_livre":
				for k in range(3):
					await _tecla("q")
					await _gravar(pasta, c, 0.62 if k < 2 else 1.3)
			"e":
				await _tecla("e")
				await _gravar(pasta, c, 1.4)
			"r", "r_combo", "r2":
				m.ult = 100.0
				await _tecla("r")
				await _gravar(pasta, "r" if c == "r" else "_descarta", 1.4 if c == "r" else 1.0)
				if c == "r_combo":
					Input.action_press(CTRL.A("ataque"))
					await _gravar(pasta, c, 1.3)
					Input.action_release(CTRL.A("ataque"))
					for k in range(3):
						await _tecla("q")
						await _gravar(pasta, c, 0.62 if k < 2 else 1.2)
				if c == "r2":
					await _tecla("r")
					await _gravar(pasta, c, 1.7)
			"shift":
				alvo_mira = Vector2(160.0, 40.0)
				await _gravar(pasta, c, 0.2)
				await _tecla("dash")
				await _gravar(pasta, c, 1.1)
			"dano":
				sim.dmg(m, 90.0, outro if outro != null else m)
				await _gravar(pasta, c, 0.9)
			"atordoado":
				sim.cc(m, "stun", 1.2)
				await _gravar(pasta, c, 1.5)
			"morte":
				m.hp = 1.0
				sim.dmg(m, 9000.0, outro if outro != null else m)
				await _gravar(pasta, c, 1.8)
			"luta":
				# bots soltos: o Daiken corre, bate e usa tudo no meio da partida
				solto = true
				m.ult = 100.0
				var passos := {10: "q", 28: "q", 48: "q", 80: "e", 110: "dash", 130: "r", 150: "q", 168: "q", 188: "q", 225: "r"}
				await _gravar(pasta, c, 9.0, func(i: int) -> void:
					var perto = null
					for o in sim.P:
						if o != m and o.hp > 0.0 and (perto == null or Vector2(o.x - m.x, o.y - m.y).length() < Vector2(perto.x - m.x, perto.y - m.y).length()):
							perto = o
					if perto != null:
						var d := Vector2(perto.x - m.x, perto.y - m.y)
						alvo_mira = d
						_andar(signf(d.x) if absf(d.x) > 45.0 else 0.0, signf(d.y) if absf(d.y) > 45.0 else 0.0)
					for k in m.cd:
						m.cd[k] = minf(m.cd[k], 0.3)
					if passos.has(i % 250):
						_tecla(passos[i % 250]))
				solto = modo == "ffa60"
			"tela":
				root.disable_3d = false
				for i in range(8):
					await process_frame
					_segurar()
					RenderingServer.force_draw(true)
				DirAccess.make_dir_recursive_absolute(pasta)
				root.get_texture().get_image().save_png(pasta.path_join(c + ".png"))
				root.disable_3d = true
		_andar(0, 0)
		print("prova: ", c, " estado ", _visual().estado if _visual() != null else "?", " clipe ", _visual().clipe if _visual() != null else "?", " t ", Time.get_ticks_msec() / 1000.0)
	quit(0)


func _visual():
	for n in cena.find_children("*", "Node3D", true, false):
		if n.get("cls") == "daiken" and n.get("ap") != null and n.global_position.distance_to(cena._mundo(m.x, m.y)) < 1.5:
			return n
	return null
