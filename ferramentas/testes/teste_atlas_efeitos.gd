extends RefCounted
# Efeitos do Atlas (data/efeitos_skill/atlas.json): toda chave usada no código tem receita, todo osso
# citado existe no modelo, e cada skill real solta o impacto no instante que o balance.json manda.

const EFEITOS := preload("res://nucleo/efeitos_skill.gd")
const SK := preload("res://herois/skills_atlas.gd")


static func rodar(sim) -> Array:
	var p: Array = []
	EFEITOS.limpar_cache()
	var fonte := FileAccess.get_file_as_string("res://herois/skills_atlas.gd")
	for chave in ["basico1", "basico2", "basico3", "q", "e", "e_pilar", "r", "shift", "shift_pega", "shift_bate",
			"shift_bate_forte", "shift_parede", "placa", "passo", "passo_marcha"]:
		if not EFEITOS.existe("atlas/" + chave):
			p.append("Atlas efeitos: falta a receita atlas/" + chave)
	var achar := RegEx.create_from_string("\"atlas/([a-z_0-9]+)\"")
	for r in achar.search_all(fonte):
		if not EFEITOS.existe("atlas/" + r.get_string(1)):
			p.append("Atlas efeitos: o código chama atlas/%s, que não existe" % r.get_string(1))
	if fonte.contains("brom_"):
		p.append("Atlas efeitos: ainda usa som emprestado do Brom")
	_ossos(p)
	_tempos(sim, p)
	return p


static func _ossos(p: Array) -> void:
	for arquivo in ["atlas", "atlas_alpha", "atlas_beta"]:
		var no: Node = load("res://assets/atlas/3d/%s.glb" % arquivo).instantiate()
		var esq: Skeleton3D = no.find_children("*", "Skeleton3D", true, false)[0]
		for sk in EFEITOS.arquivo("atlas")["skills"]:
			var r := EFEITOS.receita("atlas/" + sk)
			for fase in EFEITOS.FASES:
				for c in r[fase]:
					if c.has("osso") and esq.find_bone(str(c["osso"])) < 0:
						p.append("Atlas efeitos: %s pede o osso '%s', que não existe em %s" % [sk, c["osso"], arquivo])
		no.free()


# chama cada skill de verdade e confere a fase e o instante do que foi agendado
static func _tempos(sim, p: Array) -> void:
	var P_antes: Array = sim.P
	var fx_antes = sim.fx
	var areas_antes: Array = sim.areas
	var paredes_antes: Array = sim.walls
	var m = sim.make_team_fighter("atlas", 0, 0)
	m.x = 400.0
	m.y = 400.0
	sim.P = [m]
	sim.areas = []
	sim.walls = []
	var B: Dictionary = sim.sk(m, "b")
	var casos := [
		["basico1", func(): SK.basico(sim, m), float(B["atraso"])],
		["basico2", func(): SK.basico(sim, m), float(B["atraso"])],
		["basico3", func(): SK.basico(sim, m), float(B["atraso_final"])],
		["q", func(): SK.q_orbita(sim, m), float(sim.sk(m, "q")["atraso"])],
		["e", func(): SK.e_pilares(sim, m), float(sim.sk(m, "e")["palma_atraso"])],
		["r", func(): SK.r_firmamento(sim, m), float(sim.sk(m, "r")["canalizacao"])],
		["shift", func(): SK.shift(sim, m, 0.0), 0.0]]
	for caso in casos:
		sim.fx = fx_antes.get_script().new()
		(caso[1] as Callable).call()
		var ev: Array = sim.fx.skills.eventos.filter(func(e): return e["chave"] == "atlas/" + caso[0])
		if ev.is_empty():
			p.append("Atlas efeitos: %s não disparou a própria receita" % caso[0])
		elif absf(float(ev[0]["imp"]) - float(caso[2])) > 0.001:
			p.append("Atlas efeitos: impacto de %s em %.2f s, a skill bate em %.2f s" % [caso[0], ev[0]["imp"], caso[2]])
		if caso[0] == "e":
			var n: int = sim.fx.skills.eventos.filter(func(e): return e["chave"] == "atlas/e_pilar").size()
			if n != int(sim.sk(m, "e")["blocos"]):
				p.append("Atlas efeitos: %d pilares com efeito, a skill levanta %d" % [n, int(sim.sk(m, "e")["blocos"])])
	sim.P = P_antes
	sim.fx = fx_antes
	sim.areas = areas_antes
	sim.walls = paredes_antes
