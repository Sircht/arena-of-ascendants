extends SceneTree
# Quadros da mira na partida 3D: a tecla desce, a mira acompanha o cursor, a tecla sobe e a skill sai.
# Passa pelo mesmo caminho do teclado (play_press). Um aviso inimigo e uma zona ficam ao lado, para comparar.
# Uso: xvfb-run godot --path . --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/print_decals.gd -- <pasta> <classe> <teclas>
# Ex.: ... -- /tmp/fotos mag qr     (b = segurar o ataque básico)

const PPM := 24.0
const ANTES := 8       # passos com a tecla solta
const SEGURA := 40     # passos segurando
const DEPOIS := 20     # passos depois de soltar
var cena
var out := "user://prints-decals"
var cls := "mag"
var teclas := "qr"
var t := -1
var foco := Vector2.ZERO


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	cls = args[1] if args.size() > 1 else cls
	teclas = args[2] if args.size() > 2 else teclas
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Jogador", "f_name": "Jogador", "my_cls": cls,
		"diff": 1, "ffa_n": 3, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _por(m, x: float, y: float) -> void:
	m.x = cena.CENTRO.x + x * PPM
	m.y = cena.CENTRO.y + y * PPM
	m.hp = m.maxhp


func _process(_dt: float) -> bool:
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 3:
		return false
	var s = cena.sim
	if s.card_open:
		if s.card_pick < 0:
			s.choose_card(0)
		return false
	if s.fx != null:
		s.fx.banners.clear()
	var eu = s.P[0]
	t += 1
	if t == 0:
		s.adm["freeze"] = true
		s.mira3d = func(): return foco
	_por(eu, -4.0, 0.0)
	_por(s.P[1], 3.5, -1.0)
	_por(s.P[2], 6.0, 4.0)
	eu.ult = 100.0
	if t % 26 == 0:
		s.add_area({"o": s.P[1], "x": cena.CENTRO.x - 9.0 * PPM, "y": cena.CENTRO.y + 2.0 * PPM, "r": 50.0, "delay": 0.8,
			"dur": 0.0, "col": Color(1.0, 0.3, 0.25), "src": "q"})
	if t % 120 == 0:
		s.add_area({"o": s.P[1], "x": cena.CENTRO.x - 4.0 * PPM, "y": cena.CENTRO.y + 5.5 * PPM, "r": 50.0, "delay": 0.0,
			"dur": 4.0, "col": Color(0.72, 0.4, 1.0), "src": "e"})
	var ciclo := ANTES + SEGURA + DEPOIS
	var i := int(t / float(ciclo))
	if i >= teclas.length():
		return true
	var tecla := teclas[i]
	var p := t % ciclo
	var vai := clampf(float(p - ANTES) / SEGURA, 0.0, 1.0)
	foco = Vector2(eu.x, eu.y) + Vector2.from_angle(lerpf(-0.75, 0.35, smoothstep(0.0, 1.0, vai))) * 6.5 * PPM
	if p == 0:
		eu.cd[tecla] = 0.0
	if tecla == "b":
		if p == ANTES:
			Input.action_press(s.CTRL.A("ataque"))
		elif p == ANTES + SEGURA:
			Input.action_release(s.CTRL.A("ataque"))
	elif p == ANTES:
		s.play_press(tecla, true, false)
	elif p == ANTES + SEGURA:
		s.play_press(tecla, false, false)
	if t % 2 == 1:
		root.get_texture().get_image().save_jpg(out.path_join("%s_%s_%03d.jpg" % [cls, tecla, p]), 0.92)
	return false
