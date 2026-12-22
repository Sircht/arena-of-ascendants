extends SceneTree
# Prints das artes padronizadas: selecao solo, hub e pagina de herois (emblema).
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_artes_padronizadas.gd -- <pasta>
const UIS := preload("res://interface/ui_select.gd")
const IDIOMA := preload("res://interface/idioma.gd")
var g
var out := "user://prints-artes-padronizadas"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	_rodar()

func _print(nome: String) -> void:
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)

func _rodar() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in range(12):
		await process_frame
	g.settings["idioma"] = "pt"
	IDIOMA.definir("pt")
	g.acc_name = "Saint"
	g.acc_title = "Pioneiro da Ascensão"
	g.my_cls = "arc"
	g.state = "menu"
	g.mode = "ffa"
	g.modo3d = false
	UIS.choose(g, "arc")
	g.sel_anim = 1.0
	await _print("print-selecao")
	UIS.choose(g, "aion")
	g.sel_anim = 1.0
	await _print("print-selecao-aion")
	g.go_hub()
	g.pause_open = false
	g.hub_msg = ""
	g.hub_msg_t = 0.0
	g.hub_tab = "jogar"
	g.hub_anim = 1.0
	await _print("print-hub")
	g.hub_tab = "herois"
	g.gal_cls = "war"
	g.gal_anim = "idle"
	g.gal_pop = 1.0
	g.UIH.PERSONAGENS.aba_interna = "historia"
	await _print("print-pagina-herois")
	g.gal_cls = "aion"
	g.UIH.PERSONAGENS.aba_interna = "habilidades"
	g.UIH.PERSONAGENS.forma_aion = 1
	await _print("print-pagina-herois-aion-ponteiro")
	quit()
