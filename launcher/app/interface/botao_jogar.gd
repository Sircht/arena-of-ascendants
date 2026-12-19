# O botão grande (JOGAR / INSTALAR / ATUALIZAR / CANCELAR). Desenhado à mão:
# lâmina dourada com brilho que pulsa quando dá para jogar.
# variante "ouro" = ação principal; "escuro" = cancelar.
extends BaseButton

const Tema := preload("res://interface/tema.gd")
const Estilo := preload("res://interface/estilo_chanfrado.gd")

var texto := "JOGAR":
	set(v):
		texto = v
		queue_redraw()
var variante := "ouro":
	set(v):
		variante = v
		queue_redraw()
var pulsar := false      # brilho respirando (quando está pronto para jogar)

var _t := 0.0
var _hover := 0.0


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _process(delta: float) -> void:
	var alvo := 1.0 if is_hovered() and not disabled else 0.0
	var antes := _hover
	_hover = move_toward(_hover, alvo, delta * 6.0)
	if pulsar and not disabled:
		_t += delta
		queue_redraw()
	elif antes != _hover:
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if button_pressed or (is_pressed() and is_hovered()):
		r.position.y += 2
	var c := 16.0
	var ouro := Tema.cor("ouro")
	var escuro := Tema.cor("ouro_escuro")
	var topo: Color
	var base: Color
	var borda: Color
	var cor_texto: Color
	if disabled:
		topo = Color(0.24, 0.25, 0.3)
		base = Color(0.13, 0.14, 0.18)
		borda = Color(1, 1, 1, 0.12)
		cor_texto = Tema.cor("texto_fraco")
	elif variante == "escuro":
		topo = Tema.cor("painel").lightened(0.12 + _hover * 0.08)
		base = Tema.cor("abismo")
		borda = ouro.darkened(0.2 - _hover * 0.2)
		cor_texto = ouro.lerp(Color.WHITE, _hover * 0.4)
	else:
		topo = ouro.lightened(0.25 + _hover * 0.15)
		base = escuro.lightened(_hover * 0.15)
		borda = Color(1, 0.93, 0.7, 0.9)
		cor_texto = Tema.cor("abismo")

	# brilho por trás (halo) quando pronto ou com o mouse em cima
	var halo := 0.0
	if not disabled and variante == "ouro":
		halo = 0.18 + _hover * 0.22 + (0.12 * (0.5 + 0.5 * sin(_t * 2.4)) if pulsar else 0.0)
	for i in 6:
		var g := float(i + 1) * 3.0
		var pts_h := Estilo.pontos(r.grow(g), c + g)
		draw_colored_polygon(pts_h, Color(ouro, halo * (0.22 - i * 0.035)))

	var pts := Estilo.pontos(r, c)
	var cores := PackedColorArray()
	for p in pts:
		cores.append(topo.lerp(base, p.y / max(1.0, size.y)))
	draw_polygon(pts, cores)
	# faixa de luz no topo (bisel)
	var faixa := Estilo.pontos(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, r.size.y * 0.42)), c - 2)
	draw_colored_polygon(faixa, Color(1, 1, 1, 0.10 if variante == "ouro" and not disabled else 0.04))
	var linha := pts.duplicate()
	linha.append(pts[0])
	draw_polyline(linha, borda, 2.0, true)
	# risco interno, como o friso de uma placa de metal
	var dentro := Estilo.pontos(r.grow(-5), c - 4)
	dentro.append(dentro[0])
	draw_polyline(dentro, Color(base.darkened(0.4), 0.35), 1.0, true)

	var f := Tema.fonte_jogar if texto == "JOGAR" else Tema.fonte_titulo
	var tam := 34 if texto.length() <= 9 else 28
	var rotulo := "J O G A R" if texto == "JOGAR" else texto
	var largura := f.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := Vector2((size.x - largura) * 0.5, r.position.y + (size.y + f.get_ascent(tam) - f.get_descent(tam)) * 0.5)
	if variante == "ouro" and not disabled:
		draw_string(f, pos + Vector2(0, 1), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1, 0.35))
	draw_string(f, pos, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor_texto)
	if has_focus():
		var foco := Estilo.pontos(r.grow(4), c + 4)
		foco.append(foco[0])
		draw_polyline(foco, Tema.cor("celeste"), 1.5, true)
