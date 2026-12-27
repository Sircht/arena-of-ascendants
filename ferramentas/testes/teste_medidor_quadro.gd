extends RefCounted
# Peso de cada parte do quadro (nucleo/medidor_quadro.gd): contas certas, nada medido sem o jogador deixar e nenhum
# dado dele no evento.

const M := preload("res://nucleo/medidor_quadro.gd")


static func rodar(_principal) -> Array:
	var problemas: Array = []
	M.zerar()
	if M.agora() != 0:
		problemas.append("Medidor do quadro: mede mesmo desligado")
	M.somar(M.LUTA, 1)
	if not M.resumo().is_empty():
		problemas.append("Medidor do quadro: manda resumo sem ter medido")
	# 990 quadros de 10 ms e 10 de 60 ms: o 1% mais lento são só os de 60
	for i in 1000:
		var lento := i % 100 == 0
		M.guardar(60.0 if lento else 10.0, PackedFloat64Array([30.0, 20.0, 2.0, 1.0, 3.0, 9.0] if lento else [2.0, 1.0, 1.5, 1.0, 3.0, 8.0]))
	var r: Dictionary = M.resumo()
	_igual(r, {"quadros": 1000, "quadro": 10.5, "luta": 2.28, "bots": 1.19, "resto": 1.53, "quadro_lento": 60.0, "luta_lento": 30.0,
		"bots_lento": 20.0, "resto_lento": 4.0, "placa_lento": 9.0, "fps": 95.2, "fps_1_pior": 16.7, "acima_50ms": 10}, problemas)
	for chave in r:
		if not (r[chave] is float or r[chave] is int):
			problemas.append("Medidor do quadro: '%s' não é número; o evento leva só medidas" % chave)
	M.zerar()
	for i in 700:
		M.guardar(500.0, PackedFloat64Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.0]))
	if M.resumo().get("quadro") != 500.0:
		problemas.append("Medidor do quadro: travada longa perde a duração")
	M.zerar()
	return problemas


static func _igual(r: Dictionary, esperado: Dictionary, problemas: Array) -> void:
	for chave in esperado:
		if absf(float(r.get(chave, -1.0)) - float(esperado[chave])) > 0.011:
			problemas.append("Medidor do quadro: %s deu %s, esperado %s" % [chave, r.get(chave), esperado[chave]])
