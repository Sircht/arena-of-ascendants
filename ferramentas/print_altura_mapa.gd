extends SceneTree
# Prova das classes de altura: mesma câmera, jogador atrás da casa marco do
# casario sul (fade liga, anel de vida/perigo continua visível) e marco norte.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_altura_mapa.gd -- <pasta> [antes|depois]

var cena
var out := "user://prints-altura"
var rotulo := "depois"
var frames := 0
var t := -1
const PPM := 24.0


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	rotulo = args[1] if args.size() > 1 else rotulo
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros-" + rotulo))
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher", "my_cls": "war",
		"diff": 1, "ffa_n": 2, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _px(m: Vector2) -> Vector2:
	return cena.CENTRO + m * PPM


func _process(_dt: float) -> bool:
	frames += 1
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 2:
		return frames > 6000
	var s = cena.sim
	s.UI.IDIOMA.definir("pt")
	if s.card_open:
		if s.card_pick < 0:
			s.choose_card(0)
		return false
	var eu = s.P[0]
	var ini = s.P[1]
	ini.peer = 99
	if t < 0:
		t = 0
		# sul do casario, olhando para o norte: casa marco à frente e depois atrás
		eu.x = _px(Vector2(28, 26)).x
		eu.y = _px(Vector2(28, 26)).y
		ini.x = _px(Vector2(24, 10)).x
		ini.y = _px(Vector2(24, 10)).y
	t += 1
	for m in s.P:
		m.hp = maxf(m.hp, m.maxhp * 0.55)
		m.fire = false
	ini.mx = 0.0
	ini.my = 0.0
	# anda para o norte, passa atrás da casa marco (28, 19.5) e para ao norte dela
	var alvo := _px(Vector2(28, 15.0))
	var d: Vector2 = alvo - Vector2(eu.x, eu.y)
	var dir := d.normalized() if d.length() > 10.0 else Vector2.ZERO
	eu.mx = dir.x
	eu.my = dir.y
	eu.ax = eu.x
	eu.ay = eu.y - 100.0
	if t % 2 == 0 and t > 4:
		root.get_texture().get_image().save_png(out.path_join("quadros-%s/q_%03d.png" % [rotulo, t / 2]))
	if t == 12:
		root.get_texture().get_image().save_png(out.path_join("altura_%s_casa.png" % rotulo))
	if t == 45:
		root.get_texture().get_image().save_png(out.path_join("altura_%s_fade.png" % rotulo))
		print("ALTURA PRINT ", rotulo, " eu_m=", Vector2((eu.x - cena.CENTRO.x) / PPM, (eu.y - cena.CENTRO.y) / PPM))
		return true
	return false
