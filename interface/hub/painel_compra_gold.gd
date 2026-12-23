extends RefCounted
# CONFIRMAR COMPRA COM GOLD: janela com tudo o que vem no conjunto, o preço e o saldo antes e depois.
# Só o botão Comprar cobra. A cobrança é do servidor (nucleo/loja_gold.gd).

const GOLD := preload("res://nucleo/loja_gold.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")

const PAINEL := Rect2(270, 110, 420, 380)

static var conjunto := {}        # vazio = janela fechada
static var erro := ""            # motivo da última recusa


static func aberto() -> bool:
	return not conjunto.is_empty()

static func abrir(c: Dictionary) -> void:
	conjunto = c
	erro = ""

static func fechar() -> void:
	if not GOLD.ocupado:         # com a cobrança no ar a janela espera a resposta
		conjunto = {}
		erro = ""

static func botao_rect(i: int) -> Rect2:
	return Rect2(PAINEL.position.x + 28 + i * 187, PAINEL.end.y - 56, 177, 36)


static func draw(g, mp: Vector2) -> void:
	C.cortina(g)
	C.painel(g, PAINEL, true)
	var x := PAINEL.position.x + 34.0
	var w := PAINEL.size.x - 68.0
	C.secao(g, TX.t("loja.gold.confirmar"), PAINEL, PAINEL.position.y + 38, E.T_SECAO)
	C.nobre(g, str(conjunto["nome"]), Vector2(x, PAINEL.position.y + 72), E.T_TITULO, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, w)
	g.UIH.LOJA.GOLD.lista_itens(g, conjunto, Vector2(x, PAINEL.position.y + 102), w, 20.0)
	var y := PAINEL.position.y + 206.0
	var tem: int = GOLD.quantos_tem(g.prof, conjunto)
	if tem > 0:
		C.texto(g, TX.t("loja.gold.ja_tem_parte", [tem]), Vector2(x, y), E.T_CORPO, E.INFO, HORIZONTAL_ALIGNMENT_CENTER, w)
	C.divisor(g, x, x + w, y + 12, true)
	var preco := int(conjunto["preco"])
	for l in [["seu_saldo", GOLD.saldo, E.TEXTO], ["preco", -preco, E.TEXTO], ["depois", GOLD.saldo - preco, E.OURO_CLARO]]:
		y += 20.0 if l[0] != "seu_saldo" else 34.0
		C.texto(g, TX.t("loja.gold." + l[0]), Vector2(x, y), E.T_DESTAQUE, l[2])
		C.texto(g, TX.t("loja.gold.saldo", [D.milhar(l[1])]), Vector2(x, y), E.T_DESTAQUE, l[2], HORIZONTAL_ALIGNMENT_RIGHT, w)
	if erro != "":
		C.paragrafo(g, TX.t("loja.gold.erros." + erro), Vector2(x, y + 7), w, E.T_CORPO, E.RUIM, 2, 1.3, HORIZONTAL_ALIGNMENT_CENTER)
	C.botao(g, botao_rect(0), TX.t("loja.gold.cancelar"), mp, "comum", not GOLD.ocupado, E.T_DESTAQUE)
	C.botao(g, botao_rect(1), TX.t("loja.gold.comprando" if GOLD.ocupado else "loja.gold.comprar"), mp, "principal", _pode(), E.T_DESTAQUE, "" if GOLD.ocupado else "gold")


static func _pode() -> bool:
	return not GOLD.ocupado and GOLD.saldo >= int(conjunto["preco"]) and not erro in ["ja_tem", "fora_da_loja"]


static func click(g, mp: Vector2) -> void:
	if botao_rect(1).has_point(mp) and _pode():
		comprar(g)
	elif botao_rect(0).has_point(mp) or not PAINEL.has_point(mp):
		fechar()
		g.sfx.play("click")


static func wheel(_g, _d: int) -> void:
	pass


static func comprar(g) -> void:
	erro = ""
	var c := conjunto
	var r: Dictionary = await GOLD.comprar(g, c)
	if conjunto.is_empty():
		return
	if r["ok"]:
		conjunto = {}
		g.UIH.toast(g, C.UI.IDIOMA.t(TX.t("loja.gold.comprou")) % C.UI.IDIOMA.t(str(c["nome"])), true)
		g.TEL.ev(g, "loja_gold_compra", {"conjunto": c["id"], "gold": int(c["preco"])})
	else:
		erro = r["motivo"]
		# o preço novo aparece na hora; comprar de novo é outra decisão do jogador
		for n in GOLD.conjuntos():
			if n["id"] == c["id"]:
				conjunto = n
		if erro != "":
			g.sfx.play("block", -5.0)
	g.queue_redraw()
