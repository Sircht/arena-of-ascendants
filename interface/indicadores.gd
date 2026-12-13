extends RefCounted
# INDICADORES DE MIRA DAS SKILLS (segurar Q/E/R): desenho procedural, sem PNG.
# Estilo arena moderna: preenchimento translúcido com degradê que acende na direção do golpe,
# contorno fino e nítido, uma "varredura" de luz correndo do herói até a ponta, e anel que
# pulsa no centro das áreas. Tudo em coordenadas da simulação (o chão), então a câmera
# deita as formas no ângulo certo sozinha.
# Quem chama: main.gd draw_aim(). Onde mudar o visual: as constantes abaixo.

const ALFA_FUNDO := 0.10        # preenchimento perto do herói
const ALFA_PONTA := 0.30        # preenchimento na ponta (o golpe "acende" para frente)
const ALFA_BORDA := 0.95        # contorno
const BORDA_PX := 2.0           # espessura do contorno (px da simulação)
const VARREDURA_S := 0.85       # segundos para a faixa de luz ir do herói à ponta
const VARREDURA_LARG := 0.16    # largura da faixa (fração do comprimento)
const VARREDURA_ALFA := 0.35
const PULSO_S := 0.9            # anel que nasce no centro da área e cresce até a borda
const ALCANCE_ALFA := 0.22      # círculo de alcance máximo (tracejado)
const SEGMENTOS := 48


static func _t() -> float:
	return Time.get_ticks_msec() / 1000.0


static func _cor(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


## Skillshot reto: faixa com pontas arredondadas da largura do projétil, cabeça de seta.
static func linha(g: CanvasItem, o: Vector2, ang: float, alcance: float, raio: float, cor: Color) -> void:
	var d := Vector2(cos(ang), sin(ang))
	var p := Vector2(-d.y, d.x)
	var meia := maxf(7.0, raio + 3.0)
	var ini := o + d * 16.0
	var corpo := maxf(10.0, alcance - 16.0 - meia * 1.4)
	var fim := ini + d * corpo
	# corpo com degradê (fundo -> ponta)
	g.draw_polygon(PackedVector2Array([ini + p * meia, fim + p * meia, fim - p * meia, ini - p * meia]),
		PackedColorArray([_cor(cor, ALFA_FUNDO), _cor(cor, ALFA_PONTA), _cor(cor, ALFA_PONTA), _cor(cor, ALFA_FUNDO)]))
	# cabeça de seta (chevron largo) na ponta
	var cab := meia * 1.4
	var ponta := fim + d * cab
	var cabeca := PackedVector2Array([fim + p * (meia + 5.0), ponta, fim - p * (meia + 5.0), fim - d * 3.0])
	g.draw_colored_polygon(cabeca, _cor(cor, ALFA_PONTA + 0.1))
	# varredura de luz
	var k := fmod(_t() / VARREDURA_S, 1.0)
	var a0 := clampf(k - VARREDURA_LARG, 0.0, 1.0) * corpo
	var a1 := k * corpo
	if a1 > a0:
		g.draw_polygon(PackedVector2Array([ini + d * a0 + p * meia, ini + d * a1 + p * meia, ini + d * a1 - p * meia, ini + d * a0 - p * meia]),
			PackedColorArray([_cor(cor, 0.0), _cor(cor, VARREDURA_ALFA), _cor(cor, VARREDURA_ALFA), _cor(cor, 0.0)]))
	# contorno nítido: laterais, cabeça e fundo arredondado
	var borda := _cor(cor, ALFA_BORDA)
	g.draw_line(ini + p * meia, fim + p * meia, borda, BORDA_PX, true)
	g.draw_line(ini - p * meia, fim - p * meia, borda, BORDA_PX, true)
	g.draw_polyline(PackedVector2Array([fim + p * meia, fim + p * (meia + 5.0), ponta, fim - p * (meia + 5.0), fim - p * meia]), borda, BORDA_PX, true)
	g.draw_arc(ini, meia, ang + PI * 0.5, ang + PI * 1.5, 12, borda, BORDA_PX, true)


## Caminho com ricochete: mesma linguagem, segmento por segmento, com pontos nos quiques.
static func caminho(g: CanvasItem, pts: PackedVector2Array, raio: float, cor: Color) -> void:
	if pts.size() < 2:
		return
	var meia := maxf(7.0, raio + 3.0)
	g.draw_polyline(pts, _cor(cor, ALFA_FUNDO + 0.08), meia * 2.0, true)
	for i in range(pts.size() - 1):
		var d := (pts[i + 1] - pts[i]).normalized()
		var p := Vector2(-d.y, d.x)
		g.draw_line(pts[i] + p * meia, pts[i + 1] + p * meia, _cor(cor, ALFA_BORDA), BORDA_PX, true)
		g.draw_line(pts[i] - p * meia, pts[i + 1] - p * meia, _cor(cor, ALFA_BORDA), BORDA_PX, true)
	for j in range(1, pts.size() - 1):
		g.draw_circle(pts[j], 4.0, _cor(cor, ALFA_BORDA))
	var fim := pts[pts.size() - 1]
	var dir := (fim - pts[pts.size() - 2]).normalized()
	var pp := Vector2(-dir.y, dir.x)
	g.draw_colored_polygon(PackedVector2Array([fim + dir * 14.0, fim + pp * (meia + 4.0), fim - pp * (meia + 4.0)]), _cor(cor, ALFA_BORDA))


## Área no chão: disco com degradê (borda mais acesa), contorno, anel pulsando e cruz no centro.
static func area(g: CanvasItem, c: Vector2, raio: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(c)
	cols.append(_cor(cor, ALFA_FUNDO))
	for i in SEGMENTOS + 1:
		var a := TAU * i / SEGMENTOS
		pts.append(c + Vector2(cos(a), sin(a)) * raio)
		cols.append(_cor(cor, ALFA_PONTA))
	# leque de triângulos (centro -> borda) para o degradê radial
	for i in SEGMENTOS:
		g.draw_polygon(PackedVector2Array([pts[0], pts[i + 1], pts[i + 2]]), PackedColorArray([cols[0], cols[i + 1], cols[i + 2]]))
	var k := fmod(_t() / PULSO_S, 1.0)
	g.draw_arc(c, raio * k, 0.0, TAU, SEGMENTOS, _cor(cor, 0.45 * (1.0 - k)), BORDA_PX + 1.0, true)
	g.draw_arc(c, raio, 0.0, TAU, SEGMENTOS, _cor(cor, ALFA_BORDA), BORDA_PX, true)
	var x := minf(6.0, raio * 0.15)
	g.draw_line(c - Vector2(x, 0), c + Vector2(x, 0), _cor(cor, 0.8), 1.5, true)
	g.draw_line(c - Vector2(0, x), c + Vector2(0, x), _cor(cor, 0.8), 1.5, true)


## Alcance máximo: círculo tracejado bem discreto.
static func alcance(g: CanvasItem, o: Vector2, raio: float, cor: Color) -> void:
	var n := 40
	for i in n:
		if i % 2 == 0:
			var a0 := TAU * i / n
			g.draw_arc(o, raio, a0, a0 + TAU / n, 4, _cor(cor, ALCANCE_ALFA), 1.5, true)


## Linha fina pontilhada do herói até o alvo da área.
static func guia(g: CanvasItem, o: Vector2, t: Vector2, cor: Color) -> void:
	var d := t - o
	var L := d.length()
	if L < 20.0:
		return
	var u := d / L
	var s := 18.0
	while s < L - 10.0:
		g.draw_circle(o + u * s, 1.6, _cor(cor, 0.45))
		s += 10.0


## Cone: setor com degradê radial, bordas laterais e arco da ponta acesos.
static func cone(g: CanvasItem, o: Vector2, raio: float, ang: float, abertura: float, cor: Color) -> void:
	var n := 24
	var a0 := ang - abertura * 0.5
	for i in n:
		var aa := a0 + abertura * i / n
		var ab := a0 + abertura * (i + 1) / n
		g.draw_polygon(PackedVector2Array([o, o + Vector2(cos(aa), sin(aa)) * raio, o + Vector2(cos(ab), sin(ab)) * raio]),
			PackedColorArray([_cor(cor, ALFA_FUNDO * 0.5), _cor(cor, ALFA_PONTA), _cor(cor, ALFA_PONTA)]))
	var k := fmod(_t() / VARREDURA_S, 1.0)
	g.draw_arc(o, raio * k, a0, a0 + abertura, n, _cor(cor, VARREDURA_ALFA * (1.0 - k * 0.5)), 3.0, true)
	var borda := _cor(cor, ALFA_BORDA)
	g.draw_line(o, o + Vector2(cos(a0), sin(a0)) * raio, borda, BORDA_PX, true)
	g.draw_line(o, o + Vector2(cos(a0 + abertura), sin(a0 + abertura)) * raio, borda, BORDA_PX, true)
	g.draw_arc(o, raio, a0, a0 + abertura, n, borda, BORDA_PX + 0.5, true)


## Muro: blocos arredondados na linha perpendicular à mira.
static func muro(g: CanvasItem, t: Vector2, ang_perp: float, blocos: int, cor: Color) -> void:
	var d := Vector2(cos(ang_perp), sin(ang_perp))
	for i in blocos:
		var kk := float(i) - (blocos - 1) * 0.5
		var c := t + d * kk * 26.0
		g.draw_circle(c, 13.0, _cor(cor, ALFA_PONTA))
		g.draw_arc(c, 13.0, 0.0, TAU, 20, _cor(cor, ALFA_BORDA), BORDA_PX, true)
