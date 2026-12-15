extends SceneTree
# Print e GIF da seleção nova (ESCOLHA SEU HERÓI): solo contra bots e sala 3v3 com aliados à
# esquerda, grade com busca e filtro no centro, destaque à direita e inimigos na ponta direita.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_selecao_nova.gd -- <pasta>
# Aliado e inimigo da prova são de exemplo (preenchidos aqui); rede de verdade é o teste de duas instâncias.

const UIS := preload("res://interface/ui_select.gd")
const IDIOMA := preload("res://interface/idioma.gd")

var g
var out := "user://prints-selecao-nova"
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
			g.acc_name = "Christopher"
			g.settings["idioma"] = "pt"
			IDIOMA.definir("pt")
			g.state = "menu"
			g.mode = "3x3"
			g.modo3d = false
			g.my_cls = "war"
			g.sel_anim = 1.0
		16:
			salvar("01_solo_grade_destaque.png")
			quadro_gif()
			UIS.choose(g, "ves")
		30:
			salvar("02_solo_vesper.png")
			quadro_gif()
			UIS.filtro = "Assassino"
		42:
			salvar("03_solo_filtro.png")
			UIS.filtro = ""
			g.go_hub()
			g.lan_open = true
			print("host: ", net.host("Sala do Christopher", ""), " vagas=", net.sala_vagas.size())
		50:
			print("cfg: ", net.host_set_cfg({"modo": "caos", "tamanho": 3, "draft": true}), " vagas=", net.sala_vagas.size(), " cfg=", net.sala_cfg)
			net.players[42] = {"n": "Amigo", "cls": "", "title": "Ascendido", "lv": 7, "team": 0, "vaga": 1,
				"pronto": true, "pocao": "cura", "icone": "", "emote": "", "moldura": "", "adorno": "", "v": net.VERSION}
			net.players[43] = {"n": "Rival", "cls": "", "title": "", "lv": 9, "team": 1, "vaga": 3,
				"pronto": true, "pocao": "cura", "icone": "", "emote": "", "moldura": "", "adorno": "", "v": net.VERSION}
			net.order.append(42)
			net.order.append(43)
			net.sala_vagas[1] = {"tipo": "humano", "peer": 42, "dif": 1, "nome_bot": ""}
			net.sala_vagas[3] = {"tipo": "humano", "peer": 43, "dif": 1, "nome_bot": ""}
			net.host_bot_na_vaga(2)
			net.host_bot_na_vaga(4)
			net.host_bot_na_vaga(5)
			net.players[42]["pronto"] = true
			net.players[43]["pronto"] = true
			net.sala_pronto(true)
			net.send_lobby()
		58:
			var err: String = net.start()
			print("iniciar: ", err if err != "" else "ok, seleção aberta")
		72:
			# aliado de exemplo confirma e trava o herói; inimigo só olha, o herói dele nunca aparece
			net.selecao.confirmar(42, "arc")
			net.selecao.olhar(43, "mag")
			net._enviar_selecao()
			g.tela_selecao.escolher("war")
		88:
			salvar("04_sala_3v3.png")
			quadro_gif()
			g.tela_selecao.escolher("ves")
		104:
			salvar("05_sala_vesper_destaque.png")
			quadro_gif()
			g.tela_selecao.busca = "ves"
			g.tela_selecao.busca_ativa = true
		116:
			salvar("06_sala_busca.png")
			quadro_gif()
			g.tela_selecao.busca = ""
			g.tela_selecao.busca_ativa = false
			g.tela_selecao.filtro = "Assassino"
		128:
			salvar("07_sala_filtro.png")
			quadro_gif()
			g.tela_selecao.filtro = ""
			g.tela_selecao.escolher("brom")
			g.tela_selecao.skill_vista = 4
		144:
			salvar("08_sala_brom_skill.png")
			quadro_gif()
			g.tela_selecao.confirmar()
		158:
			salvar("09_sala_confirmado.png")
			quadro_gif()
			return true
	return false
