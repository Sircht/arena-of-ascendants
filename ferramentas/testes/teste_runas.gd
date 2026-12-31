extends RefCounted
# DISPUTA DAS RUNAS: pontos, captura, ciclo, fim, mapa e sala. Cria a própria simulação, sem tela.

const REGRA := preload("res://nucleo/modo_runas.gd")
const PPM := 24.0


static func rodar(principal) -> Array:
	var problemas: Array = []
	var confere := func(ok: bool, texto: String) -> void:
		if not ok:
			problemas.append("Runas: " + texto)
	_mapa(confere)
	var g = _nova(principal)
	_sem_nevoa(g, confere)
	_pontos(g, confere)
	_captura(g, confere)
	_base(g, confere)
	_ciclo(g, confere)
	_fim(g, confere)
	g.free()
	_rotacao(principal, confere)
	_bots(principal, confere)
	_sala(confere)
	return problemas


static func _nova(principal):
	var g = load("res://main.gd").new()
	g.headless = true
	principal.get_tree().root.add_child(g)
	g.set_process(false)
	var m = load("res://arena3d/mapa_runas.gd").new()
	g.render3d = true
	g.HALF3D = Vector2(m.larg, m.prof) * PPM * 0.5
	g.RAD = g.HALF3D
	g.obstacles = m.retangulos_obstaculo(PPM, g.CENTER)
	g.obstacles_tiro = m.retangulos_tiro(PPM, g.CENTER)
	g.spawns_mapa = m.spawns().map(func(p): return g.CENTER + Vector2(p[0], p[1]) * PPM)
	m.free()
	g.mode = "runas"
	g.my_cls = "war"
	g.diff = 1
	g.pick_teams()
	g.begin()
	g.start_round()
	return g


# mapa aberto: inimigo longe e atrás de parede aparece; invisível continua escondido
static func _sem_nevoa(g, confere: Callable) -> void:
	_limpar(g)
	g.los_mapa = func(_time, _quem) -> bool: return false   # tudo tapado: com névoa ninguém seria visto
	var rival = g.P.filter(func(o): return o.team != g.P[0].team)[0]
	confere.call(g.seen_by(g.P[0].team, rival), "inimigo longe não aparece, e o modo é sem névoa")
	confere.call(g.ponto_visto_por(g.P[0].team, rival.x, rival.y), "ponto do outro lado do mapa ficou coberto")
	rival.invis_t = 1.0
	confere.call(not g.seen_by(g.P[0].team, rival), "inimigo invisível apareceu")
	rival.invis_t = 0.0
	g.mode = "ffa"
	confere.call(not g.seen_by(g.P[0].team, rival), "a Ascensão perdeu a névoa")
	g.mode = "runas"
	g.los_mapa = Callable()


# todo mundo de volta à base, parado e inteiro
static func _limpar(g) -> void:
	for i in range(g.P.size()):
		var m = g.P[i]
		m.bot = false
		m.hp = m.maxhp
		m.respawn = 0.0
		m.x = g.spawns_mapa[i].x
		m.y = g.spawns_mapa[i].y
		for campo in ["mx", "my", "lock", "stun", "frz", "dash", "z", "ch", "flash", "seq_left", "inv", "imm", "base_tique"]:
			m.set(campo, 0.0)
		m.fire = false
		m.blk = false
	for r in g.runas["lista"]:
		r["dono"] = -1
		r["quem"] = null
		r["t"] = 0.0
	for m in g.P:
		m.runa_pedida_t = 0.0
	g.runas["espera"] = {}
	g.runas["ciclo_t"] = REGRA.n("ciclo_s", 120.0)
	g.pontos_time = [150, 150]
	g.state = "play"


# leva o herói até a runa e clica nela
static func _clicar(g, m, i: int) -> void:
	_na_runa(g, m, i)
	REGRA.pedir(g, m, i)


static func _na_runa(g, m, i: int) -> void:
	m.x = float(g.runas["lista"][i]["x"]) + 30.0
	m.y = float(g.runas["lista"][i]["y"])


static func _andar(g, segundos: float) -> void:
	for k in range(int(ceil(segundos / g.DT))):
		REGRA.passo(g, g.DT)


static func _de_time(g, time: int):
	for m in g.P:
		if m.team == time:
			return m
	return null


# ------------------------------------------------------------------
static func _pontos(g, confere: Callable) -> void:
	confere.call(g.P.size() == 10 and g.P.filter(func(m): return m.team == 0).size() == 5, "a partida deveria ter dois times de cinco")
	confere.call(g.pontos_time == [150, 150], "os dois times começam com 150: %s" % str(g.pontos_time))
	confere.call(g.state == "play" and not g.card_open, "o modo não tem cartas")
	_limpar(g)
	var a = _de_time(g, 0)
	var b = _de_time(g, 1)
	b.hp = 0.0
	REGRA.abate(g, b, a)
	confere.call(g.pontos_time == [150, 144], "abate tira 6 do time de quem caiu: %s" % str(g.pontos_time))
	confere.call(b.respawn > 0.0, "quem cai espera para renascer")
	b.respawn = 0.0
	REGRA.passo(g, g.DT)
	confere.call(b.hp >= b.maxhp and b.inv > 0.0, "renasce inteiro e protegido")
	var base: Vector2 = Vector2(b.x, b.y)
	confere.call(g.spawns_mapa.slice(5, 10).any(func(p): return p.distance_to(base) < 40.0), "renasce na base do próprio time")


static func _captura(g, confere: Callable) -> void:
	var a = _de_time(g, 0)
	var b = _de_time(g, 1)
	var tempo := REGRA.n("capturar_s", 4.0)
	_limpar(g)
	_na_runa(g, a, 0)
	_andar(g, tempo + 1.0)
	confere.call(g.runas["lista"][0]["quem"] == null and int(g.runas["lista"][0]["dono"]) == -1, "sem clicar na runa ninguém captura")
	# o clique: em cima da runa e perto dela canaliza; fora dela ou de longe, não
	a = g.P[0]
	b = _de_time(g, 1 - a.team)
	var runa := Vector2(float(g.runas["lista"][0]["x"]), float(g.runas["lista"][0]["y"]))
	_na_runa(g, a, 0)
	g.mira3d = func() -> Vector2: return runa + Vector2(150, 0)
	confere.call(not g.clicar_runa(), "clique fora da runa tem de continuar sendo ataque")
	g.mira3d = func() -> Vector2: return runa + Vector2(6, 4)
	a.x = runa.x + (REGRA.n("raio_m", 3.2) + 1.0) * PPM
	confere.call(not g.clicar_runa(), "de longe o clique na runa não canaliza")
	_na_runa(g, a, 0)
	var botao := InputEventMouseButton.new()
	botao.button_index = MOUSE_BUTTON_LEFT
	botao.pressed = true
	confere.call(g.play_action(botao) and g.clique_runa, "clique na runa, de perto, tem de começar a canalizar e não pode virar ataque")
	REGRA.passo(g, g.DT)
	confere.call(g.runas["lista"][0]["quem"] == a, "clicou, começa a canalizar no mesmo instante")
	g.mira3d = Callable()
	# clicou ainda andando: espera ele parar, mas só um instante
	_limpar(g)
	_clicar(g, a, 0)
	a.mx = 1.0
	_andar(g, 0.15)
	a.mx = 0.0
	_andar(g, 0.1)
	confere.call(g.runas["lista"][0]["quem"] == a, "clicou andando e parou logo: canaliza")
	_limpar(g)
	_clicar(g, a, 0)
	a.mx = 1.0
	_andar(g, 0.6)
	a.mx = 0.0
	_andar(g, 0.2)
	confere.call(g.runas["lista"][0]["quem"] == null, "clique antigo não pode começar a captura depois")
	a = _de_time(g, 0)
	b = _de_time(g, 1)
	_limpar(g)
	_clicar(g, a, 0)
	_andar(g, tempo - 0.3)
	confere.call(int(g.runas["lista"][0]["dono"]) == -1, "a runa não pode virar antes do tempo de captura")
	_andar(g, 0.5)
	confere.call(int(g.runas["lista"][0]["dono"]) == 0, "canalizar até o fim captura a runa")
	confere.call(g.pontos_time == [150, 149], "capturar tira 1 do outro time: %s" % str(g.pontos_time))
	REGRA.pedir(g, a, 0)
	_andar(g, tempo + 1.0)
	confere.call(g.pontos_time == [150, 149], "clicar numa runa que já é sua não tira mais nada")
	_clicar(g, b, 0)
	_andar(g, tempo + 0.2)
	confere.call(int(g.runas["lista"][0]["dono"]) == 1 and g.pontos_time == [149, 149], "o inimigo pode tomar a runa de volta")
	# o que interrompe
	var casos := {
		"golpe": func(m): m.hp -= 20.0,
		"atordoamento": func(m): m.stun = 0.5,
		"andar": func(m): m.mx = 1.0,
		"atacar": func(m): m.fire = true,
		"usar habilidade": func(m): m.cd["q"] = 5.0,
		"ser empurrado": func(m): m.y += 24.0 * 0.8,
	}
	for nome in casos:
		_limpar(g)
		a.cd["q"] = 0.0
		_clicar(g, a, 1)
		_andar(g, tempo - 0.5)
		casos[nome].call(a)
		REGRA.passo(g, g.DT)
		confere.call(g.runas["lista"][1]["quem"] == null and float(g.runas["lista"][1]["t"]) == 0.0, "%s deveria interromper a captura" % nome)
		for campo in ["mx", "stun", "flash"]:
			a.set(campo, 0.0)
		a.fire = false
		_andar(g, tempo + 1.0)
		confere.call(int(g.runas["lista"][1]["dono"]) == -1, "%s: depois de interromper, só recomeça com outro clique" % nome)
	a.cd["q"] = 0.0


static func _base(g, confere: Callable) -> void:
	var a = _de_time(g, 0)
	var b = _de_time(g, 1)
	_limpar(g)
	var minha: Array = g.runas["bases"][0]
	a.x = float(minha[0])
	a.y = float(minha[1]) + 60.0
	a.inv = 0.0
	a.hp = a.maxhp * 0.5
	REGRA.passo(g, g.DT)
	confere.call(a.na_base, "deveria reconhecer a própria base")
	confere.call(a.chg_t.has("fx_regen") and not a.chg_t.has("fx_cura"), "a base deve mostrar regeneração e não o clarão da poção")
	var antes: float = a.hp
	for k in range(40):
		g.dmg(a, 500.0, b, {"src": "r", "stun": 1.0})
	g.COMBATE.controle(g, a, "stun", 1.0, b)
	confere.call(a.hp == antes and a.stun <= 0.0, "na própria base ninguém perde vida nem é atordoado")
	_andar(g, 2.0)
	confere.call(is_equal_approx(a.hp, minf(a.maxhp, antes + 400.0)), "a base deve curar 200 HP/s: %.0f para %.0f" % [antes, a.hp])
	a.hp = a.maxhp - 1.0
	REGRA.passo(g, g.DT)
	confere.call(a.hp == a.maxhp, "a cura da base deve parar na vida máxima")
	a.x = float(minha[0]) + (REGRA.base("raio_m", 6.5) + 1.0) * PPM
	REGRA.passo(g, g.DT)
	antes = a.hp
	g.dmg(a, 50.0, b, {"src": "b"})
	confere.call(not a.na_base and a.hp < antes, "fora da base o dano volta a valer")
	# inimigo que entra
	_limpar(g)
	b.x = float(minha[0])
	b.y = float(minha[1]) + 60.0
	b.inv = 5.0
	_andar(g, 2.05)
	var perdeu: float = 1.0 - b.hp / b.maxhp
	confere.call(absf(perdeu - 2.0 * REGRA.base("dano_por_s", 0.12)) < 0.02, "a base fere o inimigo: perdeu %.2f da vida" % perdeu)
	b.hp = 1.0
	_andar(g, 0.6)
	confere.call(b.hp <= 0.0 and g.pontos_time == [150, 144], "cair na base inimiga custa um abate: %s" % str(g.pontos_time))
	b.dmg_by.clear()


static func _ciclo(g, confere: Callable) -> void:
	confere.call([1, 2, 3].map(func(v): return REGRA.perda_do_ciclo(v)) == [20, 30, 40] and REGRA.perda_do_ciclo(0) == 0, "vantagem de 1, 2 e 3 vale 20, 30 e 40")
	for caso in [[[0, -1, -1], [150, 130]], [[0, 0, -1], [150, 120]], [[1, 1, 1], [110, 150]], [[0, 1, 0], [150, 130]], [[0, 1, -1], [150, 150]]]:
		_limpar(g)
		for i in range(3):
			g.runas["lista"][i]["dono"] = caso[0][i]
		var ciclo := int(g.runas["ciclo"])
		_andar(g, REGRA.n("ciclo_s", 120.0) - 0.2)
		confere.call(g.pontos_time == [150, 150], "o ciclo não pode fechar antes de 120 s")
		_andar(g, 0.3)
		confere.call(g.pontos_time == caso[1], "ciclo com donos %s: %s" % [str(caso[0]), str(g.pontos_time)])
		confere.call(REGRA.contagem(g) == [0, 0] and int(g.runas["ciclo"]) == ciclo + 1, "depois do ciclo as runas voltam a ser neutras")


static func _fim(g, confere: Callable) -> void:
	var a = _de_time(g, 0)
	var b = _de_time(g, 1)
	_limpar(g)
	g.runas["tempo"] = 0.0
	g.pontos_time = [40, 5]
	REGRA.abate(g, b, a)
	REGRA.passo(g, g.DT)
	confere.call(g.state == "over" and g.pontos_time[1] == 0 and g.vencedor_pontos_final() == 0, "quem zera perde: %s %s" % [g.state, str(g.pontos_time)])
	REGRA.perder(g, 0, 10)
	confere.call(g.pontos_time[0] == 40, "depois do fim ninguém perde ponto")
	for caso in [[[90, 60], 0], [[70, 70], -2]]:
		_limpar(g)
		g.pontos_encerrada = false
		g.pontos_vencedor = -1
		g.pontos_time = (caso[0] as Array).duplicate()
		g.runas["tempo"] = REGRA.n("limite_s", 900.0)
		REGRA.passo(g, g.DT)
		confere.call(g.state == "over" and g.vencedor_pontos_final() == caso[1], "fim por tempo com %s: %d" % [str(caso[0]), g.vencedor_pontos_final()])


# rotação: ponto seguro perto da base sem ameaça não segura o bot; ameaça/canal defende
static func _rotacao(principal, confere: Callable) -> void:
	var g = _nova(principal)
	_limpar(g)
	var lista: Array = g.runas["lista"]
	var base0 := Vector2(float(g.runas["bases"][0][0]), float(g.runas["bases"][0][1]))
	var base1 := Vector2(float(g.runas["bases"][1][0]), float(g.runas["bases"][1][1]))
	var perto := 0
	var longe := 0
	for i in lista.size():
		if base0.distance_to(Vector2(float(lista[i]["x"]), float(lista[i]["y"]))) < base0.distance_to(Vector2(float(lista[perto]["x"]), float(lista[perto]["y"]))):
			perto = i
		if base0.distance_to(Vector2(float(lista[i]["x"]), float(lista[i]["y"]))) > base0.distance_to(Vector2(float(lista[longe]["x"]), float(lista[longe]["y"]))):
			longe = i
	var m = null
	var inimigo = null
	for o in g.P:
		o.ai_runa = -1
		if o.team == 1:
			o.hp = 0.0
		if m == null and o.team == 0:
			m = o
		if inimigo == null and o.team == 1:
			inimigo = o
	m.bot = true
	m.hp = m.maxhp
	var pp := Vector2(float(lista[perto]["x"]), float(lista[perto]["y"]))
	m.x = pp.x
	m.y = pp.y
	for i in lista.size():
		lista[i]["dono"] = 0 if i == perto else 1
		lista[i]["quem"] = null
	m.ai_runa = perto
	REGRA.plano_bot(g, m, false, INF)
	confere.call(m.ai_runa != perto, "bot não campa ponto seguro perto da base: escolheu %d" % m.ai_runa)
	for i in lista.size():
		lista[i]["dono"] = 0
	inimigo.hp = inimigo.maxhp
	inimigo.x = pp.x + 10.0 * PPM
	inimigo.y = pp.y
	m.ai_runa = -1
	REGRA.plano_bot(g, m, false, INF)
	confere.call(m.ai_runa == perto, "bot defende ponto com inimigo perto")
	inimigo.x = base1.x
	inimigo.y = base1.y
	lista[perto]["quem"] = inimigo
	m.ai_runa = -1
	REGRA.plano_bot(g, m, false, INF)
	confere.call(m.ai_runa == perto, "bot defende captura em risco")
	lista[perto]["quem"] = null
	inimigo.hp = 0.0
	m.ai_runa = perto
	REGRA.plano_bot(g, m, false, INF)
	confere.call(m.ai_runa == longe, "sem ameaça, bot segura a frente longe da base: %d" % m.ai_runa)
	g.free()

# dez bots jogam sozinhos: disputam runas, ninguém para no vazio
static func _bots(principal, confere: Callable) -> void:
	seed(7)
	var g = _nova(principal)
	g.auto_play = true
	var m = load("res://arena3d/mapa_runas.gd").new()
	var fora := 0
	for k in range(int(45.0 / g.DT)):
		if g.state != "play":
			break
		g.step()
		if k % 30 == 0:
			for o in g.P:
				if o.hp > 0.0 and m.celula((o.x - g.CENTER.x) / PPM, (o.y - g.CENTER.y) / PPM) == " ":
					fora += 1
	var capturas := 0
	for o in g.P:
		capturas += o.runas_capturadas
	confere.call(capturas >= 2, "em 45 s os bots deveriam capturar runas: %d" % capturas)
	confere.call(fora <= 2, "herói parado fora das ilhas: %d vezes" % fora)
	m.free()
	g.free()


static func _mapa(confere: Callable) -> void:
	var m = load("res://arena3d/mapa_runas.gd").new()
	confere.call(m.runas_m.size() == 3 and m.bases_m.size() == 2 and m.spawns().size() == 10, "o mapa tem 3 runas, 2 bases e 10 pontos de nascer")
	confere.call(m.runas_m[1].is_equal_approx(m.runas_m[2] * Vector2(-1, 1)) and m.bases_m[0].is_equal_approx(m.bases_m[1] * Vector2(-1, 1)), "os dois lados do mapa têm de ser espelhados")
	# uma estátua por base: espelhadas, sólidas, longe de onde se nasce, e sem gastar luz da cena
	var es: Array = m.estatuas_m
	confere.call(es.size() == 2 and (es[0] as Vector2).is_equal_approx(es[1] * Vector2(-1, 1)), "uma estátua em cada base, espelhadas")
	confere.call(m.solidos.filter(func(q): return str(q[5]) == "estatua").size() == 2, "a estátua é sólida")
	for e: Vector2 in es:
		confere.call(m.spawns().all(func(p): return e.distance_to(Vector2(p[0], p[1])) > 4.0), "ninguém nasce dentro da estátua")
	var desenho = load("res://arena3d/runas_3d.gd").new()
	desenho.preparar(m)
	var luzes: int = desenho.find_children("*", "Light3D", true, false).size()
	confere.call(luzes == m.runas_m.size(), "só as runas têm luz própria; achei %d" % luzes)
	confere.call(desenho._bases.size() == 2 and desenho._bases[0]["brilho"] != desenho._bases[1]["brilho"], "cada estátua acende na cor do seu time")
	# o loading desenha até o que nasce escondido (anel e feixe da captura): senão a primeira captura engasga
	desenho.ensaiar_captura(true)
	var fora: Array = desenho.find_children("*", "GeometryInstance3D", true, false).filter(func(q): return not q.visible)
	confere.call(fora.is_empty(), "peça das runas fora do ensaio do loading: %s" % str(fora))
	desenho.ensaiar_captura(false)
	confere.call(desenho._runas.all(func(v): return not v["anel"].visible and not v["fio"].visible), "o ensaio do loading deixou a captura acesa")
	desenho.free()
	# pontes: o modelo tem o tamanho exato de "metade_pontes", tábua rente ao chão e nada alto onde se anda
	var cena: Node = (load("res://assets/arena3d/runas/pecas_runas.glb") as PackedScene).instantiate()
	for i in range(0, m.pontes.size(), 2):
		var r: Rect2 = m.pontes[i]["r"]
		var tam := r.size if m.pontes[i]["eixo"] == "x" else Vector2(r.size.y, r.size.x)
		var pts: PackedVector3Array = (cena.find_child("ponte_%d" % (i / 2), true, false) as MeshInstance3D).mesh.get_faces()
		var alto := -9.0
		var caixa := Rect2()
		for p in pts:
			if absf(p.x) < tam.x * 0.5 - 0.1 and absf(p.z) < tam.y * 0.5 - 0.1:
				alto = maxf(alto, p.y)
			caixa = caixa.expand(Vector2(p.x, p.z))
		confere.call(alto > 0.0 and alto < 0.13, "o tabuleiro da ponte fica rente ao chão; achei %.2f m" % alto)
		confere.call(caixa.grow(0.1).encloses(Rect2(-tam * 0.5, tam)), "a ponte %d cobre tudo onde dá para andar; refaça com ferramentas/blender/pecas_runas.py" % (i / 2))
		confere.call(pts.size() / 3 < 5000, "ponte pesada demais: %d triângulos" % (pts.size() / 3))
	cena.free()
	# a beirada natural é só enfeite: pedra, árvore e ruína dela ficam fora de onde se anda
	var visual = load("res://arena3d/mapa_runas.gd").new()
	visual.props_biomas = load("res://arena3d/props_biomas.gd").new()
	visual._beirada()
	var dentro := 0
	for f in visual.props_biomas._filas.values():
		if f["peca"] in ["pende", "raizes"]:
			continue
		for par in f["lista"]:
			var o: Vector3 = (par[0] as Transform3D).origin
			dentro += 1 if visual.anda(visual.celula(o.x, o.z)) else 0
	confere.call(visual.props_biomas._filas.size() > 20, "a beirada tem de ter pedra, mato e árvore")
	confere.call(dentro == 0, "%d peças da beirada caíram onde se anda" % dentro)
	visual.props_biomas.free()
	visual.free()
	var nasc: Array = m.spawns()
	for i in range(5):
		confere.call(Vector2(nasc[i][0], nasc[i][1]).is_equal_approx(Vector2(-nasc[i + 5][0], nasc[i + 5][1])), "nascer %d deveria ser espelhado" % i)
	# as runas em linha reta, com praça aberta em volta: nada sólido até 6 m da pedra
	confere.call(m.runas_m.all(func(r): return absf(r.y - m.runas_m[0].y) < 0.1), "as três runas ficam numa linha reta")
	for r: Vector2 in m.runas_m:
		var aberto := true
		for k in range(48):
			for d in [3.0, 4.5, 6.0]:
				var p: Vector2 = r + Vector2.from_angle(TAU * k / 48.0) * d
				for s in m.solidos:
					aberto = aberto and not Rect2(float(s[0]) - float(s[2]) * 0.5, float(s[1]) - float(s[3]) * 0.5, float(s[2]), float(s[3])).has_point(p)
		confere.call(aberto, "a praça da runa em %s tem de ficar livre" % str(r))
	# distância de cada base às runas, andando pelo chão
	var solidos: Array = m.retangulos_obstaculo(1.0, Vector2.ZERO)
	var livre := func(p: Vector2) -> bool:
		for r in solidos:
			var q: Rect2 = r[0] if r is Array else r
			if q.grow(0.5).has_point(p):
				return false
		return true
	var dist: Array = []
	for lado in range(2):
		dist.append(_andando(Vector2(nasc[lado * 5][0], nasc[lado * 5][1]), livre, m.runas_m))
	for i in range(3):
		confere.call(dist[0][i] > 0 and dist[1][i] > 0, "não dá para andar da base até a runa %d" % i)
	confere.call(absi(dist[0][0] - dist[1][0]) <= 1, "a runa do centro tem de ficar à mesma distância das duas bases: %s" % str(dist))
	confere.call(absi(dist[0][1] - dist[1][2]) <= 2 and absi(dist[0][2] - dist[1][1]) <= 2, "as runas de fora têm de ser justas para os dois times: %s" % str(dist))
	confere.call(dist[0][2] < dist[0][0] and dist[0][0] < dist[0][1], "o caminho é um arco: runa perto da base, runa do centro, runa do outro lado: %s" % str(dist))
	var VAL = load("res://rede/validacao.gd")
	confere.call(VAL.limpar_runa(2, 3) == 2 and [3, -1, 1.0, "1", null].all(func(x): return VAL.limpar_runa(x, 3) == -1), "o anfitrião só aceita clique em runa que existe")
	m.free()


# (em grade de 1 m o caminho do lado espelhado pode dar 1 ou 2 passos a mais)
# passos de 1 m do ponto até perto de cada alvo; 0 = sem caminho
static func _andando(de: Vector2, livre: Callable, alvos: Array) -> Array:
	var ini := Vector2i(roundi(de.x), roundi(de.y))
	var visto := {ini: 0}
	var fila: Array = [ini]
	var k := 0
	while k < fila.size() and fila.size() < 12000:
		var c: Vector2i = fila[k]
		k += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var v: Vector2i = c + d
			if not visto.has(v) and livre.call(Vector2(v)):
				visto[v] = int(visto[c]) + 1
				fila.append(v)
	return alvos.map(func(a):
		var melhor := 0
		for c in visto:
			if Vector2(c).distance_to(a) < 2.0 and (melhor == 0 or visto[c] < melhor):
				melhor = visto[c]
		return melhor)


static func _sala(confere: Callable) -> void:
	var SALA = load("res://rede/sala_personalizada.gd")
	var cfg: Dictionary = SALA.limpar_cfg({"modo": "runas", "capacidade": 10}, [], SALA.padrao("Teste"))
	confere.call(str(cfg["modo"]) == "runas", "a sala deveria aceitar o modo")
	var vagas: Array = SALA.vagas_novas(10)
	for v in vagas:
		v["tipo"] = "bot"
	confere.call(SALA.motivo_nao_iniciar(cfg, vagas, {1: {"pronto": true}}, [1]) == "", "cinco contra cinco pode começar")
	vagas[9]["cor"] = 0
	confere.call(SALA.motivo_nao_iniciar(cfg, vagas, {1: {"pronto": true}}, [1]) != "", "seis num time não pode")
	vagas[9]["cor"] = 2
	confere.call(SALA.motivo_nao_iniciar(cfg, vagas, {1: {"pronto": true}}, [1]) != "", "três cores não pode")
