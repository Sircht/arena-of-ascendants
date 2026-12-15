extends SceneTree
# Prova da fila de regras de 15/12/2026: sala de formato livre por cor (3x3x3),
# HUD com poção na tecla 1, cura ao eliminar com número verde e placar por cor.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_fila_regras.gd -- <pasta>

var g
var out := "user://prints-fila-regras"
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
	print("print: ", nome)


func quadro_gif() -> void:
	gif_n += 1
	salvar("gif_%02d.png" % gif_n)


func _process(_dt: float) -> bool:
	frames += 1
	var net = g.net
	match frames:
		6:
			load("res://interface/idioma.gd").definir("pt")
			g.acc_name = "Christopher"
			g.go_hub()
			g.lan_open = true
			net.host("Sala do Christopher", "")
		14:
			# formato livre 3x3x3: capacidade 9, três cores com três vagas cada
			net.host_set_cfg({"modo": "caos", "capacidade": 9, "draft": true, "publica": true})
			for vaga in range(9):
				net.host_pintar_vaga(vaga, vaga / 3)
			net.players[1]["cls"] = "ves"
			net.players[42] = {"n": "Amigo", "cls": "ves", "title": "Ascendido", "lv": 7, "team": 1, "vaga": 3,
				"pronto": true, "pocao": "cura", "icone": "", "emote": "", "moldura": "", "adorno": "", "guild": "AOA", "v": net.VERSION}
			net.order.append(42)
			net.sala_vagas[3] = {"tipo": "humano", "peer": 42, "dif": 1, "nome_bot": "", "cor": 1}
			for vaga in [1, 2, 4, 5, 6, 7, 8]:
				net.host_bot_na_vaga(vaga)
			net.sala_pronto(true)
			net.players[42]["pronto"] = true
			net.chat_log.append(["Amigo", "eu vou na cor vermelha, mesma cor mesma equipe"])
			net.chat_log.append(["Christopher", "fechou, 3x3x3 e herói repetido liberado entre cores"])
		26:
			salvar("01_sala_3x3x3_cores.png")
			quadro_gif()
		34:
			return true
	return false
