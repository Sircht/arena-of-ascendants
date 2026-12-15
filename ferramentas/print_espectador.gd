extends SceneTree
# Prova visual do espectador pós-morte: morre, assiste quem derrubou, troca com Tab
# para outro lutador e a fog muda junto para a dele. Salva prints e quadros do GIF.
# Uso: godot --path . -s res://ferramentas/print_espectador.gd -- <pasta>
# Precisa de tela (não roda em --headless). A cena é montada: lutadores parados em
# pontos escolhidos, um escondido na moita, para a fog de cada um ler no print.

var cena
var out := "user://prints"
var frames := 0
var etapa := 0
var espera := 0
var quadro_gif := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"my_cls": "war", "diff": 1, "ffa_n": 8})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _tecla(codigo: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.physical_keycode = codigo
	ev.pressed = true
	cena.sim._input(ev)


func _montar_cena(sim) -> void:
	# congela a simulação: quem mexe é a câmera, a fog e a troca de assistido
	sim.set_process(false)
	var c: Vector2 = sim.CENTER
	var ppm := 24.0
	# você no centro; quem te derrubou a noroeste; outro lutador a sudeste;
	# um quarto escondido na moita mais perto de quem derrubou
	var moita := Vector2.INF
	for ob in sim.obs_draw:
		if sim.PROP_INFO.get(ob["tipo"], {}).get("moita", false):
			var centro_moita: Vector2 = (ob["r"] as Rect2).get_center()
			if moita == Vector2.INF or centro_moita.distance_to(c + Vector2(-13, -8) * ppm) < moita.distance_to(c + Vector2(-13, -8) * ppm):
				moita = centro_moita
	var pontos := [c, c + Vector2(-13, -8) * ppm, c + Vector2(14, 9) * ppm, moita]
	for i in range(sim.P.size()):
		var m = sim.P[i]
		m.bot = true
		m.hp = m.maxhp
		m.reveal_t = 0.0
		m.invis_t = 0.0
		m.vx = 0.0
		m.vy = 0.0
		if i < pontos.size() and pontos[i] != Vector2.INF:
			m.x = pontos[i].x
			m.y = pontos[i].y
		else:
			m.x = c.x + (20.0 if i % 2 == 0 else -20.0) * ppm
			m.y = c.y + (16.0 if i % 3 == 0 else -16.0) * ppm
		m.ax = c.x
		m.ay = c.y
	sim.P[1].pname = "Quem Derrubou"
	sim.P[2].pname = "Outro Lutador"
	sim.P[3].pname = "Escondido"
	sim.last_killer = sim.P[1]
	sim.spect_idx = -1
	sim.round_end_t = -1.0
	sim.card_open = false
	sim.state = "play"


func _process(_dt: float) -> bool:
	frames += 1
	var sim = cena.sim
	if sim == null or cena.carregando:
		return false
	if sim.card_open:
		_tecla(KEY_1)
		return false
	if sim.state != "play" or sim.P.size() < 4:
		return false
	espera += 1
	if etapa > 0 and frames % 5 == 0:
		_salvar("gif_%03d.png" % quadro_gif)
		quadro_gif += 1
	sim.queue_redraw()
	match etapa:
		0:
			_montar_cena(sim)
			etapa = 1
			espera = 0
		1:
			if espera >= 45:
				_salvar("01_vivo.png")
				sim.P[0].hp = 0.0
				sim.P[0].respawn = sim.respawn_time()
				etapa = 2
				espera = 0
		2:
			if espera >= 75:
				_salvar("02_morto_assistindo_quem_derrubou.png")
				print("assistindo: ", sim.spect_target().pname, " fog do time ", sim.visao_time(),
					" escondido visivel: ", sim.seen_by(sim.visao_time(), sim.P[3]))
				_tecla(KEY_TAB)
				etapa = 3
				espera = 0
		3:
			if espera >= 75:
				_salvar("03_tab_outro_lutador.png")
				print("assistindo: ", sim.spect_target().pname, " fog do time ", sim.visao_time())
				_tecla(KEY_TAB)
				etapa = 4
				espera = 0
		4:
			if espera >= 75:
				_salvar("04_tab_escondido_na_moita.png")
				print("assistindo: ", sim.spect_target().pname, " fog do time ", sim.visao_time(),
					" ele se ve: ", sim.seen_by(sim.visao_time(), sim.P[3]))
				return true
	return false
