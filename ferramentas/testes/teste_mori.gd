extends RefCounted
# Mori: o que faz o kit dele ser dele. Guarda de frente, Jazigo, Elo no aliado e lanterna no chão,
# Vigília que não deixa cair, Chama Teimosa com uma carga só e os clipes do modelo.

const SM := preload("res://herois/skills_mori.gd")


# a = Mori, b = aliado (Brom), c = inimigo (Brom) à frente
static func _trio(sim, dx := 60.0) -> Array:
	var a = sim.make_fighter("mori", sim.CENTER.x, false)
	var b = sim.make_fighter("brom", sim.CENTER.x - 80.0, true)
	var c = sim.make_fighter("brom", sim.CENTER.x + dx, true)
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
	for i in int(s * 30.0 + 0.5):
		sim.gtime += sim.DT
		m.cd["e"] = maxf(0.0, m.cd["e"] - sim.DT)
		SM.passo(sim, m, sim.DT)
		sim.step_areas()


static func _bate(sim, alvo, n: float, quem, src := "adaga") -> float:
	alvo.inv = 0.0
	var antes: float = alvo.hp
	sim.dmg(alvo, n, quem, {"src": src, "tipo_dano": "verdadeiro", "snd": ""})
	return antes - alvo.hp


static func _elo(sim, a, b) -> void:
	a.ax = b.x
	a.ay = b.y
	a.pe = true
	SM.act(sim, a)
	a.pe = false


static func _vigilia(sim, a) -> void:
	a.ult = 100.0
	a.cd["r"] = 0.0
	a.pr = true
	SM.act(sim, a)
	a.pr = false


static func rodar(sim) -> Array:
	var problemas: Array = []
	var salvo := {}
	for k in ["P", "mode", "gtime", "proj", "areas", "walls", "DT"]:
		salvo[k] = sim.get(k)
	sim.mode = "1x1"
	sim.DT = 1.0 / 30.0
	sim.gtime = 1000.0
	var confere := func(ok: bool, texto: String) -> void:
		if not ok:
			problemas.append("Mori: " + texto)

	# Chama Teimosa: segura um golpe fatal, gasta a carga, volta depois da recarga. A zona não é golpe.
	var t := _trio(sim)
	_bate(sim, t[0], 99999.0, t[2])
	confere.call(t[0].hp == 1.0 and t[0].escudo > 0.0, "a Chama Teimosa não segurou o golpe fatal")
	confere.call(not SM.chama_pronta(sim, t[0]), "a Chama continuou acesa depois de usada")
	var antes_cura: float = t[0].hp
	sim.curar(t[0], 100.0)
	confere.call(is_equal_approx(t[0].hp - antes_cura, 150.0), "cura com a Chama acesa tem de ser 50% maior")
	t[0].escudo = 0.0
	_bate(sim, t[0], 99999.0, t[2])
	confere.call(t[0].hp <= 0.0, "a mesma Chama segurou duas mortes")
	sim.gtime += float(sim.sk(t[0], "b").get("chama_recarga", 90.0)) + 0.1
	confere.call(SM.chama_pronta(sim, t[0]), "a Chama não voltou depois da recarga")
	t = _trio(sim)
	_bate(sim, t[0], 99999.0, null, "zona")
	confere.call(t[0].hp <= 0.0, "a zona não pode ser segurada pela Chama")

	# Marcha Fúnebre: frente protegida, costas não, tiro some, aliado de trás ganha escudo, atacar baixa a guarda
	t = _trio(sim)
	SM.shift(sim, t[0], 0.0)
	confere.call(t[1].escudo > 0.0, "o aliado logo atrás não ganhou escudo na Marcha")
	var frente := _bate(sim, t[0], 100.0, t[2])
	confere.call(absf(frente - 40.0) < 0.5, "guarda de frente deixou passar %.0f de 100" % frente)
	SM.passo(sim, t[0], sim.DT)
	confere.call(t[0].escudo > 0.0, "segurar um golpe tem de dar escudo ao Mori")
	t[0].escudo = 0.0
	t[2].x = t[0].x - 60.0
	confere.call(absf(_bate(sim, t[0], 100.0, t[2]) - 100.0) < 0.5, "a guarda protegeu as costas")
	for caso in [[1.0, true], [-1.0, false]]:
		t = _trio(sim, 200.0 * caso[0])
		t[1].x = t[0].x + 900.0
		SM.shift(sim, t[0], 0.0)
		t[0].escudo = 0.0
		var vida: float = t[0].hp
		sim.spawn_proj(t[2], PI if caso[1] else 0.0, 900.0, 400.0, 6.0, 80.0)
		for i in 10:
			sim.step_proj()
		confere.call((t[0].hp == vida) == caso[1], "tiro de %s tratado errado pela guarda" % ("frente" if caso[1] else "costas"))
	SM.basico(sim, t[0])
	confere.call(not SM.guardando(t[0]), "atacar tem de baixar o escudo de caixão")

	# Jazigo: cura o time, fere e deixa lento em 30%, prende só o primeiro dash
	t = _trio(sim)
	for m in t:
		m.hp = m.maxhp * 0.5
	SM.q_jazigo(sim, t[0])
	_anda(sim, t[0], 2.3)
	confere.call(t[1].hp > t[1].maxhp * 0.52 and t[0].hp > t[0].maxhp * 0.51, "o Jazigo não curou o time")
	confere.call(t[2].hp < t[2].maxhp * 0.5, "o Jazigo não feriu o inimigo")
	confere.call(t[2].slow > 0.0 and is_equal_approx(t[2].slow_forca, 0.3), "a lentidão do Jazigo tem de ser 30%")
	t[2].dash = 0.3
	t[2].imm = 0.0
	SM.passo(sim, t[0], sim.DT)
	confere.call(t[2].root > 0.0 and t[2].dash == 0.0, "o Jazigo não prendeu quem atravessou de dash")
	t[2].root = 0.0
	t[2].imm = 0.0
	t[2].dash = 0.3
	SM.passo(sim, t[0], sim.DT)
	confere.call(t[2].root == 0.0, "o Jazigo prendeu duas vezes na mesma skill")

	# Elo: divide o dano do aliado, solta longe, nunca mata o Mori e salva o aliado com a Chama
	t = _trio(sim)
	_elo(sim, t[0], t[1])
	confere.call(t[0].mori_elo == t[1] and not SM.tem_lanterna(t[0]), "mirar no aliado tinha de ligar o Elo")
	var vida_mori: float = t[0].hp
	var no_aliado := _bate(sim, t[1], 200.0, t[2])
	confere.call(absf(no_aliado - 150.0) < 0.5 and absf(vida_mori - t[0].hp - 35.0) < 0.5,
		"Elo dividiu errado: %.0f no aliado, %.0f no Mori" % [no_aliado, vida_mori - t[0].hp])
	t[0].hp = 10.0
	_bate(sim, t[1], 200.0, t[2])
	confere.call(t[0].hp == 10.0 and t[0].mori_elo == null, "o Elo tinha de soltar antes de matar o Mori")
	t = _trio(sim)
	_elo(sim, t[0], t[1])
	_bate(sim, t[1], 99999.0, t[2])
	confere.call(t[1].hp <= 0.0, "golpe que o Mori não consegue dividir tinha de derrubar o aliado")
	t = _trio(sim)
	_elo(sim, t[0], t[1])
	t[1].hp = 50.0
	_bate(sim, t[1], 400.0, t[2])
	confere.call(t[1].hp == 1.0 and t[1].escudo > 0.0, "a Chama não salvou o aliado do Elo")
	confere.call(not SM.chama_pronta(sim, t[0]) and t[0].mori_elo == null, "salvar o aliado tem de gastar a Chama e soltar o Elo")
	t = _trio(sim)
	_elo(sim, t[0], t[1])
	t[1].x = t[0].x - 400.0
	SM.passo(sim, t[0], sim.DT)
	confere.call(t[0].mori_elo == null and t[0].cd["e"] > 7.0, "o Elo não soltou com o aliado longe")

	# Lanterna no chão: leva parte do dano do Mori, tem vida e quebra com golpe inimigo
	t = _trio(sim)
	t[0].pe = true
	SM.act(sim, t[0])
	t[0].pe = false
	confere.call(SM.tem_lanterna(t[0]) and t[0].mori_elo == null, "mirar no chão tinha de plantar a lanterna")
	confere.call(absf(_bate(sim, t[0], 100.0, t[2]) - 65.0) < 0.5, "a lanterna não levou 35% do dano")
	SM.golpe_na_lanterna(sim, {"o": t[1], "k": "c", "x": t[0].chg_t["ml_x"], "y": t[0].chg_t["ml_y"], "r": 50.0, "dmg": 9999.0})
	confere.call(SM.tem_lanterna(t[0]), "aliado quebrou a lanterna")
	SM.golpe_na_lanterna(sim, {"o": t[2], "k": "c", "x": t[0].chg_t["ml_x"], "y": t[0].chg_t["ml_y"], "r": 50.0, "dmg": 9999.0})
	confere.call(not SM.tem_lanterna(t[0]), "inimigo não conseguiu quebrar a lanterna")

	# Vigília: ninguém do time cai por golpe lá dentro, a zona mata, sair encerra, atordoar antes impede
	t = _trio(sim)
	_vigilia(sim, t[0])
	_anda(sim, t[0], 0.7)
	confere.call(SM.em_vigilia(t[0]), "a Vigília não acendeu")
	_bate(sim, t[1], 99999.0, t[2])
	_bate(sim, t[0], 99999.0, t[2])
	confere.call(t[1].hp == 1.0 and t[0].hp == 1.0, "alguém caiu dentro da Vigília")
	confere.call(SM.chama_pronta(sim, t[0]), "a Vigília não pode gastar a Chama")
	t[0].hp = 500.0
	confere.call(absf(_bate(sim, t[0], 100.0, t[2]) - 70.0) < 0.5, "inimigo dentro da Vigília tem de bater 30% menos")
	_anda(sim, t[0], 4.0)
	confere.call(not SM.em_vigilia(t[0]) and t[1].escudo > 0.0, "o fim da Vigília não deu escudo a quem ela segurou")
	confere.call(t[2].kx > 0.0, "o fim da Vigília não empurrou o inimigo para fora")
	t = _trio(sim)
	_vigilia(sim, t[0])
	_anda(sim, t[0], 0.7)
	_bate(sim, t[1], 99999.0, null, "zona")
	confere.call(t[1].hp <= 0.0, "a zona tem de matar dentro da Vigília")
	t[0].x += 300.0
	SM.passo(sim, t[0], sim.DT)
	confere.call(not SM.em_vigilia(t[0]), "a Vigília continuou sem o Mori")
	t = _trio(sim)
	_vigilia(sim, t[0])
	t[0].stun = 1.0
	_anda(sim, t[0], 0.7)
	confere.call(not SM.em_vigilia(t[0]) and sim.areas.is_empty(), "atordoar durante a conjuração não impediu a Vigília")

	# morrer apaga tudo
	t = _trio(sim)
	_elo(sim, t[0], t[1])
	t[0].hp = 0.0
	SM.caido(sim, t[0])
	confere.call(t[0].mori_elo == null, "Mori caído continuou com o Elo")

	# básico cura com a pétala só quando acerta
	for caso in [[50.0, true], [400.0, false]]:
		t = _trio(sim, caso[0])
		t[0].hp = 500.0
		t[1].hp = t[1].maxhp
		SM.basico(sim, t[0])
		_anda(sim, t[0], 0.4)
		confere.call((t[0].hp > 500.0) == caso[1], "pétala errada com inimigo a %d px" % int(caso[0]))

	# modelo: todos os clipes citados existem
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["mori"]
	var no: Node = (load(str(H["modelo"])) as PackedScene).instantiate()
	var ap: AnimationPlayer = no.find_children("*", "AnimationPlayer", true, false)[0]
	var clipes: Array = H["clipes"].values() + H["golpes"].values().map(func(g): return g["clipe"])
	for c in clipes:
		if not ap.has_animation(str(c)):
			problemas.append("Mori: falta o clipe " + str(c))
	no.free()

	for k in salvo:
		sim.set(k, salvo[k])
	return problemas
