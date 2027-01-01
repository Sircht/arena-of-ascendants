extends RefCounted
# Tekton: obeliscos com limite, linhas que atrasam e prendem, tiro que dobra, obelisco que só quebra no básico,
# viagem até o obelisco e a pirâmide que segura, dói, desaba e abre quando um canto quebra.

const VIS := preload("res://arena3d/tekton_obeliscos_3d.gd")
const TK := preload("res://herois/skills_tekton.gd")
const LUTA := preload("res://ferramentas/testes/teste_gravion.gd")


static func _dupla(sim, dx: float, quem := "brom") -> Array:
	var d: Array = LUTA._dupla(sim, dx)
	var a = sim.make_fighter("tekton", sim.CENTER.x, false)
	a.team = 0
	a.y = sim.CENTER.y
	a.mods = {}
	a.inv = 0.0
	a.imm = 0.0
	for k in a.cd:
		a.cd[k] = 0.0
	var b = d[1]
	if quem != "brom":
		b = sim.make_fighter(quem, sim.CENTER.x + dx, true)
		b.team = 1
		b.y = sim.CENTER.y
		b.mods = {}
		b.maxhp = 90000.0
		b.hp = b.maxhp
		b.dummy = true
		b.inv = 0.0
		b.imm = 0.0
	a.ax = b.x
	a.ay = b.y
	a.f = 0.0
	sim.P = [a, b]
	return [a, b]


static func _por(sim, a, dx: float, dy: float, idade := 2.0) -> Array:
	return TK._por(sim, a, Vector2(sim.CENTER.x + dx, sim.CENTER.y + dy), -idade)


static func rodar(sim) -> Array:
	var p: Array = []
	var ok := func(c: bool, txt: String) -> void:
		if not c:
			p.append("Tekton: " + txt)
	var pir := [0, 0, 10, 0, 5, 10, 1.0, 4.5, 0]
	ok.call(VIS.aviso_desabamento(pir, 3.8) == 0.0 and VIS.aviso_desabamento(pir, 4.4) > 0.9, "aviso fora da janela final")
	ok.call(VIS._mesma_beira(pir, [Vector2(10, 0), Vector2.ZERO]), "duplicou aresta invertida")
	for bit in [1, 2, 4]:
		pir[8] = bit
		ok.call(VIS.aviso_desabamento(pir, 4.4) == 0.0, "avisou desabamento cancelado")
	for cor in [VIS.ALIADO, VIS.INIMIGO]:
		ok.call(VIS.cor_prisma(cor, false) == cor and VIS.cor_prisma(cor, true) == VIS.OURO, "cor do prisma fora da dobra")
	var salvo := [sim.P, sim.mode, sim.gtime, sim.obstacles, sim.obstacles_tiro]
	sim.mode = "ffa"
	sim.obstacles = []
	sim.obstacles_tiro = []
	var P: Dictionary = sim.BAL["tekton"]
	var S: Dictionary = P["skills"]

	# M1: dobra no obelisco dele e bate mais forte
	var d := _dupla(sim, 150.0)
	var a = d[0]
	var b = d[1]
	a.fire = true
	LUTA._andar(sim, 0.05)
	a.fire = false
	LUTA._andar(sim, 0.8)
	var reto: float = b.maxhp - b.hp
	ok.call(reto > 0.0, "o Prisma não feriu")
	d = _dupla(sim, 150.0)
	a = d[0]
	b = d[1]
	_por(sim, a, 80.0, 0.0)
	b.x = sim.CENTER.x + 80.0
	b.y = sim.CENTER.y + 110.0   # fora da mira: só chega nele se dobrar
	a.ax = sim.CENTER.x + 200.0
	a.ay = sim.CENTER.y
	a.fire = true
	LUTA._andar(sim, 0.05)
	a.fire = false
	LUTA._andar(sim, 1.0)
	var dobrado: float = b.maxhp - b.hp
	ok.call(absf(dobrado / maxf(1.0, reto) - 1.0 - float(S["b"]["bonus_dobra"])) < 0.06, "tiro dobrado fez %s, reto fez %s" % [dobrado, reto])

	# Q: cai, fere, empurra, gasta carga e respeita o limite
	d = _dupla(sim, 120.0)
	a = d[0]
	b = d[1]
	a.ax = b.x - 10.0
	a.pq = true
	LUTA._andar(sim, 0.3)
	ok.call(TK.de_pe(sim, a).is_empty() and b.hp == b.maxhp, "o obelisco feriu antes de cair")
	LUTA._andar(sim, 0.7)
	ok.call(TK.de_pe(sim, a).size() == 1 and b.hp < b.maxhp, "o obelisco não caiu ou não feriu")
	ok.call(b.x > sim.CENTER.x + 125.0, "a queda não empurrou")
	ok.call(int(a.chg["q"]) == int(S["q"]["cargas"]) - 1, "o Q não gastou uma carga: %s" % a.chg)
	a.tekton_obes = []
	for i in 3:
		_por(sim, a, 40.0 + 30.0 * i, 60.0)
	var velho: float = a.tekton_obes[0][2]
	a.cd["q"] = 0.0
	a.pq = true
	LUTA._andar(sim, 0.9)
	ok.call(a.tekton_obes.size() == 3 and not a.tekton_obes.any(func(o): return o[2] == velho), "o quarto obelisco não tomou o lugar do mais antigo")

	# Q acumula 3 cargas: três usos seguidos, depois recarrega uma de cada vez
	ok.call(int(S["q"]["cargas"]) == 3, "o Q não guarda 3 cargas: %s" % S["q"]["cargas"])
	d = _dupla(sim, 120.0)
	a = d[0]
	b = d[1]
	for i in 3:
		a.ax = sim.CENTER.x + 90.0 + 40.0 * i
		a.ay = sim.CENTER.y + (60.0 if i == 1 else -30.0)
		a.pq = true
		LUTA._andar(sim, 0.35)
	ok.call(a.tekton_obes.size() == 3, "não ergueu 3 obeliscos seguidos: %s" % a.tekton_obes.size())
	ok.call(int(a.chg.get("q", -1)) == 0 and float(a.cd["q"]) > 0.0, "gastou as 3 cargas mas não entrou em recarga: %s cd %s" % [a.chg, a.cd["q"]])
	LUTA._andar(sim, float(S["q"]["recarga"]) + 0.4)
	ok.call(int(a.chg.get("q", -1)) == 1, "a recarga não devolveu uma carga por vez: %s" % a.chg)

	# linhas: ligam perto, não ligam longe; apagada atrasa; longe demais volta e devolve carga
	d = _dupla(sim, 100.0)
	a = d[0]
	b = d[1]
	_por(sim, a, 100.0, -80.0)
	_por(sim, a, 100.0, 80.0)
	ok.call(TK.linhas(sim, a).size() == 1, "a linha não nasceu")
	LUTA._andar(sim, 0.1)
	ok.call(b.slow > 0.0 and b.hp == b.maxhp, "a linha apagada não atrasou, ou feriu")
	a.tekton_obes = []
	_por(sim, a, 0.0, -130.0)
	_por(sim, a, 0.0, 130.0)
	ok.call(TK.linhas(sim, a).is_empty(), "ligou obeliscos longe demais")
	a.tekton_obes = []
	_por(sim, a, float(P["volta"]) + 20.0, 0.0)
	a.chg["q"] = 1
	a.chg_t["q"] = 0.0
	LUTA._andar(sim, 0.05)
	ok.call(a.tekton_obes.is_empty(), "obelisco longe não voltou")
	ok.call(absf(float(a.chg_t["q"]) - float(S["q"]["recarga"]) * float(P["devolve"])) < 0.2, "a volta não devolveu meia carga: %s" % a.chg_t)

	# E: acende, fere e prende uma vez; sem obelisco não gasta; com um só liga até o Tekton
	d = _dupla(sim, 100.0)
	a = d[0]
	b = d[1]
	a.pe = true
	LUTA._andar(sim, 0.05)
	ok.call(a.cd["e"] <= 0.0, "o E gastou a recarga sem obelisco")
	_por(sim, a, 180.0, 0.0)
	a.pe = true
	LUTA._andar(sim, 0.2)
	ok.call(b.root <= 0.0, "a linha prendeu antes de acender")
	LUTA._andar(sim, 0.2)
	ok.call(b.root > 0.3, "a linha acesa não prendeu")
	var hp: float = b.hp
	ok.call(hp < b.maxhp, "a linha acesa não feriu")
	LUTA._andar(sim, 1.2)
	ok.call(b.hp < hp, "a linha acesa não feriu por ticks enquanto o E estava ativo")
	LUTA._andar(sim, 1.0)
	ok.call(a.tekton_linha.is_empty(), "a linha não apagou")

	# obelisco: protegido ao nascer, um golpe a cada 0,4 s, cinco para quebrar, skill não conta
	d = _dupla(sim, 60.0, "war")
	a = d[0]
	b = d[1]
	a.chg["q"] = 0
	a.chg_t["q"] = 0.0
	var o := _por(sim, a, 60.0, 0.0, 0.0)
	var golpe := {"o": b, "src": "b", "k": "c", "x": o[0], "y": o[1], "r": 30.0}
	TK.golpe_na_area(sim, golpe)
	ok.call(a.tekton_obes[0][3] == 0, "o obelisco levou golpe recém-nascido")
	sim.gtime += float(P["protegido"]) + 0.01
	TK.golpe_na_area(sim, golpe)
	TK.golpe_na_area(sim, golpe)
	ok.call(a.tekton_obes[0][3] == 1, "dois golpes juntos contaram os dois")
	sim.gtime += 1.0
	golpe["src"] = "q"
	TK.golpe_na_area(sim, golpe)
	ok.call(a.tekton_obes[0][3] == 1, "skill bateu no obelisco")
	golpe["src"] = "b"
	for i in int(P["golpes"]) - 1:
		ok.call(a.tekton_obes.size() == 1, "quebrou antes da hora")
		sim.gtime += float(P["intervalo_golpe"])
		TK.golpe_na_area(sim, golpe)
	ok.call(a.tekton_obes.is_empty(), "o obelisco não quebrou no último golpe")
	ok.call(float(a.chg_t["q"]) > 3.0, "o obelisco quebrado não devolveu meia carga")
	# pelo caminho do jogo: todo herói quebra obelisco com o básico
	for h in sim.ORDER:
		d = _dupla(sim, 60.0, h)
		a = d[0]
		b = d[1]
		b.x = sim.CENTER.x + 70.0
		_por(sim, a, 40.0, 0.0)
		b.ax = sim.CENTER.x - 60.0
		b.ay = sim.CENTER.y
		b.f = PI
		a.y = sim.CENTER.y + 200.0   # fora do golpe
		b.dummy = false
		for i in 60:
			b.fire = i % 30 < 24   # solta de vez em quando: o arco da Lyra sai ao soltar
			b.ax = sim.CENTER.x + 40.0
			LUTA._andar(sim, sim.DT)
		ok.call(a.tekton_obes.is_empty() or a.tekton_obes[0][3] > 0, "o básico de %s não bate no obelisco" % h)

	# Shift: vai até o obelisco, que some; sem nenhum, desliza pouco
	d = _dupla(sim, 60.0)
	a = d[0]
	b = d[1]
	_por(sim, a, 250.0, 0.0)
	a.ax = sim.CENTER.x + 300.0
	a.ps = true
	LUTA._andar(sim, 0.35)
	ok.call(absf(a.x - sim.CENTER.x - 250.0) < 4.0 and a.tekton_obes.is_empty(), "o Shift não chegou ao obelisco: %s" % (a.x - sim.CENTER.x))
	d = _dupla(sim, -60.0)
	a = d[0]
	a.ax = sim.CENTER.x + 300.0
	a.ps = true
	LUTA._andar(sim, 0.4)
	ok.call(absf(a.x - sim.CENTER.x - float(S["s"]["distancia"])) < 12.0, "deslize de %s" % (a.x - sim.CENTER.x))

	# R: três cantos, dói, segura quem anda, e desaba
	d = _dupla(sim, 150.0)
	a = d[0]
	b = d[1]
	a.ult = 100.0
	a.pr = true
	LUTA._andar(sim, 0.1)
	ok.call(a.tekton_obes.size() == 3 and a.tekton_pir.size() == 9 and a.ult < 50.0, "a pirâmide não subiu")
	LUTA._andar(sim, 0.8)
	ok.call(TK.dentro(a.tekton_pir, Vector2(b.x, b.y)), "a pirâmide não nasceu em volta do mouse: %s, alvo em %s" % [a.tekton_pir, Vector2(b.x, b.y)])
	ok.call(b.hp < b.maxhp and b.slow > 0.0, "dentro da pirâmide não dói ou não atrasa")
	var preso := true
	for i in 40:
		b.x += 6.0
		TK.barrar(sim, b)
		preso = preso and TK.dentro(a.tekton_pir, Vector2(b.x, b.y))
	ok.call(preso, "atravessou a parede andando")
	ok.call(b.stun > 0.3, "a parede não atordoou")
	hp = b.hp
	b.stun = 0.0
	LUTA._andar(sim, 3.5)
	ok.call(a.tekton_pir.is_empty() and hp - b.hp > float(S["r"]["dano_final"]), "a pirâmide não desabou: %s" % (hp - b.hp))
	ok.call(a.tekton_obes.size() == 3, "os obeliscos não ficaram depois da ult")

	# R com um canto quebrado: abre duas paredes e não desaba
	d = _dupla(sim, 150.0)
	a = d[0]
	b = d[1]
	a.ult = 100.0
	a.pr = true
	LUTA._andar(sim, 0.7)
	sim.gtime += float(P["protegido"])
	golpe = {"o": b, "src": "b", "k": "c", "x": a.tekton_obes[0][0], "y": a.tekton_obes[0][1], "r": 20.0}
	for i in int(P["golpes_ult"]):
		ok.call(a.tekton_obes.size() == 3, "canto quebrou com %d golpes" % i)
		sim.gtime += float(P["intervalo_golpe"])
		a.tekton_pir[7] = sim.gtime + 1.0
		TK.golpe_na_area(sim, golpe)
	ok.call(a.tekton_obes.size() == 2, "o canto não quebrou")
	var de_pe := 0
	for i in 3:
		de_pe += int(TK.parede(a.tekton_pir, i))
	ok.call(de_pe == 1, "sobraram %d paredes" % de_pe)
	LUTA._andar(sim, 0.9)
	hp = b.hp
	LUTA._andar(sim, 0.4)
	ok.call(a.tekton_pir.is_empty() and b.hp == hp, "desabou com um canto quebrado")

	# cantos em linha reta ainda formam prisão
	d = _dupla(sim, 150.0)
	a = d[0]
	for i in 3:
		_por(sim, a, 60.0 + 70.0 * i, 0.0)
	var c: Array = TK.cantos(sim, a)
	var area: float = absf((c[1][0] - c[0][0]).cross(c[2][0] - c[0][0]))
	ok.call(area > 5000.0, "pirâmide achatada: %s" % area)

	# morto não deixa nada
	a.hp = 0.0
	TK.caido(sim, a)
	ok.call(a.tekton_obes.is_empty(), "obeliscos ficaram depois da morte")

	sim.P = salvo[0]
	sim.mode = salvo[1]
	sim.gtime = salvo[2]
	sim.obstacles = salvo[3]
	sim.obstacles_tiro = salvo[4]
	sim.proj = []
	sim.areas = []
	return p
