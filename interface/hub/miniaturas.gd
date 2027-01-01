extends RefCounted
# IMAGENS DO HUB sem travar a tela: a arte é lida em segundo plano e, para os cartões,
# reduzida uma vez para o tamanho em que aparece. Enquanto não chega, devolve null e quem
# desenha mostra o estado "carregando". Nada é relido ao trocar de aba.

const NITIDEZ := 2.0        # pixels por unidade da base (1920x1080 usa 1,8)
static var _prontas := {}   # chave -> Texture2D (null = arte não existe)
static var _fila: Array = []


static var _rostos: Dictionary = {}


static func rosto(caminho: String, padrao := Vector2(-1, -1)) -> Vector2:
	if _rostos.is_empty():
		_rostos = JSON.parse_string(FileAccess.get_file_as_string("res://data/foco_selecao.json"))
	var chave := caminho.get_file()
	if chave == "cena.webp":
		chave = caminho.get_base_dir().get_file()
	# retrato_padronizado.png existe para todo heroi: a chave leva a pasta junto,
	# senao o foco de um vale para todos. Sem entrada com pasta, vale o nome solto.
	var com_pasta := caminho.get_base_dir().get_file() + "/" + chave
	var uv: Array = _rostos.get(com_pasta, _rostos.get(chave, []))
	return Vector2(uv[0], uv[1]) if uv.size() >= 2 and uv[0] > 0 and uv[0] < 1 else padrao


## Terceiro e quarto valores do foco, quando existem: zoom exato deste retrato
## e onde o centro do rosto fica na altura do cartão. Retrato com coroa alta
## precisa do rosto mais abaixo para a coroa não cortar.
static func _foco_extra(caminho: String, indice: int, padrao: float) -> float:
	rosto(caminho)
	var chave := caminho.get_file()
	var com_pasta := caminho.get_base_dir().get_file() + "/" + chave
	var uv: Array = _rostos.get(com_pasta, _rostos.get(chave, []))
	return float(uv[indice]) if uv.size() > indice else padrao


# Centraliza o rosto horizontalmente e mantém espaço acima da cabeça.
# Só amplia quando a borda da imagem impediria o alinhamento.
static func enquadrar(orig: Vector2, alvo: Vector2, uv: Vector2, centro := 0.5, zoom := 1.0, centro_y := 0.26) -> Rect2:
	var largura := minf(uv.x / centro, (1.0 - uv.x) / (1.0 - centro)) * orig.x
	var escala := minf(minf(orig.x / alvo.x, orig.y / alvo.y) / zoom, largura / alvo.x)
	var recorte := alvo * escala
	var canto := (orig * uv - recorte * Vector2(centro, centro_y)).clamp(Vector2.ZERO, orig - recorte)
	return Rect2(canto, recorte)


# arte recortada para cobrir "tam", com o foco (0..1) dizendo que parte fica no quadro
static func cartao(caminho: String, tam: Vector2, foco := Vector2(0.5, 0.3), zoom := 1.0) -> Texture2D:
	return _pedir(caminho, tam, foco, zoom)


# arte inteira, no tamanho original (herói grande, detalhe em tela cheia)
static func inteira(caminho: String) -> Texture2D:
	return _pedir(caminho, Vector2.ZERO, Vector2.ZERO, 1.0)


static func existe(caminho: String) -> bool:
	return caminho != "" and ResourceLoader.exists(caminho)


static func carregando() -> bool:
	return not _fila.is_empty()


static func _pedir(caminho: String, tam: Vector2, foco: Vector2, zoom: float) -> Texture2D:
	var chave := "%s|%d|%d|%.2f|%.2f|%.2f" % [caminho, int(tam.x), int(tam.y), foco.x, foco.y, zoom]
	if _prontas.has(chave):
		return _prontas[chave]
	if not existe(caminho):
		_prontas[chave] = null
		return null
	for item in _fila:
		if item["chave"] == chave:
			return null
	_fila.append({"chave": chave, "caminho": caminho, "tam": tam, "foco": foco, "zoom": zoom, "pediu": false})
	return null


# um passo por quadro: no máximo uma arte nova fica pronta de cada vez
static func passo() -> void:
	for i in range(mini(_fila.size(), 4)):
		var item: Dictionary = _fila[i]
		if not item["pediu"]:
			item["pediu"] = true
			if ResourceLoader.load_threaded_request(item["caminho"]) != OK:
				_prontas[item["chave"]] = null
				_fila.remove_at(i)
				return
	for i in range(mini(_fila.size(), 4)):
		var item: Dictionary = _fila[i]
		var estado := ResourceLoader.load_threaded_get_status(item["caminho"])
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var tex: Texture2D = null
		if estado == ResourceLoader.THREAD_LOAD_LOADED:
			tex = ResourceLoader.load_threaded_get(item["caminho"]) as Texture2D
		else:
			tex = load(item["caminho"]) as Texture2D   # outro pedido já tinha buscado esta arte
		_prontas[item["chave"]] = _reduzir(tex, item) if tex != null and item["tam"] != Vector2.ZERO else tex
		_fila.remove_at(i)
		return


static func _reduzir(tex: Texture2D, item: Dictionary) -> Texture2D:
	var img := tex.get_image()
	if img == null or img.is_empty():
		return tex
	if img.is_compressed():
		img.decompress()
	var alvo: Vector2 = item["tam"]
	var orig := Vector2(img.get_size())
	var esc := minf(orig.x / alvo.x, orig.y / alvo.y) / maxf(0.1, float(item["zoom"]))
	var rec := (alvo * esc).min(orig)
	var foco: Vector2 = item["foco"]
	var canto := ((orig - rec) * foco).floor()
	var uv := rosto(item["caminho"])
	if uv.x > 0.0:
		var quadro := enquadrar(orig, alvo, uv, 0.5, _foco_extra(item["caminho"], 2, float(item["zoom"])), _foco_extra(item["caminho"], 3, 0.26))
		canto = quadro.position.floor()
		rec = quadro.size
	var corte := img.get_region(Rect2i(Vector2i(canto), Vector2i(rec)))
	corte.clear_mipmaps()
	corte.convert(Image.FORMAT_RGBA8)
	corte.fix_alpha_edges()
	var px := Vector2i((alvo * NITIDEZ).round())
	while corte.get_width() > px.x * 2 and corte.get_height() > px.y * 2:
		corte.shrink_x2()
	if corte.get_width() > px.x:
		corte.resize(px.x, px.y, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(corte)
