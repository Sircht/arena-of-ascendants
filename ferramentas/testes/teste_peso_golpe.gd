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

	# 1. cada degrau é mais forte que o anterior em tremor e empurrão
	var ordem := ["continuo", "basico", "final", "skill", "ult"]
	for i in range(1, ordem.size()):
		var menor := FB.peso(ordem[i - 1])
		var maior := FB.peso(ordem[i])
		for campo in ["empurrao"] + (["tremor"] if i > 1 else []):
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
		if sim.fx.anims.any(func(anim): return anim.nm == "brilho_hit") or b.flash > 0.101:
			falha.call("clarão sobreposto ou longo: " + str(caso[0]))
		var esperado := FB.peso(caso[0])
		if sim.fx.hitstop != 0.0 or sim.fx.time_scale() != 1.0:
			falha.call("%s interrompeu o combate" % caso[0])
		if not is_equal_approx(sim.fx.shake, float(esperado["tremor"])):
			falha.call("%s: tremor %.2f, esperado %.2f" % [caso[0], sim.fx.shake, esperado["tremor"]])
		if absf(sim.fx.kick_v.length() - float(esperado["empurrao"])) > 0.01:
			falha.call("%s: empurrão %.2f, esperado %.2f" % [caso[0], sim.fx.kick_v.length(), esperado["empurrao"]])

	sim.fx = sim.FX.new()
	sim.ult_cinematic(sim.P[0])
	if sim.fx.flash_col.a > 0.0 or sim.fx.time_scale() != 1.0:
		falha.call("ativação da ult escureceu ou desacelerou a partida")
	for i in 10:
		sim.fx.kick(0.0, 2.0)
	if sim.fx.kick_v.length() > 2.201:
		falha.call("recuo acumulou sem limite")
	for fps in [30, 60, 120]:
		sim.fx = sim.FX.new()
		sim.fx.add_shake(12.0)
		var pico := 0.0
		for i in range(int(fps * 0.1) + 1):
			sim.fx.update(1.0 / fps)
			var v: Vector2 = sim.fx.offset()
			pico = maxf(pico, v.length())
			if sim.fx.offset() != v or sim.fx.hitstop > 0.0 or sim.fx.time_scale() != 1.0:
				falha.call("câmera instável ou pausa durante o pulso")
		if pico < 0.5 or pico > 1.801 or not sim.fx.offset().is_zero_approx():
			falha.call("pulso fora do limite a %d FPS" % fps)
	sim.fx.shake_mul = 0.0
	sim.fx.kick(0.0, 6.0)
	sim.fx.tremor_local(10.0)
	if not sim.fx.offset().is_zero_approx():
		falha.call("tremor desligado ainda move a câmera")
	sim.fx = fx_antes
	for k in GUARDAR:
		sim.set(k, salvo[k])
	print("  peso do golpe: %d casos" % casos.size())
	return problemas
