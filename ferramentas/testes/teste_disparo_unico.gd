extends RefCounted
# Regressão real por classe/skill: executa o código de skills, testa id, lista
# de apresentação, reentrada, retorno, snapshot repetido e fim/limpeza.
const REG := preload("res://nucleo/projeteis.gd")

static func rodar(sim) -> Array:
	var problemas: Array = []
	var salvo_p: Array = sim.P
	var salvo_proj: Array = sim.proj
	var salvo_areas: Array = sim.areas
	var salvo_walls: Array = sim.walls
	var salvo_traps: Array = sim.traps
	var salvo_fx = sim.fx
	var salvo_reg = sim.proj_visual
	var salvo_obs: Array = sim.obstacles
	var salvo_tiro: Array = sim.obstacles_tiro
	var salvo_state: String = sim.state
	var salvo_mode: String = sim.mode
	var salvo_role: String = sim.net.role
	var salvo_match: bool = sim.net.in_match
	sim.state = "play"
	sim.mode = "1x1"
	sim.obstacles = []
	sim.obstacles_tiro = []
	var casos := [
		["arc", "b", "_disparar", 1], ["arc", "q", "q_pierce", 1], ["arc", "e", "e_trap", 0], ["arc", "r", "r_rain", 0],
		["mag", "b", "basic_shard", 0], ["mag", "q", "q_lance", 1], ["mag", "e", "e_wall", 0], ["mag", "r", "r_zero", 0],
		["dk", "b", "basic_orbs", 1], ["dk", "q", "q_chain", 1], ["dk", "e", "e_rift", 0], ["dk", "r", "r_eclipse", 0],
		["ves", "b", "basico", 0], ["ves", "q", "q_corte_x", 0], ["ves", "e", "e_marca", 0], ["ves", "r", "r_danca", 0],
		["aion", "b", "basico", 1], ["aion", "q", "q_corte", 1], ["aion", "e", "e_bolha", 0], ["aion", "r", "r_fim_das_eras", 0],
		["aion", "q_ampliado", "q_corte", 1], ["aion", "e_ponteiro", "_e_arremesso", 1], ["arc", "s", "shift", 1]
	]
	for caso in casos:
		sim.proj_visual = REG.new()
		sim.fx = sim.FX.new()
		sim.proj = []
		sim.areas = []
		sim.walls = []
		sim.traps = []
		sim.gtime += sim.DT
		var m = sim.make_fighter(caso[0], sim.CENTER.x - 120, false)
		var alvo = sim.make_fighter("war", sim.CENTER.x + 60, true)
		m.y = sim.CENTER.y
		alvo.y = m.y
		m.ax = alvo.x
		m.ay = alvo.y
		m.f = 0.0
		m.mira_f = 0.0
		m.team = 0
		alvo.team = 1
		m.ult = 100.0
		m.mods = {"projeteis": 3, "orbes_extra": 2}
		sim.P = [m, alvo]
		if caso[1] == "q_ampliado":
			m.aion_areia = 5
		if caso[1] == "e_ponteiro":
			m.aion_forma = 1
		var skill = sim.SK[caso[0]]
		if caso[2] in ["_disparar", "shift"]:
			skill.call(caso[2], sim, m, 0.0)
		else:
			skill.call(caso[2], sim, m)
		var nome := "%s/%s" % [caso[0], caso[1]]
		var esperado: int = caso[3]
		sim.proj_visual.atualizar(sim.proj, 0.0, 0.18)
		var qtd: int = sim.proj.size()
		var qtd_fx: int = sim.proj_visual.visuais().size()
		print("DISPARO ", nome, " proj=", qtd, " vfx=", qtd_fx, " esperado=", esperado)
		if qtd != esperado or qtd_fx != esperado:
			problemas.append(nome + ": contagem inicial incorreta")
			continue
		if esperado == 0:
			continue
		var p: Dictionary = sim.proj[0]
		var id: int = p["id"]
		if sim.proj_visual.textura(p["pele"], true) == null or sim.proj_visual.textura(p["pele"], false) == null:
			problemas.append(nome + ": atlas de equipe ausente")
		# Simula reentrada pelo outro ponto de entrada do código no MESMO ataque.
		sim.shoot(m, {}, m.f, {}, str(p["src"]))
		sim.spawn_proj(m, m.f, 500.0, 200.0, 5.0, 1.0, {"src": p["src"]})
		if sim.proj.size() != 1 or sim.proj[0]["id"] != id:
			problemas.append(nome + ": reentrada criou outro projétil")
		var snap: Array = sim.proj_visual.unicos([p, p.duplicate(true)])
		sim.proj_visual.atualizar(snap, 0.0, 0.18)
		if snap.size() != 1 or sim.proj_visual.visuais().size() != 1:
			problemas.append(nome + ": snapshot repetido criou outro visual")
		# Convidado não pode criar disparo, mesmo com entrada direta.
		sim.gtime += sim.DT
		sim.spawn_proj(m, m.f, 500.0, 200.0, 5.0, 1.0, {"src": p["src"], "id_ativacao": p["id_ativacao"]})
		if sim.proj.size() != 1:
			problemas.append(nome + ": callback atrasado reutilizou id")
		sim.net.role = "client"
		sim.net.in_match = true
		sim.gtime += sim.DT
		sim.spawn_proj(m, m.f, 500.0, 200.0, 5.0, 1.0, {"src": p["src"]})
		sim.net.role = salvo_role
		sim.net.in_match = salvo_match
		if sim.proj.size() != 1:
			problemas.append(nome + ": convidado criou projétil local")
		if caso[1] == "q_ampliado":
			# Força fim de alcance e verifica continuidade, inclusive o id.
			p["dist"] = p["rng"]
			sim.step_proj()
			if sim.proj.size() != 1 or sim.proj[0]["id"] != id or sim.proj[0].get("aion_volta", true):
				problemas.append(nome + ": retorno criou outro id ou não voltou")
		sim.proj_visual.encerrar(p)
		sim.proj.clear()
		sim.proj_visual.atualizar([], 0.0, 0.18)
		if sim.proj_visual.visuais().size() != 1 or not sim.proj_visual.visuais()[0].has("idade"):
			problemas.append(nome + ": erosão não foi uma transição exclusiva")
		sim.proj_visual.atualizar([], 0.2, 0.18)
		if not sim.proj_visual.visuais().is_empty() or not sim.proj_visual.unicos([p]).is_empty():
			problemas.append(nome + ": reaparição/visual fantasma após erosão")
		sim.gtime += sim.DT
		sim.spawn_proj(m, m.f, 500.0, 200.0, 5.0, 1.0, {"src": p["src"]})
		if sim.proj.size() != 1 or sim.proj[0]["id"] == id:
			problemas.append(nome + ": nova ativação não recebeu novo id")
	sim.P = salvo_p
	sim.proj = salvo_proj
	sim.areas = salvo_areas
	sim.walls = salvo_walls
	sim.traps = salvo_traps
	sim.fx = salvo_fx
	sim.proj_visual = salvo_reg
	sim.obstacles = salvo_obs
	sim.obstacles_tiro = salvo_tiro
	sim.state = salvo_state
	sim.mode = salvo_mode
	sim.net.role = salvo_role
	sim.net.in_match = salvo_match
	return problemas
