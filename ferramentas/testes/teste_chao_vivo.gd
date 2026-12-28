extends RefCounted
# Chão das skills: rastro de dash vira uma faixa só, área que fica ganha a mancha dela (vermelha se for do inimigo),
# tudo volta para a reserva no fim e nenhum anel 2D sobra na partida 3D.

const CHAO := preload("res://arena3d/chao_vivo_3d.gd")


static func rodar(sim) -> Array:
	var p: Array = []
	var P_antes: Array = sim.P
	var fx_antes = sim.fx
	var areas_antes: Array = sim.areas
	var a = sim.make_team_fighter("vorana", 0, 0)
	var b = sim.make_team_fighter("arc", 1, 0)
	a.x = 400.0
	a.y = 400.0
	b.x = 430.0
	b.y = 400.0
	sim.P = [a, b]
	sim.fx = sim.FX.new()
	_rastros(sim, a, p)
	_areas(sim, a, b, p)
	_aneis(sim, p)
	sim.P = P_antes
	sim.fx = fx_antes
	sim.areas = areas_antes
	return p


static func _mundo(x: float, y: float) -> Vector3:
	return Vector3(x, 0.0, y) / 24.0


# as três áreas do dash (dano) continuam lá; o desenho é um só e some com elas
static func _rastros(sim, m, p: Array) -> void:
	for heroi in ["vorana", "dk"]:
		var chao = CHAO.new()
		sim.add_child(chao)
		sim.areas = []
		m.dash_preciso = true
		m.dash_destino_x = m.x + 120.0
		m.dash_destino_y = m.y
		sim.SK[heroi].shift(sim, m, 0.0)
		m.dash = 0.0
		if sim.areas.size() < 2:
			p.append("Chão das skills: o rastro de %s devia ter várias áreas de dano, tem %d" % [heroi, sim.areas.size()])
		for a in sim.areas:
			if not a.has("trilha") or a["trilha"] != sim.areas[0]["trilha"]:
				p.append("Chão das skills: área do rastro de %s fora da faixa" % heroi)
		chao.atualizar(sim, _mundo, 0.1)
		if chao._trilhas.size() != 1 or not chao._manchas.is_empty():
			p.append("Chão das skills: rastro de %s devia ser uma faixa, virou %d e %d manchas" % [heroi, chao._trilhas.size(), chao._manchas.size()])
		sim.areas = []
		chao.atualizar(sim, _mundo, 0.1)
		if not chao._trilhas.is_empty() or chao._rastros_livres.size() != 1:
			p.append("Chão das skills: a faixa de %s não voltou para a reserva" % heroi)
		chao.free()


static func _areas(sim, a, b, p: Array) -> void:
	var chao = CHAO.new()
	sim.add_child(chao)
	var verde := Color(0.55, 1.0, 0.45)
	for dono in [a, b]:
		var inimigo: bool = dono.team != sim.visao_time()
		sim.areas = []
		sim.add_area({"o": dono, "src": "r", "k": "c", "x": 420.0, "y": 400.0, "r": 90.0, "delay": 0.5, "dur": 3.0, "dmg": 0.0, "col": verde})
		chao.atualizar(sim, _mundo, 0.1)
		var avisa: bool = not chao._manchas.is_empty() and chao._manchas[0]["no"].visible
		if avisa == inimigo:
			p.append("Chão das skills: antes do golpe, a área %s" % ("inimiga devia ficar com o aviso vermelho" if inimigo else "própria devia aparecer no chão"))
		sim.areas[0]["t"] = 1.0
		chao.atualizar(sim, _mundo, 0.1)
		var cor: Color = chao._manchas[0]["mat"].get_shader_parameter("cor")
		if not chao._manchas[0]["no"].visible or (cor == CHAO.PERIGO) != inimigo:
			p.append("Chão das skills: beira com a cor errada (inimigo: %s)" % inimigo)
		sim.areas = []
		chao.atualizar(sim, _mundo, 0.1)
		if chao._manchas[0]["no"].visible:
			p.append("Chão das skills: a mancha ficou depois da área")
	if chao._manchas.size() != 1:
		p.append("Chão das skills: a mancha não foi reaproveitada (%d)" % chao._manchas.size())
	chao.free()


static func _aneis(sim, p: Array) -> void:
	for tres_d in [true, false]:
		sim.fx = sim.FX.new()
		sim.fx.render3d = tres_d
		sim.fx.ring(400.0, 400.0, 80.0, Color.WHITE, 0.4)
		if sim.fx.rings.is_empty() != tres_d or sim.fx.skills.fila_visual.is_empty() == tres_d:
			p.append("Chão das skills: anel no lugar errado (partida 3D: %s)" % tres_d)
