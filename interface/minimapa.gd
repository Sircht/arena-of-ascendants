extends RefCounted
# MINIMAPA da partida 3D, no canto de baixo à direita. Norte para cima, igual à câmera.
# Mostra você, seu time, inimigo que o seu time está vendo AGORA (mesma regra do fog, main.gd
# seen_by), a borda da zona e os pontos onde nascem buffs. Não mostra se o buff está lá.
# A imagem vem do mapa (arena3d/mapa_modular.gd minimapa()); mapa sem imagem não tem minimapa.
# Onde mudar: posição e tamanho em QUADRO e quadro(); cores logo abaixo.

const QUADRO := Rect2(812, 446, 138, 138)
const LARGURA_DEITADO := 208.0
const COR_EU := Color(1.0, 0.95, 0.7)
const COR_BUFF := Color(1.0, 0.83, 0.35)
const COR_ZONA := Color(1.0, 0.35, 0.5)
const VISTO_CADA_S := 0.2          # de quanto em quanto tempo confere quem está à vista

static var _visto_t := -1.0
static var _vistos: Array = []


# lugar na tela: quadrado nos mapas quadrados; em mapa comprido (Disputa das Runas) fica deitado, na proporção dele
static func quadro(g) -> Rect2:
	if g.mode != "runas" or g.HALF3D.x <= 0.0:
		return QUADRO
	var tam := Vector2(LARGURA_DEITADO, LARGURA_DEITADO * g.HALF3D.y / g.HALF3D.x)
	return Rect2(QUADRO.end - tam, tam)


# ponto da simulação (px) -> ponto dentro do quadro
static func ponto(g, p: Vector2) -> Vector2:
	var q := quadro(g)
	return q.get_center() + (p - g.CENTER) / g.HALF3D * q.size * 0.5


# quem aparece para o time que a tela acompanha: o próprio time e o inimigo à vista
static func visiveis(g) -> Array:
	var time: int = g.visao_time()
	return g.P.filter(func(o) -> bool: return o.hp > 0.0 and (o.team == time or g.seen_by(time, o)))


static func desenhar(g) -> void:
	if g.minimapa_tex == null or g.P.is_empty() or g.mode == "treino":
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	if absf(agora - _visto_t) > VISTO_CADA_S:
		_visto_t = agora
		_vistos = visiveis(g)
	var quadro_m := quadro(g)
	var fundo := quadro_m.grow(5.0)
	g.draw_rect(fundo, Color(0.05, 0.06, 0.10, 0.72))
	g.draw_texture_rect(g.minimapa_tex, quadro_m, false, Color(1, 1, 1, 0.95))
	g.draw_rect(fundo, Color(0.80, 0.64, 0.34), false, 2.0)
	g.draw_rect(quadro_m.grow(2.0), Color(0.02, 0.03, 0.05, 0.9), false, 1.0)
	for canto in [fundo.position, Vector2(fundo.end.x, fundo.position.y), fundo.end, Vector2(fundo.position.x, fundo.end.y)]:
		_losango(g, canto, 5.0, Color(0.95, 0.80, 0.45))
	for b in g.buffs:
		_losango(g, ponto(g, Vector2(b["x"], b["y"])), 2.6, COR_BUFF)
	if g.mode == "runas":
		g.HUD_RUNAS.no_minimapa(g, func(p: Vector2) -> Vector2: return ponto(g, p))
	if g.mode in ["ffa", "3x3"]:
		_zona(g)
	var eu = g.visao_quem()
	for o in _vistos:
		if o == eu or o.hp <= 0.0 or (g.adm_fantasma and o == g.P[0]):
			continue
		var q := ponto(g, Vector2(o.x, o.y))
		g.draw_circle(q, 3.4, Color(0.02, 0.03, 0.05, 0.9))
		g.draw_circle(q, 2.5, g.team_col(o))
	if eu != null and eu.hp > 0.0 and not g.adm_fantasma:
		# seta: aponta para onde você mira
		var q := ponto(g, Vector2(eu.x, eu.y))
		var a := Vector2(eu.ax - eu.x, eu.ay - eu.y).angle()
		var seta := PackedVector2Array([q + Vector2(6.5, 0).rotated(a), q + Vector2(-4.0, -4.2).rotated(a), q + Vector2(-4.0, 4.2).rotated(a)])
		g.draw_colored_polygon(seta, COR_EU)
		seta.append(seta[0])
		g.draw_polyline(seta, Color(0.02, 0.03, 0.05, 0.95), 1.2)


# círculo da zona, só o pedaço que cai dentro do quadro
static func _zona(g) -> void:
	var c := ponto(g, g.zona_centro_px())
	var r: float = g.zona_raio_px() / g.HALF3D.x * QUADRO.size.x * 0.5
	if r <= 0.5:
		return
	var antes := c + Vector2(r, 0)
	for i in range(1, 73):
		var p := c + Vector2.from_angle(TAU * i / 72.0) * r
		if QUADRO.has_point(p) and QUADRO.has_point(antes):
			g.draw_line(antes, p, COR_ZONA, 1.6)
		antes = p


static func _losango(g, p: Vector2, r: float, cor: Color) -> void:
	g.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), cor)
