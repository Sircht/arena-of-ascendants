extends RefCounted
# Testes determinísticos da previsão de posição usada pela mira e perseguição dos bots.

const BOT := preload("res://nucleo/bot.gd")
const TOLERANCIA := 0.01


static func rodar() -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Previsão do bot: " + s)
	var testes := 0
	var posicao := Vector2(10.0, -4.0)
	var velocidade := Vector2(3.0, 7.0)
	var erro := Vector2(-5.0, 11.0)
	var tempo := 2.0
	var resultado: Vector2

	# Peso zero mantém apenas o erro explícito, sem antecipar o movimento.
	testes += 1
	resultado = BOT.ponto_previsto(posicao, velocidade, tempo, 0.0, erro)
	var esperado := posicao + erro
	if resultado.distance_to(esperado) > TOLERANCIA:
		falha.call("peso 0 retornou %s; esperado %s (sem antecipação e com erro)" % [str(resultado), str(esperado)])

	# Peso um usa a posição + velocidade atual × tempo + o erro independente.
	testes += 1
	resultado = BOT.ponto_previsto(posicao, velocidade, tempo, 1.0, Vector2(100.0, -80.0))
	esperado = posicao + velocidade * tempo + Vector2(100.0, -80.0)
	if resultado.distance_to(esperado) > TOLERANCIA:
		falha.call("peso 1 retornou %s; esperado %s (posição + velocidade atual × tempo + erro)" % [str(resultado), str(esperado)])

	# Pesos abaixo e acima da faixa devem se comportar como os limites 0 e 1.
	testes += 1
	resultado = BOT.ponto_previsto(posicao, velocidade, tempo, -0.5, erro)
	esperado = posicao + erro
	if resultado.distance_to(esperado) > TOLERANCIA:
		falha.call("peso negativo não foi limitado a 0: retornou %s, esperado %s" % [str(resultado), str(esperado)])
	resultado = BOT.ponto_previsto(posicao, velocidade, tempo, 1.5, erro)
	esperado = posicao + velocidade * tempo + erro
	if resultado.distance_to(esperado) > TOLERANCIA:
		falha.call("peso acima de 1 não foi limitado a 1: retornou %s, esperado %s (erro independente)" % [str(resultado), str(esperado)])

	# Sem posição, velocidade ou erro, não deve surgir deslocamento artificial.
	testes += 1
	resultado = BOT.ponto_previsto(Vector2.ZERO, Vector2.ZERO, tempo, 0.7)
	if resultado.distance_to(Vector2.ZERO) > TOLERANCIA:
		falha.call("vetores de entrada zero inventaram deslocamento: retornou %s" % str(resultado))

	# Confere combinação vetorial fracionária e precisão do resultado.
	testes += 1
	posicao = Vector2(4.5, -2.0)
	velocidade = Vector2(2.0, -3.0)
	tempo = 1.5
	erro = Vector2(8.0, 4.0)
	resultado = BOT.ponto_previsto(posicao, velocidade, tempo, 0.25, erro)
	esperado = Vector2(13.25, 0.875)
	if resultado.distance_to(esperado) > TOLERANCIA:
		falha.call("resultado vetorial fracionário %s; esperado %s" % [str(resultado), str(esperado)])

	print("   previsão bot: %d testes, ok = %s" % [testes, str(problemas.is_empty())])
	return problemas
