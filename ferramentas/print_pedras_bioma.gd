extends SceneTree
# Prova visual: pedras do contorno por bioma, mesma camera nos 4 cantos e
# quadros circulando o contorno para GIF.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_pedras_bioma.gd -- <pasta>

var cena
var out := "user://prints-pedras-bioma"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "aion", "diff": 0, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()

func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)

func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame

func _rodar() -> void:
	var sim = null
	for i in range(3600):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_pedras_bioma: partida nao comecou")
		quit(1)
		return
	var m = sim.P[0]
	var foe = sim.P[1]
	foe.bot = false
	m.hp = m.maxhp
	foe.hp = foe.maxhp
	foe.x = cena.CENTRO.x
	foe.y = cena.CENTRO.y
	var cantos := [["jardim", -680.0, -680.0], ["gelo", 680.0, -680.0],
		["deserto", -680.0, 680.0], ["lava", 680.0, 680.0]]
	sim.zone_manager.fases = [{"inicio": 0.0, "fim": 9999.0, "raio_inicio": 3.0, "raio_fim": 3.0, "dano_pct_maxhp_s": 0.0}]
	sim.zone_manager.raio_atual_px = sim.zone_manager.raio_inicial_px * 3.0
	for canto in cantos:
		m.x = cena.CENTRO.x + canto[1]
		m.y = cena.CENTRO.y + canto[2]
		m.hp = m.maxhp
		await _esperar(25)
		await _salvar("bioma_" + canto[0])
	# circulando o contorno: 16 quadros ao redor, mesma distancia do centro
	for quadro in range(8):
		var ang := TAU * quadro / 8.0
		m.x = cena.CENTRO.x + cos(ang) * 820.0
		m.y = cena.CENTRO.y + sin(ang) * 820.0
		m.hp = m.maxhp
		await _esperar(14)
		await _salvar("contorno_gif_%02d" % quadro)
	quit()
