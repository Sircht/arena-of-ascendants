extends RefCounted
# Gravion: lâminas que ficam no chão e têm limite, esfera que dobra e arremessa, Retorno que marca, Atração que
# puxa até a lâmina e zera em marcado, e a ult que ergue, derruba e deixa as seis cravadas.

const SG := preload("res://herois/skills_gravion.gd")


static func _dupla(sim, dx: float) -> Array:
	var a = sim.make_fighter("gravion", sim.CENTER.x, false)
	var b = sim.make_fighter("brom", sim.CENTER.x + dx, true)
	a.team = 0
	b.team = 1
	for m in [a, b]:
		m.y = sim.CENTER.y
		m.mods = {}
		m.inv = 0.0
		m.imm = 0.0
		for k in m.cd:
			m.cd[k] = 0.0
	b.blk = false
	b.maxhp = 90000.0
	b.hp = b.maxhp
	b.dummy = true
	a.ax = b.x
	a.ay = b.y
	a.f = 0.0
	sim.P = [a, b]
	sim.proj = []
	sim.areas = []
	return [a, b]


static func _andar(sim, t: float) -> void:
	for i in ceili(t / sim.DT):
		sim.gtime += sim.DT
		for m in sim.P:
			sim.upd(m, sim.DT)
			for k in ["pq", "pe", "pr", "ps"]:
				m.set(k, false)
		sim.step_areas()
		sim.step_proj()


static func rodar(sim) -> Array:
	var p: Array = []
	var ok := func(c: bool, txt: String) -> void:
		if not c:
			p.append("Gravion: " + txt)
	var salvo := [sim.P, sim.mode, sim.gtime, sim.obstacles, sim.obstacles_tiro]
	sim.mode = "ffa"
	sim.obstacles = []
	sim.obstacles_tiro = []
	var bloco: Dictionary = sim.BAL["gravion"]["skills"]

	# básico: corta, crava atrás do alvo, limite de seis, some depois do tempo
	var d := _dupla(sim, 100.0)
	var a = d[0]
	var b = d[1]
	a.fire = true
	_andar(sim, 0.3)
	a.fire = false
	ok.call(b.hp < b.maxhp, "o básico não feriu")
	ok.call(a.gravion_laminas.size() == 1 and a.gravion_laminas[0][0] > b.x, "a lâmina não ficou cravada atrás do alvo")
	for i in 9:
		SG.cravar(sim, a, a.x + 10.0 * i, a.y, 0.0)
	ok.call(SG.cravadas(a).size() == int(bloco["b"]["limite"]), "passou do limite de lâminas no chão")
	_andar(sim, float(bloco["b"]["duracao_lamina"]) + 0.1)
	ok.call(a.gravion_laminas.is_empty(), "lâmina não sumiu no fim do tempo")

	# Retorno: três cortes no máximo e marca
	d = _dupla(sim, 60.0)
	a = d[0]
	b = d[1]
	a.pe = true
	_andar(sim, 0.05)
	ok.call(a.cd["e"] <= 0.0, "o Retorno gastou a recarga sem lâmina no chão")
	for i in 5:
		SG.cravar(sim, a, b.x + 40.0, b.y, 0.0)   # nascem juntas, como na ult
	var hp: float = b.hp
	a.pe = true
	_andar(sim, 0.6)
	var um: float = (b.maxhp - b.hp)
	var golpe: float = sim.dmg(b, float(bloco["e"]["dano"]), a, {"src": "e"})["aplicado"]
	ok.call(absf(um - 3.0 * golpe) < 3.0, "o Retorno não deu três cortes: %s de %s" % [um, golpe])
	ok.call(a.gravion_laminas.is_empty(), "lâmina não voltou para a mão")
	ok.call(SG.marcado(sim, a, b), "duas lâminas não deixaram a marca")

	# Atração: vai até a lâmina, corta no caminho, gasta a marca e zera
	SG.cravar(sim, a, b.x + 60.0, b.y, 0.0)
	var alvo_x: float = b.x + 60.0
	a.ax = alvo_x
	a.ay = b.y
	a.ps = true
	hp = b.hp
	_andar(sim, 0.4)
	ok.call(absf(a.x - alvo_x) < 6.0, "a Atração não parou na lâmina: %s" % (a.x - alvo_x))
	ok.call(b.hp < hp, "a Atração não cortou no caminho")
	ok.call(a.cd["s"] <= 0.0 and not SG.marcado(sim, a, b), "acertar marcado não zerou a recarga ou não gastou a marca")
	ok.call(a.gravion_laminas.is_empty(), "a lâmina usada ficou no chão")
	# sem lâmina: lança uma à frente
	d = _dupla(sim, 300.0)
	a = d[0]
	var x0: float = a.x
	a.mx = 1.0
	a.ps = true
	_andar(sim, 0.13)
	ok.call(absf(a.x - x0) < 16.0 and a.dash <= 0.0 and a.gravion_laminas.size() == 1, "sem lâmina ele tem de esperar a lâmina cravar: andou %s" % absf(a.x - x0))
	ok.call(SG.cravadas(a, sim.gtime).is_empty(), "lâmina no ar já conta como cravada")
	_andar(sim, 0.12)
	ok.call(a.dash > 0.0 and absf(a.x - x0) < 100.0, "o puxão tem de ser um voo, não um salto")
	_andar(sim, 0.4)
	a.mx = 0.0
	ok.call(absf(a.x - x0) > 60.0 and a.cd["s"] > 5.0, "sem lâmina a Atração não foi para a frente")

	# Desvio: dobra o caminho, estoura, arremessa e a batida atordoa
	d = _dupla(sim, 120.0)
	a = d[0]
	b = d[1]
	b.y = sim.CENTER.y + 110.0
	a.ax = a.x + 180.0
	a.pq = true
	_andar(sim, 0.28)
	ok.call(SG.esfera(sim, a) != null, "a esfera não saiu")
	a.ax = b.x
	a.ay = b.y
	a.pq = true
	_andar(sim, 0.5)
	ok.call(b.hp < b.maxhp, "a esfera dobrada não pegou o alvo")
	d = _dupla(sim, 100.0)
	a = d[0]
	b = d[1]
	sim.obstacles = [Rect2(b.x + 30.0, b.y - 60.0, 40.0, 120.0)]
	a.pq = true
	_andar(sim, 0.7)
	ok.call(b.stun > 0.0 or b.imm > 0.0, "bater na parede não atordoou")
	sim.obstacles = []

	# Suspensão: ergue, derruba e deixa seis lâminas
	d = _dupla(sim, 120.0)
	a = d[0]
	b = d[1]
	a.ult = 100.0
	a.ult_ready = true
	a.pr = true
	_andar(sim, 0.6)
	ok.call(b.jump > 0.0 and b.stun > 0.0, "a ult não ergueu")
	ok.call(b.hp == b.maxhp, "a ult feriu antes da queda")
	_andar(sim, 1.2)
	ok.call(b.hp < b.maxhp - 200.0, "a queda não feriu")
	ok.call(SG.cravadas(a).size() == 6, "a ult não deixou as seis lâminas")
	a.hp = 0.0
	SG.caido(sim, a)
	ok.call(a.gravion_laminas.is_empty(), "lâmina ficou no chão depois da queda dele")

	# passiva: passar por uma lâmina acelera e afia o próximo básico, uma vez por lâmina
	d = _dupla(sim, 120.0)
	a = d[0]
	b = d[1]
	a.buff_vel_t = 0.0
	SG.cravar(sim, a, a.x + 100.0, a.y, 0.0)
	_andar(sim, 0.1)
	ok.call(a.buff_vel_t <= 0.0, "a passiva valeu de longe")
	a.gravion_laminas = []
	SG.cravar(sim, a, a.x + 10.0, a.y, 0.0)
	_andar(sim, 0.1)
	ok.call(a.buff_vel_t > 1.0, "passar por uma lâmina não acelerou")
	sim.proj = []
	SG.basico(sim, a)
	sim.gtime += 0.5
	SG.basico(sim, a)
	ok.call(is_equal_approx(sim.proj[0]["dmg"], sim.proj[1]["dmg"] * (1.0 + float(sim.BAL["gravion"]["passiva_dano"]))), "o básico afiado não bateu mais forte, ou valeu duas vezes")
	a.buff_vel_t = 0.0
	_andar(sim, 0.1)
	ok.call(a.buff_vel_t <= 0.0, "a mesma lâmina valeu duas vezes")
	sim.proj = []

	# lâmina que para num objeto (lanterna, runa): ele entra na lista de atingidos pelo nome
	d = _dupla(sim, 120.0)
	sim.fx.skills.eventos.clear()
	SG.projetil_acabou(sim, {"o": d[0], "src": "b", "x": d[1].x, "y": d[1].y, "vx": 1.0, "vy": 0.0, "hit": ["lanterna"]})
	ok.call(SG.cravadas(d[0]).size() == 1, "a lâmina que bateu num objeto não cravou")
	ok.call(sim.fx.skills.eventos.all(func(e): return not e.has("alvo") or e["alvo"] is Object), "o corte procurou o corpo de um objeto do mapa")

	# modelo: clipes do JSON existem e as seis lâminas têm osso
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["gravion"]
	var cena = load(str(H["modelo"])).instantiate()
	var ap: AnimationPlayer = cena.find_children("*", "AnimationPlayer", true, false)[0]
	for g in H["golpes"].values():
		ok.call(ap.has_animation(g["clipe"]), "falta o clipe " + str(g["clipe"]))
	for c in H["clipes"].values():
		ok.call(ap.has_animation(c), "falta o clipe " + str(c))
	var esq: Skeleton3D = cena.find_children("*", "Skeleton3D", true, false)[0]
	for i in 6:
		ok.call(esq.find_bone("lam_%d" % (i + 1)) >= 0, "falta o osso lam_%d" % (i + 1))
	cena.free()
	ok.call("gravion" in sim.ORDER, "não aparece para todos")

	sim.P = salvo[0]
	sim.mode = salvo[1]
	sim.gtime = salvo[2]
	sim.obstacles = salvo[3]
	sim.obstacles_tiro = salvo[4]
	sim.proj = []
	sim.areas = []
	return p
