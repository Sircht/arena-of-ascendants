extends RefCounted
# PALCO: herói grande no Jogar e em Personagens. A arte vem de data/artes_padronizadas.json e
# data/skins_*.json (trocar o arquivo troca aqui) e é lida em segundo plano.

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const UI := preload("res://interface/ui.gd")
const SPL := preload("res://interface/splash.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")


# círculo de luz no chão, na cor do herói
static func chao(g, cls: String, pe: Vector2, raio: float) -> void:
	var cor: Color = UI.CLS_COL.get(cls, E.OURO)
	g.draw_set_transform(pe, 0.0, Vector2(1.0, 0.17))
	g.draw_circle(Vector2.ZERO, raio * 1.05, Color(0, 0, 0, 0.42))
	g.draw_circle(Vector2.ZERO, raio * 0.75, Color(cor, 0.12))
	for k in [[1.0, 2.0, 0.75], [1.16, 1.0, 0.40], [1.42, 1.0, 0.20]]:
		g.draw_arc(Vector2.ZERO, raio * float(k[0]), 0.0, TAU, 72, Color(E.OURO, float(k[2])), float(k[1]), true)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# forma: "" usa a skin equipada; "original", "alpha", "ponteiro"... mostra aquela
static func arte(g, cls: String, pe: Vector2, altura: float, t: float, forma := "") -> void:
	var tex := MINI.inteira(SPL.caminho_arte_rework(g, cls, forma))
	if tex == null:
		C.carregando(g, Rect2(pe - Vector2(60, altura * 0.6), Vector2(120, 40)))
		return
	var respira := sin(Time.get_ticks_msec() / 700.0) * 1.5
	var entra := SPL.ease_out(t / 0.25)
	if tex.get_width() > tex.get_height():
		# arte deitada (cena inteira): recorta como um quadro vertical, sem esticar
		var w := altura * 0.70
		var r := Rect2(pe.x - w * 0.5, pe.y - altura, w, altura)
		var fonte := Rect2()
		fonte.size = Vector2(tex.get_height() * w / altura, tex.get_height())
		fonte.position.x = (tex.get_width() - fonte.size.x) * 0.5
		g.draw_texture_rect_region(tex, r, fonte, Color(1, 1, 1, entra))
		g.draw_rect(r, E.LINHA, false, 1.0)
		return
	SPL.draw_rework(g, cls, pe.x, pe.y + respira, altura, false, entra, 0.0, forma, tex)
