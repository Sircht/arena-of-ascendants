extends RefCounted
# MINIMAPA da partida 3D, no canto de baixo à direita. Norte para cima, igual à câmera.
# Mostra você, seu time, inimigo que o seu time está vendo AGORA (mesma regra do fog, main.gd
# seen_by), a borda da zona e os pontos onde nascem buffs. Não mostra se o buff está lá.
# A imagem vem do mapa (arena3d/mapa_modular.gd minimapa()); mapa sem imagem não tem minimapa.
# Cada jogador arruma o seu em Configurações > Minimapa: arrasta para o lugar que quiser, puxa o canto
# para mudar o tamanho, e ajusta zoom, opacidade e símbolos. A rodinha em cima dele também muda o zoom.
# Onde mudar: lugar e tamanho de fábrica em QUADRO; limites e padrões em data/configuracoes.json (mapa_*).

const CFG := preload("res://interface/ui_config.gd")
const E := preload("res://interface/hub/estilo.gd")
const UI := preload("res://interface/ui.gd")
const QUADRO := Rect2(812, 446, 138, 138)
const LARGURA_DEITADO := 208.0
const PUXADOR := 18.0              # canto de cima à esquerda, que muda o tamanho
const COR_EU := Color(1.0, 0.95, 0.7)
const COR_BUFF := Color(1.0, 0.83, 0.35)
const COR_ZONA := Color(1.0, 0.35, 0.5)
const COR_ZONA_FIM := Color(1.0, 0.84, 0.35)   # onde a zona vai terminar
const COR_BORDA := Color(0.02, 0.03, 0.05, 0.95)
const VISTO_CADA_S := 0.2          # de quanto em quanto tempo confere quem está à vista
const AJUSTES := ["mapa_on", "mapa_tam", "mapa_zoom", "mapa_opac", "mapa_simb", "mapa_x", "mapa_y"]

static var _visto_t := -1.0
static var _vistos: Array = []
static var _pega := Vector2.ZERO   # distância do mouse ao canto de baixo à direita enquanto arrasta


# ------------------------------------------------------------------ ajustes do jogador
static func ajuste(g, id: String) -> Variant:
	return g.settings.get(id, CFG.padroes()[id])


## Volta tudo ao de fábrica.
static func restaurar(g) -> void:
	for id in AJUSTES:
		g.settings[id] = CFG.padroes()[id]


# até onde o quadro pode ir: a tela toda, com 10 px de respiro
static func area() -> Rect2:
	return Rect2(10.0 - E.sobra, 16.0, 940.0 + E.sobra * 2.0, 568.0)


# lugar na tela: quadrado nos mapas quadrados; em mapa comprido (Disputa das Runas) fica deitado, na proporção dele
static func quadro(g) -> Rect2:
	var tam := QUADRO.size
	if g.mode == "runas" and g.HALF3D.x > 0.0 and g.state in ["play", "over"]:
		tam = Vector2(LARGURA_DEITADO, LARGURA_DEITADO * g.HALF3D.y / g.HALF3D.x)
	tam *= float(ajuste(g, "mapa_tam"))
	var a := area()
	var canto := Vector2(float(ajuste(g, "mapa_x")), float(ajuste(g, "mapa_y"))) - tam
	return Rect2(canto.clamp(a.position, a.end - tam), tam)


static func aparece(g) -> bool:
	return bool(ajuste(g, "mapa_on")) and g.minimapa_tex != null and not g.P.is_empty() and g.mode != "treino"


# pedaço do mapa à mostra: centro e metade do tamanho, de -1 a 1. Com zoom ele segue o jogador sem sair do mapa.
static func _janela(g) -> Array:
	var meio := 1.0 / maxf(1.0, float(ajuste(g, "mapa_zoom")))
	var c := Vector2.ZERO
	var eu = null if g.P.is_empty() else g.visao_quem()
	if meio < 1.0 and eu != null and g.HALF3D.x > 0.0:
		c = (Vector2(eu.x, eu.y) - g.CENTER) / g.HALF3D
	var folga := Vector2.ONE * (1.0 - meio)
	return [c.clamp(-folga, folga), meio]


# ponto da simulação (px) -> ponto da tela (pode cair fora do quadro quando há zoom)
static func ponto(g, p: Vector2) -> Vector2:
	var q := quadro(g)
	var j := _janela(g)
	return q.get_center() + ((p - g.CENTER) / g.HALF3D - (j[0] as Vector2)) / float(j[1]) * q.size * 0.5


# ------------------------------------------------------------------ mouse
## Rodinha em cima do minimapa durante a partida: muda o zoom dele, não o da câmera.
static func roda(g, mp: Vector2, dir: int) -> bool:
	if not aparece(g) or not quadro(g).has_point(mp):
		return false
	var lim := CFG.limites("mapa_zoom")
	g.settings["mapa_zoom"] = clampf(float(ajuste(g, "mapa_zoom")) + 0.25 * dir, lim[0], lim[1])
	g.UIPA.save_settings(g)
	return true


## Na tela de ajuste: pega o quadro para mover ou o canto para mudar o tamanho. "" = clicou fora dele.
static func pegar(g, mp: Vector2) -> String:
	var q := quadro(g)
	_pega = q.end - mp
	if Rect2(q.position - Vector2.ONE * PUXADOR * 0.5, Vector2.ONE * PUXADOR * 1.5).has_point(mp):
		return "mapa_canto"
	return "mapa_lugar" if q.has_point(mp) else ""


static func arrastar(g, id: String, mp: Vector2) -> void:
	var q := quadro(g)
	if id == "mapa_lugar":
		var a := area()
		var fim := (mp + _pega).clamp(a.position + q.size, a.end)
		g.settings["mapa_x"] = fim.x
		g.settings["mapa_y"] = fim.y
		return
	var lim := CFG.limites("mapa_tam")
	var tam := float(ajuste(g, "mapa_tam"))
	g.settings["mapa_tam"] = clampf(snappedf((q.end.x - mp.x) / (q.size.x / tam), 0.01), lim[0], lim[1])


## Linha de texto encostada à direita (contador de combo): sai de cima do minimapa quando ele cresce ou anda.
static func desviar(g, r: Rect2) -> float:
	if not aparece(g) or not quadro(g).grow(7.0).intersects(r):
		return r.position.y
	var q := quadro(g).grow(7.0)
	return q.position.y - r.size.y if q.position.y > 120.0 else q.end.y


# quem aparece para o time que a tela acompanha: o próprio time e o inimigo à vista
static func visiveis(g) -> Array:
	var time: int = g.visao_time()
	return g.P.filter(func(o) -> bool: return o.hp > 0.0 and (o.team == time or g.seen_by(time, o)))


static func desenhar(g) -> void:
	if not aparece(g):
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	if absf(agora - _visto_t) > VISTO_CADA_S:
		_visto_t = agora
		_vistos = visiveis(g)
	var q := quadro(g)
	_fundo(g, q, g.minimapa_tex, _janela(g))
	var dentro := q.grow(-2.0)
	var simb := float(ajuste(g, "mapa_simb"))
	for b in g.buffs:
		var p: Vector2 = ponto(g, Vector2(b["x"], b["y"]))
		if dentro.has_point(p):
			_losango(g, p, 3.0 * simb, COR_BUFF)
	if g.mode == "runas":
		g.HUD_RUNAS.no_minimapa(g, func(p: Vector2) -> Vector2: return ponto(g, p), q, simb)
	if g.mode in ["ffa", "3x3"]:
		_zona(g)
	var eu = g.visao_quem()
	for o in _vistos:
		if o == eu or o.hp <= 0.0 or (g.adm_fantasma and o == g.P[0]):
			continue
		var p: Vector2 = ponto(g, Vector2(o.x, o.y))
		if dentro.has_point(p):
			g.draw_circle(p, 3.4 * simb, COR_BORDA)
			g.draw_circle(p, 2.5 * simb, g.team_col(o))
	if eu != null and eu.hp > 0.0 and not g.adm_fantasma:
		# seta: aponta para onde você mira
		_seta(g, ponto(g, Vector2(eu.x, eu.y)), Vector2(eu.ax - eu.x, eu.ay - eu.y).angle(), simb)


static func _fundo(g, q: Rect2, tex: Texture2D, janela: Array) -> void:
	var opac := float(ajuste(g, "mapa_opac"))
	var fundo := q.grow(5.0)
	g.draw_rect(fundo, Color(0.05, 0.06, 0.10, 0.75 * opac))
	var inteiro := tex.get_size()
	var meio := float(janela[1])
	g.draw_texture_rect_region(tex, q, Rect2(((janela[0] as Vector2) + Vector2.ONE * (1.0 - meio)) * 0.5 * inteiro, inteiro * meio), Color(1, 1, 1, opac))
	g.draw_rect(fundo, Color(0.80, 0.64, 0.34, maxf(opac, 0.5)), false, 2.0)
	g.draw_rect(q.grow(2.0), Color(0.02, 0.03, 0.05, 0.9 * opac), false, 1.0)
	for canto in [fundo.position, Vector2(fundo.end.x, fundo.position.y), fundo.end, Vector2(fundo.position.x, fundo.end.y)]:
		_losango(g, canto, 5.0, Color(0.95, 0.80, 0.45))


static func _seta(g, p: Vector2, a: float, simb: float) -> void:
	var seta := PackedVector2Array([p + Vector2(6.5, 0).rotated(a) * simb, p + Vector2(-4.0, -4.2).rotated(a) * simb, p + Vector2(-4.0, 4.2).rotated(a) * simb])
	g.draw_colored_polygon(seta, COR_EU)
	seta.append(seta[0])
	g.draw_polyline(seta, COR_BORDA, 1.2)


# ------------------------------------------------------------------ tela de ajuste (interface/ui_pause.gd)
## O quadro por cima do menu, com moldura acesa e o canto de puxar. Fora da partida mostra um mapa de exemplo.
static func desenhar_ajuste(g, mp: Vector2) -> void:
	var q := quadro(g)
	if aparece(g):
		desenhar(g)
	else:
		_fundo(g, q, load("res://assets/arena3d/biomas/minimapa.png"), [Vector2.ZERO, 1.0 / float(ajuste(g, "mapa_zoom"))])
		_seta(g, q.get_center(), -0.6, float(ajuste(g, "mapa_simb")))
		if not bool(ajuste(g, "mapa_on")):
			g.draw_rect(q.grow(5.0), Color(0, 0, 0, 0.6))
			UI.text(g, "ESCONDIDO", Vector2(q.position.x, q.get_center().y + 5.0), 13, Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, true)
	var pega := pegar(g, mp) if g.slider_ativo == "" else str(g.slider_ativo)
	g.draw_rect(q.grow(5.0), Color(1.0, 0.86, 0.45, 1.0 if pega == "mapa_lugar" else 0.6), false, 3.0)
	var c := q.position - Vector2.ONE * 3.0
	var cor := Color(1.0, 0.95, 0.7) if pega == "mapa_canto" else Color(0.95, 0.75, 0.35)
	g.draw_circle(c, 9.0, COR_BORDA)
	g.draw_circle(c, 7.5, cor)
	g.draw_line(c + Vector2(-3.5, -3.5), c + Vector2(3.5, 3.5), COR_BORDA, 2.0)
	for lado in [-1.0, 1.0]:
		var p: Vector2 = c + Vector2(4.0, 4.0) * lado
		g.draw_line(p, p - Vector2(4.5 * lado, 0), COR_BORDA, 2.0)
		g.draw_line(p, p - Vector2(0, 4.5 * lado), COR_BORDA, 2.0)


# círculo da zona, só o pedaço que cai dentro do quadro
static func _zona(g) -> void:
	_zona_fim(g)
	var c := ponto(g, g.zona_centro_px())
	var q := quadro(g)
	var r: float = g.zona_raio_px() / g.HALF3D.x * q.size.x * 0.5 / float(_janela(g)[1])
	if r <= 0.5:
		return
	var antes := c + Vector2(r, 0)
	for i in range(1, 73):
		var p := c + Vector2.from_angle(TAU * i / 72.0) * r
		if q.has_point(p) and q.has_point(antes):
			g.draw_line(antes, p, COR_ZONA, 1.6)
		antes = p


# onde a zona vai terminar nesta rodada (Ascensão): alvo dourado que pulsa. Fora do quadro, encosta na borda.
static func _zona_fim(g) -> void:
	if g.zona_destino < 0:
		return
	var simb := float(ajuste(g, "mapa_simb"))
	var borda := quadro(g).grow(-6.0 * simb)
	var p := ponto(g, g.zone_manager.final_px()).clamp(borda.position, borda.end)
	var onda := fmod(Time.get_ticks_msec() / 1000.0, 1.4) / 1.4
	g.draw_arc(p, (5.0 + 7.0 * onda) * simb, 0.0, TAU, 24, Color(COR_ZONA_FIM, 1.0 - onda), 1.4)
	g.draw_arc(p, 5.4 * simb, 0.0, TAU, 20, COR_BORDA, 3.6)
	g.draw_arc(p, 5.4 * simb, 0.0, TAU, 20, COR_ZONA_FIM, 2.0)
	g.draw_circle(p, 1.6 * simb, COR_ZONA_FIM)


static func _losango(g, p: Vector2, r: float, cor: Color) -> void:
	g.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), cor)
