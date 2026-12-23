extends SceneTree
# Evidência: partida de bots com atlas das skills, flipbooks Niagara P0, HUD e chat.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_atlas_bots.gd -- <pasta>

var cena
var out := "user://prints-atlas-bots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": "war", "diff": 2, "ffa_n": 6})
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


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _rodar() -> void:
	var sim = null
	for i in range(2400):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_atlas_bots: partida nao comecou")
		quit(1)
		return
	print("lutadores: ", sim.P.size())
	# bots perto do centro, ult pronta: atlas dispara pelas skills de verdade
	for j in range(sim.P.size()):
		var o = sim.P[j]
		o.bot = true
		o.ult = 100.0
		o.x = cena.CENTRO.x + (j % 3 - 1) * 130.0
		o.y = cena.CENTRO.y + (j / 3 - 1) * 110.0
	sim.fx.banners.clear()
	var atlas_vistos := {}
	for quadro in range(420):
		await process_frame
		for e in sim.fx.vfx3d_fila:
			if str(e.get("tipo", "")) == "atlas":
				atlas_vistos[str(e.get("nome", ""))] = true
		if quadro in [90, 180, 270]:
			await _salvar("bots_%d" % quadro)
		if quadro == 340:
			sim.open_chat("geral")
			await _salvar("bots_chat_hud")
			sim.close_chat()
	# disparo direto no heroi vivo, camera nele: um atlas de cada heroi + flipbooks
	var m = sim.P[0]
	m.bot = false
	m.hp = m.maxhp
	m.x = cena.CENTRO.x
	m.y = cena.CENTRO.y
	m.f = -0.4
	for j in range(1, sim.P.size()):
		sim.P[j].stun = 99.0
		sim.P[j].x = cena.CENTRO.x + 260.0
		sim.P[j].y = cena.CENTRO.y - 180.0
	cena.cam_alvo = cena._mundo(m.x, m.y)
	for quadro in range(20):
		await process_frame
	var chaves := ["war_q", "brom_q", "dk_r", "mag_r", "arc_r", "ves_r"]
	# destino da skill, nao o heroi: Q do Valeron nasce na origem, Brom no centro
	# da area (+deslocamento) e as ults de area no ponto mirado a frente
	var desloc := {"war_q": 0.0, "brom_q": 24.0, "dk_r": 220.0, "mag_r": 220.0, "arc_r": 220.0, "ves_r": 144.0}
	for idx in range(chaves.size()):
		var d: float = desloc[chaves[idx]]
		sim.fx.atlas_skill(chaves[idx], m.x + cos(-0.4) * d, m.y + sin(-0.4) * d, -0.4)
		sim.fx.vfx3d("slash_valeron", m.x, m.y, -0.4, 78.0, Color.ORANGE, 0.0, true)
		sim.fx.vfx3d("explosao", m.x + 90.0, m.y - 40.0, 0.0, 120.0, Color(0.62, 0.28, 1.0), 0.0, true)
		for quadro in range(10):
			await process_frame
		await _salvar("atlas_%s" % chaves[idx])
	print("atlas disparados pelos bots: ", atlas_vistos.size(), " ", atlas_vistos.keys())
	quit(0)
