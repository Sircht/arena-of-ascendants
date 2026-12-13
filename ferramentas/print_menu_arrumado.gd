extends SceneTree
# Evidência do menu arrumado: draft com ícones das cartas e faixa dourada,
# lobby com missões compactas e placa do herói, config do chat em inglês.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_menu_arrumado.gd -- <pasta>

var g
var out := "user://prints-menu"
var frames := 0
var shots: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	shots = [["depois_draft_valeron", "draft", "war"], ["depois_draft_nyxar", "draft", "dk"],
		["depois_lobby", "hub", "war"], ["depois_chat_config_en", "chat", "war"]]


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
		g.settings["idioma"] = "en"
		g.UI.IDIOMA.definir("en")
		if s[1] == "draft":
			g.state = "menu"
			g.my_cls = s[2]
			g.sel_skill = 0
			g.sel_anim = 1.0
		elif s[1] == "hub":
			g.go_hub()
			g.prof["daily"] = {}
			g.chat_config_open = false
		else:
			g.go_hub()
			g.hub_tab = "cidade"
			g.prof["daily"] = {}
			g.chat_config_open = true
	elif step == 39:
		var img: Image = root.get_texture().get_image()
		img.save_png(out.path_join(s[0] + ".png"))
		print("print: ", out.path_join(s[0] + ".png"))
		shots.pop_front()
	return false
