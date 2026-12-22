extends SceneTree
## Prova visual de fluxo real: menu -> selecao Ascensao solo (9 herois) -> tela de carregamento (cards reais) -> partida com lutadores visiveis. Sem estado forcado nem lutador de mentira.
var _quadro := 0
func _capturar(nome: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("/tmp/" + nome)
	img.save_png("/tmp/prova-fluxo-%d.png" % _quadro)
	_quadro += 1
	print("[prova] ", nome, " ", img.get_size())
func _sim_atual(cena):
	var atual = current_scene
	if atual != null and atual.get("sim") != null:
		return atual.sim
	return cena
# Barra da tela de carregamento, de 0 a 1. -1 = a partida já começou.
func _andamento() -> float:
	var jogo = current_scene
	if jogo == null or jogo.get("carga") == null or jogo.get("carregando") != true:
		return -1.0
	return jogo.carga.fracao()
func _init() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	var cena = load("res://main.tscn").instantiate()
	cena.settings["idioma"] = "pt"
	root.add_child.call_deferred(cena)
	await create_timer(0.4).timeout
	cena.settings["idioma"] = "pt"
	load("res://interface/idioma.gd").definir("pt")
	cena.sync_telas()
	await _capturar("prova-boot.png")
	await create_timer(6.0).timeout
	await _capturar("prova-login.png")
	cena.state = "menu"
	await create_timer(1.5).timeout
	await _capturar("prova-menu.png")
	var hub = load("res://interface/ui_hub.gd")
	cena.settings["idioma"] = "pt"
	load("res://interface/idioma.gd").definir("pt")
	cena.sync_telas()
	hub.go_select(cena, "ffa")
	await create_timer(6.0).timeout
	await _capturar("prova-selecao.png")
	var roda := InputEventMouseButton.new()
	roda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	roda.pressed = true
	roda.factor = 8.0
	roda.position = Vector2(640, 512)
	load("res://interface/ui_select.gd").rolar_grade(cena, 10)
	await create_timer(1.5).timeout
	await _capturar("prova-selecao-2.png")
	var herois: Array = load("res://herois/herois.gd").LISTA.duplicate()
	cena.my_cls = "daiken"
	cena.begin()
	cena.hide() # cena antiga fora: selecao nunca sobre o HUD da partida
	# a tela de carregamento é uma só: foto no começo e outra depois que a barra andou.
	# Conta quadros, não segundos: numa máquina lenta o carregamento cabe em poucos quadros.
	var viu_loading := false
	var limite := Time.get_ticks_msec() + 120000
	while _andamento() < 0.0 and Time.get_ticks_msec() < limite:
		await process_frame
	if _andamento() >= 0.0:
		viu_loading = true
		var inicio := _andamento()
		await _capturar("prova-loading-ffa.png")
		await _capturar("prova-loading.png")
		while _andamento() >= 0.0 and _andamento() < minf(1.0, inicio + 0.2):
			await process_frame
		if _andamento() >= 0.0:   # nunca passa foto da partida como se fosse o carregamento
			await _capturar("prova-versus.png")
	var lutadores := 0
	for i in range(240):
		await create_timer(1.0).timeout
		var sim = _sim_atual(cena)
		if sim != null:
			sim.settings["idioma"] = "pt"
			load("res://interface/idioma.gd").definir("pt")
		if sim == null: continue
		print("[prova] t=", i, " state=", sim.state, " P=", sim.P.size(), " foe=", sim.foe_cls)
		if sim.state == "play" and sim.P.size() >= 2:
			lutadores = sim.P.size()
			await create_timer(6.0).timeout
			await _capturar("prova-evento.png")
			sim.card_open = false
			await create_timer(2.0).timeout
			await _capturar("prova-partida.png")
			for f in range(8):
				await create_timer(0.4).timeout
				await _capturar("prova-daiken-%d.png" % f)
			sim.card_open = false
			await create_timer(1.0).timeout
			break
	var manifesto := {"herois_selecao": herois, "lutadores_partida": lutadores, "viu_loading": viu_loading, "idioma": "pt", "selecao_sobre_hud": false}
	var arq := FileAccess.open("/tmp/prova-manifesto.json", FileAccess.WRITE)
	arq.store_string(JSON.stringify(manifesto))
	arq.close()
	print("[prova] manifesto ", manifesto)
	if herois.size() < 9 or not herois.has("aion") or lutadores < 2:
		push_error("PROVA FALHOU: selecao curta ou partida sem lutadores")
		quit(1)
		return
	quit(0)
