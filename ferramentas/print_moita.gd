extends SceneTree
# Quadros para GIF da regra das moitas na Arena dos Anéis (partida 3D de verdade, 2 lutadores).
#  inimigo: a câmera é do jogador (P0) parado perto da moita; o inimigo entra na moita e some
#           (corpo, barra e nome). Depois ele bate de dentro da moita: aparece pelo tempo do balance
#           e some de novo.
#  proprio: o jogador entra na moita: corpo meio transparente + folhinha verde ao lado da barra.
#           Ele apanha: folha laranja piscando e corpo normal (está visível). Passou o tempo, some de novo.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_moita.gd -- <pasta> inimigo|proprio

var cena
var out := "user://prints-moita"
var cenario := "inimigo"
var frames := 0
var t := -1
var log_txt: Array = []
const PPM := 24.0


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	cenario = args[1] if args.size() > 1 else cenario
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros_" + cenario))
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher", "my_cls": "war",
		"diff": 1, "ffa_n": 2, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _apertar(dir: Vector2) -> void:
	var CTRL = cena.sim.CTRL
	for a in ["esq", "dir", "cima", "baixo"]:
		Input.action_release(CTRL.A(a))
	if dir.length() < 0.1:
		return
	dir = dir.normalized()
	if dir.x > 0.05: Input.action_press(CTRL.A("dir"), dir.x)
	if dir.x < -0.05: Input.action_press(CTRL.A("esq"), -dir.x)
	if dir.y > 0.05: Input.action_press(CTRL.A("baixo"), dir.y)
	if dir.y < -0.05: Input.action_press(CTRL.A("cima"), -dir.y)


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
	var P: Array = s.P
	var eu = P[0]
	var ini = P[1]
	ini.peer = 99   # o bot não pensa: o roteiro abaixo anda com ele (sem rede ativa, ninguém manda tecla)
	var moita: Rect2 = s.obs_draw[0]["r"]
	var c := moita.get_center() + Vector2(0, -10.0)   # pé no centro da moita
	if t < 0:
		t = 0
		# começa longe da zona de dano, perto da moita 0
		if cenario == "inimigo":
			eu.x = c.x + 4.5 * PPM; eu.y = c.y + 1.0 * PPM
			ini.x = c.x - 6.0 * PPM; ini.y = c.y
		else:
			eu.x = c.x + 5.0 * PPM; eu.y = c.y
			ini.x = c.x - 7.0 * PPM; ini.y = c.y + 1.0 * PPM
	t += 1
	for m in P:
		m.hp = maxf(m.hp, m.maxhp * 0.7)
		m.fire = false
	var anda = eu if cenario == "proprio" else ini
	var para := c
	var d: Vector2 = para - Vector2(anda.x, anda.y)
	var dir := d.normalized() if d.length() > 6.0 else Vector2.ZERO
	if t > 150:
		dir = Vector2.ZERO
	if cenario == "proprio":
		_apertar(dir)
		ini.mx = 0.0; ini.my = 0.0
		eu.ax = eu.x - 200.0; eu.ay = eu.y
	else:
		_apertar(Vector2.ZERO)
		ini.mx = dir.x; ini.my = dir.y
		eu.ax = c.x; eu.ay = c.y
	# o escondido bate (inimigo) ou apanha (proprio) aos 3,3 s
	if t == 100:
		if cenario == "inimigo":
			s.dmg(eu, 1.0, ini)   # bateu de dentro da moita: revela por moita_revela_ao_bater
		else:
			s.dmg(eu, 1.0, ini)   # apanhou dentro da moita: revela por moita_revela_ao_apanhar
	var alvo = anda
	var visto_pelo_inimigo: bool = s.seen_by(1 - alvo.team if alvo.team <= 1 else 0, alvo)
	if t % 15 == 0:
		log_txt.append("t=%.1fs na_moita=%s escondido=%s reveal=%.2f visto_pelo_inimigo=%s corpo_inimigo_visivel=%s" % [
			t / 30.0, s.bush_at(alvo.x, alvo.y + 10.0) >= 0, s.escondido_na_moita(alvo), alvo.reveal_t,
			visto_pelo_inimigo, cena.corpos[1].visible])
	if t % 2 == 0 and t > 4:
		root.get_texture().get_image().save_png(out.path_join("quadros_%s/q_%03d.png" % [cenario, t / 2]))
	for k in [40, 80, 104, 140, 170]:
		if t == k:
			root.get_texture().get_image().save_png(out.path_join("%s_%.1fs.png" % [cenario, t / 30.0]))
	if t >= 180:
		var f := FileAccess.open(out.path_join("%s_log.txt" % cenario), FileAccess.WRITE)
		f.store_string("\n".join(log_txt))
		print("\n".join(log_txt))
		return true
	return false
