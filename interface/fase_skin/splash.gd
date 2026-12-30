extends RefCounted
# SPLASH da fase de skin: arte de cena inteira cobrindo a tela, sem faixa
# preta e sem esticar, enquadrada pelo foco e destino de cada skin
# (interface/fase_skin/dados.gd, data/fase_skin.json). Por cima vão os
# gradientes modulares e a vinheta em azul noite, para a HUD respirar sem
# retângulo chapado e sem gradiente sobre o rosto.
#
# Textura: recurso importado quando existe, leitura direta do arquivo como
# reserva (arte nova ainda sem .import, como assets/war/arte_valeron_alpha.webp,
# devolve nulo no load fora do cache importado). Cache por caminho, uma
# leitura só, trocar de skin não carrega textura grande a cada clique.

const TEMA := preload("res://interface/fase_skin/tema.gd")

static var _tex := {}


static func textura(caminho: String) -> Texture2D:
	if caminho == "":
		return null
	if _tex.has(caminho):
		return _tex[caminho]
	var t: Texture2D = null
	if ResourceLoader.exists(caminho):
		t = load(caminho) as Texture2D
	if t == null and FileAccess.file_exists(caminho):
		var img := Image.load_from_file(ProjectSettings.globalize_path(caminho))
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	if t == null:
		push_warning("fase de skin: não carregou a splash " + caminho)
	_tex[caminho] = t
	return t


## Retângulo de destino da arte cobrindo "tela": escala pelo maior lado
## (nunca deforma, nunca deixa faixa), foco da arte sobre o destino da tela,
## preso para a arte sempre cobrir a tela inteira.
static func retangulo(tex: Texture2D, tela: Rect2, enq: Dictionary, zoom_extra := 1.0) -> Rect2:
	var tam_tex := Vector2(tex.get_width(), tex.get_height())
	var esc := maxf(tela.size.x / tam_tex.x, tela.size.y / tam_tex.y)
	esc *= maxf(1.0, float(enq.get("zoom", 1.0))) * maxf(1.0, zoom_extra)
	var tam := tam_tex * esc
	var foco: Vector2 = enq.get("foco", Vector2(0.5, 0.3))
	var destino: Vector2 = enq.get("destino", Vector2(0.5, 0.24))
	var pos := tela.position + destino * tela.size - foco * tam
	pos.x = clampf(pos.x, tela.end.x - tam.x, tela.position.x)
	pos.y = clampf(pos.y, tela.end.y - tam.y, tela.position.y)
	return Rect2(pos, tam)


## Uma camada de splash com alfa, para a troca entre skins cruzar suave.
static func desenhar_camada(canvas, tex: Texture2D, tela: Rect2, enq: Dictionary,
		alfa := 1.0, zoom_extra := 1.0) -> void:
	if tex == null:
		# arte faltando não vira tela preta: azul noite com brilho da cor da skin
		var destaque: Color = enq.get("destaque", TEMA.OURO)
		canvas.draw_rect(tela, Color(TEMA.NOITE, alfa))
		for i in 6:
			var raio := tela.size.y * (0.62 - float(i) * 0.085)
			canvas.draw_circle(tela.position + Vector2(tela.size.x * 0.5, tela.size.y * 0.34),
				raio, Color(destaque, alfa * (0.018 + float(i) * 0.008)))
		return
	canvas.draw_texture_rect(tex, retangulo(tex, tela, enq, zoom_extra), false,
		Color(1.0, 1.0, 1.0, alfa))


## Brilho suave da cor de destaque atrás do herói, sem lavar a arte.
static func desenhar_brilho(canvas, tela: Rect2, enq: Dictionary, alfa := 1.0) -> void:
	var destaque: Color = enq.get("destaque", TEMA.OURO)
	var destino: Vector2 = enq.get("destino", Vector2(0.5, 0.24))
	var centro := tela.position + Vector2(destino.x * tela.size.x,
		(destino.y + 0.16) * tela.size.y)
	for i in 5:
		var raio := tela.size.y * (0.46 - float(i) * 0.07)
		canvas.draw_circle(centro, raio, Color(destaque, alfa * (0.012 + float(i) * 0.007)))


static func _gradiente(canvas, r: Rect2, cor_topo: Color, cor_base: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y),
		r.end, Vector2(r.position.x, r.end.y)])
	canvas.draw_polygon(pts, PackedColorArray([cor_topo, cor_topo, cor_base, cor_base]))


static func _gradiente_lateral(canvas, r: Rect2, cor_esq: Color, cor_dir: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y),
		r.end, Vector2(r.position.x, r.end.y)])
	canvas.draw_polygon(pts, PackedColorArray([cor_esq, cor_dir, cor_dir, cor_esq]))


## Gradientes e vinheta modulares sobre a splash, forças da direção:
## inferior começa em 52 por cento da altura e fecha em 82, laterais de
## 24 por cento da largura com 68, superior de 15 por cento com 24.
## O centro e o rosto ficam livres.
static func desenhar_gradientes(canvas, tela: Rect2) -> void:
	var p := tela.position
	var s := tela.size
	# inferior em duas camadas: a primeira assenta a arte, a segunda fecha
	# atrás de nomes, cartões e confirmar sem virar faixa chapada
	_gradiente(canvas, Rect2(p + Vector2(0.0, s.y * 0.52), Vector2(s.x, s.y * 0.48)),
		Color(TEMA.GRAD_INFERIOR, 0.0), Color(TEMA.GRAD_INFERIOR, 0.82))
	_gradiente(canvas, Rect2(p + Vector2(0.0, s.y * 0.70), Vector2(s.x, s.y * 0.30)),
		Color(TEMA.GRAD_INFERIOR, 0.0), Color(TEMA.GRAD_INFERIOR, 0.55))
	_gradiente_lateral(canvas, Rect2(p, Vector2(s.x * 0.24, s.y)),
		Color(TEMA.GRAD_LATERAL, 0.68), Color(TEMA.GRAD_LATERAL, 0.0))
	_gradiente_lateral(canvas, Rect2(p + Vector2(s.x * 0.76, 0.0), Vector2(s.x * 0.24, s.y)),
		Color(TEMA.GRAD_LATERAL, 0.0), Color(TEMA.GRAD_LATERAL, 0.68))
	_gradiente(canvas, Rect2(p, Vector2(s.x, s.y * 0.15)),
		Color(TEMA.GRAD_SUPERIOR, 0.24), Color(TEMA.GRAD_SUPERIOR, 0.0))
	# sombras radiais só nos cantos superiores, fechando a vinheta
	for canto in [p, p + Vector2(s.x, 0.0)]:
		for i in 4:
			var raio := s.y * (0.34 - float(i) * 0.06)
			canvas.draw_circle(canto, raio, Color(TEMA.ABISSAL, 0.05))
