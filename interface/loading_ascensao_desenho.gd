extends Node2D
# Desenho da loading do Ascension: santuário solar, etapa real e dica curta.

var tempo := 0.0
var etapa := "Preparando a arena"
var concluidas := 0
var total := 7
var erro := ""

func _draw() -> void:
	var vs := get_viewport_rect().size
	var c := vs * 0.5
	# céu e ilha
	for i in range(24):
		var y := vs.y * float(i) / 24.0
		draw_rect(Rect2(0, y, vs.x, vs.y / 24.0 + 1.0), Color(0.025 + i * 0.002, 0.035 + i * 0.002, 0.08 + i * 0.003))
	draw_circle(c + Vector2(0, 72), 168.0, Color(0.05, 0.35, 0.42, 0.55))
	draw_circle(c + Vector2(0, 64), 142.0, Color(0.93, 0.86, 0.72))
	draw_circle(c + Vector2(0, 64), 108.0, Color(0.98, 0.93, 0.82))
	# símbolo solar girando devagar
	var sol := c + Vector2(0, 58)
	for i in range(12):
		var a := tempo * 0.25 + TAU * float(i) / 12.0
		var d := Vector2(cos(a), sin(a))
		draw_line(sol + d * 42.0, sol + d * 68.0, Color(0.85, 0.62, 0.22), 5.0)
	draw_arc(sol, 38.0, 0.0, TAU, 48, Color(0.85, 0.62, 0.22), 5.0)
	draw_circle(sol, 13.0, Color(0.72, 0.16, 0.2))
	# templos simples nas bordas
	for lado in [-1.0, 1.0]:
		var base := c + Vector2(lado * 230.0, 96.0)
		draw_rect(Rect2(base.x - 42, base.y - 58, 84, 58), Color(0.96, 0.9, 0.78))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-54, -58), base + Vector2(0, -96), base + Vector2(54, -58)]), Color(0.72, 0.3, 0.2))
		draw_rect(Rect2(base.x - 3, base.y - 122, 6, 30), Color(0.85, 0.62, 0.22))
		draw_colored_polygon(PackedVector2Array([base + Vector2(3, -122), base + Vector2(34, -114), base + Vector2(3, -104)]), Color(0.72, 0.16, 0.2))
	var fonte := ThemeDB.fallback_font
	draw_string(fonte, Vector2(0, c.y - 150.0), "ASCENSÃO", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 44, Color(0.98, 0.93, 0.82))
	draw_string(fonte, Vector2(0, c.y - 118.0), etapa, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 19, Color(0.82, 0.86, 0.95))
	# barra por etapas reais
	var largura := minf(520.0, vs.x - 80.0)
	var r := Rect2(c.x - largura * 0.5, c.y + 196.0, largura, 12.0)
	draw_rect(r, Color(0, 0, 0, 0.65))
	var frac := clampf(float(concluidas) / float(maxi(1, total)), 0.0, 1.0)
	if frac > 0.0:
		draw_rect(Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), Color(0.94, 0.7, 0.29))
	for i in range(total + 1):
		var x := r.position.x + r.size.x * float(i) / float(maxi(1, total))
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0.03, 0.04, 0.08), 2.0)
	draw_string(fonte, Vector2(0, r.end.y + 28.0), "%d de %d etapas" % [concluidas, total], HORIZONTAL_ALIGNMENT_CENTER, vs.x, 14, Color(0.72, 0.76, 0.88))
	var dica := "Parede bloqueia visão e projétil. Use o mapa para emboscar."
	if erro != "":
		dica = erro
	draw_string(fonte, Vector2(40, vs.y - 34.0), dica, HORIZONTAL_ALIGNMENT_CENTER, vs.x - 80.0, 14, Color(0.9, 0.82, 0.62))
