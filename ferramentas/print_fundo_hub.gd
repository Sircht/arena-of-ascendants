extends SceneTree
# Prints do fundo novo do hub: aba JOGAR e COLECAO.
# Uso: XDG_DATA_HOME=/tmp/fh xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_fundo_hub.gd -- <pasta>
var g
var out := "/tmp/fundo_hub"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	_rodar()

func _print(nome: String) -> void:
	for i in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)

func _rodar() -> void:
	var acc = load("res://nucleo/accounts.gd").new()
	if not acc.exists("BetaTeste"):
		acc.register("BetaTeste", "senha12345", "senha12345")
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(12):
		await process_frame
	g.settings["idioma"] = "pt"
	g.UI.IDIOMA.definir("pt")
	g.acc_name = "BetaTeste"
	g.f_name = "BetaTeste"
	g.my_cls = "war"
	g.refresh_profile()
	g.go_hub()
	g.pause_open = false
	g.hub_msg = ""
	g.hub_msg_t = 0.0
	g.hub_tab = "jogar"
	await _print("hub")
	g.hub_tab = "colecao"
	await _print("colecao")
	quit()
