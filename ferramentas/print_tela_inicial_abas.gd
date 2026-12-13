extends SceneTree
# Prints PT da tela inicial por abas. Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_tela_inicial_abas.gd -- <pasta>
var g
var out := "user://prints-abas"
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	_rodar()
func _salvar(nome: String) -> void:
	for i in range(35): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)
func _rodar() -> void:
	for i in range(10): await process_frame
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	g.acc_name = "Christopher"
	g.state = "login"
	g.f_name = "Christopher"
	g.sync_text_inputs()
	await _salvar("login")
	for aba in ["jogar", "herois", "missoes", "loja", "config"]:
		g.settings["idioma"] = "pt"
		g.UI.IDIOMA.definir("pt")
		g.my_cls = "war"
		g.go_hub()
		g.hub_tab = aba
		g.pause_open = false
		g.prof["daily"] = {}
		await _salvar("aba_" + aba)
	quit(0)
