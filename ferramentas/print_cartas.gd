extends SceneTree
# Tira prints da escolha de cartas do TODOS CONTRA TODOS (para revisar o visual sem jogar).
# Uso: godot --path . -s res://ferramentas/print_cartas.gd -- <pasta> [heroi]
# Gera cartas_teclado.png (destaque pelo teclado), cartas_r1.png (primeira escolha), cartas_r4.png (com build), cartas_hover.png, hud_cartas.png (com o baú de cartas), meteoros.png, cartas_combo.png e podio.png.

var g
var out := "user://prints"
var frames := 0
var etapa := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.my_cls = args[1] if args.size() > 1 else "arc"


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
			g.mode = "ffa"
			g.ffa_n = 8
			g.foe_cls = []
			g.begin()
			if g.state != "play":
				g.start_round()
			etapa = 1
			frames = 6
		1:
			if frames == 40:
				# teclado: mouse fora das cartas e a seta para a direita duas vezes
				g.get_viewport().warp_mouse(Vector2(5, 5))
				g.UIC.key(g, KEY_RIGHT)
				g.UIC.key(g, KEY_RIGHT)
			if frames == 55:
				salvar("cartas_teclado")
			if frames == 60:
				salvar("cartas_r1")
				g.get_viewport().warp_mouse(g.UIC.card_rect(g, 1).get_center())
			if frames == 80:
				salvar("cartas_hover")
				g.choose_card(0)
				etapa = 2
				frames = 6
		2:
			# simula 3 rodadas para ter build e conjuntos
			if g.card_open and g.card_pick >= 0:
				return false
			if frames == 20:
				for i in range(3):
					g.start_card_round()
					if g.card_open:
						g.choose_card(randi() % g.card_opts.size())
						g.card_open = false
				# você em último (vê 4 cartas), um bot na liderança (coroa) e um evento no round
				for i in range(1, g.P.size()):
					g.P[i].pts = 3 + i
				g.P[0].pts = 0
				g.start_card_round()
				if g.evento.is_empty() and not g.CARD_EVENTS.is_empty():
					g.evento = g.CARD_EVENTS[0]
					g.ev_mods = g.evento.get("efeitos", {})
				etapa = 3
				frames = 6
		3:
			if frames == 60:
				g.get_viewport().warp_mouse(g.UIC.card_rect(g, 2).get_center())
			if frames == 80:
				salvar("cartas_r4")
				g.choose_card(0)
			if frames == 100:
				# baú de cartas caindo perto de você, com um bot abrindo
				var me = g.P[0]
				g.bau = {"x": me.x + 70.0, "y": me.y + 10.0, "cai": 1.0, "abre": 1.4, "quem": g.P[1]}
				g.P[1].x = me.x + 72.0
				g.P[1].y = me.y + 12.0
			if frames == 120:
				salvar("hud_cartas")
				g.bau = {}
				# evento Chuva de Meteoros: dois avisos perto de você
				var eu = g.P[0]
				g.meteoros = [{"x": eu.x + 60.0, "y": eu.y - 40.0, "t": 0.9}, {"x": eu.x - 150.0, "y": eu.y + 60.0, "t": 0.4}]
			if frames == 124:
				salvar("meteoros")
				g.meteoros = []
				# vitrine: uma maldita, uma lendária e uma rara lado a lado
				g.card_opts = ["voto_do_relampago", "coringa", "gatilho_duplo"].map(func(id): return g.card_by_id(id))
				# a primeira carta da sua build que pode subir de nível aparece no lugar da última
				for id in g.P[0].cards:
					if g.CARTAS.pode_repetir(g, g.P[0], g.card_by_id(id)):
						g.card_opts[2] = g.card_by_id(id)
						break
				g.card_open = true
				g.card_pick = -1
				g.card_anim = 0.0
				g.card_t = 0.0
				g.get_viewport().warp_mouse(Vector2(5, 5))
			if frames == 180:
				salvar("cartas_raras")
				# combo secreto: você tem Brasa Viva e aparece Berserker
				if not "brasa_viva" in g.P[0].cards:
					g.P[0].cards.append("brasa_viva")
				g.card_opts = ["berserker", "sorte_de_principiante", "casca_grossa"].map(func(id): return g.card_by_id(id))
				g.card_open = true
				g.card_pick = -1
				g.card_anim = 0.0
				g.card_t = 0.0
			if frames == 200:
				salvar("cartas_combo")
				g.choose_card(0)
			if frames == 215:
				salvar("combo_banner")
				# build com o combo ligado (aparece em roxo no cabeçalho)
				g.card_opts = ["luneta", "pe_de_coelho", "ampulheta"].map(func(id): return g.card_by_id(id))
				g.card_open = true
				g.card_pick = -1
				g.card_anim = 0.0
				g.card_t = 0.0
			if frames == 228:
				salvar("build_combo")
			if frames == 232:
				# fim de partida: pódio
				g.card_open = false
				# você em 5º, para ver a sua build embaixo do pódio
				for i in range(g.P.size()):
					g.P[i].pts = 30 - i * 3
					g.P[i].kills = 9 - i
				g.P[0].pts = 17
				g.state = "over"
				g.msg_t = g.ccfg("segundos_no_podio", 8.0) - 3.0
			if frames == 250:
				salvar("podio")
				return true
	return false
