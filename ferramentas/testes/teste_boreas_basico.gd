extends RefCounted
# Básico do Boreas: não é tiro em linha. O gelo nasce no ponto clicado, demora um instante
# (conjuração), explode em área e a passiva Ritmo Glacial acelera cada ataque seguido.
# Números em data/balance.json -> mag -> skills -> b.

const STEP := 1.0 / 30.0


static func _lutador(sim, cls: String, team: int, x: float, y: float):
	var m = sim.make_team_fighter(cls, team, 0)
	m.x = x
	m.y = y
	m.peer = 99
	return m


static func _limpar(sim) -> void:
	sim.areas = []
	sim.proj = []
	sim.walls = []
	sim.gtime += sim.DT


# um ataque do zero: devolve a área criada (ou {} se nada nasceu)
static func _atacar(sim, m) -> Dictionary:
	sim.gtime += sim.DT
	m.cd["b"] = 0.0
	m.lock = 0.0
	var antes: int = sim.areas.size()
	sim.SK["mag"].basic_shard(sim, m)
	return sim.areas[-1] if sim.areas.size() > antes else {}


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Básico do Boreas: " + s)
	var salvo := {}
	for k in ["P", "areas", "proj", "walls", "obstacles", "obstacles_tiro", "state", "mode", "DT", "fx"]:
		salvo[k] = sim.get(k)
	sim.state = "play"
	sim.mode = "1x1"
	sim.DT = STEP
	sim.obstacles = []
	sim.obstacles_tiro = []
	sim.fx = sim.FX.new()
	var c: Vector2 = sim.CENTER
	var S: Dictionary = sim.BAL["mag"]["skills"]["b"]
	var alcance := float(S["alcance"])
	var m = _lutador(sim, "mag", 0, c.x, c.y)
	var no_meio = _lutador(sim, "war", 1, c.x + 90.0, c.y)
	var no_ponto = _lutador(sim, "war", 1, c.x + 200.0, c.y)
	var vizinho = _lutador(sim, "war", 1, c.x + 200.0, c.y + float(S["raio"]))
	sim.P = [m, no_meio, no_ponto, vizinho]

	# a passiva aparece na faixa embaixo da vida (interface/barra_vida.gd), nunca em cima do rosto
	m.boreas_ritmo = 3
	var pas: Dictionary = sim.BARRA_VIDA.passiva(sim, m, sim.BARRA_VIDA.cfg(sim.UI.nome_cfg()))
	if int(pas.get("atual", 0)) != 3 or int(pas.get("maximo", 0)) != int(S["ritmo_max"]):
		falha.call("faixa da passiva não acompanha o Ritmo Glacial (%s)" % str(pas))
	m.boreas_ritmo = 0

	# 1) nasce onde clicou, sem projétil
	_limpar(sim)
	m.ax = no_ponto.x
	m.ay = no_ponto.y
	var a := _atacar(sim, m)
	if not sim.proj.is_empty():
		falha.call("ainda cria projétil em linha")
	if a.is_empty():
		falha.call("não criou o gelo no chão")
		_devolver(sim, salvo)
		return problemas
	if Vector2(a["x"], a["y"]).distance_to(Vector2(m.ax, m.ay)) > 1.0:
		falha.call("gelo caiu em %s, clique em %s" % [Vector2(a["x"], a["y"]), Vector2(m.ax, m.ay)])

	# 2) só machuca depois da conjuração; pega quem está na área e não quem está no caminho
	var vidas := [no_meio.hp, no_ponto.hp, vizinho.hp]
	var passos := int(floor(float(a["delay"]) / STEP)) - 1
	for i in range(passos):
		sim.step_areas()
	if no_ponto.hp < vidas[1]:
		falha.call("machucou antes de terminar a conjuração")
	for i in range(4):
		sim.step_areas()
	if no_meio.hp < vidas[0]:
		falha.call("acertou quem estava no caminho: ainda se comporta como tiro em linha")
	if no_ponto.hp >= vidas[1]:
		falha.call("não machucou quem estava no ponto clicado")
	if vizinho.hp >= vidas[2]:
		falha.call("não explodiu em área")
	if absf(no_ponto.cold - float(S["frio"])) > 0.01:
		falha.call("devia aplicar %s de Frio, aplicou %s" % [S["frio"], no_ponto.cold])

	# 3) clique longe demais: cai no limite do alcance, na direção do mouse
	_limpar(sim)
	m.ax = m.x + alcance * 2.0
	a = _atacar(sim, m)
	if absf(Vector2(a["x"] - m.x, a["y"] - m.y).length() - alcance) > 1.0:
		falha.call("clique fora do alcance não parou no limite")

	# 4) passiva: cada ataque seguido conjura e recarrega mais rápido, até o teto
	_limpar(sim)
	m.boreas_ritmo = 0
	m.boreas_ritmo_t = 0.0
	var teto := int(S["ritmo_max"])
	var tempos: Array = []
	var recargas: Array = []
	for i in range(teto + 3):
		tempos.append(float(_atacar(sim, m)["delay"]))
		recargas.append(float(m.cd["b"]))
	for i in range(1, teto + 1):
		if tempos[i] >= tempos[i - 1] or recargas[i] >= recargas[i - 1]:
			falha.call("ataque seguido número %d não ficou mais rápido" % (i + 1))
	if absf(tempos[teto + 2] - tempos[teto]) > 0.0001:
		falha.call("passiva passou do teto de %d" % teto)
	if absf(tempos[0] - float(S["atraso"])) > 0.0001:
		falha.call("primeiro ataque já saiu acelerado")
	print("BOREAS conjuração %.2f s -> %.2f s, intervalo %.2f s -> %.2f s" % [tempos[0], tempos[teto], recargas[0], recargas[teto]])

	# 5) parar de atacar zera o ritmo (pelo passo normal do jogo)
	m.fire = false
	for i in range(int(float(S["ritmo_janela"]) / STEP) + 2):
		sim.upd(m, STEP)
	if m.boreas_ritmo != 0:
		falha.call("parou de atacar e o ritmo não zerou")
	# a janela aguenta o intervalo mais lento: quem segura o botão nunca perde o ritmo sozinho
	if float(S["ritmo_janela"]) <= float(S["recarga"]):
		falha.call("janela do ritmo menor que a recarga: a passiva nunca acumula")

	# 6) segurando o botão pelo passo do jogo: ataca sozinho e acumula
	_limpar(sim)
	m.fire = true
	m.cd["b"] = 0.0
	m.lock = 0.0
	for i in range(90):
		sim.gtime += STEP
		sim.upd(m, STEP)
		sim.step_areas()
	if m.boreas_ritmo < 3:
		falha.call("3 s segurando o botão acumularam só %d de ritmo" % m.boreas_ritmo)
	m.fire = false

	# 7) Muralha de Gelo perde vida com o básico, não some de uma vez
	_limpar(sim)
	m.ax = c.x + 150.0
	m.ay = c.y - 80.0
	sim.walls = [{"x": m.ax, "y": m.ay, "r": 15.0, "hp": 280.0, "t": 3.0}]
	_atacar(sim, m)
	for i in range(20):
		sim.step_areas()
	if sim.walls[0]["hp"] <= 0.0 or sim.walls[0]["hp"] >= 280.0:
		falha.call("bloco da Muralha ficou com %s de vida (devia só perder uma parte)" % sim.walls[0]["hp"])

	# 8) cartas de tiro que ainda fazem sentido: tamanho e alcance
	_limpar(sim)
	m.ax = m.x + alcance * 3.0
	m.ay = m.y
	m.mods = {"tamanho_projetil": 0.4, "alcance": 0.4}
	a = _atacar(sim, m)
	if absf(float(a["r"]) - float(S["raio"]) * 1.4) > 0.1:
		falha.call("carta de tamanho não aumentou a explosão")
	if Vector2(a["x"] - m.x, a["y"] - m.y).length() < alcance * 1.3:
		falha.call("carta de alcance não deixou mirar mais longe")
	m.mods = {}

	# 9) o ritmo vai para o convidado pela rede, e renascer zera
	if not "boreas_ritmo" in sim.net.fields():
		falha.call("ritmo fora do snapshot da rede")
	m.boreas_ritmo = 4
	m.boreas_ritmo_t = 1.0
	sim.respawn(m)
	if m.boreas_ritmo != 0:
		falha.call("renasceu com o ritmo da vida anterior")

	# 10) a mira na tela mostra área, não linha
	if str(S.get("indicador", "")) != "area":
		falha.call("indicador de mira devia ser area")

	_devolver(sim, salvo)
	if problemas.is_empty():
		print("   básico do Boreas: nasce no clique, área, Frio e Ritmo Glacial ok")
	return problemas


static func _devolver(sim, salvo: Dictionary) -> void:
	for k in salvo:
		sim.set(k, salvo[k])
