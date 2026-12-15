extends SceneTree
# Prova do menu do ESC: lobby, menu, configurações, voltar, confirmação de fechar e cancelar.
# Uso: godot --path . --resolution 1280x800 -s res://ferramentas/print_menu_esc.gd -- <pasta>

var g
var out := "user://prints-menu-esc"
var n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	_rodar()


func _salvar() -> void:
	for i in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join("%02d.png" % n))
	print("quadro ", n, " pagina=", g.pause_page, " aberto=", g.pause_open)
	n += 1


func _esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	g._input(ev)


func _clicar(id: String) -> void:
	for b in g.UIPA.buttons(g):
		if b[1] == id:
			g.UIPA.press(g, id)
			return
	push_error("botao nao achado: " + id)


func _rodar() -> void:
	for i in range(10):
		await process_frame
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	g.acc_name = "Christopher"
	g.my_cls = "war"
	g.go_hub()
	g.hub_tab = "jogar"
	g.pause_open = false
	await _salvar()          # lobby
	_esc()
	await _salvar()          # menu do ESC no lobby
	_clicar("config")
	await _salvar()          # configurações
	_esc()
	await _salvar()          # ESC volta ao menu
	_clicar("quit")
	await _salvar()          # confirmação clara de fechar
	_clicar("back")
	await _salvar()          # cancelar volta ao menu
	_esc()
	await _salvar()          # ESC fecha o menu, jogo continua
	quit()
