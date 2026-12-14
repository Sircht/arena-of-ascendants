# Caixa com dois cantos cortados na diagonal (cima-esquerda e baixo-direita): a "lâmina"
# que é a forma de todo o launcher. Serve de StyleBox para painéis, botões e menus.
@tool
extends StyleBox

var fundo := Color(0.05, 0.07, 0.14, 0.85)
var fundo_baixo := Color(0, 0, 0, 0)   # alfa 0 = cor única; senão degradê vertical
var borda := Color(0, 0, 0, 0)
var largura_borda := 1.0
var chanfro := 10.0


static func criar(cor_fundo: Color, cor_borda := Color(0, 0, 0, 0), corte := 10.0, margem := 10.0) -> StyleBox:
	var s = load("res://interface/estilo_chanfrado.gd").new()
	s.fundo = cor_fundo
	s.borda = cor_borda
	s.chanfro = corte
	s.content_margin_left = margem
	s.content_margin_right = margem
	s.content_margin_top = margem * 0.6
	s.content_margin_bottom = margem * 0.6
	return s


static func pontos(r: Rect2, c: float) -> PackedVector2Array:
	c = min(c, r.size.y * 0.5, r.size.x * 0.5)
	return PackedVector2Array([
		r.position + Vector2(c, 0), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y - c), r.end - Vector2(c, 0),
		Vector2(r.position.x, r.end.y), r.position + Vector2(0, c),
	])


func _draw(ci: RID, rect: Rect2) -> void:
	var pts := pontos(rect, chanfro)
	var cores := PackedColorArray()
	for p in pts:
		if fundo_baixo.a > 0.0:
			cores.append(fundo.lerp(fundo_baixo, (p.y - rect.position.y) / max(1.0, rect.size.y)))
		else:
			cores.append(fundo)
	RenderingServer.canvas_item_add_polygon(ci, pts, cores)
	if borda.a > 0.0 and largura_borda > 0.0:
		var linha := pts.duplicate()
		linha.append(pts[0])
		RenderingServer.canvas_item_add_polyline(ci, linha, PackedColorArray([borda]), largura_borda, true)
