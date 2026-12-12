extends SceneTree
# Print do checkpoint QC: mesma situação com os 6 heróis na Ilha-Templo v2 em
# 38 graus e 22,2 m, 50 graus e 26 m e 60 graus e 32 m.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_checkpoint_qc.gd -- <pasta>
# Lyra e Thalion ainda caem no sprite enquanto o GLB animado deles não for recuperado.

var cena
var out := "user://prints"
var frames := 0
var etapa := 0
var modo_draft := false
const VISTAS := [[38.0, 22.2], [50.0, 26.0], [60.0, 32.0]]
const CLASSES := ["war", "brom", "dk", "ves", "arc", "mag"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	if args.size() > 2:
		var res := Vector2i(int(args[1]), int(args[2]))
		root.size = res
		root.content_scale_size = res
		DisplayServer.window_set_size(res)
	modo_draft = args.size() > 3 and args[3] == "draft"
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _encenar() -> void:
	var sim = cena.sim
	sim.set_process(false)
	sim.state = "play"
	if not modo_draft:
		sim.card_open = false
		sim.card_opts = []
	var centro := Vector2(468, 334)
	for i in range(sim.P.size()):
		var m = sim.P[i]
		if i < CLASSES.size():
			m.cls = CLASSES[i]
			m.team = 0
			m.hp = m.maxhp
			m.x = centro.x + (float(i) - 2.5) * 60.0
			m.y = centro.y + (42.0 if i % 2 == 0 else -42.0)
			m.ax = m.x + 240.0
			m.ay = m.y
			m.f = 0.0
			m.vx = 0.0
			m.vy = 0.0
			m.seq = []
			m.seq_left = 0.0
		else:
			m.hp = 0.0
			m.x = centro.x + 2000.0
			m.y = centro.y + 2000.0
	cena.cam_alvo = Vector3.ZERO
	cena._passo_fog()
	cena._suavizar_fog(1.0)
	cena.set_process(false)
	sim.queue_redraw()
	for i in range(CLASSES.size()):
		cena.corpos[i].visible = true
		cena._sincronizar_corpo(cena.corpos[i], sim.P[i], 0.016)


func _process(_dt: float) -> bool:
	frames += 1
	if frames == 30:
		_encenar()
	if modo_draft and frames == 150:
		var res := root.get_texture().get_size()
		var nome := "draft_%dx%d.png" % [res.x, res.y]
		root.get_texture().get_image().save_png(out.path_join(nome))
		print("print: ", out.path_join(nome), " cartas: ", cena.sim.card_opts.size())
		return true
	if frames >= 60 and (frames - 60) % 45 == 0:
		if etapa >= VISTAS.size():
			print("prints do checkpoint gerados em ", out)
			return true
		cena.inclinacao_override = VISTAS[etapa][0]
		cena.largura_override = VISTAS[etapa][1]
		cena._atualizar_camera(1.0)
		cena.cam_alvo = Vector3.ZERO
		cena._atualizar_camera(1.0)
		cena.sim.queue_redraw()
	if frames >= 82 and (frames - 82) % 45 == 0 and etapa < VISTAS.size():
		var res := root.get_texture().get_size()
		var nome := "camera_%ddeg_%dm_%dx%d.png" % [int(VISTAS[etapa][0]), int(round(VISTAS[etapa][1])), res.x, res.y]
		root.get_texture().get_image().save_png(out.path_join(nome))
		var em_3d := 0
		for corpo in cena.corpos:
			if corpo.visible and corpo.get_node("Modelo3D").visible:
				em_3d += 1
		print("print: ", out.path_join(nome), " herois 3D visiveis: ", em_3d)
		etapa += 1
	return false
