extends RefCounted
# PALCO: herói grande no Jogar e em Personagens. A arte vem de data/artes_padronizadas.json e
# data/skins_*.json (trocar o arquivo troca aqui) e é lida em segundo plano.

const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const UI := preload("res://interface/ui.gd")
const SPL := preload("res://interface/splash.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")


const PE_NO_CHAO := 9.0      # os recortes têm uma folga embaixo: desce para o pé pisar no círculo


# herói no palco. Arte recortada fica em pé no círculo; arte deitada (cena inteira) cobre o
# fundo até "fim", sem moldura, com sombra dos lados para os textos e painéis.
static func heroi(g, cls: String, pe: Vector2, altura: float, raio: float, fim: float, t: float, forma := "") -> void:
	var caminho := SPL.caminho_arte_rework(g, cls, forma)
	# Personagens pede a forma explicitamente. Preserve skins e formas sem cena própria.
	if forma == "original" or (cls == "aion" and forma == "tecelao"):
		var fundo := "res://assets/%s/cena.webp" % cls
		if ResourceLoader.exists(fundo):
			caminho = fundo
	var tex := MINI.inteira(caminho)
	if tex != null and tex.get_width() > tex.get_height():
		var tela := Rect2(-g.scr_off.x, 62.0, g.scr_size.x, fim - 62.0)
		# splash base: o centro do heroi na arte (data/splash_base.json) fica no pe,
		# para rosto e arma nao cortarem quando o heroi nao esta no meio da cena
		var foco := Vector2(0.5, 0.3)
		if caminho.ends_with("/cena.webp"):
			var f: Array = _foco_base(cls)
			if f.size() >= 2:
				foco = Vector2(float(f[0]), float(f[1]))
		cena(g, tex, tela, pe.x, SPL.ease_out(t / 0.25), foco)
		for lado in [tela.position.x, tela.end.x]:
			var meio: float = lerpf(lado, pe.x, 0.86)
			g.draw_polygon(PackedVector2Array([Vector2(lado, tela.position.y), Vector2(meio, tela.position.y), Vector2(meio, tela.end.y), Vector2(lado, tela.end.y)]),
				PackedColorArray([Color(E.NOITE, 0.95), Color(E.NOITE, 0.0), Color(E.NOITE, 0.0), Color(E.NOITE, 0.95)]))
		return
	chao(g, cls, pe, raio)
	arte(g, cls, pe, altura, t, forma)


static var _splash_base := {}


## Centro do heroi na splash base (data/splash_base.json), [x, y] em fracao da arte.
static func _foco_base(cls: String) -> Array:
	if _splash_base.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/splash_base.json"))
		_splash_base = d if d is Dictionary else {}
	return _splash_base.get("foco", {}).get(cls, [])


# cena que cobre "tela" cortando a sobra, sem deformar. O ponto "foco" da arte
# (centro do heroi) fica em "centro_x", sem passar da borda da arte.
static func cena(g, tex: Texture2D, tela: Rect2, centro_x: float, alfa := 1.0, foco := Vector2(0.5, 0.3)) -> void:
	var metade := maxf(centro_x - tela.position.x, tela.end.x - centro_x)
	var esc := maxf(metade * 2.0 / tex.get_width(), tela.size.y / tex.get_height())
	var fonte := tela.size / esc
	var x := clampf(tex.get_width() * foco.x - (centro_x - tela.position.x) / esc, 0.0, maxf(0.0, tex.get_width() - fonte.x))
	var y := clampf(tex.get_height() * foco.y - fonte.y * 0.35, 0.0, maxf(0.0, tex.get_height() - fonte.y))
	g.draw_texture_rect_region(tex, tela, Rect2(Vector2(x, y), fonte), Color(1, 1, 1, alfa))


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
	SPL.draw_rework(g, cls, pe.x, pe.y + PE_NO_CHAO + respira, altura, false, entra, 0.0, forma, tex)
