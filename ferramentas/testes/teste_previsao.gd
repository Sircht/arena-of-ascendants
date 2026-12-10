extends RefCounted
# Testes da previsão de movimento do convidado (rede/net.gd): refazer os comandos que o anfitrião
# ainda não usou, suavizar a diferença e pular direto quando a diferença é grande.
# Devolve a lista de problemas (vazia = tudo certo).

const DT := 1.0 / 60.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Previsão: " + s)
	var net = sim.net
	var testes := 0
	# uma partida curta só para ter lutadores e mapa
	sim.mode = "1x1"
	sim.my_cls = "war"
	sim.enemy_cls = "arc"
	sim.ally_cls = []
	sim.foe_cls = ["arc"]
	sim.score = [0, 0]
	sim.start_round()
	sim.state = "play"
	var m = sim.P[0]
	var limpa := func():
		m.dash = 0.0
		m.stun = 0.0
		m.frz = 0.0
		m.root = 0.0
		m.slow = 0.0
		m.lock = 0.0
		m.blk = false
		m.ch = 0.0
		m.kx = 0.0
		m.ky = 0.0
		m.sx = 0.0
		m.sy = 0.0
		m.hp = m.maxhp
		var c: Vector2 = sim.clamp_point(sim.CENTER)
		m.x = c.x
		m.y = c.y
	var comandos := func(n: int) -> Array:
		var h: Array = []
		for i in range(n):
			h.append([i + 1, 1.0, 0.0, m.x + 500.0, m.y, DT])
		return h

	# 1) refaz só os comandos depois do confirmado e anda para o lado certo
	testes += 1
	limpa.call()
	net._limpar_previsao()
	net._hist = comandos.call(10)
	var oficial := Vector2(m.x, m.y)
	net._reconciliar(m, 4, oficial, true)
	if net._hist.size() != 6:
		falha.call("guardou %d comandos depois do 4 (esperado 6)" % net._hist.size())
	if not net._prevendo:
		falha.call("não ligou a previsão andando livre")
	if m.x <= oficial.x + 1.0:
		falha.call("refez os comandos mas o herói não andou para a direita (%.1f -> %.1f)" % [oficial.x, m.x])
	if net._err != Vector2.ZERO:
		falha.call("round novo/primeiro estado não pulou direto (diferença %s)" % str(net._err))

	# 2) mesma conta que a simulação: 6 passos de andar a partir do oficial
	testes += 1
	var previsto := Vector2(m.x, m.y)
	m.x = oficial.x
	m.y = oficial.y
	m.sx = 0.0
	m.sy = 0.0
	for i in range(6):
		m.mx = 1.0
		m.my = 0.0
		sim.andar(m, DT)
		sim.colidir_cenario(m)
		sim.clamp_arena(m)
	if previsto.distance_to(Vector2(m.x, m.y)) > 0.01:
		falha.call("previsão (%s) diferente da simulação (%s)" % [str(previsto), str(Vector2(m.x, m.y))])

	# 3) diferença pequena: continua desenhando onde estava e a diferença vira _err
	testes += 1
	limpa.call()
	net._limpar_previsao()
	net._hist = comandos.call(3)
	oficial = Vector2(m.x, m.y)
	var na_tela := oficial + Vector2(0, 20)
	net._reconciliar(m, 0, na_tela, false)
	if Vector2(m.x, m.y).distance_to(na_tela) > 0.01:
		falha.call("diferença pequena deu tranco na tela (%s, esperado %s)" % [str(Vector2(m.x, m.y)), str(na_tela)])
	if net._pred.distance_to(na_tela - net._err) > 0.01 or net._err.length() < 1.0:
		falha.call("diferença pequena não foi guardada para sumir aos poucos")

	# 4) diferença grande (teleporte, puxão longo): pula direto
	testes += 1
	limpa.call()
	net._limpar_previsao()
	oficial = Vector2(m.x, m.y)
	net._reconciliar(m, 0, oficial + Vector2(net.PREV_SALTO + 50.0, 0), false)
	if net._err != Vector2.ZERO or Vector2(m.x, m.y).distance_to(oficial) > 0.01:
		falha.call("diferença grande não pulou direto")

	# 5) dash / atordoado / morto: não prevê (fica com o anfitrião)
	testes += 1
	for k in ["dash", "stun", "frz"]:
		limpa.call()
		net._limpar_previsao()
		m.set(k, 0.5)
		net._hist = comandos.call(3)
		net._reconciliar(m, 0, Vector2(m.x, m.y), false)
		if net._prevendo:
			falha.call("previu com %s ativo" % k)
	limpa.call()
	m.hp = 0.0
	net._reconciliar(m, 0, Vector2(m.x, m.y), false)
	if net._prevendo:
		falha.call("previu com o herói morto")

	# 6) o estado do anfitrião leva o último comando usado de cada lutador
	testes += 1
	limpa.call()
	var snap: Dictionary = net.snapshot()
	if not snap.has("ack") or snap["ack"].size() != sim.P.size():
		falha.call("estado do anfitrião sem 'ack' por lutador")

	net._limpar_previsao()
	print("   previsão: %d testes, ok = %s" % [testes, str(problemas.is_empty())])
	return problemas
