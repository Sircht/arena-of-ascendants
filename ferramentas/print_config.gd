extends SceneTree
# Print da aba CONFIG do hub: som, idioma, tela, perfil e conquistas direto na tela, sem submenu.
# Uso: xvfb-run godot --path . --resolution 1600x1000 -s res://ferramentas/print_config.gd -- <pasta> [pt|en]

var g
var out := "user://prints-config"
var idioma := "pt"
var frames := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		idioma = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)


func _process(_dt: float) -> bool:
	frames += 1
	if frames == 6:
		g.acc_name = "Christopher"
		g.settings["idioma"] = idioma
		g.UI.IDIOMA.definir(idioma)
		g.go_hub()
		g.hub_tab = "config"
	if frames == 45:
		var nome := "config_tudo_na_tela_%s.png" % idioma
		root.get_texture().get_image().save_png(out.path_join(nome))
		print("print: ", nome)
		return true
	return false
