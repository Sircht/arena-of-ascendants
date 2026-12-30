extends RefCounted
# RESGATAR CÓDIGO: subaba própria do grupo do Perfil, para o jogador achar sem caçar dentro das
# Configurações. O painel de resgate é o mesmo de sempre (painel_codigo.gd); aqui só entra a
# moldura da aba e o recado do presente. Quem confere o código é o servidor (nucleo/codigos.gd).

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const PERFIL := preload("res://interface/hub/aba_perfil.gd")
const CODIGO := preload("res://interface/hub/painel_codigo.gd")


# painel centrado na área da aba, grande o bastante para campo, botão e prêmios
static func painel_rect() -> Rect2:
	var w := minf(620.0, E.largura() - 40.0)
	return Rect2((960.0 - w) * 0.5, 150.0, w, 300.0)


static func draw(g, mp: Vector2) -> void:
	C.subabas(g, PERFIL.opcoes(), "codigo", mp)
	CODIGO.draw(g, painel_rect(), mp)
	var r := painel_rect()
	C.paragrafo(g, TX.t("codigo.presente"), Vector2(r.position.x, r.end.y + 18.0), r.size.x,
		E.T_CORPO, E.APAGADO, 2)


static func click(g, mp: Vector2) -> void:
	if PERFIL.click_subabas(g, mp):
		return
	CODIGO.click(g, painel_rect(), mp)
