extends SceneTree
# Prova visual da Lyra e do feedback de combate na cena 3D real.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_lyra_feedback.gd -- <pasta>
# Roteiro encenado com a simulacao real: anda no deserto atirando, Q marca,
# dash cancela, armadilha sensor, ult em 73 por cento e fora da zona.

const CTRL := preload("res://nucleo/controles.gd")
var cena
var out := "user://prints-lyra-feedback"
var frames := 0
var a0 := -1
var alvo := Vector2.ZERO
var base := Vector2.ZERO


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste",
		"my_cls": "arc", "diff": 1, "ffa_n": 6, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _solta() -> void:
	for a in ["cima", "baixo", "esq", "dir", "ataque"]:
		Input.action_release(CTRL.A(a))


func _alvo() -> Vector2:
	return alvo


func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(nome))
	print("print: ", nome)


func _process(_dt: float) -> bool:
	frames += 1
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 2:
		return frames > 6000
	var sim = cena.sim
	if sim.card_open:
		if sim.card_pick < 0:
			sim.choose_card(0)
		return false
	var P: Array = sim.P
	if a0 < 0:
		a0 = frames + 40
		base = Vector2(cena.CENTRO.x - 9.0 * 24.0, cena.CENTRO.y + 8.0 * 24.0)
		P[0].x = base.x
		P[0].y = base.y
		sim.mira3d = Callable(self, "_alvo")
		sim.ult = 0.0
		P[0].ult = 73.0
		P[0].cd["r"] = 0.0
	var t := frames - a0
	# alvo parado a leste, outros longe. Vida cheia para o roteiro nao acabar.
	for i in range(1, P.size()):
		var m = P[i]
		m.bot = false
		m.mx = 0.0
		m.my = 0.0
		m.fire = false
		m.hp = m.maxhp
		if i == 1:
			m.x = base.x + 6.0 * 24.0
			m.y = base.y - 24.0
		else:
			m.x = cena.CENTRO.x + 900.0 + float(i) * 60.0
			m.y = cena.CENTRO.y - 900.0
	P[0].hp = P[0].maxhp
	P[0].ult = 73.0
	alvo = Vector2(P[1].x, P[1].y)
	_solta()
	if t < 0:
		return false
	if t < 55:
		# anda para leste carregando o tiro no deserto, pegada e poeira atras
		Input.action_press(CTRL.A("dir"))
		Input.action_press(CTRL.A("ataque"))
	elif t == 55:
		pass   # solta o clique, flecha sai andando com tracer e recuo
	elif t == 78:
		P[0].cd["q"] = 0.0
		sim.queue_press(P[0], "q")   # Q marcadora no alvo
	elif t == 112:
		# armadilha sensor entre a Lyra e o alvo
		P[0].cd["e"] = 0.0
		alvo = Vector2(P[0].x + 120.0, P[0].y + 30.0)
		sim.queue_press(P[0], "e")
	elif t > 112 and t < 150:
		alvo = Vector2(P[1].x, P[1].y)
	elif t == 150:
		# dash cancela a carga em curso e deixa rastro
		P[0].ch = 0.6
		P[0].aim = "q"
		P[0].cd["s"] = 0.0
		Input.action_press(CTRL.A("esq"))
		sim.queue_press(P[0], "s")
	elif t > 150 and t < 175:
		Input.action_press(CTRL.A("esq"))
	elif t == 190:
		# fora da zona: so leitura visual, regra intacta
		sim.rodada_t = 62.0
		sim.zone_manager.tempo = 62.0
		sim.zone_manager.raio_atual_px = sim.zone_manager.raio_em(62.0)
		sim._sincronizar_zona_legado()
		P[0].x = cena.CENTRO.x + 17.0 * 24.0
		P[0].y = cena.CENTRO.y
		alvo = Vector2(P[0].x + 200.0, P[0].y)
	if t % 3 == 0 and t <= 225:
		root.get_texture().get_image().save_png(
			out.path_join("quadros/q_%03d.png" % int(t / 3)))
	if t == 70:
		_salvar("01-tiro-andando-tracer.png")
	if t == 105:
		_salvar("02-q-marcadora-hit.png")
	if t == 145:
		_salvar("03-armadilha-sensor-ult.png")
	if t == 162:
		_salvar("04-dash-rastro.png")
	if t == 220:
		_salvar("05-fora-da-zona.png")
		print("LYRA FEEDBACK: pegadas=%d marca=%.1f acerto_x=%.2f ult=%.0f zona_u=%.2f" % [
			sim.pegadas.size(), P[1].lyra_marca_t, sim.acerto_x_t, P[0].ult,
			sim.zone_u(P[0].x, P[0].y)])
		_solta()
		return true
	return false
