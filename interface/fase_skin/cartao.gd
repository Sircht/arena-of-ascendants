extends RefCounted
# CARTÃO de skin da fase: peça colecionável chanfrada com miniatura da splash,
# nome embaixo, losango dourado na selecionada, cadeado e dessaturação na
# bloqueada. Só desenho, quem decide clique e posse é o coordenador
# (interface/fase_skin.gd) com o caminho de equipar que já existia.
# Medidas em pixels de referência 1920x1080 vezes a escala k da tela.

const TEMA := preload("res://interface/fase_skin/tema.gd")
const SPLASH := preload("res://interface/fase_skin/splash.gd")


## Recorte da miniatura: panorâmico em volta do foco, rosto perto de metade
## da largura e de um terço da altura do cartão.
static func recorte(tex: Texture2D, aspecto: float, enq: Dictionary) -> Rect2:
	var tam := Vector2(tex.get_width(), tex.get_height())
	var aprox := clampf(float(enq.get("aproximacao_cartao", 1.0)), 0.5, 2.5)
	var larg := tam.x * 0.50 / aprox
	var alt := larg / maxf(0.5, aspecto)
	if alt > tam.y:
		alt = tam.y
		larg = alt * aspecto
	if larg > tam.x:
		larg = tam.x
		alt = larg / maxf(0.5, aspecto)
	var foco: Vector2 = enq.get("foco", Vector2(0.5, 0.3))
	var centro := Vector2(foco.x * tam.x, foco.y * tam.y + alt * 0.14)
	var pos := Vector2(clampf(centro.x - larg * 0.5, 0.0, tam.x - larg),
		clampf(centro.y - alt * 0.38, 0.0, tam.y - alt))
	return Rect2(pos, Vector2(larg, alt))


static func _cadeado(canvas, centro: Vector2, k: float, cor: Color) -> void:
	var larg := 30.0 * k
	var alt := 24.0 * k
	var corpo := Rect2(centro - Vector2(larg * 0.5, alt * 0.18), Vector2(larg, alt))
	# arco do cadeado
	canvas.draw_arc(centro + Vector2(0.0, -alt * 0.18), larg * 0.32, PI, TAU, 20,
		cor, maxf(1.5, 4.5 * k), true)
	canvas.draw_colored_polygon(TEMA.chanfro(corpo, 4.0 * k), cor)
	canvas.draw_circle(centro + Vector2(0.0, alt * 0.16), 3.4 * k, TEMA.ABISSAL)
	canvas.draw_rect(Rect2(centro + Vector2(-1.6 * k, alt * 0.16), Vector2(3.2 * k, 7.0 * k)),
		TEMA.ABISSAL)


## Desenha um cartão. estado: {selecionada, hover, bloqueada, alfa}.
## O retângulo já vem com escala e elevação aplicadas pelo carrossel.
static func desenhar(canvas, r: Rect2, k: float, op: Dictionary, estado: Dictionary) -> void:
	var selecionada := bool(estado.get("selecionada", false))
	var hover := bool(estado.get("hover", false))
	var bloqueada := bool(estado.get("bloqueada", false))
	var alfa := clampf(float(estado.get("alfa", 1.0)), 0.0, 1.0)
	if alfa <= 0.01:
		return
	var corte := TEMA.CARTAO_CHANFRO * k
	# sombra assentada, mais funda na selecionada que sobe
	var sombra := Rect2(r.position + Vector2(0.0, (7.0 if selecionada else 4.0) * k), r.size)
	canvas.draw_colored_polygon(TEMA.chanfro(sombra, corte), Color(0.0, 0.0, 0.0, 0.5 * alfa))
	if selecionada:
		for i in 3:
			var brilho := r.grow((9.0 - float(i) * 3.0) * k)
			canvas.draw_colored_polygon(TEMA.chanfro(brilho, corte + 6.0 * k),
				Color(TEMA.OURO, alfa * (0.05 + float(i) * 0.045)))
	# moldura
	var cor_moldura := TEMA.OURO_ESCURO
	if bloqueada:
		cor_moldura = TEMA.MOLDURA_BLOQUEADA
	elif selecionada:
		cor_moldura = TEMA.OURO_REFLEXO
	elif hover:
		cor_moldura = TEMA.OURO_CLARO
	canvas.draw_colored_polygon(TEMA.chanfro(r, corte), Color(cor_moldura, alfa))
	var margem := (3.0 if selecionada else 2.0) * k
	var dentro := r.grow(-margem)
	canvas.draw_colored_polygon(TEMA.chanfro(dentro, corte - margem),
		Color(TEMA.PAINEL_HOVER if hover and not bloqueada else TEMA.PAINEL, alfa))
	# miniatura da splash, chanfrada junto com o cartão
	var nome_alt := TEMA.CARTAO_NOME_ALTURA * k
	var arte := Rect2(dentro.position + Vector2(3.0, 3.0) * k,
		Vector2(dentro.size.x - 6.0 * k, dentro.size.y - nome_alt - 3.0 * k))
	var tex := SPLASH.textura(str(op.get("splash", "")))
	if tex == null:
		tex = SPLASH.textura(str(op.get("splash_reserva", "")))
	if tex != null:
		var enq: Dictionary = op.get("enq", {})
		var src := recorte(tex, arte.size.x / maxf(1.0, arte.size.y), enq)
		var pts := TEMA.chanfro(arte, corte - margem - 3.0 * k)
		var uvs := PackedVector2Array()
		for pt in pts:
			var f := (pt - arte.position) / arte.size
			uvs.append((src.position + f * src.size) / Vector2(tex.get_width(), tex.get_height()))
		var mod := Color(1.0, 1.0, 1.0, alfa)
		if bloqueada:
			mod = Color(0.42, 0.48, 0.62, alfa)   # dessaturação azul noite
		elif not selecionada and not hover:
			mod = Color(0.85, 0.85, 0.88, alfa)
		canvas.draw_polygon(pts, PackedColorArray([mod, mod, mod, mod, mod, mod, mod, mod]),
			uvs, tex)
	else:
		canvas.draw_colored_polygon(TEMA.chanfro(arte, corte - margem - 3.0 * k),
			Color(TEMA.NOITE, alfa))
		TEMA.desenhar_losango(canvas, arte.get_center(), 13.0 * k,
			Color(TEMA.OURO_ESCURO, alfa), Color(TEMA.OURO_CLARO, alfa), maxf(1.0, 1.5 * k))
	# gradiente inferior só dentro do cartão, atrás do nome
	var grad := Rect2(Vector2(dentro.position.x, arte.end.y - 26.0 * k),
		Vector2(dentro.size.x, nome_alt + 26.0 * k))
	var pts_g := PackedVector2Array([grad.position, Vector2(grad.end.x, grad.position.y),
		grad.end, Vector2(grad.position.x, grad.end.y)])
	canvas.draw_polygon(pts_g, PackedColorArray([
		Color(TEMA.ABISSAL, 0.0), Color(TEMA.ABISSAL, 0.0),
		Color(TEMA.ABISSAL, 0.92 * alfa), Color(TEMA.ABISSAL, 0.92 * alfa)]))
	if bloqueada:
		canvas.draw_colored_polygon(TEMA.chanfro(dentro, corte - margem),
			Color(TEMA.NOITE, 0.4 * alfa))
		_cadeado(canvas, arte.get_center(), k, Color(TEMA.TEXTO_SUAVE, alfa))
	# brilho diagonal de vidro, só hover e selecionada
	if (hover or selecionada) and not bloqueada:
		var brilho_pts := PackedVector2Array([
			arte.position + Vector2(arte.size.x * 0.08, arte.size.y),
			arte.position + Vector2(arte.size.x * 0.42, 0.0),
			arte.position + Vector2(arte.size.x * 0.58, 0.0),
			arte.position + Vector2(arte.size.x * 0.24, arte.size.y)])
		canvas.draw_colored_polygon(brilho_pts, Color(1.0, 1.0, 1.0, 0.10 * alfa))
	# linha interna da selecionada
	if selecionada:
		var interna := TEMA.chanfro(r.grow(-5.0 * k), corte - 5.0 * k)
		canvas.draw_polyline(interna + PackedVector2Array([interna[0]]),
			Color("fff0b5", alfa), maxf(1.0, 1.5 * k), true)
		# losango de seleção no canto superior direito, com visto
		var centro := Vector2(r.end.x - 17.0 * k, r.position.y + 17.0 * k)
		TEMA.desenhar_losango(canvas, centro, 15.0 * k, Color(TEMA.OURO, alfa),
			Color(TEMA.OURO_REFLEXO, alfa), maxf(1.0, 2.0 * k))
		canvas.draw_polyline(PackedVector2Array([
			centro + Vector2(-6.0, 0.0) * k, centro + Vector2(-1.5, 5.0) * k,
			centro + Vector2(6.5, -5.0) * k]), Color(TEMA.TEXTO_BOTAO, alfa),
			maxf(1.5, 3.0 * k), true)
	# nome da skin na faixa de baixo do cartão
	var cor_nome := TEMA.TEXTO_BLOQUEADO if bloqueada else (
		TEMA.OURO_REFLEXO if selecionada else TEMA.TEXTO)
	TEMA.texto_centro(canvas, TEMA.media(), str(op.get("nome", "")).to_upper(),
		Vector2(r.get_center().x, r.end.y - nome_alt * 0.52),
		21.0 * k, Color(cor_nome, alfa), r.size.x - 18.0 * k)
