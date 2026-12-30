extends SceneTree
# Regressao da selecao solo: grade limitada a 2 fileiras com rolagem,
# rodinha do mouse rolando a grade, as duas setas do destaque fora, o bloco
# de modo e bots do topo direito fora e o boneco exposto estavel.
# Historico: a terceira fileira invadia o COMO JOGAR (17/12/2026) e a
# rodinha nao rolava porque o main.gd nao roteava o evento no estado menu,
# so o clique na barra funcionava (18/12/2026). A seta maior que zero ao
# lado direito da arte grande saiu a pedido do Christopher no mesmo dia,
# e a da esquerda logo depois, apontada por ele no GIF da prova. Em
# 18/12/2026 ele apontou no GIF da 0.1.25 o bloco 1x1, 3x3, ASCENSAO e
# BOTS no topo direito, sem sentido porque o modo ja foi escolhido antes,
# e o boneco exposto alternando arte a cada 4 s, lendo como bug.
# Roda sozinho ou dentro da suite por rodar(sim).

const UIS := preload("res://interface/ui_select.gd")


class SomFalso:
	func play(_a = "", _b = 0.0, _c = 1.0) -> void:
		pass


class JogoFalso:
	var ORDER: Array = ["aion", "anthares", "atlas", "aurelia", "mag", "brom", "daiken", "gravion", "arc", "mori", "dk", "solenne", "sirius", "tekton", "war", "ves", "vorana"]
	var BAL: Dictionary = {}
	var my_cls := "aion"
	var my_pocao := "cura"
	var sel_anim := 0.0
	var sel_phase := "pick"
	var sel_skill := 0
	var mode := "ffa"
	var modo3d := true
	var diff := 1
	var sel_t := 0.0
	var foe_cls: Array = []
	var ally_cls: Array = []
	var FR: Dictionary = {}
	var sfx := SomFalso.new()

	func _init() -> void:
		var bal_real = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
		for cls in ORDER:
			BAL[cls] = {"papel": str(bal_real.get(cls, {}).get("papel", "")), "papeis": bal_real.get(cls, {}).get("papeis", []), "heroi": str(bal_real.get(cls, {}).get("heroi", cls))}
			FR[cls] = {"idle": ["idle0", "idle1", "idle2"]}

	func go_hub() -> void:
		pass


func _init() -> void:
	var falhas := rodar(JogoFalso.new())
	if falhas.is_empty():
		print("TESTE SELECAO GRADE SCROLL OK")
	else:
		for f in falhas:
			push_error(f)
		print("TESTE SELECAO GRADE SCROLL FALHOU: ", falhas.size())
	quit(0 if falhas.is_empty() else 1)


static func rodar(g) -> Array:
	var falhas: Array = []
	var layout = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
	var solo: Dictionary = layout.get("selecao_solo", {})
	var gr: Dictionary = solo.get("grade", {})
	var info: Dictionary = solo.get("info", {})
	var dest: Dictionary = solo.get("destaque", {})
	var cols := int(gr.get("colunas", 0))
	var vis := int(gr.get("linhas_visiveis", 0))
	if cols != 4 or vis != 2:
		falhas.append("grade")
	var fim_grade := float(gr.get("y", 0)) + vis * float(gr.get("altura_carta", 0)) \
		+ (vis - 1) * float(gr.get("espaco_y", 0))
	if fim_grade > float(info.get("y", 0)):
		falhas.append("area da grade invade o painel COMO JOGAR")
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if str(bal.get("mag", {}).get("heroi", "")) != "Boreas":
		falhas.append("nome visivel do mag nao e Boreas")
	if str(bal.get("dk", {}).get("heroi", "")) != "Nocthar":
		falhas.append("nome visivel do dk nao e Nocthar")
	if not bal.has("daiken"):
		falhas.append("Daiken sumiu do balance")
	# ordem sempre alfabetica pelo nome visivel, na grade inteira e dentro do filtro de classe
	var nomes_grade: Array = UIS.na_grade(g).map(func(c): return str(g.BAL[c].get("heroi", c)).to_lower())
	var nomes_ordenados: Array = nomes_grade.duplicate()
	nomes_ordenados.sort()
	if nomes_grade != nomes_ordenados:
		falhas.append("grade da selecao fora de ordem alfabetica: %s" % str(nomes_grade))
	for papel in UIS.funcoes(g):
		UIS.filtro = str(papel)
		var nomes_filtro: Array = UIS.na_grade(g).map(func(c): return str(g.BAL[c].get("heroi", c)).to_lower())
		var filtro_ordenado: Array = nomes_filtro.duplicate()
		filtro_ordenado.sort()
		if nomes_filtro != filtro_ordenado:
			falhas.append("filtro %s fora de ordem alfabetica: %s" % [papel, str(nomes_filtro)])
	UIS.filtro = ""
	# sala le a mesma fonte unica: ordem do layout tambem alfabetica pelo nome visivel
	var ordem_layout: Array = layout.get("herois_grade", {}).get("ordem", [])
	var nomes_layout: Array = ordem_layout.map(func(c): return str(bal.get(c, {}).get("heroi", c)).to_lower())
	var layout_ordenado: Array = nomes_layout.duplicate()
	layout_ordenado.sort()
	if nomes_layout != layout_ordenado:
		falhas.append("grade da sala fora de ordem alfabetica: %s" % str(nomes_layout))
	# a causa do bug era falta de roteamento, entao o teste cobra a chamada
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	if not "UIS.wheel(self" in main_src or not 'state == "menu"' in main_src:
		falhas.append("main.gd sem roteamento da rodinha para a selecao solo")
	if bool(dest.get("seta_direita", true)):
		falhas.append("seta_direita do destaque nao esta desligada no layout")
	if bool(dest.get("seta_esquerda", true)):
		falhas.append("seta_esquerda do destaque nao esta desligada no layout")
	if UIS.seta_visivel(1):
		falhas.append("seta da direita ainda visivel")
	if UIS.seta_visivel(0):
		falhas.append("seta da esquerda ainda visivel")
	if bool(solo.get("bloco_modo_bots", true)):
		falhas.append("bloco_modo_bots nao esta desligado no layout")
	if UIS.bloco_modo_bots_visivel():
		falhas.append("bloco de modo e bots ainda visivel na selecao")
	# a troca seca de arte do boneco exposto nao pode voltar
	var select_src := FileAccess.get_file_as_string("res://interface/ui_select.gd")
	if "posing" in select_src or "SPL.POSE" in select_src:
		falhas.append("pose de ataque automatica voltou ao boneco exposto")

	# estado conhecido, restaurado no fim para nao sujar a suite
	var cls0: String = g.my_cls
	var scroll0: int = UIS.grade_scroll
	var filtro0: String = UIS.filtro
	UIS.filtro = ""
	UIS.grade_scroll = 0
	UIS.soltar_barra()
	g.my_cls = "aion"
	g.sel_phase = "pick"
	var centro_grade: Vector2 = UIS.card_rect(g, 6).get_center()
	var centro_barra: Vector2 = UIS.grade_scrollbar_rect(g).get_center()

	# rodinha sobre card desce, para no limite e volta
	UIS.wheel(g, 1, centro_grade)
	if UIS.grade_scroll != 1:
		falhas.append("rodinha sobre card nao rolou a grade para baixo")
	var fundo: int = UIS.grade_max_scroll(g)   # cresce com o elenco
	for i in fundo:
		UIS.wheel(g, 1, centro_grade)
	if UIS.grade_scroll != fundo:
		falhas.append("rodinha passou do limite de baixo da grade")
	for i in fundo:
		UIS.wheel(g, -1, centro_grade)
	if UIS.grade_scroll != 0:
		falhas.append("rodinha sobre card nao rolou a grade para cima")
	UIS.wheel(g, -1, centro_grade)
	if UIS.grade_scroll != 0:
		falhas.append("rodinha passou do limite de cima da grade")
	# rodinha sobre a barra tambem rola
	UIS.wheel(g, 1, centro_barra)
	if UIS.grade_scroll != 1:
		falhas.append("rodinha sobre a barra nao rolou a grade")
	UIS.wheel(g, -1, centro_barra)
	# rodinha fora da grade nao rola a grade, troca de heroi como antes
	UIS.wheel(g, 1, Vector2(788, 245))
	if UIS.grade_scroll != 0:
		falhas.append("rodinha fora da grade rolou a grade")
	if g.my_cls != "anthares":
		falhas.append("rodinha fora da grade nao trocou para o proximo alfabetico")
	g.my_cls = "aion"

	# clique e arrasto da barra
	var polegar: Vector2 = UIS.grade_scrollbar_thumb(g).get_center()
	UIS.click(g, polegar)
	if not UIS.arrastando_barra:
		falhas.append("clique no polegar nao comecou o arrasto")
	UIS.arrastar_barra(g, Vector2(polegar.x, UIS.grade_scrollbar_rect(g).end.y))
	if UIS.grade_scroll != fundo:
		falhas.append("arrastar o polegar para baixo nao rolou a grade")
	UIS.arrastar_barra(g, Vector2(polegar.x, UIS.grade_scrollbar_rect(g).position.y))
	if UIS.grade_scroll != 0:
		falhas.append("arrastar o polegar para cima nao voltou a grade")
	UIS.soltar_barra()
	if UIS.arrastando_barra:
		falhas.append("soltar o polegar nao largou o arrasto")
	# clique abaixo do polegar pagina para baixo sem trocar de heroi
	var abaixo := Vector2(centro_barra.x, UIS.grade_scrollbar_rect(g).end.y - 4.0)
	UIS.click(g, abaixo)
	if UIS.grade_scroll != 1:
		falhas.append("clique abaixo do polegar nao rolou a grade")
	if g.my_cls != "aion":
		falhas.append("clique na barra trocou de heroi junto")

	# clique em card depois de rolar escolhe o heroi da fileira nova
	UIS.click(g, UIS.card_rect(g, 8).get_center())
	if g.my_cls != "arc":
		falhas.append("clique na Lyra depois de rolar nao escolheu")

	# as duas setas sem desenho e sem clique, e o clique onde elas ficavam
	# nao troca heroi nem cai em card nem na barra vizinha
	g.my_cls = "aion"
	UIS.grade_scroll = 0
	UIS.click(g, UIS.arrow_rect(1).get_center())
	if g.my_cls != "aion":
		falhas.append("clique onde ficava a seta da direita ainda troca de heroi")
	UIS.click(g, UIS.arrow_rect(0).get_center())
	if g.my_cls != "aion":
		falhas.append("clique onde ficava a seta da esquerda ainda troca de heroi")
	if UIS.grade_scroll != 0 or UIS.arrastando_barra:
		falhas.append("clique onde ficava a seta da esquerda mexeu na barra")
	# barra vizinha continua clicavel depois das setas fora
	UIS.click(g, UIS.grade_scrollbar_thumb(g).get_center())
	if not UIS.arrastando_barra:
		falhas.append("barra parou de responder ao clique sem as setas")
	UIS.soltar_barra()
	# teclado segue trocando heroi sem as setas
	UIS.key(g, KEY_A)
	if g.my_cls != "ves":
		falhas.append("tecla A parou de trocar de heroi sem as setas")
	UIS.key(g, KEY_D)
	if g.my_cls != "aion":
		falhas.append("tecla D parou de trocar de heroi sem as setas")
	UIS.key(g, KEY_9)
	if g.my_cls != "arc":
		falhas.append("tecla 9 parou de escolher o nono alfabetico, a Lyra")

	# bloco de modo e bots fora: abrir a selecao, clicar onde os botoes
	# ficavam e apertar M nao muda modo nem dificuldade ja escolhidos
	var mode0: String = g.mode
	var diff0: int = g.diff
	g.mode = "3x3"
	g.diff = 2
	UIS.reset(g)
	if g.mode != "3x3" or g.diff != 2:
		falhas.append("abrir a selecao resetou modo ou dificuldade")
	for i in range(3):
		UIS.click(g, UIS.mode_rect(i).get_center())
		UIS.click(g, UIS.diff_rect(i).get_center())
	if g.mode != "3x3" or g.diff != 2:
		falhas.append("clique onde ficava o bloco de modo e bots ainda muda a partida")
	UIS.key(g, KEY_M)
	if g.mode != "3x3":
		falhas.append("tecla M ainda troca o modo dentro da selecao")
	# subtitulo do modo continua como leitura do que ja foi escolhido
	if UIS.subtitulo_modo(g) != "TIMES":
		falhas.append("subtitulo do modo 3x3 sumiu da selecao")
	g.mode = "ffa"
	if UIS.subtitulo_modo(g) != "ASCENSÃO · PEDRALUZ · CARTAS":
		falhas.append("subtitulo da Ascensao sumiu da selecao")
	g.mode = mode0
	g.diff = diff0

	# boneco exposto estavel: mesmo quadro ao longo do tempo simulado,
	# para o Aion e para um heroi de cada categoria, sem troca de textura
	# fora da troca de heroi escolhida pelo jogador
	for cls in ["aion", "arc", "brom", "ves", "atlas", "daiken", "vorana", "mori", "aurelia", "gravion", "anthares", "solenne", "tekton", "sirius"]:
		var quadro0: String = UIS.frame_destaque(g, cls)
		for passo in range(49):
			g.sel_anim = passo * 0.25
			if UIS.frame_destaque(g, cls) != quadro0:
				falhas.append("boneco exposto do %s troca de quadro com o tempo" % cls)
				break
	g.sel_anim = 0.0

	g.my_cls = cls0
	UIS.grade_scroll = scroll0
	UIS.filtro = filtro0
	UIS.soltar_barra()
	return falhas
