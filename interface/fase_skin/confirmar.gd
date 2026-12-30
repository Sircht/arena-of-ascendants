extends RefCounted
# BOTÃO CONFIRMAR da fase de skin: peça metálica dourada chanfrada, gradiente
# vertical de reflexo para ouro fundo, linha interna, brilho e losangos nas
# pontas. Hover cresce, pressionado afunda, confirmado bloqueia novo clique
# e vira aguardando. Só desenho, a finalização é a que já existia em cada
# tela, clique e expiração convergindo para ela.

const TEMA := preload("res://interface/fase_skin/tema.gd")


## Retângulo no quadro de referência, centro_x vem do chamador por causa da
## preparação ao lado (poção no solo e na sala).
static func retangulo_ref(centro_x: float) -> Rect2:
	return Rect2(centro_x - TEMA.CONFIRMAR_TAM.x * 0.5,
		TEMA.CONFIRMAR_Y - TEMA.CONFIRMAR_TAM.y * 0.5,
		TEMA.CONFIRMAR_TAM.x, TEMA.CONFIRMAR_TAM.y)


static func _fatia(r: Rect2, y0: float, y1: float, corte: float) -> PackedVector2Array:
	# largura da fatia horizontal respeitando os chanfros de cima e de baixo
	var recuo0 := 0.0
	var recuo1 := 0.0
	if y0 < r.position.y + corte:
		recuo0 = corte - (y0 - r.position.y)
	if y1 > r.end.y - corte:
		recuo1 = corte - (r.end.y - y1)
	return PackedVector2Array([
		Vector2(r.position.x + recuo0, y0), Vector2(r.end.x - recuo0, y0),
		Vector2(r.end.x - recuo1, y1), Vector2(r.position.x + recuo1, y1)])


static func desenhar(canvas, r: Rect2, k: float, rotulo: String, hover: bool,
		pressionado: bool, confirmado: bool, t: float) -> void:
	var corte := TEMA.CONFIRMAR_CHANFRO * k
	# sombra assentada
	canvas.draw_colored_polygon(
		TEMA.chanfro(Rect2(r.position + Vector2(0.0, 6.0 * k), r.size), corte),
		Color(0.0, 0.0, 0.0, 0.5))
	if hover and not confirmado:
		for i in 3:
			canvas.draw_colored_polygon(TEMA.chanfro(r.grow((8.0 - float(i) * 2.5) * k),
				corte + 5.0 * k), Color(TEMA.OURO, 0.05 + float(i) * 0.04))
	# corpo metálico em fatias horizontais, reflexo em cima e ouro fundo embaixo
	var topo := TEMA.OURO_REFLEXO
	var base := TEMA.OURO_BOTAO_FUNDO
	if confirmado:
		topo = Color("b9c4d4")
		base = Color("5d6b80")
	elif pressionado:
		topo = TEMA.OURO_CLARO
		base = Color("7d5020")
	elif hover:
		topo = Color("fff6cc")
		base = Color("b57e35")
	var fatias := 14
	for i in fatias:
		var f0 := float(i) / float(fatias)
		var f1 := float(i + 1) / float(fatias)
		var y0 := r.position.y + r.size.y * f0
		var y1 := r.position.y + r.size.y * f1 + 0.6
		# curva do metal: claro no topo, mergulho no meio, respiro antes da base
		var mistura := clampf(f0 * 1.25 - 0.12 * sin(f0 * PI), 0.0, 1.0)
		canvas.draw_colored_polygon(_fatia(r, y0, y1, corte), topo.lerp(base, mistura))
	# brilho de vidro na metade de cima
	var brilho := PackedVector2Array([
		r.position + Vector2(corte, 3.0 * k), Vector2(r.end.x - corte, r.position.y + 3.0 * k),
		Vector2(r.end.x - corte * 0.4, r.position.y + r.size.y * 0.34),
		Vector2(r.position.x + corte * 0.4, r.position.y + r.size.y * 0.34)])
	canvas.draw_colored_polygon(brilho, Color(1.0, 1.0, 1.0, 0.16))
	# borda e linha interna gravada
	var borda := TEMA.chanfro(r, corte)
	canvas.draw_polyline(borda + PackedVector2Array([borda[0]]),
		Color("6e4a1c") if not confirmado else Color("39465a"), maxf(1.5, 2.5 * k), true)
	var interna := TEMA.chanfro(r.grow(-5.0 * k), corte - 5.0 * k)
	canvas.draw_polyline(interna + PackedVector2Array([interna[0]]),
		Color(1.0, 0.96, 0.78, 0.55), maxf(1.0, 1.5 * k), true)
	# losangos nas pontas
	for lado_v in [-1.0, 1.0]:
		var lado := float(lado_v)
		TEMA.desenhar_losango(canvas,
			Vector2(r.get_center().x + lado * (r.size.x * 0.5 - 26.0 * k), r.get_center().y),
			8.0 * k, Color(TEMA.TEXTO_BOTAO, 0.75) if not confirmado else Color(0.1, 0.14, 0.2, 0.8))
	# rótulo, aguardando ganha reticências andando
	var texto := rotulo
	if confirmado:
		texto = rotulo + ".".repeat(1 + int(t * 2.4) % 3)
	TEMA.texto_centro(canvas, TEMA.titulo(), texto, r.get_center() + Vector2(0.0, 1.0 * k),
		38.0 * k, TEMA.TEXTO_BOTAO if not confirmado else Color("101826"),
		r.size.x - 76.0 * k, 2.0 * k, false)
