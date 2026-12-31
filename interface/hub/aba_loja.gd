extends RefCounted
# ABA LOJA, com três abas fechadas por Christopher em 30/12/2026:
#   PRATA (este arquivo): parte rotativa com promoções (vitrine do dia e da semana, desconto
#     de data/loja_catalogo.json cobrado de verdade) e parte geral com todas as coisas
#     (molduras por Prata e Mercado de cor de nome e balão). Prata é ganha nas partidas.
#   GOLD (interface/hub/loja_gold.gd): rotativa premium e geral premium. Gold é pago com
#     dinheiro e o saldo fica no servidor.
#   COMPRAR GOLD (interface/hub/loja_gold.gd): pacotes separados do resto, Em breve sem
#     cobrança ligada.
# Preço, raridade e prazo vêm sempre dos dados.

const COL := preload("res://nucleo/colecao.gd")
const UICITY := preload("res://interface/ui_city.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const MOLDURA := preload("res://interface/moldura.gd")
const GOLD := preload("res://interface/hub/loja_gold.gd")
const NUCLEO_GOLD := preload("res://nucleo/loja_gold.gd")

const COLUNAS := 4
const FILEIRAS := 1

static var secao := "prata"      # prata, gold ou comprar_gold
static var vista := "rotacao"    # compatibilidade com ferramentas antigas, sem uso na tela
static var filtro := "todos"     # geral da Prata: todos, moldura, nome ou balao
static var _pos := 0

const FILTROS := ["todos", "moldura", "nome", "balao"]


static func opcoes() -> Array:
	return [["prata", TX.t("loja.secao_prata"), "moeda"], ["gold", TX.t("loja.secao_gold"), "gold"],
		["comprar_gold", TX.t("loja.secao_comprar_gold"), "gold"]]


# faixa dos filtros da parte geral, à direita do título
static func vista_rect() -> Rect2:
	return Rect2(E.dir() - 460.0, 372.0, 460.0, 24.0)


static func filtro_rect(i: int) -> Rect2:
	return C.segmento_rect(vista_rect(), i, FILTROS.size())


# ---------------------------------------------------------------- áreas clicáveis
static func semana_rect(i: int, n: int) -> Rect2:
	var w := (E.largura() - (n - 1) * E.VAO) / maxi(1, n)
	return Rect2(E.esq() + i * (w + E.VAO), 126.0, w, 116.0)


static func dia_rect(i: int, n: int) -> Rect2:
	var w := (E.largura() - (n - 1) * E.VAO) / maxi(1, n)
	return Rect2(E.esq() + i * (w + E.VAO), 250.0, w, 116.0)


static func mercado_rect(k: int) -> Rect2:
	var w := (E.largura() - 14.0 - (COLUNAS - 1) * 12.0) / COLUNAS
	return Rect2(E.esq() + (k % COLUNAS) * (w + 12.0), 404.0 + int(k / COLUNAS) * 158.0, w, 148.0)


static func comprar_rect(r: Rect2, grande := false) -> Rect2:
	return Rect2(r.end.x - 172.0, r.end.y - 42.0, 156.0, 30.0) if grande else Rect2(r.position.x + 12.0, r.end.y - 40.0, r.size.x - 24.0, 28.0)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	C.subabas(g, opcoes(), secao, mp)
	# os dois saldos ficam sempre à vista; o de Gold só existe com a conta online
	var x := C.saldo(g, E.dir(), E.TOPO - 4.0, GOLD.texto_saldo(), "gold", E.OURO)
	C.saldo(g, x - 10.0, E.TOPO - 4.0, TX.t("loja.preco", [D.milhar(int(g.prof.get("gold", 0)))]))
	if secao in ["gold", "comprar_gold"]:
		GOLD.draw(g, mp, secao)
		return
	_prata(g, mp)


static func _cabeca(g, chave: String, info: String, y: float, cor: Color, relogio := true) -> void:
	C.nobre(g, TX.t(chave), Vector2(E.esq(), y), E.T_SECAO, cor)
	var x := E.esq() + C.largura_texto(TX.t(chave), E.T_SECAO, E.nobre()) + 18.0
	if info != "":
		if relogio:
			C.icone(g, "relogio", Vector2(x, y - 5), 13.0, E.INFO)
		C.texto(g, info, Vector2(x + (13 if relogio else 0), y - 1), E.T_CORPO, E.INFO)
		x += (26.0 if relogio else 13.0) + C.largura_texto(info, E.T_CORPO)
	C.divisor(g, x, E.dir(), y - 5)


static func _prata(g, mp: Vector2) -> void:
	var lj := COL.loja()
	var info := "%s · %s" % [TX.t("loja.semana"), TX.t("loja.renova", [D.duracao(int(lj["faltam_semana_s"]))])]
	_cabeca(g, "loja.rotativa", info, 118, E.PRATA_CLARO)
	if lj["diaria"].is_empty() and lj["semanal"].is_empty():
		C.vazio(g, Rect2(E.esq(), 126, E.largura(), 240), "mercado", TX.t("loja.vazia"), TX.t("loja.vazia_info"))
	else:
		for i in range(lj["semanal"].size()):
			_oferta(g, semana_rect(i, lj["semanal"].size()), COL.item(lj["semanal"][i]), mp, true)
		for i in range(lj["diaria"].size()):
			_oferta(g, dia_rect(i, lj["diaria"].size()), COL.item(lj["diaria"][i]), mp, false)
	_cabeca(g, "loja.geral", TX.t("loja.geral_info"), 388, E.PRATA_CLARO, false)
	var nomes: Array = []
	for f in FILTROS:
		nomes.append(TX.t("loja.filtro_todos") if f == "todos" else TX.t("loja.tipos." + f))
	C.segmentos(g, vista_rect(), nomes, FILTROS.find(filtro), mp)
	_geral(g, mp)
	C.texto(g, TX.t("loja.so_prata"), Vector2(E.esq(), 572), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, E.largura())


static func _oferta(g, r: Rect2, it: Dictionary, mp: Vector2, grande: bool) -> void:
	if it.is_empty():
		return
	var cor := COL.cor_raridade(str(it["raridade"]))
	C.painel(g, r)
	var ar := Rect2(r.position + Vector2(12, 12), Vector2(92, r.size.y - 24)) if grande else Rect2(r.position + Vector2(12, 10), Vector2(r.size.x - 24, 34))
	g.draw_polygon(PackedVector2Array([ar.position, Vector2(ar.end.x, ar.position.y), ar.end, Vector2(ar.position.x, ar.end.y)]),
		PackedColorArray([cor.darkened(0.70), cor.darkened(0.70), E.NOITE, E.NOITE]))
	if it["tipo"] == "icone":
		var q := minf(ar.size.x, ar.size.y)
		var tex := MINI.cartao(str(it.get("arte", "")), Vector2(q, q), Vector2(0.5, 0.5))
		if tex != null:
			g.draw_texture_rect(tex, Rect2(ar.get_center() - Vector2(q, q) * 0.5, Vector2(q, q)), false)
		else:
			C.carregando(g, ar)
	else:
		C.icone(g, "titulos", ar.get_center(), 40.0 if grande else 30.0, Color(cor, 0.95))
	g.draw_rect(ar, Color(cor, 0.75), false, 1.2)
	var x := ar.end.x + 14.0 if grande else r.position.x + 12.0
	var w := r.end.x - x - 12.0
	var y := r.position.y + 34.0 if grande else ar.end.y + 18.0
	C.nobre(g, str(it["nome"]), Vector2(x, y), E.T_TITULO if grande else E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
	if grande:
		C.losango(g, Vector2(x + 5, y + 13), 4.0, cor)
		C.texto(g, "%s · %s" % [C.UI.IDIOMA.t(str(COL.raridade(str(it["raridade"])).get("nome", ""))), C.UI.IDIOMA.t(TX.t("loja.tipos." + str(it["tipo"])))], Vector2(x + 15, y + 17), E.T_CORPO, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 15)
	var desconto := COL.desconto_loja(str(it["id"]))
	if desconto > 0:
		var selo := Rect2(r.end.x - 64.0, r.position.y + 10.0, 52.0, 22.0)
		C.etiqueta(g, selo, TX.t("loja.desconto", [desconto]), E.BOM, E.T_CORPO)
		var antigo := TX.t("loja.preco", [D.milhar(int(it["preco"]))])
		var b := comprar_rect(r, grande)
		var ax := b.position.x - C.largura_texto(antigo, E.T_CORPO) - 10.0
		C.texto(g, antigo, Vector2(ax, b.get_center().y + 4.0), E.T_CORPO, E.APAGADO)
		g.draw_line(Vector2(ax, b.get_center().y), Vector2(ax + C.largura_texto(antigo, E.T_CORPO), b.get_center().y), E.RUIM, 1.4)
	_botao_preco(g, comprar_rect(r, grande), COL.preco_loja(str(it["id"])), COL.possui(g.prof, str(it["id"])), mp)


static func _botao_preco(g, b: Rect2, preco: int, tem: bool, mp: Vector2) -> void:
	if tem:
		C.etiqueta(g, b, TX.t("loja.adquirido"), E.BOM, E.T_CORPO)
	else:
		C.botao(g, b, TX.t("loja.preco", [D.milhar(preco)]), mp, "prata", int(g.prof.get("gold", 0)) >= preco, E.T_DESTAQUE, "moeda")


# molduras vendidas por Prata primeiro (nucleo/colecao.gd), depois os itens de data/loja.json
static func mercado_itens(g) -> Array:
	return COL.molduras_prata() + UICITY.a_venda(g)


static func geral_itens(g) -> Array:
	if filtro == "todos":
		return mercado_itens(g)
	return mercado_itens(g).filter(func(it): return str(it.get("tipo", "moldura")) == filtro)


static func _moldura(g, it: Dictionary, r: Rect2, mp: Vector2) -> void:
	C.painel(g, r)
	var pr := Rect2(r.position + Vector2(12, 14), Vector2(78, 78))
	var tex := MINI.inteira(str(it["arte"]))
	if tex != null:
		g.draw_texture_rect(MOLDURA.reduzida(g, tex, str(it["id"]), pr.size.x), pr, false)
	var x := pr.end.x + 10.0
	var w := r.end.x - x - 12.0
	C.nobre(g, str(it["nome_curto"]), Vector2(x, r.position.y + 30), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.texto(g, TX.t("loja.tipos.moldura"), Vector2(x, r.position.y + 46), E.T_LEGENDA + 1, E.PRATA, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.paragrafo(g, str(it["descricao"]), Vector2(x, r.position.y + 52), w, E.T_LEGENDA + 1, E.APAGADO, 3, 1.3)
	_botao_preco(g, comprar_rect(r), int(it["preco_prata"]), COL.possui(g.prof, str(it["id"])), mp)


static func _geral(g, mp: Vector2) -> void:
	var itens: Array = geral_itens(g)
	if itens.is_empty():
		C.vazio(g, Rect2(E.esq(), 404, E.largura(), 148), "mercado", TX.t("loja.vazia"), TX.t("loja.vazia_info"))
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
		if it.has("preco_prata"):
			_moldura(g, it, r, mp)
			continue
		var id := str(it["id"])
		var uso: bool = str(g.prof.get("equip", {}).get(it["tipo"], "")) == id
		C.painel(g, r)
		var pr := Rect2(r.position + Vector2(14, 14), Vector2(64, 78))
		C.placa(g, pr, E.CAMPO, E.NOITE, Color(UICITY.item_col(it), 0.6), 5.0)
		UICITY.preview(g, it, pr.get_center(), t, 1.15)
		var x := pr.end.x + 12.0
		var w := r.end.x - x - 12.0
		C.nobre(g, str(it["nome"]), Vector2(x, r.position.y + 30), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
		C.texto(g, TX.t("loja.tipos." + str(it["tipo"])), Vector2(x, r.position.y + 46), E.T_LEGENDA + 1, E.PRATA, HORIZONTAL_ALIGNMENT_LEFT, w)
		C.paragrafo(g, str(it.get("desc", "")), Vector2(x, r.position.y + 52), w, E.T_LEGENDA + 1, E.APAGADO, 3, 1.3)
		var b := comprar_rect(r)
		if UICITY.tem_item(g, id):
			C.botao(g, b, TX.t("colecao.equipado" if uso else "colecao.equipar"), mp, "em_uso" if uso else "comum", true, 0, "check" if uso else "")
		else:
			_botao_preco(g, b, int(it["preco"]), false, mp)
	C.rolagem(g, Rect2(E.dir() - 5.0, 404, 5, 148), _pos, maximo, FILEIRAS)


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	var s := C.subaba_em(opcoes(), mp)
	if s != "":
		GOLD.fechar_previa()
		secao = s
		if s in ["gold", "comprar_gold"] and NUCLEO_GOLD.estado != "ok":
			NUCLEO_GOLD.carregar(g)
		g.sfx.play("click")
		return
	if secao in ["gold", "comprar_gold"]:
		GOLD.click(g, mp, secao)
		return
	var f := C.segmento_em(vista_rect(), FILTROS.size(), mp)
	if f >= 0:
		filtro = FILTROS[f]
		_pos = 0
		g.sfx.play("click")
		return
	var itens: Array = geral_itens(g)
	for k in range(COLUNAS * FILEIRAS):
		var i := _pos * COLUNAS + k
		if i < itens.size() and comprar_rect(mercado_rect(k)).has_point(mp):
			if itens[i].has("preco_prata"):
				comprar(g, str(itens[i]["id"]))
				return
			var r: Dictionary = UICITY.comprar_ou_equipar(g, itens[i])
			g.UIH.toast(g, str(r["msg"]), bool(r["ok"]))
			return
	var lj := COL.loja()
	for i in range(lj["semanal"].size()):
		if comprar_rect(semana_rect(i, lj["semanal"].size()), true).has_point(mp):
			comprar(g, str(lj["semanal"][i]))
			return
	for i in range(lj["diaria"].size()):
		if comprar_rect(dia_rect(i, lj["diaria"].size())).has_point(mp):
			comprar(g, str(lj["diaria"][i]))
			return


static func comprar(g, id: String) -> Dictionary:
	var r := COL.comprar_moldura(g.prof, id) if id.begins_with("moldura_") else COL.comprar(g.prof, id)
	if r["ok"]:
		D.salvar(g)
		g.TEL.ev(g, "loja_compra", {"item": id, "gold": int(g.prof.get("gold", 0))})
	g.UIH.toast(g, str(r["msg"]), bool(r["ok"]))
	return r


static func wheel(g, d: int) -> void:
	if secao == "prata":
		_pos = C.rolar(_pos, d, C.linhas_ate(geral_itens(g).size(), COLUNAS, FILEIRAS))
	elif secao == "gold":
		GOLD.wheel(g, d)
