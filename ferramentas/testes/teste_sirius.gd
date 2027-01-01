extends RefCounted
# Sirius: energia por golpe, formas, custos, recargas separadas, os dois Shifts, o feixe e a morte. Regras em
# herois/skills_sirius.gd, números em data/balance.json.

const SI := preload("res://herois/skills_sirius.gd")
const LUTA := preload("res://ferramentas/testes/teste_gravion.gd")
const TELA := preload("res://interface/ui.gd")


static func _dupla(sim, dx: float, forma := 0, energia := 0.0) -> Array:
	var d: Array = LUTA._dupla(sim, dx)
	var a = sim.make_fighter("sirius", sim.CENTER.x, false)
	a.team = 0
	a.y = sim.CENTER.y
	a.mods = {}
	a.inv = 0.0
	SI.zerar(a)
	a.sirius_forma = forma
	a.sirius_energia = energia
	a.ax = d[1].x
	a.ay = d[1].y
	a.f = 0.0
	a.mira_f = 0.0
	sim.P = [a, d[1]]
	sim.proj.clear()
	sim.areas.clear()
	return [a, d[1]]


static func _aperta(sim, a, k: String, dura := 0.05) -> void:
	a.set("p" + k, true)
	LUTA._andar(sim, sim.DT)
	a.set("p" + k, false)
	if dura > sim.DT:
		LUTA._andar(sim, dura - sim.DT)


static func rodar(sim) -> Array:
	var p: Array = []
	var ok := func(c: bool, txt: String) -> void:
		if not c:
			p.append("Sirius: " + txt)
	var salvo := [sim.P, sim.mode, sim.gtime, sim.obstacles, sim.obstacles_tiro]
	sim.mode = "ffa"
	sim.obstacles = []
	sim.obstacles_tiro = []
	var S: Dictionary = sim.BAL["sirius"]["skills"]
	var W: Dictionary = sim.BAL["sirius"]["raijin"]

	# M1 dá energia, errar não dá
	var d := _dupla(sim, 150.0)
	var a = d[0]
	var b = d[1]
	a.fire = true
	LUTA._andar(sim, 0.05)
	ok.call(sim.proj.size() == 1 and Vector2(sim.proj[0]["ox"] - a.x, sim.proj[0]["oy"] - a.y).length() > 20.0, "a centelha não saiu do cajado")
	a.fire = false
	LUTA._andar(sim, 0.6)
	ok.call(absf(a.sirius_energia - 4.0) < 0.01, "o básico devia dar 4, deu %s" % a.sirius_energia)
	a.ax = a.x - 200.0
	a.mira_f = PI
	LUTA._andar(sim, 0.3)
	a.fire = true
	LUTA._andar(sim, 0.05)
	a.fire = false
	LUTA._andar(sim, 0.8)
	ok.call(absf(a.sirius_energia - 4.0) < 0.01, "errar deu energia")
	# queda: só depois da espera, e um acerto para
	a.set_meta("si_seco", 7.0)
	LUTA._andar(sim, 0.9)
	ok.call(absf(a.sirius_energia - 4.0) < 0.01, "caiu antes da hora")
	a.sirius_energia = 50.0
	a.set_meta("si_seco", 8.0)
	LUTA._andar(sim, 1.0)
	ok.call(absf(a.sirius_energia - 47.0) < 0.2, "queda de 3 por segundo: %s" % a.sirius_energia)

	# Lança: carga cheia, dois inimigos (metade no segundo), some a carga se atordoarem
	d = _dupla(sim, 200.0)
	a = d[0]
	b = d[1]
	var c = LUTA._dupla(sim, 300.0)[1]
	c.team = b.team
	sim.P = [a, b, c]
	SI.tecla(a, "q")
	LUTA._andar(sim, 1.6)
	ok.call(SI.carga(sim, a) >= 1.0 and a.cd["q"] <= 0.0, "a Lança não carregou")
	SI.tecla(a, "qs")
	LUTA._andar(sim, 0.7)
	ok.call(absf(a.sirius_energia - 22.5) < 0.01 and a.cd["q"] > 3.0, "Lança em dois: %s de energia" % a.sirius_energia)
	ok.call(b.hp < b.maxhp and c.hp < c.maxhp, "a Lança não atravessou")
	a.cd["q"] = 0.0
	SI.tecla(a, "q")
	LUTA._andar(sim, 0.4)
	a.stun = 0.3
	LUTA._andar(sim, 0.5)
	ok.call(a.ch <= 0.0 and a.cd["q"] <= 0.0 and sim.proj.is_empty(), "atordoado, a Lança continuou")

	# E: centro atordoa, borda atrasa
	d = _dupla(sim, 150.0)
	a = d[0]
	b = d[1]
	_aperta(sim, a, "e", 0.6)
	ok.call(b.hp == b.maxhp, "o raio caiu antes do aviso")
	LUTA._andar(sim, 0.2)
	ok.call(b.stun > 0.3 and absf(a.sirius_energia - 12.0) < 0.01, "centro do E: stun %s, energia %s" % [b.stun, a.sirius_energia])
	d = _dupla(sim, 150.0)
	a = d[0]
	b = d[1]
	a.ax = b.x - 60.0
	_aperta(sim, a, "e", 0.8)
	ok.call(b.hp < b.maxhp and b.stun <= 0.0 and b.slow > 0.0, "borda do E")

	# R não sai na forma humana
	a.ult = 100.0
	a.sirius_energia = 100.0
	LUTA._andar(sim, 0.4)
	_aperta(sim, a, "r")
	ok.call(a.ult >= 100.0 and not SI.na_ult(a), "a ult saiu na forma humana")

	# C: abaixo do mínimo não vira; vira, volta e guarda energia; cada forma com as recargas dela
	d = _dupla(sim, 200.0, 0, 39.0)
	a = d[0]
	_aperta(sim, a, "f")
	ok.call(a.sirius_forma == 0, "virou com 39")
	a.sirius_energia = 80.0
	a.cd["q"] = 4.0
	_aperta(sim, a, "f", 1.0)
	ok.call(a.sirius_forma == 1 and a.cd["q"] <= 0.0 and a.cd["f"] > 0.5, "não virou Raijin com a recarga do lobo")
	ok.call(absf(a.sirius_energia - 76.0) < 0.3, "gasto de 4 por segundo: %s" % a.sirius_energia)
	ok.call(sim.sk(a, "q")["nome"] == "Rugido Trovejante" and TELA.caminho_icone_pintado("sirius", "q", 1) != TELA.caminho_icone_pintado("sirius", "q", 0), "HUD não trocou as skills")
	LUTA._andar(sim, 1.1)
	_aperta(sim, a, "f")
	ok.call(a.sirius_forma == 0 and a.sirius_energia > 60.0 and a.cd["q"] > 1.0 and a.cd["q"] < 2.5, "voltou errado: energia %s, Q %s" % [a.sirius_energia, a.cd["q"]])

	# Garras: o corte sai no contato da pata e devolve energia uma vez.
	d = _dupla(sim, 110.0, 1, 90.0)
	a = d[0]
	b = d[1]
	a.fire = true
	LUTA._andar(sim, 0.05)
	a.fire = false
	ok.call(sim.proj.is_empty() and a.sirius_energia < 87.1, "Garras sem preparo ou custo")
	LUTA._andar(sim, 0.13)
	ok.call(sim.proj.size() == 1 and sim.proj[0].get("sirius") == "garra" and sim.proj[0].get("si_direita", false), "primeira garra")
	LUTA._andar(sim, 0.32)
	ok.call(absf(a.sirius_energia - (90.0 - 3.0 + 2.0 - 0.5 * 4.0)) < 0.25, "conta das Garras: %s" % a.sirius_energia)
	ok.call(b.hp < b.maxhp and sim.proj.is_empty(), "a garra não acertou")
	LUTA._andar(sim, 0.25)
	a.fire = true
	LUTA._andar(sim, 0.18)
	a.fire = false
	ok.call(sim.proj.size() == 1 and not sim.proj[0].get("si_direita", true), "não alternou as patas")
	for tecla in ["q", "e"]:
		d = _dupla(sim, 300.0, 1, 90.0)
		a = d[0]
		_aperta(sim, a, tecla, 0.1)
		ok.call(sim.proj.is_empty() and a.lock > 0.0 and is_equal_approx(a.lmv, float(W[tecla]["velocidade_atirando"])), "preparo do " + tecla)
		a.stun = 0.1
		LUTA._andar(sim, 0.45)
		ok.call(sim.proj.is_empty() and a.cd[tecla] > 0.0, "canalização interrompida do " + tecla)
	# Rugido: estoura no Q de novo, custo uma vez
	d = _dupla(sim, 330.0, 1, 90.0)
	a = d[0]
	b = d[1]
	b.y += 50.0
	a.ay = a.y
	_aperta(sim, a, "q", 1.0)
	ok.call(SI.orbe(sim, a) != null, "o orbe sumiu cedo")
	_aperta(sim, a, "q", 0.4)
	ok.call(SI.orbe(sim, a) == null and b.hp < b.maxhp, "Q de novo não detonou em cima dele")
	ok.call(absf(a.sirius_energia - (90.0 - 15.0 + 7.5 - 1.4 * 4.0)) < 0.4, "conta do Rugido: %s" % a.sirius_energia)
	# Caçada
	d = _dupla(sim, 200.0, 1, 90.0)
	a = d[0]
	b = d[1]
	_aperta(sim, a, "e", 1.0)
	ok.call(b.hp < b.maxhp and b.slow > 0.0 and absf(a.sirius_energia - (90.0 - 12.0 + 6.0 - 4.0)) < 0.4, "Caçada: %s" % a.sirius_energia)
	# zero de energia: volta sozinho, e a skill que gastou o resto sai
	d = _dupla(sim, 200.0, 1, 12.3)
	a = d[0]
	_aperta(sim, a, "e", 0.12)
	ok.call(a.sirius_forma == 1 and sim.proj.is_empty(), "voltou antes de completar o uivo")
	LUTA._andar(sim, 0.36)
	ok.call(a.sirius_forma == 0 and sim.proj.size() == 3, "gastar o resto: forma %d, %d lobos" % [a.sirius_forma, sim.proj.size()])

	# Shift humano: não leva dano do começo ao fim e volta a levar; parede segura
	d = _dupla(sim, 60.0)
	a = d[0]
	b = d[1]
	var x0: float = a.x
	a.mx = 1.0
	_aperta(sim, a, "s", 0.05)
	a.mx = 0.0
	for i in 9:
		var hp: float = a.hp
		sim.dmg(a, 50.0, b, {"src": "q"})
		ok.call(a.hp == hp, "levou dano no meio do Shift humano")
		LUTA._andar(sim, sim.DT)
	LUTA._andar(sim, 0.1)
	ok.call(absf(a.x - x0 - 120.0) < 14.0 and a.inv <= 0.0, "Shift humano: andou %s, inv %s" % [a.x - x0, a.inv])
	var hp2: float = a.hp
	sim.dmg(a, 50.0, b, {"src": "q"})
	ok.call(a.hp < hp2, "ficou sem levar dano depois do Shift")
	d = _dupla(sim, 300.0)
	a = d[0]
	x0 = a.x
	sim.obstacles = [Rect2(x0 + 50.0, a.y - 80.0, 40.0, 160.0)]
	a.mx = 1.0
	_aperta(sim, a, "s", 0.5)
	a.mx = 0.0
	ok.call(a.x < x0 + 50.0, "o Shift atravessou a parede")
	sim.obstacles = []
	# Shift do lobo: leva dano, fere e o rastro explode depois
	d = _dupla(sim, 70.0, 1, 90.0)
	a = d[0]
	b = d[1]
	a.mx = 1.0
	_aperta(sim, a, "s", 0.1)
	hp2 = a.hp
	sim.dmg(a, 50.0, b, {"src": "q"})
	ok.call(a.hp < hp2, "o Salto deixou sem levar dano")
	LUTA._andar(sim, 0.25)
	a.mx = 0.0
	var meio: float = b.hp
	ok.call(meio < b.maxhp, "o Salto não feriu no caminho")
	LUTA._andar(sim, 0.6)
	ok.call(b.hp < meio and a.sirius_energia < 78.0, "o rastro não explodiu")

	# Ira de Raijin: pede barra e energia, gira devagar, o desenho é a área, para na parede e no zero
	d = _dupla(sim, 200.0, 1, 25.0)
	a = d[0]
	a.ult = 100.0
	_aperta(sim, a, "r")
	ok.call(not SI.na_ult(a) and a.ult >= 100.0, "ult com 25 de energia")
	d = _dupla(sim, 200.0, 1, 100.0)
	a = d[0]
	b = d[1]
	a.ult = 100.0
	_aperta(sim, a, "r", 0.7)
	ok.call(SI.na_ult(a) and a.ult < 5.0 and b.hp == b.maxhp, "o preparo feriu ou a ult não saiu")
	a.mx = 1.0
	LUTA._andar(sim, 0.5)
	ok.call(b.hp < b.maxhp and absf(a.x - sim.CENTER.x) < 2.0, "o feixe não feriu ou ele andou")
	a.mx = 0.0
	a.ax = a.x
	a.ay = a.y + 300.0
	var ang: float = a.sirius_feixe_ang
	LUTA._andar(sim, 1.0)
	var girou := absf(rad_to_deg(angle_difference(ang, a.sirius_feixe_ang)))
	ok.call(absf(girou - 30.0) < 2.0 and absf(a.f - a.sirius_feixe_ang) < 0.001, "girou %s graus em 1 s" % girou)
	hp2 = b.hp
	LUTA._andar(sim, 0.4)
	ok.call(b.hp == hp2, "feriu fora do feixe")
	sim.obstacles = [Rect2(a.x - 200.0, a.y + 90.0, 600.0, 30.0)]
	LUTA._andar(sim, 0.1)
	ok.call(a.sirius_feixe_comp < 300.0, "o feixe passou da parede: %s" % a.sirius_feixe_comp)
	sim.obstacles = []
	a.stun = 0.3
	LUTA._andar(sim, 0.1)
	ok.call(not SI.na_ult(a) and SI.lobo(a), "atordoado, o feixe continuou")
	d = _dupla(sim, 200.0, 1, 31.0)
	a = d[0]
	a.ult = 100.0
	_aperta(sim, a, "r", 3.4)
	ok.call(not SI.na_ult(a) and a.sirius_forma == 0 and a.sirius_energia == 0.0, "energia no zero não encerrou o feixe: %s, forma %d" % [a.sirius_energia, a.sirius_forma])

	# morte limpa tudo
	d = _dupla(sim, 200.0, 1, 80.0)
	a = d[0]
	a.ult = 100.0
	_aperta(sim, a, "r", 1.0)
	a.hp = 0.0
	SI.caido(sim, a)
	ok.call(a.sirius_forma == 0 and a.sirius_energia == 0.0 and not SI.na_ult(a) and a.inv == 0.0, "a morte deixou estado")

	# bot joga nas duas formas sem passar dos limites
	d = _dupla(sim, 260.0)
	a = d[0]
	b = d[1]
	a.bot = true
	a.ult = 100.0
	var virou := false
	for i in 900:
		sim.run_ai(a, b, sim.DT)
		b.hp = b.maxhp
		LUTA._andar(sim, sim.DT)
		virou = virou or a.sirius_forma == 1
		if a.sirius_energia < 0.0 or a.sirius_energia > 100.0:
			ok.call(false, "energia fora do limite")
			break
	ok.call(virou, "o bot nunca virou Raijin em 30 s")

	sim.P = salvo[0]
	sim.mode = salvo[1]
	sim.gtime = salvo[2]
	sim.obstacles = salvo[3]
	sim.obstacles_tiro = salvo[4]
	sim.proj.clear()
	sim.areas.clear()
	return p
