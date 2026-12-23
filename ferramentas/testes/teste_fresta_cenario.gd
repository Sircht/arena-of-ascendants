extends RefCounted
# FRESTA ENTRE DUAS PEÇAS: num vão mais estreito que o corpo, uma peça empurra o lutador para dentro
# da outra. Ele não pode terminar o passo dentro de peça, água ou vazio: volta para o último ponto livre.
# Caso real: blink da maga entre a ruína baixa (-31, 44) e a beira do mapa de 105 m.
# Devolve a lista de problemas.


static func rodar(sim) -> Array:
	var problemas: Array = []
	var guarda := {}
	for k in ["obstacles", "walls", "render3d"]:
		guarda[k] = sim.get(k)
	sim.walls = []
	sim.render3d = true
	var ruina := Rect2(0, 0, 96, 24)
	var vazio := Rect2(-200, 36, 500, 300)   # 12 px de vão; o corpo tem 28 px de largura
	for ordem in [[ruina, vazio], [vazio, ruina]]:
		sim.obstacles = ordem
		var m = sim.Fighter.new()
		m.x = -40.0
		m.y = 12.0
		sim.colidir_cenario(m)
		if Vector2(m.x, m.y).distance_to(Vector2(-40, 12)) > 0.01:
			problemas.append("Fresta: o ponto livre foi empurrado para (%.1f, %.1f)" % [m.x, m.y])
		m.x = 48.0   # o dash termina no meio da fresta
		m.y = 30.0
		sim.colidir_cenario(m)
		if sim.blocked(m.x, m.y):
			problemas.append("Fresta: lutador terminou dentro de uma peça em (%.1f, %.1f)" % [m.x, m.y])
		# encostar numa peça só continua empurrando para fora, sem voltar atrás
		m.x = 48.0
		m.y = -5.0
		sim.colidir_cenario(m)
		if absf(m.y + 14.0) > 0.01 or absf(m.x - 48.0) > 0.01:
			problemas.append("Fresta: encostar numa peça só devia parar na borda, parou em (%.1f, %.1f)" % [m.x, m.y])
	# fresta média (20 px): o centro do corpo fica livre, mas o corpo não cabe. Também tem que voltar,
	# senão esse lugar vira o "último ponto livre" e o lutador nunca mais sai de lá.
	for ordem in [[ruina, Rect2(-200, 44, 500, 300)], [Rect2(-200, 44, 500, 300), ruina]]:
		sim.obstacles = ordem
		for y in [26.0, 34.0, 42.0]:
			var m = sim.Fighter.new()
			m.x = -40.0
			m.y = 12.0
			sim.colidir_cenario(m)
			m.x = 48.0
			m.y = y
			sim.colidir_cenario(m)
			if sim.corpo_apertado(m.x, m.y):
				problemas.append("Fresta: lutador ficou entalado no vão em (%.1f, %.1f)" % [m.x, m.y])
	for k in guarda:
		sim.set(k, guarda[k])
	return problemas
