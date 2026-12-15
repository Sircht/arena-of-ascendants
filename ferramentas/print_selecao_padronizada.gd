extends SceneTree
# Print e GIF da seleção padronizada (15/12/2026): painel COMO JOGAR sem sobreposição,
# retrato da Vesper inteiro na grade e Aion legível no destaque, solo e na sala.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_selecao_padronizada.gd -- <pasta>
# Para 720p, troque --resolution 1280x720. Aliado e inimigo da sala são de exemplo.

const UIS := preload("res://interface/ui_select.gd")
const IDIOMA := preload("res://interface/idioma.gd")
const ORDEM_GIF := ["war", "arc", "mag", "dk", "brom", "ves", "aion"]

var g
var out := "user://prints-selecao-padronizada"
var frames := 0
var gif_n := 0
var modo := "tudo"   # solo, sala ou tudo (render por software é lento, dá para dividir)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		modo = args[1]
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
			if modo == "sala":
				frames = 93
			g.state = "menu"
			g.mode = "ffa"
			g.modo3d = false
			g.my_cls = "aion"
			g.sel_skill = 0
			g.sel_anim = 1.0
			UIS.filtro = ""
		14:
			salvar("01_solo_aion.png")
			UIS.choose(g, "ves")
			g.sel_anim = 1.0
		22:
			salvar("02_solo_vesper.png")
			if modo == "solo":
				return true
			UIS.choose(g, "arc")
			g.sel_anim = 1.0
		30:
			salvar("03_solo_lyra.png")
			UIS.choose(g, ORDEM_GIF[0])
			g.sel_anim = 1.0
		38, 46, 54, 62, 70, 78, 86:
			quadro_gif()
			var i := (frames - 38) / 8
			if i + 1 < ORDEM_GIF.size():
				UIS.choose(g, ORDEM_GIF[i + 1])
				g.sel_anim = 1.0
		94:
			g.go_hub()
			g.lan_open = true
			print("host: ", net.host("Sala do Christopher", ""), " vagas=", net.sala_vagas.size())
		100:
			print("cfg: ", net.host_set_cfg({"modo": "caos", "tamanho": 3, "draft": true}), " vagas=", net.sala_vagas.size())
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
		106:
			var err: String = net.start()
			print("iniciar: ", err if err != "" else "ok, seleção aberta")
		114:
			net.selecao.confirmar(42, "arc")
			net.selecao.olhar(43, "mag")
			net._enviar_selecao()
			g.tela_selecao.escolher("aion")
			g.tela_selecao.skill_vista = 0
			g.tela_selecao.anim = 1.0
		124:
			salvar("04_sala_aion.png")
			g.tela_selecao.escolher("ves")
			g.tela_selecao.anim = 1.0
		134:
			salvar("05_sala_vesper.png")
			return true
	return false
