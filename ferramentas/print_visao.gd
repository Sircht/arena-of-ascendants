extends SceneTree
# Prova da linha de visão nítida: jogador parado, inimigo atrás de parede alta
# some inteiro (corpo, barra, nome) e reaparece ao sair pelo canto.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_visao.gd -- <pasta>

var cena
var out := "user://prints-visao"
var frames := 0
var t := -1
var log_txt: Array = []
const PPM := 24.0
var parede := Rect2()
var eu_m := Vector2.ZERO
var ini_m := Vector2.ZERO


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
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
		# parede alta perto do centro, grande o bastante para esconder atrás
		var melhor := 0.0
		for r_v in cena.mapa.altos:
			var r: Rect2 = r_v
			var area := r.size.x * r.size.y
			if r.get_center().length() < 22.0 and area > melhor and r.size.y >= 2.5:
				melhor = area
				parede = r
		var c := parede.get_center()
		eu_m = Vector2(parede.position.x - 5.0, c.y)
		ini_m = Vector2(parede.end.x + 3.0, c.y)
		eu.x = _px(eu_m).x
		eu.y = _px(eu_m).y
		ini.x = _px(ini_m).x
		ini.y = _px(ini_m).y
		log_txt.append("parede=%s eu=%s ini=%s" % [parede, eu_m, ini_m])
	t += 1
	for m in s.P:
		m.hp = maxf(m.hp, m.maxhp * 0.9)
		m.fire = false
		m.reveal_t = 0.0
	# inimigo parado atrás da parede até 2 s, depois anda para o norte e sai pelo canto
	var alvo_m := ini_m
	if t > 30:
		alvo_m = eu_m + Vector2(2.5, -1.0)   # volta para o lado visível do jogador
	if t == 75:
		# prova de reaparecer: entra no lado visível (a parede longa não tem vão perto)
		ini.x = _px(eu_m + Vector2(2.5, -1.0)).x
		ini.y = _px(eu_m + Vector2(2.5, -1.0)).y
	var alvo := _px(alvo_m)
	var d: Vector2 = alvo - Vector2(ini.x, ini.y)
	var dir := d.normalized() if d.length() > 8.0 else Vector2.ZERO
	ini.mx = dir.x
	ini.my = dir.y
	eu.mx = 0.0
	eu.my = 0.0
	eu.ax = ini.x
	eu.ay = ini.y
	if t % 15 == 0:
		log_txt.append("t=%.1fs ini_m=%s visto=%s corpo_visivel=%s" % [t / 30.0,
			Vector2((ini.x - cena.CENTRO.x) / PPM, (ini.y - cena.CENTRO.y) / PPM),
			s.seen_by(eu.team, ini), cena.corpos[1].visible])
	if t % 2 == 0 and t > 4:
		root.get_texture().get_image().save_png(out.path_join("quadros/q_%03d.png" % (t / 2)))
	for k in [30, 75, 110]:
		if t == k:
			root.get_texture().get_image().save_png(out.path_join("visao_%.1fs.png" % (t / 30.0)))
	if t >= 120:
		var f := FileAccess.open(out.path_join("visao_log.txt"), FileAccess.WRITE)
		f.store_string("\n".join(log_txt))
		print("\n".join(log_txt))
		return true
	return false
