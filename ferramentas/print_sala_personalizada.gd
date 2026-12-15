extends SceneTree
# Print e GIF da sala personalizada nova: código à esquerda, cartões grandes, painel
# de configurações à direita, troca de time, pronto de todos e início até a seleção.
# troca de vaga, pronto de todos e início até a seleção de herói.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_sala_personalizada.gd -- <pasta>
# O amigo da prova é de exemplo (preenchido aqui); rede de verdade é o teste de duas instâncias.

var g
var out := "user://prints-sala"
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
		8:
			var agora := Time.get_ticks_msec()
			net.descoberta.salas = {
				"a": {"id": "a", "ip": "26.41.112.9", "n": "Sala do Bruno", "mapa": "ceu", "modo": "caos2v2", "jog": 2, "max": 4, "v": net.VERSION, "partida": false, "ping": 38, "visto": agora, "codigo": "K7PX2A", "tem_senha": true, "tamanho": 2, "draft": true},
				"b": {"id": "b", "ip": "192.168.0.23", "n": "1v1 sem bots", "mapa": "Arena dos Anéis", "modo": "ascensao", "jog": 1, "max": 2, "v": net.VERSION, "partida": false, "ping": 6, "visto": agora, "codigo": "M4QW8Z", "tem_senha": false, "tamanho": 1, "draft": true}}
		14:
			salvar("01_lista_salas.png")
			net.host("Sala do Christopher", "")
		24:
			salvar("02_sala_vazia.png")
			quadro_gif()
		30:
			net.host_set_cfg({"modo": "ascensao", "tamanho": 3, "draft": false, "publica": true, "meta_pontos": 600, "cores_time": ["roxo", "dourado"], "eventos": {"meteoro": false, "bau": true, "buffs": true}})
			net.players[1]["cls"] = "ves"
			net.players[42] = {"n": "Amigo", "cls": "dk", "title": "Ascendido", "lv": 7, "team": 1, "vaga": 3,
				"pronto": false, "pocao": "cura", "icone": "", "emote": "", "moldura": "", "adorno": "", "guild": "AOA", "v": net.VERSION}
			net.order.append(42)
			net.sala_vagas[3] = {"tipo": "humano", "peer": 42, "dif": 1, "nome_bot": ""}
			net.host_bot_na_vaga(1)
			net.host_bot_dificuldade(1, 2)
			net.host_bot_na_vaga(4)
			net.host_bot_dificuldade(4, 0)
			net.chat_log.append(["Amigo", "bora, eu vou de vermelho"])
			net.chat_log.append(["Christopher", "troca para o meu time que eu ponho bot lá"])
		42:
			salvar("03_sala_configurada.png")
			quadro_gif()
		45:
			# dono troca cor dos times e eventos: tela e cartões acompanham
			net.host_set_cfg({"cores_time": ["verde", "rosa"], "eventos": {"meteoro": true, "bau": false, "buffs": true}, "meta_pontos": 1500})
			quadro_gif()
		48:
			net.host_tirar_bot(1)
			net.host_mover(42, 1)
			net.host_bot_na_vaga(3)
			net.host_bot_dificuldade(3, 1)
		58:
			quadro_gif()
		64:
			net.sala_pronto(true)
			net.players[42]["pronto"] = true
			net.send_lobby()
		74:
			salvar("04_todos_prontos.png")
			quadro_gif()
		78:
			net.host_set_cfg({"draft": true})
			net.sala_pronto(true)
			net.players[42]["pronto"] = true
		80:
			var err: String = net.start()
			print("iniciar: ", err if err != "" else "ok, seleção aberta")
		96:
			salvar("05_selecao_depois_do_iniciar.png")
			quadro_gif()
			return true
	return false
