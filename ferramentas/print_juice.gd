extends SceneTree
# Prints e quadros para GIF dos efeitos com juice na partida 3D (arena3d/efeitos_juice.gd):
# escudo (entra, apanha, quebra), cura, buffs de dano/velocidade/regeneração, acerto, queda
# com fumaça e o fogo do quadrante de lava. Os estados são forçados nos lutadores, sem jogar.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_juice.gd -- <pasta> [--lava]

var cena
var out := "user://prints-juice"
var frames := 0
var a0 := -1
var lava := false
var base := Vector2.ZERO
const OFS := [Vector2(0, 0), Vector2(-80, -40), Vector2(80, -40), Vector2(-90, 50), Vector2(90, 50), Vector2(0, 80), Vector2(-160, 10), Vector2(160, 10)]


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	lava = "--lava" in args
	args = args.filter(func(a): return not str(a).begins_with("--"))
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _process(_dt: float) -> bool:
	frames += 1
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 6:
		return frames > 3000
	cena.sim.UI.IDIOMA.definir("pt")
	if cena.sim.card_open:
		if cena.sim.card_pick < 0:
			cena.sim.choose_card(0)   # escolhe a 1ª carta e segue (o print é dos efeitos)
		return false
	var P: Array = cena.sim.P
	if a0 < 0:
		a0 = frames + 60
		# perto do centro, ou no quadrante de lava (fogos acesos)
		base = Vector2(cena.CENTRO.x + (24.0 * 24.0 if lava else 0.0), cena.CENTRO.y + (24.0 * 24.0 if lava else 4.0 * 24.0))
	for i in range(P.size()):
		var m = P[i]
		m.x = base.x + OFS[i % OFS.size()].x
		m.y = base.y + OFS[i % OFS.size()].y
		m.mx = 0.0
		m.my = 0.0
		m.fire = false
		if frames < a0 + 70 or i != 5:
			m.hp = maxf(m.hp, 1.0)
	var t := frames - a0
	if t == 0:
		P[0].escudo = P[0].maxhp * 0.25
		P[0].escudo_t = 6.0
	if t == 18:
		P[1].hp = P[1].maxhp * 0.45
	if t == 20:
		P[1].hp = P[1].maxhp * 0.85
	if t == 28:
		P[2].buff_dano_t = 8.0
	if t == 36:
		P[3].buff_vel_t = 8.0
	if t == 44:
		P[4].hp = P[4].maxhp * 0.6
		P[4].regen_t = 8.0
		P[4].regen = 0.02
	if t == 52:
		P[0].escudo *= 0.5
	if t == 62:
		P[6].hp = P[6].hp * 0.7
	if t == 70:
		P[5].hp = 0.0
	if t == 84:
		P[0].escudo = 0.0
	if t >= 0 and t <= 120 and t % 2 == 0:
		root.get_texture().get_image().save_png(out.path_join("quadros/q_%03d.png" % (t / 2)))
	if t in [24, 46, 86]:
		root.get_texture().get_image().save_png(out.path_join("juice_%d.png" % t))
		print("print: juice_%d.png" % t)
	if t > 122:
		print("efeitos: ", cena.juice.contagem, " crisp: ", cena.juice.tem_crisp())
		return true
	return false
