extends SceneTree
# Regressao da selecao solo: grade limitada a 2 fileiras com rolagem,
# rodinha do mouse rolando a grade e peças sem se encostar.
# Historico: a terceira fileira invadia o COMO JOGAR (17/12/2026) e a
# rodinha nao rolava porque o main.gd nao roteava o evento no estado menu,
# so o clique na barra funcionava (18/12/2026).
# O elenco aqui tem herois de mentira a mais, para sobrar fileira para rolar.
# Roda sozinho ou dentro da suite por rodar(sim).

const UIS := preload("res://interface/ui_select.gd")


class SomFalso:
	func play(_a = "", _b = 0.0, _c = 1.0) -> void:
		pass


class JogoFalso:
	var ORDER: Array = ["war", "arc", "mag", "dk", "brom", "ves", "aion", "atlas", "daiken", "vorana", "mori", "aurelia", "gravion", "anthares", "x1", "x2", "x3", "x4", "x5", "x6"]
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
	var sfx := SomFalso.new()

	func _init() -> void:
		for cls in ORDER:
			BAL[cls] = {"papel": "", "heroi": cls}

	func go_hub() -> void:
		pass


func _init() -> void:
	var falhas := rodar()
	if falhas.is_empty():
		print("TESTE SELECAO GRADE SCROLL OK")
	else:
		for f in falhas:
			push_error(f)
		print("TESTE SELECAO GRADE SCROLL FALHOU: ", falhas.size())
	quit(0 if falhas.is_empty() else 1)


static func rodar(_sim = null) -> Array:
	var g := JogoFalso.new()   # elenco maior que o de verdade, para a grade ter o que rolar
	var falhas: Array = []
	if UIS.grade_linhas_vis() != 2:
		falhas.append("a grade deveria mostrar 2 fileiras")
	if UIS.grade_area().intersects(UIS.info_rect()):
		falhas.append("area da grade invade o painel COMO JOGAR")
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if str(bal.get("mag", {}).get("heroi", "")) != "Boreas":
		falhas.append("nome visivel do mag nao e Boreas")
	if str(bal.get("dk", {}).get("heroi", "")) != "Nocthar":
		falhas.append("nome visivel do dk nao e Nocthar")
	if not bal.has("daiken"):
		falhas.append("Daiken sumiu do balance")
	# a causa do bug era falta de roteamento, entao o teste cobra a chamada
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	if not "UIS.wheel(self" in main_src or not 'state == "menu"' in main_src:
		falhas.append("main.gd sem roteamento da rodinha para a selecao solo")
	# estado conhecido, restaurado no fim para nao sujar a suite
	var cls0: String = g.my_cls
	var scroll0: int = UIS.grade_scroll
	var filtro0: String = UIS.filtro
	UIS.filtro = ""
	UIS.grade_scroll = 0
	UIS.soltar_barra()
	g.my_cls = "aion"
	g.sel_phase = "pick"
	var centro_grade: Vector2 = UIS.card_rect(6).get_center()
	var centro_barra: Vector2 = UIS.grade_scrollbar_rect().get_center()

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
	UIS.wheel(g, 1, Vector2(UIS.centro_heroi(), 245))
	if UIS.grade_scroll != 0:
		falhas.append("rodinha fora da grade rolou a grade")
	if g.my_cls != "atlas":
		falhas.append("rodinha fora da grade nao trocou de heroi")
	g.my_cls = "aion"

	# clique e arrasto da barra
	var polegar: Vector2 = UIS.grade_scrollbar_thumb(g).get_center()
	UIS.click(g, polegar)
	if not UIS.arrastando_barra:
		falhas.append("clique no polegar nao comecou o arrasto")
	UIS.arrastar_barra(g, Vector2(polegar.x, UIS.grade_scrollbar_rect().end.y))
	if UIS.grade_scroll != fundo:
		falhas.append("arrastar o polegar para baixo nao rolou a grade")
	UIS.arrastar_barra(g, Vector2(polegar.x, UIS.grade_scrollbar_rect().position.y))
	if UIS.grade_scroll != 0:
		falhas.append("arrastar o polegar para cima nao voltou a grade")
	UIS.soltar_barra()
	if UIS.arrastando_barra:
		falhas.append("soltar o polegar nao largou o arrasto")
	# clique abaixo do polegar pagina para baixo sem trocar de heroi
	var abaixo := Vector2(centro_barra.x, UIS.grade_scrollbar_rect().end.y - 4.0)
	UIS.click(g, abaixo)
	if UIS.grade_scroll != 1:
		falhas.append("clique abaixo do polegar nao rolou a grade")
	if g.my_cls != "aion":
		falhas.append("clique na barra trocou de heroi junto")

	# clique em card depois de rolar escolhe o heroi da fileira nova
	UIS.click(g, UIS.card_rect(8).get_center())
	if g.my_cls != "daiken":
		falhas.append("clique no Daiken depois de rolar nao escolheu")

	g.my_cls = "aion"
	UIS.grade_scroll = 0
	# teclado segue trocando heroi
	UIS.key(g, KEY_A)
	if g.my_cls != "ves":
		falhas.append("tecla A parou de trocar de heroi")
	UIS.key(g, KEY_D)
	if g.my_cls != "aion":
		falhas.append("tecla D parou de trocar de heroi")
	UIS.key(g, KEY_9)
	if g.my_cls != "daiken":
		falhas.append("tecla 9 parou de escolher o Daiken")

	# abrir a selecao nao muda modo nem dificuldade ja escolhidos
	var mode0: String = g.mode
	var diff0: int = g.diff
	g.mode = "3x3"
	g.diff = 2
	UIS.reset(g)
	if g.mode != "3x3" or g.diff != 2:
		falhas.append("abrir a selecao resetou modo ou dificuldade")
	# subtitulo do modo continua como leitura do que ja foi escolhido
	if UIS.subtitulo_modo(g) != "Times":
		falhas.append("subtitulo do modo 3x3 sumiu da selecao")
	g.mode = "ffa"
	if UIS.subtitulo_modo(g) != "Ascensão · Pedraluz · Cartas":
		falhas.append("subtitulo da Ascensao sumiu da selecao")
	g.mode = mode0
	g.diff = diff0

	g.my_cls = cls0
	UIS.grade_scroll = scroll0
	UIS.filtro = filtro0
	UIS.soltar_barra()
	return falhas
