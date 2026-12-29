extends Node2D
# FILTRO DE PIXEL do cenário (veio do protótipo 3D, adaptado para o 2D).
# Só o céu, a ilha e o chão passam pelo filtro: este nó fica logo depois deles na árvore e desenha
# um retângulo do tamanho da tela com o shader shaders/pixel_2d.gdshader, que lê o que já foi desenhado.
# Heróis, efeitos, números e interface vêm depois (no _draw do main.gd e na UI), então ficam nítidos.
#
# Teclas (durante a luta): F6 abre/fecha o painel | F7 / F8 pixel menor / maior | F9 liga/desliga
# (F5 continua recarregando o data/balance.json.)
# O que muda no painel fica salvo em user://filtro_pixel.cfg. Valores padrão: logo abaixo.

const ARQ := "user://filtro_pixel.cfg"
const SHADER := preload("res://shaders/pixel_2d.gdshader")

# ---- valores padrão (mude aqui ou pelo painel F6) ----
var ligado := true
var tamanho_pixel := 2           # pixels da tela base (960x600) por pixel grande
var camera_estavel := true       # a grade anda junto com o mundo (os pixels não tremem)
var contorno := true
var forca_contorno := 0.55
var sens_contorno := 0.22
var cores := 0.0                 # 0 = cores normais; 4..16 = paleta reduzida

const PROPS := ["ligado", "tamanho_pixel", "camera_estavel", "contorno", "forca_contorno", "sens_contorno", "cores"]

var g                            # o main.gd
var mat: ShaderMaterial
var painel: PanelContainer
var aviso: Label
var aviso_t := 0.0
var _ui := {}
var _padroes := {}


func montar(jogo) -> void:
	g = jogo
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mat = preload("res://mundo/vfx.gd").material(SHADER)
	material = mat
	for p in PROPS:
		_padroes[p] = get(p)
	_carregar()
	_painel()
	aplicar()


func aplicar() -> void:
	if mat == null:
		return
	mat.set_shader_parameter("contorno", contorno)
	mat.set_shader_parameter("forca_contorno", forca_contorno)
	mat.set_shader_parameter("sens_contorno", sens_contorno)
	mat.set_shader_parameter("cores", cores)
	_sincronizar_painel()


func _process(delta: float) -> void:
	if aviso_t > 0.0:
		aviso_t -= delta
		aviso.visible = aviso_t > 0.0
	# só na luta (quando o cenário aparece) e se estiver ligado
	var luta: bool = g != null and g.layer_floor != null and g.layer_floor.visible
	visible = ligado and luta
	if not visible:
		painel.visible = false
		return
	# tamanho do pixel em pixels reais da janela (a tela base é 960x600 e a janela pode ser maior)
	var esc := get_viewport().get_final_transform().get_scale().x
	mat.set_shader_parameter("tam", maxf(1.0, round(float(tamanho_pixel) * esc)))
	var o := Vector2.ZERO
	if camera_estavel:
		o = get_viewport().get_final_transform() * (get_global_transform_with_canvas() * Vector2.ZERO)
	mat.set_shader_parameter("origem", o)
	queue_redraw()


func _draw() -> void:
	# retângulo cobrindo a tela inteira, em coordenadas deste nó
	var inv := get_global_transform_with_canvas().affine_inverse()
	var r := get_viewport_rect()
	var pts := PackedVector2Array([inv * r.position, inv * Vector2(r.end.x, r.position.y), inv * r.end, inv * Vector2(r.position.x, r.end.y)])
	draw_colored_polygon(pts, Color.WHITE)


func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if g == null or not (g.layer_floor != null and g.layer_floor.visible):
		return
	match ev.keycode:
		KEY_F6:
			painel.visible = not painel.visible
		KEY_F7:
			tamanho_pixel = maxi(1, tamanho_pixel - 1)
			_avisar("pixel: %d" % tamanho_pixel)
		KEY_F8:
			tamanho_pixel = mini(8, tamanho_pixel + 1)
			_avisar("pixel: %d" % tamanho_pixel)
		KEY_F9:
			ligado = not ligado
			_avisar("filtro de pixel: " + ("ligado" if ligado else "desligado"))
		_:
			return
	aplicar()
	_salvar()
	get_viewport().set_input_as_handled()


func _avisar(t: String) -> void:
	aviso.text = t
	aviso.visible = true
	aviso_t = 1.5


# ---------------------------------------------------------------- painel F6
func _painel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	aviso = Label.new()
	aviso.position = Vector2(20, 70)
	aviso.add_theme_font_size_override("font_size", 15)
	aviso.add_theme_color_override("font_color", Color("fff3dc"))
	aviso.add_theme_color_override("font_outline_color", Color("0e0b10"))
	aviso.add_theme_constant_override("outline_size", 5)
	aviso.visible = false
	layer.add_child(aviso)
	painel = PanelContainer.new()
	painel.position = Vector2(660, 70)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.09, 0.92)
	sb.border_color = Color("c9a25a")
	sb.set_border_width_all(2)
	sb.set_content_margin_all(10)
	painel.add_theme_stylebox_override("panel", sb)
	painel.visible = false
	layer.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	painel.add_child(col)
	var t := Label.new()
	t.text = "Filtro de pixel (F6 fecha)"
	t.add_theme_color_override("font_color", Color("e8c77a"))
	col.add_child(t)
	_check(col, "ligado", "Filtro ligado (F9)")
	_slider(col, "tamanho_pixel", "Tamanho do pixel (F7/F8)", 1, 8, 1)
	_check(col, "camera_estavel", "Pixels presos ao mundo (sem tremido)")
	_check(col, "contorno", "Contorno nas bordas")
	_slider(col, "forca_contorno", "Força do contorno", 0.0, 1.0, 0.05)
	_slider(col, "sens_contorno", "Sensibilidade (maior = menos linhas)", 0.05, 0.6, 0.01)
	_slider(col, "cores", "Paleta reduzida (0 = desliga)", 0.0, 16.0, 1.0)
	var r := Button.new()
	r.text = "Voltar ao padrão"
	r.focus_mode = Control.FOCUS_NONE
	r.pressed.connect(_padrao)
	col.add_child(r)


func _check(pai: Control, prop: String, txt: String) -> void:
	var c := CheckBox.new()
	c.text = txt
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(v):
		set(prop, v)
		aplicar()
		_salvar())
	pai.add_child(c)
	_ui[prop] = c


func _slider(pai: Control, prop: String, txt: String, mn: float, mx: float, passo: float) -> void:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 12)
	pai.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.custom_minimum_size = Vector2(240, 16)
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(v):
		set(prop, int(v) if prop == "tamanho_pixel" else v)
		l.text = "%s: %s" % [txt, _fmt(v, passo)]
		aplicar()
		_salvar())
	pai.add_child(s)
	_ui[prop] = s
	_ui[prop + "_rotulo"] = [l, txt, passo]


func _fmt(v: float, passo: float) -> String:
	return str(int(v)) if passo >= 1.0 else str(snappedf(v, passo))


func _sincronizar_painel() -> void:
	for prop in _ui:
		var w = _ui[prop]
		if w is CheckBox:
			w.set_pressed_no_signal(get(prop))
		elif w is HSlider:
			w.set_value_no_signal(get(prop))
			var r: Array = _ui[prop + "_rotulo"]
			r[0].text = "%s: %s" % [r[1], _fmt(float(get(prop)), r[2])]


func _padrao() -> void:
	for p in _padroes:
		set(p, _padroes[p])
	aplicar()
	_salvar()


func _carregar() -> void:
	# prints de antes/depois: -- --sem-filtro ou -- --pixel N (não salva nada)
	var args := OS.get_cmdline_user_args()
	if args.has("--sem-filtro") or args.has("--pixel"):
		ligado = not args.has("--sem-filtro")
		var i := args.find("--pixel")
		if i >= 0 and i + 1 < args.size():
			tamanho_pixel = int(args[i + 1])
		return
	var cf := ConfigFile.new()
	if cf.load(ARQ) != OK:
		return
	for p in PROPS:
		if cf.has_section_key("filtro", p):
			set(p, cf.get_value("filtro", p))


func _salvar() -> void:
	var cf := ConfigFile.new()
	for p in PROPS:
		cf.set_value("filtro", p, get(p))
	cf.save(ARQ)
