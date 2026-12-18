extends SceneTree
# Prova da selecao solo em 18/12/2026: bloco de modo e bots fora do topo
# direito e boneco exposto estavel, sem alternar arte. GIF continuo de mais
# de 6 segundos com rodinha rolando a grade e o Aion parado no destaque.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_selecao_sem_modo.gd -- <pasta>

const UIS := preload("res://interface/ui_select.gd")
const IDIOMA := preload("res://interface/idioma.gd")

var g
var out := "/tmp/selecao-sem-modo"
var frames := 0
var tempo := 0.0
var proximo_quadro := 0.0
var gif_n := 0
var etapa := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)


func salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(nome))
	print("print: ", nome, " grade_scroll=", UIS.grade_scroll, " heroi=", g.my_cls, " sel_anim=", snappedf(g.sel_anim, 0.01))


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


func _process(dt: float) -> bool:
	frames += 1
	if frames == 6:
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
		return false
	if frames < 16:
		return false
	if etapa == 0:
		salvar("print-selecao-sem-modo-bots.png")
		etapa = 1
		tempo = 0.0
		proximo_quadro = 0.0
		return false
	if etapa == 1:
		tempo += dt
		if tempo >= proximo_quadro:
			quadro_gif()
			proximo_quadro += 0.25
		# eventos da rodinha por tempo, uma vez cada
		if tempo > 1.0 and not has_meta("r1"):
			set_meta("r1", true)
			rodinha(UIS.card_rect(g, 6).get_center(), true)
		if tempo > 2.0 and not has_meta("r2"):
			set_meta("r2", true)
			rodinha(UIS.card_rect(g, 6).get_center(), false)
		if tempo > 3.5 and not has_meta("r3"):
			set_meta("r3", true)
			rodinha(UIS.grade_scrollbar_rect(g).get_center(), true)
		if tempo > 5.0 and not has_meta("r4"):
			set_meta("r4", true)
			rodinha(UIS.grade_scrollbar_rect(g).get_center(), false)
		if tempo >= 7.0:
			etapa = 2
			tempo = 0.0
			g.my_cls = "atlas"
			g.sel_anim = 1.0
			UIS.grade_scroll = 1
			print("fim gif: quadros=", gif_n, " grade_scroll=", UIS.grade_scroll)
		return false
	tempo += dt
	if tempo > 0.6:
		salvar("print-selecao-atlas.png")
		print("fim: heroi=", g.my_cls)
		return true
	return false
