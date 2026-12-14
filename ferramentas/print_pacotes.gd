extends SceneTree
# Prints e quadros de GIF dos packs na partida 3D: flechas 3D da Lyra e poeira do dash (Synty,
# só na build completa), fogo/acerto/fumaça/brilhos (Crisp Juice) e as peças do Quaternius.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_pacotes.gd -- <pasta>
const CTRL := preload("res://nucleo/controles.gd")
var cena
var out := "user://prints-pacotes"
var frames := 0
var a0 := -1
var alvo := Vector2.ZERO


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "arc", "diff": 1, "ffa_n": 3, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _alvo() -> Vector2:
	return alvo


func _process(_dt: float) -> bool:
	frames += 1
	if cena.sim == null or cena.carregando or cena.sim.state != "play":
		return frames > 4000
	var sim = cena.sim
	sim.UI.IDIOMA.definir("pt")
	if sim.card_open:
		if sim.card_pick < 0:
			sim.choose_card(0)
		return false
	var P: Array = sim.P
	var base := Vector2(cena.CENTRO.x - 6.0 * cena.PPM, cena.CENTRO.y + 4.0 * cena.PPM)
	if a0 < 0:
		a0 = frames
		sim.mira3d = Callable(self, "_alvo")
		P[0].x = base.x
		P[0].y = base.y
	var t := frames - a0
	for i in range(1, P.size()):
		P[i].bot = false
		P[i].x = base.x + 9.0 * cena.PPM
		P[i].y = base.y + (i - 1.5) * 2.0 * cena.PPM
		P[i].hp = P[i].maxhp
		P[i].mx = 0.0
		P[i].my = 0.0
	P[0].hp = P[0].maxhp
	for a in ["ataque", "dash", "q", "cima", "baixo"]:
		Input.action_release(CTRL.A(a))
	alvo = Vector2(P[1].x, P[1].y)
	if t < 70:
		Input.action_press(CTRL.A("ataque"))
	elif t == 75:
		Input.action_press(CTRL.A("q"))
	elif t >= 100 and t < 104:
		alvo = Vector2(P[0].x, P[0].y - 300.0)
		Input.action_press(CTRL.A("dash"))
	if t == 40:
		# flecha lenta de prova (para o print pegar o modelo 3D parado no ar)
		for k in range(3):
			sim.spawn_proj(P[0], -0.6 + k * 0.6, 40.0, 400.0, 4.0, 0.0, {"src": "b"})
	if t == 60:
		var img0 := root.get_texture().get_image()
		var c0: Vector2 = cena.cam.unproject_position(cena._mundo(P[0].x, P[0].y) + Vector3(0, 1.0, 0))
		print("c0 ", c0, " img ", img0.get_size(), " vp ", root.get_visible_rect())
		img0.save_png(out.path_join("flechas_3d_full.png"))
	if t % 2 == 0 and t <= 150:
		var img := root.get_texture().get_image()
		img.get_region(Rect2i(400, 150, 800, 560)).save_png(out.path_join("quadros/q_%03d.png" % (t / 2)))
	if t in [30, 86, 104]:
		root.get_texture().get_image().save_png(out.path_join("pacotes_%d.png" % t))
	if t > 152:
		for a in ["ataque", "dash", "q"]:
			Input.action_release(CTRL.A(a))
		print("SYNTY: ", cena.synty.contagem, " disponivel ", cena.synty.disponivel())
		print("CRISP: ", cena.juice.contagem, " carregado ", cena.juice.tem_crisp())
		print("QUATERNIUS: ", cena.mapa.get("quaternius").size() if cena.mapa.get("quaternius") != null else 0)
		return true
	return false
