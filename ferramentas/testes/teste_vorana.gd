extends RefCounted
# Vorana: o que faz o kit dela ser dela. Brasa que explode, ult de três dashes, escudo só se o aro acertar,
# trilha do dash e os clipes do modelo.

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


# gasta a ult inteira apertando R em todo passo, com a mira em cima do alvo
static func _ult(sim, dx: float) -> Dictionary:
	var d := _dupla(sim, dx)
	var a = d[0]
	var b = d[1]
	b.maxhp = 90000.0
	b.hp = b.maxhp
	a.ult = 100.0
	a.cd["r"] = 0.0
	var dashes := 0
	for i in 60:
		sim.gtime += sim.DT
		a.ax = b.x
		a.ay = b.y
		if a.dash <= 0.0:
			a.pr = true
			SV.act(sim, a)
			if a.dash > 0.0:
				dashes += 1
		SV.passo(sim, a)
		a.x += a.dvx * minf(a.dash, sim.DT)
		a.y += a.dvy * minf(a.dash, sim.DT)
		a.dash = maxf(0.0, a.dash - sim.DT)
		sim.step_areas()
	a.pr = false
	return {"dashes": dashes, "dano": b.maxhp - b.hp, "resta": float(a.chg_t.get("vult", 0.0))}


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

	# A mira continua no alvo, mesmo alternando o lado de saída.
	var atiradora = _dupla(sim, 120.0)[0]
	atiradora.f = 0.0
	atiradora.ax = atiradora.x + 120.0
	atiradora.ay = atiradora.y
	for lado in [1, -1, 1]:
		sim.gtime += 0.33
		sim.proj = []
		SV.basico(sim, atiradora)
		if sim.proj.size() != 1:
			problemas.append("Ember: esperado um projétil por ataque")
			continue
		var tiro: Dictionary = sim.proj[0]
		var delta := Vector2(atiradora.ax - tiro.x, atiradora.ay - tiro.y)
		if (tiro.y - atiradora.y) * lado <= 0 or absf(delta.normalized().cross(Vector2(tiro.vx, tiro.vy).normalized())) > 0.001:
			problemas.append("Ember: mão ou mira incorreta")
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

	# ult: três dashes com uma barra só, e a rajada só pega quem está perto
	var perto := _ult(sim, 120.0)
	var longe := _ult(sim, 1500.0)
	var R: Dictionary = sim.sk(sim.P[0], "r")
	if int(perto["dashes"]) != int(R.get("dashes", 3)):
		problemas.append("Vorana: a ult deu %d dashes, o balance pede %d" % [perto["dashes"], int(R.get("dashes", 3))])
	if float(perto["dano"]) <= 0.0 or float(longe["dano"]) > 0.0:
		problemas.append("Vorana: rajada da ult errada (%.0f de dano perto, %.0f longe)" % [perto["dano"], longe["dano"]])
	if float(perto["resta"]) > 0.0:
		problemas.append("Vorana: a janela da ult tem de fechar no último dash")
	# parou de apertar: a janela acaba sozinha
	var so_um = _dupla(sim, 1500.0)[0]
	so_um.ult = 100.0
	so_um.cd["r"] = 0.0
	so_um.pr = true
	SV.act(sim, so_um)
	for i in int(float(R.get("duracao", 5.0)) * 30.0) + 3:
		SV.passo(sim, so_um)
	if SV.na_ult(so_um):
		problemas.append("Vorana: a janela da ult não acaba")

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

	# modelo: todos os clipes existem 
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["vorana"]
	var no: Node = (load(str(H["modelo"])) as PackedScene).instantiate()
	var ap: AnimationPlayer = no.find_children("*", "AnimationPlayer", true, false)[0]
	for c in ["idle", "run", "stun", "selecao", "tiro_d", "tiro_e", "q_engatilha", "e_aro", "ult_liga", "ult_giro", "risca", "die"]:
		if not ap.has_animation(c):
			problemas.append("Vorana: falta o clipe " + c)
	no.free()

	sim.P = salvo_p
	sim.mode = salvo_mode
	sim.gtime = salvo_t
	sim.DT = salvo_dt
	sim.proj = salvo_shots
	sim.areas = salvo_areas
	return problemas
