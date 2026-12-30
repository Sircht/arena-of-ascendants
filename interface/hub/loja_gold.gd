extends RefCounted
# ABAS GOLD E COMPRAR GOLD DA LOJA, estrutura fechada por Christopher em 30/12/2026:
#   GOLD: parte rotativa premium com os destaques de data/loja_catalogo.json e parte geral
#     premium com demais conjuntos e as skins reais ainda sem venda no servidor (Em breve).
#     Saldo, preço e compra dos conjuntos são do servidor (nucleo/loja_gold.gd).
#   COMPRAR GOLD: pacotes separados do resto. Com o pagamento desligado mostram Em breve
#     e não clicam. Nenhuma cobrança ligada por esta tela.

const GOLD := preload("res://nucleo/loja_gold.gd")
const COL := preload("res://nucleo/colecao.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const CODIGO := preload("res://interface/hub/painel_codigo.gd")
const MOLDURA := preload("res://interface/moldura.gd")
const PAGAMENTO := preload("res://nucleo/pagamento.gd")
const PAGAR := preload("res://interface/hub/painel_pagamento.gd")
const COMPRA := preload("res://interface/hub/painel_compra_gold.gd")

const COLUNAS := 4
static var filtro := "todos"     # geral premium: todos ou nome do herói
static var _pos := 0
static var _previa: Dictionary = {}


static func texto_saldo() -> String:
	return TX.t("loja.gold.saldo", [D.milhar(GOLD.saldo) if GOLD.estado == "ok" else "—"])


# ---------------------------------------------------------------- catálogo
## Conjuntos da rotativa premium, na ordem de data/loja_catalogo.json.
static func rotativa() -> Array:
	var lista := GOLD.conjuntos()
	var out: Array = []
	for entrada in COL.catalogo_loja().get("rotativa", {}).get("gold", {}).get("itens", []):
		for c in lista:
			if str(c["id"]) == str(entrada.get("id", "")):
				out.append(c.merged({"selo": str(entrada.get("selo", ""))}))
	if out.is_empty():
		out = lista.slice(0, mini(3, lista.size()))
	return out.slice(0, mini(3, out.size()))


## Geral premium: demais conjuntos e as skins do catálogo, com filtro por herói.
static func geral() -> Array:
	var out: Array = []
	var destaques := rotativa().map(func(item): return str(item["id"]))
	for c in GOLD.conjuntos():
		if str(c["id"]) in destaques:
			continue
		out.append(c.merged({"_tipo": "conjunto", "heroi": ""}))
	for s in COL.catalogo_loja().get("geral", {}).get("gold_skins", []):
		out.append(s.merged({"_tipo": "skin"}))
	if filtro != "todos":
		out = out.filter(func(it): return str(it.get("heroi", "")) == filtro)
	return out


static func filtros() -> Array:
	var out := ["todos"]
	for s in COL.catalogo_loja().get("geral", {}).get("gold_skins", []):
		if not str(s.get("heroi", "")) in out:
			out.append(str(s["heroi"]))
	return out


# ---------------------------------------------------------------- áreas clicáveis
static func conjunto_rect(i: int, n: int) -> Rect2:
	var m := mini(maxi(1, n), 3)
	var w := (E.largura() - (m - 1) * E.VAO) / m
	return Rect2(E.esq() + i * (w + E.VAO), 126.0, w, 196.0)


static func geral_rect(k: int) -> Rect2:
	var w := (E.largura() - 14.0 - (COLUNAS - 1) * 12.0) / COLUNAS
	return Rect2(E.esq() + (k % COLUNAS) * (w + 12.0), 378.0 + int(k / COLUNAS) * 184.0, w, 174.0)


static func filtro_rect(i: int, n: int) -> Rect2:
	var faixa := Rect2(E.dir() - 430.0, 346.0, 430.0, 24.0)
	return C.segmento_rect(faixa, i, n)


static func pacote_rect(i: int, n: int) -> Rect2:
	var w := (E.largura() - (n - 1) * E.VAO) / maxi(1, n)
	return Rect2(E.esq() + i * (w + E.VAO), 208.0, w, 268.0)


static func botao_rect(r: Rect2) -> Rect2:
	return Rect2(r.position.x + 14.0, r.end.y - 42.0, r.size.x - 28.0, 30.0)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2, modo := "gold") -> void:
	if modo == "comprar_gold":
		_comprar(g, mp)
		return
	if not _previa.is_empty():
		_ver_arte(g, mp)
		return
	var info := "%s · %s" % [TX.t("loja.semana"), TX.t("loja.renova", [D.duracao(int(COL.loja()["faltam_semana_s"]))])]
	_cabeca(g, "loja.rotativa", info, 118)
	var lista := rotativa()
	if lista.is_empty():
		C.vazio(g, conjunto_rect(0, 1), "molduras", TX.t("loja.gold.vazia"), TX.t("loja.gold.vazia_info"))
	for i in range(lista.size()):
		_conjunto(g, conjunto_rect(i, lista.size()), lista[i], mp)
	_cabeca(g, "loja.geral", TX.t("loja.gold.conjuntos_info"), 362, false)
	var fs := filtros()
	var nomes: Array = []
	for f in fs:
		nomes.append(TX.t("loja.filtro_todos") if f == "todos" else f)
	C.segmentos(g, Rect2(E.dir() - 430.0, 346.0, 430.0, 24.0), nomes, fs.find(filtro), mp)
	_geral(g, mp)
	var aviso := TX.t("loja.gold.sem_vantagem") if GOLD.estado in ["ok", "parado"] else TX.t("loja.gold.avisos." + GOLD.estado)
	C.texto(g, aviso, Vector2(E.esq(), 572), E.T_LEGENDA + 1, E.APAGADO if GOLD.estado in ["ok", "parado"] else E.INFO, HORIZONTAL_ALIGNMENT_CENTER, E.largura())


static func _comprar(g, mp: Vector2) -> void:
	C.nobre(g, TX.t("loja.comprar_titulo"), Vector2(E.esq(), 158), E.T_NOME, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, E.largura())
	C.texto(g, TX.t("loja.gold.pacotes_info"), Vector2(E.esq(), 186), E.T_DESTAQUE, E.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, E.largura())
	var pacotes := GOLD.pacotes()
	for i in range(pacotes.size()):
		_pacote(g, pacote_rect(i, pacotes.size()), pacotes[i], i, pacotes.size(), mp)
	C.texto(g, TX.t("loja.saldo_guardado"), Vector2(E.esq(), 502), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, E.largura())
	var aviso := TX.t("loja.gold.sem_vantagem") if GOLD.estado in ["ok", "parado"] else TX.t("loja.gold.avisos." + GOLD.estado)
	C.texto(g, aviso, Vector2(E.esq(), 528), E.T_LEGENDA + 1, E.APAGADO if GOLD.estado in ["ok", "parado"] else E.INFO, HORIZONTAL_ALIGNMENT_CENTER, E.largura())


static func _cabeca(g, titulo: String, info: String, y: float, relogio := true) -> void:
	C.nobre(g, TX.t(titulo), Vector2(E.esq(), y), E.T_SECAO, E.OURO_CLARO)
	var x := E.esq() + C.largura_texto(TX.t(titulo), E.T_SECAO, E.nobre()) + 18.0
	if relogio:
		C.icone(g, "relogio", Vector2(x, y - 5), 13.0, E.INFO)
	C.texto(g, info, Vector2(x + (13 if relogio else 0), y - 1), E.T_CORPO, E.INFO)
	C.divisor(g, x + (26.0 if relogio else 13.0) + C.largura_texto(info, E.T_CORPO), E.dir(), y - 5)


static func _conjunto(g, r: Rect2, c: Dictionary, mp: Vector2) -> void:
	var cor := COL.cor_raridade(str(c["raridade"]))
	C.painel(g, r)
	if str(c.get("selo", "")) != "":
		C.etiqueta(g, Rect2(r.position.x + 12, r.position.y + 10, 132, 20), C.UI.IDIOMA.t(str(c["selo"])), E.OURO, E.T_LEGENDA)
	if GOLD.itens(c).size() == 1:
		_item_unico(g, r, c, cor)
		_botao(g, r, c, mp)
		return
	var ar := Rect2(r.position + Vector2(14, 38), Vector2(64, 64))
	var tex := MINI.cartao(COL.arte_do_item(str(c["arte"])), ar.size, Vector2(0.5, 0.5))
	if tex != null:
		g.draw_texture_rect(tex, ar, false)
	elif str(c["arte"]) != "":
		C.carregando(g, ar)
	else:
		C.icone(g, "presente", ar.get_center(), 30.0, cor)
	g.draw_rect(ar, Color(cor, 0.75), false, 1.2)
	var x := ar.end.x + 12.0
	var w := r.end.x - x - 12.0
	var y := r.position.y + 58.0
	for l in C.linhas(str(c["nome"]), w, E.T_SECAO, 2):
		C.nobre(g, l, Vector2(x, y), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
		y += 19.0
	C.losango(g, Vector2(x + 5, y - 1), 4.0, cor)
	C.texto(g, str(COL.raridade(str(c["raridade"])).get("nome", "")), Vector2(x + 15, y + 3), E.T_LEGENDA + 1, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 15)
	lista_itens(g, c, Vector2(r.position.x + 14, r.position.y + 122), r.size.x - 28, 17.0)
	_botao(g, r, c, mp)


# item vendido sozinho: arte grande, nome e descrição
static func _item_unico(g, r: Rect2, c: Dictionary, cor: Color) -> void:
	var ar := Rect2(r.position + Vector2(12, 34), Vector2(112, 112))
	var id := str(c["arte"])
	var tex := MINI.inteira(COL.arte_do_item(id))
	if tex != null:
		g.draw_texture_rect(MOLDURA.reduzida(g, tex, id, ar.size.x), ar, false)
	else:
		C.carregando(g, ar)
	var x := ar.end.x + 12.0
	var w := r.end.x - x - 12.0
	var y := r.position.y + 58.0
	for l in C.linhas(str(COL.item_exclusivo(id).get("nome_curto", c["nome"])), w, E.T_SECAO, 2):
		C.nobre(g, l, Vector2(x, y), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
		y += 19.0
	C.losango(g, Vector2(x + 5, y - 1), 4.0, cor)
	C.texto(g, "%s · %s" % [COL.raridade(str(c["raridade"])).get("nome", ""), TX.t("loja.tipos.moldura")], Vector2(x + 15, y + 3), E.T_LEGENDA + 1, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 15)
	C.paragrafo(g, str(COL.item_exclusivo(id).get("descricao", "")), Vector2(x, y + 14), w, E.T_CORPO, E.APAGADO, 4)


static func _geral(g, mp: Vector2) -> void:
	var itens := geral()
	if itens.is_empty():
		C.vazio(g, Rect2(E.esq(), 378, E.largura(), 174), "molduras", TX.t("loja.gold.vazia"), TX.t("loja.gold.vazia_info"))
		return
	var maximo := C.linhas_ate(itens.size(), COLUNAS, 1)
	_pos = clampi(_pos, 0, maximo)
	for k in range(COLUNAS):
		var i := _pos * COLUNAS + k
		if i >= itens.size():
			break
		if str(itens[i].get("_tipo", "")) == "skin":
			_skin(g, geral_rect(k), itens[i], mp)
		else:
			_geral_conjunto(g, geral_rect(k), itens[i], mp)
	C.rolagem(g, Rect2(E.dir() - 5.0, 378, 5, 174), _pos, maximo, 1)


static func _geral_conjunto(g, r: Rect2, c: Dictionary, mp: Vector2) -> void:
	var cor := COL.cor_raridade(str(c["raridade"]))
	C.painel(g, r)
	var ar := Rect2(r.position + Vector2(12, 14), Vector2(78, 78))
	var id := str(c["arte"])
	var tex := MINI.inteira(COL.arte_do_item(id))
	if tex != null:
		g.draw_texture_rect(MOLDURA.reduzida(g, tex, id, ar.size.x), ar, false)
	elif id != "":
		C.carregando(g, ar)
	var x := ar.end.x + 10.0
	var w := r.end.x - x - 12.0
	C.nobre(g, str(COL.item_exclusivo(id).get("nome_curto", c["nome"])), Vector2(x, r.position.y + 30), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.texto(g, "%s · %s" % [COL.raridade(str(c["raridade"])).get("nome", ""), TX.t("loja.tipos.moldura")], Vector2(x, r.position.y + 46), E.T_LEGENDA + 1, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w)
	C.paragrafo(g, str(COL.item_exclusivo(id).get("descricao", "")), Vector2(x, r.position.y + 52), w, E.T_LEGENDA + 1, E.APAGADO, 3, 1.3)
	_botao(g, r, c, mp)


# skin real ainda sem venda no servidor: vitrine honesta com Em breve, sem fingir compra
static func _skin(g, r: Rect2, s: Dictionary, mp: Vector2) -> void:
	var cor := COL.cor_raridade(str(s["raridade"]))
	var sobre := r.has_point(mp)
	var ar := Rect2(r.position, Vector2(r.size.x, r.size.y - 70))
	g.draw_rect(r, Color("#102345") if sobre else Color("#08142d"))
	var tex := MINI.cartao(str(s["arte"]), ar.size, Vector2(0.5, 0.15))
	if tex != null:
		g.draw_texture_rect(tex, ar, false)
	else:
		C.carregando(g, ar)
	g.draw_line(ar.end - Vector2(ar.size.x, 0), ar.end, cor, 2)
	g.draw_rect(r, E.OURO_CLARO if sobre else Color(cor, 0.55), false, 2 if sobre else 1)
	var x := r.position.x + 10
	var w := r.size.x - 20
	C.nobre(g, str(s["nome"]), Vector2(x, ar.end.y + 20), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
	C.texto(g, "%s · %s" % [s["heroi"], COL.raridade(str(s["raridade"])).get("nome", "")], Vector2(x, ar.end.y + 37), E.T_CORPO, cor.lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT, w)
	_preco_skin(g, s, Vector2(x, r.end.y - 10), w)
	if sobre:
		var selo := Rect2(ar.get_center() - Vector2(48, 14), Vector2(96, 28))
		g.draw_rect(selo, Color("#06112bf2"))
		C.etiqueta(g, selo, TX.t("personagens.ver_arte"), E.OURO_CLARO, E.T_CORPO)


static func _preco_skin(g, s: Dictionary, pos: Vector2, w: float) -> void:
	if str(s["id"]) in g.prof.get("colecao", []):
		C.texto(g, TX.t("loja.adquirido"), pos, E.T_CORPO, E.BOM)
		return
	C.icone(g, "gold", pos + Vector2(8, -5), 17, E.OURO)
	C.texto(g, D.milhar(int(s["preco_gold"])), pos + Vector2(22, 0), E.T_DESTAQUE, E.OURO_CLARO)
	C.texto(g, TX.t("loja.gold.em_breve"), pos, E.T_CORPO, E.TEXTO, HORIZONTAL_ALIGNMENT_RIGHT, w)


static func fechar_previa() -> bool:
	if _previa.is_empty():
		return false
	_previa = {}
	return true


static func _fechar_rect() -> Rect2:
	return Rect2(E.dir() - 40, 111, 36, 36)


static func _ver_arte(g, mp: Vector2) -> void:
	var r := Rect2(E.esq(), 109, E.largura(), 452)
	g.draw_rect(r, Color("#040b1c"))
	var tex := MINI.inteira(str(_previa["arte"]))
	if tex != null:
		var tam := tex.get_size() * minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
		g.draw_texture_rect(tex, Rect2(r.get_center() - tam * 0.5, tam), false)
	else:
		C.carregando(g, r)
	g.draw_rect(r, E.OURO, false, 1)
	var x := r.position.x + 14
	g.draw_rect(Rect2(x - 13, r.end.y - 70, 254, 69), Color("#060e24ed"))
	C.nobre(g, str(_previa["nome"]), Vector2(x, r.end.y - 46), E.T_SECAO, E.MARFIM)
	C.texto(g, str(_previa["heroi"]), Vector2(x, r.end.y - 29), E.T_CORPO, E.TEXTO)
	_preco_skin(g, _previa, Vector2(x, r.end.y - 10), 228)
	C.botao_icone(g, _fechar_rect(), "fechar", mp)


static func _botao(g, r: Rect2, c: Dictionary, mp: Vector2) -> void:
	var b := botao_rect(r)
	if GOLD.possui(g.prof, c):
		C.etiqueta(g, b, TX.t("loja.adquirido"), E.BOM, E.T_CORPO)
	elif GOLD.estado == "ok":
		C.botao(g, b, TX.t("loja.gold.saldo", [D.milhar(int(c["preco"]))]), mp, "principal", GOLD.saldo >= int(c["preco"]), E.T_DESTAQUE, "gold")
	else:
		C.botao(g, b, TX.t("loja.gold.em_breve"), mp, "principal", false, E.T_DESTAQUE)


# um item por linha: ícone, nome, tipo e o certo de quem já tem
static func lista_itens(g, c: Dictionary, p: Vector2, w: float, passo: float) -> void:
	var nomes := CODIGO.premios(c["recompensa"])
	var ids := GOLD.itens(c)
	for i in range(mini(ids.size(), nomes.size())):
		var y := p.y + i * passo
		var tem: bool = GOLD.tem_item(g.prof, str(ids[i]))
		C.icone(g, "check" if tem else str(nomes[i]["icone"]), Vector2(p.x + 6, y - 4), 12.0, E.BOM if tem else nomes[i]["cor"])
		var tipo := TX.t("loja.tipos." + _tipo(str(ids[i])))
		var tw := C.largura_texto(tipo, E.T_LEGENDA)
		C.texto(g, str(nomes[i]["nome"]), Vector2(p.x + 18, y), E.T_CORPO, E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, w - 18)
		if C.largura_texto(str(nomes[i]["nome"]), E.T_CORPO) + tw + 26 > w:
			continue
		C.texto(g, tipo, Vector2(p.x, y), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, w)


static func _tipo(id: String) -> String:
	for it in D.json("loja.json").get("itens", []):
		if it["id"] == id:
			return str(it["tipo"])
	return str(COL.item_exclusivo(id).get("tipo", COL.item(id).get("tipo", "icone")))


static func _pacote(g, r: Rect2, p: Dictionary, i: int, n: int, mp: Vector2) -> void:
	C.painel(g, r)
	var gold := int(p["gold"])
	var bonus := int(p["bonus"])
	var centro := Vector2(r.get_center().x, r.position.y + 78)
	var lado := minf(r.size.x - 20, lerpf(116.0, 144.0, float(i) / maxi(1, n - 1)))
	var arte := MINI.inteira("res://assets/interface/hub/gold/gold_%d.png" % gold)
	if arte != null:
		g.draw_texture_rect(arte, Rect2(centro - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), false)
	else:
		C.icone(g, "gold", centro, 48.0, E.OURO)
	var x := r.position.x + 8
	var w := r.size.x - 16
	C.nobre(g, TX.t("loja.gold.saldo", [D.milhar(gold + bonus)]), Vector2(x, r.position.y + 172), E.T_TITULO, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, w)
	if bonus > 0:
		var detalhe := "%s %s" % [D.milhar(gold), TX.t("loja.gold.bonus", [D.milhar(bonus)])]
		C.texto(g, detalhe, Vector2(x, r.position.y + 198), E.T_CORPO, E.BOM, HORIZONTAL_ALIGNMENT_CENTER, w)
	if PAGAMENTO.ligado():
		C.botao(g, botao_rect(r), D.reais(int(p["centavos"])), mp, "principal", true, E.T_DESTAQUE)
		return
	var s := TX.t("loja.gold.em_breve")
	if GOLD.estado == "ok":
		s = D.reais(int(p["centavos"])) + " · " + s
	C.botao(g, botao_rect(r), s, mp, "comum", false, E.T_CORPO)


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2, modo := "comprar_gold") -> void:
	if modo == "comprar_gold":
		var pacotes := GOLD.pacotes()
		for i in range(pacotes.size()):
			if PAGAMENTO.ligado() and botao_rect(pacote_rect(i, pacotes.size())).has_point(mp):
				PAGAR.abrir(pacotes[i])
				g.sfx.play("click")
				return
		return
	if not _previa.is_empty():
		if _fechar_rect().has_point(mp):
			fechar_previa()
			g.sfx.play("click")
		return
	var fs := filtros()
	for i in range(fs.size()):
		if filtro_rect(i, fs.size()).has_point(mp):
			filtro = fs[i]
			_pos = 0
			g.sfx.play("click")
			return
	var lista := rotativa()
	for i in range(lista.size()):
		if botao_rect(conjunto_rect(i, lista.size())).has_point(mp):
			_abrir_compra(g, lista[i])
			return
	var itens := geral()
	for k in range(COLUNAS):
		var i := _pos * COLUNAS + k
		if i >= itens.size() or not geral_rect(k).has_point(mp):
			continue
		if itens[i].get("_tipo") == "skin":
			_previa = itens[i]
			g.sfx.play("click")
		elif botao_rect(geral_rect(k)).has_point(mp):
			_abrir_compra(g, itens[i])
			return


static func _abrir_compra(g, c: Dictionary) -> void:
	if GOLD.estado != "ok" or GOLD.possui(g.prof, c):
		return
	var falta := int(c["preco"]) - GOLD.saldo
	if falta > 0:
		g.UIH.toast(g, C.UI.IDIOMA.t(TX.t("loja.gold.falta", [D.milhar(falta)])))
	else:
		COMPRA.abrir(c)
		g.sfx.play("click")


static func wheel(_g, d: int) -> void:
	if not _previa.is_empty():
		return
	_pos = C.rolar(_pos, d, C.linhas_ate(geral().size(), COLUNAS, 1))
