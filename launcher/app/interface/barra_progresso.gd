# Barra de progresso do download/instalação: trilho escuro, preenchimento dourado com
# reflexo correndo e uma faísca na ponta. indeterminada = true mostra um bloco indo e voltando.
extends Control

const Tema := preload("res://interface/tema.gd")
const Estilo := preload("res://interface/estilo_chanfrado.gd")

var valor := 0.0:   # 0..1
	set(v):
		valor = clampf(v, 0.0, 1.0)
		queue_redraw()
var indeterminada := false
var ativa := false   # anima o reflexo (quando algo está acontecendo)
var cor_fill := Color(0, 0, 0, 0)   # alfa 0 = ouro do tema

var _t := 0.0


func _process(delta: float) -> void:
	if ativa or indeterminada:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c := 6.0
	draw_colored_polygon(Estilo.pontos(r, c), Color(Tema.cor("abismo"), 0.92))
	var cor := cor_fill if cor_fill.a > 0.0 else Tema.cor("ouro")
	var dentro := r.grow(-3)
	var cheio: Rect2
	if indeterminada:
		var w := dentro.size.x * 0.28
		var x := (0.5 + 0.5 * sin(_t * 2.2)) * (dentro.size.x - w)
		cheio = Rect2(dentro.position + Vector2(x, 0), Vector2(w, dentro.size.y))
	else:
		cheio = Rect2(dentro.position, Vector2(dentro.size.x * valor, dentro.size.y))
	if cheio.size.x > 1.0:
		var pts := Estilo.pontos(cheio, c - 2)
		var cores := PackedColorArray()
		for p in pts:
			cores.append(cor.lightened(0.2).lerp(cor.darkened(0.35), (p.y - cheio.position.y) / max(1.0, cheio.size.y)))
		draw_polygon(pts, cores)
		# reflexo diagonal correndo pela parte cheia
		if ativa and not indeterminada:
			var faixa := 60.0
			var x0 := cheio.position.x + fmod(_t * 220.0, cheio.size.x + faixa * 2) - faixa
			var a := clampf(x0, cheio.position.x, cheio.end.x)
			var b := clampf(x0 + faixa, cheio.position.x, cheio.end.x)
			if b - a > 1.0:
				draw_rect(Rect2(a, cheio.position.y, b - a, cheio.size.y * 0.45), Color(1, 1, 1, 0.16))
			# faísca na ponta
			var ponta := Vector2(cheio.end.x, cheio.get_center().y)
			for i in 4:
				draw_circle(ponta, 3.0 + i * 3.0, Color(1, 0.95, 0.75, 0.22 - i * 0.05))
	var borda := Estilo.pontos(r, c)
	borda.append(borda[0])
	draw_polyline(borda, Color(Tema.cor("ouro"), 0.35), 1.0, true)
