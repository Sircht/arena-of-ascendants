extends RefCounted
# CONFIGURAÇÕES: a mesma lista do menu do ESC (interface/ui_config.gd), o resgate de código
# (painel próprio, interface/hub/painel_codigo.gd) e a conta.

const CFG := preload("res://interface/ui_config.gd")
const NAV := preload("res://nucleo/navegacao_hub.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const CODIGO := preload("res://interface/hub/painel_codigo.gd")
const PERFIL := preload("res://interface/hub/aba_perfil.gd")

static func lista_rect() -> Rect2:
	return Rect2(E.esq(), 108.0, maxf(548.0, E.largura() - 420.0 - E.VAO), 476.0)

# as duas colunas de configurações, com 22 px de respiro dos lados do painel
static func coluna() -> float:
	return (lista_rect().size.x - 44.0 - CFG.ENTRE_COLUNAS) * 0.5

static func linhas(conta := "", email := "") -> Array:
	return CFG.linhas(origem(), coluna(), conta, email)

static func origem() -> Vector2:
	return lista_rect().position + Vector2(22.0, 20.0)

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
	CFG.draw(g, linhas(g.acc_name, g.admin_email()), mp)
	C.texto(g, TX.t("config.salvo"), Vector2(lista_rect().position.x, lista_rect().end.y - 20.0), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, lista_rect().size.x)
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
		var id := CFG.click(g, linhas(g.acc_name, g.admin_email()), mp)
		if id in ["teclas", "minimapa"]:
			g.UIPA.press(g, id)
