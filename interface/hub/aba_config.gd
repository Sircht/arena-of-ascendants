extends RefCounted
# CONFIGURAÇÕES: a mesma lista do menu do ESC (interface/ui_pause.gd), embutida, e o resgate de
# código (painel próprio, interface/hub/painel_codigo.gd).

const UIPA := preload("res://interface/ui_pause.gd")
const NAV := preload("res://nucleo/navegacao_hub.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const CODIGO := preload("res://interface/hub/painel_codigo.gd")
const PERFIL := preload("res://interface/hub/aba_perfil.gd")

static func lista_rect() -> Rect2:
	return Rect2(E.esq(), 108.0, 480.0, 476.0)

# canto do painel de configurações do menu do ESC, encaixado neste
static func origem() -> Vector2:
	return lista_rect().position + Vector2(30, -34)

static func codigo_painel() -> Rect2:
	var x := lista_rect().end.x + E.VAO
	return Rect2(x, 108.0, E.dir() - x, 220.0)

static func conta_painel() -> Rect2:
	var r := codigo_painel()
	return Rect2(r.position.x, r.end.y + E.VAO, r.size.x, E.BASE - r.end.y - E.VAO)

static func sair_rect() -> Rect2:
	var r := conta_painel()
	return Rect2(r.end.x - 164, r.end.y - 56, 144, 36)


static func draw(g, mp: Vector2) -> void:
	C.subabas(g, PERFIL.opcoes(), "config", mp)
	C.painel(g, lista_rect())
	UIPA.draw_embutido(g, origem(), mp)
	CODIGO.draw(g, codigo_painel(), mp)
	var c := conta_painel()
	C.painel(g, c)
	C.icone(g, "perfil", c.position + Vector2(33, 34), 24.0)
	C.nobre(g, TX.t("config.conta"), c.position + Vector2(54, 41), E.T_TITULO - 2)
	var email := str(g.accounts.email_of(g.acc_name)) if g.accounts != null and g.acc_name != "" else ""
	for i in range(2):
		var q := Rect2(c.position.x + 20, c.position.y + 64 + i * 42, c.size.x - 40, 36)
		C.linha(g, q, Vector2.INF, false, false)
		C.texto(g, TX.t("config.nome" if i == 0 else "config.email"), Vector2(q.position.x + 12, q.get_center().y + 4), E.T_CORPO, E.APAGADO)
		C.texto(g, g.acc_name if i == 0 else (email if email != "" else TX.t("config.sem_email")), Vector2(q.position.x + 110, q.get_center().y + 5), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_RIGHT, q.size.x - 122)
	C.botao(g, sair_rect(), TX.t("config.sair"), mp, "comum", true, 0, "sair")


static func click(g, mp: Vector2) -> void:
	if PERFIL.click_subabas(g, mp):
		return
	if CODIGO.click(g, codigo_painel(), mp):
		return
	if sair_rect().has_point(mp):
		if g.navegacao_hub.pedir_sair_da_conta() == NAV.ACAO_CONFIRMAR_SAIDA:
			g.logout_confirm = true
	else:
		UIPA.click_embutido(g, origem(), mp)
