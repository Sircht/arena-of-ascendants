extends RefCounted
# Anthares: lâmina que cresce por nível e apaga, onda que atravessa, Exílio que espeta e joga para o mouse, Marcha
# que nada para e queima o chão, e o Duelo Real: ninguém de fora entra, ninguém de dentro sai, a lança cai no fim.

const SA := preload("res://herois/skills_anthares.gd")


static func _grupo(sim, lugares: Array, classes: Array) -> Array:
	# Cada cenário descarta somente os lutadores temporários do anterior.
	sim.desvincular_elenco()
	var saida: Array = []
	for i in classes.size():
		var m = sim.make_fighter(classes[i], sim.CENTER.x + lugares[i].x, i > 0)
		m.y = sim.CENTER.y + lugares[i].y
		m.team = i
		m.slot = i
		m.mods = {}
		m.inv = 0.0
		m.imm = 0.0
		for k in m.cd:
			m.cd[k] = 0.0
		m.maxhp = 90000.0
		m.hp = m.maxhp
		m.ax = sim.CENTER.x + 400.0
		m.ay = m.y
		saida.append(m)
	sim.P = saida
	sim.proj = []
	sim.areas = []
	return saida


static func _andar(sim, t: float) -> void:
	for i in ceili(t / sim.DT):
		sim.gtime += sim.DT
		for m in sim.P:
			if m.hp > 0.0:
				sim.upd(m, sim.DT)
			for k in ["pq", "pe", "pr", "ps"]:
				m.set(k, false)
		sim.step_areas()
		sim.step_proj()


# Quem está no duelo não vê efeito, tiro, área nem parede de quem ficou de fora, com nenhum herói; e nada do que o
# próprio rival faz some. `rec` guarda tudo o que foi pedido, com o dono.
static func _planos(sim, ok: Callable) -> void:
	var salvo := [sim.fx, sim.render3d, sim.walls]
	for cls in sim.HEROIS.LISTA:
		for dentro in [false, true]:
			var g := _grupo(sim, [Vector2.ZERO, Vector2(70, 0), Vector2(30, 40), Vector2(90, 50)], ["anthares", cls if dentro else "brom", "war" if dentro else cls, "war"])
			sim.walls = []
			sim.novo_fx()
			sim.fx.rec = []
			SA.comecar_duelo(sim, g[0], g[1])
			var quem = g[1] if dentro else g[2]
			var alvo = g[0] if dentro else g[3]
			var vistos := 0
			for tecla in ["pq", "pe", "ps", "pr", "fire"]:
				quem.ax = alvo.x
				quem.ay = alvo.y
				quem.ult = 100.0
				quem.set(tecla, true)
				for i in 12:
					_andar(sim, 0.05)
					sim.fx.skills.passo(sim, 0.05)
					vistos += sim.na_tela(sim.areas).size() + sim.na_tela(sim.proj).size() + sim.paredes_na_tela().size()
				quem.fire = false
			if dentro:
				# nas receitas (skill...) vale o lutador que vem no pedido; nos efeitos soltos, quem estava na vez
				var somem: Array = sim.fx.rec.filter(func(e): return sim.fora_da_tela(e[1][1] if str(e[0]).begins_with("skill") and e[1][1] is Object else e[2]))
				ok.call(somem.is_empty(), "%s: no duelo some efeito do próprio rival: %s" % [cls, somem.map(func(e): return e[0])])
				continue
			var soltos := 0
			for l in ["rings", "slashes", "tracers", "rastros", "sprs", "anims", "lights", "vfx3d_fila"]:
				soltos += sim.fx.get(l).size()
			soltos += sim.fx.skills.fila_visual.filter(func(e): return not e.has("cancelar") and e["m"] != g[0] and e["m"] != g[1]).size()
			ok.call(vistos == 0 and soltos == 0, "%s de fora aparece no duelo: %d na luta, %d efeitos" % [cls, vistos, soltos])
			ok.call(not sim.fx.rec.is_empty(), "%s de fora não usou nada no teste" % cls)
			# quem está de fora continua vendo tudo
			sim.P = [g[3], g[0], g[1], g[2]]
			ok.call(not sim.fora_da_tela(null) and not sim.fora_da_tela(g[0]), "a tela de quem está fora mudou")
	sim.fx = salvo[0]
	sim.render3d = salvo[1]
	sim.walls = salvo[2]


static func rodar(sim) -> Array:
	var p: Array = []
	var ok := func(c: bool, txt: String) -> void:
		if not c:
			p.append("Anthares: " + txt)
	var salvo := [sim.P, sim.mode, sim.gtime, sim.obstacles, sim.obstacles_tiro]
	# O elenco salvo não pertence ao teste e será restaurado intacto.
	sim.P = []
	sim.mode = "ffa"
	sim.obstacles = []
	sim.obstacles_tiro = []
	var bloco: Dictionary = sim.BAL["anthares"]["skills"]

	# passiva: cada golpe que entra sobe um nível até o teto, alonga o básico e depois apaga
	var g := _grupo(sim, [Vector2.ZERO, Vector2(60, 0)], ["anthares", "brom"])
	var a = g[0]
	var b = g[1]
	a.fire = true
	_andar(sim, 0.3)
	ok.call(b.hp < b.maxhp and SA.nivel(sim, a) == 1, "o primeiro corte não acendeu a lâmina")
	_andar(sim, 3.0)
	a.fire = false
	ok.call(SA.nivel(sim, a) == 3, "a lâmina não parou no nível 3: %d" % SA.nivel(sim, a))
	b.x = a.x + float(bloco["b"]["raio"]) + sim.corpo(b) + 20.0   # só alcança com a lâmina acesa
	b.y = a.y
	var hp: float = b.hp
	a.combo = 0
	a.combo_t = 0.0
	a.cd["b"] = 0.0
	a.lock = 0.0
	a.fire = true
	_andar(sim, 0.25)
	a.fire = false
	ok.call(b.hp < hp, "a lâmina acesa não alcançou mais longe")
	_andar(sim, float(sim.BAL["anthares"]["passiva_duracao"]) + 0.5)
	ok.call(SA.nivel(sim, a) == 0, "a lâmina não apagou")
	hp = b.hp
	a.fire = true
	_andar(sim, 0.25)
	a.fire = false
	ok.call(b.hp == hp, "a lâmina apagada alcançou longe demais")

	# Maré de Fogo: atravessa os dois
	g = _grupo(sim, [Vector2.ZERO, Vector2(80, 0), Vector2(150, 0)], ["anthares", "brom", "war"])
	a = g[0]
	a.pq = true
	_andar(sim, 0.9)
	ok.call(g[1].hp < g[1].maxhp and g[2].hp < g[2].maxhp, "a onda não atravessou os dois")
	ok.call(SA.nivel(sim, a) == 2, "a onda não acendeu a lâmina")

	# Exílio: só o primeiro, e joga para trás dele quando o mouse está atrás
	g = _grupo(sim, [Vector2.ZERO, Vector2(70, 0), Vector2(100, 0)], ["anthares", "brom", "war"])
	a = g[0]
	b = g[1]
	a.pe = true
	_andar(sim, 0.22)
	a.ax = a.x - 300.0
	_andar(sim, 1.2)
	ok.call(b.hp < b.maxhp and g[2].hp == g[2].maxhp, "o Exílio não pegou só o primeiro")
	ok.call(b.x < a.x - 100.0, "o Exílio não jogou para o mouse: %.0f" % (b.x - a.x))

	# Marcha do Rei: mais rápido, sem controle nem lentidão, e o chão queima quem vem atrás
	g = _grupo(sim, [Vector2.ZERO, Vector2(-70, 0)], ["anthares", "brom"])
	a = g[0]
	b = g[1]
	a.mx = 1.0
	_andar(sim, 0.5)
	var antes: float = a.vx
	a.ps = true
	_andar(sim, 0.3)
	ok.call(a.vx > antes * 1.25, "a Marcha não acelerou: %.0f de %.0f" % [a.vx, antes])
	sim.dmg(a, 10.0, b, {"stun": 1.0, "kb": 500.0, "slow": 2.0, "src": "q"})
	sim.cc(a, "root", 1.0, b)
	sim.lentidao(a, 2.0, b)
	ok.call(a.stun <= 0.0 and a.root <= 0.0 and a.slow <= 0.0 and absf(a.kx) < 1.0, "a Marcha foi parada")
	b.x = a.x - 25.0
	_andar(sim, 0.6)
	ok.call(b.hp < b.maxhp, "o chão em brasa não queimou")
	a.mx = 0.0

	# Duelo Real
	g = _grupo(sim, [Vector2.ZERO, Vector2(90, 0), Vector2(90, 40), Vector2(-60, 0)], ["anthares", "brom", "war", "aurelia"])
	a = g[0]
	b = g[1]
	var fora = g[2]
	g[3].team = 1   # aliada do desafiado
	g[3].hp = g[3].maxhp
	a.ult = 100.0
	a.pr = true
	_andar(sim, float(bloco["r"]["atraso"]) + 0.1)
	ok.call(a.duelo_com == b and b.duelo_com == a and a.duelo_rei and not b.duelo_rei, "o duelo não começou com o mais perto")
	ok.call(sim.enemies(a) == [b] and sim.enemies(b) == [a] and not (a in sim.enemies(fora)), "alguém de fora está no mesmo plano")
	hp = b.hp
	sim.dmg(b, 500.0, fora, {"src": "q", "stun": 1.0})
	sim.cc(a, "stun", 1.0, fora)
	sim.dmg(fora, 500.0, a, {"src": "q"})
	ok.call(b.hp == hp and a.stun <= 0.0 and fora.hp == fora.maxhp, "um golpe atravessou o plano")
	ok.call(not (b in sim.SK["aurelia"].aliados(sim, g[3])), "a aliada de fora ainda alcança para curar")
	sim.dmg(b, 50.0, null, {"src": "zona"})
	ok.call(b.hp < hp, "a zona deixou de valer no duelo")
	b.x = a.duelo_x + 900.0
	_andar(sim, 0.05)
	ok.call(Vector2(b.x - a.duelo_x, b.y - a.duelo_y).length() <= SA.raio_anel(sim, a), "saiu do anel")
	# a arena é outro plano: pedra do mapa e parede erguida por quem está fora não seguram os dois
	var pedras: Array = sim.obstacles
	sim.obstacles = [Rect2(Vector2(b.x, b.y) - Vector2(60, 60), Vector2(120, 120))]
	sim.walls = [{"x": b.x + 5.0, "y": b.y, "r": 26.0, "hp": 900.0, "t": 30.0, "plano": sim.plano_de(fora)}]
	var parado := Vector2(b.x, b.y)
	_andar(sim, 0.05)
	ok.call(Vector2(b.x, b.y).distance_to(parado) < 6.0, "o cenário do mapa empurrou quem está no duelo")
	ok.call(sim.obstacles.size() == 1, "o mapa perdeu as pedras depois do passo do duelo")
	# na volta, quem ficou em cima de pedra vai para o chão livre
	var era3d: bool = sim.render3d
	var meia: Vector2 = sim.HALF3D
	sim.render3d = true
	sim.HALF3D = Vector2(2000, 2000)
	SA.voltar_ao_mapa(sim, b)
	ok.call(not sim.blocked(b.x, b.y) and Vector2(b.x, b.y).distance_to(parado) < 130.0, "a volta do duelo deixou o lutador dentro da pedra")
	sim.render3d = era3d
	sim.HALF3D = meia
	sim.obstacles = pedras
	sim.walls = []
	b.x = parado.x
	b.y = parado.y
	_andar(sim, float(bloco["r"]["duracao"]) - 0.80)
	ok.call(a.duelo_com == b and SA.raio_anel(sim, a) < float(bloco["r"]["anel_final"]) + 16.0, "o anel não fechou")
	hp = b.hp
	_andar(sim, 0.6)
	ok.call(hp - b.hp > 100.0, "a lança não desceu no fim: %.0f" % (hp - b.hp))
	ok.call(a.duelo_com == null and b.duelo_com == null and not a.duelo_rei, "o duelo não acabou")
	_andar(sim, 0.5)
	ok.call(a.stun <= 0.0 and sim.enemies(fora).size() == 3, "depois do duelo os planos não se juntaram")

	# acaba na hora se um cair, e quem cai não fica preso no outro plano
	g = _grupo(sim, [Vector2.ZERO, Vector2(80, 0)], ["anthares", "brom"])
	SA.comecar_duelo(sim, g[0], g[1])
	g[1].hp = 0.0
	_andar(sim, 0.05)
	ok.call(g[0].duelo_com == null and g[1].duelo_com == null, "o duelo seguiu com um caído")
	SA.comecar_duelo(sim, g[0], g[1])
	SA.caido(sim, g[0])
	ok.call(g[0].duelo_com == null and g[1].duelo_com == null, "o duelo seguiu com o rei caído")

	# trava em quem está perto do mouse, mesmo pelas costas e mesmo que ele corra; sem alvo no alcance a ult não sai
	g = _grupo(sim, [Vector2.ZERO, Vector2(60, 0), Vector2(-110, 0)], ["anthares", "brom", "war"])
	g[0].ax = g[2].x
	g[0].ay = g[2].y
	g[0].ult = 100.0
	g[0].pr = true
	_andar(sim, 0.1)
	ok.call(g[2].duelo_com == null, "o desafio não deu tempo de reagir")
	g[2].x -= 70.0
	_andar(sim, 0.8)
	ok.call(g[0].duelo_com == g[2] and g[1].duelo_com == null, "o duelo não travou em quem estava perto do mouse")
	SA.encerrar_duelo(sim, g[0])
	# três jeitos de escapar do aviso: longe demais, invulnerável na hora ou Anthares atordoado
	for jeito in ["longe", "esquiva", "atordoa"]:
		g = _grupo(sim, [Vector2.ZERO, Vector2(80, 0)], ["anthares", "brom"])
		g[0].ult = 100.0
		g[0].pr = true
		_andar(sim, float(bloco["r"]["atraso"]) - 0.2)
		match jeito:
			"longe": g[1].x += 200.0
			"esquiva": g[1].inv = 0.5
			"atordoa": sim.cc(g[0], "stun", 0.6, g[1])
		_andar(sim, 0.4)
		ok.call(g[0].duelo_com == null and g[0].ult >= 49.0 and g[0].ult < 70.0, "não dá para escapar do desafio (%s), ult %.0f" % [jeito, g[0].ult])
	g = _grupo(sim, [Vector2.ZERO, Vector2(-300, 0)], ["anthares", "brom"])
	g[0].ult = 100.0
	g[0].pr = true
	_andar(sim, 1.0)
	ok.call(g[0].duelo_com == null and g[0].ult >= 100.0, "sem alvo a ult foi gasta: %.0f" % g[0].ult)

	_planos(sim, ok)

	sim.desvincular_elenco()
	sim.P = salvo[0]
	sim.mode = salvo[1]
	sim.gtime = salvo[2]
	sim.obstacles = salvo[3]
	sim.obstacles_tiro = salvo[4]
	sim.proj = []
	sim.areas = []
	return p
