extends SceneTree
# Prova da Vesper (ou de outro herói, com classe=arc) DENTRO do jogo: câmera real (60 graus), luz do mapa e as skills de verdade,
# acionadas pelo mesmo caminho do teclado (play_press). Grava quadros por cena.
# Uso: godot --path . --fixed-fps 30 --resolution 960x540 -s res://ferramentas/prova_vesper.gd -- <pasta> <cenas> [opções]
#   cenas separadas por vírgula: idle,corrida,giro,basico,basico_correndo,q,e,r,shift,parar,dano,morte
#   carga e carga_correndo = segura o clique e solta (Lyra); forma=1 começa na outra forma (Aion)
#   tela = um print do quadro inteiro, com interface (use --resolution 1280x720)
#   skin=arlequim veste a skin pelo item equipado (perfil só na memória, nada é salvo)
#   dojo = roda no Dojo (treino); bots=60 = partida todos contra todos com 60; largura=18 muda o zoom.

const CTRL := preload("res://nucleo/controles.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
var cena
var sim
var m
var outro
var base := Vector2.ZERO
var olho: SubViewport
var distancia := Vector2(260, -170)   # onde fica o alvo
var aquecido := false   # a câmera da partida começa num passeio pelo mapa: espera assentar
var cam: Camera3D
var dojo := false
var bots := 2
var classe := "ves"
var forma := 0
var recorte := 0.36   # fração da altura do quadro da partida que entra na foto


func _initialize() -> void:
	seed(7)
	for a in OS.get_cmdline_user_args():
		if a == "dojo":
			dojo = true
		if a.begins_with("bots="):
			bots = int(a.trim_prefix("bots="))
		if a.begins_with("classe="):
			classe = a.trim_prefix("classe=")
		if a.begins_with("forma="):
			forma = int(a.trim_prefix("forma="))
	var partida := {"acc_name": "Prova", "f_name": "Alvo", "acc_title": "", "my_cls": classe, "diff": 1, "ffa_n": bots}
	if dojo:
		partida["mode"] = "treino"
	Engine.set_meta("arena3d_partida", partida)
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
	m.invis_t = 0.0
	m.inv = 0.0
	m.set_meta("ves_alvo", null)
	if classe == "aion":
		m.aion_forma = forma
	m.combo_t = 0.0
	m.stun = 0.0
	for k in m.cd:
		m.cd[k] = 0.0
	outro.hp = outro.maxhp
	outro.x = base.x + distancia.x
	outro.y = base.y + distancia.y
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
	m.stun = minf(m.stun, 3.0)


func _gravar(pasta: String, nome: String, seg: float) -> void:
	DirAccess.make_dir_recursive_absolute(pasta.path_join(nome))
	var n := DirAccess.get_files_at(pasta.path_join(nome)).size()
	for i in range(int(seg * 30.0)):
		await process_frame
		_segurar()
		if i % 2 == 0:
			_foto()
			olho.get_texture().get_image().save_jpg(pasta.path_join(nome).path_join("%03d.jpg" % n), 0.93)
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
		if sim.state == "play" and (sim.P.size() >= 2 or dojo):
			break
	print("prova: partida pronta em ", Time.get_ticks_msec() / 1000.0, " s")
	m = sim.P[0]
	outro = sim.P[1] if sim.P.size() > 1 else m
	outro.bot = false
	for a in args:
		if a.begins_with("skin="):
			var item: String = SKINS.dados(classe, a.trim_prefix("skin=")).get("item", "")
			if not (sim.prof is Dictionary):
				sim.prof = {}
			sim.prof["equip"] = sim.prof.get("equip", {})
			sim.prof["equip"][SKINS.vaga(classe)] = item
	base = cena.CENTRO + Vector2(-60.0, 90.0)
	await _montar_olho()
	base = cena.CENTRO + Vector2(-60.0, 90.0)
	for a in args:
		if a.begins_with("largura="):
			cena.largura_override = float(a.trim_prefix("largura="))
		if a.begins_with("recorte="):
			recorte = float(a.trim_prefix("recorte="))
	# mira fixa para baixo e para a direita da tela: mostra frente e lado do boneco
	sim.mira3d = func() -> Vector2: return Vector2(m.x, m.y) + Vector2(110.0, 90.0)
	for c in args[1].split(","):
		distancia = Vector2(38, 30) if c in ["basico", "q", "e", "r"] else Vector2(260, -170)
		await _preparar()
		match c:
			"idle":
				await _gravar(pasta, c, 2.4)
			"corrida":
				for d in [[-1, 0, 0.9], [0, -1, 0.8], [1, 0, 0.9], [0, 1, 0.8]]:
					_andar(d[0], d[1])
					await _gravar(pasta, c, d[2])
			"parar":
				_andar(1, 0)
				await _gravar(pasta, c, 0.7)
				_andar(0, 0)
				await _gravar(pasta, c, 0.8)
				_andar(-1, 1)
				await _gravar(pasta, c, 0.6)
				_andar(0, 0)
				await _gravar(pasta, c, 0.8)
			"giro":
				for g in [Vector2(-110, 90), Vector2(-90, -110), Vector2(110, -60), Vector2(110, 90)]:
					sim.mira3d = func() -> Vector2: return Vector2(m.x, m.y) + g
					await _gravar(pasta, c, 0.6)
			"basico":
				Input.action_press(CTRL.A("ataque"))
				await _gravar(pasta, c, 1.1)
				Input.action_release(CTRL.A("ataque"))
				await _gravar(pasta, c, 0.8)
			"carga", "carga_correndo":
				Input.action_press(CTRL.A("ataque"))
				if c == "carga_correndo":
					_andar(-1, 0)
				await _gravar(pasta, c, 1.1)
				Input.action_release(CTRL.A("ataque"))
				await _gravar(pasta, c, 0.7)
				_andar(0, 0)
			"basico_correndo":
				Input.action_press(CTRL.A("ataque"))
				for d in [[1, 1, 0.8], [-1, 0, 0.8], [0, -1, 0.8]]:
					_andar(d[0], d[1])
					await _gravar(pasta, c, d[2])
				Input.action_release(CTRL.A("ataque"))
			"q", "e":
				await _tecla(c)
				await _gravar(pasta, c, 1.3)
			"r":
				m.ult = 100.0
				await _tecla("r")
				await _gravar(pasta, c, 2.2)
			"shift":
				_andar(-1, 0)
				await _gravar(pasta, c, 0.3)
				await _tecla("dash")
				await _gravar(pasta, c, 0.5)
				_andar(0, 0)
				await _gravar(pasta, c, 0.4)
			"dano":
				sim.dmg(m, 90.0, outro)
				await _gravar(pasta, c, 0.8)
			"morte":
				m.hp = 1.0
				sim.dmg(m, 9000.0, outro)
				await _gravar(pasta, c, 1.8)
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
		if n.get("cls") == classe and n.get("ap") != null:
			return n
	return null
