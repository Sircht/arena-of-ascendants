extends RefCounted
# DESENHOS NO CHÃO: mira das skills (segurar Q/E/R), alcance do básico (segurar o ataque),
# aviso de golpe inimigo e zonas que ficam no chão. Tudo procedural, sem PNG.
# Linguagem: recheio que quase some no meio e acende perto da borda, fio claro e fino,
# sombra por fora (separa da neve e da areia clara) e um movimento lento.
# Coordenadas da simulação (o chão), então a câmera deita as formas no ângulo certo sozinha.
# Custo: cada decal é UMA malha de triângulos, com a borda suavizada na própria malha.
# Quem chama: main.gd draw_aim() e draw_area(). Onde mudar o visual: as constantes abaixo.

const MIRA_FIO := Color(1.0, 0.90, 0.55)       # borda da mira do jogador: dourado claro
const MIRA_RECHEIO := Color(1.0, 0.78, 0.18)   # recheio da mira do jogador: dourado
const FIO_PX := 2.2             # espessura do fio claro da borda (px da simulação)
const FIO_ALFA := 0.95
const SOMBRA_PX := 5.0          # sombra por fora do fio
const SOMBRA_ALFA := 0.38
const MIOLO_ALFA := 0.07        # recheio no meio
const BORDA_ALFA := 0.36        # recheio encostado no fio
const BORDA_FRAC := 0.62        # onde o recheio começa a acender (fração do raio)
const ONDA_S := 1.1             # segundos de uma onda, do herói à ponta
const ONDA_ALFA := 0.30
const GIRO := 0.35              # giro das marcas da área (radianos por segundo)
const ALCANCE_ALFA := 0.40      # alcance máximo em volta do herói
const SEGMENTOS := 64


static func _t() -> float:
	return Time.get_ticks_msec() / 1000.0


static func _cor(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# ---------------------------------------------------------------- malha
# Junta as peças de um decal e manda tudo de uma vez para a placa.
class Malha:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()

	# faixa entre duas linhas de pontos (mesma quantidade nas duas), com uma cor em cada ponto
	func faixa(a: PackedVector2Array, b: PackedVector2Array, ca: PackedColorArray, cb: PackedColorArray) -> void:
		var i0 := pts.size()
		var n := a.size()
		pts.append_array(a)
		pts.append_array(b)
		cols.append_array(ca)
		cols.append_array(cb)
		for i in n - 1:
			idx.append_array([i0 + i, i0 + i + 1, i0 + n + i, i0 + i + 1, i0 + n + i + 1, i0 + n + i])

	func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
		var i0 := pts.size()
		pts.append_array([a, b, c, d])
		cols.append_array([ca, cb, cc, cd])
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])

	# pedaço de anel com a cor passando de r0 para r1
	func anel(c: Vector2, r0: float, r1: float, a0: float, arco: float, c0: Color, c1: Color, n: int) -> void:
		if r1 - r0 < 0.01:
			return
		var dentro := PackedVector2Array()
		var fora := PackedVector2Array()
		for i in n + 1:
			var u := Vector2.from_angle(a0 + arco * i / n)
			dentro.append(c + u * r0)
			fora.append(c + u * r1)
		var ca := PackedColorArray()
		ca.resize(n + 1)
		ca.fill(c0)
		var cb := PackedColorArray()
		cb.resize(n + 1)
		cb.fill(c1)
		faixa(dentro, fora, ca, cb)

	# arco fino com os dois lados suavizados
	func fio_arco(c: Vector2, r: float, a0: float, arco: float, larg: float, cor: Color, n: int) -> void:
		var zero := Color(cor.r, cor.g, cor.b, 0.0)
		var m := larg * 0.5
		anel(c, maxf(0.0, r - m - 0.8), maxf(0.0, r - m + 0.4), a0, arco, zero, cor, n)
		anel(c, maxf(0.0, r - m + 0.4), r + m - 0.4, a0, arco, cor, cor, n)
		anel(c, r + m - 0.4, r + m + 0.8, a0, arco, cor, zero, n)

	# traço reto com os lados suavizados e uma cor em cada ponta
	func fio(a: Vector2, b: Vector2, larg: float, ca: Color, cb: Color) -> void:
		var d := (b - a).normalized()
		var p := Vector2(-d.y, d.x)
		var za := Color(ca.r, ca.g, ca.b, 0.0)
		var zb := Color(cb.r, cb.g, cb.b, 0.0)
		var m := larg * 0.5
		var i := p * maxf(0.1, m - 0.4)
		var e := p * (m + 0.8)
		quad(a + e, b + e, b + i, a + i, za, zb, cb, ca)
		quad(a + i, b + i, b - i, a - i, ca, cb, cb, ca)
		quad(a - i, b - i, b - e, a - e, ca, cb, zb, za)

	func enviar(g: CanvasItem) -> void:
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(), idx, pts, cols)


# ---------------------------------------------------------------- peças comuns
# recheio do disco ou do setor: quase nada no meio, aceso na borda
static func _recheio(k: Malha, c: Vector2, r: float, a0: float, arco: float, cor: Color, forca: float, n: int) -> void:
	k.anel(c, 0.0, r * BORDA_FRAC, a0, arco, _cor(cor, MIOLO_ALFA * forca), _cor(cor, MIOLO_ALFA * 1.5 * forca), n)
	k.anel(c, r * BORDA_FRAC, r, a0, arco, _cor(cor, MIOLO_ALFA * 1.5 * forca), _cor(cor, BORDA_ALFA * forca), n)


static func _contorno(k: Malha, c: Vector2, r: float, a0: float, arco: float, cor: Color, forca: float, n: int) -> void:
	k.anel(c, r, r + SOMBRA_PX, a0, arco, Color(0, 0, 0, SOMBRA_ALFA * forca), Color(0, 0, 0, 0), n)
	k.fio_arco(c, r, a0, arco, FIO_PX, _cor(cor, FIO_ALFA * forca), n)


# quatro cantoneiras girando devagar por dentro do fio
static func _marcas(k: Malha, c: Vector2, r: float, cor: Color, giro: float) -> void:
	for i in 4:
		var a := giro + i * PI * 0.5
		k.fio_arco(c, r - 5.0, a - 0.24, 0.48, 3.0, cor, 8)
		var u := Vector2.from_angle(a)
		k.fio(c + u * (r - 7.0), c + u * (r - minf(16.0, r * 0.28)), 2.0, cor, _cor(cor, 0.0))


# onda larga e macia: apagada atrás, acesa na frente
static func _onda(k: Malha, c: Vector2, r: float, a0: float, arco: float, cor: Color, forca: float, n: int) -> void:
	var v := fmod(_t() / ONDA_S, 1.0)
	var al := ONDA_ALFA * forca * sin(v * PI)
	k.anel(c, maxf(0.0, r * (v - 0.22)), r * v, a0, arco, _cor(cor, 0.0), _cor(cor, al), n)


# ---------------------------------------------------------------- mira das skills
## Tiro reto: faixa da largura do projétil, que nasce apagada no herói e acende até a ponta.
static func linha(g: CanvasItem, o: Vector2, ang: float, alcance_px: float, raio: float, cor: Color, tinta := Color.WHITE) -> void:
	var d := Vector2.from_angle(ang)
	var p := Vector2(-d.y, d.x)
	var meia := maxf(7.0, raio + 3.0)
	var cab := meia * 1.3
	var ini := o + d * 16.0
	var corpo := maxf(10.0, alcance_px - 16.0 - cab)
	var fim := ini + d * corpo
	var ponta := fim + d * cab
	var k := Malha.new()
	# sombra dos lados
	for s in [1.0, -1.0]:
		var q: Vector2 = p * s
		k.quad(ini + q * meia, fim + q * meia, fim + q * (meia + SOMBRA_PX), ini + q * (meia + SOMBRA_PX),
			Color(0, 0, 0, SOMBRA_ALFA * 0.5), Color(0, 0, 0, SOMBRA_ALFA), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
		# recheio: mais aceso no lado do que no meio
		k.quad(ini, fim, fim + q * meia, ini + q * meia,
			_cor(tinta, 0.0), _cor(tinta, MIOLO_ALFA * 2.0), _cor(tinta, BORDA_ALFA), _cor(tinta, 0.16))
		k.quad(fim, ponta, ponta, fim + q * meia,
			_cor(tinta, MIOLO_ALFA * 2.0), _cor(tinta, BORDA_ALFA + 0.2), _cor(tinta, BORDA_ALFA + 0.2), _cor(tinta, BORDA_ALFA))
		k.fio(ini + q * meia, fim + q * meia, FIO_PX, _cor(cor, 0.45), _cor(cor, FIO_ALFA))
		k.fio(fim + q * meia, ponta, FIO_PX, _cor(cor, FIO_ALFA), _cor(cor, FIO_ALFA))
	# setas correndo para a frente
	var passo := maxf(34.0, meia * 2.4)
	var x := fmod(_t() / ONDA_S, 1.0) * passo
	while x < corpo:
		var f := x / corpo
		var al := (0.25 + 0.45 * f) * clampf((corpo - x) / 14.0, 0.0, 1.0)
		var b := ini + d * x
		for s in [1.0, -1.0]:
			k.fio(b + d * meia * 0.45, b + p * s * meia * 0.55, 2.0, _cor(cor, al), _cor(cor, al * 0.3))
		x += passo
	k.enviar(g)


## Caminho com ricochete: a mesma faixa, trecho por trecho, com um anel em cada quique.
static func caminho(g: CanvasItem, pts: PackedVector2Array, raio: float, cor: Color, tinta := Color.WHITE) -> void:
	if pts.size() < 2:
		return
	var meia := maxf(7.0, raio + 3.0)
	var k := Malha.new()
	for i in pts.size() - 1:
		var d := (pts[i + 1] - pts[i]).normalized()
		var p := Vector2(-d.y, d.x)
		for s in [1.0, -1.0]:
			var q: Vector2 = p * s * meia
			k.quad(pts[i], pts[i + 1], pts[i + 1] + q, pts[i] + q, _cor(tinta, MIOLO_ALFA), _cor(tinta, MIOLO_ALFA),
				_cor(tinta, BORDA_ALFA * 0.8), _cor(tinta, BORDA_ALFA * 0.8))
			k.fio(pts[i] + q, pts[i + 1] + q, FIO_PX, _cor(cor, 0.2 if i == 0 else FIO_ALFA), _cor(cor, FIO_ALFA))
	for j in range(1, pts.size() - 1):
		k.fio_arco(pts[j], 6.0, 0.0, TAU, 2.0, _cor(cor, FIO_ALFA), 16)
	var fim := pts[pts.size() - 1]
	var dir := (fim - pts[pts.size() - 2]).normalized()
	var pp := Vector2(-dir.y, dir.x)
	for s in [1.0, -1.0]:
		k.fio(fim + pp * s * meia, fim + dir * meia * 1.3, FIO_PX, _cor(cor, FIO_ALFA), _cor(cor, FIO_ALFA))
	k.enviar(g)


## Área no chão: disco que acende na borda, cantoneiras girando e um ponto no centro.
static func area(g: CanvasItem, c: Vector2, raio: float, cor: Color, tinta := Color.WHITE) -> void:
	var k := Malha.new()
	_area(k, c, raio, cor, tinta)
	k.enviar(g)


static func _area(k: Malha, c: Vector2, raio: float, cor: Color, tinta: Color, simples := false) -> void:
	var n := 28 if simples else SEGMENTOS
	_recheio(k, c, raio, 0.0, TAU, tinta, 1.0, n)
	_contorno(k, c, raio, 0.0, TAU, cor, 1.0, n)
	if simples:
		return
	_onda(k, c, raio, 0.0, TAU, tinta, 1.0, n)
	_marcas(k, c, raio, _cor(cor, 0.8), _t() * GIRO)
	k.anel(c, 0.0, 3.5, 0.0, TAU, _cor(cor, 0.9), _cor(cor, 0.0), 12)


## Alcance máximo da skill: anel discreto em volta do herói.
static func alcance(g: CanvasItem, o: Vector2, raio: float, tinta: Color) -> void:
	var k := Malha.new()
	k.anel(o, raio - 14.0, raio, 0.0, TAU, _cor(tinta, 0.0), _cor(tinta, ALCANCE_ALFA * 0.3), SEGMENTOS)
	k.fio_arco(o, raio, 0.0, TAU, 1.4, _cor(tinta, ALCANCE_ALFA), SEGMENTOS)
	k.enviar(g)


## Alcance do básico (segurar o ataque): só um círculo, com o herói no centro.
static func alcance_basico(g: CanvasItem, o: Vector2, raio: float, tinta: Color) -> void:
	var k := Malha.new()
	k.anel(o, raio * 0.72, raio, 0.0, TAU, _cor(tinta, 0.0), _cor(tinta, 0.20), SEGMENTOS)
	_contorno(k, o, raio, 0.0, TAU, MIRA_FIO, 0.95, SEGMENTOS)
	k.enviar(g)


## Traço do herói até o alvo da área, apagado no herói.
static func guia(g: CanvasItem, o: Vector2, t: Vector2, cor: Color) -> void:
	var d := t - o
	var L := d.length()
	if L < 30.0:
		return
	var u := d / L
	var k := Malha.new()
	k.fio(o + u * 18.0, t - u * 8.0, 1.6, _cor(cor, 0.0), _cor(cor, 0.5))
	k.enviar(g)


## Cone: acende na ponta, lados que nascem apagados no herói e uma onda saindo dele.
static func cone(g: CanvasItem, o: Vector2, raio: float, ang: float, abertura: float, cor: Color, tinta := Color.WHITE) -> void:
	var n := maxi(12, int(abertura * 14.0))
	var a0 := ang - abertura * 0.5
	var k := Malha.new()
	_recheio(k, o, raio, a0, abertura, tinta, 1.0, n)
	_onda(k, o, raio, a0, abertura, tinta, 1.3, n)
	_contorno(k, o, raio, a0, abertura, cor, 1.0, n)
	_lados(k, o, raio, a0, abertura, cor, 1.0)
	k.enviar(g)


static func _lados(k: Malha, o: Vector2, raio: float, a0: float, abertura: float, cor: Color, forca: float) -> void:
	for a in [a0, a0 + abertura]:
		var u := Vector2.from_angle(a)
		k.fio(o + u * minf(14.0, raio * 0.2), o + u * raio, FIO_PX, _cor(cor, 0.3 * forca), _cor(cor, FIO_ALFA * forca))


## Muro: 1 círculo por pilar, espaçamento e raio reais da parede (balance).
static func muro(g: CanvasItem, t: Vector2, ang_perp: float, blocos: int, cor: Color, tinta := Color.WHITE,
		espacamento := 45.0, raio := 26.0) -> void:
	var d := Vector2.from_angle(ang_perp)
	var k := Malha.new()
	for i in blocos:
		_area(k, t + d * (float(i) - (blocos - 1) * 0.5) * espacamento, raio, cor, tinta, true)
	k.enviar(g)


# ---------------------------------------------------------------- avisos e zonas (draw_area)
## Golpe que ainda vai cair: o recheio cresce do centro e acerta quando encosta na borda.
static func aviso_area(g: CanvasItem, c: Vector2, raio: float, prog: float, cor: Color, borda: Color, forca: float, perigo: bool) -> void:
	var k := Malha.new()
	_aviso(k, c, raio, 0.0, TAU, prog, cor, borda, forca, SEGMENTOS)
	if perigo:
		_marcas(k, c, raio, _cor(borda.lerp(Color.WHITE, 0.35), 0.9), _t() * 1.6)
	k.enviar(g)


static func aviso_cone(g: CanvasItem, c: Vector2, raio: float, ang: float, abertura: float, prog: float, cor: Color, borda: Color, forca: float) -> void:
	var k := Malha.new()
	var a0 := ang - abertura * 0.5
	_aviso(k, c, raio, a0, abertura, prog, cor, borda, forca, maxi(12, int(abertura * 14.0)))
	_lados(k, c, raio, a0, abertura, borda, 1.0)
	k.enviar(g)


static func _aviso(k: Malha, c: Vector2, raio: float, a0: float, arco: float, prog: float, cor: Color, borda: Color, forca: float, n: int) -> void:
	_recheio(k, c, raio, a0, arco, cor, forca, n)
	# frente do golpe: cheia por dentro e com um fio aceso na ponta
	k.anel(c, 0.0, raio * prog, a0, arco, _cor(cor, 0.10 * forca), _cor(cor, (0.30 + 0.22 * prog) * forca), n)
	k.fio_arco(c, raio * prog, a0, arco, 1.8, _cor(cor.lerp(Color.WHITE, 0.4), 0.75 * forca), n)
	var pulso := 0.85 + 0.15 * sin(_t() * (10.0 + prog * 16.0))
	_contorno(k, c, raio, a0, arco, borda, pulso, n)


## Zona ativa no chão. `alfa` 0 = o 3D já pintou o chão, fica só a borda. `resta` = tempo que falta (0 a 1).
static func zona(g: CanvasItem, c: Vector2, raio: float, cor: Color, time_cor: Color, alfa: float, resta: float) -> void:
	var k := Malha.new()
	if alfa > 0.0:
		_recheio(k, c, raio, 0.0, TAU, cor, 1.3 * alfa, SEGMENTOS)
		if resta > 0.0:
			_onda(k, c, raio, 0.0, TAU, cor, 0.6, SEGMENTOS)
	_contorno(k, c, raio, 0.0, TAU, cor, 0.85, SEGMENTOS)
	if resta > 0.0:
		k.fio_arco(c, raio + 5.0, -PI * 0.5, TAU * resta, 2.4, _cor(time_cor, 0.85), SEGMENTOS)
	k.enviar(g)


static func zona_cone(g: CanvasItem, c: Vector2, raio: float, ang: float, abertura: float, cor: Color, alfa: float) -> void:
	var k := Malha.new()
	var n := maxi(12, int(abertura * 14.0))
	var a0 := ang - abertura * 0.5
	_recheio(k, c, raio, a0, abertura, cor, 1.5 * alfa, n)
	_contorno(k, c, raio, a0, abertura, cor, alfa, n)
	_lados(k, c, raio, a0, abertura, cor, alfa)
	k.enviar(g)
