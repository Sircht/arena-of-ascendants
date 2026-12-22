extends RefCounted
# ABA LOJA: rotação do dia e da semana (nucleo/colecao.gd -> loja) e o Mercado de auras, cor de
# nome e balão (data/loja.json). Preço, raridade e prazo vêm dos dados; só se paga com ouro do jogo.

const COL := preload("res://nucleo/colecao.gd")
const UICITY := preload("res://interface/ui_city.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")

const COLUNAS := 4
const FILEIRAS := 3

static var vista := "rotacao"
static var _pos := 0


static func opcoes() -> Array:
	return [["rotacao", TX.t("loja.rotacao"), "relogio"], ["mercado", TX.t("loja.mercado"), "mercado"]]


# ---------------------------------------------------------------- áreas clicáveis
static func dia_rect(i: int, n: int) -> Rect2:
	var w := (E.largura() - (n - 1) * E.VAO) / maxi(1, n)
	return Rect2(E.esq() + i * (w + E.VAO), 140.0, w, 218.0)

static func semana_rect(i: int, n: int) -> Rect2:
	var w := (E.largura() - (n - 1) * E.VAO) / maxi(1, n)
	return Rect2(E.esq() + i * (w + E.VAO), 402.0, w, 158.0)

static func mercado_rect(k: int) -> Rect2:
	var w := (E.largura() - 14.0 - (COLUNAS - 1) * 12.0) / COLUNAS
	return Rect2(E.esq() + (k % COLUNAS) * (w + 12.0), 112.0 + int(k / COLUNAS) * 158.0, w, 148.0)

static func comprar_rect(r: Rect2, grande := false) -> Rect2:
	return Rect2(r.end.x - 172.0, r.end.y - 46.0, 156.0, 32.0) if grande else Rect2(r.position.x + 14.0, r.end.y - 42.0, r.size.x - 28.0, 30.0)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	C.subabas(g, opcoes(), vista, mp)
	C.saldo(g, E.dir(), E.TOPO - 2.0)
	if vista == "mercado":
		_mercado(g, mp)
	else:
		_rotacao(g, mp)


static func _cabeca(g, chave: String, segundos: int, y: float) -> void:
	C.nobre(g, TX.t(chave), Vector2(E.esq(), y), E.T_SECAO, E.OURO_CLARO)
	var x := E.esq() + C.largura_texto(TX.t(chave), E.T_SECAO, E.nobre()) + 24.0
	C.icone(g, "relogio", Vector2(x, y - 5), 13.0, E.INFO)
	var s := TX.t("loja.renova", [D.duracao(segundos)])
	C.texto(g, s, Vector2(x + 13, y - 1), E.T_CORPO, E.INFO)
	C.divisor(g, x + 26.0 + C.largura_texto(s, E.T_CORPO), E.dir(), y - 5)


static func _rotacao(g, mp: Vector2) -> void:
	var lj := COL.loja()
	if lj["diaria"].is_empty() and lj["semanal"].is_empty():
		C.vazio(g, Rect2(E.esq(), 130, E.largura(), 420), "mercado", TX.t("loja.vazia"), TX.t("loja.vazia_info"))
		return
	_cabeca(g, "loja.dia", int(lj["faltam_dia_s"]), 128)
	for i in range(lj["diaria"].size()):
		_oferta(g, dia_rect(i, lj["diaria"].size()), COL.item(lj["diaria"][i]), mp, false)
	_cabeca(g, "loja.semana", int(lj["faltam_semana_s"]), 390)
	for i in range(lj["semanal"].size()):
		_oferta(g, semana_rect(i, lj["semanal"].size()), COL.item(lj["semanal"][i]), mp, true)
	C.texto(g, TX.t("loja.so_ouro"), Vector2(E.esq(), 580), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, E.largura())


static func _oferta(g, r: Rect2, it: Dictionary, mp: Vector2, grande: bool) -> void:
	if it.is_empty():
		return
	var cor := COL.cor_raridade(str(it["raridade"]))
	C.painel(g, r)
	var ar := Rect2(r.position + Vector2(14, 14), Vector2(130, r.size.y - 28)) if grande else Rect2(r.position + Vector2(14, 14), Vector2(r.size.x - 28, 112))
	g.draw_polygon(PackedVector2Array([ar.position, Vector2(ar.end.x, ar.position.y), ar.end, Vector2(ar.position.x, ar.end.y)]),
		PackedColorArray([cor.darkened(0.70), cor.darkened(0.70), E.NOITE, E.NOITE]))
	if it["tipo"] == "icone":
		# o ícone é quadrado: aparece inteiro, no meio do quadro
		var q := minf(ar.size.x, ar.size.y)
		var tex := MINI.cartao(str(it.get("arte", "")), Vector2(q, q), Vector2(0.5, 0.5))
		if tex != null:
			g.draw_texture_rect(tex, Rect2(ar.get_center() - Vector2(q, q) * 0.5, Vector2(q, q)), false)
		else:
			C.carregando(g, ar)
	else:
		C.icone(g, "titulos", ar.get_center(), 54.0, Color(cor, 0.95))
	g.draw_rect(ar, Color(cor, 0.75), false, 1.2)
	var x := ar.end.x + 18.0 if grande else r.position.x + 14.0
	var w := r.end.x - x - 14.0
	var y := r.position.y + 42.0 if grande else ar.end.y + 22.0
	C.nobre(g, str(it["nome"]), Vector2(x, y), E.T_TITULO if grande else E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.losango(g, Vector2(x + 5, y + 13), 4.0, cor)
	C.texto(g, "%s · %s" % [C.UI.IDIOMA.t(str(COL.raridade(str(it["raridade"])).get("nome", ""))), C.UI.IDIOMA.t(TX.t("loja.tipos." + str(it["tipo"])))], Vector2(x + 15, y + 17), E.T_CORPO if grande else E.T_LEGENDA + 1, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 15)
	_botao_preco(g, comprar_rect(r, grande), int(it["preco"]), COL.possui(g.prof, str(it["id"])), mp)


static func _botao_preco(g, b: Rect2, preco: int, tem: bool, mp: Vector2) -> void:
	if tem:
		C.etiqueta(g, b, TX.t("loja.adquirido"), E.BOM, E.T_CORPO)
	else:
		C.botao(g, b, TX.t("loja.preco", [preco]), mp, "principal", int(g.prof.get("gold", 0)) >= preco, E.T_DESTAQUE, "moeda")


static func _mercado(g, mp: Vector2) -> void:
	var itens: Array = UICITY.shop_items(g)
	if itens.is_empty():
		C.vazio(g, Rect2(E.esq(), 130, E.largura(), 420), "mercado", TX.t("loja.vazia"), TX.t("loja.vazia_info"))
		return
	var maximo := C.linhas_ate(itens.size(), COLUNAS, FILEIRAS)
	_pos = clampi(_pos, 0, maximo)
	var t := Time.get_ticks_msec() / 1000.0
	for k in range(COLUNAS * FILEIRAS):
		var i := _pos * COLUNAS + k
		if i >= itens.size():
			break
		var it: Dictionary = itens[i]
		var r := mercado_rect(k)
		var id := str(it["id"])
		var uso: bool = str(g.prof.get("equip", {}).get(it["tipo"], "")) == id
		C.painel(g, r)
		var pr := Rect2(r.position + Vector2(14, 14), Vector2(64, 78))
		C.placa(g, pr, E.CAMPO, E.NOITE, Color(UICITY.item_col(it), 0.6), 5.0)
		UICITY.preview(g, it, pr.get_center(), t, 1.15)
		var x := pr.end.x + 12.0
		var w := r.end.x - x - 12.0
		C.nobre(g, str(it["nome"]), Vector2(x, r.position.y + 30), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
		C.texto(g, TX.t("loja.tipos." + str(it["tipo"])), Vector2(x, r.position.y + 46), E.T_LEGENDA + 1, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, w)
		C.paragrafo(g, str(it.get("desc", "")), Vector2(x, r.position.y + 52), w, E.T_LEGENDA + 1, E.APAGADO, 3, 1.3)
		var b := comprar_rect(r)
		if UICITY.tem_item(g, id):
			C.botao(g, b, TX.t("colecao.equipado" if uso else "colecao.equipar"), mp, "em_uso" if uso else "comum", true, 0, "check" if uso else "")
		else:
			_botao_preco(g, b, int(it["preco"]), false, mp)
	C.rolagem(g, Rect2(E.dir() - 5.0, 112, 5, 464), _pos, maximo, FILEIRAS)


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	var v := C.subaba_em(opcoes(), mp)
	if v != "":
		vista = v
		g.sfx.play("click")
		return
	if vista == "mercado":
		var itens: Array = UICITY.shop_items(g)
		for k in range(COLUNAS * FILEIRAS):
			var i := _pos * COLUNAS + k
			if i < itens.size() and comprar_rect(mercado_rect(k)).has_point(mp):
				var r: Dictionary = UICITY.comprar_ou_equipar(g, itens[i])
				g.UIH.toast(g, str(r["msg"]), bool(r["ok"]))
				return
		return
	var lj := COL.loja()
	for i in range(lj["diaria"].size()):
		if comprar_rect(dia_rect(i, lj["diaria"].size())).has_point(mp):
			comprar(g, str(lj["diaria"][i]))
			return
	for i in range(lj["semanal"].size()):
		if comprar_rect(semana_rect(i, lj["semanal"].size()), true).has_point(mp):
			comprar(g, str(lj["semanal"][i]))
			return


static func comprar(g, id: String) -> Dictionary:
	var r := COL.comprar(g.prof, id)
	if r["ok"]:
		D.salvar(g)
		g.TEL.ev(g, "loja_compra", {"item": id, "gold": int(g.prof.get("gold", 0))})
	g.UIH.toast(g, str(r["msg"]), bool(r["ok"]))
	return r


static func wheel(g, d: int) -> void:
	if vista == "mercado":
		_pos = C.rolar(_pos, d, C.linhas_ate(UICITY.shop_items(g).size(), COLUNAS, FILEIRAS))
