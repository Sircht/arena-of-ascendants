# Um cartão de notícia: imagem cortada na forma de lâmina, sombra embaixo, etiqueta,
# título e texto. Clicar emite "clicado" com o dicionário da notícia (link/acao).
extends Control

signal clicado(noticia: Dictionary)

const Tema := preload("res://interface/tema.gd")
const Estilo := preload("res://interface/estilo_chanfrado.gd")
const Textos := preload("res://nucleo/textos.gd")

var noticia: Dictionary = {}
var imagem: Texture2D

var _hover := 0.0
var _titulo: Label
var _texto: Label
var _etiqueta: Label


func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caixa.offset_left = 18
	caixa.offset_right = -18
	caixa.offset_bottom = -14
	caixa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caixa.add_theme_constant_override("separation", 2)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caixa)
	_etiqueta = Tema.rotulo("", 15, Tema.fonte_forte, Tema.cor("celeste"))
	_titulo = Tema.rotulo("", 25, Tema.fonte_titulo, Tema.cor("texto"))
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto = Tema.rotulo("", 17, Tema.fonte_texto, Color(Tema.cor("texto"), 0.78))
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.max_lines_visible = 2
	_texto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for l in [_etiqueta, _titulo, _texto]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(l)
	mouse_entered.connect(func(): set_process(true))
	mouse_exited.connect(func(): set_process(true))
	mostrar(noticia, imagem)


func mostrar(n: Dictionary, img: Texture2D) -> void:
	noticia = n
	imagem = img
	if _titulo == null:
		return
	_etiqueta.text = Textos.campo(n, "etiqueta")
	_etiqueta.visible = _etiqueta.text != ""
	_titulo.text = Textos.campo(n, "titulo")
	_texto.text = Textos.campo(n, "texto")
	tooltip_text = str(n.get("link", ""))
	queue_redraw()


func _process(delta: float) -> void:
	var alvo := 1.0 if get_global_rect().has_point(get_global_mouse_position()) else 0.0
	_hover = move_toward(_hover, alvo, delta * 5.0)
	queue_redraw()
	if _hover == alvo:
		set_process(false)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		clicado.emit(noticia)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c := 18.0
	var pts := Estilo.pontos(r, c)
	if imagem:
		# imagem "cobrindo" o cartão, com zoom leve no hover
		var ts := imagem.get_size()
		var escala := maxf(size.x / ts.x, size.y / ts.y) * (1.0 + 0.04 * _hover)
		var visivel := size / escala
		var origem := (ts - visivel) * 0.5
		var uvs := PackedVector2Array()
		for p in pts:
			uvs.append((origem + p / escala) / ts)
		draw_colored_polygon(pts, Color(1, 1, 1).lerp(Color(1.12, 1.12, 1.12), _hover), uvs, imagem)
	else:
		draw_colored_polygon(pts, Tema.cor("painel"))
	# sombra de baixo para cima, para o texto ler bem em cima da arte
	var abismo := Tema.cor("abismo")
	var cores := PackedColorArray()
	for p in pts:
		var y := p.y / size.y
		cores.append(Color(abismo, clampf((y - 0.2) * 1.35, 0.0, 0.94)))
	draw_polygon(pts, cores)
	var linha := pts.duplicate()
	linha.append(pts[0])
	draw_polyline(linha, Color(Tema.cor("ouro"), 0.25 + 0.6 * _hover), 1.5, true)
	# canto cortado ganha um friso dourado
	draw_line(Vector2(0, c), Vector2(c, 0), Tema.cor("ouro"), 2.0, true)
	draw_line(Vector2(size.x - c, size.y), Vector2(size.x, size.y - c), Tema.cor("ouro"), 2.0, true)
