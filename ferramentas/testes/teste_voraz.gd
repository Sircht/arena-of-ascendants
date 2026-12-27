extends RefCounted
# Voraz (em teste): a economia de vida dele. Drenar cura e enche a Reserva, Oferenda paga e cura o aliado,
# Revoada não corta o dreno, ult divide a cura, e ele não aparece para jogador comum nem para bot.

const V := preload("res://herois/skills_voraz.gd")


# a = Voraz, b = aliado, c = inimigo à frente
static func _trio(sim, dx := 90.0) -> Array:
	var a = sim.make_fighter("voraz", sim.CENTER.x, false)
	var b = sim.make_fighter("brom", sim.CENTER.x - 60.0, true)
	var c = sim.make_fighter("brom", sim.CENTER.x + dx, true)
	b.slot = 1
	c.team = 1
	for m in [a, b, c]:
		m.y = sim.CENTER.y
		m.mods = {}
		m.inv = 0.0
		m.f = 0.0
		m.ax = c.x
		m.ay = c.y
	sim.P = [a, b, c]
	sim.proj = []
	sim.areas = []
	sim.walls = []
	return [a, b, c]


static func _anda(sim, m, s: float) -> void:
	for i in int(s / sim.DT + 0.5):
		sim.gtime += sim.DT
		V.passo(sim, m, sim.DT)
		sim.step_areas()


static func _aperta(sim, m, k: String) -> void:
	m.cd[k] = 0.0
	m.set("p" + k, true)
	V.act(sim, m)
	m.set("p" + k, false)


static func rodar(sim) -> Array:
	var p: Array = []
	var ok := func(certo: bool, o_que: String) -> void:
		if not certo:
			p.append("Voraz: " + o_que)
	var guarda := {}
	for k in ["P", "proj", "areas", "walls", "mode", "gtime", "is_adm", "state", "my_cls"]:
		guarda[k] = sim.get(k)
	sim.mode = "runas"

	# Q: cura, cresce com o tempo, para ao soltar, corta com atordoar e segue na Revoada
	var t := _trio(sim)
	t[0].hp = t[0].maxhp * 0.4
	t[0].eh = true
	_aperta(sim, t[0], "q")
	_anda(sim, t[0], 0.95)
	var perda1: float = t[2].maxhp - t[2].hp
	ok.call(V.drenando(t[0]) and perda1 > 0.0 and t[0].hp > t[0].maxhp * 0.4, "o Q não drenou nem curou")
	V.shift(sim, t[0], 0.0)
	_anda(sim, t[0], 1.0)
	ok.call(V.drenando(t[0]), "a Revoada cortou o Q")
	ok.call(t[2].maxhp - t[2].hp - perda1 > perda1 * 1.1, "o dreno não ficou mais forte com o tempo")
	t[0].dash = 0.0
	t[0].eh = false
	_anda(sim, t[0], 0.1)
	ok.call(not V.drenando(t[0]) and t[0].cd["q"] > 0.0, "soltar a tecla não encerrou o Q")
	t[0].eh = true
	_aperta(sim, t[0], "q")
	_anda(sim, t[0], 0.2)
	t[0].stun = 0.5
	_anda(sim, t[0], 0.1)
	ok.call(not V.drenando(t[0]), "atordoar não cortou o Q")
	t[0].stun = 0.0
	_aperta(sim, t[0], "q")
	_anda(sim, t[0], 4.0)
	ok.call(not V.drenando(t[0]), "o Q passou da duração")

	# Reserva: enche com a vida cheia, tem teto, apanha antes da vida e escorre
	t = _trio(sim)
	V._beber(sim, t[0], t[0].maxhp)
	ok.call(is_equal_approx(V.tempo(t[0], "vz_res"), V.reserva_max(sim, t[0])), "a Reserva não respeitou o teto")
	sim.dmg(t[0], 100.0, t[2], {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true, "snd": ""})
	ok.call(is_equal_approx(t[0].hp, t[0].maxhp) and V.tempo(t[0], "vz_res") < V.reserva_max(sim, t[0]), "o golpe não bateu primeiro na Reserva")
	_anda(sim, t[0], 6.0)
	ok.call(V.tempo(t[0], "vz_res") < V.reserva_max(sim, t[0]) - 100.0, "a Reserva não escorre")

	# E: paga vida, cura o aliado, devolve parte se ferir, usa a Reserva primeiro e nunca mata
	t = _trio(sim, 400.0)
	var E: Dictionary = sim.sk(t[0], "e")
	t[1].hp = t[1].maxhp * 0.5
	t[0].ax = t[1].x
	_aperta(sim, t[0], "e")
	_anda(sim, t[0], 0.5)
	ok.call(is_equal_approx(t[0].hp, t[0].maxhp * (1.0 - float(E["custo"]))), "a Oferenda não cobrou o custo certo")
	ok.call(t[1].hp > t[1].maxhp * 0.5, "a Oferenda não curou o aliado")
	t = _trio(sim)
	t[0].lock = 0.0
	_aperta(sim, t[0], "e")
	var pagou: float = t[0].hp
	_anda(sim, t[0], 0.5)
	ok.call(t[2].hp < t[2].maxhp and t[0].hp > pagou and t[0].hp < t[0].maxhp, "acertar inimigo não devolveu parte do custo")
	t = _trio(sim, 400.0)
	t[0].chg_t["vz_res"] = V.reserva_max(sim, t[0])
	_aperta(sim, t[0], "e")
	ok.call(is_equal_approx(t[0].hp, t[0].maxhp), "a Oferenda não gastou a Reserva primeiro")
	t[0].chg_t["vz_res"] = 0.0
	t[0].hp = 5.0
	_aperta(sim, t[0], "e")
	ok.call(is_equal_approx(t[0].hp, 5.0), "a Oferenda tirou vida abaixo do piso")

	# R: divide a cura, estica até o teto, deixa o E de graça, acaba sozinha e solta no segundo R
	t = _trio(sim)
	t[0].hp = t[0].maxhp * 0.3
	t[1].hp = t[1].maxhp * 0.3
	t[0].ult = 100.0
	_aperta(sim, t[0], "r")
	ok.call(V.na_ult(t[0]) and t[0].ult < 1.0, "a ult não começou")
	_anda(sim, t[0], 2.0)
	ok.call(t[0].hp > t[0].maxhp * 0.3 and t[1].hp > t[1].maxhp * 0.3, "a ult não curou os dois")
	var antes: float = t[0].hp
	t[0].ax = t[0].x + 200.0
	t[0].ay = t[0].y + 200.0
	_aperta(sim, t[0], "e")
	ok.call(is_equal_approx(t[0].hp, antes), "a Oferenda cobrou vida durante a ult")
	var vida_c: float = t[2].hp
	_aperta(sim, t[0], "r")
	ok.call(not V.na_ult(t[0]) and t[2].hp < vida_c, "o segundo R não soltou o acumulado")
	t = _trio(sim)
	t[2].maxhp = 90000.0
	t[2].hp = 90000.0
	t[0].ult = 100.0
	_aperta(sim, t[0], "r")
	_anda(sim, t[0], 5.5)
	ok.call(V.na_ult(t[0]), "drenar não esticou a ult")
	_anda(sim, t[0], 5.0)
	ok.call(not V.na_ult(t[0]), "a ult passou do teto")
	t = _trio(sim, 600.0)
	t[0].ult = 100.0
	_aperta(sim, t[0], "r")
	_anda(sim, t[0], float(sim.sk(t[0], "r")["acaba_sozinho"]) + 0.2)
	ok.call(not V.na_ult(t[0]), "a ult não acabou sem ninguém por perto")

	# sozinho, a parte do time fica com ele
	var curas: Array = []
	for com_aliado in [true, false]:
		t = _trio(sim)
		if not com_aliado:
			sim.P = [t[0], t[2]]
		t[0].hp = t[0].maxhp * 0.2
		t[0].ult = 100.0
		_aperta(sim, t[0], "r")
		_anda(sim, t[0], 2.0)
		curas.append(t[0].hp)
	ok.call(curas[1] > curas[0] * 1.05, "sozinho ele não se cura mais na ult")

	# em teste: jogador comum e hub não veem, administrador vê fora da rede, bot nunca escolhe
	sim.state = "play"
	sim.is_adm = false
	ok.call(not "voraz" in sim.ORDER, "apareceu para jogador comum")
	sim.is_adm = true
	ok.call("voraz" in sim.ORDER, "não apareceu para o administrador")
	for i in 40:
		ok.call(sim._pick_bot_hero([], []) != "voraz", "um bot escolheu o herói em teste")
	sim.state = "hub"
	ok.call(not "voraz" in sim.ORDER, "apareceu no hub")

	for k in guarda:
		sim.set(k, guarda[k])
	return p
