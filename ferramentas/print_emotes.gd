extends SceneTree
# Tira prints da roda de emotes (segurar T) e do balão acima da cabeça, sem jogar.
# Uso: godot --path . -s res://ferramentas/print_emotes.gd -- <pasta>
# Gera roda_emotes.png (roda aberta, Rindo apontado), balao_emote.png e quadros
# balao_00.png... para montar o GIF do pop elástico.

var g
var out := "user://prints-emotes"
var frames := 0
var etapa := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.my_cls = "war"
	g.settings["idioma"] = "pt"


func salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome + ".png"))
	print("print: ", out.path_join(nome + ".png"))


func _process(_dt: float) -> bool:
	frames += 1
	if frames < 6:
		return false
	match etapa:
		0:
			g.acc_name = "Christopher"
			g.settings["idioma"] = "pt"
			g.UI.IDIOMA.definir("pt")
			g.mode = "1x1"
			g.foe_cls = ["dk"]
			g.begin()
			if g.state != "play":
				g.start_round()
			etapa = 1
			frames = 6
		1:
			if frames == 30:
				# roda aberta com o mouse apontando para Rindo (slot de cima, à direita)
				g.EMOTES.abrir(g)
				g.get_viewport().warp_mouse(Vector2(480, 300) + Vector2.from_angle(-PI / 6.0) * 118.0)
			if frames == 45:
				salvar("roda_emotes")
				g.EMOTES.cancelar()
				g.tocar_emote(g.P[0], "feliz")
				if g.P.size() > 1:
					g.P[1].emote_cd = 0.0
					g.tocar_emote(g.P[1], "bravo")
				etapa = 2
				frames = 6
		2:
			# quadros do pop elástico do balão (para o GIF) e o print parado no meio
			if frames >= 8 and frames <= 31:
				salvar("balao_%02d" % (frames - 8))
			if frames == 20:
				salvar("balao_emote")
			if frames >= 34:
				return true
	return false
