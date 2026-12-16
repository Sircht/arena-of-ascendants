extends Control
# BASE DAS TELAS MODULARES (seleção de herói, carregamento versus, fim de partida).
# Mesmo jeito da tela de login (interface/tela_login.gd):
# - cada peça é um PNG separado, com nome em português, numa pasta de assets/interface/<tela>/;
# - posição e tamanho de cada peça ficam num JSON de layout em data/ (pixels de uma tela 1920x1080);
# - os textos ficam num JSON de textos em data/, com "pt" e "en".
# A tela de verdade é escalada sem distorcer; peças com "ancora" grudam num canto.
# Esta base só sabe ler o layout, carregar as peças e desenhar texto, PNG e PNG esticado.

const REF := Vector2(1920.0, 1080.0)
const IDIOMA := preload("res://interface/idioma.gd")

var g                       # o jogo (main.gd)
var arq_layout := ""
var arq_textos := ""
var L := {}
var T := {}
var k := 1.0                # escala tela real / 1920x1080
var base := Vector2.ZERO    # onde o quadro 1920x1080 começa
var alvos := {}             # id -> Rect2 clicável (refeito a cada desenho)
var hover := ""
var _tex := {}
var _fonte := {}


func _init(jogo = null, layout := "", textos := "") -> void:
	g = jogo
	arq_layout = layout
	arq_textos = textos
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	carregar_dados()


func carregar_dados() -> void:
	L = ler_json(arq_layout)
	T = ler_json(arq_textos)
	_tex.clear()
	_fonte.clear()


static func ler_json(p: String) -> Dictionary:
	if p == "":
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(p)) != OK or not (j.data is Dictionary):
		push_warning("tela modular: não abriu " + p)
		return {}
	return j.data


# ---------------------------------------------------------------- textos
func idioma() -> String:
	var lang := "pt"
	if g != null and g.get("settings") is Dictionary:
		lang = str(g.settings.get("idioma", "pt"))
	return lang if T.has(lang) else "pt"


func tx(chave: String) -> String:
	var d: Dictionary = T.get(idioma(), {})
	if d.has(chave):
		return str(d[chave])
	return str(T.get("pt", {}).get(chave, chave))


# ---------------------------------------------------------------- layout
func recalcular() -> void:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		s = REF
	k = minf(s.x / REF.x, s.y / REF.y)
	base = ((s - REF * k) * 0.5).round()


func peca(nome: String) -> Dictionary:
	var d = L.get(nome, {})
	return d if d is Dictionary else {}


func visivel(nome: String) -> bool:
	return not peca(nome).is_empty() and bool(peca(nome).get("visivel", true))


func ponto(d: Dictionary, desloc := Vector2.ZERO) -> Vector2:
	var p := Vector2(float(d.get("x", 0)), float(d.get("y", 0))) + desloc
	match str(d.get("ancora", "centro")):
		"superior_direito":
			return Vector2(size.x - (REF.x - p.x) * k, p.y * k)
		"superior_esquerdo":
			return Vector2(p.x * k, p.y * k)
		"inferior_esquerdo":
			return Vector2(p.x * k, size.y - (REF.y - p.y) * k)
		"inferior_direito":
			return Vector2(size.x - (REF.x - p.x) * k, size.y - (REF.y - p.y) * k)
	return base + p * k


func rect_de(d: Dictionary, tex: Texture2D = null, desloc := Vector2.ZERO) -> Rect2:
	var w := float(d.get("largura", 100)) * k
	var h := float(d.get("altura", 0)) * k
	if h <= 0.0:
		h = w * (tex.get_height() / float(tex.get_width())) if tex != null and tex.get_width() > 0 else w
	return Rect2(ponto(d, desloc), Vector2(w, h))


## Peça pelo nome do arquivo (na pasta do layout) ou por caminho completo res://...
func textura(arquivo: String) -> Texture2D:
	if arquivo == "":
		return null
	if _tex.has(arquivo):
		return _tex[arquivo]
	var p := arquivo if arquivo.begins_with("res://") else str(L.get("pasta", "res://assets/interface/")).path_join(arquivo)
	var t: Texture2D = null
	if ResourceLoader.exists(p):
		t = load(p)
	elif FileAccess.file_exists(p):
		# peça nova ainda não importada pelo Godot: lê o arquivo direto
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	if t == null:
		push_warning("tela modular: faltou a peça " + p)
	_tex[arquivo] = t
	return t


func fonte(tipo: String) -> Font:
	if not _fonte.has(tipo):
		var p := str(L.get("fontes", {}).get(tipo, ""))
		var f: Font = load(p) if p != "" and ResourceLoader.exists(p) else null
		_fonte[tipo] = f if f != null else ThemeDB.fallback_font
	return _fonte[tipo]


func cor(nome: String, padrao := Color.WHITE) -> Color:
	var c = L.get("cores", {}).get(nome, "")
	return Color.from_string(str(c), padrao) if str(c) != "" else padrao


func num(nome: String, chave: String, padrao: float) -> float:
	return float(peca(nome).get(chave, padrao))


# ---------------------------------------------------------------- desenho
## Fundo que cobre a tela toda sem distorcer (corta as sobras) + véu escuro por cima.
func fundo_cobrir(t: Texture2D, veu: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.08))
	if t != null:
		var ts := Vector2(t.get_width(), t.get_height())
		var esc := maxf(size.x / ts.x, size.y / ts.y)
		var tam := ts * esc
		draw_texture_rect(t, Rect2((size - tam) * 0.5, tam), false)
	if veu.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), veu)


## Desenha a peça `nome` do layout (arquivo + x/y/largura). Devolve o retângulo usado.
func peca_png(nome: String, mod := Color.WHITE, desloc := Vector2.ZERO, arquivo := "") -> Rect2:
	if not visivel(nome):
		return Rect2()
	var d := peca(nome)
	var t := textura(arquivo if arquivo != "" else str(d.get("arquivo", "")))
	var r := rect_de(d, t, desloc)
	if t != null:
		var m := Color(mod.r, mod.g, mod.b, mod.a * float(d.get("opacidade", 1.0)))
		if d.has("altura") and bool(d.get("esticar_meio", true)):
			fatiado(t, r, m)
		else:
			draw_texture_rect(t, r, false, m)
	return r


## PNG esticado só no meio (as pontas não deformam). Bom para botões, faixas e barras.
func fatiado(t: Texture2D, r: Rect2, mod: Color) -> void:
	if t == null:
		return
	var ts := Vector2(t.get_width(), t.get_height())
	var ponta := minf(ts.y * 0.5, ts.x * 0.5)
	var esc := r.size.y / ts.y
	var pw := ponta * esc
	if r.size.x <= pw * 2.0:
		draw_texture_rect(t, r, false, mod)
		return
	draw_texture_rect_region(t, Rect2(r.position, Vector2(pw, r.size.y)), Rect2(0, 0, ponta, ts.y), mod)
	draw_texture_rect_region(t, Rect2(r.position + Vector2(pw, 0), Vector2(r.size.x - pw * 2.0, r.size.y)), Rect2(ponta, 0, ts.x - ponta * 2.0, ts.y), mod)
	draw_texture_rect_region(t, Rect2(r.end.x - pw, r.position.y, pw, r.size.y), Rect2(ts.x - ponta, 0, ponta, ts.y), mod)


## Barra de progresso: fundo inteiro + recheio cortado na fração (sem esticar a ponta).
func barra(t_fundo: Texture2D, t_cheio: Texture2D, r: Rect2, frac: float, mod := Color.WHITE) -> void:
	fatiado(t_fundo, r, mod)
	frac = clampf(frac, 0.0, 1.0)
	if t_cheio == null or frac <= 0.0:
		return
	var ts := Vector2(t_cheio.get_width(), t_cheio.get_height())
	var w := r.size.x * frac
	draw_texture_rect_region(t_cheio, Rect2(r.position, Vector2(w, r.size.y)), Rect2(0, 0, ts.x * frac, ts.y), mod)


## Texto: tamanho em pixels de 1920x1080. alinhar: "esquerda", "centro", "direita". p = ponto de base (meio da altura).
func texto(s: String, p: Vector2, tamanho: float, c: Color, tipo := "texto", alinhar := "esquerda", sombra := true, largura := -1.0) -> Vector2:
	var f := fonte(tipo)
	var fs := maxi(6, int(round(tamanho * k)))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if largura > 0.0 and w > largura * k:
		# texto não cabe: diminui até caber (nome comprido de jogador)
		fs = maxi(6, int(fs * largura * k / w))
		w = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := p.x
	if alinhar == "centro":
		x -= w * 0.5
	elif alinhar == "direita":
		x -= w
	var y := p.y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
	if sombra:
		draw_string(f, Vector2(x, y) + Vector2(1, 1) * maxf(1.0, 2.0 * k), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7 * c.a))
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	return Vector2(w, fs)


## Texto de uma peça do layout (x, y, tamanho, alinhar, cor, fonte).
func texto_peca(nome: String, s: String, c_padrao := Color.WHITE, desloc := Vector2.ZERO) -> void:
	if not visivel(nome):
		return
	var d := peca(nome)
	var c := cor(str(d.get("cor", "")), c_padrao) if d.has("cor") else c_padrao
	texto(s, ponto(d, desloc), float(d.get("tamanho", 24)), c, str(d.get("fonte", "texto")), str(d.get("alinhar", "esquerda")), true, float(d.get("largura", -1)))


## Retrato do herói recortado da arte da seleção (assets/<classe>/selecao.png) num círculo.
## O recorte do rosto de cada herói fica em data/selecao_layout.json -> "retratos".
func retrato_circulo(cls: String, centro: Vector2, raio: float, mod := Color.WHITE, retratos := {}) -> void:
	var t: Texture2D = arte_heroi(cls)
	draw_circle(centro, raio, Color(0.03, 0.06, 0.16, mod.a))
	if t == null:
		return
	var src := recorte_rosto(cls, t, retratos)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var n := 40
	for i in n:
		var a := TAU * float(i) / float(n)
		var v := Vector2(cos(a), sin(a))
		pts.append(centro + v * raio)
		uvs.append((src.position + (v * 0.5 + Vector2(0.5, 0.5)) * src.size) / Vector2(t.get_width(), t.get_height()))
	var cores := PackedColorArray()
	cores.resize(n)
	cores.fill(mod)
	draw_polygon(pts, cores, uvs, t)


## Retrato do herói recortado num retângulo (faixas do versus).
func retrato_ret(cls: String, r: Rect2, mod := Color.WHITE, retratos := {}, espelhar := false) -> void:
	var t: Texture2D = arte_heroi(cls)
	draw_rect(r, Color(0.03, 0.06, 0.16, mod.a))
	if t == null:
		return
	var src := recorte_rosto(cls, t, retratos)
	# mantém a proporção do retângulo (corta o recorte quadrado)
	var asp := r.size.x / maxf(1.0, r.size.y)
	if asp > 1.0:
		src = Rect2(src.position.x, src.position.y + src.size.y * (1.0 - 1.0 / asp) * 0.5, src.size.x, src.size.y / asp)
	else:
		src = Rect2(src.position.x + src.size.x * (1.0 - asp) * 0.5, src.position.y, src.size.x * asp, src.size.y)
	if espelhar:
		draw_set_transform(Vector2(r.position.x * 2.0 + r.size.x, 0), 0.0, Vector2(-1, 1))
	draw_texture_rect_region(t, r, src, mod)
	if espelhar:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static var _arte := {}
static var _artes_padronizadas := {}

## Retrato padronizado (data/artes_padronizadas.json) para grade e foto de perfil.
## Atlas, pendente de padronizar, segue com selecao.png e o recorte antigo.
func arte_heroi(cls: String) -> Texture2D:
	if cls == "":
		return null
	if not _arte.has(cls):
		if _artes_padronizadas.is_empty():
			var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/artes_padronizadas.json"))
			_artes_padronizadas = d if d is Dictionary else {}
		var heroi: Dictionary = _artes_padronizadas.get("herois", {}).get(cls, {})
		var p := "" if bool(heroi.get("pendente_padronizar", false)) else str(heroi.get("retrato", ""))
		if p == "" or not ResourceLoader.exists(p):
			p = "res://assets/%s/selecao.png" % cls
		_arte[cls] = load(p) if ResourceLoader.exists(p) else null
	return _arte[cls]


func recorte_rosto(cls: String, t: Texture2D, retratos: Dictionary) -> Rect2:
	# retrato padronizado quadrado: recorte unico do JSON novo, igual para todos
	var heroi: Dictionary = _artes_padronizadas.get("herois", {}).get(cls, {})
	if not heroi.is_empty() and not bool(heroi.get("pendente_padronizar", false)):
		var rec: Array = _artes_padronizadas.get("recorte_retrato", [384, 360, 700])
		var lado := float(rec[2]) * float(t.get_width()) / 768.0
		return Rect2(float(rec[0]) * float(t.get_width()) / 768.0 - lado * 0.5, float(rec[1]) * float(t.get_height()) / 768.0 - lado * 0.5, lado, lado)
	var r: Array = retratos.get(cls, [])
	if r.size() >= 3:
		var lado := float(r[2])
		return Rect2(float(r[0]) - lado * 0.5, float(r[1]) - lado * 0.5, lado, lado)
	# sem recorte no layout: terço de cima, no meio
	var w := float(t.get_width())
	return Rect2(w * 0.35, 0.0, w * 0.3, w * 0.3)


func nome_heroi(cls: String) -> String:
	if g != null and g.get("CLS") is Dictionary and g.CLS.has(cls):
		return str(g.CLS[cls]["name"])
	return cls


## Imagem de perfil do jogador (Coleção). Sem imagem equipada: o retrato do herói dele.
func foto_perfil(icone: String, cls: String, centro: Vector2, raio: float, retratos := {}, mod := Color.WHITE) -> void:
	var COL = load("res://nucleo/colecao.gd")
	var heroi: String = COL.heroi_icone(icone) if icone != "" else ""
	var arte: String = COL.arte_icone(icone) if icone != "" else ""
	if arte != "" and ResourceLoader.exists(arte):
		var t: Texture2D = load(arte)
		draw_circle(centro, raio, Color(0.03, 0.06, 0.16, mod.a))
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 32:
			var a := TAU * float(i) / 32.0
			var v := Vector2(cos(a), sin(a))
			pts.append(centro + v * raio)
			uvs.append(v * 0.5 + Vector2(0.5, 0.5))
		var cs := PackedColorArray()
		cs.resize(32)
		cs.fill(mod)
		draw_polygon(pts, cs, uvs, t)
	else:
		retrato_circulo(heroi if heroi != "" else cls, centro, raio, mod, retratos)


# ---------------------------------------------------------------- pacote beta tester
## Textura de item da Coleção lendo o PNG direto do disco (como main.ui_tex): trocar a arte
## não depende de reimportar no Godot, e textura importada velha não vira quadradão branco.
func tex_item(id: String) -> Texture2D:
	if id == "":
		return null
	var COL = load("res://nucleo/colecao.gd")
	var arte: String = COL.arte_do_item(id)
	if arte == "":
		return null
	if _tex.has(arte):
		return _tex[arte]
	var t: Texture2D = null
	var full := ProjectSettings.globalize_path(arte)
	if FileAccess.file_exists(full):
		var img := Image.load_from_file(full)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	if t == null and ResourceLoader.exists(arte):
		t = load(arte)
	_tex[arte] = t
	return t


## Retângulos da moldura cabendo no slot quadrado da foto: [moldura, abertura].
func rects_moldura(id: String, centro: Vector2, raio: float) -> Array:
	var t := tex_item(id)
	if t == null:
		return []
	var COL = load("res://nucleo/colecao.gd")
	var ab: Array = COL.item_beta(id).get("abertura", [0, 0, 1, 1])
	var slot := Rect2(centro - Vector2.ONE * raio, Vector2.ONE * raio * 2.0)
	var tam_tex := Vector2(t.get_width(), t.get_height())
	var esc := minf(slot.size.x / tam_tex.x, slot.size.y / tam_tex.y)
	var tam := tam_tex * esc
	var frame := Rect2(slot.get_center() - tam * 0.5, tam)
	var abertura := Rect2(frame.position + Vector2(float(ab[0]), float(ab[1])) * tam,
		Vector2(float(ab[2]), float(ab[3])) * tam)
	return [frame, abertura]


## Foto quadrada na abertura da moldura (imagem de perfil ou retrato do herói).
func foto_quadrada(icone: String, cls: String, r: Rect2, retratos := {}, mod := Color.WHITE) -> void:
	var COL = load("res://nucleo/colecao.gd")
	var heroi: String = COL.heroi_icone(icone) if icone != "" else ""
	var arte: String = COL.arte_icone(icone) if icone != "" else ""
	if arte != "" and FileAccess.file_exists(ProjectSettings.globalize_path(arte)):
		var img := Image.load_from_file(ProjectSettings.globalize_path(arte))
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			draw_rect(r, Color(0.03, 0.06, 0.16, mod.a))
			draw_texture_rect(ImageTexture.create_from_image(img), r, false, mod)
			return
	retrato_ret(heroi if heroi != "" else cls, r, mod, retratos)


## Moldura equipada (Coleção) sobre a foto, cabendo no slot: substitui a moldura decorativa
## do layout só para quem equipou. Devolve true se desenhou (aí a decorativa não entra).
func moldura_circulo(id: String, centro: Vector2, raio: float, mod := Color.WHITE) -> bool:
	var rects := rects_moldura(id, centro, raio)
	if rects.is_empty():
		return false
	var frame: Rect2 = rects[0]
	draw_texture_rect(tex_item(id), frame, false, mod)
	# brilho animado suave na gema do topo (pulso de alfa pelo tempo da tela)
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 2.4)
	var gc := frame.position + Vector2(frame.size.x * 0.5, frame.size.y * 0.075)
	var gr := frame.size.x * (0.10 + 0.02 * pulso)
	draw_circle(gc, gr, Color(0.35, 0.85, 1.0, (0.10 + 0.10 * pulso) * mod.a))
	draw_circle(gc, gr * 0.45, Color(0.8, 0.98, 1.0, (0.12 + 0.14 * pulso) * mod.a))
	return true


## Adorno de nome equipado (Coleção) atrás do nome, no retângulo dado, sem esticar.
func adorno_atras(id: String, r: Rect2, mod := Color.WHITE) -> bool:
	var t := tex_item(id)
	if t == null:
		return false
	var esc := minf(r.size.x / t.get_width(), r.size.y / t.get_height())
	var tam := Vector2(t.get_width(), t.get_height()) * esc
	draw_texture_rect(t, Rect2(r.get_center() - tam * 0.5, tam), false, mod)
	return true


# ---------------------------------------------------------------- mouse
func alvo_em(p: Vector2) -> String:
	for id in alvos:
		if alvos[id].has_point(p):
			return id
	return ""


func estado_botao(id: String, ativo := true) -> Color:
	var e: Dictionary = L.get("estados_botao", {})
	if not ativo:
		var b := float(e.get("desativado_brilho", 0.55))
		return Color(b, b, b, float(e.get("desativado_opacidade", 0.7)))
	if hover == id:
		var hb := float(e.get("hover_brilho", 1.15))
		return Color(hb, hb, hb)
	return Color.WHITE
