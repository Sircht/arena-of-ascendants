extends RefCounted
# VARREDURA DO MAPA: solta um bot em cada lugar apertado do mapa de 105 m (a cada 0,5 m, só onde o corpo
# encosta em alguma peça ou borda) e deixa a IA completa do jogo tirar ele de lá. Ninguém pode ficar preso.
# É assim que se acha fresta ruim: a luta dos 60 bots só passa por alguns lugares, isto passa por todos.
# Só o lado oeste e o meio: o leste é espelho. Se falhar, afaste a peça em ferramentas/mapa/layout.py.
# Devolve a lista de problemas.

const MAPA := preload("res://arena3d/mapa_modular.gd")
const PPM := 24.0
const PASSO := 1.0 / 30.0
const GRADE_M := 0.5
const SAIU_M := 1.5       # andou isto = não está preso
const LIMITE_S := 3.5


static func rodar(sim) -> Array:
	var problemas: Array = []
	var guarda := {}
	for k in ["render3d", "HALF3D", "RAD", "obstacles", "obstacles_tiro", "obs_draw", "floor_on", "mode", "state", "P",
			"walls", "traps", "areas", "proj", "DT"]:
		guarda[k] = sim.get(k)
	seed(105)
	var m = MAPA.new()
	sim.render3d = true
	sim.floor_on = false
	sim.HALF3D = Vector2(m.larg, m.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	sim.obstacles = m.retangulos_obstaculo(PPM, sim.CENTER)
	sim.obstacles_tiro = m.retangulos_tiro(PPM, sim.CENTER)
	sim.obs_draw = []
	sim.walls = []
	sim.mode = "1x1"
	sim.DT = PASSO
	var alvo = sim.make_fighter("war", sim.CENTER.x, true)
	alvo.team = 1
	alvo.invis_t = 999.0      # o bot não vê o alvo: só anda até o lugar marcado
	var testados := 0
	var presos: Array = []
	for ix in range(int(-m.larg * 0.5 / GRADE_M), 1):
		for iz in range(int(-m.prof * 0.5 / GRADE_M), int(m.prof * 0.5 / GRADE_M) + 1):
			var p := Vector2(ix, iz) * GRADE_M
			var c: Vector2 = sim.CENTER + p * PPM
			if not m.anda(m.celula(p.x, p.y)) or sim.corpo_apertado(c.x, c.y) or sim.BOT.livre(sim, c.x, c.y):
				continue
			testados += 1
			var destino := Vector2(0, 4) if (ix + iz) % 2 == 0 else Vector2(-p.x, p.y)
			if p.distance_to(destino) < 4.0:
				destino = Vector2(-20, 0)
			if not _sai(sim, c, sim.CENTER + destino * PPM, alvo):
				presos.append(p)
	for p in presos.slice(0, 6):
		problemas.append("Varredura: bot não sai de %s (m)" % p)
	if testados < 1500:
		problemas.append("Varredura: só %d lugares apertados testados" % testados)
	for k in guarda:
		sim.set(k, guarda[k])
	m.free()
	print("   varredura do mapa: %d lugares apertados, %d prendem" % [testados, presos.size()])
	return problemas


static func _sai(sim, de: Vector2, destino: Vector2, alvo) -> bool:
	var o = sim.make_fighter("war", de.x, true)
	o.team = 0
	o.x = de.x
	o.y = de.y
	o.okx = de.x
	o.oky = de.y
	sim.P = [o, alvo]
	var t := 0.0
	while t < LIMITE_S:
		t += PASSO
		o.ai_visto = destino
		sim.BOT.pensar(sim, o, alvo, PASSO)
		sim.andar(o, PASSO)
		sim.colidir_cenario(o)
		sim.clamp_arena(o)
		if Vector2(o.x, o.y).distance_to(de) > SAIU_M * PPM:
			return true
	return false
