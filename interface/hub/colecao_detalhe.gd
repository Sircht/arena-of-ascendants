extends RefCounted
# DETALHE de um item da Coleção, em tela cheia: arte sem esticar, nome, raridade, como conseguir,
# botão de equipar e a fileira dos itens irmãos (nas skins, as do mesmo herói). Só mostra dado
# que existe em data/. X ou ESC volta para a grade, na mesma posição.

const COL := preload("res://nucleo/colecao.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const PALCO := preload("res://interface/hub/palco.gd")

const VISIVEIS := 7

static var _cat := ""
static var _id := ""
static var _irmaos: Array = []      # ids da fileira de baixo
static var _t := 0.0


static func aberto() -> bool:
	return _id != ""


static func abrir(g, cat: String, it: Dictionary) -> void:
	_cat = cat
	_id = str(it["id"])
	_t = Time.get_ticks_msec() / 1000.0
	var fonte: Array = D.skins_do_heroi(g, D.heroi_da_skin(it)) if cat == "skins" else g.UIH.COLECAO.lista(g)
	_irmaos = fonte.map(func(x): return str(x["id"]))
	g.sfx.play("select")


static func fechar() -> void:
	_id = ""


static func item(g) -> Dictionary:
	return _por_id(g, _id)


static func _por_id(g, id: String) -> Dictionary:
	for it in D.itens(g, _cat):
		if str(it["id"]) == id:
			return it
	return {}


# ---------------------------------------------------------------- áreas clicáveis
static func fechar_rect() -> Rect2:
	return Rect2(E.dir() - 34.0, 78.0, 34.0, 34.0)

static func voltar_rect() -> Rect2:
	return Rect2(E.esq(), 80.0, 26.0, 26.0)

static func botao_rect() -> Rect2:
	return Rect2(E.esq() + 8.0, 376.0, 212.0, 46.0)

static func _larg() -> float:
	return 118.0 if _cat in ["skins", "adornos"] else (76.0 if _cat in ["icones", "molduras"] else 124.0)

static func cartao_rect(i: int) -> Rect2:
	var n := mini(VISIVEIS, _irmaos.size())
	var w := _larg()
	return Rect2(480.0 - (n * w + (n - 1) * 12.0) * 0.5 + i * (w + 12.0), 492.0, w, 76.0)

static func seta_rect(d: int) -> Rect2:
	var n := mini(VISIVEIS, _irmaos.size())
	return Rect2(cartao_rect(0).position.x - 44.0 if d < 0 else cartao_rect(n - 1).end.x + 14.0, 515.0, 30.0, 30.0)

static func _primeiro() -> int:
	return clampi(_irmaos.find(_id) - VISIVEIS / 2, 0, maxi(0, _irmaos.size() - VISIVEIS))


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	var it := item(g)
	if it.is_empty():
		fechar()
		return
	var tela := Rect2(-g.scr_off.x, 62.0, g.scr_size.x, g.scr_size.y - g.scr_off.y - 62.0)
	_arte(g, it, tela)
	# sombra à esquerda e embaixo, para o texto ficar legível em cima de qualquer arte
	var meio := tela.position.x + tela.size.x * 0.52
	g.draw_polygon(PackedVector2Array([tela.position, Vector2(meio, tela.position.y), Vector2(meio, tela.end.y), Vector2(tela.position.x, tela.end.y)]),
		PackedColorArray([Color(E.NOITE, 0.92), Color(E.NOITE, 0.0), Color(E.NOITE, 0.0), Color(E.NOITE, 0.92)]))
	g.draw_polygon(PackedVector2Array([Vector2(tela.position.x, 400), Vector2(tela.end.x, 400), tela.end, Vector2(tela.position.x, tela.end.y)]),
		PackedColorArray([Color(E.NOITE, 0.0), Color(E.NOITE, 0.0), Color(E.NOITE, 0.97), Color(E.NOITE, 0.97)]))
	_texto(g, it, mp)
	_fileira(g, mp)
	C.botao_icone(g, fechar_rect(), "fechar", mp)


static func _arte(g, it: Dictionary, tela: Rect2) -> void:
	g.draw_rect(tela, Color(E.NOITE, 0.72))
	var cor := D.cor_item(it)
	var centro := Vector2(tela.position.x + tela.size.x * 0.66, 290.0)
	var arte: String = g.UIH.COLECAO.arte_de(it)
	var tex := MINI.inteira(arte)
	if tex == null and MINI.existe(arte):
		C.carregando(g, Rect2(centro - Vector2(60, 20), Vector2(120, 40)))
		return
	if _cat == "skins" and tex != null and tex.get_width() > tex.get_height():
		# cena inteira: cobre a tela, cortando a sobra, sem deformar
		var esc := maxf(tela.size.x / tex.get_width(), tela.size.y / tex.get_height())
		var fonte := tela.size / esc
		g.draw_texture_rect_region(tex, tela, Rect2(Vector2((tex.get_width() - fonte.x) * 0.5, (tex.get_height() - fonte.y) * 0.3), fonte))
		return
	for k in range(5):
		g.draw_circle(centro, 210.0 - k * 34.0, Color(cor, 0.035), true, -1.0, true)
	if _cat == "skins":
		var pe := Vector2(centro.x, 478.0)
		PALCO.chao(g, str(it["heroi"]), pe, 124.0)
		PALCO.arte(g, str(it["heroi"]), pe, 396.0, Time.get_ticks_msec() / 1000.0 - _t, "original")
	elif tex != null:
		var esc := minf(380.0 / tex.get_width(), 300.0 / tex.get_height())
		var t := tex.get_size() * esc
		var r := Rect2(centro - t * 0.5, t)
		g.draw_texture_rect(tex, r, false)
		if _cat == "icones":
			g.draw_rect(r, E.OURO, false, 2.0)
			g.draw_rect(r.grow(4.0), E.LINHA_FRACA, false, 1.0)
	elif _cat == "mercado":
		g.UIH.UICITY.preview(g, g.UIH.UICITY.item(g, str(it["id"])), centro, Time.get_ticks_msec() / 1000.0, 4.0)
	else:
		C.icone(g, _cat, centro, 150.0, Color(cor, 0.9))


static func _texto(g, it: Dictionary, mp: Vector2) -> void:
	var x := E.esq() + 8.0
	var larg := 400.0
	C.botao_icone(g, voltar_rect(), "esquerda", mp)
	C.texto(g, "%s  /  %s  /  %s" % [C.UI.IDIOMA.t(TX.t("abas.colecao")), C.UI.IDIOMA.t(TX.t("colecao.categorias." + _cat)), C.UI.IDIOMA.t(str(it["nome"]))], Vector2(voltar_rect().end.x + 10, 97), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, 460.0)
	var cor := D.cor_item(it)
	var rot := D.rotulo_item(it)
	var rw := C.largura_texto(rot, E.T_CORPO) + 40.0
	var rr := Rect2(x, 158, rw, 24)
	C.placa(g, rr, Color(cor, 0.24), Color(cor, 0.10), Color(cor, 0.8), 5.0)
	C.losango(g, Vector2(rr.position.x + 14, rr.get_center().y), 4.5, cor)
	C.texto(g, rot, Vector2(rr.position.x + 26, rr.get_center().y + 4), E.T_CORPO, cor.lightened(0.3))
	# nome em até duas linhas: herói em cima, versão embaixo
	var cls := D.heroi_da_skin(it) if _cat == "skins" else ""
	var linhas: Array = [str(it.get("nome_completo", it["nome"])).to_upper()]
	if cls != "":
		var heroi := D.nome_heroi(g, cls)
		var versao: String = TX.t("colecao.original") if it.get("original", false) else str(it["nome"]).trim_prefix(heroi).strip_edges()
		linhas = [heroi.to_upper(), C.UI.IDIOMA.t(versao).to_upper()]
	var y := 226.0
	for l in linhas:
		C.nobre(g, l, Vector2(x, y), C.tam_que_cabe(l, E.T_NOME, larg, E.nobre(), 20))
		y += 44.0
	y -= 18.0
	if cls != "":
		C.texto(g, str(g.BAL.get(cls, {}).get("titulo", "")), Vector2(x, y), E.T_SECAO, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, larg)
		y += 14.0
	C.divisor(g, x, x + 220.0, y, true)
	var desc := str(g.UIH.UICITY.item(g, str(it["id"])).get("desc", "")) if _cat == "mercado" else ""
	if desc != "":
		y += C.paragrafo(g, desc, Vector2(x, y + 10), 330.0, E.T_DESTAQUE, E.TEXTO, 2)
	C.paragrafo(g, str(it.get("como", "")), Vector2(x, y + 12), 330.0, E.T_DESTAQUE if desc == "" else E.T_CORPO, E.TEXTO if desc == "" else E.APAGADO, 3)
	var b := botao_rect()
	if not it["tem"]:
		C.botao(g, b, TX.t("colecao.bloqueado"), mp, "comum", false, 0, "cadeado")
	elif it.get("equipado", false):
		C.botao(g, b, TX.t("colecao.equipado"), mp, "em_uso", true, 0, "check")
		if pode_tirar(it):
			C.texto(g, TX.t("colecao.tirar"), Vector2(b.position.x, b.end.y + 17), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
	else:
		C.botao(g, b, TX.t("colecao.equipar"), mp, "principal")


# a aparência original é o "sem skin": não tem o que tirar
static func pode_tirar(it: Dictionary) -> bool:
	return it.get("equipado", false) and not it.get("original", false)


static func _fileira(g, mp: Vector2) -> void:
	var tit := TX.t("colecao.categorias." + _cat)
	if _cat == "skins":
		tit = TX.t("colecao.skins_de", [D.nome_heroi(g, D.heroi_da_skin(item(g)))])
	C.secao(g, tit, Rect2(200, 470, 560, 20), 482, E.T_DESTAQUE)
	var p := _primeiro()
	for i in range(mini(VISIVEIS, _irmaos.size())):
		var it := _por_id(g, _irmaos[p + i])
		if it.is_empty():
			continue
		var r := cartao_rect(i)
		var sel: bool = _irmaos[p + i] == _id
		var arte: String = g.UIH.COLECAO.arte_de(it)
		var f := D.foco(it) if _cat == "skins" else [0.5, 0.3 if it.has("heroi") else 0.5, 1.0]
		var curto: String = TX.t("colecao.original") if it.get("original", false) else str(it["nome"])
		var contido: bool = _cat in ["molduras", "adornos"]
		C.cartao(g, r, {"tex": MINI.inteira(arte) if contido else MINI.cartao(arte, r.size, Vector2(f[0], f[1]), f[2]), "contido": contido, "carregando": MINI.existe(arte), "nome": "", "cor": D.cor_item(it), "sel": sel, "bloqueado": not it["tem"]}, mp)
		C.texto(g, curto, Vector2(r.position.x + 5, r.end.y - 8), E.T_LEGENDA + 1, E.OURO_CLARO if sel else E.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 10)
	if _irmaos.size() > 1:
		C.botao_icone(g, seta_rect(-1), "esquerda", mp)
		C.botao_icone(g, seta_rect(1), "direita", mp)


# ---------------------------------------------------------------- entrada
static func trocar(g, d: int) -> void:
	if _irmaos.size() > 1:
		_id = _irmaos[posmod(_irmaos.find(_id) + d, _irmaos.size())]
		_t = Time.get_ticks_msec() / 1000.0
		g.sfx.play("select")


static func click(g, mp: Vector2) -> void:
	if fechar_rect().has_point(mp) or voltar_rect().has_point(mp):
		fechar()
		g.sfx.play("click")
		return
	var it := item(g)
	if botao_rect().has_point(mp):
		if it["tem"] and (not it.get("equipado", false) or pode_tirar(it)):
			var r := D.equipar(g, _cat, it)
			g.UIH.toast(g, str(r["msg"]), bool(r["ok"]))
		return
	for d in [-1, 1]:
		if _irmaos.size() > 1 and seta_rect(d).has_point(mp):
			trocar(g, d)
			return
	for i in range(mini(VISIVEIS, _irmaos.size())):
		if cartao_rect(i).has_point(mp):
			if _irmaos[_primeiro() + i] != _id:
				trocar(g, _primeiro() + i - _irmaos.find(_id))
			return
