extends SceneTree
# Fotos da mira das skills, do círculo do básico e do aviso inimigo na partida 3D.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_decals.gd -- <pasta> <classe>

const PPM := 24.0
var cena
var out := "user://prints-decals"
var cls := "war"
var t := -1
var fila := ["b", "q", "e", "r"]


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	cls = args[1] if args.size() > 1 else cls
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Jogador", "f_name": "Jogador", "my_cls": cls,
		"diff": 1, "ffa_n": 3, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _por(m, x: float, y: float) -> void:
	var p: Vector2 = cena.CENTRO + Vector2(x, y) * PPM
	m.x = p.x
	m.y = p.y
	m.mx = 0.0
	m.my = 0.0
	m.fire = false


func _process(_dt: float) -> bool:
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 3:
		return false
	var s = cena.sim
	if s.fx != null:
		s.fx.banners.clear()
	if s.card_open:
		if s.card_pick < 0:
			s.choose_card(0)
		return false
	var eu = s.P[0]
	if t < 0:
		t = 0
		s.set_process(false)
		s.add_area({"o": s.P[1], "x": 0.0, "y": 0.0, "r": 58.0, "delay": 0.9, "dur": 0.0, "col": Color(1.0, 0.3, 0.25), "src": "q"})
		s.add_area({"o": s.P[1], "x": 0.0, "y": 0.0, "r": 58.0, "delay": 0.1, "dur": 4.0, "col": Color(0.72, 0.4, 1.0), "src": "e"})
	_por(eu, -4.0, 0.0)
	_por(s.P[1], 3.5, -1.0)
	_por(s.P[2], 6.0, 4.0)
	var n: int = s.areas.size()
	var c: Vector2 = cena.CENTRO
	s.areas[n - 2]["x"] = c.x - 9.0 * PPM
	s.areas[n - 2]["y"] = c.y + 1.0 * PPM
	s.areas[n - 2]["t"] = 0.55
	s.areas[n - 1]["x"] = c.x - 4.0 * PPM
	s.areas[n - 1]["y"] = c.y + 5.5 * PPM
	s.areas[n - 1]["t"] = 1.4
	eu.ax = c.x + 2.0 * PPM
	eu.ay = c.y - 1.5 * PPM
	eu.ult = 100.0
	for k in eu.cd:
		eu.cd[k] = 0.0
	var i := int(t / 12.0)
	if i >= fila.size():
		return true
	var tecla: String = fila[i]
	eu.aim = "" if tecla == "b" else tecla
	if "clique_basico" in s:
		s.clique_basico.mirando = tecla == "b"
	else:
		eu.fire = tecla == "b"
	s.queue_redraw()
	if t % 12 == 11:
		root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [cls, tecla]))
	t += 1
	return false
