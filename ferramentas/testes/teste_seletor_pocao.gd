extends RefCounted
# Seletor de poção (interface/seletor_pocao.gd): clique, tecla F, lembrar a escolha, envio para a sala
# e placas sem encostar no CONFIRMAR nem no painel. Devolve a lista de problemas (vazia = tudo certo).

const SP := preload("res://interface/seletor_pocao.gd")
const UIS := preload("res://interface/ui_select.gd")
const UI := preload("res://interface/ui.gd")


class SomFalso:
	func play(_a = "", _b = 0.0, _c = 1.0) -> void:
		pass


class RedeFalsa:
	var enviados: Array = []
	func set_me(k: String, v) -> void:
		enviados.append([k, v])


class JogoFalso:
	var my_pocao := "cura"
	var settings := {}
	var accounts = null
	var headless := true
	var BAL := {}
	var sfx := SomFalso.new()
	var net := RedeFalsa.new()


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Seletor de poção: " + s)
	var g := JogoFalso.new()
	g.BAL = sim.BAL
	SP.escolher(g, "cura")
	if not g.net.enviados.is_empty():
		falha.call("escolher a mesma poção não deveria enviar nada")
	SP.trocar(g)
	if g.my_pocao != "escudo" or g.net.enviados != [["pocao", "escudo"]]:
		falha.call("trocar não mudou para escudo ou não avisou a sala: %s" % str(g.net.enviados))
	if SP.guardada(g.settings) != "escudo":
		falha.call("a escolha não ficou guardada nas configurações")
	SP.escolher(g, "veneno")
	if g.my_pocao != "escudo":
		falha.call("aceitou uma poção que não existe")
	if SP.guardada({}) != "cura" or SP.guardada({"pocao_escolhida": "veneno"}) != "cura" or SP.guardada({"pocao_escolhida": 3}) != "cura":
		falha.call("configuração vazia ou estragada deveria virar cura")
	var menu := SP.new()
	var area := UIS.area_pocao()
	if not menu.clicar(g, area, area.get_center()) or not menu.aberto:
		falha.call("clique no frasco não abriu o seletor")
	if not menu.clicar(g, area, Vector2.ZERO) or menu.aberto or g.net.enviados.size() != 1:
		falha.call("clique fora deve só fechar o seletor")
	menu.clicar(g, area, area.get_center())
	menu.clicar(g, area, menu.opcao(area, 0).get_center())
	if menu.aberto or g.my_pocao != "cura" or g.net.enviados.size() != 2:
		falha.call("escolha pela janela não sincronizou uma única vez")
	menu.clicar(g, area, area.get_center())
	if not menu.tecla_menu(g, KEY_ESCAPE) or menu.aberto:
		falha.call("Esc não fechou a janela")
	var sala := preload("res://interface/tela_selecao.gd").new(g)
	sala.size = Vector2(1280, 720)
	sala.recalcular()
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	var faixa := sala._area_pocao()
	clique.position = faixa.get_center()
	sala._gui_input(clique)
	clique.position = sala.menu_pocao.opcao(faixa, 1).get_center()
	sala._gui_input(clique)
	if sala.menu_pocao.aberto or g.my_pocao != "escudo" or g.net.enviados.size() != 3:
		falha.call("seleção na sala não enviou a mudança de poção uma única vez")
	for i in SP.TIPOS.size():
		var id: String = SP.TIPOS[i]
		clique.position = faixa.get_center()
		sala._gui_input(clique)
		clique.position = sala.menu_pocao.opcao(faixa, i).get_center()
		sala._gui_input(clique)
		if g.my_pocao != id or SP.guardada(g.settings) != id or g.net.enviados.back() != ["pocao", id]:
			falha.call("falha ao selecionar, salvar ou enviar " + id)
	sala.free()
	var pc: Dictionary = sim.BAL["pocao"]
	if not SP.efeito(g, "cura").contains("%d%%" % roundi(float(pc["cura_pct"]) * 100.0)) \
			or not SP.efeito(g, "escudo").contains("%d%%" % roundi(float(pc["escudo_pct"]) * 100.0)):
		falha.call("placa com número diferente do balance.json")
	var lingua: String = UI.IDIOMA.atual
	UI.IDIOMA.definir("en")
	for frase in [SP.efeito(g, "cura"), SP.efeito(g, "escudo"), SP.dica(g)]:
		if frase.contains("vida") or frase.contains("troca"):
			falha.call("texto sem tradução para inglês: " + frase)
	UI.IDIOMA.definir(lingua)
	for tipo in SP.TIPOS:
		if UI.arte_pocao(tipo) == null or UI.arte_pocao(tipo, true) == null:
			falha.call("arte da poção %s faltando" % tipo)
	_sem_encostar("contra bots", [UIS.pocao_rect("cura"), UIS.pocao_rect("escudo"), UIS.ready_rect()], falha)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
	var p: Dictionary = d["pocao_sala"]
	var tam := Vector2(p["largura"], p["altura"])
	var a := Rect2(Vector2(p["x"], p["y"]), tam)
	var b := Rect2(a.position + Vector2(tam.x + float(p["espaco"]), 0), tam)
	_sem_encostar("sala", [a, b, _ret(d["botao_confirmar"]), _ret(d["info_centro"]), _ret(d["painel_habilidades"])], falha)
	print("   seletor de poção: ok = %s" % str(problemas.is_empty()))
	return problemas


static func _ret(d: Dictionary) -> Rect2:
	return Rect2(float(d["x"]), float(d["y"]), float(d["largura"]), float(d["altura"]))


static func _sem_encostar(tela: String, rs: Array, falha: Callable) -> void:
	for i in rs.size():
		for j in range(i + 1, rs.size()):
			if (rs[i] as Rect2).intersects(rs[j]):
				falha.call("%s: peças %d e %d se sobrepõem" % [tela, i, j])
