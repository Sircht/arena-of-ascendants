# Um item da barra lateral: ícone em pixel art e o nome embaixo.
# Os itens vêm de config/launcher.json > menu_lateral.
extends Control

signal escolhido(item: Dictionary)

const Tema := preload("res://interface/tema.gd")
const Icones := preload("res://interface/icones.gd")
const Textos := preload("res://nucleo/textos.gd")

var item: Dictionary = {}
var ativo := false:
	set(v):
		ativo = v
		queue_redraw()

var _hover := false


func _ready() -> void:
	custom_minimum_size = Vector2(76, 66)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = Textos.rotulo(item.get("texto", ""))
	mouse_entered.connect(func(): _hover = true; queue_redraw())
	mouse_exited.connect(func(): _hover = false; queue_redraw())


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		escolhido.emit(item)


func _draw() -> void:
	var ouro := Tema.cor("ouro")
	var cor := ouro if (ativo or _hover) else Color(Tema.cor("texto"), 0.62)
	if ativo:
		draw_rect(Rect2(0, 6, 3, size.y - 12), ouro)
		draw_rect(Rect2(3, 6, size.x - 3, size.y - 12), Color(ouro, 0.08))
	elif _hover:
		draw_rect(Rect2(3, 6, size.x - 3, size.y - 12), Color(1, 1, 1, 0.04))
	var px := 2.0
	Icones.desenhar(self, str(item.get("icone", "globo")), Vector2((size.x - 16 * px) * 0.5, 9), px, cor)
	var f := Tema.fonte_forte
	var t := Textos.rotulo(item.get("texto", ""))
	var tam := 13
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, Vector2((size.x - w) * 0.5, size.y - 10), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
