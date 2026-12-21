extends SceneTree
## Prova Atlas real do jogo no Dojo, sem arte gerada: 8 direcoes idle, virada, ataque e print a 60 graus. Timing/peso em data/atlas_animacao.json.
func _capturar(nome: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("/tmp/" + nome)
	print("[atlas] ", nome)
func _sim_atual(cena):
	var atual = current_scene
	if atual != null and atual.get("sim") != null: return atual.sim
	return cena
func _init() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	var cena = load("res://main.tscn").instantiate()
	root.add_child.call_deferred(cena)
	await create_timer(4.0).timeout
	var skin_id := OS.get_environment("SKIN") if OS.has_environment("SKIN") else "alpha"
	if not cena.prof.has("equip"): cena.prof["equip"] = {}
	cena.prof["equip"]["skin"] = "skin_atlas_" + skin_id
	cena.my_cls = OS.get_environment("HEROI") if OS.has_environment("HEROI") else "atlas"
	load("res://interface/ui_hub.gd").go_select(cena, "treino")
	await create_timer(2.0).timeout
	cena.my_cls = OS.get_environment("HEROI") if OS.has_environment("HEROI") else "atlas"
	await _capturar("skin-" + skin_id + "-selecao.png")
	cena.prof["equip"]["skin"] = "skin_atlas_" + skin_id
	cena.begin()
	cena.prof["equip"]["skin"] = "skin_atlas_" + skin_id
	cena.hide()
	var sim = null
	for i in range(180):
		await create_timer(1.0).timeout
		sim = _sim_atual(cena)
		if sim != null and sim.state == "play" and sim.P.size() >= 1: break
	if sim == null or sim.P.is_empty():
		push_error("ATLAS FALHOU: Dojo sem lutador")
		quit(1)
		return
	sim.state = "play"
	sim.card_open = false
	if not cena.prof.has("equip"): cena.prof["equip"] = {}
	cena.prof["equip"]["skin"] = "skin_atlas_" + skin_id
	if not sim.prof.has("equip"): sim.prof["equip"] = {}
	sim.prof["equip"]["skin"] = "skin_atlas_" + skin_id
	print("SKIN_PROVA=", sim.prof["equip"])
	await create_timer(2.0).timeout
	var graus: Array = [0, 45, 90, 135, 180, 225, 270, 315]
	for g in graus:
		var m = sim.P[0]
		m.f = deg_to_rad(float(g))
		m.vx = 0.0
		m.vy = 0.0
		await create_timer(0.35).timeout
		await _capturar("prova-atlas-%03d.png" % int(g))
	var m60 = sim.P[0]
	m60.f = deg_to_rad(60.0)
	m60.x = 480.0
	m60.y = 380.0
	m60.vx = 0.0
	m60.vy = 0.0
	await create_timer(0.35).timeout
	await _capturar("prova-atlas-60.png")
	for passo in range(6):
		var mv = sim.P[0]
		mv.f = deg_to_rad(float(passo) * 30.0)
		mv.vx = 0.0
		mv.vy = 0.0
		await create_timer(0.12).timeout
		await _capturar("prova-atlas-virada-%d.png" % passo)
	for passo in range(6):
		var ma = sim.P[0]
		ma.fire = true
		ma.aim = "b"
		await create_timer(0.12).timeout
		await _capturar("prova-atlas-ataque-%d.png" % passo)
	print("[atlas] ok lutadores=", sim.P.size(), " cls=", sim.P[0].cls)
	quit(0)
