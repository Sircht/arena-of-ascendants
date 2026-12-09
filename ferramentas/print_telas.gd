extends SceneTree
# Tira prints das telas de menu sem jogar (para revisar o visual).
# Uso: godot --path . -s res://ferramentas/print_telas.gd -- <pasta> [heroi]
# Gera selecao_<heroi>.png (tela de escolha) e hub.png. Use "todos" no lugar do herói para todos.

var g
var out := "user://prints"
var frames := 0
var shots: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var cls := args[1] if args.size() > 1 else "war"
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for c in ([cls] if cls != "todos" else g.ORDER):
		shots.append(["selecao_" + c, c, 0])
		shots.append(["selecao_" + c + "_skill_r", c, 3])
	shots.append(["hub", cls, -1])


func _process(_dt: float) -> bool:
	frames += 1
	if frames < 6:
		return false
	if shots.is_empty():
		return true
	var s: Array = shots[0]
	var step := (frames - 6) % 40
	if step == 0:
		g.acc_name = "Christopher"
		if s[2] < 0:
			g.go_hub()
			return false
		g.state = "menu"
		g.my_cls = s[1]
		g.sel_skill = s[2]
		g.sel_anim = 0.0
	elif step == 39:
		var img: Image = root.get_texture().get_image()
		img.save_png(out.path_join(s[0] + ".png"))
		print("print: ", out.path_join(s[0] + ".png"))
		shots.pop_front()
	return false
