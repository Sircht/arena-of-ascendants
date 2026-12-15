extends RefCounted
# Testes dos rerolls do draft: 2 por round para cada jogador, renovando a cada
# round, com o anfitrião validando em rede (pedido além do limite não sorteia).
# Número em data/cartas.json, config.rerolls_por_round. Devolve os problemas.

const GUARDAR := ["P", "mode", "rodada", "card_open", "card_opts", "card_pick", "card_rolls", "card_rolls_max"]


static func _ids(opts: Array) -> Array:
	return opts.map(func(c): return str(c.get("id", "")))


static func rodar(sim) -> Array:
	var problemas: Array = []
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	var papel_antes: String = sim.net.role
	var falha := func(s: String): problemas.append("Reroll de cartas: " + s)
	var testes := 0

	# 1. o número vem do dado modular e é 2 por round
	testes += 1
	if sim.rerolls_por_round() != 2:
		falha.call("rerolls_por_round() = %d (esperado 2, de data/cartas.json)" % sim.rerolls_por_round())

	# 2. local: usa os 2, o terceiro pedido não muda nada
	testes += 1
	sim.mode = "ffa"
	sim.rodada = 1
	var eu = sim.make_fighter("war", sim.CENTER.x, false)
	eu.team = 0
	eu.cards = []
	eu.mods = {}
	sim.P = [eu]
	sim.reiniciar_rerolls_do_round()
	sim.card_opts = sim.roll_cards(eu, 3)
	sim.card_open = true
	sim.card_pick = -1
	if sim.card_rolls != 2 or sim.card_rolls_max != 2:
		falha.call("round começou com %d/%d rerolls (esperado 2/2)" % [sim.card_rolls, sim.card_rolls_max])
	sim.reroll_cards()
	if sim.card_rolls != 1:
		falha.call("depois do 1o reroll restaram %d (esperado 1)" % sim.card_rolls)
	sim.reroll_cards()
	if sim.card_rolls != 0:
		falha.call("depois do 2o reroll restaram %d (esperado 0)" % sim.card_rolls)
	var antes := _ids(sim.card_opts)
	sim.reroll_cards()
	if sim.card_rolls != 0 or _ids(sim.card_opts) != antes:
		falha.call("3o reroll no mesmo round sorteou cartas novas")

	# 3. round novo renova os 2 (e start_card_round é quem chama a renovação)
	testes += 1
	sim.reiniciar_rerolls_do_round()
	if sim.card_rolls != 2:
		falha.call("round novo não renovou os rerolls (%d restantes)" % sim.card_rolls)
	var fonte := FileAccess.get_file_as_string("res://main.gd")
	var trecho := fonte.substr(fonte.find("func start_card_round()"), 400)
	if not trecho.contains("reiniciar_rerolls_do_round()"):
		falha.call("start_card_round não renova os rerolls do round")

	# 4. rede: o anfitrião guarda o contador de cada jogador e valida o limite
	testes += 1
	var remoto = sim.make_fighter("war", sim.CENTER.x + 40.0, false)
	remoto.team = 1
	remoto.cards = []
	remoto.mods = {}
	remoto.peer = 999001
	sim.net.role = "host"
	sim.net.oferecer_cartas(remoto, sim.roll_cards(remoto, 3))
	if not sim.net.cartas_pend.has(remoto.peer):
		falha.call("anfitrião não registrou as cartas do jogador remoto")
	else:
		var pend: Dictionary = sim.net.cartas_pend[remoto.peer]
		if int(pend["rolls"]) != 2 or int(pend["rolls_max"]) != 2:
			falha.call("jogador remoto começou o round com %d/%d rerolls (esperado 2/2)" % [int(pend["rolls"]), int(pend["rolls_max"])])
		if not sim.net.rerolar_remoto(remoto.peer) or int(pend["rolls"]) != 1:
			falha.call("1o reroll remoto recusado ou contador errado (%d)" % int(pend["rolls"]))
		if not sim.net.rerolar_remoto(remoto.peer) or int(pend["rolls"]) != 0:
			falha.call("2o reroll remoto recusado ou contador errado (%d)" % int(pend["rolls"]))
		var opts_antes := _ids(pend["opts"])
		if sim.net.rerolar_remoto(remoto.peer):
			falha.call("anfitrião aceitou 3o reroll no mesmo round")
		if int(pend["rolls"]) != 0 or _ids(pend["opts"]) != opts_antes:
			falha.call("reroll além do limite mudou as cartas ou o contador no anfitrião")
		# round seguinte: oferecer de novo renova os 2 daquele jogador
		sim.net.oferecer_cartas(remoto, sim.roll_cards(remoto, 3))
		pend = sim.net.cartas_pend[remoto.peer]
		if int(pend["rolls"]) != 2:
			falha.call("round seguinte não renovou os rerolls do jogador remoto (%d)" % int(pend["rolls"]))
		sim.net.cartas_pend.erase(remoto.peer)
	sim.net.role = papel_antes

	for k in GUARDAR:
		sim.set(k, salvo[k])
	print("   reroll de cartas: %d testes, ok = %s" % [testes, str(problemas.is_empty())])
	return problemas
