extends RefCounted
# AVISOS DO HUB: recado curto, subida de nível, conquista nova e a pergunta de sair da conta.

const SPL := preload("res://interface/splash.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")

const SAIR := Rect2(300, 214, 360, 156)


static func sair_rect() -> Rect2:
	return Rect2(350, 310, 120, 36)

static func ficar_rect() -> Rect2:
	return Rect2(490, 310, 120, 36)


static func draw(g) -> void:
	if g.hub_msg_t > 0.0 and g.hub_msg != "":
		var a := minf(1.0, g.hub_msg_t * 2.0)
		var w := minf(620.0, C.largura_texto(g.hub_msg, E.T_DESTAQUE) + 56.0)
		var r := Rect2(480.0 - w * 0.5, 68.0, w, 32.0)
		C.placa(g, r, Color(E.PAINEL_TOPO, 0.98 * a), Color(E.PAINEL_BASE, 0.98 * a), Color(E.OURO, a), E.CHANFRO, 1.4)
		C.texto(g, g.hub_msg, Vector2(r.position.x + 14, r.get_center().y + 5), E.T_DESTAQUE, Color(E.OURO_CLARO, a), HORIZONTAL_ALIGNMENT_CENTER, w - 28)
	if g.lvl_up_t > 0.0:
		var a := minf(1.0, g.lvl_up_t)
		_faixa(g, 236, 108, a)
		C.nobre(g, TX.t("avisos.nivel", [g.lvl_up]), Vector2(0, 302), maxi(1, int(54 * SPL.back_out((3.0 - g.lvl_up_t) / 0.4))), Color(E.OURO_CLARO, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
		C.texto(g, TX.t("avisos.subiu"), Vector2(0, 328), E.T_DESTAQUE, Color(E.MARFIM, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	elif g.unlock_t > 0.0 and not g.unlocks.is_empty():
		var a := minf(1.0, g.unlock_t * 2.0)
		_faixa(g, 236, 56.0 + g.unlocks.size() * 24.0, a)
		C.nobre(g, TX.t("avisos.conquista"), Vector2(0, 270), 26, Color(E.OURO_CLARO, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
		for i in range(g.unlocks.size()):
			C.texto(g, g.unlocks[i], Vector2(0, 298 + i * 24), E.T_DESTAQUE, Color(E.MARFIM, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
		if g.unlock_t <= 0.05:
			g.unlocks.clear()


static func _faixa(g, y: float, h: float, a: float) -> void:
	g.draw_rect(Rect2(-g.scr_off.x, y, g.scr_size.x, h), Color(E.NOITE, 0.86 * a))
	for yy in [y, y + h]:
		g.draw_line(Vector2(-g.scr_off.x, yy), Vector2(g.scr_size.x, yy), Color(E.OURO, 0.8 * a), 1.0)


static func draw_sair(g, mp: Vector2) -> void:
	C.cortina(g, 0.78)
	C.painel(g, SAIR, true)
	C.nobre(g, TX.t("avisos.sair"), Vector2(SAIR.position.x, 256), E.T_TITULO, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, SAIR.size.x)
	C.texto(g, TX.t("avisos.sair_info"), Vector2(SAIR.position.x + 16, 280), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, SAIR.size.x - 32)
	C.botao(g, sair_rect(), TX.t("cabecalho.sair"), mp, "comum", true, E.T_DESTAQUE)
	C.botao(g, ficar_rect(), TX.t("avisos.ficar"), mp, "principal", true, E.T_DESTAQUE)
