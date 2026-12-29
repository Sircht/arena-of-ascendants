extends SceneTree
# --fixed-fps 30 --disable-vsync -s res://ferramentas/print_efeitos_heroi.gd -- pasta rotulo [medir]
const CAMPOS := ["frz", "stun", "root", "slow", "ferida_t", "luz_fraco_t", "armor", "blk_t", "luz_cura_t", "buff_vel_t"]
var cena
var sim
var args := OS.get_cmdline_user_args()

func _initialize() -> void:
	seed(7)
	Engine.max_fps = 0
	Engine.set_meta("arena3d_partida", {"mode": "3x3", "my_cls": "atlas", "acc_name": "Atlas", "diff": 1,
		"ally_cls": ["ves", "mag", "arc", "aurelia"], "foe_cls": ["solenne", "brom", "war", "gravion", "daiken"]})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()

func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png(args[0].path_join(args[1] + "-" + nome + ".png"))

func _rodar() -> void:
	RenderingServer.render_loop_enabled = false
	for i in 8000:
		await process_frame
		sim = cena.sim
		if sim == null or cena.carregando:
			continue
		if sim.state == "vs" and cena.mapa != null:
			sim.start_round()
		if sim.state == "play":
			break
	if sim.P.size() != 10:
		push_error("Esperava dez lutadores, recebi %d" % sim.P.size())
		quit(1)
		return
	RenderingServer.render_loop_enabled = true
	sim.auto_play = true
	seed(71)
	for i in 10:
		var m = sim.P[i]
		m.bot = true
		m.x = cena.CENTRO.x + (-115 if i < 5 else 115)
		m.y = cena.CENTRO.y + (i % 5 - 2) * 55
	var inicio := 0
	for i in 181:
		sim.card_open = false
		await process_frame
		if i == 60:
			inicio = Time.get_ticks_usec()
		if i == 43 and args.size() == 2:
			_foto("5x5")
	print("QUADRO_MS ", (Time.get_ticks_usec() - inicio) / 120000.0)
	if args.size() == 2:
		await _status()
	quit()

func _status() -> void:
	sim.start_round()
	sim.auto_play = true
	for i in 90:
		sim.rodada_t = 0.0
		sim.zone_manager.tempo = 0.0
		for j in 10:
			var m = sim.P[j]
			m.bot = false
			m.pname = str(m.cls).capitalize()
			m.hp = m.maxhp
			m.lock = 5.0
			m.inv = 0.0
			m.dash = 0.0
			m.z = 0.0
			m.kx = 0.0
			m.ky = 0.0
			m.invis_t = 0.0
			m.reveal_t = 5.0
			m.x = cena.CENTRO.x + ((j + 2) % 5 - 2) * 115
			m.y = cena.CENTRO.y + (0 if j < 5 else 154)
			m.f = PI * 0.5
			m.rage_t = 5.0 if m.cls == "brom" else 0.0
			m.blk = m.cls == "war"
			for campo in CAMPOS:
				m.set(campo, 2.0 if campo == CAMPOS[j] else 0.0)
		await process_frame
	_foto("status")
