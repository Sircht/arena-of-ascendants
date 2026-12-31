extends RefCounted
# PEÇAS DO HUB: painel, botão, abas, barra, campo, cartão, rolagem e estados vazio/carregando.
# Toda aba usa só estas peças; cores, letras e espaços vêm de interface/hub/estilo.gd.

const UI := preload("res://interface/ui.gd")
const E := preload("res://interface/hub/estilo.gd")
const DIR_ICONES := "res://assets/interface/hub/icones/"
const RETICENCIAS := "…"

static var _icones := {}
static var _cortes := {}      # texto já encurtado para caber
static var _paragrafos := {}  # texto já quebrado em linhas


# ---------------------------------------------------------------- texto
# escreve na linha de base "pos". Com largura, encurta com reticências em vez de vazar.
static func texto(g, s: String, pos: Vector2, tam: int, cor: Color, alinha := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0, fonte: Font = null, sombra := true) -> void:
	var f := fonte if fonte != null else E.corpo()
	s = caber(f, UI.IDIOMA.t(s), tam, larg)
	if sombra:
		g.draw_string(f, pos + Vector2(0, 1), s, alinha, larg, tam, Color(0, 0, 0, 0.65 * cor.a))
	g.draw_string(f, pos, s, alinha, larg, tam, cor)


static func nobre(g, s: String, pos: Vector2, tam: int, cor := E.MARFIM, alinha := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0) -> void:
	texto(g, s, pos, tam, cor, alinha, larg, E.nobre())


static func largura_texto(s: String, tam: int, fonte: Font = null) -> float:
	var f := fonte if fonte != null else E.corpo()
	return f.get_string_size(UI.IDIOMA.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


static func caber(f: Font, s: String, tam: int, larg: float) -> String:
	if larg <= 0.0 or f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= larg:
		return s
	var chave := "%d|%d|%d|%s" % [f.get_instance_id(), tam, int(larg), s]
	if not _cortes.has(chave):
		if _cortes.size() > 800:
			_cortes.clear()
		var c := s
		while c.length() > 1 and f.get_string_size(c + RETICENCIAS, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
			c = c.left(-1)
		_cortes[chave] = c.strip_edges() + RETICENCIAS
	return _cortes[chave]


# maior letra (até "tam") em que o texto cabe inteiro na largura
static func tam_que_cabe(s: String, tam: int, larg: float, fonte: Font, minimo := 14) -> int:
	while tam > minimo and largura_texto(s, tam, fonte) > larg:
		tam -= 1
	return tam


static func linhas(s: String, larg: float, tam: int, maximo := 0) -> Array:
	s = UI.IDIOMA.t(s)
	var chave := "%d|%d|%d|%s" % [tam, int(larg), maximo, s]
	if _paragrafos.has(chave):
		return _paragrafos[chave]
	var f := E.corpo()
	var out: Array = []
	for bloco in s.split("\n"):
		var linha := ""
		for palavra in bloco.split(" ", false):
			var tenta: String = palavra if linha == "" else linha + " " + palavra
			if linha != "" and f.get_string_size(tenta, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg:
				out.append(linha)
				linha = palavra
			else:
				linha = tenta
		out.append(linha)
	if maximo > 0 and out.size() > maximo:
		var resto: String = out[maximo - 1] + " " + str(out[maximo])
		out = out.slice(0, maximo)
		out[maximo - 1] = caber(f, resto + " " + "M".repeat(200), tam, larg) if f.get_string_size(resto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > larg else resto + RETICENCIAS
	if _paragrafos.size() > 800:
		_paragrafos.clear()
	_paragrafos[chave] = out
	return out


# parágrafo com quebra de linha. "pos" é o canto de cima. Devolve a altura usada.
static func paragrafo(g, s: String, pos: Vector2, larg: float, tam := E.T_CORPO, cor := E.TEXTO, maximo := 0, entrelinha := 1.42, alinha := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var f := E.corpo()
	var passo := roundf(tam * entrelinha)
	var y := pos.y + tam
	for l in linhas(s, larg, tam, maximo):
		g.draw_string(f, Vector2(pos.x, y + 1), l, alinha, larg, tam, Color(0, 0, 0, 0.6 * cor.a))
		g.draw_string(f, Vector2(pos.x, y), l, alinha, larg, tam, cor)
		y += passo
	return y - tam - pos.y


# ---------------------------------------------------------------- formas
static func chanfrado(r: Rect2, c := E.CHANFRO) -> PackedVector2Array:
	c = minf(c, minf(r.size.x, r.size.y) * 0.5)
	return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
		Vector2(r.end.x, r.end.y - c), r.end - Vector2(c, 0), Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c), r.position + Vector2(0, c)])


static func placa(g, r: Rect2, cima: Color, baixo: Color, borda := Color.TRANSPARENT, c := E.CHANFRO, esp := 1.0) -> void:
	var pts := chanfrado(r, c)
	var k := c / maxf(1.0, r.size.y)
	var a := cima.lerp(baixo, k)
	var b := baixo.lerp(cima, k)
	g.draw_polygon(pts, PackedColorArray([cima, cima, a, b, baixo, baixo, b, a]))
	if borda.a > 0.0:
		g.draw_polyline(pts + PackedVector2Array([pts[0]]), borda, esp, true)


static func losango(g, c: Vector2, raio: float, cor: Color) -> void:
	g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -raio), c + Vector2(raio, 0), c + Vector2(0, raio), c + Vector2(-raio, 0)]), cor)


static func icone(g, nome: String, centro: Vector2, tam: float, cor := E.OURO) -> void:
	if not _icones.has(nome):
		var p := DIR_ICONES + nome + ".svg"
		_icones[nome] = load(p) if ResourceLoader.exists(p) else null
	var tex: Texture2D = _icones[nome]
	if tex != null:
		g.draw_texture_rect(tex, Rect2(centro - Vector2(tam, tam) * 0.5, Vector2(tam, tam)), false, cor)


# ---------------------------------------------------------------- painel e títulos
# janela = true: fundo fechado, para o que está atrás não aparecer
static func painel(g, r: Rect2, janela := false) -> void:
	placa(g, Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.30), Color(0, 0, 0, 0.38))
	placa(g, r, Color(E.PAINEL_TOPO, 1.0) if janela else E.PAINEL_TOPO, Color(E.PAINEL_BASE, 1.0) if janela else E.PAINEL_BASE, E.LINHA)
	var dentro := chanfrado(r.grow(-4.0), E.CHANFRO)
	g.draw_polyline(dentro + PackedVector2Array([dentro[0]]), E.LINHA_FRACA, 1.0, true)
	# cantoneiras: o mesmo canto em todos os painéis do hub
	for i in range(4):
		var c: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][i]
		var s: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][i]
		var o := c - s * 2.0
		g.draw_polyline(PackedVector2Array([o + s * Vector2(0, 17), o + s * Vector2(0, 7), o + s * Vector2(7, 0), o + s * Vector2(17, 0)]), E.OURO, 1.6, true)
		losango(g, c + s * 5.0, 2.4, E.OURO)


static func divisor(g, x0: float, x1: float, y: float, gema := false) -> void:
	g.draw_line(Vector2(x0, y), Vector2(x1, y), E.LINHA_FRACA, 1.0)
	if gema:
		losango(g, Vector2((x0 + x1) * 0.5, y), 3.0, E.OURO)


# título centralizado com fio dos dois lados
static func secao(g, s: String, r: Rect2, y: float, tam := E.T_DESTAQUE) -> void:
	var lw := largura_texto(s, tam, E.nobre())
	var cx := r.get_center().x
	nobre(g, s, Vector2(r.position.x, y), tam, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var yy := y - tam * 0.34
	for d in [-1.0, 1.0]:
		var perto: float = cx + d * (lw * 0.5 + 10.0)
		var longe: float = r.position.x + E.RESPIRO if d < 0.0 else r.end.x - E.RESPIRO
		if (longe - perto) * d > 12.0:
			g.draw_line(Vector2(perto + d * 5.0, yy), Vector2(longe, yy), E.LINHA_FRACA, 1.0)
			losango(g, Vector2(perto, yy), 2.2, E.OURO)


# ---------------------------------------------------------------- botões
static func _apertado(sobre: bool) -> bool:
	return sobre and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


# tipo: "principal" (ouro), "prata" (preço em Prata), "comum" (azul com fio de ouro) ou "em_uso" (azul aceso)
static func botao(g, r: Rect2, s: String, mp: Vector2, tipo := "comum", ativo := true, tam := 0, ico := "") -> void:
	var sobre := ativo and r.has_point(mp)
	UI.hov(g, r, sobre)
	if tam == 0:
		tam = E.T_CORPO if r.size.y < 34.0 else E.T_SECAO
	var rr := Rect2(r.position + Vector2(0, 1), r.size) if _apertado(sobre) else r
	var tinta := E.MARFIM
	var fonte := E.corpo()
	if not ativo:
		placa(g, rr, Color(0.07, 0.09, 0.15, 0.80), Color(0.04, 0.05, 0.10, 0.85), Color(0.45, 0.48, 0.58, 0.45))
		tinta = Color(0.60, 0.64, 0.74, 0.85)
	elif tipo in ["principal", "prata"]:
		var claro := E.OURO_CLARO if tipo == "principal" else E.PRATA_CLARO
		var meio := E.OURO if tipo == "principal" else E.PRATA
		var fundo := E.OURO_FUNDO if tipo == "principal" else E.PRATA_FUNDO
		if sobre:
			for k in range(3):
				var b := chanfrado(rr.grow(2.0 + k * 2.0), E.CHANFRO + 2.0 + k)
				g.draw_polyline(b + PackedVector2Array([b[0]]), Color(claro, 0.30 - k * 0.09), 2.0, true)
		placa(g, rr, claro if sobre else meio.lightened(0.12), fundo.lightened(0.12) if sobre else fundo, claro, E.CHANFRO, 1.4)
		var luz := chanfrado(rr.grow(-3.0))
		g.draw_polyline(luz + PackedVector2Array([luz[0]]), Color(1, 0.95, 0.75, 0.40), 1.0, true)
		tinta = E.TINTA
		fonte = E.forte()
	elif tipo == "em_uso":
		placa(g, rr, E.AZUL_TOPO, E.AZUL_BASE, E.OURO_CLARO if sobre else E.OURO, E.CHANFRO, 1.4)
	else:
		placa(g, rr, E.CAMPO_HOVER if sobre else Color(0.030, 0.080, 0.205, 0.95), Color(0.018, 0.045, 0.130, 0.95), E.OURO_CLARO if sobre else E.LINHA)
		tinta = E.OURO_CLARO if sobre else E.MARFIM
	var tw := largura_texto(s, tam, fonte)
	var ix := 0.0
	if ico != "":
		ix = tam + 7.0
		icone(g, ico, Vector2(rr.get_center().x - minf(tw, rr.size.x - 16.0 - ix) * 0.5 - ix * 0.5 + tam * 0.1, rr.get_center().y), tam + 3.0, tinta)
	texto(g, s, Vector2(rr.position.x + 6.0 + ix, rr.get_center().y + tam * 0.36), tam, tinta, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x - 12.0 - ix, fonte, tinta != E.TINTA)


# botão redondo só com ícone (setas, fechar, correio, engrenagem)
static func botao_icone(g, r: Rect2, ico: String, mp: Vector2, ativo := true) -> void:
	var sobre := ativo and r.has_point(mp)
	UI.hov(g, r, sobre)
	var c := r.get_center()
	var raio := minf(r.size.x, r.size.y) * 0.5
	g.draw_circle(c, raio, E.CAMPO_HOVER if sobre else E.CAMPO, true, -1.0, true)
	g.draw_circle(c, raio - 0.5, E.OURO_CLARO if sobre else (E.LINHA if ativo else E.LINHA_FRACA), false, 1.2, true)
	icone(g, ico, c, raio * 1.12, E.OURO_CLARO if sobre else (E.OURO if ativo else Color(E.APAGADO, 0.4)))


# texto clicável, para ações de apoio
static func link(g, r: Rect2, s: String, mp: Vector2, tam := E.T_CORPO, alinha := HORIZONTAL_ALIGNMENT_RIGHT) -> void:
	var sobre := r.has_point(mp)
	UI.hov(g, r, sobre)
	var cor := E.OURO_CLARO if sobre else E.OURO
	var y := r.get_center().y + tam * 0.36
	texto(g, s, Vector2(r.position.x, y), tam, cor, alinha, r.size.x - 12.0)
	icone(g, "direita", Vector2(r.end.x - 4.0, r.get_center().y + 0.5), 9.0, cor)


# ---------------------------------------------------------------- escolhas
static func segmento_rect(r: Rect2, i: int, n: int) -> Rect2:
	var w := r.size.x / n
	return Rect2(r.position.x + i * w, r.position.y, w, r.size.y)


# faixa com opções lado a lado; a escolhida fica dourada
static func segmentos(g, r: Rect2, nomes: Array, sel: int, mp: Vector2, tam := E.T_CORPO) -> void:
	placa(g, r, E.CAMPO, E.CAMPO, E.LINHA)
	for i in range(nomes.size()):
		var s := segmento_rect(r, i, nomes.size())
		var sobre := s.has_point(mp)
		UI.hov(g, s, sobre)
		if i == sel:
			placa(g, s.grow(-2.0), E.OURO.lightened(0.10), E.OURO_FUNDO, E.OURO_CLARO, 5.0)
		elif sobre:
			placa(g, s.grow(-2.0), E.CAMPO_HOVER, E.CAMPO_HOVER, Color.TRANSPARENT, 5.0)
		elif i > 0 and i - 1 != sel:
			g.draw_line(Vector2(s.position.x, s.position.y + 7), Vector2(s.position.x, s.end.y - 7), E.LINHA_FRACA, 1.0)
		texto(g, nomes[i], Vector2(s.position.x + 3, s.get_center().y + tam * 0.36), tam, E.TINTA if i == sel else (E.OURO_CLARO if sobre else E.TEXTO), HORIZONTAL_ALIGNMENT_CENTER, s.size.x - 6.0, null, i != sel)


static func segmento_em(r: Rect2, n: int, mp: Vector2) -> int:
	for i in range(n):
		if segmento_rect(r, i, n).has_point(mp):
			return i
	return -1


# subabas da Coleção, Loja e Perfil: ícone, nome e sublinhado. opcoes = [[id, nome, icone], ...]
static func subaba_rect(i: int, opcoes: Array) -> Rect2:
	var x := E.esq()
	for k in range(i):
		x += _subaba_larg(opcoes[k])
	return Rect2(x, E.TOPO - 2.0, _subaba_larg(opcoes[i]), 28.0)


static func _subaba_larg(o: Array) -> float:
	return largura_texto(o[1], E.T_CORPO) + 46.0


static func subabas(g, opcoes: Array, sel: String, mp: Vector2) -> void:
	for i in range(opcoes.size()):
		var r := subaba_rect(i, opcoes)
		var on: bool = opcoes[i][0] == sel
		var sobre := r.has_point(mp)
		UI.hov(g, r, sobre)
		if on:
			g.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([Color(E.AZUL_TOPO, 0.0), Color(E.AZUL_TOPO, 0.0), Color(E.AZUL_TOPO, 0.35), Color(E.AZUL_TOPO, 0.35)]))
		var cor := E.MARFIM if on else (E.OURO_CLARO if sobre else E.APAGADO)
		icone(g, opcoes[i][2], Vector2(r.position.x + 19, r.get_center().y), 15.0, E.OURO if on else cor)
		texto(g, opcoes[i][1], Vector2(r.position.x + 32, r.get_center().y + 4.5), E.T_CORPO, cor)
		_sublinhado(g, r, on, sobre)
	g.draw_line(Vector2(E.esq(), E.TOPO + 26.0), Vector2(E.dir(), E.TOPO + 26.0), E.LINHA_FRACA, 1.0)


static func subaba_em(opcoes: Array, mp: Vector2) -> String:
	for i in range(opcoes.size()):
		if subaba_rect(i, opcoes).has_point(mp):
			return opcoes[i][0]
	return ""


static func _sublinhado(g, r: Rect2, on: bool, sobre: bool) -> void:
	if on:
		g.draw_rect(Rect2(r.position.x + 6, r.end.y - 2.0, r.size.x - 12, 2.0), E.OURO)
		losango(g, Vector2(r.get_center().x, r.end.y - 1.0), 3.4, E.OURO_CLARO)
	elif sobre:
		g.draw_rect(Rect2(r.position.x + 12, r.end.y - 1.5, r.size.x - 24, 1.5), Color(E.OURO_CLARO, 0.5))


# liga/desliga: bolinha à direita e dourado = ligado
static func interruptor(g, r: Rect2, ligado: bool, sobre: bool) -> void:
	UI.hov(g, r, sobre)
	var borda := E.OURO_CLARO if sobre else (E.OURO if ligado else E.LINHA)
	placa(g, r, E.OURO_FUNDO if ligado else E.CAMPO, E.OURO_FUNDO.darkened(0.25) if ligado else E.CAMPO, borda, 6.0)
	losango(g, Vector2(r.end.x - 12.0 if ligado else r.position.x + 12.0, r.get_center().y), 7.0, E.MARFIM if ligado else E.APAGADO)


# controle deslizante: r é o trilho. O número ao lado é de quem desenha a linha.
static func deslizante(g, r: Rect2, frac: float, preso: bool, mp: Vector2) -> void:
	var ponta := Vector2(r.position.x + r.size.x * frac, r.get_center().y)
	var ativo := preso or r.grow(9.0).has_point(mp)
	barra(g, r, frac)
	losango(g, ponta, 8.5 if ativo else 7.0, E.OURO_CLARO if ativo else E.OURO)
	losango(g, ponta, 3.0, E.MARFIM if ativo else E.NOITE)


# etiqueta pequena (não clica): função do herói, estado da missão, raridade
static func etiqueta(g, r: Rect2, s: String, cor: Color, tam := E.T_LEGENDA) -> void:
	placa(g, r, Color(cor, 0.16), Color(cor, 0.08), Color(cor, 0.60), 5.0)
	texto(g, s, Vector2(r.position.x + 4, r.get_center().y + tam * 0.36), tam, cor.lightened(0.15), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8)


# ---------------------------------------------------------------- medidas
static func barra(g, r: Rect2, frac: float, cor := E.OURO) -> void:
	g.draw_rect(r, E.CAMPO)
	frac = clampf(frac, 0.0, 1.0)
	if frac > 0.0:
		var c := Rect2(r.position, Vector2(maxf(2.0, r.size.x * frac), r.size.y))
		g.draw_rect(c, cor)
		g.draw_rect(Rect2(c.position, Vector2(c.size.x, r.size.y * 0.4)), Color(1, 1, 1, 0.28))
	g.draw_rect(r, E.LINHA_FRACA, false, 1.0)


# barra de rolagem: mesma aparência e mesmo passo (uma fileira) em todas as listas
static func rolagem(g, trilho: Rect2, pos: int, maximo: int, visiveis: int) -> void:
	if maximo <= 0:
		return
	g.draw_rect(trilho, E.CAMPO)
	var h := maxf(24.0, trilho.size.y * float(visiveis) / float(visiveis + maximo))
	var y := trilho.position.y + (trilho.size.y - h) * float(pos) / float(maximo)
	g.draw_rect(Rect2(trilho.position.x, y, trilho.size.x, h), E.OURO)


static func rolar(pos: int, d: int, maximo: int) -> int:
	return clampi(pos + d, 0, maxi(0, maximo))


static func linhas_ate(total: int, colunas: int, visiveis: int) -> int:
	return maxi(0, ceili(float(total) / float(colunas)) - visiveis)


# contador vermelho de novidade
static func aviso_novo(g, c: Vector2, n: int) -> void:
	g.draw_circle(c, 6.5, E.NOITE, true, -1.0, true)
	g.draw_circle(c, 5.5, Color("e2443c"), true, -1.0, true)
	texto(g, str(mini(n, 9)), c + Vector2(-6, 3.4), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 12.0, null, false)


# ---------------------------------------------------------------- campo de texto
# o LineEdit de verdade fica por cima (interface/hub/campos.gd); aqui só a moldura
static func campo(g, r: Rect2, foco: bool, ico := "busca") -> void:
	placa(g, r, E.CAMPO, E.CAMPO, E.OURO_CLARO if foco else E.LINHA, 5.0, 1.4 if foco else 1.0)
	icone(g, ico, Vector2(r.position.x + 15, r.get_center().y), 13.0, E.OURO_CLARO if foco else E.OURO)


# ---------------------------------------------------------------- linha de lista e cartões
static func linha(g, r: Rect2, mp: Vector2, sel := false, clica := true) -> void:
	var sobre := clica and r.has_point(mp)
	if clica:
		UI.hov(g, r, sobre)
	var f := E.CAMPO_HOVER if sel or sobre else E.CAMPO
	placa(g, r, f, f, E.OURO if sel else (E.LINHA if sobre else E.LINHA_FRACA), 5.0, 1.4 if sel else 1.0)


# cartão com arte. o = {tex, nome, sub, cor, rotulo, sel, check, bloqueado, contido, carregando, icone}
static func cartao(g, r: Rect2, o: Dictionary, mp: Vector2) -> void:
	var sobre := r.has_point(mp)
	UI.hov(g, r, sobre)
	var sel: bool = o.get("sel", false)
	var preso: bool = o.get("bloqueado", false)
	var cor: Color = o.get("cor", E.OURO)
	g.draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.35))
	g.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([cor.darkened(0.72), cor.darkened(0.72), E.NOITE, E.NOITE]))
	var tex: Texture2D = o.get("tex")
	if tex != null:
		var mod := Color(0.50, 0.54, 0.66) if preso and not sobre else (Color(1.10, 1.10, 1.10) if sobre else Color.WHITE)
		var ar := r.grow(-1.0)
		if o.get("contido", false):
			var esc := minf(ar.size.x * 0.8 / tex.get_width(), ar.size.y * 0.62 / tex.get_height())
			var t := tex.get_size() * esc
			ar = Rect2(r.get_center() - t * 0.5 - Vector2(0, r.size.y * 0.08), t)
		g.draw_texture_rect(tex, ar, false, mod)
	elif o.get("carregando", false):
		carregando(g, r)
	elif o.has("icone"):
		icone(g, o["icone"], r.get_center() - Vector2(0, 8), r.size.y * 0.42, cor)
	var alto := minf(74.0, r.size.y * 0.42)
	var base := Rect2(r.position.x, r.end.y - alto, r.size.x, alto)
	g.draw_polygon(PackedVector2Array([base.position, Vector2(base.end.x, base.position.y), base.end, Vector2(base.position.x, base.end.y)]),
		PackedColorArray([Color(E.NOITE, 0.0), Color(E.NOITE, 0.0), Color(E.NOITE, 0.96), Color(E.NOITE, 0.96)]))
	if sel or sobre:
		for k in range(3):
			g.draw_rect(r.grow(1.5 + k * 1.5), Color(E.OURO_CLARO, (0.34 if sel else 0.18) - k * 0.09), false, 1.5)
	g.draw_rect(r, E.OURO_CLARO if sel else (E.OURO if sobre else E.LINHA), false, 1.8 if sel else 1.0)
	g.draw_rect(r.grow(-3.0), E.LINHA_FRACA, false, 1.0)
	var tam := int(o.get("tam", E.T_SECAO))
	var sub := str(o.get("sub", ""))
	var y := r.end.y - (30.0 if sub != "" else 14.0)
	nobre(g, str(o.get("nome", "")), Vector2(r.position.x + 6, y), tam, Color(E.MARFIM, 0.75) if preso and not sobre else E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12)
	if sub != "":
		texto(g, sub, Vector2(r.position.x + 6, y + 15), E.T_LEGENDA + 1, cor.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12)
	if o.has("rotulo"):
		losango(g, Vector2(r.get_center().x, r.end.y), 7.0, E.NOITE)
		losango(g, Vector2(r.get_center().x, r.end.y), 5.5, o.get("cor_losango", cor))
		losango(g, Vector2(r.get_center().x, r.end.y - 1.2), 2.2, Color(1, 1, 1, 0.7))
		texto(g, str(o["rotulo"]), Vector2(r.position.x, r.end.y + 19), E.T_LEGENDA, cor.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if preso:
		selo(g, r.position + Vector2(r.size.x - 15, 15), "cadeado", E.APAGADO)
	elif o.get("check", sel):
		selo(g, r.position + Vector2(r.size.x - 15, 15), "check", E.OURO_CLARO)


static func selo(g, c: Vector2, ico: String, cor: Color) -> void:
	g.draw_circle(c, 10.0, Color(E.NOITE, 0.88), true, -1.0, true)
	g.draw_circle(c, 9.5, Color(cor, 0.7), false, 1.0, true)
	icone(g, ico, c, 11.0, cor)


# ---------------------------------------------------------------- estados
static func carregando(g, r: Rect2) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in range(3):
		var a := 0.25 + 0.75 * maxf(0.0, sin(t * 4.0 - i * 0.7))
		losango(g, r.get_center() + Vector2((i - 1) * 14.0, 0), 4.0, Color(E.OURO, a))


# nada para mostrar: diz o porquê e, se houver, o que fazer (botão desenhado por quem chama)
static func vazio(g, r: Rect2, ico: String, tit: String, desc: String = "") -> void:
	var c := r.get_center()
	g.draw_circle(c - Vector2(0, 44), 27.0, E.CAMPO, true, -1.0, true)
	g.draw_circle(c - Vector2(0, 44), 27.0, E.LINHA_FRACA, false, 1.2, true)
	icone(g, ico, c - Vector2(0, 44), 26.0, E.LINHA)
	nobre(g, tit, Vector2(r.position.x + 10, c.y + 8), E.T_SECAO, E.MARFIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 20)
	if desc != "":
		var w := minf(r.size.x - 24.0, 380.0)
		paragrafo(g, desc, Vector2(c.x - w * 0.5, c.y + 18), w, E.T_CORPO, E.APAGADO, 4, 1.42, HORIZONTAL_ALIGNMENT_CENTER)


# escurece tudo atrás de uma janela
static func cortina(g, forca := 0.68) -> void:
	g.draw_rect(Rect2(-g.scr_off, g.scr_size).grow(4.0), Color(E.NOITE, forca))


# saldo de uma moeda, encostado em "direita". Devolve onde ele começa, para pôr outro ao lado.
static func saldo(g, direita: float, y: float, s: String, ico := "moeda", cor := E.PRATA) -> float:
	var w := largura_texto(s, E.T_DESTAQUE) + 40.0
	var r := Rect2(direita - w, y, w, 26.0)
	placa(g, r, E.CAMPO, E.CAMPO, E.LINHA)
	icone(g, ico, Vector2(r.position.x + 17, r.get_center().y), 17.0, cor)
	texto(g, s, Vector2(r.position.x + 30, r.get_center().y + 5), E.T_DESTAQUE, cor.lightened(0.35))
	return r.position.x
