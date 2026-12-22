extends RefCounted
# OURO DA PARTIDA: janela que abre no hub depois de uma partida que paga ouro. Os valores vêm do
# registro da partida (nucleo/colecao.gd -> pagar_partida).

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")

const PAINEL := Rect2(250, 130, 460, 330)

static var aberto := false


static func pronto(g) -> bool:
	return aberto and g.last_rec is Dictionary and g.last_rec.has("ouro_det")


static func botao_rect(i: int) -> Rect2:
	return Rect2(PAINEL.position.x + 20 + i * 143, PAINEL.end.y - 54, 134, 36)


static func draw(g, mp: Vector2) -> void:
	var det: Dictionary = g.last_rec["ouro_det"]
	C.cortina(g)
	C.painel(g, PAINEL, true)
	var x := PAINEL.position.x + 34.0
	var w := PAINEL.size.x - 68.0
	C.secao(g, TX.t("ouro.titulo"), PAINEL, PAINEL.position.y + 40, E.T_TITULO)
	var y := PAINEL.position.y + 74.0
	for p in det.get("parcelas", []):
		C.texto(g, str(p[0]), Vector2(x, y), E.T_DESTAQUE, E.TEXTO)
		C.texto(g, "%+d" % int(p[1]), Vector2(x, y), E.T_DESTAQUE, E.BOM if int(p[1]) >= 0 else E.RUIM, HORIZONTAL_ALIGNMENT_RIGHT, w)
		y += 21.0
	C.divisor(g, x, x + w, y - 8, true)
	C.nobre(g, TX.t("ouro.total"), Vector2(x, y + 14), E.T_SECAO, E.OURO_CLARO)
	C.nobre(g, TX.t("ouro.ganho", [int(det.get("total", 0))]), Vector2(x, y + 14), E.T_SECAO, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_RIGHT, w)
	C.texto(g, TX.t("ouro.saldo", [int(g.prof.get("gold", det.get("saldo", 0)))]), Vector2(x, y + 36), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, w)
	if str(det.get("nota", "")) != "":
		C.texto(g, str(det["nota"]), Vector2(PAINEL.position.x + 16, y + 53), E.T_LEGENDA + 1, E.INFO, HORIZONTAL_ALIGNMENT_CENTER, PAINEL.size.x - 32)
	for i in range(3):
		C.botao(g, botao_rect(i), TX.t(["abas.loja", "abas.colecao", "ouro.fechar"][i]), mp, "principal" if i == 2 else "comum", true, E.T_DESTAQUE)


static func click(g, mp: Vector2) -> void:
	aberto = false
	if botao_rect(0).has_point(mp):
		g.UIH.set_tab(g, "loja")
	elif botao_rect(1).has_point(mp):
		g.UIH.set_tab(g, "colecao")
	g.sfx.play("click")
