extends SceneTree
# Prova no jogo real: skill propria sem decal de confirmacao, so checagem
# de range segurando o basico, e aviso de perigo inimigo mantido.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_decal_range.gd -- <pasta>

var cena
var out := "user://prints-decal-range"
var t := -1
const PPM := 24.0
var area_propria: Dictionary = {}
var area_inimiga: Dictionary = {}


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher", "my_cls": "war",
		"diff": 1, "ffa_n": 3, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _px(m: Vector2) -> Vector2:
	return cena.CENTRO + m * PPM


func _process(_dt: float) -> bool:
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 3:
		return t > 9000
	var s = cena.sim
	s.UI.IDIOMA.definir("pt")
	s.zone_manager.tempo = 0.0
	s.rodada_t = 0.0
	if s.fx != null:
		s.fx.banners.clear()
	if s.card_open:
		if s.card_pick < 0:
			s.choose_card(0)
		return false
	var eu = s.P[0]
	var ini = s.P[1]
	var vis = s.P[2]
	ini.peer = 99
	vis.peer = 98
	if t < 0:
		t = 0
		eu.x = _px(Vector2(-4.0, 0.0)).x
		eu.y = _px(Vector2(-4.0, 0.0)).y
		ini.x = _px(Vector2(3.5, -1.0)).x
		ini.y = _px(Vector2(3.5, -1.0)).y
		vis.x = _px(Vector2(-4.0, 4.0)).x
		vis.y = _px(Vector2(-4.0, 4.0)).y
		ini.pname = "Inimigo"
		vis.pname = "Aliado"
		# area da skill propria no alvo, com decal nomeado: nao pode desenhar
		# preenchimento nem textura de confirmacao, so o range da mira.
		s.add_area({"o": eu, "x": ini.x, "y": ini.y, "r": 58.0, "delay": 0.9,
			"dur": 0.0, "col": Color(0.35, 0.7, 1.0), "decal": "circle", "spin": 1.2, "src": "q"})
		area_propria = s.areas[s.areas.size() - 1]
		# aviso de perigo inimigo ao lado: esse continua, e leitura de defesa.
		s.add_area({"o": ini, "x": _px(Vector2(3.5, 3.2)).x, "y": _px(Vector2(3.5, 3.2)).y,
			"r": 58.0, "delay": 0.9, "dur": 0.0, "col": Color(1.0, 0.3, 0.25), "src": "q"})
		area_inimiga = s.areas[s.areas.size() - 1]
		s.set_process(false)
	t += 1
	for m in s.P:
		m.hp = maxf(m.hp, m.maxhp * 0.9)
		m.reveal_t = 0.0
		m.invis_t = 0.0
	ini.mx = 0.0
	ini.my = 0.0
	vis.mx = 0.0
	vis.my = 0.0
	eu.mx = 0.0
	eu.my = 0.0
	eu.ax = ini.x
	eu.ay = ini.y
	eu.aim = ""
	eu.fire = true
	eu.ch = 0.12
	var prog := clampf(float(t - 15) / 45.0, 0.0, 1.0)
	area_propria["t"] = prog * 0.9
	area_inimiga["t"] = prog * 0.9
	s.queue_redraw()
	if t > 8:
		root.get_texture().get_image().save_png(out.path_join("quadros/q_%03d.png" % t))
	if t == 45:
		root.get_texture().get_image().save_png(out.path_join("print_cena.png"))
	if t >= 75:
		root.get_texture().get_image().save_png(out.path_join("print_fim.png"))
		print("decal range prova: area propria sem preenchimento, aviso inimigo mantido, range na mira")
		return true
	return false
