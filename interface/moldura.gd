extends RefCounted
# FOTO REDONDA E MOLDURA nítidas em qualquer tamanho: a arte grande é reduzida uma vez para o
# número exato de pixels em que aparece na tela, e a foto já sai recortada em círculo.
# Quem usa: interface/ui.gd (hub, sala e placar). As medidas vêm de data/colecao.json.

const LIMITE := 160          # imagens guardadas; passou disso, recomeça
static var _prontas := {}


## Quantos pixels de tela vale 1 unidade do desenho agora.
static func escala(g: CanvasItem) -> float:
	if not g.is_inside_tree():
		return 1.0
	return maxf(0.1, (g.get_viewport().get_final_transform() * g.get_global_transform_with_canvas()).get_scale().x)


## Arte inteira reduzida para "lado" unidades de largura.
static func reduzida(g: CanvasItem, tex: Texture2D, chave: String, lado: float) -> Texture2D:
	return _pedir(tex, chave, Rect2(Vector2.ZERO, tex.get_size()), int(roundf(lado * escala(g))), false)


## Pedaço "src" da textura recortado num círculo de "lado" unidades de diâmetro.
static func redonda(g: CanvasItem, tex: Texture2D, chave: String, src: Rect2, lado: float) -> Texture2D:
	return _pedir(tex, chave, src, int(roundf(lado * escala(g))), true)


static func _pedir(tex: Texture2D, chave: String, src: Rect2, px: int, redondo: bool) -> Texture2D:
	px = clampi(px, 4, 1024)
	var id := "%s|%d|%s|%s" % [chave, px, redondo, src]
	if _prontas.has(id):
		return _prontas[id]
	var img := tex.get_image()
	if img == null or img.is_empty():
		return tex
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var corte := Image.create_empty(maxi(1, int(src.size.x)), maxi(1, int(src.size.y)), false, Image.FORMAT_RGBA8)
	corte.blit_rect(img, Rect2i(src), Vector2i.ZERO)   # fora da textura fica transparente
	corte.fix_alpha_edges()
	corte.resize(px, maxi(1, int(roundf(px * src.size.y / src.size.x))), Image.INTERPOLATE_LANCZOS)
	if redondo:
		_arredondar(corte)
	if _prontas.size() >= LIMITE:
		_prontas.clear()
	_prontas[id] = ImageTexture.create_from_image(corte)
	return _prontas[id]


static func _arredondar(img: Image) -> void:
	var tam := Vector2(img.get_size())
	var raio := minf(tam.x, tam.y) * 0.5
	for y in img.get_height():
		for x in img.get_width():
			var dentro := clampf(raio - (Vector2(x + 0.5, y + 0.5) - tam * 0.5).length() + 0.5, 0.0, 1.0)
			if dentro < 1.0:
				var c := img.get_pixel(x, y)
				c.a *= dentro
				img.set_pixel(x, y, c)
