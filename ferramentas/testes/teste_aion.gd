extends RefCounted
# Testes do Aion jogável (herois/skills_aion.gd): passiva Última Hora e Areia,
# duas formas de verdade (Tecelão projétil de 10 m, Ponteiro espada de 2 m com
# mais dano e mais velocidade, tecla C trocando), Q que atravessa e volta com
# Areia cheia, E Bolha de Duração pausando recarga, R Fim das Eras com
# canalização interrompível, congelamento e dano no fim, SHIFT Passo Anterior
# voltando exatamente para o relógio no chão (sem cura), seleção solo, bot
# trocando de forma por distância sem oscilar e campos novos na rede.
# Devolve a lista de problemas (vazia = tudo certo).

const STEP := 1.0 / 30.0
const VAL := preload("res://rede/validacao.gd")
const HV := preload("res://arena3d/heroi_visual_3d.gd")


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
	# clone holograma: modelo do personagem, sem cone 2D na partida 3D
	if not FileAccess.file_exists("res://data/holograma_aion.json"):
		falha.call("falta data/holograma_aion.json (números do clone holograma)")
	if not FileAccess.file_exists("res://shaders/holograma_aion.gdshader"):
		falha.call("falta shaders/holograma_aion.gdshader (scanlines do clone)")
	var fonte_main := FileAccess.get_file_as_string("res://main.gd")
	if "draw_colored_polygon(PackedVector2Array([c + lado_h" in fonte_main:
		falha.call("cone/polígono do clone voltou ao main.gd")
	var fonte_jogo := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	if "_sincronizar_hologramas_aion" not in fonte_jogo or "virar_holograma" not in fonte_jogo:
		falha.call("clone holograma 3D sumiu do arena3d/jogo_base.gd")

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
	if str(sim.net.VERSION) != "aoa-lan-36":
		falha.call("VERSION da rede não subiu para aoa-lan-36")
	var campos: Array = sim.net.fields()
	if not "aion_areia" in campos or not "aion_marcado_t" in campos or not "aion_forma" in campos:
		falha.call("campos do Aion fora do snapshot da rede")
	if not "aion_marcador_x" in campos or not "aion_marcador_y" in campos or not "aion_marcador_ativo" in campos:
		falha.call("relógio do Passo Anterior fora do snapshot da rede (convidado não vê o destino)")
	# ícone do Passo Anterior: sem PNG próprio a HUD usa a arte fantasma de
	# reserva (interface/ui_select.gd SK_ICONES), sem quebrar a leitura.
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

	# ---- SHIFT: Passo Anterior volta exatamente para o relógio no chão, sem cura
	aion.aion_forma = 0
	aion.x = c.x
	aion.y = c.y
	aion.hp = aion.maxhp
	aion.set_meta("aion_historico", [])
	aion.aion_marcador_ativo = 0
	aion.lock = 0.0
	aion.lmv = 1.0
	foe.x = aion.x - 300.0
	foe2.x = aion.x - 300.0
	ally.x = aion.x - 300.0
	# começo do round: o relógio nasce no ponto de nascimento e fica visível
	_passo(sim, STEP * 2.0)
	if aion.aion_marcador_ativo <= 0:
		falha.call("relógio do Passo Anterior não ficou visível no começo do round")
	if absf(aion.aion_marcador_x - c.x) > 1.0 or absf(aion.aion_marcador_y - c.y) > 1.0:
		falha.call("relógio inicial fora do nascimento (%.0f, %.0f)" % [aion.aion_marcador_x, aion.aion_marcador_y])
	# anda 3,4 s para a frente: o relógio passa a mostrar onde ele estava há 3 s
	aion.mx = 1.0
	aion.my = 0.0
	aion.ax = aion.x + 300.0
	_passo(sim, 3.4)
	aion.mx = 0.0
	var x_frente: float = aion.x
	var relogio := Vector2(aion.aion_marcador_x, aion.aion_marcador_y)
	if relogio.x > x_frente - 150.0:
		falha.call("relógio não ficou para trás depois de andar (frente %.0f, relógio %.0f)" % [x_frente, relogio.x])
	aion.hp = aion.maxhp - 300.0
	aion.aion_areia = 5   # Areia cheia não muda o Shift: mesmo destino, sem cura
	aion.cd["s"] = 0.0
	aion.lock = 0.0
	aion.ps = true
	_passo(sim, STEP * 2.0)
	if absf(aion.x - relogio.x) > 0.01 or absf(aion.y - relogio.y) > 0.01:
		falha.call("Passo Anterior não voltou exatamente para o relógio (foi %.1f, %.1f; relógio %.1f, %.1f)" % [aion.x, aion.y, relogio.x, relogio.y])
	if aion.hp != aion.maxhp - 300.0:
		falha.call("Passo Anterior recuperou vida (hp %s, era para ficar %s)" % [str(aion.hp), str(aion.maxhp - 300.0)])
	if aion.aion_areia != 5:
		falha.call("Passo Anterior consumiu a Areia cheia (areia %d)" % aion.aion_areia)
	if aion.inv > 0.0:
		falha.call("Passo Anterior deu invulnerável escondido (inv %.2f)" % aion.inv)
	# depois do Shift o relógio recomeça no destino
	if absf(aion.aion_marcador_x - aion.x) > 1.0:
		falha.call("relógio não recomeçou no destino do Passo Anterior")
	aion.aion_areia = 0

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

	# ---- alcances por forma (24 px = 1 m): Tecelão 10 m, Ponteiro 2 m
	var SKA = sim.SK["aion"]
	aion.aion_forma = 0
	var b_tec: Dictionary = SKA.numeros(sim, aion, "b")
	aion.aion_forma = 1
	var b_pon: Dictionary = SKA.numeros(sim, aion, "b")
	if float(b_tec.get("alcance", 0.0)) < 216.0 or float(b_tec.get("alcance", 0.0)) > 264.0:
		falha.call("básico do Tecelão fora de 9 a 11 m (alcance %s px)" % str(b_tec.get("alcance")))
	if absf(float(b_pon.get("raio", 0.0)) - 48.0) > 12.0:
		falha.call("espada do Ponteiro longe de 2 m (raio %s px)" % str(b_pon.get("raio")))
	if float(b_pon.get("dano", 0.0)) <= float(b_tec.get("dano", 0.0)):
		falha.call("Ponteiro não bate mais forte que o Tecelão no básico")
	if float(SKA.numeros(sim, aion, "q").get("alcance", 0.0)) >= 150.0:
		falha.call("Q do Ponteiro continua longo")
	aion.aion_forma = 0
	if float(SKA.numeros(sim, aion, "q").get("alcance", 0.0)) < 240.0:
		falha.call("Q do Tecelão ficou curto")
	if float(SKA.numeros(sim, aion, "e").get("alcance", 0.0)) <= 200.0:
		falha.call("Bolha do Tecelão não é de longe")
	aion.aion_forma = 1
	if float(SKA.numeros(sim, aion, "e").get("alcance", 0.0)) < 200.0:
		falha.call("Arremesso do Ponteiro ficou curto")
	# E do Ponteiro acerta: teleporta para trás, marca, lento e dano
	foe.hp = foe.maxhp
	foe.slow = 0.0
	foe.x = aion.x + 160.0
	foe.y = aion.y
	aion.ax = foe.x
	aion.ay = foe.y
	aion.f = 0.0
	aion.lock = 0.0
	aion.cd["e"] = 0.0
	aion.pe = true
	_passo(sim, 0.6)
	if foe.hp >= foe.maxhp:
		falha.call("Arremesso do Ponteiro não deu dano")
	if absf(aion.x - (foe.x - 38.0)) > 30.0 or absf(aion.y - foe.y) > 30.0:
		falha.call("Arremesso não teleportou para trás do alvo (%s,%s x %s,%s)" % [str(aion.x), str(aion.y), str(foe.x), str(foe.y)])
	if foe.aion_marcado_t <= 0.0 or foe.slow <= 0.0:
		falha.call("Arremesso não marcou nem deixou lento")
	# E do Ponteiro erra: recarga menor e sem teleporte
	var antes_x: float = aion.x
	foe.x = aion.x
	foe.y = aion.y - 300.0
	aion.f = 0.0
	aion.lock = 0.0
	aion.cd["e"] = 0.0
	aion.pe = true
	_passo(sim, 0.8)
	if float(aion.cd["e"]) > 4.1:
		falha.call("Erro do arremesso não baixou a recarga (%.2f)" % float(aion.cd["e"]))
	if absf(aion.x - antes_x) > 5.0:
		falha.call("Erro do arremesso teleportou mesmo assim")
	# velocidade de andar: Ponteiro anda mais rápido que o Tecelão
	aion.x = c.x
	aion.y = c.y
	aion.sx = 1.0
	aion.sy = 0.0
	aion.mx = 1.0
	aion.my = 0.0
	aion.lock = 0.0
	aion.slow = 0.0
	aion.root = 0.0
	aion.blk = false
	aion.ch = 0.0
	aion.buff_vel_t = 0.0
	aion.rage_t = 0.0
	aion.aion_forma = 0
	sim.andar(aion, 1.0)
	var dist_tec: float = aion.x - c.x
	aion.x = c.x
	aion.aion_forma = 1
	sim.andar(aion, 1.0)
	var dist_pon: float = aion.x - c.x
	if dist_pon <= dist_tec * 1.05:
		falha.call("Ponteiro não anda mais rápido (Tecelão %.0f px/s, Ponteiro %.0f px/s)" % [dist_tec, dist_pon])
	aion.mx = 0.0
	aion.sx = 0.0

	# ---- básico na prática: Tecelão acerta a 200 px, Ponteiro não; a 40 px acerta forte
	foe2.x = c.x - 300.0
	ally.x = c.x - 300.0
	aion.x = c.x
	aion.y = c.y
	aion.f = 0.0
	aion.ax = c.x + 300.0
	aion.ay = c.y
	aion.set_meta("aion_alvo", null)
	aion.aion_forma = 0
	foe.hp = foe.maxhp
	foe.x = c.x + 200.0
	foe.y = c.y
	aion.cd["b"] = 0.0
	aion.lock = 0.0
	aion.fire = true
	_passo(sim, 0.5)
	aion.fire = false
	var dano_longe: float = foe.maxhp - foe.hp
	if dano_longe <= 0.0:
		falha.call("básico do Tecelão não acertou a 200 px (8,3 m)")
	sim.proj.clear()
	aion.aion_forma = 1
	foe.hp = foe.maxhp
	foe.x = c.x + 200.0
	foe.y = c.y
	aion.cd["b"] = 0.0
	aion.lock = 0.0
	aion.fire = true
	_passo(sim, 0.4)
	aion.fire = false
	if foe.hp < foe.maxhp:
		falha.call("espada do Ponteiro acertou a 200 px, longe demais para corpo a corpo")
	foe.hp = foe.maxhp
	foe.x = c.x + 40.0
	foe.y = c.y
	foe.kx = 0.0
	foe.ky = 0.0
	aion.x = c.x   # o avanço do combo andou com ele nos golpes no vazio
	aion.y = c.y
	aion.kx = 0.0
	aion.ky = 0.0
	aion.cd["b"] = 0.0
	aion.lock = 0.0
	aion.fire = true
	_passo(sim, 0.3)
	aion.fire = false
	var dano_perto: float = foe.maxhp - foe.hp
	if dano_perto <= dano_longe:
		falha.call("espada do Ponteiro a 40 px não bateu mais forte que o projétil (%.0f contra %.0f)" % [dano_perto, dano_longe])
	sim.proj.clear()
	sim.areas.clear()

	# ---- bot usa as skills do Aion
	seed(42)
	var bot = _lutador(sim, "aion", 1, c.x, c.y)
	var alvo = _lutador(sim, "war", 0, c.x + 100.0, c.y)
	sim.P = [alvo, bot]
	bot.ult = 100.0
	bot.ai_ult_t = 99.0
	bot.hp = bot.maxhp * 0.3
	bot.aion_forma = 0
	bot.aion_marcador_x = c.x - 300.0   # relógio longe do alvo: Shift é fuga de verdade
	bot.aion_marcador_y = c.y
	bot.aion_marcador_ativo = 1
	var usou := {"pq": false, "pe": false, "pr": false, "ps": false, "pf": false}
	for i in range(60):
		bot.pq = false
		bot.pe = false
		bot.pr = false
		bot.ps = false
		bot.pf = false
		sim.BOT.skills(sim, bot, alvo, 100.0, Vector2.RIGHT)
		for k in usou:
			if bot.get(k):
				usou[k] = true
	for k in usou:
		if not usou[k]:
			falha.call("bot do Aion nunca usa %s" % k)
	# histerese: Ponteiro com alvo a 180 px (entre 132 e 216) não volta a Tecelão,
	# e Tecelão com alvo a 180 px não vira Ponteiro. Sem oscilação no meio.
	bot.hp = bot.maxhp
	bot.cd["f"] = 0.0
	if bot.has_meta("aion_bot_troca_ate"):
		bot.remove_meta("aion_bot_troca_ate")
	bot.aion_forma = 1
	bot.pf = false
	sim.BOT.skills(sim, bot, alvo, 180.0, Vector2.RIGHT)
	if bot.pf:
		falha.call("bot Ponteiro trocou de forma com alvo a 180 px (oscilação)")
	bot.aion_forma = 0
	bot.pf = false
	sim.BOT.skills(sim, bot, alvo, 180.0, Vector2.RIGHT)
	if bot.pf:
		falha.call("bot Tecelão trocou de forma com alvo a 180 px (oscilação)")
	# espera anti oscilação: logo depois de trocar, nem distância extrema troca de novo
	bot.pf = false
	sim.BOT.skills(sim, bot, alvo, 100.0, Vector2.RIGHT)
	if not bot.pf:
		falha.call("bot Tecelão não virou Ponteiro com alvo a 100 px")
	bot.aion_forma = 1
	bot.cd["f"] = 0.0
	bot.pf = false
	sim.BOT.skills(sim, bot, alvo, 300.0, Vector2.RIGHT)
	if bot.pf:
		falha.call("bot trocou de forma de novo sem esperar (oscilação)")

	# E do Ponteiro: mira adiantada em alvo andando e não gasta com parede
	# na frente (parede bloqueia, não teleporta). Ult não sai em alvo único
	# saudável na borda, mas sai com agrupamento.
	seed(7)
	bot.aion_forma = 1
	bot.hp = bot.maxhp
	bot.ult = 0.0
	alvo.hp = alvo.maxhp
	alvo.vx = 0.0
	alvo.vy = 200.0
	var mirou_adiantado := false
	for i in range(40):
		bot.pe = false
		bot.cd["e"] = 0.0
		sim.BOT.skills(sim, bot, alvo, 180.0, Vector2.RIGHT)
		if bot.pe and bot.ay > alvo.y + 20.0:
			mirou_adiantado = true
	if not mirou_adiantado:
		falha.call("bot Ponteiro não adiantou a mira do E em alvo andando")
	sim.obstacles.append(Rect2(c.x + 60.0, c.y - 40.0, 20.0, 80.0))
	for i in range(40):
		bot.pe = false
		bot.cd["e"] = 0.0
		sim.BOT.skills(sim, bot, alvo, 180.0, Vector2.RIGHT)
		if bot.pe:
			falha.call("bot Ponteiro gastou o E com parede na frente")
			break
	sim.obstacles.pop_back()
	alvo.vy = 0.0
	bot.aion_forma = 0
	bot.ult = 100.0
	bot.ai_ult_t = 10.0
	bot.aion_areia = 0
	for i in range(20):
		bot.pr = false
		sim.BOT.skills(sim, bot, alvo, 260.0, Vector2.RIGHT)
		if bot.pr:
			falha.call("bot Tecelão ultou em alvo único saudável na borda do alcance")
			break
	var segundo = _lutador(sim, "war", 0, alvo.x + 40.0, alvo.y)
	sim.P = [alvo, segundo, bot]
	var ultou_agrupado := false
	for i in range(20):
		bot.pr = false
		sim.BOT.skills(sim, bot, alvo, 200.0, Vector2.RIGHT)
		if bot.pr:
			ultou_agrupado = true
	if not ultou_agrupado:
		falha.call("bot Tecelão não ultou com dois inimigos agrupados")
	sim.P = [alvo, bot]

	# ---- arma visual: uma espada só, a que já vem na mão do GLB
	var visual = HV.new()
	sim.add_child(visual)
	if not visual.configurar("aion"):
		falha.call("visual 3D do Aion não carregou para conferir a espada")
	else:
		visual._aion_arma(1, 0.016)
		if visual._aion_espada == null or not visual._aion_espada.visible:
			falha.call("Ponteiro não mostra a espada da mão do modelo")
		else:
			# Na pose de repouso, Y mede a envergadura da guarda, Z o comprimento da arma.
			var caixa: AABB = visual._aion_espada.mesh.get_aabb()
			if caixa.size.y < 0.47 or caixa.size.z < 1.45 or caixa.size.z > 1.52:
				falha.call("espada sem a guarda alada ou fora da escala do arremesso")
			if visual._aion_espada.mesh.get_surface_count() != 2:
				falha.call("espada perdeu a separação entre mostradores e metal")
		var corpo_eras := false
		for parte in visual.malhas:
			if parte.name == "Aion_Corpo":
				var limites: AABB = parte.mesh.get_aabb()
				corpo_eras = limites.position.z < -0.48 and limites.end.x > 0.49
		if not corpo_eras:
			falha.call("faltam o manto longo ou a ombreira do Aion no corpo animado")
		var espadas := 0
		var pilha: Array = [visual]
		while not pilha.is_empty():
			var no = pilha.pop_back()
			if no is MeshInstance3D and str(no.name).contains("espada"):
				espadas += 1
			for filho in no.get_children():
				pilha.append(filho)
		if espadas != 1:
			falha.call("Aion tem %d malhas de espada, esperado exatamente 1" % espadas)
		visual._aion_arma(0, 0.016)
		if visual._aion_espada != null and visual._aion_espada.visible:
			falha.call("Tecelão continua mostrando a espada")
		if visual._aion_circulos.size() != 2:
			falha.call("Tecelão sem dois círculos, um em cada mão")
		for ancora in visual._aion_circulos:
			if not ancora.visible or not (ancora.get_parent() is BoneAttachment3D):
				falha.call("círculo do Tecelão não está visível e preso ao osso da mão")
		# costas: Tecelão aura relógio visível, Ponteiro lanças, sem nome de forma
		if visual._aion_aura_costas == null or not visual._aion_aura_costas.visible:
			falha.call("Tecelão sem aura celestial de relógio nas costas")
		if visual._aion_anel_costas == null:
			falha.call("malha do anel das costas do GLB não encontrada")
		for i in range(40):
			visual._aion_arma(1, 0.05)
		if visual._aion_lancas_costas == null or not visual._aion_lancas_costas.visible:
			falha.call("Ponteiro sem ponteiros lanças nas costas")
		if visual._aion_aura_costas != null and visual._aion_aura_costas.visible:
			falha.call("aura do Tecelão continuou visível no Ponteiro")
		var leque: Node3D = visual._aion_lancas_costas
		if leque == null or leque.get_child_count() != 1 or not (leque.get_child(0) is MeshInstance3D):
			falha.call("leque do Ponteiro deve usar uma malha única")
		else:
			var mesh: Mesh = leque.get_child(0).mesh
			var qtd := int(visual.cfg["arma_forma"]["costas"]["lancas_quantidade"])
			# Oito faces por losango, dois losangos por lâmina.
			if qtd < 5 or mesh.get_surface_count() != 1 or mesh.surface_get_array_len(0) != qtd * 2 * 8 * 3:
				falha.call("faltam facetas ou lâminas no leque do Ponteiro")
		for mao in visual._aion_circulos:
			if mao.visible or mao.get_child_count() != 1 or not (mao.get_child(0) is MeshInstance3D):
				falha.call("órbitas devem estar agrupadas e ocultas no Ponteiro")
		if visual._aion_aura_costas.get_child_count() != 3:
			falha.call("relógio requer um mostrador e dois ponteiros")
		else:
			var hora: Node3D = visual._aion_aura_costas.get_child(1)
			var minuto: Node3D = visual._aion_aura_costas.get_child(2)
			visual._aion_arma(0, 0.04)
			if is_equal_approx(hora.rotation.z, minuto.rotation.z) or is_zero_approx(minuto.rotation.z):
				falha.call("os dois ponteiros devem girar em velocidades diferentes")
	var selo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/selo_arcano.json"))
	var cores: Dictionary = selo["cores"]
	if cores["inimigo"][0] <= cores["inimigo"][2] or cores["aliado_2"][2] <= cores["aliado_2"][1]:
		falha.call("selo perdeu a distinção entre perigo vermelho e ametista aliada")
	var receita: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/aion.json"))
	if not receita["paleta"].has("ametista") or "@ciano" in JSON.stringify(receita):
		falha.call("receita do Aion com paleta desatualizada")
	var holo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/holograma_aion.json"))
	if holo["cor_borda"][0] <= holo["cor_borda"][2] or holo["opacidade"] > 0.35:
		falha.call("clone sem transparência ou sem o recorte dourado")
	visual.free()

	sim.areas.clear()
	sim.proj.clear()
	sim.state = estado_antes
	sim.mode = mode_antes
	print("   aion jogável: ok = %s" % str(problemas.is_empty()))
	return problemas
