extends RefCounted
# ABA COLEÇÃO: subabas por tipo de item, resumo e filtros à esquerda e a grade no centro.
# Clicar num item abre o detalhe em tela cheia (interface/hub/colecao_detalhe.gd); ao fechar,
# a grade volta na mesma posição. Regra de posse e de equipar: nucleo/colecao.gd.

const UI := preload("res://interface/ui.gd")
const COL := preload("res://nucleo/colecao.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const CAMPOS := preload("res://interface/hub/campos.gd")
const DET := preload("res://interface/hub/colecao_detalhe.gd")
const RETRATO := preload("res://interface/hub/aba_personagens.gd")

const CATEGORIAS := ["skins", "titulos", "molduras", "icones", "adornos", "emotes", "mercado"]
const FILTROS := ["todos", "desbloqueados", "bloqueados", "equipado"]
const RARIDADES := ["", "comum", "raro", "epico", "lendario"]
const ORDENS := ["padrao", "nome", "raridade"]
# colunas, altura do cartão e passo entre fileiras de cada tipo de grade
const GRADES := {"arte": [4, 204.0, 238.0], "icone": [6, 118.0, 152.0], "lista": [3, 60.0, 68.0]}
const TIPO_GRADE := {"skins": "arte", "molduras": "arte", "adornos": "arte", "icones": "icone", "titulos": "lista", "emotes": "lista", "mercado": "lista"}
const TOPO_GRADE := 112.0

static var categoria := "skins"
static var filtro := "todos"
static var raridade := ""
static var ordem := "padrao"
static var _pos := {}            # categoria -> fileira no topo da grade
static var _filtrado := {"marca": 0, "itens": []}


static func opcoes() -> Array:
	return CATEGORIAS.map(func(c): return [c, TX.t("colecao.categorias." + c), c])


# ---------------------------------------------------------------- áreas clicáveis
static func lado_rect() -> Rect2:
	return Rect2(E.esq(), 108.0, 212.0, 476.0)

static func busca_rect() -> Rect2:
	var r := lado_rect()
	return Rect2(r.position.x + 14, r.position.y + 96, r.size.x - 28, 28)

static func filtro_rect(i: int) -> Rect2:
	var r := lado_rect()
	return Rect2(r.position.x + 14, r.position.y + 136 + i * 28, r.size.x - 28, 26)

# d = -1 (seta esquerda) ou 1 (direita); k = 0 raridade, 1 ordenação
static func seta_rect(k: int, d: int) -> Rect2:
	var r := lado_rect()
	var y := r.position.y + 280.0 + k * 58.0
	return Rect2(r.position.x + 14 if d < 0 else r.end.x - 38, y, 24, 24)

static func limpar_rect() -> Rect2:
	var r := lado_rect()
	return Rect2(r.position.x + 14, r.end.y - 46, r.size.x - 28, 30)

static func grade_rect() -> Rect2:
	var x := lado_rect().end.x + E.VAO + 4.0
	return Rect2(x, TOPO_GRADE, E.dir() - 14.0 - x, E.BASE - TOPO_GRADE)

static func _grade() -> Array:
	return GRADES[TIPO_GRADE[categoria]]

# k = posição visível (0 = primeira célula no canto de cima)
static func cel_rect(k: int) -> Rect2:
	var gr := grade_rect()
	var c: Array = _grade()
	var cols := int(c[0])
	var vao := 12.0
	var w := (gr.size.x - (cols - 1) * vao) / cols
	return Rect2(gr.position.x + (k % cols) * (w + vao), gr.position.y + int(k / cols) * float(c[2]), w, float(c[1]))

static func fileiras_visiveis() -> int:
	return maxi(1, int((grade_rect().size.y + 14.0) / float(_grade()[2])))


# ---------------------------------------------------------------- dados
static func lista(g) -> Array:
	var todos := D.itens(g, categoria)
	var busca := CAMPOS.texto(g, "colecao")
	var marca := hash([categoria, busca, filtro, raridade, ordem, todos.hash()])
	if _filtrado["marca"] != marca:
		# item sem raridade (aparência original) só entra quando o filtro de raridade está em Todas
		var base := todos if raridade == "" else todos.filter(func(x): return str(x.get("raridade", "")) != "")
		_filtrado = {"marca": marca, "itens": COL.filtrar(base, busca, filtro, raridade, ordem)}
	return _filtrado["itens"]


static func posicao() -> int:
	return int(_pos.get(categoria, 0))


static func _max(g) -> int:
	return C.linhas_ate(lista(g).size(), int(_grade()[0]), fileiras_visiveis())


static func limpar_filtros(g) -> void:
	filtro = "todos"
	raridade = ""
	ordem = "padrao"
	CAMPOS.limpar(g, "colecao")
	_pos[categoria] = 0


static func _filtrando(g) -> bool:
	return filtro != "todos" or raridade != "" or CAMPOS.texto(g, "colecao") != ""


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	if DET.aberto():
		DET.draw(g, mp)
		return
	C.subabas(g, opcoes(), categoria, mp)
	_lado(g, mp)
	_grade_itens(g, mp)
	C.campo(g, busca_rect(), CAMPOS.foco_em(g) == "colecao")
	CAMPOS.mostrar(g, "colecao", busca_rect())


static func _lado(g, mp: Vector2) -> void:
	var r := lado_rect()
	var todos := D.itens(g, categoria)
	var tem := todos.filter(func(x): return x["tem"]).size()
	C.painel(g, r)
	var x := r.position.x + 14.0
	var w := r.size.x - 28.0
	g.draw_circle(Vector2(x + 22, r.position.y + 40), 22.0, E.CAMPO, true, -1.0, true)
	g.draw_circle(Vector2(x + 22, r.position.y + 40), 21.5, E.OURO, false, 1.4, true)
	C.icone(g, categoria, Vector2(x + 22, r.position.y + 40), 24.0)
	C.nobre(g, "%d / %d" % [tem, todos.size()], Vector2(x + 54, r.position.y + 39), E.T_TITULO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w - 54)
	C.texto(g, TX.t("colecao.possuidas"), Vector2(x + 54, r.position.y + 55), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w - 54)
	C.barra(g, Rect2(x, r.position.y + 76, w, 6), float(tem) / maxf(1.0, todos.size()))
	var n := {"todos": todos.size(), "desbloqueados": tem, "bloqueados": todos.size() - tem, "equipado": todos.filter(func(i): return i.get("equipado", false)).size()}
	for i in range(FILTROS.size()):
		var fr := filtro_rect(i)
		var on: bool = filtro == FILTROS[i]
		C.linha(g, fr, mp, on)
		C.losango(g, Vector2(fr.position.x + 14, fr.get_center().y), 5.0, E.OURO if on else E.LINHA)
		if not on:
			C.losango(g, Vector2(fr.position.x + 14, fr.get_center().y), 3.6, E.NOITE)
		C.texto(g, TX.t("colecao.filtros." + FILTROS[i]), Vector2(fr.position.x + 28, fr.get_center().y + 4), E.T_CORPO, E.MARFIM if on else E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, fr.size.x - 60)
		C.texto(g, str(n[FILTROS[i]]), Vector2(fr.position.x, fr.get_center().y + 4), E.T_CORPO, E.OURO if on else E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, fr.size.x - 10)
	var escolhas := [TX.t("colecao.todas") if raridade == "" else str(COL.raridade(raridade)["nome"]), TX.t("colecao.ordens." + ordem)]
	for k in range(2):
		var a := seta_rect(k, -1)
		C.texto(g, TX.t("colecao.raridade" if k == 0 else "colecao.ordenacao"), Vector2(x, a.position.y - 8), E.T_LEGENDA + 1, E.APAGADO)
		C.placa(g, Rect2(a.position.x, a.position.y, w, 24), E.CAMPO, E.CAMPO, E.LINHA_FRACA, 5.0)
		C.botao_icone(g, a, "esquerda", mp)
		C.botao_icone(g, seta_rect(k, 1), "direita", mp)
		var cor: Color = COL.cor_raridade(raridade) if k == 0 and raridade != "" else E.MARFIM
		C.texto(g, escolhas[k], Vector2(a.end.x, a.get_center().y + 4), E.T_CORPO, cor, HORIZONTAL_ALIGNMENT_CENTER, w - 48)
	C.botao(g, limpar_rect(), TX.t("colecao.limpar"), mp, "comum", _filtrando(g) or ordem != "padrao", 0, "limpar")


static func _grade_itens(g, mp: Vector2) -> void:
	var l := lista(g)
	var gr := grade_rect()
	if l.is_empty():
		if D.itens(g, categoria).is_empty():
			C.vazio(g, gr, categoria, TX.t("colecao.sem_conteudo"), TX.t("colecao.sem_conteudo_info"))
		else:
			C.vazio(g, gr, "busca", TX.t("colecao.nada"), TX.t("colecao.nada_info"))
		return
	var maximo := _max(g)
	_pos[categoria] = clampi(posicao(), 0, maximo)
	var cols := int(_grade()[0])
	for k in range(cols * fileiras_visiveis()):
		var i := posicao() * cols + k
		if i >= l.size():
			break
		desenhar_item(g, cel_rect(k), categoria, l[i], mp)
	C.rolagem(g, Rect2(E.dir() - 5.0, gr.position.y, 5.0, gr.size.y - 6.0), posicao(), maximo, fileiras_visiveis())


# item no cartão do tipo dele: usado na grade e no carrossel do detalhe
static func desenhar_item(g, r: Rect2, cat: String, it: Dictionary, mp: Vector2) -> void:
	var cor := D.cor_item(it)
	match TIPO_GRADE[cat]:
		"arte", "icone":
			var arte := arte_de(it)
			var contido: bool = cat in ["molduras", "adornos"]
			var f := D.foco(it) if cat == "skins" else ([0.5, 0.12, 1.35] if it.has("heroi") and str(it.get("arte", "")) == "" else [0.5, 0.5, 1.0])
			var tex := MINI.inteira(arte) if contido else MINI.cartao(arte, r.size, Vector2(f[0], f[1]), f[2])
			var nome := str(it["nome"])
			var raridade_item := str(it.get("raridade", ""))
			C.cartao(g, r, {"tex": tex, "carregando": MINI.existe(arte), "contido": contido, "nome": nome,
				"sub": TX.t("colecao.original") if it.get("original", false) else "", "cor": cor,
				"cor_losango": COL.cor_raridade(raridade_item if raridade_item != "" else "comum"),
				"rotulo": TX.t("colecao.em_uso") if it.get("equipado", false) else str(it["rotulo"]) if str(it.get("rotulo", "")) != "" else D.rotulo_item(it) if not it.get("original", false) else TX.t("colecao.de_todos"),
				"sel": it.get("equipado", false), "bloqueado": not it["tem"], "tam": E.T_SECAO if cat != "icones" else E.T_CORPO}, mp)
		_:
			_linha_item(g, r, cat, it, mp)


static func arte_de(it: Dictionary) -> String:
	if str(it.get("arte", "")) != "":
		return str(it["arte"])
	return RETRATO.retrato(str(it["heroi"])) if it.has("heroi") else ""


static func _linha_item(g, r: Rect2, cat: String, it: Dictionary, mp: Vector2) -> void:
	var uso: bool = it.get("equipado", false)
	var tem: bool = it["tem"]
	C.linha(g, r, mp, uso)
	var x := r.position.x + 14.0
	if cat == "mercado":
		g.UIH.UICITY.preview(g, g.UIH.UICITY.item(g, str(it["id"])), Vector2(x + 14, r.get_center().y), Time.get_ticks_msec() / 1000.0, 0.8)
		x += 38.0
	else:
		C.losango(g, Vector2(x + 3, r.get_center().y), 6.0, D.cor_item(it) if tem else E.LINHA_FRACA)
		x += 18.0
	var w := r.end.x - x - 32.0
	C.nobre(g, str(it["nome"]), Vector2(x, r.position.y + 25), E.T_DESTAQUE, E.OURO_CLARO if uso else (E.MARFIM if tem else E.APAGADO), HORIZONTAL_ALIGNMENT_LEFT, w)
	C.texto(g, str(it.get("como", "")), Vector2(x, r.position.y + 43), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w)
	if uso or not tem:
		C.icone(g, "check" if uso else "cadeado", Vector2(r.end.x - 18, r.get_center().y), 14.0, E.OURO_CLARO if uso else Color(E.APAGADO, 0.7))


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	if DET.aberto():
		DET.click(g, mp)
		return
	var cat := C.subaba_em(opcoes(), mp)
	if cat != "":
		categoria = cat
		g.sfx.play("click")
		return
	for i in range(FILTROS.size()):
		if filtro_rect(i).has_point(mp):
			filtro = FILTROS[i]
			_pos[categoria] = 0
			g.sfx.play("click")
			return
	for d in [-1, 1]:
		if seta_rect(0, d).has_point(mp):
			raridade = RARIDADES[posmod(RARIDADES.find(raridade) + d, RARIDADES.size())]
			_pos[categoria] = 0
			g.sfx.play("click")
			return
		if seta_rect(1, d).has_point(mp):
			ordem = ORDENS[posmod(ORDENS.find(ordem) + d, ORDENS.size())]
			_pos[categoria] = 0
			g.sfx.play("click")
			return
	if limpar_rect().has_point(mp):
		limpar_filtros(g)
		g.sfx.play("click")
		return
	var l := lista(g)
	var cols := int(_grade()[0])
	for k in range(cols * fileiras_visiveis()):
		var i := posicao() * cols + k
		if i < l.size() and cel_rect(k).has_point(mp):
			DET.abrir(g, categoria, l[i])
			return


static func wheel(g, d: int) -> void:
	if not DET.aberto():
		_pos[categoria] = C.rolar(posicao(), d, _max(g))
