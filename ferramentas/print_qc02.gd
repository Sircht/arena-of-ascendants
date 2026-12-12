extends SceneTree
# Print do QC integrado 02: passe de arte do mapa fundido na câmera congelada
# de 50 graus e 26 m. Mesma cena do checkpoint anterior com os 6 heróis,
# cena sem heróis para julgar o mapa sozinho e ocultação atrás de parede
# das Ruínas (inimigo escondido e depois revelado ao flanquear).
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_qc02.gd -- <pasta>

var cena
var out := "user://prints-qc02"
var frames := 0
var etapa := 0
const CLASSES := ["war", "brom", "dk", "ves", "arc", "mag"]
const ETAPAS := ["mapa_50deg_26m", "mapa_sem_herois", "parede_oculto", "parede_revelado"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	if args.size() > 2:
		var res := Vector2i(int(args[1]), int(args[2]))
		root.size = res
		root.content_scale_size = res
		DisplayServer.window_set_size(res)
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _pos_m(m, x_m: float, z_m: float) -> void:
	m.x = 468.0 + x_m * 24.0
	m.y = 334.0 + z_m * 24.0
	m.ax = m.x + 240.0
	m.ay = m.y
	m.f = 0.0
	m.vx = 0.0
	m.vy = 0.0
	m.seq = []
	m.seq_left = 0.0


func _encenar(nome: String) -> void:
	var sim = cena.sim
	sim.set_process(false)
	sim.state = "play"
	sim.card_open = false
	sim.card_opts = []
	for i in range(sim.P.size()):
		var m = sim.P[i]
		if i < CLASSES.size():
			m.cls = CLASSES[i]
			m.team = 0
			m.hp = m.maxhp
			_pos_m(m, (float(i) - 2.5) * 2.5, 1.75 if i % 2 == 0 else -1.75)
		else:
			m.hp = 0.0
			_pos_m(m, 80.0, 80.0)
	cena.cam_alvo = Vector3.ZERO
	if nome == "parede_oculto" or nome == "parede_revelado":
		# Fonte Rúnica do Santuário bloqueia visão: jogador ao sul dela,
		# inimigo ao norte, fora da linha de visão. No revelado o inimigo
		# flanqueia pela lateral leste e entra na visão.
		for i in range(sim.P.size()):
			sim.P[i].hp = 0.0
			_pos_m(sim.P[i], 80.0, 80.0)
		var eu = sim.P[0]
		eu.cls = "war"
		eu.team = 0
		eu.hp = eu.maxhp
		_pos_m(eu, 0.0, 4.6)
		var inimigo = sim.P[1]
		inimigo.cls = "dk"
		inimigo.team = 1
		inimigo.hp = inimigo.maxhp
		if nome == "parede_oculto":
			_pos_m(inimigo, 0.0, -2.7)
		else:
			_pos_m(inimigo, 3.8, -0.6)
		cena.cam_alvo = Vector3.ZERO
	cena.inclinacao_override = 50.0
	cena.largura_override = 26.0
	cena._atualizar_camera(1.0)
	cena._passo_fog()
	cena._suavizar_fog(1.0)
	cena.set_process(false)
	sim.visible = nome != "mapa_sem_herois"
	sim.queue_redraw()
	for i in range(cena.corpos.size()):
		var visivel: bool = nome != "mapa_sem_herois" and i < sim.P.size() and sim.P[i].hp > 0.0 and sim.seen_by(sim.P[0].team, sim.P[i])
		cena.corpos[i].visible = visivel
		if visivel:
			cena._sincronizar_corpo(cena.corpos[i], sim.P[i], 0.016)


func _process(_dt: float) -> bool:
	frames += 1
	if frames >= 30 and (frames - 30) % 45 == 0 and etapa < ETAPAS.size():
		_encenar(ETAPAS[etapa])
	if frames >= 52 and (frames - 52) % 45 == 0 and etapa < ETAPAS.size():
		var res := root.get_texture().get_size()
		var nome := "%s_%dx%d.png" % [ETAPAS[etapa], res.x, res.y]
		root.get_texture().get_image().save_png(out.path_join(nome))
		print("print: ", out.path_join(nome))
		etapa += 1
		if etapa >= ETAPAS.size():
			print("prints do QC02 gerados em ", out)
			return true
	return false
