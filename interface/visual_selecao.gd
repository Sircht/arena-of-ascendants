extends RefCounted
## Linguagem visual compartilhada pelo draft solo e pela sala.
const V := preload("res://interface/skins/visual.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const PALCO := preload("res://interface/hub/palco.gd")
const UI := preload("res://interface/ui.gd")
const OURO := Color("#e7c17b")
const AZUL := Color("#081425")

static var _focos: Dictionary = {}

static func foco(cls: String) -> Vector2:
	if _focos.is_empty():
		_focos = JSON.parse_string(FileAccess.get_file_as_string("res://data/foco_selecao.json"))
	var uv: Array = _focos.get(cls, [0.5,0.25])
	return Vector2(uv[0],uv[1])

static func painel(c, r: Rect2, cor: Color) -> void:
	V.degradado(c, r, Color("#10243aeb"), Color("#050e1ceb"))
	c.draw_line(r.position, Vector2(r.end.x,r.position.y), cor, 1)
	c.draw_line(Vector2(r.position.x,r.end.y), r.end, Color(cor,0.35), 1)

static func fundo(c, tela: Rect2, cls: String, centro: Vector2, raio: float, tempo: float) -> bool:
	MINI.passo()
	var path := "res://assets/%s/cena.webp" % cls
	var tex := MINI.inteira(path) if cls != "" else null
	c.draw_rect(tela, AZUL)
	var ceu := UI.tex_suave("res://assets/interface/hub/fundo-hub.png")
	if ceu != null:
		c.draw_texture_rect(ceu,tela,false,Color(0.34,0.44,0.60,0.55))
	var inicio := centro.x - raio * 1.46
	var area := Rect2(inicio, tela.position.y, tela.end.x - inicio, tela.size.y)
	if tex != null:
		var uv := foco(cls)
		PALCO.cena(c, tex, area, centro.x, smoothstep(0.0,0.22,tempo), uv)
	V.degradado(c, Rect2(area.position, Vector2(raio * 0.93,area.size.y)), AZUL, Color(AZUL,0), true)
	V.degradado(c, Rect2(tela.position, tela.size * Vector2(1,0.23)), Color(V.NOITE,0.64), Color(V.NOITE,0))
	V.degradado(c, Rect2(tela.position + tela.size * Vector2(0,0.43), tela.size * Vector2(1,0.57)), Color(V.NOITE,0), V.NOITE)
	for angulo in [-0.92, PI - 0.92]:
		c.draw_arc(centro, raio, angulo, angulo + 1.84, 90, Color(OURO,0.84), 1.4,true)
		c.draw_arc(centro, raio * 0.97, angulo+0.08, angulo + 1.76, 90, Color(OURO,0.36), 1,true)
		for i in 37:
			var v := Vector2.from_angle(angulo + i * 0.05)
			c.draw_line(centro + v * raio, centro + v * raio * (1.045 if i % 6 == 0 else 1.018), Color(OURO,0.52),1,true)
	return tex != null

static func retrato(c, cls: String, r: Rect2, mod: Color) -> bool:
	var tex := UI.tex_suave("res://assets/colecao/avatares/%s.webp" % cls)
	if tex == null:
		return false
	var tam := tex.get_size()
	var fonte := r.size / maxf(r.size.x/tam.x, r.size.y/tam.y)
	c.draw_texture_rect_region(tex,r,Rect2((tam-fonte)*0.5,fonte),mod)
	return true

static func moldura(c, r: Rect2, sel: bool, hover: bool) -> void:
	var tom := V.MARFIM if sel else OURO if hover else Color("#867353")
	V.degradado(c,Rect2(r.position+r.size*Vector2(0,0.42),r.size*Vector2(1,0.58)),Color(V.NOITE,0),V.NOITE)
	c.draw_rect(r,tom,false,2 if sel else 1)
	if sel or hover:
		c.draw_rect(r.grow(2),Color(OURO,0.28),false,3)
		if not sel:
			return
		var p := Vector2(r.get_center().x,r.position.y)
		var d := r.size.x * 0.07
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(-d,0),p+Vector2(0,-d),p+Vector2(d,0),p+Vector2(0,d)]),OURO)
