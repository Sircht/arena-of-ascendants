extends RefCounted

const MINI := preload("res://interface/hub/miniaturas.gd")
const UI := preload("res://interface/ui.gd")
const OURO := Color("#f5ce78")
const MARFIM := Color("#fff2d4")
const NOITE := Color("#050b18")
const BRONZE := Color("#a57c42")
const BOTAO := Rect2(400, 476, 160, 42)
static var gradientes := {}

static func degradado(c, r: Rect2, a: Color, b: Color, horizontal := false) -> void:
	var chave := [a, b, horizontal]
	if not gradientes.has(chave):
		var t := GradientTexture2D.new()
		t.gradient = Gradient.new()
		t.gradient.colors = PackedColorArray([a, b])
		t.fill_to = Vector2.RIGHT if horizontal else Vector2.DOWN
		t.width = 128
		t.height = 128
		gradientes[chave] = t
	c.draw_texture_rect(gradientes[chave], r, false)

static func fundo(c, r: Rect2, arte: Texture2D, anterior: Texture2D, mistura: float) -> void:
	c.draw_rect(r, NOITE)
	# As artes originais são recortes transparentes. Manter o cenário do hub
	# atrás delas e nas margens, sem esticar o personagem.
	var fundo_hub := UI.tex_suave("res://assets/interface/hub/fundo-hub.png")
	if fundo_hub != null:
		var tam := fundo_hub.get_size()
		var zoom := maxf(r.size.x / tam.x, r.size.y / tam.y)
		c.draw_texture_rect(fundo_hub, Rect2(r.get_center() - tam * zoom / 2, tam * zoom), false, Color(0.55, 0.61, 0.74))
	for tex in [anterior, arte]:
		if tex == null:
			continue
		var tam: Vector2 = tex.get_size()
		var s := minf(r.size.x / tam.x, r.size.y / tam.y)
		var dest := Rect2(r.get_center() - tam * s / 2, tam * s)
		var alpha := 1.0
		if anterior != null and arte != null:
			alpha = mistura if tex == arte else 1.0 - mistura
		var foco := MINI.rosto(tex.resource_path)
		if foco.x > 0.0:
			c.draw_texture_rect_region(tex, r, MINI.enquadrar(tam, r.size, foco), Color(Color.WHITE, alpha))
		else:
			c.draw_texture_rect(tex, dest, false, Color(Color.WHITE, alpha))
	var zero := Color(NOITE, 0)
	var sombra := Color(NOITE, 0.88)
	var w := r.size.x * 0.30
	degradado(c, Rect2(r.position, Vector2(w, r.size.y)), sombra, zero, true)
	degradado(c, Rect2(r.end.x - w, r.position.y, w, r.size.y), zero, sombra, true)
	degradado(c, Rect2(r.position + Vector2(0, r.size.y * 0.40), r.size * Vector2(1, 0.60)), zero, NOITE)

static func texto(c, nome: String, centro: Vector2, tamanho: int, largura: float, cor := MARFIM) -> void:
	var f := UI.title_font()
	while tamanho > 11 and f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
		tamanho -= 1
	var p := centro - Vector2(largura / 2, 0)
	if cor != NOITE:
		c.draw_string_outline(f, p, nome, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, 3, Color(NOITE, 0.88))
	c.draw_string(f, p, nome, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, cor)

static func contorno(r: Rect2, d: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([a + Vector2(d,0), Vector2(b.x-d,a.y), Vector2(b.x,a.y+d),
		b - Vector2(0,d), b - Vector2(d,0), Vector2(a.x+d,b.y), Vector2(a.x,b.y-d), a + Vector2(0,d), a + Vector2(d,0)])

static func cartao(c, r: Rect2, dados: Dictionary, ativo: bool, hover: bool) -> void:
	if ativo:
		r = r.grow(3)
		r.position.y -= 2
	var pol := contorno(r, 7)
	var tex: Texture2D = dados.arte
	c.draw_colored_polygon(pol, NOITE)
	if tex != null:
		var uv := PackedVector2Array()
		var tam := tex.get_size()
		var escala := maxf(r.size.x / tam.x, r.size.y / tam.y) * 1.85
		var area := r.size / escala / tam
		var origem := (Vector2(dados.foco) - area * Vector2(0.5, 0.34)).clamp(Vector2.ZERO, Vector2.ONE - area)
		for p in pol:
			uv.append(origem + (p - r.position) / r.size * area)
		c.draw_colored_polygon(pol, Color.WHITE if dados.livre else Color(0.38,0.42,0.52), uv, tex)
	degradado(c, Rect2(r.position + Vector2(0, 29), r.size - Vector2(0, 29)), Color(NOITE,0), NOITE)
	if ativo:
		c.draw_polyline(pol, Color(OURO,0.20), 8, true)
		c.draw_polyline(contorno(r.grow(-2), 6), BRONZE, 1, true)
	c.draw_polyline(pol, OURO if ativo or hover else BRONZE, 2 if ativo else 1, true)
	texto(c, dados.nome, Vector2(r.get_center().x, r.end.y - 7), 13, r.size.x - 12)
	if ativo:
		var p := Vector2(r.end.x - 9, r.position.y + 7)
		var selo := contorno(Rect2(p - Vector2(10,10), Vector2(20,20)), 9)
		c.draw_colored_polygon(selo, NOITE)
		c.draw_polyline(selo, OURO, 2, true)
		c.draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,3),p+Vector2(5,-3)]), OURO, 2, true)
	elif not dados.livre:
		var p := r.get_center() - Vector2(0,7)
		c.draw_arc(p, 5, PI, TAU, 16, MARFIM, 2, true)
		c.draw_rect(Rect2(p - Vector2(7,0), Vector2(14,10)), MARFIM)

static func confirmar(c, hover: bool, pronto: bool) -> void:
	var r := BOTAO
	for lado in [-1, 1]:
		var p := r.get_center() + Vector2(lado * 89, 0)
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4),p+Vector2(-4,0)]), OURO)
	var pol := contorno(r, 11)
	c.draw_polyline(pol, Color(OURO, 0.32 if hover else 0.12), 9, true)
	var cores := PackedColorArray()
	for p in pol:
		cores.append(Color("#ffeab0").lerp(Color("#bf802a"), (p.y-r.position.y)/r.size.y))
	c.draw_polygon(pol, cores)
	c.draw_polyline(pol, OURO, 2, true)
	c.draw_polyline(contorno(r.grow(-3), 9), BRONZE, 1, true)
	texto(c, "AGUARDANDO" if pronto else "CONFIRMAR", Vector2(480,505), 20, 136, NOITE)
