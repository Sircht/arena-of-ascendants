extends RefCounted
# ABA MISSÕES (conceito B): missões do dia compactas à esquerda, com o nível da conta separado
# embaixo, e o Passe da Ascensão dominante à direita. Tudo vem da conta e de data/missoes.json e
# data/passe.json; ao abrir a aba os dados são relidos (interface/ui_hub.gd -> set_tab).

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const CORREIO := preload("res://nucleo/correio.gd")

const NOS := 9          # níveis visíveis na trilha do passe


# ---------------------------------------------------------------- áreas clicáveis
static func missoes_rect() -> Rect2:
	return Rect2(E.esq(), 84.0, 316.0, 392.0)

static func nivel_rect() -> Rect2:
	return Rect2(E.esq(), 490.0, 316.0, 94.0)

static func passe_rect() -> Rect2:
	var x := missoes_rect().end.x + E.VAO
	return Rect2(x, 84.0, E.dir() - x, 500.0)

static func conquistas_rect() -> Rect2:
	var r := nivel_rect()
	return Rect2(r.end.x - 122.0, r.position.y + 15.0, 108.0, 28.0)

static func correio_rect() -> Rect2:
	var r := passe_rect()
	return Rect2(r.end.x - 188.0, r.position.y + 20.0, 172.0, 44.0)


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	draw_lista(g, missoes_rect())
	_nivel(g, mp)
	_passe(g, mp)


# lista das missões do dia; a praça da cidade usa a mesma (interface/ui_city.gd)
static func draw_lista(g, r: Rect2) -> void:
	var m := D.missoes(g)
	C.painel(g, r)
	var x := r.position.x + E.RESPIRO + 2.0
	var x1 := r.end.x - E.RESPIRO - 2.0
	C.icone(g, "missoes", Vector2(x + 15, r.position.y + 32), 30.0)
	C.nobre(g, TX.t("missoes.titulo"), Vector2(x + 40, r.position.y + 32), E.T_TITULO)
	C.texto(g, TX.t("missoes.diarias"), Vector2(x + 41, r.position.y + 48), E.T_LEGENDA + 1, E.OURO)
	var cr := Rect2(x1 - 58, r.position.y + 19, 58, 24)
	C.placa(g, cr, E.CAMPO, E.CAMPO, E.LINHA)
	C.texto(g, "%d / %d" % [m["feitas"], m["total"]], Vector2(cr.position.x, cr.get_center().y + 5), E.T_DESTAQUE, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
	C.divisor(g, x, x1, r.position.y + 60)
	C.icone(g, "relogio", Vector2(x + 7, r.position.y + 74), 13.0, E.INFO)
	C.texto(g, D.prazo_missoes(), Vector2(x + 20, r.position.y + 78), E.T_LEGENDA + 1, E.INFO)
	var topo := r.position.y + 88.0
	var pe := r.end.y - 40.0
	if m["lista"].is_empty():
		C.vazio(g, Rect2(r.position.x, topo, r.size.x, pe - topo), "missoes", TX.t("missoes.vazio"), TX.t("missoes.vazio_info"))
	else:
		var n: int = m["lista"].size()
		var h := minf(80.0, (pe - topo - 8.0 * (n - 1)) / n)
		for i in range(n):
			_missao(g, Rect2(x - 4, topo + i * (h + 8.0), x1 - x + 8, h), m["lista"][i])
	C.divisor(g, x, x1, pe + 6)
	C.icone(g, "presente", Vector2(x + 8, pe + 22), 15.0, E.BOM if m["bonus_recebido"] else E.OURO)
	C.texto(g, TX.t("missoes.bonus_recebido") if m["bonus_recebido"] else TX.t("missoes.bonus", [m["bonus"]]), Vector2(x + 24, pe + 26), E.T_LEGENDA + 1, E.BOM if m["bonus_recebido"] else E.TEXTO, HORIZONTAL_ALIGNMENT_LEFT, x1 - x - 26)


static func _missao(g, r: Rect2, m: Dictionary) -> void:
	var feita: bool = m.get("done", false)
	C.linha(g, r, Vector2.INF, false, false)
	var ir := Rect2(r.position + Vector2(9, (r.size.y - 48.0) * 0.5), Vector2(48, 48))
	C.placa(g, ir, E.PAINEL_TOPO, E.NOITE, E.LINHA, 5.0)
	C.icone(g, D.missao_icone(m), ir.get_center(), 27.0, E.BOM if feita else E.OURO)
	var x := ir.end.x + 11.0
	var x1 := r.end.x - 11.0
	var meta := maxi(1, int(m.get("meta", 1)))
	var prog := mini(meta, int(m.get("prog", 0)))
	C.texto(g, "+%d XP" % int(m.get("xp", 0)), Vector2(x, r.position.y + 21), E.T_CORPO, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_RIGHT, x1 - x)
	C.paragrafo(g, D.missao_texto(g, m), Vector2(x, r.position.y + 9), x1 - x - 58.0, E.T_CORPO, E.MARFIM, 2, 1.25)
	var by := r.end.y - 14.0
	C.texto(g, "%d / %d" % [prog, meta], Vector2(x, by - 5), E.T_LEGENDA + 1, E.OURO)
	C.barra(g, Rect2(x, by, x1 - x - 90.0, 5), float(prog) / meta, E.BOM if feita else E.OURO)
	C.etiqueta(g, Rect2(x1 - 80, by - 10, 80, 18), TX.t("missoes.concluida" if feita else "missoes.em_progresso"), E.BOM if feita else E.APAGADO)


static func _nivel(g, mp: Vector2) -> void:
	var r := nivel_rect()
	var nv := D.nivel_conta(g)
	C.painel(g, r)
	var x := r.position.x + E.RESPIRO + 2.0
	C.texto(g, TX.t("missoes.nivel_conta"), Vector2(x, r.position.y + 26), E.T_CORPO, E.APAGADO)
	C.nobre(g, TX.t("passe.nivel", [nv["nivel"]]), Vector2(x, r.position.y + 49), 18, E.OURO_CLARO)
	C.botao(g, conquistas_rect(), TX.t("perfil.conquistas"), mp, "comum", true, 0, "trofeu")
	C.barra(g, Rect2(x, r.position.y + 60, r.size.x - 32, 6), nv["frac"])
	C.texto(g, "%d / %d XP" % [nv["xp"], nv["meta"]], Vector2(x, r.position.y + 81), E.T_LEGENDA + 1, E.APAGADO)


static func _passe(g, mp: Vector2) -> void:
	var r := passe_rect()
	var pa := D.passe(g)
	C.painel(g, r)
	var x := r.position.x + 22.0
	var correio := CORREIO.resgatavel(g)
	var fim := (correio_rect().position.x - 18.0) if correio else r.end.x - 22.0
	C.icone(g, "passe", Vector2(x + 20, r.position.y + 43), 42.0)
	C.nobre(g, TX.t("passe.titulo"), Vector2(x + 50, r.position.y + 50), E.T_TITULO)
	var tx := x + 50.0 + C.largura_texto(TX.t("passe.titulo"), E.T_TITULO, E.nobre()) + 20.0
	# escudo do nível
	var er := Rect2(tx, r.position.y + 17, 46, 52)
	C.placa(g, er, E.PAINEL_TOPO, E.NOITE, E.OURO, 9.0, 1.4)
	C.texto(g, TX.t("passe.nivel_curto"), Vector2(er.position.x, er.position.y + 17), E.T_LEGENDA, E.OURO, HORIZONTAL_ALIGNMENT_CENTER, er.size.x)
	C.nobre(g, str(pa["nivel"]), Vector2(er.position.x, er.position.y + 42), 24, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, er.size.x)
	var bx := er.end.x + 16.0
	C.texto(g, "%d / %d XP" % [pa["xp"], pa["meta"]], Vector2(bx, r.position.y + 32), E.T_CORPO, E.OURO_CLARO)
	C.barra(g, Rect2(bx, r.position.y + 39, fim - bx, 9), pa["frac"])
	C.texto(g, TX.t("passe.faltam", [int(pa["meta"]) - int(pa["xp"]), int(pa["nivel"]) + 1]), Vector2(bx, r.position.y + 64), E.T_LEGENDA + 1, E.INFO, HORIZONTAL_ALIGNMENT_LEFT, fim - bx)
	if correio:
		var cr := correio_rect()
		var sobre := cr.has_point(mp)
		C.linha(g, cr, mp, sobre)
		C.icone(g, "correio", Vector2(cr.position.x + 24, cr.get_center().y), 24.0)
		C.texto(g, TX.t("correio.titulo"), Vector2(cr.position.x + 44, cr.position.y + 19), E.T_CORPO, E.MARFIM)
		C.texto(g, TX.t("correio.disponivel"), Vector2(cr.position.x + 44, cr.position.y + 34), E.T_LEGENDA + 1, E.OURO, HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 52)
		C.aviso_novo(g, Vector2(cr.end.x - 4, cr.position.y + 4), 1)
	C.divisor(g, x, r.end.x - 22.0, r.position.y + 84)
	_trilha(g, Rect2(x, r.position.y + 96, r.size.x - 44, 200), int(pa["nivel"]))
	# recompensas: só o que estiver cadastrado em data/passe.json
	var rr := Rect2(x, r.position.y + 292, r.size.x - 44, 148)
	if (pa["recompensas"] as Array).is_empty():
		C.vazio(g, rr, "presente", TX.t("passe.sem_recompensas"), TX.t("passe.sem_recompensas_info"))
	C.divisor(g, x, r.end.x - 22.0, r.end.y - 40)
	var lx := x + 6.0
	for l in [["check", "passe.alcancado", E.OURO], ["passe", "passe.atual", E.OURO_CLARO], ["cadeado", "passe.bloqueado", E.APAGADO]]:
		C.icone(g, l[0], Vector2(lx + 7, r.end.y - 20), 14.0, l[2])
		C.texto(g, TX.t(l[1]), Vector2(lx + 21, r.end.y - 16), E.T_LEGENDA + 1, E.APAGADO)
		lx += C.largura_texto(TX.t(l[1]), E.T_LEGENDA + 1) + 50.0


# trilha de níveis: já alcançados, o atual e os próximos
static func _trilha(g, r: Rect2, nivel: int) -> void:
	var primeiro := maxi(1, nivel - 4)
	var pts: Array = []
	for i in range(NOS):
		var k := float(i) / (NOS - 1)
		pts.append(Vector2(r.position.x + 34 + (r.size.x - 68) * k, r.get_center().y + sin(k * TAU * 0.92 + 0.4) * -22.0))
	for i in range(NOS - 1):
		var feito := primeiro + i < nivel
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		g.draw_line(a, b, E.OURO if feito else E.LINHA_FRACA, 3.0 if feito else 2.0, true)
		C.losango(g, (a + b) * 0.5, 4.0, E.OURO if feito else E.LINHA)
	for i in range(NOS):
		var n := primeiro + i
		var c: Vector2 = pts[i]
		var atual := n == nivel
		var raio := 27.0 if atual else 19.0
		if atual:
			for k in range(4):
				g.draw_circle(c, raio + 4.0 + k * 4.0, Color(E.OURO, 0.13 - k * 0.03), true, -1.0, true)
		g.draw_circle(c, raio, E.OURO if atual else E.NOITE, true, -1.0, true)
		g.draw_circle(c, raio, E.OURO_CLARO if atual else (E.OURO if n < nivel else E.LINHA_FRACA), false, 2.4 if n <= nivel else 1.6, true)
		if atual:
			g.draw_circle(c, raio - 5.0, Color(E.TINTA, 0.45), false, 1.0, true)
			C.texto(g, str(n), Vector2(c.x - 24, c.y + 8), 22, E.TINTA, HORIZONTAL_ALIGNMENT_CENTER, 48.0, E.nobre(), false)
			C.texto(g, TX.t("passe.nivel_atual"), Vector2(c.x - 50, c.y - raio - 14), E.T_LEGENDA + 1, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, 100.0)
		else:
			C.icone(g, "check" if n < nivel else "cadeado", c, 17.0 if n < nivel else 14.0, E.OURO if n < nivel else Color(E.APAGADO, 0.7))
			C.texto(g, str(n), Vector2(c.x - 20, c.y + raio + 16), E.T_CORPO, E.OURO if n < nivel else E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, 40.0)


# ---------------------------------------------------------------- clique
static func click(g, mp: Vector2) -> void:
	if conquistas_rect().has_point(mp):
		g.UIH.set_tab(g, "conquistas")
		g.sfx.play("click")
	elif CORREIO.resgatavel(g) and correio_rect().has_point(mp):
		g.UIH.CORREIO.abrir(g)
