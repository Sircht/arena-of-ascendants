extends RefCounted
# Checkpoint P0 da zona: ZoneManager, round máximo de 90 segundos, dano percentual,
# tolerância única, bots buscando segurança, reset e rodada completa.

const PPM := 24.0
const BOT := preload("res://nucleo/bot.gd")
const ZoneManager := preload("res://nucleo/zone_manager.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Zona P0: " + s)
	var salvo := {
		"render3d": sim.render3d, "HALF3D": sim.HALF3D, "RAD": sim.RAD,
		"mode": sim.mode, "state": sim.state, "rodada_t": sim.rodada_t,
		"match_t": sim.match_t, "P": sim.P, "round_end_t": sim.round_end_t,
		"round_winner": sim.round_winner, "round_timeout_team": sim.round_timeout_team,
		"obstacles": sim.obstacles, "DT": sim.DT, "score": sim.score, "round_log": sim.round_log,
	}
	sim.render3d = true
	sim.HALF3D = Vector2(66.0, 54.0) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	sim.mode = "ffa"
	sim.state = "play"
	sim.round_end_t = -1.0
	sim.match_t = 0.0
	sim.P = []
	sim.reiniciar_zona()

	# Parâmetros e raio inicial da Ilha atual.
	var estado: Dictionary = sim.zona_estado()
	var raio_m: float = float(estado["raio_m"])
	if absf(raio_m - 36.24) > 0.05:
		falha.call("raio inicial %.2f m, esperado 36,24 m" % raio_m)
	if absf(float(estado["duracao_total"]) - 90.0) > 0.01:
		falha.call("duração total devia ser 90 s")
	if absf(float(estado["tempo_maximo_round"]) - 90.0) > 0.01:
		falha.call("tempo máximo do round devia ser 90 s")
	if sim.zona_centro_px() != sim.CENTER:
		falha.call("centro fixo inicial devia ser o centro do mapa")
	for ponto in [[-28.5, 3.5], [24.5, 24.0], [-21.5, -17.8], [24.5, 13.0]]:
		var x: float = sim.CENTER.x + float(ponto[0]) * PPM
		var y: float = sim.CENTER.y + float(ponto[1]) * PPM
		if sim.zone_u(x, y) > 1.0:
			falha.call("spawn ou loot fora da zona inicial em %s" % str(ponto))
	if sim.zone_u(sim.CENTER.x + sim.HALF3D.x, sim.CENTER.y + sim.HALF3D.y) <= 1.0:
		falha.call("canto do mapa ainda conta como dentro, regra continua retangular")

	# Fases exatas do checkpoint: fração no fim de cada fase e dano da fase.
	var marcos := [[0.0, 1.0, 0.0], [10.0, 1.0, 0.02], [35.0, 0.70, 0.04],
		[55.0, 0.45, 0.06], [70.0, 0.25, 0.10], [82.0, 0.10, 0.20], [90.0, 0.0, 0.20]]
	for marco in marcos:
		var t := float(marco[0])
		var fracao: float = sim.zone_manager.fracao_em(t)
		var dano: float = sim.zone_manager.dano_pct_maxhp_s(t)
		if absf(fracao - float(marco[1])) > 0.001:
			falha.call("fração em %.0f s é %.3f, esperado %.3f" % [t, fracao, float(marco[1])])
		if absf(dano - float(marco[2])) > 0.0001:
			falha.call("dano em %.0f s é %.3f, esperado %.3f" % [t, dano, float(marco[2])])
	# Redução contínua e monotônica, amostrada a cada segundo.
	var anterior := INF
	for i in range(91):
		var r: float = sim.zone_manager.raio_em(float(i))
		if r > anterior + 0.001:
			falha.call("raio aumentou em %d s" % i)
		anterior = r
	for t in [20.0, 45.0, 62.0, 76.0, 86.0]:
		var vel: float = absf(sim.zone_manager.velocidade_m_s(t))
		if vel < 0.35 or vel > 0.55:
			falha.call("velocidade da fronteira em %.0f s é %.2f m/s, fora da faixa justa" % [t, vel])

	# Círculo de verdade numa fase intermediária.
	sim.rodada_t = 55.0
	sim.step_ffa(0.0)
	var r150: float = sim.zona_raio_px()
	for dir in [Vector2.RIGHT, Vector2.UP, Vector2(1, 1).normalized(), Vector2(-1, 0.5).normalized()]:
		var p: Vector2 = sim.CENTER + dir * r150
		if absf(sim.zone_u(p.x, p.y) - 1.0) > 0.001:
			falha.call("borda não é circular na direção %s" % str(dir))
	if sim.zone_u(sim.CENTER.x + r150 * 1.01, sim.CENTER.y) <= 1.0:
		falha.call("ponto 1 por cento fora do raio devia estar fora")

	# Configuração independente: centro deslocado, raios e dano próprios.
	var zm = ZoneManager.new()
	zm.configurar({
		"centro_m": [2.0, -1.0], "raio_inicial_m": 10.0, "duracao_total": 20.0,
		"fases": [{"inicio": 0, "fim": 20, "raio_inicio": 1.0, "raio_fim": 0.2, "dano_pct_maxhp_s": 0.04}],
		"bot_margem_m": 2.0, "bot_antecipacao_segundos": 6.0,
	}, sim.CENTER, sim.HALF3D.length())
	if zm.centro_m != Vector2(2, -1) or absf(zm.raio_inicial_px / PPM - 10.0) > 0.01:
		falha.call("ZoneManager não respeitou centro e raio configuráveis")
	zm.avancar(10.0)
	if absf(zm.raio_atual_px / PPM - 6.0) > 0.01 or absf(zm.dano_pct_maxhp_s() - 0.04) > 0.0001:
		falha.call("ZoneManager configurável não interpolou raio e dano")
	zm.reiniciar()
	if zm.tempo != 0.0 or absf(zm.raio_atual_px / PPM - 10.0) > 0.01:
		falha.call("reset do ZoneManager não voltou ao início")

	# Dano percentual, tolerância da primeira exposição sem renovar.
	sim.P = []
	sim.reiniciar_zona()
	sim.rodada_t = 20.0
	sim.step_ffa(0.0)
	var dentro = sim.make_fighter("war", sim.CENTER.x, false)
	var fora = sim.make_fighter("war", sim.CENTER.x + sim.zona_raio_px() + 4.0 * PPM, true)
	dentro.y = sim.CENTER.y
	fora.y = sim.CENTER.y
	dentro.team = 0
	fora.team = 1
	dentro.inv = 0.0
	fora.inv = 0.0
	sim.P = [dentro, fora]
	sim.reiniciar_zona()
	sim.rodada_t = 20.0
	var hp0: float = fora.hp
	sim.step_ffa(0.4)
	if fora.hp != hp0:
		falha.call("tolerância de 0,5 s da primeira exposição não foi respeitada")
	sim.step_ffa(0.1)
	var esperado: float = fora.maxhp * 0.02 * 0.5
	if absf((hp0 - fora.hp) - esperado) > 1.0:
		falha.call("tick devia tirar %.1f de vida, tirou %.1f" % [esperado, hp0 - fora.hp])
	if dentro.hp != dentro.maxhp:
		falha.call("lutador dentro da zona tomou dano")
	# Reentra e sai de novo: tolerância não renova, próximo tick em 0,5 s.
	fora.x = sim.CENTER.x
	sim.step_ffa(0.1)
	fora.x = sim.CENTER.x + sim.zona_raio_px() + 4.0 * PPM
	var hp1: float = fora.hp
	sim.step_ffa(0.4)
	if fora.hp != hp1:
		falha.call("dano veio antes do tick depois de reentrar")
	sim.step_ffa(0.1)
	if fora.hp >= hp1:
		falha.call("tolerância renovou ao reentrar, dano não veio no tick")

	# Bot fora reconhece, antecipa e busca rota segura com margem.
	sim.obstacles = []
	var bot = sim.make_fighter("war", sim.CENTER.x + sim.zona_raio_px() + 6.0 * PPM, true)
	bot.y = sim.CENTER.y
	bot.team = 1
	bot.slot = 2
	bot.ai_zona_t = 0.0
	var rumo: Vector2 = BOT.rumo_zona_segura(sim, bot)
	if rumo == Vector2.ZERO or rumo.dot(Vector2.LEFT) < 0.5:
		falha.call("bot fora da zona não buscou segurança para o centro: %s" % str(rumo))
	var seguro: Vector2 = sim.zona_ponto_seguro(Vector2(bot.x, bot.y))
	var margem_m: float = (sim.zone_manager.raio_em(sim.zone_manager.tempo + 6.0) - seguro.distance_to(sim.zona_centro_px())) / PPM
	if margem_m < 1.49 or margem_m > 3.01:
		falha.call("ponto seguro do bot com margem %.2f m, esperado entre 1,5 e 3 m" % margem_m)

	# Rastro de um inimigo que ficou fora da zona segura não vale: o bot ia e voltava na borda.
	var rastreador = sim.make_fighter("war", sim.CENTER.x, false)
	rastreador.y = sim.CENTER.y
	rastreador.team = 0
	var fujao = sim.make_fighter("mag", sim.CENTER.x + sim.zona_raio_px() + 8.0 * PPM, true)
	fujao.y = sim.CENTER.y
	fujao.team = 2
	fujao.invis_t = 99.0
	rastreador.ai_visto = Vector2(fujao.x, fujao.y)
	BOT.pensar(sim, rastreador, fujao, 1.0 / 30.0)
	if rastreador.ai_visto != Vector2.INF:
		falha.call("bot dentro da zona perseguiu um rastro que ficou fora dela")

	# Rodada completa acelerada: 6 lutadores, só o do centro sobrevive à zona.
	sim.P = []
	sim.reiniciar_zona()
	var lutadores: Array = []
	var classes := ["war", "brom", "dk", "ves", "arc", "mag"]
	for i in range(6):
		var ang := TAU * float(i) / 6.0
		var pos: Vector2 = sim.CENTER if i == 0 else sim.CENTER + Vector2(cos(ang), sin(ang)) * 12.0 * PPM
		var m = sim.make_fighter(classes[i], pos.x, i > 0)
		m.y = pos.y
		m.team = i
		m.slot = i
		m.inv = 0.0
		if i > 0:
			m.hp = m.maxhp * 0.35
		lutadores.append(m)
	sim.P = lutadores
	sim.reiniciar_zona()
	sim.rodada_t = 0.0
	var passos := 0
	while passos < 200:
		var vivos := lutadores.filter(func(m): return m.hp > 0.0)
		if vivos.size() <= 1:
			break
		sim.step_ffa(0.5)
		passos += 1
	var vivos_final := lutadores.filter(func(m): return m.hp > 0.0)
	if vivos_final.size() != 1 or vivos_final[0] != lutadores[0]:
		falha.call("rodada completa devia terminar com o lutador do centro vivo, vivos=%d tempo=%.1f" % [vivos_final.size(), sim.rodada_t])
	var tempo_fim: float = sim.rodada_t
	if tempo_fim > 90.0:
		falha.call("rodada de luta passou de 90 s: %.1f" % tempo_fim)

	# Esconderijo no centro exato: aos 90 s toda a arena é insegura e mais de
	# um time vivo é empate explícito, sem desempate por vida e sem prorrogação.
	sim.P = []
	sim.reiniciar_zona()
	var escondido_a = sim.make_fighter("war", sim.CENTER.x, false)
	var escondido_b = sim.make_fighter("brom", sim.CENTER.x, true)
	escondido_a.y = sim.CENTER.y
	escondido_b.y = sim.CENTER.y
	escondido_a.team = 0
	escondido_b.team = 1
	escondido_a.slot = 0
	escondido_b.slot = 1
	escondido_a.hp = escondido_a.maxhp * 0.80
	escondido_b.hp = escondido_b.maxhp * 0.60
	sim.P = [escondido_a, escondido_b]
	sim.reiniciar_zona()
	sim.rodada_t = 89.0
	sim.step_ffa(5.0)
	if sim.rodada_t != 90.0 or sim.round_timeout_team != -1:
		falha.call("esconderijo devia empatar aos 90 s, tempo=%.2f resultado=%d" % [sim.rodada_t, sim.round_timeout_team])
	if sim.zone_u(sim.CENTER.x, sim.CENTER.y) <= 1.0:
		falha.call("centro exato continuou seguro aos 90 s")
	if escondido_a.hp <= 0.0 or escondido_b.hp <= 0.0:
		falha.call("limite de 90 s matou alguém por decreto antes do encerramento")

	# Um time só vivo no limite vence, mesmo escondido no centro.
	escondido_b.hp = 0.0
	sim.round_timeout_team = -999999
	sim._resolver_limite_round()
	if sim.round_timeout_team != 0:
		falha.call("um time vivo aos 90 s devia vencer")

	# Bot com raio menor que a margem: antecipação e margem adaptativas miram
	# anel possível, sem destino impossível nem empilhar todos no centro.
	sim.reiniciar_zona()
	sim.rodada_t = 82.0
	sim.step_ffa(0.0)
	var destino_final: Vector2 = sim.zona_ponto_seguro(sim.CENTER + Vector2(10.0 * PPM, 0.0))
	var destino_raio_m: float = destino_final.distance_to(sim.zona_centro_px()) / PPM
	if destino_raio_m < 0.5 or destino_raio_m > 2.0:
		falha.call("ponto seguro final com raio %.2f m, esperado anel entre 0,5 e 2 m" % destino_raio_m)
	if sim.zone_manager.antecipacao_efetiva() > 6.0 or sim.zone_manager.margem_efetiva_px() >= sim.zone_manager.margem_bot_px:
		falha.call("antecipação ou margem do bot não adaptou no fim")

	# Integração com fim de round: check_end fecha em empate aos 90 s.
	# Isola a meta de pontos: teste anterior pode ter fechado a partida reusando o sim.
	sim.pontos_time = [0, 0]
	sim.pontos_vencedor = -1
	sim.pontos_encerrada = false
	escondido_b.hp = escondido_b.maxhp * 0.60
	sim.P = [escondido_a, escondido_b]
	sim.mode = "ffa"
	sim.state = "play"
	sim.round_end_t = -1.0
	sim.round_winner = null
	sim.rodada = 1
	sim.reiniciar_zona()
	sim.rodada_t = 89.99
	sim.DT = 1.0 / 60.0   # passo fixo: numa máquina rápida o quadro anterior deixava um passo menor que o centésimo que falta
	sim.check_end()
	if sim.rodada_t > 90.0 or sim.round_end_t < 0.0 or sim.round_winner != null:
		falha.call("check_end não encerrou em empate aos 90 s")

	if sim.fx.banners[-2].s != "EMPATE":
		falha.call("empate no limite deve anunciar empate, sem derrota")

	# O convidado só lê o snapshot. Consultar o desenho não pode reabrir o círculo.
	sim.reiniciar_zona()
	for par in [[82.0, 0.1], [89.6, 0.005], [90.0, 0.0], [0.0, 1.0]]:
		sim.receber_zona(par[0], par[1])
		var espelho: Dictionary = sim.zona_estado()
		if absf(espelho.raio_m - raio_m * par[1]) > 0.001 or sim.zone_manager.tempo != par[0]:
			falha.call("snapshot da zona divergente em %.1f s" % par[0])

	sim.mode = "3x3"
	sim.score = [1, 1]
	sim.round_log = []
	sim.round_end_t = -1.0
	sim.reiniciar_zona()
	sim.rodada_t = 0.0
	sim.DT = 1.0 / 30.0  # passo controlado, sem herdar o delta do teste anterior
	for passo in range(2700):
		sim.check_end()
		if sim.round_end_t >= 0.0:
			if passo != 2699:
				falha.call("fim prematuro do 3x3 no passo %d" % (passo + 1))
			break
	if sim.rodada_t != 90.0 or sim.zona_raio_px() != 0.0:
		falha.call("o passo 2700 deve fechar com raio zero aos 90 s")
	if sim.score != [1, 1] or sim.round_log != [-1] or sim.round_end_t < 0.0:
		falha.call("empate no 3x3 deve fechar sem ponto")

	# Reset de rodada: tempo, raio, tolerância e decisão do bot voltam ao início.
	sim.P = lutadores
	sim.reiniciar_zona()
	if sim.zone_manager.tempo != 0.0 or absf(sim.zona_raio_px() / PPM - raio_m) > 0.05:
		falha.call("reset da rodada não reabriu a zona")
	if lutadores[1].zone_graca_usada:
		falha.call("reset da rodada não renovou a tolerância da nova rodada")

	for k in salvo:
		sim.set(k, salvo[k])
	sim.reiniciar_zona()
	print("   zona P0: raio %.2f m, round máximo 90 s, rodada de luta em %.1f s simulados, ok = %s" % [raio_m, tempo_fim, problemas.is_empty()])
	return problemas
