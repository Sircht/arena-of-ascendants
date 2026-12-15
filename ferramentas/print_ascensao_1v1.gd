extends SceneTree
# Print da Ascensão 1v1 sem bots: sala com o preset ligado esperando oponente
# humano e depois com o amigo dentro, os dois prontos.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_ascensao_1v1.gd -- <pasta>
# O amigo da prova é de exemplo (preenchido aqui).

var g
var out := "user://prints-1v1"
var frames := 0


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


func _process(_dt: float) -> bool:
	frames += 1
	var net = g.net
	match frames:
		6:
			g.acc_name = "Christopher"
			g.go_hub()
			g.lan_open = true
		14:
			print("host: ", net.host("Sala do Christopher", ""))
			net.host_set_cfg({"modo": "ascensao", "tamanho": 1, "sem_bots": true})
			net.sala_pronto(true)
		30:
			salvar("01_ascensao_1v1_esperando_oponente.png")
			net.players[42] = {"n": "Amigo", "cls": "", "title": "", "lv": 7, "team": 1, "vaga": 1,
				"pronto": true, "pocao": "cura", "icone": "", "emote": "", "moldura": "", "adorno": "", "v": net.VERSION}
			net.order.append(42)
			net.sala_vagas[1] = {"tipo": "humano", "peer": 42, "dif": 1, "nome_bot": ""}
			net.send_lobby()
		50:
			salvar("02_ascensao_1v1_dois_humanos.png")
			print("can_start: ", net.can_start())
			net.leave()
			return true
	return false
