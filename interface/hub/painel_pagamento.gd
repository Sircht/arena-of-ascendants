extends RefCounted
# PAGAR O GOLD: 1) confirma a idade ou o responsável, 2) abre a página de pagamento no navegador,
# 3) espera o Gold chegar. Só abre com o pagamento ligado (nucleo/pagamento.gd). Quem cobra e credita é o
# servidor; esta janela só pergunta o saldo.

const PAGAMENTO := preload("res://nucleo/pagamento.gd")
const GOLD := preload("res://nucleo/loja_gold.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")

const PAINEL := Rect2(270, 84, 420, 432)
const ESPIAR_S := 4.0            # de quanto em quanto tempo pergunta se o Gold chegou

static var pacote := {}          # vazio = janela fechada
static var fase := "confirmar"   # confirmar, gerando ou pagar
static var maior := false        # marcou "tenho 18 anos ou sou o responsável"
static var erro := ""
static var _cobranca := {}
static var _navegador := OS.shell_open      # os testes trocam para não abrir página
static var _saldo_antes := 0
static var _proxima := 0.0


static func aberto() -> bool:
	return not pacote.is_empty()

static func abrir(p: Dictionary) -> void:
	pacote = p
	fase = "confirmar"
	maior = false
	erro = ""
	_cobranca = {}

static func fechar() -> void:
	pacote = {}

static func marcar_rect() -> Rect2:
	return Rect2(PAINEL.position.x + 34, PAINEL.position.y + 196, PAINEL.size.x - 68, 44)

static func botao_rect(i: int) -> Rect2:
	return Rect2(PAINEL.position.x + 28 + i * 187, PAINEL.end.y - 56, 177, 36)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	C.cortina(g)
	C.painel(g, PAINEL, true)
	var x := PAINEL.position.x + 34.0
	var y := PAINEL.position.y
	var w := PAINEL.size.x - 68.0
	C.secao(g, TX.t("loja.pagamento.titulo"), PAINEL, y + 38, E.T_SECAO)
	var total := int(pacote["gold"]) + int(pacote["bonus"])
	if fase != "pagar":
		C.icone(g, "gold", Vector2(PAINEL.get_center().x, y + 84), 46.0, E.OURO)
		C.nobre(g, TX.t("loja.gold.saldo", [D.milhar(total)]), Vector2(x, y + 136), E.T_TITULO, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, w)
		C.texto(g, D.reais(int(pacote["centavos"])), Vector2(x, y + 162), E.T_SECAO, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, w)
		var m := marcar_rect()
		C.linha(g, m, mp, maior)
		var q := Rect2(m.position + Vector2(12, 13), Vector2(18, 18))
		C.placa(g, q, E.CAMPO, E.CAMPO, E.OURO if maior else E.LINHA, 3.0)
		if maior:
			C.icone(g, "check", q.get_center(), 14.0, E.OURO_CLARO)
		C.texto(g, TX.t("loja.pagamento.maior"), Vector2(m.position.x + 42, m.get_center().y + 5), E.T_CORPO, E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, m.size.x - 50)
		C.paragrafo(g, TX.t("loja.pagamento.erros." + erro) if erro != "" else TX.t("loja.pagamento.info"), Vector2(x, y + 256), w, E.T_CORPO, E.RUIM if erro != "" else E.APAGADO, 4, 1.42, HORIZONTAL_ALIGNMENT_CENTER)
		C.botao(g, botao_rect(0), TX.t("loja.gold.cancelar"), mp, "comum", fase != "gerando", E.T_DESTAQUE)
		C.botao(g, botao_rect(1), TX.t("loja.pagamento.gerando" if fase == "gerando" else "loja.pagamento.continuar"), mp, "principal", maior and fase == "confirmar", E.T_DESTAQUE)
		return
	C.icone(g, "gold", Vector2(PAINEL.get_center().x, y + 84), 46.0, E.OURO)
	C.texto(g, "%s · %s" % [TX.t("loja.gold.saldo", [D.milhar(int(_cobranca["gold"]))]), D.reais(int(_cobranca["centavos"]))], Vector2(x, y + 136), E.T_DESTAQUE, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, w)
	C.paragrafo(g, TX.t("loja.pagamento.como"), Vector2(x, y + 170), w, E.T_CORPO, E.TEXTO, 5, 1.42, HORIZONTAL_ALIGNMENT_CENTER)
	C.texto(g, TX.t("loja.pagamento.esperando"), Vector2(x, y + 300), E.T_CORPO, E.INFO, HORIZONTAL_ALIGNMENT_CENTER, w)
	C.botao(g, botao_rect(0), TX.t("loja.pagamento.fechar"), mp, "comum", true, E.T_DESTAQUE)
	C.botao(g, botao_rect(1), TX.t("loja.pagamento.abrir_de_novo"), mp, "principal", true, E.T_DESTAQUE)
	var agora := Time.get_ticks_msec() / 1000.0
	if agora >= _proxima:
		_proxima = agora + ESPIAR_S
		_conferir(g)


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	if fase == "gerando":
		return
	if fase == "pagar":
		if botao_rect(1).has_point(mp):
			_navegador.call(str(_cobranca["link"]))
			g.sfx.play("click")
		elif botao_rect(0).has_point(mp):      # fechar não cancela: se pagar depois, o Gold chega do mesmo jeito
			fechar()
			g.sfx.play("click")
		return
	if marcar_rect().has_point(mp):
		maior = not maior
		g.sfx.play("click")
	elif botao_rect(1).has_point(mp) and maior:
		gerar(g)
	elif botao_rect(0).has_point(mp) or not PAINEL.has_point(mp):
		fechar()
		g.sfx.play("click")


static func wheel(_g, _d: int) -> void:
	pass


static func gerar(g) -> void:
	fase = "gerando"
	erro = ""
	_saldo_antes = GOLD.saldo
	var p := pacote
	var r: Dictionary = await PAGAMENTO.pedir(g, str(p["id"]), maior)
	if pacote != p:
		return
	if not r["ok"]:
		fase = "confirmar"
		erro = str(r["motivo"])
		return
	_cobranca = r
	_navegador.call(str(r["link"]))
	_proxima = Time.get_ticks_msec() / 1000.0 + ESPIAR_S
	fase = "pagar"
	g.queue_redraw()


static func _conferir(g) -> void:
	await GOLD.carregar(g)
	if aberto() and fase == "pagar" and GOLD.saldo >= _saldo_antes + int(_cobranca["gold"]):
		fechar()
		g.UIH.toast(g, C.UI.IDIOMA.t(TX.t("loja.pagamento.chegou", [D.milhar(int(_cobranca["gold"]))])), true)
