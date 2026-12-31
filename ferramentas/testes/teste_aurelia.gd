extends RefCounted
# Aurelia: o terceiro golpe cura, o Golpe Solar fere e cura, a sobra da Égide vira cura, o salto termina
# numa onda que empurra, a ult divide a cura, e ela está liberada para todos.

const V := preload("res://herois/skills_aurelia.gd")


# a = Aurelia, b = aliado, c = inimigo à frente
static func _trio(sim, dx := 90.0) -> Array:
	var a = sim.make_fighter("aurelia", sim.CENTER.x, false)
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
			p.append("Aurelia: " + o_que)
	var guarda := {}
	for k in ["P", "proj", "areas", "walls", "mode", "gtime", "is_adm", "state", "my_cls"]:
		guarda[k] = sim.get(k)
	sim.mode = "runas"

	# básico: só o terceiro golpe que acerta cura, e cura também o aliado
	var t := _trio(sim, 60.0)
	t[0].hp = t[0].maxhp * 0.5
	t[1].hp = t[1].maxhp * 0.5
	for n in 3:
		t[0].cd["b"] = 0.0
		t[0].combo_t = 1.0
		t[0].fire = true
		V.act(sim, t[0])
		t[0].fire = false
		_anda(sim, t[0], 0.35)
		if n < 2:
			ok.call(is_equal_approx(t[0].hp, t[0].maxhp * 0.5), "o golpe %d curou antes da hora" % (n + 1))
	ok.call(t[2].hp < t[2].maxhp, "a maça não feriu")
	ok.call(t[0].hp > t[0].maxhp * 0.5 and t[1].hp > t[1].maxhp * 0.5, "o terceiro golpe não curou os dois")

	# Q: fere quem é inimigo, cura quem é do time, e só dentro do círculo
	t = _trio(sim, 90.0)
	t[0].hp = t[0].maxhp * 0.5
	t[1].hp = t[1].maxhp * 0.5
	t[0].ax = t[1].x
	t[0].ay = t[1].y
	_aperta(sim, t[0], "q")
	_anda(sim, t[0], 0.7)
	ok.call(t[1].hp > t[1].maxhp * 0.5 and t[0].hp > t[0].maxhp * 0.5, "o Golpe Solar não curou o time")
	ok.call(is_equal_approx(t[2].hp, t[2].maxhp), "o Golpe Solar feriu quem estava fora")
	t[0].ax = t[2].x
	t[0].ay = t[2].y
	_aperta(sim, t[0], "q")
	_anda(sim, t[0], 0.7)
	ok.call(t[2].hp < t[2].maxhp, "o Golpe Solar não feriu")

	# E: barreira nos dois, a sobra vira cura, e quebrada não cura; sozinha é maior
	t = _trio(sim, 400.0)
	var E: Dictionary = sim.sk(t[0], "e")
	t[0].hp = t[0].maxhp * 0.5
	t[1].hp = t[1].maxhp * 0.5
	_aperta(sim, t[0], "e")
	ok.call(is_equal_approx(t[0].escudo, t[0].maxhp * float(E["escudo"])) and t[1].escudo > 0.0, "a Égide não protegeu os dois")
	sim.dmg(t[1], t[1].escudo + 50.0, t[2], {"src": "b", "tipo_dano": "verdadeiro", "sem_escala": true, "snd": ""})
	var vida_b: float = t[1].hp
	_anda(sim, t[0], float(E["duracao"]) + 0.1)
	ok.call(t[0].hp > t[0].maxhp * 0.5 and t[0].escudo < 1.0, "a sobra da Égide não virou cura")
	ok.call(is_equal_approx(t[1].hp, vida_b), "barreira quebrada curou")
	t = _trio(sim, 400.0)
	sim.P = [t[0], t[2]]
	_aperta(sim, t[0], "e")
	ok.call(t[0].escudo > t[0].maxhp * float(E["escudo"]) * 1.1, "sozinha a Égide não ficou maior")

	# Shift: a onda sai quando ela cai, uma vez, e não sai se derrubada no ar
	for derrubada in [false, true]:
		t = _trio(sim, 60.0)
		V.shift(sim, t[0], 0.0)
		_anda(sim, t[0], 0.1)
		ok.call(is_equal_approx(t[2].hp, t[2].maxhp), "a onda saiu antes de ela cair")
		t[0].dash = 0.0
		t[0].stun = 0.5 if derrubada else 0.0
		_anda(sim, t[0], 0.2)
		ok.call((t[2].hp < t[2].maxhp) != derrubada, "onda do salto errada (derrubada = %s)" % derrubada)
	ok.call(not bool(V.meta(t[0], "au_cai", false)), "o salto ficou pendente")

	# R: divide a cura, estica até o teto, acaba sozinha e solta no segundo R
	t = _trio(sim)
	t[0].hp = t[0].maxhp * 0.3
	t[1].hp = t[1].maxhp * 0.3
	t[0].ult = 100.0
	_aperta(sim, t[0], "r")
	ok.call(V.na_ult(t[0]) and t[0].ult < 1.0, "a ult não começou")
	_anda(sim, t[0], 2.0)
	ok.call(t[0].hp > t[0].maxhp * 0.3 and t[1].hp > t[1].maxhp * 0.3, "a ult não curou os dois")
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

	# Midas: petrificada, só a ult funciona. Começa, drena, cura e solta no segundo R
	t = _trio(sim)
	t[0].hp = t[0].maxhp * 0.3
	t[1].hp = t[1].maxhp * 0.3
	t[0].ult = 100.0
	t[0].midas_t = 2.5
	t[0].stun = 2.5
	t[0].inv = 2.5
	t[0].pr = true
	t[0].pq = true
	t[0].pe = true
	t[0].fire = true
	V.act_ult(sim, t[0])
	t[0].pr = false
	t[0].pq = false
	t[0].pe = false
	t[0].fire = false
	ok.call(V.na_ult(t[0]) and sim.areas.is_empty() and t[0].escudo <= 0.0, "na Midas a ult não começou sozinha")
	_anda(sim, t[0], 1.0)
	ok.call(t[0].hp > t[0].maxhp * 0.3 and t[1].hp > t[1].maxhp * 0.3 and t[2].hp < t[2].maxhp, "na Midas a ult não drenou nem curou")
	vida_c = t[2].hp
	t[0].pr = true
	V.act_ult(sim, t[0])
	t[0].pr = false
	ok.call(not V.na_ult(t[0]) and t[2].hp < vida_c, "na Midas o segundo R não soltou o acumulado")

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

	# liberada: aparece para jogador comum, na luta e no hub, e os bots também escolhem
	sim.is_adm = false
	for estado in ["play", "hub"]:
		sim.state = estado
		ok.call("aurelia" in sim.ORDER, "não apareceu para jogador comum em " + estado)
	var bot_escolheu := false
	for i in 400:
		bot_escolheu = bot_escolheu or sim._pick_bot_hero([], []) == "aurelia"
	ok.call(bot_escolheu, "nenhum bot escolheu a Aurelia")

	for k in guarda:
		sim.set(k, guarda[k])
	return p
