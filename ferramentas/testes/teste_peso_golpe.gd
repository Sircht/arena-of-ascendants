extends RefCounted
# Peso dos golpes: básico, final de combo, skill e ult precisam ser sentidos em degraus,
# com o dano de verdade de cada herói. Números em data/feedback_combate.json, bloco peso_golpe.

const FB := preload("res://combate/feedback.gd")
const GUARDAR := ["P", "mode", "mstats", "combo_n", "combo_left", "best_combo", "gtime", "txt", "last_hit"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Peso do golpe: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	var fx_antes = sim.fx

	# 1. cada degrau é mais forte que o anterior em pausa, tremor e empurrão
	var ordem := ["continuo", "basico", "final", "skill", "ult"]
	for i in range(1, ordem.size()):
		var menor := FB.peso(ordem[i - 1])
		var maior := FB.peso(ordem[i])
		for campo in ["pausa_s", "empurrao"] + (["tremor"] if i > 1 else []):
			if float(maior[campo]) <= float(menor[campo]):
				falha.call("%s: %s não passa de %s" % [campo, ordem[i], ordem[i - 1]])

	# 2. golpe de verdade, com o dano do balance.json: o que a câmera e a pausa recebem
	sim.mode = "1x1"
	var war: Dictionary = sim.sk(sim.make_team_fighter("war", 0, 0), "b")
	var casos := [["basico", float(war["dano"]), {"src": "b"}], ["final", float(war["dano_final"]), {"src": "b"}],
		["skill", 180.0, {"src": "q"}], ["ult", 300.0, {"src": "r"}], ["continuo", 90.0, {"src": "r", "dot": true}]]
	for caso in casos:
		var a = sim.make_team_fighter("war", 0, 0)
		var b = sim.make_team_fighter("brom", 1, 0)
		a.x = sim.CENTER.x
		a.y = sim.CENTER.y
		b.x = a.x + 40.0
		b.y = a.y
		sim.P = [a, b]
		sim.fx = sim.FX.new()
		sim.dmg(b, caso[1], a, caso[2])
		var esperado := FB.peso(caso[0])
		if not is_equal_approx(sim.fx.hitstop, float(esperado["pausa_s"])):
			falha.call("%s: pausa %.3f, esperado %.3f" % [caso[0], sim.fx.hitstop, esperado["pausa_s"]])
		if not is_equal_approx(sim.fx.shake, float(esperado["tremor"]) * sim.fx.shake_mul):
			falha.call("%s: tremor %.2f, esperado %.2f" % [caso[0], sim.fx.shake, esperado["tremor"]])
		if absf(sim.fx.kick_v.length() - float(esperado["empurrao"])) > 0.01:
			falha.call("%s: empurrão %.2f, esperado %.2f" % [caso[0], sim.fx.kick_v.length(), esperado["empurrao"]])

	sim.fx = fx_antes
	for k in GUARDAR:
		sim.set(k, salvo[k])
	print("  peso do golpe: %d casos" % casos.size())
	return problemas
