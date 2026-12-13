extends SceneTree
# Fileira limpa dos 6 herois em partida, para julgar o rework visual.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_rework_personagens.gd -- <pasta>

var cena
var out := "user://prints-rework"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "war", "diff": 0, "ffa_n": 6})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()

func _rodar() -> void:
	var sim = null
	for i in range(3000):
		await process_frame
		sim = cena.sim
		if sim != null and sim.state == "play" and not sim.card_open and sim.P.size() >= 6:
			break
	if sim == null or sim.P.size() < 6:
		push_error("partida nao comecou")
		quit(1)
		return
	var classes := ["war", "arc", "mag", "dk", "brom", "ves"]
	for j in range(6):
		var o = sim.P[j]
		o.cls = classes[j]
		o.bot = false
		o.team = j
		o.hp = o.maxhp
		o.ult = 0.0
		o.vx = 0.0
		o.vy = 0.0
		o.seq = []
		o.seq_left = 0.0
		o.flash = 0.0
		o.x = cena.CENTRO.x + (j - 2.5) * 70.0
		o.y = cena.CENTRO.y
		o.f = PI * 0.5
	sim.fx.banners.clear()
	sim.card_open = false
	sim.settings["idioma"] = "pt"
	sim.UI.IDIOMA.definir("pt")
	sim.areas.clear()
	sim.proj.clear()
	cena.largura_override = 24.0
	cena.cam_alvo = cena._mundo(sim.P[2].x, sim.P[2].y)
	Engine.time_scale = 0.01
	for quadro in range(12):
		await process_frame
	sim.fx.banners.clear()
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join("partida_6_herois.png"))
	print("print: partida_6_herois ", img.get_size())
	quit(0)
