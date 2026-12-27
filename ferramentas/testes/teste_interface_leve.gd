extends RefCounted
# Atalhos de desenho da partida (main.gd e interface/indicadores.gd): o resultado na tela tem de ser o mesmo
# da conta direta, e só pode ser pulado o que cai todo fora da tela.

const IND := preload("res://interface/indicadores.gd")
const UI := preload("res://interface/ui.gd")


static func rodar(principal) -> Array:
	var problemas: Array = []
	_malha(problemas)
	_fora_da_tela(principal, problemas)
	if UI.heroi_icones("war") != UI.icones_cfg()["herois"]["war"]:
		problemas.append("Interface leve: ícones guardados do herói diferentes do arquivo")
	return problemas


# anéis pelo caminho rápido, duas vezes (a segunda sai do que ficou guardado), contra a conta ponto a ponto
static func _malha(problemas: Array) -> void:
	for volta in range(2):
		var k := IND.Malha.new()
		var pts := PackedVector2Array()
		var idx := PackedInt32Array()
		for caso in [[Vector2(300, 200), 10.0, 60.0, 0.0, TAU, 64], [Vector2(-40, 7), 0.0, 33.0, 0.7, 1.9, 20]]:
			var c: Vector2 = caso[0]
			var n: int = caso[5]
			k.anel(c, caso[1], caso[2], caso[3], caso[4], Color.RED, Color.BLUE, n)
			var i0 := pts.size()
			for r: float in [caso[1], caso[2]]:
				for i in n + 1:
					pts.append(c + Vector2.from_angle(caso[3] + caso[4] * i / n) * r)
			for i in n:
				idx.append_array([i0 + i, i0 + i + 1, i0 + n + 1 + i, i0 + i + 1, i0 + n + 2 + i, i0 + n + 1 + i])
		var pior := 0.0
		for i in mini(pts.size(), k.pts.size()):
			pior = maxf(pior, pts[i].distance_to(k.pts[i]))
		if k.pts.size() != pts.size() or pior > 0.001 or k.idx != idx or k.cols.size() != pts.size():
			problemas.append("Interface leve: anel de decal diferente da conta direta (volta %d, erro %.4f)" % [volta, pior])


# câmera de mentira: 1 px da simulação = 1 px da tela, com o canto da tela em (0, 0)
static func _fora_da_tela(principal, problemas: Array) -> void:
	var g = load("res://main.gd").new()
	g.headless = true
	principal.get_tree().root.add_child(g)
	g.set_process(false)
	g.proj3d = func(x: float, y: float, _alt: float) -> Vector2: return Vector2(x, y)
	g.scr_off = Vector2.ZERO
	g.scr_size = Vector2(960, 600)
	for caso in [[Vector2(480, 300), 50.0, true], [Vector2(-80, 300), 100.0, true], [Vector2(-900, 300), 100.0, false],
			[Vector2(-900, 300), 950.0, true], [Vector2(480, 1200), 200.0, false]]:
		if g.na_tela_chao(caso[0].x, caso[0].y, caso[1]) != caso[2]:
			problemas.append("Interface leve: área em %s com raio %d devia %s" % [caso[0], caso[1], "aparecer" if caso[2] else "ser pulada"])
	_visao_no_desenho(g, problemas)
	g.free()


static func _visao_no_desenho(g, problemas: Array) -> void:
	g.render3d = true
	g.mode = "ffa"
	g.state = "play"
	g.P = [g.make_team_fighter("war", 0, 0), g.make_team_fighter("atlas", 1, 0)]
	var rival = g.P[1]
	for m in g.P:
		m.x = 100.0
		m.y = 100.0
	g.los_mapa = func(_time, o): return o.x < 150.0
	g.ancora_pose = func(o): return Vector2(o.x, o.y)
	g._desenhando_luta = true
	g._time_desenho = 0
	if not g.seen_by(0, rival) or g.ancora_vida(rival) != Vector2(100, 100):
		problemas.append("Interface leve: rival ou âncora incorreta")
	if not g.ponto_visto_por(0, 100, 100) or g.ponto_visto_por(0, 200, 100):
		problemas.append("Interface leve: a sonda reutilizou a posição anterior")
	g._desenhando_luta = false
	rival.x = 200.0
	if g.seen_by(0, rival) or g.ancora_vida(rival) != Vector2(200, 100):
		problemas.append("Interface leve: a simulação usou a visão do desenho")
