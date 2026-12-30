extends SceneTree
# Prova da fase de skin refeita (direção do Codex de 30/12/2026): apresentação
# cinematográfica na própria seleção, HUD ao redor preservada, cartões
# chanfrados com miniatura, contagem em medalhão, confirmar metálico,
# bloqueada com cadeado e sala com equipes, inimigos e poção visíveis.
# Conta de prova em memória, sem gravar. Aliado e inimigo da sala são de
# exemplo preenchidos aqui, rede de verdade é teste de duas instâncias.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_fase_skin.gd -- <pasta> [sufixo]

const UIS := preload("res://interface/ui_select.gd")
const FASE := preload("res://interface/fase_skin.gd")
const IDIOMA := preload("res://interface/idioma.gd")

var g
var out := "user://prints-fase-skin"
var sufixo := ""
var frames := 0
var gif_n := 0


func _initialize() -> void:
	Engine.max_fps = 30
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		sufixo = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	if sufixo.contains("720"):
		# o projeto abre em tela cheia, a prova 720p força a janela menor
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1280, 720))
		root.size = Vector2i(1280, 720)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)


func salvar(nome: String) -> void:
	var arquivo := nome.replace(".png", sufixo + ".png")
	root.get_texture().get_image().save_png(out.path_join(arquivo))
	print("print: ", arquivo)


func quadro_gif() -> void:
	if sufixo != "":
		return
	gif_n += 1
	salvar("gif_%02d.png" % gif_n)


func preparar(cls: String, colecao: Array) -> void:
	g.acc_name = "Christopher"
	g.settings["idioma"] = "pt"
	IDIOMA.definir("pt")
	g.prof = {"colecao": colecao, "equip": {}}
	g.state = "menu"
	g.mode = "3x3"
	g.modo3d = false
	g.my_cls = cls
	g.sel_phase = "pick"
	g.sel_t = 0.0
	g.sel_anim = 1.0


func escolher_opcao(indice: int) -> void:
	var ops := FASE.opcoes(g, g.my_cls)
	var nomes: Array = []
	for o in ops:
		nomes.append(str(o.get("nome", "")) + (" (bloqueada)" if bool(o.get("bloqueada", false)) else ""))
	print("opcoes ", g.my_cls, ": ", nomes)
	if indice < ops.size():
		print("escolher ", indice, ": ", FASE.escolher(g, g.my_cls, ops[indice]),
			" atual=", FASE.atual(g, g.my_cls))


func mouse_sobre_cartao(indice: int) -> void:
	var ctx := UIS.fase_ctx(g, Vector2.ZERO)
	var r: Rect2 = FASE.geometria(ctx)["cartoes"].get(indice, Rect2())
	root.warp_mouse(root.get_canvas_transform() * r.get_center())


func _process(_dt: float) -> bool:
	frames += 1
	var net = g.net
	match frames:
		6:
			preparar("war", ["skin_valeron_alpha", "skin_aurelia_lunar"])
		20:
			salvar("1-selecao-heroi-v3.png")
			quadro_gif()
			UIS.lock_in(g)
			g.sel_t = 1.6
		34:
			salvar("2-fase-skin-base-v3.png")
			quadro_gif()
			g.sel_t = 2.4
		42:
			quadro_gif()
			escolher_opcao(1)
			g.sel_t = 3.4
		56:
			salvar("3-fase-skin-alpha-v3.png")
			quadro_gif()
		64:
			g.sel_t = 5.4
			quadro_gif()
			preparar("war", [])
			UIS.lock_in(g)
			g.sel_t = 0.6
		80:
			g.sel_t = 1.4
			mouse_sobre_cartao(1)
		88:
			salvar("4-fase-skin-bloqueada-v3.png")
			quadro_gif()
			escolher_opcao(1)   # bloqueada não equipa
			preparar("aurelia", ["skin_aurelia_lunar"])
			UIS.lock_in(g)
			g.sel_t = 0.8
		104:
			escolher_opcao(1)
			g.sel_t = 2.2
		118:
			salvar("5-fase-skin-aurelia-lunar-v3.png")
			preparar("tekton", [])
			UIS.lock_in(g)
			g.sel_t = 0.8
		134:
			salvar("6-fase-skin-tekton-so-base-v3.png")
			UIS.confirmar_skin(g)
			UIS.confirmar_skin(g)   # trava: segunda chamada não finaliza de novo
		148:
			salvar("7-roleta-bots-v3.png")
			quadro_gif()
			# sala 3v3 de exemplo, mesmo caminho do print_selecao_nova
			preparar("war", ["skin_valeron_alpha"])
			g.go_hub()
			g.lan_open = true
			print("host: ", net.host("Sala do Christopher", ""))
		156:
			print("cfg: ", net.host_set_cfg({"modo": "caos", "tamanho": 3, "draft": true}))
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
		164:
			var err: String = net.start()
			print("iniciar: ", err if err != "" else "ok, seleção aberta")
		180:
			g.acc_name = "Christopher"
			g.prof = {"colecao": ["skin_valeron_alpha"], "equip": {}}
			net.selecao.confirmar(42, "arc")
			net.selecao.olhar(43, "mag")
			net._enviar_selecao()
			g.tela_selecao.escolher("war")
		196:
			salvar("8-sala-selecao-v3.png")
			g.tela_selecao.confirmar()
		214:
			print("sala na fase de skin: ", g.tela_selecao.na_fase_skin())
			salvar("9-sala-fase-skin-base-v3.png")
			quadro_gif()
			var ops := FASE.opcoes(g, "war")
			FASE.escolher(g, "war", ops[1])
		230:
			salvar("10-sala-fase-skin-alpha-v3.png")
			quadro_gif()
			g.tela_selecao._confirmar_skin()
		246:
			salvar("11-sala-espera-v3.png")
			quadro_gif()
			return true
	return false
