extends RefCounted
# TRAVESSIA DOS 60 BOTS no mapa de verdade (data/mapas3d/arena_definitiva.json).
#   A. travessia: 60 bots nascem nos 60 pontos do mapa e cada um vai até o nascimento do lado oposto,
#      com o caminho (A*), o desvio, a velocidade e a colisão reais do jogo. Todos têm que chegar,
#      ninguém fica parado no mesmo lugar, o tráfego usa várias rotas e ninguém empilha no caminho.
#   B. luta: 60 bots, todos contra todos, com a zona, as skills e a IA completa do jogo. Ninguém fica
#      preso querendo andar, ninguém sai do chão e o round termina sozinho.
# Devolve a lista de problemas.

const MAPA := preload("res://arena3d/mapa_modular.gd")
const PPM := 24.0
const PASSO := 1.0 / 30.0
const N := 60
const PRESO_S := 3.0        # querer andar e não sair de um raio de 1 m por este tempo = preso
const CHEGOU_M := 1.5
static var semente := 60105   # outra semente = outra luta (ferramentas/testar_sementes.gd)


static func rodar(sim) -> Array:
	var problemas: Array = []
	var guarda := {}
	for k in ["render3d", "HALF3D", "RAD", "obstacles", "obstacles_tiro", "obs_draw", "floor_on", "mode", "state", "P",
			"spawns_mapa", "spawns_times_mapa", "ffa_n", "ffa_duplas", "foe_cls", "my_cls", "match_vs", "auto_play", "diff",
			"equipes_partida", "los_mapa", "walls", "traps", "areas", "proj", "DT"]:
		guarda[k] = sim.get(k)
	# start_round limpa o elenco anterior: preserve o salvo para os próximos testes.
	sim.P = []
	seed(semente)
	var m = MAPA.new()
	sim.render3d = true
	sim.floor_on = false
	sim.HALF3D = Vector2(m.larg, m.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	sim.obstacles = m.retangulos_obstaculo(PPM, sim.CENTER)
	sim.obstacles_tiro = m.retangulos_tiro(PPM, sim.CENTER)
	sim.obs_draw = m.moitas_obs(PPM, sim.CENTER)
	sim.spawns_mapa = m.spawns().map(func(p) -> Vector2: return sim.CENTER + Vector2(p[0], p[1]) * PPM)
	sim.equipes_partida = []
	sim.mode = "ffa"
	sim.match_vs = "bots"
	sim.ffa_duplas = false
	sim.ffa_n = N
	sim.auto_play = true
	sim.diff = 1
	sim.my_cls = sim.ORDER[0]
	sim.foe_cls = range(1, N).map(func(i: int) -> String: return sim.ORDER[i % sim.ORDER.size()])
	# a visão de cada bot passa pela regra do mapa (parede alta e platô), como em arena3d/jogo_base.gd
	var raio: float = sim.gv("visao_raio", 316.0) / PPM
	sim.los_mapa = func(time: int, o) -> bool:
		var alvo := Vector2(o.x - sim.CENTER.x, o.y - sim.CENTER.y) / PPM
		for a in sim.P:
			if a.team == time and a.hp > 0.0:
				var de := Vector2(a.x - sim.CENTER.x, a.y - sim.CENTER.y) / PPM
				var d := de.distance_to(alvo)
				if d < 4.0 or (d <= raio and m.linha_visao_livre(de, alvo)) or m.revela_mirante(de, alvo):
					return true
		return false
	sim.begin()
	sim.start_round()
	if sim.P.size() != N:
		problemas.append("Travessia 60: a partida abriu com %d lutadores" % sim.P.size())
	else:
		_travessia(sim, m, problemas)
		_luta(sim, m, problemas)
	# A luta acabou; rompa os ciclos antes de devolver o elenco original.
	sim.desvincular_elenco()
	for k in guarda:
		sim.set(k, guarda[k])
	m.free()
	return problemas


static func _pos(sim, o) -> Vector2:
	return Vector2(o.x - sim.CENTER.x, o.y - sim.CENTER.y) / PPM


# Rect2 (m) de tudo que para o corpo, para conferir se alguém terminou dentro de algo
static func _dentro_de_algo(m, p: Vector2) -> bool:
	if not m.anda(m.celula(p.x, p.y)):
		return true
	for s in m.solidos:
		if Rect2(s[0] - s[2] * 0.5, s[1] - s[3] * 0.5, s[2], s[3]).grow(-0.05).has_point(p):
			return true
	return false


static func _travessia(sim, m, problemas: Array) -> void:
	var destino: Array = []
	var inicio: Array = []
	for o in sim.P:
		inicio.append(_pos(sim, o))
	# cada um vai para o nascimento mais perto do ponto oposto ao seu, sem repetir destino
	var sobra: Array = sim.spawns_mapa.duplicate()
	for o in sim.P:
		var ideal: Vector2 = sim.CENTER * 2.0 - Vector2(o.x, o.y)
		sobra.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(ideal) < b.distance_squared_to(ideal))
		destino.append(sobra.pop_front())
	for a in range(N):
		for b in range(a + 1, N):
			if (inicio[a] as Vector2).distance_to(inicio[b]) < 2.0:
				problemas.append("Travessia 60: bots %d e %d nascem empilhados" % [a, b])
	sim.DT = PASSO
	var chegou: Array = []
	chegou.resize(N)
	chegou.fill(-1.0)
	var ancora: Array = inicio.duplicate()
	var parado: Array = []
	parado.resize(N)
	parado.fill(0.0)
	var pior_parado := 0.0
	var pior_onde := ""
	var setores := {}         # setor de 7,5 m -> quem passou por ele
	var pilha_max := 0
	var t := 0.0
	while t < 60.0 and chegou.has(-1.0):
		t += PASSO
		for i in range(N):
			if chegou[i] >= 0.0:
				continue
			var o = sim.P[i]
			var quer: Vector2 = sim.BOT.desviar(sim, o, sim.BOT.caminho(sim, o, destino[i]))
			o.mx = quer.x
			o.my = quer.y
			sim.andar(o, PASSO)
			sim.colidir_cenario(o)
			sim.clamp_arena(o)
			var p := _pos(sim, o)
			setores[Vector3i(floori(p.x / 7.5), floori(p.y / 7.5), i)] = true
			if p.distance_to(ancora[i]) > 1.0:
				ancora[i] = p
				parado[i] = 0.0
			else:
				parado[i] += PASSO
				if parado[i] > pior_parado:
					pior_parado = parado[i]
					pior_onde = "bot %d (%s) em %s" % [i, o.cls, p]
			if Vector2(o.x, o.y).distance_to(destino[i]) < CHEGOU_M * PPM:
				chegou[i] = t
		# quantos bots andando cabem no mesmo metro (gargalo entupido apareceria aqui)
		if int(t / PASSO) % 15 == 0:
			var metro := {}
			for i in range(N):
				if chegou[i] < 0.0:
					var c := Vector2i((_pos(sim, sim.P[i])).floor())
					metro[c] = int(metro.get(c, 0)) + 1
					pilha_max = maxi(pilha_max, metro[c])
	var faltam := 0
	var maior := 0.0
	var soma := 0.0
	for i in range(N):
		if chegou[i] < 0.0:
			faltam += 1
			problemas.append("Travessia 60: bot %d (%s) não atravessou, parou em %s indo para %s" % [i, sim.P[i].cls, _pos(sim, sim.P[i]), (destino[i] - sim.CENTER) / PPM])
		else:
			maior = maxf(maior, chegou[i])
			soma += chegou[i]
	if pior_parado > PRESO_S:
		problemas.append("Travessia 60: %s ficou %.1f s no mesmo metro" % [pior_onde, pior_parado])
	if pilha_max > 6:
		problemas.append("Travessia 60: %d bots no mesmo metro (gargalo entupido)" % pilha_max)
	# rotas: nenhum setor de 7,5 m pode ser passagem de todo mundo, e o mapa inteiro tem que ser usado
	var por_setor := {}
	for k: Vector3i in setores:
		var s := Vector2i(k.x, k.y)
		por_setor[s] = int(por_setor.get(s, 0)) + 1
	var mais_usado: int = por_setor.values().max()
	if mais_usado > N * 0.75:
		problemas.append("Travessia 60: %d de %d bots passam pelo mesmo setor (rota única)" % [mais_usado, N])
	if por_setor.size() < 90:
		problemas.append("Travessia 60: só %d setores de 7,5 m usados (tráfego espremido)" % por_setor.size())
	print("   travessia 60 bots: %d chegaram, média %.1f s, último %.1f s, maior parada %.1f s, até %d no mesmo metro, %d setores usados, setor mais cheio %d/60" % [
		N - faltam, soma / maxi(1, N - faltam), maior, pior_parado, pilha_max, por_setor.size(), mais_usado])


static func _luta(sim, m, problemas: Array) -> void:
	sim.start_round()
	sim.card_open = false
	sim.state = "play"
	var ancora: Array = []
	var parado: Array = []
	for o in sim.P:
		o.bot = true
		ancora.append(_pos(sim, o))
		parado.append(0.0)
	var presos := {}
	var fora := 0
	var pior := 0.0
	var quadrantes := {}
	var t := 0.0
	while t < 100.0 and sim.round_end_t < 0.0 and sim.state == "play":
		t += PASSO
		sim.tick(PASSO)
		sim.card_open = false
		for i in range(N):
			var o = sim.P[i]
			if o.hp <= 0.0:
				continue
			var p := _pos(sim, o)
			quadrantes[Vector2i(signi(int(p.x / 6.0)), signi(int(p.y / 6.0)))] = true
			var solto: bool = o.stun <= 0.0 and o.root <= 0.0 and o.frz <= 0.0 and o.lock <= 0.0
			# pilar do Atlas colado nele: a skill pode prender alguém contra a pedra do mapa enquanto dura (6 s).
			# Se ele continuar parado depois de o pilar cair, conta a partir daí.
			for w in sim.walls:
				if w.has("atlas_pilar") and Vector2(w["x"] - o.x, w["y"] - o.y).length() < float(w["r"]) + sim.BOT.RAIO:
					solto = false
			if p.distance_to(ancora[i]) > 1.0 or not solto or Vector2(o.mx, o.my).length() < 0.5:
				ancora[i] = p
				parado[i] = 0.0
			else:
				parado[i] += PASSO
				pior = maxf(pior, parado[i])
				if parado[i] > PRESO_S:
					presos[i] = p
		if int(t / PASSO) % 30 == 0:
			for o in sim.P:
				if o.duelo_com != null or o.has_meta("an_volta"):
					continue   # Duelo Real: na arena não existe o cenário; ele volta para o chão livre no passo seguinte
				if o.hp > 0.0 and o.dash <= 0.0 and _dentro_de_algo(m, _pos(sim, o)):
					fora += 1
	for i in presos:
		problemas.append("Luta 60: bot %d (%s) preso querendo andar em %s" % [i, sim.P[i].cls, presos[i]])
	if fora > 0:
		problemas.append("Luta 60: %d vezes um bot vivo estava dentro de peça, água ou vazio" % fora)
	if sim.round_end_t < 0.0:
		problemas.append("Luta 60: o round não terminou em %.0f s" % t)
	# luta curta (menos de 60 s) pode acabar sem ninguém cruzar uma das faixas do meio, que têm só 12 m
	var minimo := 9 if t >= 60.0 else 8
	if quadrantes.size() < minimo:
		problemas.append("Luta 60: os bots só usaram %d das 9 regiões do mapa (mínimo %d)" % [quadrantes.size(), minimo])
	var vivos: int = sim.P.filter(func(o) -> bool: return o.hp > 0.0).size()
	print("   luta 60 bots: round fechou em %.1f s com %d de pé, maior tempo sem sair de 1 m %.1f s, %d regiões usadas" % [sim.rodada_t, vivos, pior, quadrantes.size()])
