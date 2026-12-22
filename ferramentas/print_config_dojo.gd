extends SceneTree
# Prova das Configurações e do Dojo com mouse e teclado de verdade: arrasta um volume, fecha e reabre,
# entra no Dojo, abre a aba com ESC, liga a ult cheia, fecha com ESC e troca de herói com H.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_config_dojo.gd -- <pasta> [en] [hub]
# "hub" para depois das configurações, sem entrar no Dojo.

var out := "user://prints-config"
var n := 0


func _initialize() -> void:
	_rodar()


func _quadros(q: int) -> void:
	for i in q:
		await process_frame


func _foto(nome: String) -> void:
	await _quadros(4)
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n, nome]))


func _mouse(g, tipo: String, pos: Vector2) -> void:
	var ev: InputEventMouse = InputEventMouseMotion.new() if tipo == "move" else InputEventMouseButton.new()
	if tipo == "move":
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = tipo == "aperta"
	ev.position = g.get_canvas_transform() * pos
	g._input(ev)


func _clicar(g, pos: Vector2) -> void:
	_mouse(g, "aperta", pos)
	_mouse(g, "solta", pos)


func _tecla(g, code: int) -> void:
	for apertada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = apertada
		g._input(ev)


func _linha(lista: Array, id: String) -> Dictionary:
	for l in lista:
		if l["id"] == id:
			return l
	return {}


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://main.tscn")
	await _quadros(8)
	await create_timer(2.5).timeout   # o logo da abertura sai antes
	var g = current_scene
	var cfg = g.UIPA.CFG
	g.settings["idioma"] = "en" if "en" in a else "pt"
	g.UIPA.apply(g)
	g.acc_name = "Christopher"
	g.my_cls = "war"
	g.go_hub()
	g.UIH.set_tab(g, "config")
	await _quadros(4)
	var aba = g.UIH.CONFIG
	var musica: Rect2 = cfg.trilho_de(_linha(aba.linhas(), "musica"))
	print("musica antes ", cfg.porcento(g, "musica"), "%")
	_mouse(g, "aperta", musica.get_center())
	_mouse(g, "move", musica.position + Vector2(musica.size.x * 0.35, 0))
	print("musica arrastando ", cfg.porcento(g, "musica"), "%  canal ", snappedf(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))), 0.01))
	await _foto("configuracoes_arrastando")
	_mouse(g, "solta", musica.position)
	g.accounts = g.ACC.new()
	g.settings = {}
	g.UIPA.load_settings(g)
	print("musica ao reabrir ", cfg.porcento(g, "musica"), "%")
	_tecla(g, KEY_ESCAPE)
	g.open_settings()
	await _foto("configuracoes_menu_esc")
	g.UIPA.close(g)
	if "hub" in a:
		quit()
		return
	g.go_training()
	while not ("carregando" in current_scene) or current_scene.carregando or current_scene.sim.state != "play":
		await process_frame
	g = current_scene.sim
	await _quadros(12)
	g.fx.banners.clear()
	g.P[0].ult = 0.0
	g.P[0].ult_ready = false   # senão o jogo acha que a ult acabou de sair
	await _foto("dojo_limpo")
	_tecla(g, KEY_ESCAPE)
	print("ESC abriu: ", g.pause_open, " ", g.pause_page)
	_clicar(g, _linha(g.UIPA.linhas(g), "dojo_ult")["c"].get_center())
	print("ult cheia: ", g.dojo_ult_cheia, " ult=", g.P[0].ult)
	await _foto("dojo_aba")
	_tecla(g, KEY_ESCAPE)
	print("ESC fechou: ", not g.pause_open, " estado=", g.state, " modo=", g.mode)
	await _foto("dojo_ult_cheia")
	_tecla(g, KEY_H)
	print("H abriu a escolha: ", g.pick_open)
	_clicar(g, g.UIP.tile_rect(g, g.ORDER.find("atlas")).get_center())
	await _quadros(4)
	g.pick_t = 1.0
	await _foto("dojo_escolha")
	_clicar(g, g.UIP.confirm_rect().get_center())
	await _quadros(8)
	print("herói agora: ", g.P[0].cls, " escolha aberta=", g.pick_open)
	g.fx.banners.clear()
	await _foto("dojo_heroi_trocado")
	quit()
