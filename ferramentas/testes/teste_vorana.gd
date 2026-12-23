extends RefCounted
# Vorana: o que faz o kit dela ser dela. Brasa que explode, ult que premia andar, escudo só se o aro acertar,
# trilha do dash e o clipe de giro no mesmo ritmo dos tiros.

const SV := preload("res://herois/skills_vorana.gd")


static func _limpa(sim) -> void:
	sim.proj = []
	sim.areas = []


static func _dupla(sim, dx: float) -> Array:
	var a = sim.make_fighter("vorana", sim.CENTER.x, false)
	var b = sim.make_fighter("brom", sim.CENTER.x + dx, true)
	a.team = 0
	b.team = 1
	for m in [a, b]:
		m.y = sim.CENTER.y
		m.mods = {}
		m.inv = 0.0
	b.blk = false
	sim.P = [a, b]
	_limpa(sim)
	return [a, b]


# 1 s de ult ligada; devolve quantos tiros saíram, em quantos quadrantes e quanto o dash recarregou
static func _ult(sim, vel: float) -> Dictionary:
	var a = _dupla(sim, 900.0)[0]
	a.set_meta("vor_fim", sim.gtime + 5.0)
	a.cd["s"] = 7.0
	a.vx = vel
	var tiros := 0
	var lados := {}
	for i in int(round(1.0 / sim.DT)):
		sim.gtime += sim.DT
		a.cd["b"] = maxf(0.0, float(a.cd["b"]) - sim.DT)
		sim.proj = []
		SV.act(sim, a)
		for s in sim.proj:
			tiros += 1
			lados[int(fposmod(atan2(float(s["vy"]), float(s["vx"])), TAU) / (PI / 2.0))] = true
	return {"tiros": tiros, "lados": lados.size(), "recarga": 7.0 - float(a.cd["s"])}


static func rodar(sim) -> Array:
	var problemas: Array = []
	var salvo_p: Array = sim.P
	var salvo_mode: String = sim.mode
	var salvo_t: float = sim.gtime
	var salvo_shots: Array = sim.proj
	var salvo_areas: Array = sim.areas
	var salvo_dt: float = sim.DT
	sim.mode = "1x1"
	sim.DT = 1.0 / 30.0

	# Brasa: o Q marca, o tiro seguinte explode uma vez só
	var d := _dupla(sim, 60.0)
	SV.acertou(sim, d[0], d[1], "b")
	if sim.areas.size() != 0:
		problemas.append("Vorana: tiro sem Brasa não pode explodir")
	SV.acertou(sim, d[0], d[1], "q")
	if not SV.com_brasa(sim, d[0], d[1]):
		problemas.append("Vorana: o Q não deixou Brasa")
	SV.acertou(sim, d[0], d[1], "b")
	if sim.areas.size() != 1 or SV.com_brasa(sim, d[0], d[1]):
		problemas.append("Vorana: o tiro no alvo com Brasa tem de explodir e apagar a Brasa")
	SV.acertou(sim, d[0], d[1], "b")
	if sim.areas.size() != 1:
		problemas.append("Vorana: a mesma Brasa explodiu duas vezes")

	# ult: todos os lados, andar vale o dobro e recarrega o dash
	var andando := _ult(sim, 180.0)
	var parada := _ult(sim, 0.0)
	if int(andando["lados"]) < 4:
		problemas.append("Vorana: a ult não atirou para todos os lados (%d de 4)" % andando["lados"])
	if float(andando["tiros"]) < float(parada["tiros"]) * 1.4:
		problemas.append("Vorana: andar na ult tem de atirar bem mais (%d andando, %d parada)" % [andando["tiros"], parada["tiros"]])
	if float(andando["recarga"]) < 2.0 or float(parada["recarga"]) > 0.05:
		problemas.append("Vorana: só andar recarrega o dash (%.2f andando, %.2f parada)" % [andando["recarga"], parada["recarga"]])

	# E: escudo só se acertar alguém
	for caso in [[40.0, true], [600.0, false]]:
		d = _dupla(sim, caso[0])
		SV._aro_bate(sim, {"o": d[0], "k": "c", "x": d[0].x, "y": d[0].y, "r": float(sim.sk(d[0], "e").get("raio", 82.0))})
		if (d[0].escudo > 0.0) != caso[1]:
			problemas.append("Vorana: escudo do E errado com alvo a %d px" % int(caso[0]))

	# SHIFT deixa a trilha queimando
	d = _dupla(sim, 600.0)
	SV.shift(sim, d[0], 0.0)
	if sim.areas.is_empty() or float(sim.areas[0].get("dur", 0.0)) <= 0.0:
		problemas.append("Vorana: o dash não deixou trilha")

	# modelo: todos os clipes existem e o giro dura uma volta da simulação
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["vorana"]
	var no: Node = (load(str(H["modelo"])) as PackedScene).instantiate()
	var ap: AnimationPlayer = no.find_children("*", "AnimationPlayer", true, false)[0]
	for c in ["idle", "run", "stun", "selecao", "tiro_d", "tiro_e", "q_engatilha", "e_aro", "ult_liga", "ult_giro", "risca", "die"]:
		if not ap.has_animation(c):
			problemas.append("Vorana: falta o clipe " + c)
	if ap.has_animation("ult_giro") and absf(ap.get_animation("ult_giro").length - SV.VOLTA_S) > 0.02:
		problemas.append("Vorana: ult_giro com %.2f s e a simulação gira em %.2f s" % [ap.get_animation("ult_giro").length, SV.VOLTA_S])
	no.free()

	sim.P = salvo_p
	sim.mode = salvo_mode
	sim.gtime = salvo_t
	sim.DT = salvo_dt
	sim.proj = salvo_shots
	sim.areas = salvo_areas
	return problemas
