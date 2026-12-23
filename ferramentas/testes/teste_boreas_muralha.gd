extends RefCounted
# Muralha de Gelo do Boreas (E): o que aparece tem que ser onde ela barra, de qualquer ângulo,
# e refazer o visual não pode mudar a luta. Desenho: assets/mag/efeitos/muralha_gelo.gd.

const MURALHA := preload("res://assets/mag/efeitos/muralha_gelo.gd")
const PPM := 24.0


static func rodar(sim) -> Array:
	var p: Array = []
	var falha := func(s: String): p.append("Muralha do Boreas: " + s)
	var salvo := {}
	for k in ["P", "walls", "state", "mode", "DT", "fx"]:
		salvo[k] = sim.get(k)
	sim.state = "play"
	sim.mode = "1x1"
	sim.walls = []
	sim.fx = sim.FX.new()
	var S: Dictionary = sim.BAL["mag"]["skills"]["e"]
	var m = sim.make_team_fighter("mag", 0, 0)
	m.x = sim.CENTER.x
	m.y = sim.CENTER.y
	sim.P = [m]
	var mundo := func(x: float, y: float) -> Vector3: return Vector3(x / PPM, 0.0, y / PPM)
	for ang in [0.0, 0.8, PI * 0.5]:
		sim.walls = []
		m.f = ang
		m.ax = m.x + cos(ang) * 100.0
		m.ay = m.y + sin(ang) * 100.0
		m.cd["e"] = 0.0
		sim.SK["mag"].e_wall(sim, m)
		if sim.walls.size() != int(S["blocos"]):
			falha.call("devia ter %d blocos, tem %d" % [int(S["blocos"]), sim.walls.size()])
			continue
		for w in sim.walls:
			if absf(float(w["hp"]) - float(S["vida_bloco"])) > 0.01 or absf(float(w["t"]) - float(S["duracao"])) > 0.01 or float(w["r"]) != 15.0:
				falha.call("vida, duração ou tamanho do bloco mudou")
		var no := MURALHA.new()
		no.sincronizar(sim.walls, mundo, 0.0)
		var inteira: int = no.cristais_em_pe()
		if inteira != 0:
			falha.call("a parede já nasce pronta em vez de subir do chão")
		for w in sim.walls:
			w["t"] = float(S["duracao"]) - 1.0
		no.sincronizar(sim.walls, mundo, 0.1)
		inteira = no.cristais_em_pe()
		if inteira < sim.walls.size() * 4:
			falha.call("poucos cristais em pé: %d" % inteira)
		for w in sim.walls:
			var perto := false
			for c in no.posicoes():
				if (c as Vector3).distance_to(mundo.call(float(w["x"]), float(w["y"]))) < 0.3:
					perto = true
			if not perto:
				falha.call("bloco que barra sem cristal em cima (ângulo %.1f)" % ang)
		# bloco quase quebrando perde lascas; bloco quebrado some e os outros ficam
		sim.walls[0]["hp"] = float(S["vida_bloco"]) * 0.2
		no.sincronizar(sim.walls, mundo, 0.1)
		if no.cristais_em_pe() >= inteira:
			falha.call("bloco machucado continua igual ao inteiro")
		sim.walls.remove_at(0)
		no.sincronizar(sim.walls, mundo, 0.1)
		if no.cristais_em_pe() != inteira / int(S["blocos"]) * (int(S["blocos"]) - 1):
			falha.call("quebrar um bloco devia sumir só com ele")
		no.sincronizar([], mundo, 0.1)
		if no.cristais_em_pe() != 0:
			falha.call("a parede acabou e sobrou cristal")
		no.free()
	for ev in sim.fx.vfx3d_fila:
		if str(ev.get("nome", "")) == "T_Thalion_MuralhadeGelo":
			falha.call("o desenho antigo, atravessado, ainda aparece")
			break
	for k in salvo:
		sim.set(k, salvo[k])
	return p
