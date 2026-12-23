extends SceneTree
# Prova do simulador do Dojo dentro do jogo: terminal com F, escolha do herói, dano com medidor,
# raias dos dummies atirando e faixa dos buffs.
# Uso: godot --path . --resolution 1280x800 -s res://ferramentas/print_dojo_simulador.gd -- <pasta>

var out := "user://prints-dojo"
var n := 0


func _initialize() -> void:
	_rodar()


func _quadros(q: int) -> void:
	for i in q:
		await process_frame


func _foto(nome: String) -> void:
	await _quadros(2)
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n, nome]))
	print("foto ", nome)


func _tecla(g, code: int) -> void:
	for apertada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = apertada
		g._input(ev)


func _clicar(g, pos: Vector2) -> void:
	for apertado in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = apertado
		ev.position = g.get_canvas_transform() * pos
		g._input(ev)


func _ir(g, x: float, y: float) -> void:
	g.P[0].x = x
	g.P[0].y = y
	await _quadros(25)
	g.fx.banners.clear()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://main.tscn")
	await _quadros(8)
	await create_timer(2.5).timeout
	var g = current_scene
	g.acc_name = "Christopher"
	g.my_cls = "vorana"
	g.go_training()
	while not ("carregando" in current_scene) or current_scene.carregando or current_scene.sim.state != "play":
		await process_frame
	g = current_scene.sim
	await _quadros(15)
	g.fx.banners.clear()
	await _foto("dojo_inicio")
	var c: Vector2 = g.CENTER
	await create_timer(1.6).timeout
	await _foto("raias_atirando")
	await _ir(g, c.x, c.y - 20.0)
	await _foto("quadra")
	await _ir(g, c.x - 84.0, c.y - 130.0)
	await _foto("terminal_perto")
	_tecla(g, KEY_F)
	print("F abriu: ", g.pick_open, " ", g.pick_alvo)
	_clicar(g, g.UIP.tile_rect(g, g.ORDER.find("atlas")).get_center())
	_clicar(g, g.UIP.skin_rect(1).get_center())
	g.pick_t = 1.0
	await _foto("escolha_atlas")
	_clicar(g, g.UIP.confirm_rect().get_center())
	await _ir(g, c.x + 10.0, c.y - 95.0)
	var alvo = g.DOJO.boneco_simulado(g)
	print("simulado: ", alvo.cls, " vida ", alvo.maxhp)
	for i in range(8):
		g.dmg(alvo, 90.0, g.P[0], {"src": "q", "kb": 500.0, "ka": 0.3})
		await _quadros(4)
	print("fora do altar: ", Vector2(alvo.x, alvo.y).distance_to(alvo.dhome))
	await _foto("dano_medidor")
	g.P[0].ult = 0.0
	g.P[0].ult_ready = false
	await _ir(g, c.x + 40.0, c.y + 160.0)
	await _foto("faixa_buffs")
	print("ult antes ", g.P[0].ult)
	g.P[0].x = c.x
	g.P[0].y = c.y + 190.0
	await _quadros(4)
	print("ult depois ", g.P[0].ult)
	await _foto("carga_pega")
	await _ir(g, c.x - 170.0, c.y + 190.0)
	print("buff de dano: ", g.P[0].buff_dano_t)
	await _foto("buff_dano")
	await _ir(g, c.x + 340.0, c.y - 150.0)
	await _foto("canto")
	_tecla(g, KEY_ESCAPE)
	await _foto("aba_esc")
	quit()
