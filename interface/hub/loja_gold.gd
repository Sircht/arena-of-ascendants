extends RefCounted
# SEÇÃO GOLD DA LOJA: conjuntos de itens (pagos com Gold) e pacotes de Gold (pagos com dinheiro).
# Saldo, preço e compra são do servidor (nucleo/loja_gold.gd). A confirmação abre em painel_compra_gold.gd.
# Pacotes: com o pagamento desligado (nucleo/pagamento.gd) mostram "Em breve" e não clicam.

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


static func texto_saldo() -> String:
	return TX.t("loja.gold.saldo", [D.milhar(GOLD.saldo) if GOLD.estado == "ok" else "—"])


# ---------------------------------------------------------------- áreas clicáveis
static func conjunto_rect(i: int, n: int) -> Rect2:
	var w := (E.largura() - (n - 1) * E.VAO) / maxi(1, n)
	return Rect2(E.esq() + i * (w + E.VAO), 140.0, w, 226.0)

static func pacote_rect(i: int, n: int) -> Rect2:
	var w := (E.largura() - (n - 1) * E.VAO) / maxi(1, n)
	return Rect2(E.esq() + i * (w + E.VAO), 410.0, w, 148.0)

static func botao_rect(r: Rect2) -> Rect2:
	return Rect2(r.position.x + 14.0, r.end.y - 42.0, r.size.x - 28.0, 30.0)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	_cabeca(g, "loja.gold.conjuntos", "loja.gold.conjuntos_info", 128)
	var lista := GOLD.conjuntos()
	if lista.is_empty():
		C.vazio(g, conjunto_rect(0, 1), "molduras", TX.t("loja.gold.vazia"), TX.t("loja.gold.vazia_info"))
	for i in range(lista.size()):
		_conjunto(g, conjunto_rect(i, lista.size()), lista[i], mp)
	_cabeca(g, "loja.gold.pacotes", "loja.gold.pacotes_info", 398)
	var pacotes := GOLD.pacotes()
	for i in range(pacotes.size()):
		_pacote(g, pacote_rect(i, pacotes.size()), pacotes[i], i, pacotes.size(), mp)
	var aviso := TX.t("loja.gold.sem_vantagem") if GOLD.estado in ["ok", "parado"] else TX.t("loja.gold.avisos." + GOLD.estado)
	C.texto(g, aviso, Vector2(E.esq(), 580), E.T_LEGENDA + 1, E.APAGADO if GOLD.estado in ["ok", "parado"] else E.INFO, HORIZONTAL_ALIGNMENT_CENTER, E.largura())


static func _cabeca(g, titulo: String, info: String, y: float) -> void:
	C.nobre(g, TX.t(titulo), Vector2(E.esq(), y), E.T_SECAO, E.OURO_CLARO)
	var x := E.esq() + C.largura_texto(TX.t(titulo), E.T_SECAO, E.nobre()) + 18.0
	C.texto(g, TX.t(info), Vector2(x, y - 1), E.T_CORPO, E.APAGADO)
	C.divisor(g, x + 14.0 + C.largura_texto(TX.t(info), E.T_CORPO), E.dir(), y - 5)


static func _conjunto(g, r: Rect2, c: Dictionary, mp: Vector2) -> void:
	var cor := COL.cor_raridade(str(c["raridade"]))
	C.painel(g, r)
	if GOLD.itens(c).size() == 1:
		_item_unico(g, r, c, cor)
		_botao(g, r, c, mp)
		return
	var ar := Rect2(r.position + Vector2(14, 14), Vector2(64, 64))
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
	var y := r.position.y + 34.0
	for l in C.linhas(str(c["nome"]), w, E.T_SECAO, 2):
		C.nobre(g, l, Vector2(x, y), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
		y += 19.0
	C.losango(g, Vector2(x + 5, y - 1), 4.0, cor)
	C.texto(g, str(COL.raridade(str(c["raridade"])).get("nome", "")), Vector2(x + 15, y + 3), E.T_LEGENDA + 1, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 15)
	lista_itens(g, c, Vector2(r.position.x + 14, r.position.y + 98), r.size.x - 28, 17.0)
	_botao(g, r, c, mp)


# item vendido sozinho: arte grande, nome e descrição
static func _item_unico(g, r: Rect2, c: Dictionary, cor: Color) -> void:
	var ar := Rect2(r.position + Vector2(12, 18), Vector2(150, 150))
	var id := str(c["arte"])
	var tex := MINI.inteira(COL.arte_do_item(id))
	if tex != null:
		g.draw_texture_rect(MOLDURA.reduzida(g, tex, id, ar.size.x), ar, false)
	else:
		C.carregando(g, ar)
	var x := ar.end.x + 12.0
	var w := r.end.x - x - 12.0
	var y := r.position.y + 48.0
	for l in C.linhas(str(COL.item_exclusivo(id).get("nome_curto", c["nome"])), w, E.T_SECAO, 2):
		C.nobre(g, l, Vector2(x, y), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
		y += 19.0
	C.losango(g, Vector2(x + 5, y - 1), 4.0, cor)
	C.texto(g, "%s · %s" % [COL.raridade(str(c["raridade"])).get("nome", ""), TX.t("loja.tipos.moldura")], Vector2(x + 15, y + 3), E.T_LEGENDA + 1, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, w - 15)
	C.paragrafo(g, str(COL.item_exclusivo(id).get("descricao", "")), Vector2(x, y + 14), w, E.T_CORPO, E.APAGADO, 5)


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
			continue      # nome comprido: ele aparece inteiro e o tipo sai
		C.texto(g, tipo, Vector2(p.x, y), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, w)


static func _tipo(id: String) -> String:
	for it in D.json("loja.json").get("itens", []):
		if it["id"] == id:
			return str(it["tipo"])
	return str(COL.item_exclusivo(id).get("tipo", COL.item(id).get("tipo", "icone")))


static func _pacote(g, r: Rect2, p: Dictionary, i: int, n: int, mp: Vector2) -> void:
	C.painel(g, r)
	var c := Vector2(r.get_center().x, r.position.y + 36)
	C.icone(g, "gold", c, lerpf(26.0, 46.0, float(i) / maxi(1, n - 1)), E.OURO)
	C.nobre(g, TX.t("loja.gold.saldo", [D.milhar(int(p["gold"]))]), Vector2(r.position.x + 8, r.position.y + 78), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16)
	if int(p["bonus"]) > 0:
		C.texto(g, TX.t("loja.gold.bonus", [D.milhar(int(p["bonus"]))]), Vector2(r.position.x + 8, r.position.y + 95), E.T_CORPO, E.BOM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16)
	if PAGAMENTO.ligado():
		C.botao(g, botao_rect(r), D.reais(int(p["centavos"])), mp, "principal", true, E.T_DESTAQUE)
		return
	# preço em reais só aparece quando vem do servidor
	var s := TX.t("loja.gold.em_breve")
	if GOLD.estado == "ok":
		s = D.reais(int(p["centavos"])) + " · " + s
	C.botao(g, botao_rect(r), s, mp, "comum", false, E.T_CORPO)


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	var pacotes := GOLD.pacotes()
	for i in range(pacotes.size()):
		if PAGAMENTO.ligado() and botao_rect(pacote_rect(i, pacotes.size())).has_point(mp):
			PAGAR.abrir(pacotes[i])
			g.sfx.play("click")
			return
	var lista := GOLD.conjuntos()
	for i in range(lista.size()):
		if botao_rect(conjunto_rect(i, lista.size())).has_point(mp) and GOLD.estado == "ok" and not GOLD.possui(g.prof, lista[i]):
			var falta := int(lista[i]["preco"]) - GOLD.saldo
			if falta > 0:
				g.UIH.toast(g, C.UI.IDIOMA.t(TX.t("loja.gold.falta", [D.milhar(falta)])))
			else:
				COMPRA.abrir(lista[i])
				g.sfx.play("click")
			return
