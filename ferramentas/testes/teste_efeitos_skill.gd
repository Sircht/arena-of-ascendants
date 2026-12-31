extends RefCounted
# Base de efeitos de skill em camadas: confere TODAS as receitas de data/efeitos_skill/, o relógio
# (impacto cai no mesmo passo do dano), a rede, os tetos e o som. Guia: docs/EFEITOS_SKILL.md.

const EFEITOS := preload("res://nucleo/efeitos_skill.gd")


static func rodar(sim) -> Array:
	var p: Array = []
	EFEITOS.limpar_cache()
	for f in DirAccess.get_files_at(EFEITOS.PASTA):
		if f.ends_with(".json") and not f.begins_with("_"):
			for ruim in EFEITOS.conferir(f.trim_suffix(".json")):
				p.append("Efeitos de skill: " + str(ruim))
	# dois lutadores só do teste: não depende da partida que rodou antes
	var P_antes: Array = sim.P
	var fx_antes = sim.fx
	var a = sim.make_team_fighter("daiken", 0, 0)
	var b = sim.make_team_fighter("war", 1, 0)
	a.x = 400.0
	a.y = 400.0
	b.x = 430.0
	b.y = 400.0
	sim.P = [a, b]
	_relogio(sim, p)
	_area(sim, p)
	_niveis_e_cancelar(sim, p)
	_variante(p)
	_rede(sim, p)
	_distorcao(sim, p)
	_desenho(sim, p)
	sim.P = P_antes
	sim.fx = fx_antes
	return p


static func _nova_fx(sim) -> void:
	sim.fx = sim.FX.new()
	sim.fx.skills.registro = []


static func _fases(sim) -> Dictionary:
	var d := {}
	for r in sim.fx.skills.registro:
		if not d.has(r["fase"]):
			d[r["fase"]] = []
		d[r["fase"]].append(float(r["t"]))
	return d


static func _relogio(sim, p: Array) -> void:
	_nova_fx(sim)
	var m = sim.P[0]
	m.hp = m.maxhp
	sim.fx.skill("exemplo/area", m, {"impacto": 0.5, "x": m.x, "y": m.y, "raio_px": 100.0})
	for i in range(60):
		sim.fx.skills.passo(sim, 1.0 / 60.0)
	var f := _fases(sim)
	if absf(float(f.get("preparo", [9.0])[0])) > 0.02:
		p.append("Efeitos de skill: preparo devia sair no começo, saiu em %s" % str(f.get("preparo")))
	for t in f.get("impacto", [9.0]):
		if absf(float(t) - 0.5) > 0.02:
			p.append("Efeitos de skill: impacto fora do instante do golpe (%.3f, devia ser 0,5)" % t)
	if absf(float(f.get("saida", [9.0])[0]) - 0.68) > 0.02:
		p.append("Efeitos de skill: saída devia sair em 0,68 s, saiu em %s" % str(f.get("saida")))
	if not sim.fx.skills.eventos.is_empty():
		p.append("Efeitos de skill: evento terminado ficou na lista")


# área com "efx": efeito de impacto e dano no mesmo passo da simulação, acerto só em quem apanhou
static func _area(sim, p: Array) -> void:
	_nova_fx(sim)
	var areas_antes: Array = sim.areas
	sim.areas = []
	var dt_antes: float = sim.DT
	sim.DT = 1.0 / 30.0
	var m = sim.P[0]
	var alvo = sim.P[1]
	var salvo := [m.x, m.y, m.hp, alvo.x, alvo.y, alvo.hp, alvo.inv, alvo.stun, alvo.kx, alvo.ky]
	m.hp = m.maxhp
	alvo.hp = alvo.maxhp
	alvo.inv = 0.0
	alvo.x = m.x + 30.0
	alvo.y = m.y
	sim.add_area({"o": m, "src": "q", "k": "c", "x": m.x, "y": m.y, "r": 90.0, "delay": 0.3, "dmg": 5.0, "efx": "exemplo/area"})
	var passo_dano := -1
	var passo_efeito := -1
	for i in range(20):
		var hp0: float = alvo.hp
		sim.step_areas()
		if alvo.hp < hp0 and passo_dano < 0:
			passo_dano = i
		var antes: int = sim.fx.skills.registro.size()
		sim.fx.skills.passo(sim, sim.DT)
		for r in sim.fx.skills.registro.slice(antes):
			if r["fase"] == "impacto" and passo_efeito < 0:
				passo_efeito = i
	if passo_dano < 0:
		p.append("Efeitos de skill: a área de teste não deu dano")
	elif passo_dano != passo_efeito:
		p.append("Efeitos de skill: dano no passo %d e impacto visual no passo %d" % [passo_dano, passo_efeito])
	sim.fx.skill_acerto("exemplo/golpe", m, alvo)
	sim.fx.skills.passo(sim, sim.DT)
	if not _fases(sim).has("acerto"):
		p.append("Efeitos de skill: camada de acerto não saiu")
	# receita que não existe volta ao efeito genérico, nunca fica muda
	sim.areas.clear()
	sim.add_area({"o": m, "x": m.x, "y": m.y, "r": 10.0, "delay": 0.1, "efx": "exemplo/nao_existe"})
	if sim.areas[0].has("efx"):
		p.append("Efeitos de skill: receita inexistente devia cair no efeito genérico")
	sim.areas = areas_antes
	sim.DT = dt_antes
	m.x = salvo[0]; m.y = salvo[1]; m.hp = salvo[2]
	alvo.x = salvo[3]; alvo.y = salvo[4]; alvo.hp = salvo[5]; alvo.inv = salvo[6]; alvo.stun = salvo[7]; alvo.kx = salvo[8]; alvo.ky = salvo[9]


static func _niveis_e_cancelar(sim, p: Array) -> void:
	_nova_fx(sim)
	var m = sim.P[0]
	var hp: float = m.hp
	m.hp = m.maxhp
	sim.fx.skill_nivel("exemplo/embalo", m, 0.7)
	sim.fx.skills.passo(sim, 0.1)
	if sim.fx.skills.niveis.size() != 1:
		p.append("Efeitos de skill: camada contínua não ficou ligada")
	sim.fx.skills.passo(sim, 0.4)
	if not sim.fx.skills.niveis.is_empty():
		p.append("Efeitos de skill: camada contínua não apagou sem novo aviso")
	sim.fx.skill("exemplo/area", m, {"impacto": 0.5})
	sim.fx.skills.passo(sim, 0.1)
	sim.fx.skill_cancelar(m)
	sim.fx.skills.registro.clear()
	sim.fx.skills.passo(sim, 1.0)
	if not sim.fx.skills.registro.is_empty():
		p.append("Efeitos de skill: skill cancelada ainda soltou camada")
	# caiu antes do golpe: nada sai do corpo dele
	sim.fx.skill("exemplo/golpe", m, {"impacto": 0.3})
	sim.fx.skills.passo(sim, 0.05)
	m.hp = 0.0
	sim.fx.skills.fila_visual.clear()
	sim.fx.skills.passo(sim, 1.0)
	if not sim.fx.skills.fila_visual.is_empty():
		p.append("Efeitos de skill: lutador caído soltou efeito do corpo")
	for i in range(600):
		sim.fx.skills._enfileirar({"c": {}})
	if sim.fx.skills.fila_visual.size() > EFEITOS.FILA_MAX:
		p.append("Efeitos de skill: fila sem cena 3D cresceu sem teto")
	m.hp = hp
	_nova_fx(sim)


static func _variante(p: Array) -> void:
	var normal: Dictionary = EFEITOS.receita("exemplo/golpe")
	var amp: Dictionary = EFEITOS.receita("exemplo/golpe", "ampliado")
	if normal["impacto"][0]["cor"] == amp["impacto"][0]["cor"] or amp["escala"] <= normal["escala"]:
		p.append("Efeitos de skill: variante não trocou cor e tamanho")


# o convidado recebe o pedido pela lista de efeitos e roda a receita no PC dele; o som não vai duas vezes
static func _rede(sim, p: Array) -> void:
	_nova_fx(sim)
	var rec_sfx = sim.sfx.rec
	sim.fx.rec = []
	sim.sfx.rec = []
	var m = sim.P[0]
	var hp: float = m.hp
	m.hp = m.maxhp
	sim.fx.skill("exemplo/golpe", m, {"impacto": 0.1})
	for i in range(30):
		sim.fx.skill_nivel("exemplo/embalo", m, 0.5)
		sim.fx.skills.passo(sim, 1.0 / 30.0)
	var pedidos := 0
	var niveis := 0
	for e in sim.fx.rec:
		pedidos += 1 if e[0] == "skill" else 0
		niveis += 1 if e[0] == "skill_nivel" else 0
	if pedidos != 1:
		p.append("Efeitos de skill: rede devia levar 1 pedido, levou %d" % pedidos)
	if niveis > 11:
		p.append("Efeitos de skill: intensidade contínua pesa na rede (%d envios em 1 s)" % niveis)
	if not sim.sfx.rec.is_empty():
		p.append("Efeitos de skill: som da receita foi gravado para a rede e tocaria duas vezes")
	var ida = sim.net.enc(sim.fx.rec[0][1], {m: 0})
	sim.fx.rec = null
	var volta = bytes_to_var(var_to_bytes(ida))
	if str(volta[0]) != "exemplo/golpe" or not volta[1] is Dictionary or int(volta[1].get("__f", -1)) != 0:
		p.append("Efeitos de skill: pedido não sobrevive à ida pela rede")
	sim.sfx.rec = rec_sfx
	m.hp = hp
	_nova_fx(sim)


class CenaFalsa extends Node3D:
	var sim
	var corpos: Array = []
	var cam: Camera3D
	var cam_alvo := Vector3.ZERO
	func _mundo(x: float, y: float) -> Vector3:
		return Vector3(x, 0, y) / 24.0
	func _modelo_do_lutador(_m):
		return null


# desenho: cada tipo nasce, corpo escondido não é entregue, tudo volta para a reserva, teto vale
static func _desenho(sim, p: Array) -> void:
	_nova_fx(sim)
	var cena := CenaFalsa.new()
	cena.sim = sim
	sim.add_child(cena)
	for i in range(sim.P.size()):
		var c := Node3D.new()
		cena.add_child(c)
		cena.corpos.append(c)
	var m = sim.P[0]
	var estado: String = sim.state
	var dt_antes: float = sim.DT
	var hp: float = m.hp
	sim.state = "play"
	sim.DT = 1.0 / 30.0
	m.hp = m.maxhp
	cena.cam_alvo = cena._mundo(m.x, m.y)
	var v = load("res://arena3d/vfx_camadas_3d.gd").new()
	cena.add_child(v)
	sim.fx.skill("exemplo/area", m, {"impacto": 0.1, "x": m.x, "y": m.y, "raio_px": 90.0})
	sim.fx.skill("exemplo/golpe", m, {"impacto": 0.1})
	for i in range(8):
		sim.fx.skill_nivel("exemplo/embalo", m, 0.8)
		sim.fx.skills.passo(sim, sim.DT)
		v.atualizar(cena, sim.DT)
	for tipo in ["sprite", "corte", "anel", "particulas", "luz"]:
		if int(v.contagem.get(tipo, 0)) == 0:
			p.append("Efeitos de skill: o desenho não criou camada do tipo " + tipo)
	for i in range(120):
		sim.fx.skills.passo(sim, sim.DT)
		v.atualizar(cena, sim.DT)
	if v.vivos() != 0:
		p.append("Efeitos de skill: %d efeitos ficaram presos na tela" % v.vivos())
	var filhos: int = v.get_child_count()
	for volta in range(60):
		sim.fx.skill("exemplo/area", m, {"impacto": 0.0, "x": m.x, "y": m.y, "raio_px": 90.0})
	sim.fx.skills.passo(sim, sim.DT)
	v.atualizar(cena, sim.DT)
	if v.vivos() > int(EFEITOS.limite("vivos_max", 220.0)) or v.descartadas == 0:
		p.append("Efeitos de skill: teto de efeitos não segurou 60 skills juntas (%d vivos)" % v.vivos())
	if filhos == 0:
		p.append("Efeitos de skill: nós não foram guardados para reaproveitar")
	v.limpar()
	cena.corpos[0].visible = false
	v.contagem.clear()
	sim.fx.skills.fila_visual.clear()
	sim.fx.skill("exemplo/golpe", m, {"impacto": 0.0})
	sim.fx.skills.passo(sim, sim.DT)
	v.atualizar(cena, sim.DT)
	if not v.contagem.is_empty():
		p.append("Efeitos de skill: efeito preso no corpo entregou lutador escondido")
	sim.state = estado
	sim.DT = dt_antes
	m.hp = hp
	cena.free()
	_nova_fx(sim)


# impacto sem hitstop: pausa_s da receita vira distorção no formato da skill
static func _distorcao(sim, p: Array) -> void:
	_nova_fx(sim)
	var m = sim.P[0]
	var alvo = sim.P[1]
	m.hp = m.maxhp
	alvo.hp = alvo.maxhp
	var casos := [["war/basico1", 1], ["sirius/q", 2], ["daiken/onda", 3], ["sirius/centelha", 4]]
	for caso in casos:
		sim.fx.skills.fila_visual.clear()
		if caso[0] == "daiken/onda":
			sim.fx.skill(caso[0], m, {"impacto": 0.0, "x": alvo.x, "y": alvo.y, "raio_px": 90.0})
		else:
			sim.fx.skill_acerto(caso[0], m, alvo)
		sim.fx.skills.passo(sim, 1.0 / 30.0)
		var achou := -1
		for pedido in sim.fx.skills.fila_visual:
			if str(pedido["c"].get("cena", "")).ends_with("distorcao_impacto.tscn"):
				achou = int(pedido["c"]["formato_distorcao"])
				if float(pedido["c"]["tamanho_m"]) > 1.2:
					p.append("Distorção: %s desproporcional, tamanho_m %s" % [caso[0], str(pedido["c"]["tamanho_m"])])
				if caso[0] != "daiken/onda" and Vector2(float(pedido["x"]) - alvo.x, float(pedido["y"]) - alvo.y).length() < 10.0:
					p.append("Distorção: %s grudada no centro do alvo" % caso[0])
		if achou != int(caso[1]):
			p.append("Distorção: %s devia sair no formato %d, saiu %d" % [caso[0], caso[1], achou])
	sim.fx.skills.fila_visual.clear()
	sim.fx.skill("exemplo/area", m, {"impacto": 0.0, "x": m.x, "y": m.y, "raio_px": 90.0})
	sim.fx.skills.passo(sim, 1.0 / 30.0)
	var circulo := false
	for pedido in sim.fx.skills.fila_visual:
		if str(pedido["c"].get("cena", "")).ends_with("distorcao_impacto.tscn") and int(pedido["c"]["formato_distorcao"]) == 0:
			circulo = true
	if not circulo:
		p.append("Distorção: explosão de área devia sair em círculo")
	if sim.fx.hitstop > 0.0:
		p.append("Distorção: hitstop voltou, pausa de %s s" % str(sim.fx.hitstop))
	_nova_fx(sim)
