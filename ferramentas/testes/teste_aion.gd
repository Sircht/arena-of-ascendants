extends RefCounted
# Testes do Aion jogável (herois/skills_aion.gd): passiva Última Hora e Areia,
# básico Ponteiro com onda no 3º acerto, Q que atravessa e volta com Areia cheia,
# E Bolha de Duração pausando recarga, R Fim das Eras com canalização interrompível,
# congelamento e dano no fim, SHIFT Passo Anterior com histórico do anfitrião,
# seleção solo e da sala, bot usando as skills e campos novos na rede.
# Devolve a lista de problemas (vazia = tudo certo).

const STEP := 1.0 / 30.0
const VAL := preload("res://rede/validacao.gd")


# um passo da simulação sem entrada do jogador nem bot: upd de todos + áreas + projéteis
static func _passo(sim, segundos: float) -> void:
	for i in range(int(segundos / STEP)):
		sim.gtime += STEP
		for m in sim.P:
			if m.hp > 0.0:
				sim.upd(m, STEP)
			m.pq = false
			m.pe = false
			m.pr = false
			m.ps = false
			m.pf = false
		sim.step_areas()
		sim.step_proj()


static func _lutador(sim, cls: String, team: int, x: float, y: float):
	var m = sim.make_team_fighter(cls, team, 0)
	m.x = x
	m.y = y
	m.ax = x + 200.0
	m.ay = y
	m.f = 0.0
	m.mx = 0.0
	m.my = 0.0
	m.peer = 99   # fora do alcance do bot: o teste manda nele
	return m


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Aion: " + s)
	var estado_antes: String = sim.state
	var mode_antes: String = sim.mode
	sim.mode = "1x1"
	sim.state = "play"
	sim.DT = STEP
	sim.areas.clear()
	sim.proj.clear()
	sim.walls.clear()

	# ---- registro, arte, emotes, modelo e rede
	if not "aion" in sim.ORDER or not sim.SK.has("aion"):
		falha.call("aion não está em ORDER/SK (herois/herois.gd + balance.json)")
	if not FileAccess.file_exists("res://assets/aion/selecao.png"):
		falha.call("falta assets/aion/selecao.png")
	for emocao in ["feliz", "rindo", "chorando", "bravo", "chocado", "provocacao"]:
		if not FileAccess.file_exists("res://assets/emotes/aion/%s.png" % emocao):
			falha.call("falta emote assets/emotes/aion/%s.png" % emocao)
	var h3 = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))
	if not h3 is Dictionary or not h3.has("aion"):
		falha.call("data/herois_3d.json sem bloco aion")
	elif not FileAccess.file_exists(str(h3["aion"].get("modelo", ""))):
		falha.call("modelo do Aion não existe no caminho do herois_3d.json")
	if not VAL.escolha_valida("cls", "aion", sim.ORDER):
		falha.call("validação de rede recusou cls aion")
	if str(sim.net.VERSION) != "aoa-lan-12":
		falha.call("VERSION da rede não subiu para aoa-lan-12")
	var campos: Array = sim.net.fields()
	if not "aion_areia" in campos or not "aion_marcado_t" in campos or not "aion_forma" in campos:
		falha.call("campos do Aion fora do snapshot da rede")
	# seleção solo aceita o Aion (sem cartão EM BREVE)
	sim.sel_phase = "pick"
	sim.my_cls = "war"
	sim.UIS.choose(sim, "aion")
	if sim.my_cls != "aion":
		falha.call("seleção solo não escolheu o Aion")

	# ---- cena base: Aion no centro, inimigo na frente, aliado e 2º inimigo de reserva
	var c: Vector2 = sim.CENTER
	var aion = _lutador(sim, "aion", 0, c.x, c.y)
	var foe = _lutador(sim, "war", 1, c.x + 55.0, c.y)
	var foe2 = _lutador(sim, "brom", 1, c.x + 170.0, c.y)
	var ally = _lutador(sim, "mag", 0, c.x + 55.0, c.y + 60.0)
	sim.P = [aion, foe, foe2, ally]

	# ---- passiva: marca o visível mais perto e acerto no marcado gera Areia
	aion.set_meta("aion_proxima_marca", sim.gtime - 1.0)
	_passo(sim, STEP * 2.0)
	if sim.SK["aion"].marcado(sim, aion) != foe:
		falha.call("Última Hora não marcou o inimigo visível mais perto")
	if foe.aion_marcado_t <= 0.0:
		falha.call("marca não foi para o campo do snapshot (aion_marcado_t)")
	aion.cd["q"] = 3.0
	var hp0: float = foe.hp
	aion.fire = true
	_passo(sim, 0.25)
	aion.fire = false
	if foe.hp >= hp0:
		falha.call("básico Ponteiro não acertou o inimigo na frente")
	if aion.aion_areia != 1:
		falha.call("acerto no marcado não gerou 1 de Areia (veio %d)" % aion.aion_areia)
	if float(aion.cd["q"]) > 2.6:
		falha.call("acerto no marcado não reduziu a recarga do Q (%.2f)" % float(aion.cd["q"]))

	# ---- básico: 3º acerto seguido no mesmo alvo solta a onda de areia
	for golpe in range(2):
		foe.x = aion.x + 55.0
		foe.y = aion.y
		foe.kx = 0.0
		foe.ky = 0.0
		aion.cd["b"] = 0.0
		aion.lock = 0.0
		aion.fire = true
		_passo(sim, 0.25)
		aion.fire = false
	# o 1º acerto da passiva + estes 2 = onda no 3º: dano maior que o básico sozinho
	if foe.slow <= 0.0:
		falha.call("onda de areia do 3º acerto não deixou o alvo lento")

	# ---- Q: atravessa o primeiro, segundo leva menos; Areia cheia volta batendo
	foe.hp = foe.maxhp
	foe2.hp = foe2.maxhp
	foe.x = aion.x + 100.0
	foe.y = aion.y
	foe2.x = aion.x + 175.0
	foe2.y = aion.y
	ally.x = aion.x - 200.0
	aion.ax = aion.x + 300.0
	aion.ay = aion.y
	aion.f = 0.0
	aion.lock = 0.0
	aion.cd["q"] = 0.0
	aion.aion_areia = 0
	aion.pq = true
	_passo(sim, 0.6)
	var dano1: float = foe.maxhp - foe.hp
	var dano2: float = foe2.maxhp - foe2.hp
	if dano1 <= 0.0 or dano2 <= 0.0:
		falha.call("Q não atravessou os dois alvos (%s e %s)" % [str(dano1), str(dano2)])
	elif dano2 >= dano1:
		falha.call("segundo alvo do Q não levou dano reduzido (%s contra %s)" % [str(dano2), str(dano1)])
	foe.hp = foe.maxhp
	foe2.hp = foe2.maxhp
	aion.lock = 0.0
	aion.cd["q"] = 0.0
	aion.aion_areia = 5
	aion.set_meta("aion_alvo", null)   # sem marca: acerto não gera Areia nova no meio
	foe.aion_marcado_t = 0.0
	aion.pq = true
	_passo(sim, 1.4)
	if aion.aion_areia != 0:
		falha.call("Areia cheia não foi consumida pelo Q")
	if foe.maxhp - foe.hp < 180.0:
		falha.call("Q ampliado não bateu na ida e na volta (dano %s)" % str(foe.maxhp - foe.hp))

	# ---- E: Bolha pausa recarga do inimigo, acelera a do aliado e deixa lento
	foe.x = aion.x + 120.0
	foe.y = aion.y
	ally.x = aion.x + 120.0
	ally.y = aion.y + 40.0
	foe2.x = aion.x - 300.0
	foe.cd["q"] = 5.0
	ally.cd["e"] = 5.0
	aion.ax = foe.x
	aion.ay = foe.y
	aion.lock = 0.0
	aion.cd["e"] = 0.0
	aion.pe = true
	_passo(sim, 1.0)
	if float(foe.cd["q"]) < 4.5:
		falha.call("Bolha não pausou a recarga do inimigo (%.2f)" % float(foe.cd["q"]))
	if float(ally.cd["e"]) > 3.7:
		falha.call("Bolha não acelerou a recarga do aliado (%.2f)" % float(ally.cd["e"]))
	if foe.slow <= 0.0:
		falha.call("Bolha não deixou o inimigo lento")
	sim.areas.clear()

	# ---- R: canalização interrompível
	foe.x = aion.x + 120.0
	foe.y = aion.y
	aion.ax = foe.x
	aion.ay = foe.y
	aion.ult = 100.0
	aion.cd["r"] = 0.0
	aion.lock = 0.0
	aion.pr = true
	_passo(sim, 0.3)
	aion.stun = 0.5
	_passo(sim, 1.4)
	aion.stun = 0.0
	if sim.areas.any(func(a): return a.get("aion_ult", false)):
		falha.call("canalização interrompida ainda soltou o Fim das Eras")
	sim.areas.clear()

	# ---- R completo: congela inimigo e projétil, dano no fim pelo tempo parado
	foe.hp = foe.maxhp
	foe.frz = 0.0
	foe.slow = 0.0
	ally.x = aion.x + 120.0
	ally.y = aion.y + 40.0
	aion.ult = 100.0
	aion.cd["r"] = 0.0
	aion.lock = 0.0
	aion.pr = true
	_passo(sim, 1.2)   # canaliza 1 s e a área nasce
	if not sim.areas.any(func(a): return a.get("aion_ult", false)):
		falha.call("Fim das Eras não criou a área depois da canalização")
	# projétil inimigo dentro da área para no ar
	sim.spawn_proj(foe, PI, 300.0, 400.0, 8.0, 10.0, {"src": "b"})
	var proj_teste: Dictionary = sim.proj[sim.proj.size() - 1]
	proj_teste["x"] = foe.x
	proj_teste["y"] = foe.y
	_passo(sim, 0.4)
	if foe.frz <= 0.0:
		falha.call("inimigo dentro do Fim das Eras não congelou")
	if absf(float(proj_teste["vx"])) > 1.0:
		falha.call("projétil inimigo dentro do Fim das Eras não parou")
	var hp_antes_fim: float = foe.hp
	_passo(sim, 2.2)
	if foe.hp >= hp_antes_fim - 40.0:
		falha.call("dano do fim do Fim das Eras não veio pelo tempo parado (hp %s)" % str(foe.hp))
	if absf(float(proj_teste["vx"])) < 1.0 and not proj_teste.get("dead", false):
		falha.call("projétil congelado não voltou a voar depois da ult")
	sim.areas.clear()
	sim.proj.clear()

	# ---- SHIFT: Passo Anterior volta posição e vida de 2 s atrás
	aion.x = c.x
	aion.y = c.y
	aion.hp = aion.maxhp
	aion.set_meta("aion_historico", [])
	aion.lock = 0.0
	aion.lmv = 1.0
	foe.x = aion.x - 300.0
	foe2.x = aion.x - 300.0
	ally.x = aion.x - 300.0
	aion.mx = 1.0
	aion.my = 0.0
	aion.ax = aion.x + 300.0
	_passo(sim, 2.3)
	aion.mx = 0.0
	var x_frente: float = aion.x
	aion.hp = aion.maxhp - 300.0
	aion.cd["s"] = 0.0
	aion.lock = 0.0
	aion.ps = true
	_passo(sim, STEP * 2.0)
	if aion.x > x_frente - 100.0:
		falha.call("Passo Anterior não voltou a posição (%.0f para %.0f)" % [x_frente, aion.x])
	if aion.hp < aion.maxhp - 300.0 + 150.0:
		falha.call("Passo Anterior não recuperou parte do dano (hp %s)" % str(aion.hp))

	# ---- duas formas: C troca Tecelão <-> Ponteiro, com recarga e kit diferente
	sim.P = [aion, foe, foe2, ally]
	aion.aion_forma = 0
	aion.cd["f"] = 0.0
	aion.lock = 0.0
	aion.pf = true
	_passo(sim, STEP * 2.0)
	if aion.aion_forma != 1:
		falha.call("tecla C não virou Ponteiro do Ocaso")
	if float(aion.cd.get("f", 0.0)) <= 0.0:
		falha.call("troca de forma sem recarga")
	aion.pf = true
	_passo(sim, STEP * 2.0)
	if aion.aion_forma != 1:
		falha.call("troca de forma ignorou a recarga")
	aion.cd["f"] = 0.0
	aion.lock = 0.0
	aion.pf = true
	_passo(sim, STEP * 2.0)
	if aion.aion_forma != 0:
		falha.call("tecla C não voltou para Tecelão das Eras")

	# ---- bot usa as skills do Aion
	seed(42)
	var bot = _lutador(sim, "aion", 1, c.x, c.y)
	var alvo = _lutador(sim, "war", 0, c.x + 150.0, c.y)
	sim.P = [alvo, bot]
	bot.ult = 100.0
	bot.ai_ult_t = 99.0
	bot.hp = bot.maxhp * 0.3
	var usou := {"pq": false, "pe": false, "pr": false, "ps": false, "pf": false}
	for i in range(60):
		bot.pq = false
		bot.pe = false
		bot.pr = false
		bot.ps = false
		bot.pf = false
		sim.BOT.skills(sim, bot, alvo, 150.0, Vector2.RIGHT)
		for k in usou:
			if bot.get(k):
				usou[k] = true
	for k in usou:
		if not usou[k]:
			falha.call("bot do Aion nunca usa %s" % k)

	sim.areas.clear()
	sim.proj.clear()
	sim.state = estado_antes
	sim.mode = mode_antes
	print("   aion jogável: ok = %s" % str(problemas.is_empty()))
	return problemas
