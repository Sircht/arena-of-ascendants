extends RefCounted
# Escolha de herói no Dojo (tecla H), igual à seleção de boneco da partida
# (interface/ui_select.gd): filtro de classe e grade de cartas com rolagem no centro,
# herói em destaque à direita. A mesma tela escolhe o herói do simulador (tecla F):
# g.pick_alvo diz para quem é a escolha, "eu" ou "simulador".
# Clique num retrato para ver; de novo, ENTER ou o botão para trocar. H ou ESC fecha.

const UI := preload("res://interface/ui.gd")
const SPL := preload("res://interface/splash.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const SEL := preload("res://interface/ui_select.gd")   # grade, cartas e filtro da seleção da partida
# Grade da seleção da partida, sem grade nova: cartas, filtro de classe e rolagem
# vêm de interface/ui_select.gd, com layout em data/selecao_layout.json.


static func tile_rect(g, i: int) -> Rect2:
	var lista := SEL.na_grade(g)
	var pos: int = lista.find(g.ORDER[i]) if i >= 0 and i < g.ORDER.size() else -1
	return SEL.card_rect(g, pos) if pos >= 0 else Rect2(-999, -999, 1, 1)


static func _mostrar(g, cls: String) -> void:
	var i: int = SEL.na_grade(g).find(cls)
	if i < 0:
		return
	var linha := i / SEL.grade_cols()
	if linha < SEL.grade_scroll:
		SEL.grade_scroll = linha
	elif linha >= SEL.grade_scroll + SEL.grade_linhas_vis():
		SEL.grade_scroll = linha - SEL.grade_linhas_vis() + 1
	SEL.grade_scroll = clampi(SEL.grade_scroll, 0, SEL.grade_max_scroll(g))


static func confirm_rect() -> Rect2:
	return Rect2(458, 508, 152, 60)   # mesmo CONFIRMAR da seleção da partida


## Botões de skin do herói simulado, à direita.
static func skin_rect(i: int) -> Rect2:
	return Rect2(640.0, 430.0 + i * 38.0, 160.0, 32.0)


static func atual(g) -> String:
	return g.dojo_sim_cls if g.pick_alvo == "simulador" else g.my_cls


static func open(g, alvo := "eu") -> void:
	g.pick_open = true
	g.pick_alvo = alvo
	g.pick_sel = atual(g)
	g.pick_skin = g.dojo_sim_skin if alvo == "simulador" else ""
	g.pick_t = 0.0
	SEL.filtro = ""
	SEL.grade_scroll = 0
	_mostrar(g, g.pick_sel)
	if g.P.size() > 0:
		g.P[0].aim = ""
	g.sfx.play("select")


static func close(g) -> void:
	g.pick_open = false


static func confirm(g) -> void:
	if g.pick_alvo == "simulador":
		DOJO.trazer(g, g.pick_sel, g.pick_skin)
	elif g.pick_sel != g.my_cls:
		g.swap_hero(g.pick_sel)
	g.sfx.play("lockin")
	close(g)


static func choose(g, cls: String) -> void:
	if cls == g.pick_sel:
		confirm(g)
		return
	g.pick_sel = cls
	g.pick_skin = ""
	g.pick_t = 0.0
	_mostrar(g, cls)
	g.sfx.play("click")


static func wheel(g, d: int, mp: Vector2) -> void:
	if SEL.grade_area(g).grow(14.0).has_point(mp):
		SEL.rolar_grade(g, d)


static func click(g, mp: Vector2) -> void:
	for i in range(SEL.funcoes(g).size() + 1):
		if SEL.chip_rect(g, i).has_point(mp):
			SEL.filtrar(g, "" if i == 0 else str(SEL.funcoes(g)[i - 1]))
			_mostrar(g, g.pick_sel)
			return
	if SEL.grade_max_scroll(g) > 0 and SEL.grade_scrollbar_rect(g).grow_individual(6, 0, 6, 0).has_point(mp):
		SEL.rolar_grade(g, -1 if mp.y < SEL.grade_scrollbar_thumb(g).position.y else 1)
		return
	var lista := SEL.na_grade(g)
	for i in range(lista.size()):
		if SEL.card_na_area(g, i) and SEL.card_rect(g, i).has_point(mp):
			choose(g, str(lista[i]))
			return
	if g.pick_alvo == "simulador":
		var skins := DOJO.skins_de(g.pick_sel)
		for i in range(skins.size()):
			if skins.size() > 1 and skin_rect(i).has_point(mp):
				g.pick_skin = skins[i][0]
				g.sfx.play("click")
				return
	if confirm_rect().has_point(mp):
		confirm(g)


static func key(g, code: int) -> void:
	match code:
		KEY_H, KEY_ESCAPE:
			close(g)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			confirm(g)
		KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT, KEY_W, KEY_UP, KEY_S, KEY_DOWN:
			var lista := SEL.na_grade(g)
			if lista.is_empty():
				return
			var cols: int = SEL.grade_cols()
			var d := -1 if code in [KEY_A, KEY_LEFT] else (1 if code in [KEY_D, KEY_RIGHT] else (-cols if code in [KEY_W, KEY_UP] else cols))
			var i: int = posmod(maxi(0, lista.find(g.pick_sel)) + d, lista.size())
			choose(g, str(lista[i]))
		KEY_G:
			var ops: Array = [""] + SEL.funcoes(g)
			SEL.filtrar(g, str(ops[posmod(ops.find(SEL.filtro) + 1, ops.size())]))
			_mostrar(g, g.pick_sel)
		_:
			var i := code - KEY_1
			var lista2 := SEL.na_grade(g)
			if i >= 0 and i < lista2.size():
				choose(g, str(lista2[i]))


static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	var cls: String = g.pick_sel
	var sim: bool = g.pick_alvo == "simulador"
	var d: Dictionary = g.BAL.get(cls, {})
	var ease := 1.0 - pow(1.0 - clampf(g.pick_t / 0.25, 0.0, 1.0), 3.0)   # a arte entra deslizando
	# coordenadas de tela: a câmera do jogo tem zoom e posição próprios
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	C.cortina(g, 0.86)
	C.nobre(g, TX.t("config.dojo.sim_escolha" if sim else "config.dojo.escolha"), Vector2(176, 46), E.T_TITULO, E.OURO_CLARO)
	# filtro de classe, grade de cartas e rolagem: os mesmos da seleção da partida
	SEL.draw_chips(g, mp)
	SEL.draw_roster(g, cls, mp)
	SEL.draw_grade_scrollbar(g, mp)
	# herói em destaque à direita, como na seleção da partida
	if not SPL.draw_rework(g, cls, 788.0 + (1.0 - ease) * 60.0, 392.0, 290.0, false, ease, 0.0, "", _arte_skin(g, cls)):
		var t: Texture2D = g.get_tex(cls, "idle")
		if t != null:
			var sz: Vector2 = t.get_size() * (320.0 / g.sprite_ref(cls, "idle"))
			g.draw_texture_rect(t, Rect2(788.0 - sz.x * 0.5, 392.0 - sz.y, sz.x, sz.y), false, Color(1, 1, 1, ease))
	C.nobre(g, str(d.get("heroi", cls)), Vector2(640, 424), E.T_NOME, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, 296.0)
	C.texto(g, str(d.get("nome", "")), Vector2(640, 448), E.T_DESTAQUE, E.OURO, HORIZONTAL_ALIGNMENT_CENTER, 296.0)
	# embaixo da grade: habilidades, ou ficha do simulador
	var x := 176.0
	if sim:
		_ficha_simulador(g, cls, d, x, mp)
	var sks: Dictionary = d.get("skills", {})
	var ordem := [["b", 0, "M1"], ["q", 1, "Q"], ["e", 2, "E"], ["s", 4, "SHIFT"], ["r", 3, "R"]] if not sim else []
	for i in range(ordem.size()):
		var it: Array = ordem[i]
		var caixa := Rect2(x + i * 88.0, 392.0, 38, 38)
		C.placa(g, caixa, E.CAMPO, E.CAMPO, E.LINHA, 5.0)
		var arte: Texture2D = UI.arte_skill(g, cls, int(it[1]))
		if arte != null:
			g.draw_texture_rect(arte, caixa.grow(-3.0), false)
		else:
			UI.icon(g, int(it[1]), caixa.get_center(), E.OURO)
		C.texto(g, str(it[2]), Vector2(caixa.position.x, 448.0), E.T_CORPO, E.OURO, HORIZONTAL_ALIGNMENT_CENTER, 80.0)
		C.texto(g, str(sks.get(it[0], {}).get("nome", "")), Vector2(caixa.position.x - 4.0, 468.0), E.T_LEGENDA, E.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 88.0)
	C.botao(g, confirm_rect(), TX.t("config.dojo.sim_trazer" if sim else "config.dojo.trocar"), mp, "principal", true, E.T_SECAO)
	C.texto(g, TX.t("config.dojo.sim_ajuda" if sim else "config.dojo.ajuda"), Vector2(0, 592), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, 960.0)

# arte sem fundo da skin escolhida no simulador; null = a normal
static func _arte_skin(g, cls: String) -> Texture2D:
	var caminho := str(DOJO.SKINS.dados(cls, g.pick_skin).get("recorte", ""))
	return g.ui_tex(caminho) if caminho != "" and ResourceLoader.exists(caminho) else null


# O que importa para testar dano: vida e quanto cada defesa segura. À direita, as skins do herói.
static func _ficha_simulador(g, cls: String, d: Dictionary, x: float, mp: Vector2) -> void:
	var constante := maxf(1.0, g.gv("constante_defesa", 100.0))
	var linhas := [["vida", float(g.CLS[cls]["hp"]), ""]]
	for campo in ["defesa_fisica", "resistencia_magica"]:
		var v := float(d.get(campo, 0.0))
		linhas.append([campo, v, TX.t("config.dojo.reduz") % roundi(100.0 * v / (v + constante))])
	for i in range(linhas.size()):
		var y := 392.0 + i * 42.0
		C.placa(g, Rect2(x, y, 434.0, 36.0), E.CAMPO, E.CAMPO, E.LINHA, 5.0)
		C.texto(g, TX.t("config.dojo." + str(linhas[i][0])), Vector2(x + 14.0, y + 26.0), E.T_DESTAQUE, E.TEXTO)
		C.texto(g, "%d" % roundi(linhas[i][1]), Vector2(x + 150.0, y + 27.0), E.T_SECAO, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_RIGHT, 50.0)
		C.texto(g, linhas[i][2], Vector2(x + 206.0, y + 26.0), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, 82.0)
	var skins := DOJO.skins_de(cls)
	if skins.size() > 1:
		C.texto(g, TX.t("config.dojo.sim_visual"), Vector2(640.0, 472.0), E.T_DESTAQUE, E.OURO)
		for i in range(skins.size()):
			C.botao(g, skin_rect(i), skins[i][1], mp, "principal" if skins[i][0] == g.pick_skin else "comum", true, E.T_CORPO)
