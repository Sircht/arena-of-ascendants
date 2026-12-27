extends RefCounted
# ABA JOGAR (conceito 2): herói grande à esquerda, painel JOGAR à direita e, no rodapé,
# missões, passe, dojo e amigos em áreas próprias. Sem seletor de mapa.

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const PALCO := preload("res://interface/hub/palco.gd")
const RUNAS := preload("res://nucleo/modo_runas.gd")
const ASC_BOTS := preload("res://nucleo/ascensao_bots.gd")

const RODAPE_Y := 532.0
const MODOS := ["ffa", "runas"]     # rótulos em data/modos_menu.json
static var modo_escolhido := "ffa"  # g.mode muda no Dojo e na sala; a escolha do painel fica aqui


# ---------------------------------------------------------------- áreas clicáveis
static func painel_rect() -> Rect2:
	return Rect2(E.dir() - 240.0, 128.0, 240.0, 350.0)

static func _linha(y: float, h: float) -> Rect2:
	var p := painel_rect()
	return Rect2(p.position.x + E.RESPIRO, p.position.y + y, p.size.x - E.RESPIRO * 2.0, h)

static func modo_rect(i := 0) -> Rect2:
	return _linha(38 + i * 28, 25)

static func formato_rect(i: int) -> Rect2:
	return C.segmento_rect(_linha(108, 28), i, 2)

static func dificuldade_rect(i: int) -> Rect2:
	return C.segmento_rect(_linha(146, 28), i, 3)

static func jogar_rect() -> Rect2:
	return _linha(188, 52)

static func sala_rect(i: int) -> Rect2:
	var r := _linha(292, 38)
	return Rect2(r.position.x + i * (r.size.x + 10.0) * 0.5, r.position.y, (r.size.x - 10.0) * 0.5, r.size.y)

# rodapé: missões, passe, dojo, amigos e guild
static func rodape_rect(i: int) -> Rect2:
	var partes := [0.193, 0.257, 0.205, 0.21, 0.135]
	var x := E.esq()
	for k in range(i):
		x += E.largura() * partes[k]
	return Rect2(x, RODAPE_Y + 6.0, E.largura() * partes[i], 56.0)

static func treinar_rect() -> Rect2:
	var r := rodape_rect(2)
	return Rect2(r.end.x - 88.0, r.position.y + 14.0, 74.0, 28.0)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	_heroi(g)
	_painel(g, mp)
	_rodape(g, mp)


static func _heroi(g) -> void:
	var cls := D.heroi_favorito(g)
	var cx := E.esq() + E.largura() * 0.40
	PALCO.heroi(g, cls, Vector2(cx, 500.0), 404.0, 122.0, RODAPE_Y, g.hub_anim)
	var d: Dictionary = g.BAL.get(cls, {})
	var x := E.esq() + 12.0
	var nome := str(d.get("heroi", cls)).to_upper()
	var larg := cx - 118.0 - x
	var tam := C.tam_que_cabe(nome, E.T_NOME - 6, larg, E.nobre(), 22)
	C.nobre(g, nome, Vector2(x, 398), tam)
	C.texto(g, str(d.get("titulo", "")), Vector2(x, 420), E.T_DESTAQUE, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, larg + 20.0)
	C.divisor(g, x, x + minf(larg, 150.0), 436, true)


static func _painel(g, mp: Vector2) -> void:
	var p := painel_rect()
	C.painel(g, p)
	C.secao(g, TX.t("jogar.titulo"), p, p.position.y + 28, E.T_SECAO)
	for i in range(MODOS.size()):
		var mr := modo_rect(i)
		var on: bool = modo_escolhido == MODOS[i]
		var sobre := mr.has_point(mp)
		C.UI.hov(g, mr, sobre)
		if on:
			C.placa(g, mr, Color(E.OURO, 0.24), Color(E.OURO_FUNDO, 0.12), E.OURO)
		else:
			g.draw_rect(mr, Color(E.CAMPO_HOVER, 0.6 if sobre else 0.25))
			g.draw_rect(mr, E.LINHA_FRACA, false, 1.0)
		C.nobre(g, str(D.json("modos_menu.json").get("rotulos", {}).get(MODOS[i], "")), Vector2(mr.position.x, mr.position.y + 18), 15, E.OURO_CLARO if on or sobre else E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x)
	var lf := _linha(108, 28)
	if modo_escolhido == "runas":
		# sem solo nem duplas: são sempre dois times de cinco
		C.texto(g, TX.t("jogar.runas_info", [int(RUNAS.n("jogadores_por_time", 5)), int(RUNAS.n("jogadores_por_time", 5))]), Vector2(lf.position.x, lf.position.y + 11), E.T_CORPO, E.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, lf.size.x)
		C.texto(g, TX.t("jogar.runas_regra", [int(RUNAS.n("pontos_iniciais", 150))]), Vector2(lf.position.x, lf.position.y + 26), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, lf.size.x)
	else:
		C.segmentos(g, lf, [TX.t("jogar.solo"), TX.t("jogar.duplas")], 1 if g.ffa_duplas else 0, mp)
	C.segmentos(g, _linha(146, 28), g.DIFF_NAMES, g.diff, mp)
	C.botao(g, jogar_rect(), TX.t("jogar.botao"), mp, "principal", true, 19)
	var yy := p.position.y + 268.0
	C.secao(g, TX.t("jogar.contra_jogadores"), p, yy + 5.0, E.T_CORPO)
	C.botao(g, sala_rect(0), TX.t("jogar.hospedar"), mp, "comum", g.pvp_available)
	C.botao(g, sala_rect(1), TX.t("jogar.entrar"), mp, "comum", g.pvp_available)


static func _rodape(g, mp: Vector2) -> void:
	var tela := Rect2(-g.scr_off, g.scr_size)
	g.draw_rect(Rect2(tela.position.x, RODAPE_Y, tela.size.x, tela.end.y - RODAPE_Y), Color(E.NOITE, 0.80))
	g.draw_line(Vector2(tela.position.x, RODAPE_Y), Vector2(tela.end.x, RODAPE_Y), E.LINHA_FRACA, 1.0)
	var m := D.missoes(g)
	var pa := D.passe(g)
	var icones := ["missoes", "passe", "dojo", "amigos", "guild"]
	for i in range(5):
		var r := rodape_rect(i)
		var clica := i != 2
		var sobre := clica and r.has_point(mp)
		C.UI.hov(g, r, sobre)
		if sobre:
			g.draw_rect(Rect2(r.position.x, RODAPE_Y + 1, r.size.x, tela.end.y - RODAPE_Y), Color(E.CAMPO_HOVER, 0.6))
		if i > 0:
			g.draw_line(Vector2(r.position.x, r.position.y + 6), Vector2(r.position.x, r.end.y - 6), E.LINHA_FRACA, 1.0)
		C.icone(g, icones[i], Vector2(r.position.x + 30, r.get_center().y), 28.0, E.OURO_CLARO if sobre else E.OURO)
		var x := r.position.x + 54.0
		var w := r.end.x - x - 12.0
		C.texto(g, TX.t("jogar.rodape." + icones[i]), Vector2(x, r.position.y + 22), E.T_DESTAQUE, E.MARFIM, HORIZONTAL_ALIGNMENT_LEFT, w)
		match i:
			0:
				C.texto(g, "%d / %d" % [m["feitas"], m["total"]], Vector2(x, r.position.y + 22), E.T_DESTAQUE, E.OURO, HORIZONTAL_ALIGNMENT_RIGHT, w)
				C.texto(g, D.prazo_missoes(), Vector2(x, r.position.y + 40), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w)
			1:
				C.texto(g, "%d / %d XP" % [pa["xp"], pa["meta"]], Vector2(x, r.position.y + 22), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, w)
				C.texto(g, TX.t("passe.nivel", [pa["nivel"]]), Vector2(x, r.position.y + 39), E.T_CORPO, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, 60.0)
				C.barra(g, Rect2(x + 62, r.position.y + 32, w - 62, 6), pa["frac"])
			2:
				C.texto(g, TX.t("jogar.dojo_info"), Vector2(x, r.position.y + 40), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, treinar_rect().position.x - x - 8.0)
				C.botao(g, treinar_rect(), TX.t("jogar.treinar"), mp)
			3:
				C.texto(g, D.resumo_amigos(g), Vector2(x, r.position.y + 40), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0)
				C.icone(g, "direita", Vector2(r.end.x - 14, r.get_center().y), 12.0, E.OURO_CLARO if sobre else E.OURO)
			4:
				C.texto(g, D.resumo_guild(), Vector2(x, r.position.y + 40), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0)
				C.icone(g, "direita", Vector2(r.end.x - 14, r.get_center().y), 12.0, E.OURO_CLARO if sobre else E.OURO)
				if D.convites_guild() > 0:
					C.aviso_novo(g, Vector2(r.position.x + 42, r.get_center().y - 12), D.convites_guild())


# ---------------------------------------------------------------- clique
static func click(g, mp: Vector2) -> void:
	for i in range(MODOS.size()):
		if modo_rect(i).has_point(mp):
			modo_escolhido = MODOS[i]
			_preparar(g)
			g.sfx.play("click")
			return
	for i in range(2):
		if modo_escolhido == "ffa" and formato_rect(i).has_point(mp):
			g.ffa_duplas = i == 1
			_preparar(g)
			g.sfx.play("click")
			return
		if sala_rect(i).has_point(mp) and g.pvp_available:
			g.modo3d = true
			g.UILAN.open(g, i == 0)
			return
	for i in range(3):
		if dificuldade_rect(i).has_point(mp):
			g.diff = i
			g.sfx.play("click")
			return
	if jogar_rect().has_point(mp):
		_preparar(g)
		g.UIH.go_select(g, modo_escolhido)
	elif treinar_rect().has_point(mp):
		g.go_training()
	elif rodape_rect(0).has_point(mp) or rodape_rect(1).has_point(mp):
		g.UIH.set_tab(g, "missoes")
		g.sfx.play("click")
	elif rodape_rect(3).has_point(mp):
		g.UIH.AMIGOS.abrir(g)
	elif rodape_rect(4).has_point(mp):
		g.UIH.GUILD.abrir(g)


# fora da sala personalizada são dois modos, sempre contra bots: Ascensão e Disputa das Runas (data/modos_menu.json)
static func _preparar(g) -> void:
	g.modo3d = true
	g.mode = modo_escolhido
	g.match_vs = "bots"
	ASC_BOTS.aplicar(g)


static func key(g, code: int) -> void:
	match code:
		KEY_R:
			g.UIH.rematch(g)
		KEY_D:
			g.go_training()
