extends RefCounted
# CONFIGURAÇÕES: a mesma lista do menu do ESC (interface/ui_config.gd), o resgate de código e a conta.
# A regra do código (validade, uso único por conta) fica em nucleo/colecao.gd.

const COL := preload("res://nucleo/colecao.gd")
const CFG := preload("res://interface/ui_config.gd")
const NAV := preload("res://nucleo/navegacao_hub.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const CAMPOS := preload("res://interface/hub/campos.gd")
const PERFIL := preload("res://interface/hub/aba_perfil.gd")

static var retorno := ""         # resultado do último código
static var retorno_ok := false


static func lista_rect() -> Rect2:
	return Rect2(E.esq(), 108.0, maxf(548.0, E.largura() - 420.0 - E.VAO), 476.0)

# as duas colunas de configurações, com 22 px de respiro dos lados do painel
static func coluna() -> float:
	return (lista_rect().size.x - 44.0 - CFG.ENTRE_COLUNAS) * 0.5

static func linhas() -> Array:
	return CFG.linhas(origem(), coluna())

static func origem() -> Vector2:
	return lista_rect().position + Vector2(22.0, 20.0)

static func codigo_painel() -> Rect2:
	var x := lista_rect().end.x + E.VAO
	return Rect2(x, 108.0, E.dir() - x, 220.0)

static func codigo_rect() -> Rect2:
	var r := codigo_painel()
	return Rect2(r.position.x + 20, r.position.y + 98, r.size.x - 174, 34)

static func resgatar_rect() -> Rect2:
	var r := codigo_painel()
	return Rect2(r.end.x - 144, r.position.y + 98, 124, 34)

static func conta_painel() -> Rect2:
	var r := codigo_painel()
	return Rect2(r.position.x, r.end.y + E.VAO, r.size.x, E.BASE - r.end.y - E.VAO)

static func sair_rect() -> Rect2:
	var r := conta_painel()
	return Rect2(r.end.x - 164, r.end.y - 56, 144, 36)


static func draw(g, mp: Vector2) -> void:
	C.subabas(g, PERFIL.opcoes(), "config", mp)
	C.painel(g, lista_rect())
	CFG.draw(g, linhas(), mp)
	C.texto(g, TX.t("config.salvo"), Vector2(lista_rect().position.x, lista_rect().end.y - 20.0), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, lista_rect().size.x)
	var r := codigo_painel()
	C.painel(g, r)
	C.icone(g, "presente", r.position + Vector2(33, 34), 24.0)
	C.nobre(g, TX.t("config.codigo"), r.position + Vector2(54, 41), E.T_TITULO - 2)
	C.paragrafo(g, TX.t("config.codigo_info"), r.position + Vector2(20, 58), r.size.x - 40, E.T_CORPO, E.APAGADO, 2)
	C.campo(g, codigo_rect(), CAMPOS.foco_em(g) == "codigo", "presente")
	CAMPOS.mostrar(g, "codigo", codigo_rect())
	C.botao(g, resgatar_rect(), TX.t("correio.resgatar"), mp, "principal", CAMPOS.texto(g, "codigo") != "", E.T_DESTAQUE)
	if retorno != "":
		C.paragrafo(g, retorno, Vector2(r.position.x + 20, codigo_rect().end.y + 10), r.size.x - 40, E.T_CORPO, E.BOM if retorno_ok else E.RUIM, 3)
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
	if resgatar_rect().has_point(mp):
		resgatar(g)
	elif sair_rect().has_point(mp):
		if g.navegacao_hub.pedir_sair_da_conta() == NAV.ACAO_CONFIRMAR_SAIDA:
			g.logout_confirm = true
	elif CFG.click(g, linhas(), mp, origem(), coluna()) == "teclas":
		g.UIPA.press(g, "teclas")


## Resgata o código digitado: grava no perfil, avisa a sala e mostra o retorno.
## codigo e lista servem para a prova visual com código de teste.
static func resgatar(g, codigo := "", lista: Array = []) -> Dictionary:
	var r := COL.resgatar_codigo(g.prof, codigo if codigo != "" else CAMPOS.texto(g, "codigo"), "", lista)
	retorno_ok = bool(r["ok"])
	retorno = str(r["msg"])
	if retorno_ok:
		D.numero_pioneiro(g)
		D.salvar(g)
		CAMPOS.limpar(g, "codigo")
		if g.net != null and g.net.role != "":
			g.net.avisar_visual()
	g.UIH.toast(g, TX.t("config.codigo_ok") if retorno_ok else retorno, retorno_ok)
	return r
