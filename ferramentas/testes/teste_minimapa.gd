extends RefCounted
# MINIMAPA (interface/minimapa.gd): fica dentro da tela, norte para cima, e nunca entrega inimigo
# que o time não está vendo. A figura (minimapa.png) existe e o mapa a devolve para a interface.
# Devolve a lista de problemas.

const MINI := preload("res://interface/minimapa.gd")
const MAPA := preload("res://arena3d/mapa_modular.gd")
const PPM := 24.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var guarda := {}
	for k in ["render3d", "HALF3D", "RAD", "mode", "state", "P", "foe_cls", "my_cls", "match_vs", "los_mapa", "obstacles", "obs_draw", "spawns_mapa", "floor_on"]:
		guarda[k] = sim.get(k)
	var m = MAPA.new()
	if m.minimapa() == null:
		problemas.append("Minimapa: o mapa não tem figura")
	sim.render3d = true
	sim.floor_on = false
	sim.HALF3D = Vector2(m.larg, m.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	m.free()
	if not Rect2(0, 0, 960, 600).encloses(MINI.QUADRO):
		problemas.append("Minimapa: fora da tela (%s)" % MINI.QUADRO)
	var meio: Vector2 = MINI.ponto(sim, sim.CENTER)
	if meio.distance_to(MINI.QUADRO.get_center()) > 0.5:
		problemas.append("Minimapa: o centro do mapa não cai no centro do quadro")
	var norte: Vector2 = MINI.ponto(sim, sim.CENTER + Vector2(0, -sim.HALF3D.y))
	var leste: Vector2 = MINI.ponto(sim, sim.CENTER + Vector2(sim.HALF3D.x, 0))
	if norte.y >= meio.y or leste.x <= meio.x:
		problemas.append("Minimapa: norte não está para cima ou leste não está à direita")
	if not MINI.QUADRO.grow(0.5).has_point(norte) or not MINI.QUADRO.grow(0.5).has_point(leste):
		problemas.append("Minimapa: a ponta do mapa sai do quadro")
	sim.mode = "duelo"
	sim.match_vs = "bots"
	sim.my_cls = sim.ORDER[0]
	sim.foe_cls = [sim.ORDER[1]]
	sim.begin()
	sim.start_round()
	var rival = sim.P[1]
	sim.los_mapa = func(_t: int, _o) -> bool: return false
	if MINI.visiveis(sim).has(rival):
		problemas.append("Minimapa: mostra inimigo que o time não vê")
	if not MINI.visiveis(sim).has(sim.P[0]):
		problemas.append("Minimapa: não mostra o próprio jogador")
	sim.los_mapa = func(_t: int, _o) -> bool: return true
	rival.x = sim.P[0].x + 60.0
	rival.y = sim.P[0].y
	if not MINI.visiveis(sim).has(rival):
		problemas.append("Minimapa: não mostra inimigo à vista")
	for k in guarda:
		sim.set(k, guarda[k])
	return problemas
