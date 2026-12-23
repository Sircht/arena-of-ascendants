extends RefCounted
# DESVIO DO BOT ENCURRALADO (nucleo/bot.gd, desviar). As três posições vieram de lutas de 60 bots em que
# um bot ficou mais de 3 s no mesmo metro: ele trocava de lado (ou avançava e recuava) várias vezes por segundo.
#   A. num beco de peças do mapa e B. na frente de três pilares do Atlas: não pode ficar mudando de ideia
#   C. apertado entre uma peça e os pilares, com uma única saída: tem que sair por ela
# Devolve a lista de problemas.

const PASSO := 1.0 / 30.0
const VEL := 130.0          # velocidade típica de um bot (px/s)
const SEGUNDOS := 2.0
const MAX_VOLTAS := 4       # meia-voltas aceitas em 2 s na frente dos pilares (antes: 11)
const MAX_VOLTAS_BECO := 8  # no beco aceita mais: em algumas direções ele insiste contra a parede (antes: 57)

const BECO := [Rect2(534, -458, 12, 108), Rect2(606, -494, 12, 36), Rect2(540, -464, 72, 12),
	Rect2(684, -410, 24, 144), Rect2(576, -374, 96, 72), Rect2(552, -506, 48, 24)]
const PECAS_B := [Rect2(420, 94, 96, 24), Rect2(276, -14, 48, 24)]
const PILARES_B := [Vector2(352, 79), Vector2(397, 78), Vector2(442, 77)]
const APERTO := [Rect2(1020, 538, 96, 96), Rect2(1152, 664, 48, 36), Rect2(972, 694, 144, 24)]
const PILARES_C := [Vector2(1113, 700), Vector2(1073, 680), Vector2(1032, 660)]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var guarda := {}
	for k in ["render3d", "HALF3D", "RAD", "obstacles", "floor_on", "walls", "DT", "mode", "my_cls", "foe_cls", "enemy_cls", "ally_cls", "auto_play", "state", "P"]:
		guarda[k] = sim.get(k)
	sim.mode = "1x1"
	sim.my_cls = "war"
	sim.enemy_cls = "war"
	sim.foe_cls = ["war"]
	sim.ally_cls = []
	sim.begin()
	sim.start_round()
	sim.render3d = true
	sim.floor_on = false
	sim.DT = PASSO
	sim.HALF3D = Vector2(1440, 1440)
	sim.RAD = sim.HALF3D
	var pior_a := 0
	for i in range(16):
		var quer := Vector2.RIGHT.rotated(i * TAU / 16.0)
		pior_a = maxi(pior_a, int(_andar(sim, BECO, [], Vector2(613, -398), quer)["voltas"]))
	if pior_a > MAX_VOLTAS_BECO:
		problemas.append("Desvio do bot: num beco ele deu meia-volta %d vezes em 2 s" % pior_a)
	# aqui o bot mira o próximo ponto do caminho, que fica do outro lado dos pilares
	var pior_b := int(_andar(sim, PECAS_B, PILARES_B, Vector2(391, 30), Vector2.ZERO, Vector2(396, 70))["voltas"])
	if pior_b > MAX_VOLTAS:
		problemas.append("Desvio do bot: na frente dos pilares do Atlas ele deu meia-volta %d vezes em 2 s" % pior_b)
	var c := _andar(sim, APERTO, PILARES_C, Vector2(1097, 648), Vector2(0.99, -0.16))
	if float(c["longe"]) < 24.0:
		problemas.append("Desvio do bot: apertado entre a peça e os pilares, só saiu %.0f px do lugar" % float(c["longe"]))
	for k in guarda:
		sim.set(k, guarda[k])
	return problemas


# anda 2 s querendo ir sempre para `quer` (ou para o ponto `alvo`, se vier); conta as meia-voltas e o quanto se afastou do começo
static func _andar(sim, pecas: Array, pilares: Array, de: Vector2, quer: Vector2, alvo := Vector2.INF) -> Dictionary:
	sim.obstacles = pecas.duplicate()
	sim.walls.clear()
	for p in pilares:
		sim.walls.append({"x": p.x, "y": p.y, "r": 26.0, "t": 9.0})
	var o = load("res://nucleo/lutador.gd").new()
	o.x = de.x
	o.y = de.y
	var antes := Vector2.ZERO
	var voltas := 0
	var longe := 0.0
	for i in range(int(SEGUNDOS / PASSO)):
		if alvo != Vector2.INF:
			quer = (alvo - Vector2(o.x, o.y)).normalized()
		var mv: Vector2 = sim.BOT.desviar(sim, o, quer)
		if mv.dot(antes) < 0.0:
			voltas += 1
		antes = mv
		o.x += mv.x * VEL * PASSO
		o.y += mv.y * VEL * PASSO
		sim.colidir_cenario(o)
		longe = maxf(longe, Vector2(o.x, o.y).distance_to(de))
	return {"voltas": voltas, "longe": longe}
