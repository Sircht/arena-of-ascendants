extends RefCounted
# CONTAGEM da fase de skin: anel medalhão dourado, não barra. Módulo só
# visual, sem cronômetro próprio, recebe o tempo restante e o total de quem
# já manda no relógio (solo ou anfitrião da sala). Começa cheio no topo e
# diminui contínuo, pulso e cor mudando nos últimos 3 segundos, só no anel
# e no número, sem tremor de tela.

const TEMA := preload("res://interface/fase_skin/tema.gd")
const ANIM := preload("res://interface/fase_skin/animacoes.gd")


static func cor_progresso(resta: float) -> Color:
	if resta <= 1.0:
		return TEMA.CONTAGEM_1
	if resta <= 2.0:
		return TEMA.CONTAGEM_2
	if resta <= 3.0:
		return TEMA.CONTAGEM_3
	return Color("ffd372")


static func desenhar(canvas, centro: Vector2, k: float, resta: float, total: float,
		t: float, entrada := 1.0) -> void:
	var pulso := 0.0
	if resta <= 3.0 and resta > 0.0:
		var forca := 0.05 if resta > 2.0 else (0.07 if resta > 1.0 else 0.09)
		pulso = forca * ANIM.pulso(t, 7.0)
	var raio := TEMA.CONTAGEM_DIAMETRO * 0.5 * k * (1.0 + pulso) * ANIM.assentada(entrada)
	var cor := cor_progresso(resta)
	# sombra e disco do medalhão
	canvas.draw_circle(centro + Vector2(0.0, 5.0 * k), raio, Color(0.0, 0.0, 0.0, 0.45))
	canvas.draw_circle(centro, raio, Color(TEMA.ABISSAL, 0.9))
	# aro externo e aro interno fino
	canvas.draw_arc(centro, raio, 0.0, TAU, 72, Color(TEMA.OURO_ESCURO, 0.9),
		maxf(1.5, 3.0 * k), true)
	canvas.draw_arc(centro, raio - 11.0 * k, 0.0, TAU, 72, Color(TEMA.OURO, 0.35),
		maxf(1.0, 1.5 * k), true)
	# marcas de segundo em volta, como relógio de arena
	for i in 12:
		var ang := -PI * 0.5 + TAU * float(i) / 12.0
		var dir := Vector2(cos(ang), sin(ang))
		canvas.draw_line(centro + dir * (raio - 7.0 * k), centro + dir * (raio - 2.5 * k),
			Color(TEMA.OURO_CLARO, 0.55), maxf(1.0, 2.0 * k), true)
	# trilho e progresso contínuo a partir do topo
	var raio_arco := raio - 16.0 * k
	canvas.draw_arc(centro, raio_arco, 0.0, TAU, 72, Color(TEMA.OURO_TRILHO, 0.85),
		maxf(2.0, 6.0 * k), true)
	var frac := clampf(resta / maxf(0.1, total), 0.0, 1.0)
	if frac > 0.001:
		canvas.draw_arc(centro, raio_arco, -PI * 0.5, -PI * 0.5 + TAU * frac, 72,
			cor, maxf(2.0, 6.0 * k), true)
		# ponta do arco com losanguinho
		var ang_fim := -PI * 0.5 + TAU * frac
		TEMA.desenhar_losango(canvas,
			centro + Vector2(cos(ang_fim), sin(ang_fim)) * raio_arco, 6.0 * k, cor)
	# losango no topo do medalhão
	TEMA.desenhar_losango(canvas, centro + Vector2(0.0, -raio), 9.0 * k,
		TEMA.OURO, TEMA.OURO_REFLEXO, maxf(1.0, 1.5 * k))
	# número grande, cor acompanhando a urgência
	var numero := str(maxi(0, int(ceil(resta))))
	var cor_numero := TEMA.TEXTO_CONTAGEM if resta > 3.0 else cor
	TEMA.texto_centro(canvas, TEMA.titulo(), numero, centro + Vector2(0.0, -2.0 * k),
		64.0 * k * (1.0 + pulso * 0.6), cor_numero)
