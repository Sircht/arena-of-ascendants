extends SceneTree
# Prints do login (gema inteira, logo Sircht com margem igual) e do hub.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_login_hub.gd -- <pasta> <sufixo>
var g
var out := "/tmp/login_hub"
var sufixo := "1080p"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	if a.size() > 1:
		sufixo = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	_rodar()

func _print(nome: String) -> void:
	for i in range(25):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + "_" + sufixo + ".png"))
	print("print: ", nome, "_", sufixo)

func _rodar() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(12):
		await process_frame
	g.settings["idioma"] = "pt"
	await _print("login")
	g.acc_name = "Christopher"
	g.f_name = "Christopher"
	g.my_cls = "aion"
	g.refresh_profile()
	g.go_hub()
	g.pause_open = false
	g.hub_msg = ""
	g.hub_msg_t = 0.0
	g.hub_tab = "jogar"
	await _print("hub")
	quit()
