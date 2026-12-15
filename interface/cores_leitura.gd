extends RefCounted
# Cores de leitura (data/cores_leitura.json), ordem de Christopher em
# 15/12/2026: nome proprio sempre verde, aliado sempre azul, inimigo sempre
# vermelho, em qualquer modo e cor de time. So o circulo e a seta abaixo do
# proprio jogador usam a cor do time (main.gd, cor_time_proprio).
# Daltonismo: forma junto da cor, circulo voce, quadrado aliado, triangulo
# inimigo, contorno escuro e miolo claro em toda marca.

const CAMINHO := "res://data/cores_leitura.json"
static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty() and FileAccess.file_exists(CAMINHO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		_cfg = d if d is Dictionary else {}
	return _cfg


# Relacao com quem a tela assiste: proprio, aliado ou inimigo.
static func relacao(g, m, is_player := false) -> String:
	if is_player or (g != null and g.has_method("visao_quem") and m == g.visao_quem()):
		return "proprio"
	if g != null and g.has_method("is_ally") and g.is_ally(m):
		return "aliado"
	return "inimigo"


static func cor_relacao(rel: String) -> Color:
	var reserva := {"proprio": "2ee66b", "aliado": "2f7bff", "inimigo": "ff2f45"}
	return Color.html(str(cfg().get(rel, {}).get("cor", reserva.get(rel, "ffffff"))))


static func cor(g, m, is_player := false) -> Color:
	return cor_relacao(relacao(g, m, is_player))


static func forma(rel: String) -> String:
	var reserva := {"proprio": "circulo", "aliado": "quadrado", "inimigo": "triangulo"}
	return str(cfg().get(rel, {}).get("forma", reserva.get(rel, "circulo")))


# Marca de forma com contorno escuro e miolo claro: le sem depender da cor.
static func desenhar_forma(g, rel: String, c: Vector2, raio := -1.0) -> void:
	var r := float(cfg().get("forma_raio_px", 5.0)) if raio < 0.0 else raio
	var col := cor_relacao(rel)
	var contorno := Color.html(str(cfg().get("contorno", "05070d")))
	var miolo := Color.html(str(cfg().get("miolo", "ffffff")))
	match forma(rel):
		"quadrado":
			g.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), contorno)
			g.draw_rect(Rect2(c - Vector2(r, r) * 0.78, Vector2(r, r) * 1.56), col)
			g.draw_rect(Rect2(c - Vector2(r, r) * 0.30, Vector2(r, r) * 0.60), miolo)
		"triangulo":
			var fora := PackedVector2Array([c + Vector2(0, -r * 1.15), c + Vector2(r, r * 0.85), c + Vector2(-r, r * 0.85)])
			g.draw_colored_polygon(fora, contorno)
			var dentro := PackedVector2Array()
			for p in fora:
				dentro.append(c + (p - c) * 0.76)
			g.draw_colored_polygon(dentro, col)
			g.draw_circle(c + Vector2(0, r * 0.18), r * 0.26, miolo)
		_:
			g.draw_circle(c, r, contorno)
			g.draw_circle(c, r * 0.78, col)
			g.draw_circle(c, r * 0.30, miolo)
