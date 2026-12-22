extends SceneTree
# Prova do Atlas DENTRO da partida: câmera real (60 graus), luz do mapa e as skills de verdade,
# acionadas pelo mesmo caminho do teclado (play_press). Grava quadros PNG por cena.
# Uso: godot --path . --fixed-fps 30 --resolution 960x540 -s res://ferramentas/prova_atlas.gd -- <pasta> <cenas>
#   cenas separadas por vírgula: idle,corrida,basico,q,e,r,shift,dano,stun,morte
#   tela = um print do quadro inteiro, com interface (use --resolution 1280x720)
#   skin=alpha ou skin=beta troca a skin; largura=18 muda o zoom (metros na largura da tela);
#   recorte=0.36 = fração da altura do quadro que entra na foto.

const CTRL := preload("res://nucleo/controles.gd")
var cena
var sim
var m
var outro
var base := Vector2.ZERO
var olho: SubViewport
var aquecido := false   # a câmera da partida começa num passeio pelo mapa: espera assentar
var cam: Camera3D
var girando := false
var volta := 0.0
var recorte := 0.36   # fração da altura do quadro da partida que entra na foto


func _initialize() -> void:
	seed(7)
	Engine.set_meta("arena3d_partida", {"acc_name": "Atlas", "f_name": "Alvo", "acc_title": "", "my_cls": "atlas", "diff": 1, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


# segunda câmera colada na câmera da partida (mesmo mundo, ângulo e lente), sem a interface por
# cima e com imagem menor: grava rápido e mostra o que o jogador vê
func _montar_olho() -> void:
	olho = SubViewport.new()
	olho.size = Vector2i(540, 440)
	olho.msaa_3d = Viewport.MSAA_4X
	olho.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(olho)
	olho.world_3d = root.world_3d
	cam = Camera3D.new()
	olho.add_child(cam)
	root.disable_3d = true
	# o passeio de abertura da câmera só anda com quadro desenhado: passa por ele antes de gravar
	for i in range(40):
		await process_frame
		_segurar()
		if i % 2 == 0:
			_foto()


func _foto() -> void:
	var c: Camera3D = cena.cam
	cam.global_transform = c.global_transform
	cam.global_position += cena._mundo(m.x, m.y) + Vector3(0, 1.0, 0) - cena.cam_alvo   # boneco no centro
	cam.near = c.near
	cam.far = c.far
	cam.environment = c.environment
	cam.attributes = c.attributes
	# recorte central do quadro real: a lente fecha na proporção do recorte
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
	m.stun = 0.0
	for k in m.cd:
		m.cd[k] = 0.0
	outro.hp = outro.maxhp
	outro.x = base.x + 260.0
	outro.y = base.y - 170.0
	for i in range(600):
		await process_frame
		_segurar()
		if i > (75 if aquecido else 240) and _visual() != null and cena.cam_alvo.distance_to(cena._mundo(m.x, m.y)) < 4.0:
			aquecido = true
			break


# mantém a zona, o cronômetro e o alvo quietos durante a prova
func _segurar() -> void:
	sim.card_open = false   # sem cartas: os números são os do balance.json
	sim.rodada_t = 0.0
	sim.zone_manager.tempo = 0.0
	outro.stun = 0.0
	outro.root = 9.0
	outro.lock = 9.0


func _gravar(pasta: String, nome: String, seg: float) -> void:
	DirAccess.make_dir_recursive_absolute(pasta.path_join(nome))
	var n := DirAccess.get_files_at(pasta.path_join(nome)).size()
	for i in range(int(seg * 30.0)):
		await process_frame
		if OS.has_environment("DEPURA") and i % 4 == 0:
			print("prova: ", nome, " ", i, " st ", sim.state, " seq ", m.seq, " lock ", m.lock, " ult ", m.ult, " cd ", m.cd, " bot ", m.bot, " pick ", sim.pick_open, " fim ", sim.round_end_t, " x ", m.x, " vis ", _visual().estado if _visual() else "-", " P0 ", sim.P[0].cls, " ", m == sim.P[0], " card ", sim.card_open)
			continue
		_segurar()
		if i % 2 == 0:
			_foto()
			olho.get_texture().get_image().save_png(pasta.path_join(nome).path_join("%03d.png" % n))
			n += 1


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0]
	RenderingServer.render_loop_enabled = false   # só desenha os quadros gravados: bem mais rápido
	for i in range(6000):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if i % 400 == 0:
			print("prova: esperando ", sim.state, " ", sim.card_open, " ", Time.get_ticks_msec() / 1000.0)
		if sim.state == "vs" and i > 150 and cena.mapa != null:
			sim.start_round()   # a prova não espera a tela de versus carregar os outros heróis
		if sim.card_open and i % 15 == 0:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		if sim.state == "play" and sim.P.size() >= 2:
			break
	print("prova: partida pronta em ", Time.get_ticks_msec() / 1000.0, " s")
	m = sim.P[0]
	outro = sim.P[1]
	outro.bot = false
	base = cena.CENTRO + Vector2(-60.0, 90.0)
	await _montar_olho()
	base = cena.CENTRO + Vector2(-60.0, 90.0)
	for a in args:
		if a.begins_with("largura="):
			cena.largura_override = float(a.trim_prefix("largura="))
		if a.begins_with("recorte="):
			recorte = float(a.trim_prefix("recorte="))
	# mira fixa para baixo e para a direita da tela: mostra frente e lado do boneco
	# (na marcha a mira roda em volta dele, para a corrida fazer uma curva dentro da praça)
	sim.mira3d = func() -> Vector2:
		if girando:
			volta += 0.038
		else:
			volta = 0.0
		return Vector2(m.x, m.y) + Vector2(110.0, 90.0).rotated(-volta)
	for a in args:
		if a.begins_with("skin="):
			_visual().configurar("atlas", "", a.trim_prefix("skin="))
	for c in args[1].split(","):
		await _preparar()
		match c:
			"idle":
				await _gravar(pasta, c, 4.0)
			"corrida":
				for d in [[-1, 0, 0.9], [0, -1, 0.8], [1, 0, 0.9], [0, 1, 0.8]]:
					_andar(d[0], d[1])
					await _gravar(pasta, c, d[2])
			"basico":
				Input.action_press(CTRL.A("ataque"))
				await _gravar(pasta, c, 1.3)
				Input.action_release(CTRL.A("ataque"))
				await _gravar(pasta, c, 1.4)
			"q", "e":
				await _tecla(c)
				await _gravar(pasta, c, 1.7)
			"r":
				m.ult = 100.0
				await _tecla("r")
				await _gravar(pasta, c, 2.4)
			"shift":
				# marcha do Colosso: 2,4 s de corrida que acelera e segue a mira
				girando = true
				await _tecla("dash")
				await _gravar(pasta, c, 3.4)
				girando = false
			"stun":
				m.stun = 2.2
				await _gravar(pasta, c, 2.6)
			"dano":
				sim.dmg(m, 90.0, outro)
				await _gravar(pasta, c, 0.9)
			"morte":
				m.hp = 1.0
				m.armor = 0.0
				sim.dmg(m, 9000.0, outro)
				await _gravar(pasta, c, 2.0)
				if sim.state != "play":
					break
			"tela":
				# quadro inteiro da partida, com interface e o zoom de verdade
				root.disable_3d = false
				for i in range(8):
					await process_frame
					_segurar()
					RenderingServer.force_draw(true)
				DirAccess.make_dir_recursive_absolute(pasta)
				root.get_texture().get_image().save_png(pasta.path_join(c + ".png"))
				root.disable_3d = true
		print("prova: ", c, " estado ", _visual().estado if _visual() != null else "?")
	quit(0)


func _visual():
	for n in cena.find_children("*", "Node3D", true, false):
		if n.get("cls") == "atlas" and n.get("ap") != null:
			return n
	return null
