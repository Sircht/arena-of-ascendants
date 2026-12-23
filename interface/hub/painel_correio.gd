extends RefCounted
# CORREIO: janela aberta pelo envelope do cabeçalho. Lista à esquerda, carta à direita.
# Cartas, lida/não lida e resgate: nucleo/correio.gd (servidor). Texto oficial: data/correio.json.

const CORREIO := preload("res://nucleo/correio.gd")
const COL := preload("res://nucleo/colecao.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")

const PAINEL := Rect2(90, 84, 780, 452)
const VISIVEIS := 6

static var aberto := false
static var escolhida := ""       # id da carta aberta
static var _pos := 0


static func abrir(g) -> void:
	aberto = true
	escolhida = ""
	_pos = 0
	g.sfx.play("click")
	CORREIO.carregar(g)


static func fechar(g) -> void:
	aberto = false
	g.sfx.play("click")


# ---------------------------------------------------------------- áreas clicáveis
static func fechar_rect() -> Rect2:
	return Rect2(PAINEL.end.x - 46, PAINEL.position.y + 16, 30, 30)

static func linha_rect(k: int) -> Rect2:
	return Rect2(PAINEL.position.x + 16, PAINEL.position.y + 68 + k * 60, 236, 54)

static func carta_rect() -> Rect2:
	return Rect2(PAINEL.position.x + 270, PAINEL.position.y + 68, PAINEL.size.x - 286, PAINEL.size.y - 84)

static func resgatar_rect() -> Rect2:
	var r := carta_rect()
	return Rect2(r.end.x - 202, r.end.y - 58, 186, 42)

static func tentar_rect() -> Rect2:
	return Rect2(PAINEL.get_center().x - 90, PAINEL.get_center().y + 78, 180, 34)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	C.cortina(g)
	C.painel(g, PAINEL, true)
	C.icone(g, "correio", PAINEL.position + Vector2(36, 32), 26.0)
	C.nobre(g, TX.t("correio.titulo"), PAINEL.position + Vector2(60, 40), E.T_TITULO)
	C.divisor(g, PAINEL.position.x + 16, PAINEL.end.x - 16, PAINEL.position.y + 56)
	C.botao_icone(g, fechar_rect(), "fechar", mp)
	var l: Array = CORREIO.mensagens
	if l.is_empty():
		_sem_cartas(g, mp)
		return
	var n := CORREIO.nao_lidas(g)
	C.texto(g, TX.t("correio.nao_lidas", [n]) if n > 0 else TX.t("correio.tudo_lido"), PAINEL.position + Vector2(PAINEL.size.x - 260, 38), E.T_CORPO, E.OURO if n > 0 else E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, 200)
	var maximo := maxi(0, l.size() - VISIVEIS)
	_pos = clampi(_pos, 0, maximo)
	for k in range(mini(VISIVEIS, l.size() - _pos)):
		_linha(g, linha_rect(k), l[_pos + k], mp)
	C.rolagem(g, Rect2(PAINEL.position.x + 257, PAINEL.position.y + 68, 4, VISIVEIS * 60 - 6), _pos, maximo, VISIVEIS)
	var m := CORREIO.por_id(escolhida)
	var r := carta_rect()
	C.placa(g, r, E.CAMPO, E.CAMPO, E.LINHA_FRACA)
	if m.is_empty():
		C.vazio(g, r, "correio", TX.t("correio.escolha"), TX.t("correio.escolha_info"))
	else:
		_carta(g, r, m, mp)


static func _sem_cartas(g, mp: Vector2) -> void:
	var r := Rect2(PAINEL.position + Vector2(0, 60), PAINEL.size - Vector2(0, 80))
	match CORREIO.fase:
		"carregando", "parado":
			C.carregando(g, r)
			C.texto(g, TX.t("correio.carregando"), Vector2(r.position.x, r.get_center().y + 34), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		"sem_conta":
			C.vazio(g, r, "correio", TX.t("correio.sem_conta"), TX.t("correio.sem_conta_info"))
		"erro":
			C.vazio(g, r, "correio", TX.t("correio.erro"), TX.t("correio.erro_info"))
			C.botao(g, tentar_rect(), TX.t("correio.tentar"), mp)
		_:
			C.vazio(g, r, "correio", TX.t("correio.vazio"), TX.t("correio.vazio_info"))


static func _linha(g, r: Rect2, m: Dictionary, mp: Vector2) -> void:
	var lida := bool(m.get("lido", false))
	C.linha(g, r, mp, str(m.get("id", "")) == escolhida)
	if not lida:
		g.draw_rect(Rect2(r.position + Vector2(0, 6), Vector2(3, r.size.y - 12)), E.OURO_CLARO)
	C.icone(g, "correio", Vector2(r.position.x + 24, r.get_center().y), 22.0, E.OURO_CLARO if not lida else E.LINHA)
	var x := r.position.x + 44.0
	C.nobre(g, str(CORREIO.carta(m)["titulo"]), Vector2(x, r.position.y + 23), E.T_DESTAQUE, E.MARFIM if not lida else E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x - 30)
	var est := CORREIO.estado(m)
	C.texto(g, TX.t("correio.nova") if not lida else TX.t("correio.lida"), Vector2(x, r.position.y + 41), E.T_LEGENDA + 1, E.OURO if not lida else E.APAGADO)
	C.texto(g, D.data_curta(str(m.get("criado_em", ""))), Vector2(x, r.position.y + 41), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, r.end.x - x - 12)
	if est in ["disponivel", "resgatada"]:
		C.icone(g, "presente" if est == "disponivel" else "check", Vector2(r.end.x - 18, r.position.y + 18), 14.0, E.OURO if est == "disponivel" else E.BOM)


static func _carta(g, r: Rect2, m: Dictionary, mp: Vector2) -> void:
	var x := r.position.x + 24.0
	var w := r.size.x - 48.0
	var c := CORREIO.carta(m)
	C.nobre(g, str(c["titulo"]), Vector2(x, r.position.y + 42), 26, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w - 90)
	C.texto(g, D.data_curta(str(m.get("criado_em", ""))), Vector2(x, r.position.y + 38), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, w)
	C.divisor(g, x, x + w, r.position.y + 56, true)
	C.paragrafo(g, str(c["corpo"]), Vector2(x, r.position.y + 72), w, E.T_DESTAQUE, E.TEXTO, 6, 1.55)
	var est := CORREIO.estado(m)
	if est == "sem_premio":
		return
	var py := r.end.y - 170.0
	C.divisor(g, x, x + w, py)
	C.texto(g, TX.t("correio.premio"), Vector2(x, py + 20), E.T_LEGENDA + 1, E.APAGADO)
	var px := x
	for p in premios(m):
		var pr := Rect2(px, py + 30, 150, 84)
		var cor: Color = p["cor"]
		g.draw_rect(pr, E.NOITE)
		var tex := MINI.cartao(str(p["arte"]), pr.size, Vector2(0.5, 0.3))
		if tex != null:
			g.draw_texture_rect(tex, pr, false, Color(0.55, 0.58, 0.68) if est == "vencida" else Color.WHITE)
		else:
			C.icone(g, "moeda" if p["ouro"] else "presente", pr.get_center(), 34.0)
		g.draw_rect(pr, cor, false, 1.5)
		C.texto(g, str(p["nome"]), Vector2(px, pr.end.y + 17), E.T_CORPO, cor.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER, 150)
		px += 162.0
	var b := resgatar_rect()
	match est:
		"resgatada":
			C.etiqueta(g, b, TX.t("correio.resgatado"), E.BOM, E.T_DESTAQUE)
			C.texto(g, TX.t("correio.no_inventario"), Vector2(b.position.x - 20, b.position.y - 10), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, b.size.x + 20)
		"vencida":
			C.etiqueta(g, b, TX.t("correio.vencida"), E.RUIM, E.T_DESTAQUE)
		_:
			var indo: bool = CORREIO.resgatando != ""
			C.botao(g, b, TX.t("correio.resgatando" if indo else "correio.resgatar"), mp, "principal", not indo, 0, "" if indo else "presente")
			if m.get("expira_em") != null and str(m["expira_em"]) != "":
				C.texto(g, TX.t("correio.ate", [D.data_curta(str(m["expira_em"]))]), Vector2(b.position.x - 20, b.position.y - 10), E.T_LEGENDA + 1, E.INFO, HORIZONTAL_ALIGNMENT_RIGHT, b.size.x + 20)


# o que vem na carta: [{nome, arte, cor, ouro}]
static func premios(m: Dictionary) -> Array:
	var rec: Dictionary = m.get("recompensas", {})
	var out: Array = []
	if int(rec.get("moedas", 0)) > 0:
		out.append({"nome": TX.t("loja.preco", [D.milhar(int(rec["moedas"]))]), "arte": "", "cor": E.PRATA, "ouro": true})
	for id in CORREIO._ids(rec):
		var it := {}
		for fonte in [COL.item_alpha(id), COL.item_beta(id), COL.item(id)]:
			if it.is_empty():
				it = fonte
		out.append({"nome": str(it.get("nome", id)), "arte": str(it.get("arte", "")), "cor": COL.cor_raridade(str(it.get("raridade", "comum"))), "ouro": false})
	return out


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	if fechar_rect().has_point(mp) or not PAINEL.has_point(mp):
		fechar(g)
		return
	var l: Array = CORREIO.mensagens
	if l.is_empty():
		if CORREIO.fase == "erro" and tentar_rect().has_point(mp):
			CORREIO.carregar(g)
		return
	for k in range(mini(VISIVEIS, l.size() - _pos)):
		if linha_rect(k).has_point(mp):
			escolhida = str(l[_pos + k].get("id", ""))
			g.sfx.play("select")
			CORREIO.marcar_lida(g, escolhida)
			return
	if resgatar_rect().has_point(mp) and CORREIO.estado(CORREIO.por_id(escolhida)) == "disponivel":
		_resgatar(g)


static func _resgatar(g) -> void:
	var r: Dictionary = await CORREIO.resgatar(g, escolhida)
	if r["ok"]:
		g.UIH.toast(g, TX.t("correio.recebido"), true)
	elif r["motivo"] == "erro":
		g.UIH.toast(g, TX.t("correio.falhou"))


static func wheel(_g, d: int) -> void:
	_pos = C.rolar(_pos, d, CORREIO.mensagens.size() - VISIVEIS)
