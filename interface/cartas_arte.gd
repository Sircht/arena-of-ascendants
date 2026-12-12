extends RefCounted
# Regras e medidas da arte das cartas (assets/ui/cartas/<id>.png).
# Especificação v1.1: PNG 512x512 que é uma grade lógica de 128x128 ampliada 4x
# (cada pixel da grade = bloco 4x4 de uma cor só), pixel duro, no máximo 32 cores
# visíveis, alfa só 0 ou 255 e cantos transparentes. A fração na paleta comum dos
# 69 originais é só informativa e continua reportada, sem reprovar paleta própria.
# Quem usa: interface/ui_cards.gd (carregar em 128 e gerar a mini), o teste
# ferramentas/testes/teste_cartas_arte.gd e a ferramenta ferramentas/auditar_cartas.gd.
# Onde mudar os números: data/cartas_arte.json.

const CFG_PATH := "res://data/cartas_arte.json"
const GABARITO_PATH := "res://data/cartas_gabarito.json"
const PASTA := "res://assets/ui/cartas/"

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = _ler_json(CFG_PATH)
	return _cfg


static func gabarito() -> Dictionary:
	return _ler_json(GABARITO_PATH)


static func _ler_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


# lê o PNG direto do disco (não depende do .import do editor)
static func ler_png(id: String) -> Image:
	var path := PASTA + id + ".png"
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


# variante de microícone feita à mão: assets/ui/cartas/mini/<id>.png (32x32, alfa 0/255)
static func ler_mini(id: String) -> Image:
	var path := PASTA + "mini/" + id + ".png"
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


static func ids_com_mini() -> Array:
	var ids: Array = []
	var dir := DirAccess.open(PASTA + "mini/")
	if dir == null:
		return ids
	for f in dir.get_files():
		if f.get_extension().to_lower() == "png":
			ids.append(f.get_basename())
	return ids


static func ids_com_png() -> Array:
	var ids: Array = []
	var dir := DirAccess.open(PASTA)
	if dir == null:
		return ids
	for f in dir.get_files():
		if f.get_extension().to_lower() == "png":
			ids.append(f.get_basename())
	ids.sort()
	return ids


# ---------------------------------------------------------------- uso no jogo (rápido)
# Reduz a entrega 512 para a grade 128 sem perder nada (Nearest em blocos 4x4 é exato).
# Arte fora do padrão volta como veio (o teste é que barra).
static func para_grade_rapido(img: Image) -> Image:
	var g := int(cfg().get("grade", 128))
	var e := int(cfg().get("lado_entrega", 512))
	if img.get_width() == e and img.get_height() == e and e % g == 0:
		var r := img.duplicate() as Image
		r.resize(g, g, Image.INTERPOLATE_NEAREST)
		return r
	return img


# Mini para microícone: média de área 4x4 (alfa pré-multiplicado, sem franja escura)
# e alfa de volta para 0/255, para continuar com borda dura.
static func mini(img128: Image) -> Image:
	var lado := int(cfg().get("lado_mini", 32))
	var m := img128.duplicate() as Image
	m.convert(Image.FORMAT_RGBA8)
	m.premultiply_alpha()
	while m.get_width() > lado * 2:
		m.resize(m.get_width() / 2, m.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	m.resize(lado, lado, Image.INTERPOLATE_BILINEAR)
	for y in range(lado):
		for x in range(lado):
			var c := m.get_pixel(x, y)
			if c.a < 0.5:
				m.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				m.set_pixel(x, y, Color(c.r / c.a, c.g / c.a, c.b / c.a, 1.0))
	return m


# ---------------------------------------------------------------- validação (lenta, só ferramentas)
# Devolve a grade 128 se a imagem é 512 com blocos 4x4 uniformes; senão null.
static func para_grade_conferido(img: Image) -> Image:
	var g := int(cfg().get("grade", 128))
	var e := int(cfg().get("lado_entrega", 512))
	if img.get_width() != e or img.get_height() != e:
		return null
	var k := e / g
	var out := Image.create(g, g, false, Image.FORMAT_RGBA8)
	for gy in range(g):
		for gx in range(g):
			var c0 := img.get_pixel(gx * k, gy * k)
			for dy in range(k):
				for dx in range(k):
					if img.get_pixel(gx * k + dx, gy * k + dy) != c0:
						return null
			out.set_pixel(gx, gy, c0)
	return out


# cor -> balde de 5 bits por canal (32768 baldes), para conferir paleta sem laço caro
static func balde(c: Color) -> int:
	return (c.r8 >> 3) << 10 | (c.g8 >> 3) << 5 | (c.b8 >> 3)


static func luminancia(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


# Medidas de uma arte em grade 128 (ver data/cartas_gabarito.json para as faixas dos 69).
static func metricas(img: Image) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var cores := {}
	var baldes := {}
	var opacos := 0
	var alfa_parcial := 0
	var soma_l := 0.0
	var soma_l2 := 0.0
	var borda := 0
	var borda_escura := 0
	var orfaos := 0
	var minx := w
	var miny := h
	var maxx := -1
	var maxy := -1
	var sx := 0.0
	var sy := 0.0
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			var a := c.a8
			if a != 0 and a != 255:
				alfa_parcial += 1
			if a < 128:
				continue
			opacos += 1
			cores[c.to_rgba32()] = true
			baldes[balde(c)] = true
			var l := luminancia(c)
			soma_l += l
			soma_l2 += l * l
			minx = mini_i(minx, x)
			miny = mini_i(miny, y)
			maxx = maxi(maxx, x)
			maxy = maxi(maxy, y)
			sx += x
			sy += y
			var na_borda := false
			var igual_vizinho := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					na_borda = true
					continue
				var v := img.get_pixel(nx, ny)
				if v.a8 < 128:
					na_borda = true
				elif v == c:
					igual_vizinho = true
			if na_borda:
				borda += 1
				if l < 0.25:
					borda_escura += 1
			if not igual_vizinho:
				orfaos += 1
	var n := maxi(1, opacos)
	var media := soma_l / n
	var cantos_nao_transparentes := 0
	for p in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		if img.get_pixel(p.x, p.y).a8 != 0:
			cantos_nao_transparentes += 1
	return {
		"lado": w,
		"cores": cores.size(),
		"alfa_parcial": alfa_parcial,
		"cantos_nao_transparentes": cantos_nao_transparentes,
		"ocupacao": float(opacos) / float(w * h),
		"preenche_caixa": float(opacos) / float(maxi(1, (maxx - minx + 1) * (maxy - miny + 1))),
		"centro_dx": (sx / n) / w - 0.5,
		"centro_dy": (sy / n) / h - 0.5,
		"luminancia": media,
		"contraste": sqrt(maxf(0.0, soma_l2 / n - media * media)),
		"borda_escura": float(borda_escura) / float(maxi(1, borda)),
		"orfaos": float(orfaos) / n,
		"_baldes": baldes.keys(),
	}


static func mini_i(a: int, b: int) -> int:
	return a if a < b else b


# fração dos pixels opacos cujo balde de cor está na paleta do gabarito (com vizinhança de 1 balde)
static func fracao_na_paleta(img: Image, paleta: Dictionary) -> float:
	var total := 0
	var dentro := 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a8 < 128:
				continue
			total += 1
			if _perto_da_paleta(c, paleta):
				dentro += 1
	return float(dentro) / float(maxi(1, total))


static func _perto_da_paleta(c: Color, paleta: Dictionary) -> bool:
	var r := c.r8 >> 3
	var g := c.g8 >> 3
	var b := c.b8 >> 3
	for dr in [-1, 0, 1]:
		for dg in [-1, 0, 1]:
			for db in [-1, 0, 1]:
				var rr: int = r + dr
				var gg: int = g + dg
				var bb: int = b + db
				if rr < 0 or gg < 0 or bb < 0 or rr > 31 or gg > 31 or bb > 31:
					continue
				if paleta.has(rr << 10 | gg << 5 | bb):
					return true
	return false
