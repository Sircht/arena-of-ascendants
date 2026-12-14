extends SceneTree
# Prints das peças do Quaternius (CC0) no mapa da arena (arena3d/mapa_modular.gd, _natureza_quaternius).
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_quaternius.gd -- <pasta>
var cena
var out := "user://prints-quaternius"
var frames := 0
var a0 := -1
# lugares (metros): jardim noroeste, beira norte (plataforma das lajes), beira oeste, jardim nordeste
const LUGARES := [Vector2(-28, -26), Vector2(-6, -36), Vector2(-36, 6), Vector2(27, -28)]


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war", "diff": 1, "ffa_n": 2, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _process(_dt: float) -> bool:
	frames += 1
	if cena.sim == null or cena.carregando or cena.sim.state != "play":
		return frames > 4000
	var sim = cena.sim
	if sim.card_open:
		if sim.card_pick < 0:
			sim.choose_card(0)
		return false
	if a0 < 0:
		a0 = frames
		var q: Array = cena.mapa.get("quaternius") if cena.mapa.get("quaternius") != null else []
		var cont := {}
		for e in q:
			cont[e[0]] = int(cont.get(e[0], 0)) + 1
		print("QUATERNIUS: %d peças no mapa: %s" % [q.size(), str(cont)])
	var t := frames - a0
	var i := int(t / 90)
	if i >= LUGARES.size():
		return true
	for m in sim.P:
		m.hp = m.maxhp
	var p0 = sim.P[0]
	p0.x = cena.CENTRO.x + LUGARES[i].x * cena.PPM
	p0.y = cena.CENTRO.y + LUGARES[i].y * cena.PPM
	if sim.P.size() > 1:
		sim.P[1].x = cena.CENTRO.x + 30.0 * cena.PPM
		sim.P[1].y = cena.CENTRO.y + 30.0 * cena.PPM
		sim.P[1].bot = false
	if t % 90 == 80:
		root.get_texture().get_image().save_png(out.path_join("quaternius_%d.png" % i))
		print("print: quaternius_%d.png" % i)
	return false
