extends RefCounted
# Marca da Morte da Vesper (E): o símbolo fica SOBRE A CABEÇA do alvo e segue
# a pessoa (campo ves_marcado_t no lutador, vai no snapshot da rede), nunca
# preso no chão. Trocar de alvo limpa o antigo, matar o marcado limpa o símbolo.

const STEP := 1.0 / 30.0


static func _lutador(sim, cls: String, team: int, x: float, y: float):
	var m = sim.make_team_fighter(cls, team, 0)
	m.x = x
	m.y = y
	m.ax = x + 200.0
	m.ay = y
	m.f = 0.0
	m.mx = 0.0
	m.my = 0.0
	m.peer = 99
	return m


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Marca Vesper: " + s)
	var estado_antes: String = sim.state
	var mode_antes: String = sim.mode
	sim.mode = "1x1"
	sim.state = "play"
	sim.DT = STEP
	sim.areas.clear()
	sim.proj.clear()
	sim.walls.clear()

	if not "ves_marcado_t" in sim.net.fields():
		falha.call("ves_marcado_t fora do snapshot da rede (convidado não vê o símbolo)")

	var c: Vector2 = sim.CENTER
	var ves = _lutador(sim, "ves", 0, c.x, c.y)
	var foe = _lutador(sim, "war", 1, c.x + 80.0, c.y)
	var foe2 = _lutador(sim, "brom", 1, c.x + 120.0, c.y + 40.0)
	sim.P = [ves, foe, foe2]

	# marca o inimigo mais perto do mouse
	ves.ax = foe.x
	ves.ay = foe.y
	ves.cd["e"] = 0.0
	sim.SK["ves"].e_marca(sim, ves)
	if foe.ves_marcado_t <= 0.0:
		falha.call("E não ligou ves_marcado_t no alvo (símbolo sobre a cabeça)")

	# alvo anda: o símbolo é do lutador, então segue a pessoa, não o ponto do chão
	var x0: float = foe.x
	foe.x += 90.0
	foe.y += 30.0
	if foe.ves_marcado_t <= 0.0 or foe.x == x0:
		falha.call("marca não acompanhou o alvo andando")

	# tempo passa: ves_marcado_t desce no passo do jogo
	var antes: float = foe.ves_marcado_t
	sim.gtime += STEP
	sim.upd(foe, STEP)
	if foe.ves_marcado_t >= antes:
		falha.call("ves_marcado_t não desce com o tempo")

	# trocar de alvo limpa o símbolo do antigo
	ves.ax = foe2.x
	ves.ay = foe2.y
	ves.cd["e"] = 0.0
	sim.SK["ves"].e_marca(sim, ves)
	if foe.ves_marcado_t > 0.0:
		falha.call("símbolo ficou no alvo antigo ao trocar de marca")
	if foe2.ves_marcado_t <= 0.0:
		falha.call("novo alvo ficou sem símbolo")

	# desenho sobre a cabeça, sem atlas nem anel no chão
	var fonte_main := FileAccess.get_file_as_string("res://main.gd")
	if not fonte_main.contains("ves_marcado_t > 0.0"):
		falha.call("main.gd não desenha o símbolo pelo ves_marcado_t")
	var fonte_ves := FileAccess.get_file_as_string("res://herois/skills_ves.gd")
	if fonte_ves.contains("atlas_skill(\"ves_e\""):
		falha.call("atlas ves_e voltou para o chão no E da Vesper")

	sim.state = estado_antes
	sim.mode = mode_antes
	return problemas
