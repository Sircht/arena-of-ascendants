extends RefCounted
# Combo na tela: conta igual, mas sem aviso grande no meio da luta nem texto sobre o herói.
# Aparência do contador em data/feedback_combate.json, bloco combo_tela.

const FB := preload("res://combate/feedback.gd")
const CARTAS := preload("res://nucleo/cartas.gd")
const MINIMAPA := preload("res://interface/minimapa.gd")
const GUARDAR := ["P", "mode", "mstats", "combo_n", "combo_left", "best_combo", "gtime", "txt", "last_hit"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Combo na tela: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	var fx_antes = sim.fx

	sim.mode = "ffa"
	var a = sim.make_team_fighter("war", 0, 0)
	var b = sim.make_team_fighter("brom", 1, 0)
	a.x = sim.CENTER.x
	a.y = sim.CENTER.y
	b.x = a.x + 40.0
	b.y = a.y
	sim.P = [a, b]
	sim.fx = sim.FX.new()
	sim.combo_n = 0
	sim.best_combo = 0
	sim.txt = []

	# 1. 30 golpes seguidos contam, sem nenhuma faixa no meio da tela
	for i in range(30):
		b.hp = b.maxhp
		sim.dmg(b, 20.0, a, {"src": "b"})
	if sim.combo_n != 30 or sim.best_combo != 30:
		falha.call("30 golpes deviam contar 30, veio %d (maior %d)" % [sim.combo_n, sim.best_combo])
	if not sim.fx.banners.is_empty():
		falha.call("combo não devia abrir faixa: %s" % [sim.fx.avisos_na_ordem()])

	# 2. apanhar zera o combo sem escrever nada sobre isso
	sim.dmg(a, 20.0, b, {"src": "b"})
	if sim.combo_n != 0:
		falha.call("apanhar devia zerar o combo")
	if str(sim.txt).to_lower().contains("combo"):
		falha.call("combo que caiu não devia escrever texto sobre o herói")

	# 3. combo secreto de cartas: linha pequena em cima das skills, não faixa
	if not sim.CARD_COMBOS.is_empty():
		a.cards = (sim.CARD_COMBOS[0]["cartas"] as Array).duplicate()
		CARTAS.anunciar_combos(sim, a, [])
		if not sim.fx.banners.is_empty():
			falha.call("combo secreto não devia abrir faixa")
		if sim.fx.pontos_hud.size() != 1:
			falha.call("combo secreto devia aparecer na linha pequena em cima das skills")

	# 4. contador pequeno, só a partir de alguns golpes e sem cobrir o minimapa
	var c := FB.combo_tela()
	if int(c["minimo"]) < 3 or int(c["tamanho"]) > 16:
		falha.call("contador devia ser pequeno e não aparecer nos primeiros golpes")
	if float(c["y"]) + 6.0 > MINIMAPA.QUADRO.position.y - 5.0:
		falha.call("contador cobre o minimapa")

	sim.fx = fx_antes
	for k in GUARDAR:
		sim.set(k, salvo[k])
	print("  combo na tela: contagem, avisos e contador conferidos")
	return problemas
