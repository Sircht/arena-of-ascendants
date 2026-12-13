extends SceneTree
# Evidência da HUD circular estilo BAPBAP em combate, recarga, ult pronta, buff e draft.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_hud_bapbap.gd -- <pasta>
# Repetir em 1920x1080. Para vídeo, acrescente --write-movie arquivo.avi --fixed-fps 30 antes do -s.

var cena
var out := "user://prints-hud-bapbap"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": "war", "diff": 1, "ffa_n": 4})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


func _apertar(tecla: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = true
	root.push_input(ev)
	var solta := ev.duplicate()
	solta.pressed = false
	root.push_input(solta)


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame
	await RenderingServer.frame_post_draw


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	var arquivo := "%s_%dx%d.png" % [nome, img.get_width(), img.get_height()]
	img.save_png(out.path_join(arquivo))
	print("print: ", out.path_join(arquivo))


func _preparar(sim) -> void:
	var m = sim.P[0]
	m.bot = false
	m.pname = "Saint"
	m.title = "ADM"
	m.x = cena.CENTRO.x - 120.0
	m.y = cena.CENTRO.y + 80.0
	m.ax = m.x + 220.0
	m.ay = m.y - 60.0
	m.f = -0.25
	m.hp = m.maxhp * 0.78
	m.ghost_hp = m.maxhp * 0.9
	m.cards = ["ampulheta", "broquel", "terceiro_ato"]
	cena.cam_alvo = cena._mundo(m.x, m.y)
	sim.rodada_t = 18.0
	sim.zone_manager.tempo = 18.0
	sim.fx.banners.clear()
	for i in range(1, sim.P.size()):
		var o = sim.P[i]
		o.bot = false
		o.mx = 0.0
		o.my = 0.0
		o.fire = false
		o.stun = 99.0
		o.root = 99.0
		o.lock = 99.0
		o.seq = []
		o.seq_left = 0.0
		o.x = cena.CENTRO.x + 150.0 + i * 95.0
		o.y = cena.CENTRO.y - 40.0 + i * 55.0
		o.hp = o.maxhp * (0.55 + i * 0.12)


func _rodar() -> void:
	var sim = null
	var draft_salvo := false
	for i in range(1800):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and not draft_salvo:
			await _esperar(75)
			_salvar("hud_draft")
			draft_salvo = true
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_hud_bapbap: partida não começou")
		quit(1)
		return
	_preparar(sim)
	var m = sim.P[0]
	# combate limpo, tudo pronto
	m.cd = {"b": 0.0, "q": 0.0, "e": 0.0, "s": 0.0, "r": 0.0, "p": 0.0}
	m.ult = 64.0
	await _esperar(45)
	_salvar("hud_combate")
	# recargas radiais em estágios diferentes
	m.cd = {"b": 0.18, "q": 3.4, "e": 5.8, "s": 1.7, "r": 0.0, "p": 18.0}
	m.ult = 82.0
	await _esperar(35)
	_salvar("hud_cooldown")
	# ultimate pronta, pulso dourado
	m.cd = {"b": 0.0, "q": 0.0, "e": 0.0, "s": 0.0, "r": 0.0, "p": 0.0}
	m.ult = 100.0
	await _esperar(35)
	_salvar("hud_ult_pronta")
	# buffs ativos à direita, junto de passiva e cartas
	m.buff_dano_t = 8.5
	m.buff_vel_t = 5.0
	m.regen_t = 7.0
	m.escudo = m.maxhp * 0.12
	m.escudo_t = 99.0
	await _esperar(45)
	_salvar("hud_buff")
	quit(0)
