extends SceneTree
# Prova da selecao solo em 18/12/2026: grade rolando so com a rodinha do
# mouse e as duas setas do destaque fora. Os eventos de rodinha sao reais,
# entram pelo _input do main.gd com a posicao convertida para a janela.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_selecao_rodinha.gd -- <pasta>

const UIS := preload("res://interface/ui_select.gd")
const IDIOMA := preload("res://interface/idioma.gd")

var g
var out := "/tmp/selecao-rodinha"
var frames := 0
var gif_n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)


func salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(nome))
	print("print: ", nome, " grade_scroll=", UIS.grade_scroll)


func quadro_gif() -> void:
	gif_n += 1
	salvar("gif_%02d.png" % gif_n)


# rodinha de verdade sobre um ponto do quadro logico 960x600
func rodinha(ponto: Vector2, para_baixo: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_DOWN if para_baixo else MOUSE_BUTTON_WHEEL_UP
	ev.pressed = true
	ev.factor = 1.0
	ev.position = g.get_canvas_transform() * ponto
	g._input(ev)


func _process(_dt: float) -> bool:
	frames += 1
	match frames:
		6:
			g.acc_name = "Saint"
			g.settings["idioma"] = "pt"
			IDIOMA.definir("pt")
			g.state = "menu"
			g.mode = "ffa"
			g.diff = 1
			g.modo3d = true
			g.my_cls = "aion"
			g.sel_skill = 0
			g.sel_anim = 1.0
			g.sel_phase = "pick"
			UIS.filtro = ""
			UIS.grade_scroll = 0
			UIS.soltar_barra()
		16:
			salvar("print-selecao-sem-setas.png")
			quadro_gif()
		24:
			quadro_gif()
			rodinha(UIS.card_rect(g, 6).get_center(), true)
		32:
			quadro_gif()
		44:
			quadro_gif()
			rodinha(UIS.card_rect(g, 6).get_center(), false)
		52:
			quadro_gif()
		64:
			quadro_gif()
			rodinha(UIS.grade_scrollbar_rect(g).get_center(), true)
		72:
			quadro_gif()
		84:
			quadro_gif()
			rodinha(UIS.grade_scrollbar_rect(g).get_center(), false)
		92:
			quadro_gif()
			print("fim: grade_scroll=", UIS.grade_scroll, " heroi=", g.my_cls)
			return true
	return false
