extends RefCounted
# FLUXO DO MAPA: emboscada -> respiro -> saída justa. Confere cada ponto quente de "fluxo" em
# data/mapas3d/arena_definitiva.json (lado oeste e o espelho leste), com as colisões reais do jogo:
#   1. onde quer que o inimigo feche a passagem em volta da vítima, sobra uma saída até um respiro
#   2. o lugar de quem embosca também tem saída por outro lado (dá para contestar, não é toca segura)
#   3. o respiro fica a até 24 m andando, com cobertura a até 6 m, e o ponto quente não enxerga ele
#   4. ninguém nasce em cima de um ponto quente
#   5. a rota dos bots (A* do jogo) liga o ponto quente aos respiros
# Devolve a lista de problemas.

const MAPA := preload("res://arena3d/mapa_modular.gd")
const NAV := preload("res://ferramentas/testes/teste_mapa_modular.gd")
const PPM := 24.0
const BLOQUEIO_M := 2.0      # espaço que o inimigo fecha com o corpo e o golpe
const FUGA_MAX_M := 32.0     # caminho máximo até o respiro, mesmo dando a volta
const RESPIRO_MAX_M := 24.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var m = MAPA.new()
	var nav: Dictionary = NAV._grade(m)
	var guarda := {}
	for k in ["render3d", "HALF3D", "RAD", "obstacles", "floor_on"]:
		guarda[k] = sim.get(k)
	sim.render3d = true
	sim.floor_on = false
	sim.HALF3D = Vector2(m.larg, m.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	sim.obstacles = m.retangulos_obstaculo(PPM, sim.CENTER)
	var a: AStarGrid2D = sim.BOT.grade(sim)
	var fluxo: Dictionary = m.layout.get("fluxo", {})
	if fluxo.size() < 6:
		problemas.append("Fluxo: só %d pontos quentes no layout (mínimo 6)" % fluxo.size())
	var pior := 0.0
	for id in fluxo:
		for lado in [1.0, -1.0]:
			var f: Dictionary = fluxo[id]
			var nome := "Fluxo %s (%s)" % [f["nome"], "oeste" if lado > 0.0 else "leste"]
			var pos := _ponto(f["pos"], lado)
			var emb := _ponto(f["emboscada"], lado)
			var respiros: Array = f["respiros"].map(func(q) -> Vector2: return _ponto(q, lado))
			for de: Vector2 in [pos, emb]:
				for k in range(12):
					var inimigo := de + Vector2.from_angle(k * TAU / 12.0) * (4.0 if de == pos else 3.5)
					var d := _fuga(nav, de, inimigo, respiros)
					pior = maxf(pior, d)
					if d > FUGA_MAX_M:
						problemas.append("%s: inimigo em %s fecha a saída de %s" % [nome, inimigo, de])
			for r: Vector2 in respiros:
				var d := _fuga(nav, pos, Vector2(999, 999), [r])
				if d > RESPIRO_MAX_M:
					problemas.append("%s: respiro %s a %.0f m (máximo %.0f)" % [nome, r, d, RESPIRO_MAX_M])
				if m.linha_visao_livre(pos, r):
					problemas.append("%s: do ponto quente dá para ver o respiro %s" % [nome, r])
				var cob := INF
				for inst in m.instancias:
					for c: Rect2 in inst["rects"]:
						cob = minf(cob, r.distance_to(r.clamp(c.position, c.end)))
				if cob > 6.0:
					problemas.append("%s: respiro %s sem cobertura perto (%.1f m)" % [nome, r, cob])
				var rota := a.get_point_path(sim.BOT.celula_livre(a, sim.CENTER + pos * PPM), sim.BOT.celula_livre(a, sim.CENTER + r * PPM), false)
				if rota.is_empty():
					problemas.append("%s: bot não acha caminho até o respiro %s" % [nome, r])
			for s in m.layout["spawns_ffa"] + m.layout["spawns_times"]:
				if Vector2(s[0], s[1]).distance_to(pos) < 4.0:
					problemas.append("%s: alguém nasce em cima do ponto quente (%s)" % [nome, s])
	for k in guarda:
		sim.set(k, guarda[k])
	m.free()
	print("   fluxo do mapa: %d pontos quentes, pior fuga até um respiro %.0f m, ok = %s" % [fluxo.size() * 2, pior, problemas.is_empty()])
	return problemas


static func _ponto(p: Array, lado: float) -> Vector2:
	return Vector2(float(p[0]) * lado, float(p[1]))


# menor caminho (m) de `de` até algum dos alvos com um inimigo fechando BLOQUEIO_M em volta dele.
# Inimigo já em cima da parede ou da própria vítima não conta (0).
static func _fuga(nav: Dictionary, de: Vector2, inimigo: Vector2, alvos: Array) -> float:
	var livre: PackedByteArray = (nav["livre"] as PackedByteArray).duplicate()
	var w: int = nav["w"]
	var raio := int(BLOQUEIO_M / 0.5) + 1
	var c := Vector2i(floori((inimigo.x + float(nav["larg"]) * 0.5) / 0.5), floori((inimigo.y + float(nav["prof"]) * 0.5) / 0.5))
	for j in range(maxi(0, c.y - raio), mini(int(nav["h"]), c.y + raio + 1)):
		for i in range(maxi(0, c.x - raio), mini(w, c.x + raio + 1)):
			if NAV._ponto(nav, j * w + i).distance_to(inimigo) <= BLOQUEIO_M:
				livre[j * w + i] = 0
	var k0: int = NAV._indice(nav, de)
	if k0 < 0 or livre[k0] == 0:
		return INF if inimigo.x > 900.0 else 0.0
	# busca em largura com passo reto 5 e diagonal 7 (décimos de metro)
	var dist := {k0: 0}
	var baldes := {0: [k0]}
	var fim := {}
	for q: Vector2 in alvos:
		fim[NAV._indice(nav, q)] = true
	for d in range(0, 600):
		for k: int in baldes.get(d, []):
			if dist[k] != d:
				continue
			if fim.has(k):
				return d / 10.0
			for v in [[1, 0, 5], [-1, 0, 5], [0, 1, 5], [0, -1, 5], [1, 1, 7], [1, -1, 7], [-1, 1, 7], [-1, -1, 7]]:
				var n: int = k + v[0] + v[1] * w
				if n < 0 or n >= livre.size() or livre[n] == 0 or (v[2] == 7 and (livre[k + v[0]] == 0 or livre[k + v[1] * w] == 0)):
					continue
				if d + v[2] < int(dist.get(n, 1 << 30)):
					dist[n] = d + v[2]
					if not baldes.has(d + v[2]):
						baldes[d + v[2]] = []
					baldes[d + v[2]].append(n)
	return INF
