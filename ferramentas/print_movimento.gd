extends SceneTree
# Prints e quadros para GIF do movimento e do HUD na partida 3D (Ascensão):
#   0-1 s    W+D sem atirar: o modelo vira para onde anda
#   1-2,5 s  W clicando a cada 0,5 s no inimigo à direita: corre olhando para a mira, sem girar entre os cliques
#   2,5-3,5 s S sem atirar: depois de 0,45 s volta a olhar para onde anda
#   3,5-4 s  parado
# Também salva o HUD (ícones das skills com recarga) e conta quantos projéteis saíram e até onde foram.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_movimento.gd -- <pasta> <herói>

const CTRL := preload("res://nucleo/controles.gd")
var cena
var out := "user://prints-movimento"
var cls := "arc"
var frames := 0
var a0 := -1
var base := Vector2.ZERO
var alvo := Vector2.ZERO
var yaw_ant := 0.0
var giro_max := 0.0
var fora_soma := 0.0
var t_clique := 0.0
var fora_n := 0
var fora_max := 0.0
var proj_max := 0.0


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	cls = args[1] if args.size() > 1 else cls
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros_" + cls))
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": cls,
		"diff": 1, "ffa_n": 6, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _solta() -> void:
	for a in ["cima", "baixo", "esq", "dir", "ataque"]:
		Input.action_release(CTRL.A(a))


func _process(_dt: float) -> bool:
	var dt_q := maxf(0.001, _dt)
	frames += 1
	if cena.sim == null or cena.carregando or cena.sim.state != "play" or cena.sim.P.size() < 2:
		return frames > 4000
	var sim = cena.sim
	sim.UI.IDIOMA.definir("pt")
	if sim.card_open:
		if sim.card_pick < 0:
			sim.choose_card(0)
		return false
	var P: Array = sim.P
	if a0 < 0:
		a0 = frames + 30
		base = Vector2(cena.CENTRO.x - 120.0, cena.CENTRO.y + 60.0)
		P[0].x = base.x
		P[0].y = base.y
		sim.mira3d = Callable(self, "_alvo")
	var t := frames - a0
	# inimigos parados num lugar fixo (alvo do tiro), sem morrer
	for i in range(1, P.size()):
		var m = P[i]
		m.bot = false   # sem IA: só o alvo, para o GIF mostrar o herói
		m.x = base.x + 300.0 if i == 1 else cena.CENTRO.x + 900.0 + float(i) * 60.0
		m.y = base.y - 40.0 if i == 1 else cena.CENTRO.y + 900.0
		m.mx = 0.0
		m.my = 0.0
		m.fire = false
		m.hp = m.maxhp
	P[0].hp = P[0].maxhp
	_solta()
	if t < 0:
		alvo = Vector2(P[0].x + 200.0, P[0].y)
		return false
	if t < 60:
		Input.action_press(CTRL.A("cima"))
		Input.action_press(CTRL.A("dir"))
		alvo = Vector2(P[0].x + 200.0, P[0].y - 150.0)
	elif t < 150:
		Input.action_press(CTRL.A("cima"))
		# cliques espaçados a cada 0,5 s de relógio (o xvfb roda devagar: conta tempo, não quadros)
		t_clique += _dt
		if t_clique >= 0.5 or t == 60:
			t_clique = 0.0
			Input.action_press(CTRL.A("ataque"))
		alvo = Vector2(P[1].x, P[1].y)
	elif t < 210:
		Input.action_press(CTRL.A("baixo"))
		alvo = Vector2(P[0].x + 200.0, P[0].y)
	# giro do modelo por quadro (procura o "girar no próprio eixo")
	var mod = cena.corpos[0].get_node_or_null("Modelo3D") if cena.corpos.size() > 0 else null
	if mod != null:
		var y: float = mod.rotation.y
		if t > 0 and t != 150 and t != 60:
			var dq := angle_difference(yaw_ant, y)
			giro_max = maxf(giro_max, absf(dq) / dt_q)
			# correndo e atirando (1-2,5 s): conta quantas vezes o giro troca de lado com força (= girar no eixo)
			# correndo e atirando (1,2-2,5 s): quanto o modelo fica fora da mira (antes ele virava
			# para o movimento entre um golpe e outro = girava no próprio eixo)
			if t > 70 and t < 150:
				var mira_yaw := atan2(cos(P[0].f), sin(P[0].f)) + deg_to_rad(float(mod.cfg.get("giro_graus", 0.0)))
				var fora := absf(angle_difference(y, mira_yaw))
				fora_soma += fora
				fora_n += 1
				fora_max = maxf(fora_max, fora)
				if OS.has_environment("DBG"):
					print("t=%d fora=%.0f ct=%.2f fire=%s lock=%.2f seq=%s yaw=%.2f mira=%.2f" % [t, rad_to_deg(fora), mod._combate_t, str(P[0].fire), P[0].lock, str(P[0].seq_left), y, mira_yaw])
		yaw_ant = y
	for p in sim.proj:
		if p.get("o") == P[0]:
			proj_max = maxf(proj_max, float(p["dist"]))
	if t % 20 == 0:
		print("t=%d pos=%s aim=%s alvo=%s f=%.2f" % [t, str(Vector2(P[0].x, P[0].y)), str(Vector2(P[0].ax, P[0].ay)), str(alvo), P[0].f])
	if t % 3 == 0 and t <= 240:
		root.get_texture().get_image().save_png(out.path_join("quadros_%s/q_%03d.png" % [cls, t / 3]))
	if t == 100:
		var img := root.get_texture().get_image()
		img.save_png(out.path_join("partida_%s.png" % cls))
		var h := img.get_height()
		img.get_region(Rect2i(0, int(h * 0.78), img.get_width(), int(h * 0.22))).save_png(out.path_join("hud_%s.png" % cls))
		print("print: partida_%s.png e hud_%s.png" % [cls, cls])
	if t > 245:
		_solta()
		if cena.synty != null:
			print("SYNTY: ", cena.synty.contagem, " disponivel ", cena.synty.disponivel())
		print("MOVIMENTO 3D %s: giro máximo do modelo %.0f graus/s; correndo e atirando, o modelo fica fora da mira em média %.0f graus (máx %.0f); projétil mais longe %.0f px (alcance %s)" % [cls, rad_to_deg(giro_max), rad_to_deg(fora_soma / maxf(1.0, fora_n)), rad_to_deg(fora_max), proj_max, str(sim.sk(P[0], "b").get("alcance", "corpo a corpo"))])
		return true
	return false


func _alvo() -> Vector2:
	return alvo
