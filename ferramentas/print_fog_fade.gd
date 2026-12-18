extends SceneTree
# Prova da fog com fade tipo BAPBAP: jogador parado ao lado de parede alta,
# inimigo escondido atrás dela, depois o jogador anda ao redor do canto e o
# inimigo reaparece. A borda da fog desliza suave e o fora de visão continua
# legível, sem véu preto e sem círculo duro.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_fog_fade.gd -- <pasta>

var cena
var out := "user://prints-fog-fade"
var t := -1
var log_txt: Array = []
const PPM := 24.0
var parede := Rect2()
var eu_m := Vector2.ZERO
var ini_m := Vector2.ZERO
var rota: Array = []
var visto_antes := false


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
	s.queue_redraw()
	s.zone_manager.tempo = 0.0
	s.rodada_t = 0.0
	if s.fx != null:
		s.fx.banners.clear()   # prova da fog sem banner tampando a cena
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
		vis.x = _px(eu_m + Vector2(-2.5, 4.0)).x
		vis.y = _px(eu_m + Vector2(-2.5, 4.0)).y
		ini.pname = "Escondido"
		vis.pname = "Visivel"
		rota = [Vector2(eu_m.x, parede.end.y + 3.5),
			Vector2(parede.end.x + 1.5, parede.end.y + 3.5),
			Vector2(parede.end.x + 1.5, c.y)]
		s.set_process(false)   # cena montada: quem anda é o roteiro, passo a passo
		log_txt.append("parede=%s eu=%s ini=%s rota=%s" % [parede, eu_m, ini_m, rota])
	t += 1
	for m in s.P:
		m.hp = maxf(m.hp, m.maxhp * 0.9)
		m.fire = false
		m.reveal_t = 0.0
		m.invis_t = 0.0
	ini.mx = 0.0
	ini.my = 0.0
	vis.mx = 0.0
	vis.my = 0.0
	eu.ax = ini.x
	eu.ay = ini.y
	# parado no começo para o print da cena, depois anda a rota ao redor do canto
	if t > 35 and not rota.is_empty():
		var alvo: Vector2 = _px(rota[0])
		var d: Vector2 = alvo - Vector2(eu.x, eu.y)
		if d.length() < 6.0:
			rota.pop_front()
		else:
			var passo: Vector2 = d.normalized() * 0.22 * PPM
			eu.x += passo.x
			eu.y += passo.y
			eu.vx = passo.x * 8.0
			eu.vy = passo.y * 8.0
			eu.mx = d.normalized().x
			eu.my = d.normalized().y
	else:
		eu.mx = 0.0
		eu.my = 0.0
		eu.vx = 0.0
		eu.vy = 0.0
	var visto: bool = s.seen_by(eu.team, ini)
	if visto != visto_antes:
		visto_antes = visto
		log_txt.append("t=%.1fs escondido visto=%s corpo_visivel=%s" % [t / 30.0, visto, cena.corpos[1].visible])
	if t % 30 == 0:
		log_txt.append("t=%.1fs eu_m=%s escondido_visto=%s visivel_visto=%s" % [t / 30.0,
			Vector2((eu.x - cena.CENTRO.x) / PPM, (eu.y - cena.CENTRO.y) / PPM),
			visto, s.seen_by(eu.team, vis)])
	if t > 8:
		root.get_texture().get_image().save_png(out.path_join("quadros/q_%03d.png" % t))
	if t == 30:
		root.get_texture().get_image().save_png(out.path_join("print_cena.png"))
	if t >= 220 or (t > 60 and rota.is_empty()):
		root.get_texture().get_image().save_png(out.path_join("print_fim.png"))
		log_txt.append("fim t=%.1fs escondido_visto=%s corpo_visivel=%s" % [t / 30.0, visto, cena.corpos[1].visible])
		var f := FileAccess.open(out.path_join("fog_log.txt"), FileAccess.WRITE)
		f.store_string("\n".join(log_txt))
		print("\n".join(log_txt))
		return true
	return false
