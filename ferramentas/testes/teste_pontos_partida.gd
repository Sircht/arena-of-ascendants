extends RefCounted
# Meta de pontos com matchpoint: bater a meta arma, vencer o round seguinte fecha.


static func rodar(g) -> Array:
	var PONTOS = load("res://nucleo/pontos_partida.gd")
	var SALA = load("res://rede/sala_personalizada.gd")
	var problemas: Array = []

	if PONTOS.meta_padrao() != 1300:
		problemas.append("meta_padrao da fonte única deveria continuar em 1300")
	if PONTOS.meta_limpa(1000) != 1000 or PONTOS.meta_limpa(50) != PONTOS.valor("meta_minima", 500):
		problemas.append("meta deveria respeitar o mínimo do slider")
	if PONTOS.meta_limpa(99999) != PONTOS.valor("meta_maxima", 3000):
		problemas.append("meta deveria respeitar o máximo do slider")
	if PONTOS.meta_limpa("xpto") != PONTOS.meta_limpa(PONTOS.meta_padrao()):
		problemas.append("meta inválida deveria cair no padrão")

	# bater a meta arma o matchpoint, não dá vitória na hora
	var r: Dictionary = PONTOS.somar([900, 700], 0, 100, 1000)
	if int(r["pontos"][0]) != 1000 or r["matchpoint"] != [0]:
		problemas.append("bater a meta deveria armar matchpoint do time: %s" % str(r))
	r = PONTOS.somar([750, 750], 1, 250, 1000)
	if r["matchpoint"] != [1]:
		problemas.append("round vencido batendo a meta arma matchpoint: %s" % str(r))
	if PONTOS.times_em_matchpoint([1000, 1000], 1000) != [0, 1]:
		problemas.append("dois times na meta é matchpoint duplo")
	# fecha só quem começou o round armado e venceu o round
	if PONTOS.vencedor_matchpoint([0], 0) != 0:
		problemas.append("armado vencendo o round fecha a partida")
	if PONTOS.vencedor_matchpoint([0], 1) != -1:
		problemas.append("rival vencendo o round não fecha, matchpoint continua")
	if PONTOS.vencedor_matchpoint([0, 1], 1) != 1:
		problemas.append("matchpoint duplo: o round decide")
	if PONTOS.vencedor_matchpoint([0], -1) != -1:
		problemas.append("empate de round não fecha matchpoint")
	if PONTOS.vencedor_por_pontos([600, 600]) != -2 or PONTOS.vencedor_por_pontos([700, 600]) != 0:
		problemas.append("fim pelo limite: mais pontos vence, igual empata")

	var cfg: Dictionary = SALA.padrao("Christopher")
	if int(cfg.get("meta_pontos", 0)) != PONTOS.meta_padrao() or int(cfg["meta_pontos"]) != 1300:
		problemas.append("sala deveria nascer com a meta padrão")
	var limpa: Dictionary = SALA.limpar_cfg({"meta_pontos": 1500}, [], cfg)
	if int(limpa["meta_pontos"]) != 1500:
		problemas.append("slider da sala deveria mudar a meta: %s" % str(limpa))
	limpa = SALA.limpar_cfg({"meta_pontos": 99999}, [], cfg)
	if int(limpa["meta_pontos"]) != PONTOS.valor("meta_maxima", 3000):
		problemas.append("meta da rede deveria ser limitada pelo anfitrião")

	# simulação pelo main: bater a meta não encerra, fechar exige o round seguinte
	var antes_pontos: Array = g.pontos_time.duplicate()
	var antes_meta: int = g.meta_pontos_partida
	var antes_venc: int = g.pontos_vencedor
	var antes_armados: Array = g.pontos_matchpoint.duplicate()
	g.pontos_time = [950, 100]
	g.meta_pontos_partida = 1000
	g.pontos_vencedor = -1
	g.pontos_encerrada = false
	g.pontos_matchpoint = []
	g.matchpoint_avisados = []
	var modo_antes: String = g.mode
	g.mode = "3x3"
	g.somar_pontos_time(0, 100, "")
	if g.pontos_vencedor != -1 or g.placar_pontos_texto() != "1050★ x 100":
		problemas.append("bater a meta não deveria encerrar: %s" % g.placar_pontos_texto())
	if g.fechar_matchpoint(0):
		problemas.append("vencer o mesmo round em que bateu a meta não fecha")
	g.armar_matchpoint_do_round()
	if g.pontos_matchpoint != [0] or g.matchpoint_texto() != "MATCHPOINT":
		problemas.append("round seguinte deveria começar armado: %s" % str(g.pontos_matchpoint))
	if g.fechar_matchpoint(1):
		problemas.append("rival vencendo o round de matchpoint não fecha")
	# rival também bate a meta: matchpoint duplo, próximo round decide
	g.somar_pontos_time(1, 1000, "")
	g.armar_matchpoint_do_round()
	if g.pontos_matchpoint != [0, 1] or g.matchpoint_texto() != "MATCHPOINT DUPLO":
		problemas.append("rival na meta deveria virar matchpoint duplo: %s" % str(g.pontos_matchpoint))
	if not g.fechar_matchpoint(1) or g.pontos_vencedor != 1:
		problemas.append("matchpoint duplo: vencedor do round fecha a partida")
	# teto de rounds espera quem já bateu a meta, até quem bateu na última rodada
	g.pontos_matchpoint = []
	if g.limite_de_rounds(12, 12) or not g.limite_de_rounds(12 + g.pcfg("rounds_extra_matchpoint", 6), 12):
		problemas.append("teto deveria esperar o round decisivo do matchpoint")
	g.pontos_time = [900, 800]
	if not g.limite_de_rounds(12, 12):
		problemas.append("sem ninguém na meta, o teto encerra por pontos")
	problemas.append_array(_avisos_por_ponto_de_vista(g))
	g.mode = modo_antes
	g.pontos_time = antes_pontos
	g.meta_pontos_partida = antes_meta
	g.pontos_vencedor = antes_venc
	g.pontos_matchpoint = antes_armados
	g.pontos_encerrada = false


	# calibragem 5 a 7 minutos, media de 6 (Christopher, 15/12/2026)
	if PONTOS.meta_padrao() != 1300 or PONTOS.valor("pontos_eliminacao", 0) != 100 or PONTOS.valor("pontos_round", 0) != 200 or PONTOS.valor("pontos_objetivo", 0) != 100:
		problemas.append("calibragem da meta fora do combinado 1300/100/200/100 com matchpoint")
	var sim_dur := _simular_duracao_media_min(PONTOS)
	if sim_dur < 5.0 or sim_dur > 7.0:
		problemas.append("simulacao de duracao fora de 5 a 7 min: %.2f" % sim_dur)
	var tela_mp := FileAccess.get_file_as_string("res://main.gd")
	if not tela_mp.contains("MATCHPOINT") or not tela_mp.contains("fechar_matchpoint"):
		problemas.append("banner e fechamento de MATCHPOINT fora do main")
	# texto de pontos vai para a fila compacta acima das skills, nunca banner central
	var main_txt := FileAccess.get_file_as_string("res://main.gd").replace("\r\n", "\n")
	# Exercita o placar com jogador no segundo time, sem depender do arquivo da implementação.
	var popups = preload("res://mundo/fx.gd").new()
	var jogo := {"mode": "3x3", "pontos_encerrada": false, "net": g.net,
		"pontos_time": [0, 0], "meta_pontos_partida": 1300, "P": [{"team": 1}], "fx": popups}
	g.PLACAR_PARTIDA.somar_pontos_time(jogo, 0, 100, "RIVAL")
	if not popups.pontos_hud.is_empty() or not popups.banners.is_empty():
		problemas.append("popup de pontos deveria ser só do time do jogador")
	g.PLACAR_PARTIDA.somar_pontos_time(jogo, 1, 150, "OBJETIVO")
	if jogo.pontos_time != [100, 150] or popups.pontos_hud.size() != 1 or popups.pontos_hud[0].s != "+150 OBJETIVO" or not popups.banners.is_empty():
		problemas.append("pontos próprios deveriam usar a fila acima das skills sem banner")
	# texto flutuante tem dono: segue o lutador e some se ele esta escondido
	if not main_txt.contains('"dono_ref": t') or not main_txt.contains("seen_by(visao_time(), dono)"):
		problemas.append("texto flutuante deveria seguir o dono e respeitar fog/moita")
	var fx = load("res://mundo/fx.gd").new()
	fx.pontos("+100 ELIMINAÇÃO", Color(1, 0.85, 0.3))
	fx.pontos("+150 OBJETIVO", Color(1, 0.85, 0.3))
	fx.pontos("+250 ROUND", Color(1, 0.85, 0.3))
	fx.pontos("+100 ELIMINAÇÃO", Color(1, 0.85, 0.3))
	if fx.pontos_hud.size() != 3 or not fx.banners.is_empty():
		problemas.append("fila de pontos deveria ter 3 itens sem banner: %d" % fx.pontos_hud.size())
	var cfg_hud: Dictionary = fx._cfg_pontos_hud()
	if float(cfg_hud.get("y_base", 999)) > 510.0:
		problemas.append("pontos deveriam ficar acima da barra da ult e das skills")
	fx.update(2.0)
	if not fx.pontos_hud.is_empty():
		problemas.append("fila de pontos deveria sumir com fade apos a duracao")
	var tela := FileAccess.get_file_as_string("res://interface/ui_lan.gd")
	if not tela.contains("meta_slider_rect") or not tela.contains("META DE PONTOS"):
		problemas.append("slider da meta fora da tela da sala")
	problemas.append_array(_rodada_decisiva_no_todos_contra_todos(g))
	return problemas


# Cada PC lê o matchpoint do próprio lado, uma vez só, e nada vai para a rede.
static func _avisos_por_ponto_de_vista(g) -> Array:
	var problemas: Array = []
	var estado: String = g.state
	var fx_antes = g.fx
	var P_antes: Array = g.P
	var venc: int = g.pontos_vencedor
	var fim_t: float = g.round_end_t
	g.state = "play"
	g.pontos_vencedor = -1
	g.round_end_t = -1.0
	g.card_open = false
	var eu = g.Fighter.new()
	g.P = [eu]
	for caso in [[0, "MATCHPOINT! VENÇA O PRÓXIMO ROUND", "MATCHPOINT · VENÇA O ROUND E FECHE!"],
			[1, "MATCHPOINT RIVAL NO PRÓXIMO ROUND", "MATCHPOINT RIVAL · NÃO DEIXE FECHAR!"]]:
		eu.team = caso[0]
		g.fx = load("res://mundo/fx.gd").new()
		g.fx.rec = []
		g.pontos_time = [1050, 100]
		g.pontos_matchpoint = []
		g.matchpoint_avisados = []
		g.matchpoint_rodada_avisada = []
		g.passo_matchpoint()
		g.passo_matchpoint()
		if g.fx.avisos_na_ordem() != [caso[1]]:
			problemas.append("aviso de meta batida errado para o time %d: %s" % [caso[0], g.fx.avisos_na_ordem()])
		# fim de rodada cobre o aviso, mas ele tem que voltar e não sumir da fila
		g.fx.banner("VOCÊ VENCEU O ROUND!", Color.WHITE, 44, 2.0)
		g.fx.banner("Você está em 1º", Color.WHITE, 26, 2.0)
		g.fx.update(1.6)
		if g.fx.aviso_atual_texto() != caso[1]:
			problemas.append("aviso de matchpoint sumiu depois do fim da rodada: %s" % g.fx.aviso_atual_texto())
		g.fx.banners.clear()
		g.armar_matchpoint_do_round()
		g.passo_matchpoint()
		g.passo_matchpoint()
		if g.fx.avisos_na_ordem() != [caso[2]]:
			problemas.append("aviso da rodada decisiva errado para o time %d: %s" % [caso[0], g.fx.avisos_na_ordem()])
		if g.fx.rec.any(func(e): return str(e).contains("MATCHPOINT")):
			problemas.append("aviso de matchpoint do anfitrião não pode ir para o convidado")
	g.P = P_antes
	g.fx = fx_antes
	g.state = estado
	g.pontos_vencedor = venc
	g.round_end_t = fim_t
	g.matchpoint_avisados = []
	g.matchpoint_rodada_avisada = []
	return problemas


# Partida de verdade: passa da rodada 6, bate a meta, defende, e só fecha quem
# estava em matchpoint. Quem fecha é o 1º mesmo com menos pontos que o rival.
static func _rodada_decisiva_no_todos_contra_todos(g) -> Array:
	var problemas: Array = []
	g.mode = "ffa"
	g.ffa_n = 3
	g.ffa_duplas = false
	g.foe_cls = []
	g.begin()
	if g.state != "play":
		g.start_round()
	g.rodada = 6
	_vencer(g, 2)
	if g.state != "play" or g.rodada != 7:
		problemas.append("sem ninguém na meta a partida não pode acabar na rodada 6: %s %d" % [g.state, g.rodada])
	g.pontos_time[0] = 1250
	g.pontos_time[1] = 1600
	_vencer(g, 0)   # bate a meta vencendo: ainda não fecha
	if g.state != "play" or g.pontos_matchpoint != [0, 1]:
		problemas.append("vencer batendo a meta deveria levar à rodada decisiva: %s %s" % [g.state, g.pontos_matchpoint])
	_vencer(g, 2)   # quem não está na meta vence: a partida continua
	if g.state != "play" or g.pontos_vencedor != -1:
		problemas.append("rival de fora vencendo deveria manter a partida aberta")
	g.pontos_time[1] = 2500
	_vencer(g, 0)
	if g.state != "over" or g.pontos_vencedor != 0:
		problemas.append("quem estava em matchpoint e venceu deveria fechar: %s %d" % [g.state, g.pontos_vencedor])
	if g.ffa_rank(g.P[0]) != 1 or g.ffa_rank(g.P[1]) != 2:
		problemas.append("quem fechou o matchpoint é o 1º, mesmo com menos pontos")
	g.boletim.fechar(g)
	if int(g.boletim.final.lista[0].lugar) != 1 or int(g.boletim.final.lista[1].lugar) != 2:
		problemas.append("boletim e ouro deveriam seguir quem fechou o matchpoint")
	return problemas


static func _vencer(g, time: int) -> void:
	g.card_open = false
	for m in g.P:
		m.hp = m.maxhp if m.team == time else 0.0
	g.check_end()
	g.round_end_t = 0.0
	g.check_end()
	g.card_open = false


# Monte Carlo deterministico com o round extra de matchpoint (LCG proprio):
# 3x3, round medio de 62 s com teto de 90 s, 3,5 s entre rounds, 30 s de
# selecao inicial. Vencedor do round elimina 1 a 3, perdedor 0 a 2, objetivo
# com 35 por cento para o vencedor e 20 para o perdedor.
static func _simular_duracao_media_min(PONTOS) -> float:
	var meta: int = PONTOS.meta_padrao()
	var elim: int = PONTOS.valor("pontos_eliminacao", 100)
	var rnd_pts: int = PONTOS.valor("pontos_round", 200)
	var obj: int = PONTOS.valor("pontos_objetivo", 100)
	var cap: int = PONTOS.valor("maximo_rounds", 12) + PONTOS.valor("rounds_extra_matchpoint", 6)
	var estado := 15122026
	var total_min := 0.0
	var partidas := 4000
	for partida in range(partidas):
		var pts := [0, 0]
		var t := 30.0
		var armados: Array = []
		for r in range(cap):
			estado = int((estado * 1103515245 + 12345) % 2147483648)
			var u1 := float(estado) / 2147483648.0
			estado = int((estado * 1103515245 + 12345) % 2147483648)
			var u2 := float(estado) / 2147483648.0
			var dur := clampf(62.0 + (u1 + u2 - 1.0) * 24.0, 30.0, 90.0) + 3.5
			t += dur
			estado = int((estado * 1103515245 + 12345) % 2147483648)
			var p_venc := 0.5 + (0.06 if pts[0] > pts[1] else (-0.06 if pts[1] > pts[0] else 0.0))
			var w := 0 if float(estado) / 2147483648.0 < p_venc else 1
			var l := 1 - w
			estado = int((estado * 1103515245 + 12345) % 2147483648)
			var uw := float(estado) / 2147483648.0
			var kw := 1 if uw < 0.15 else (2 if uw < 0.5 else 3)
			estado = int((estado * 1103515245 + 12345) % 2147483648)
			var ul := float(estado) / 2147483648.0
			var kl := 0 if ul < 0.35 else (1 if ul < 0.8 else 2)
			estado = int((estado * 1103515245 + 12345) % 2147483648)
			var obj_w := obj if float(estado) / 2147483648.0 < 0.35 else 0
			estado = int((estado * 1103515245 + 12345) % 2147483648)
			var obj_l := obj if float(estado) / 2147483648.0 < 0.2 else 0
			pts[w] += rnd_pts + kw * elim + obj_w
			pts[l] += kl * elim + obj_l
			# matchpoint: só fecha quem começou o round na meta e venceu o round
			if w in armados:
				break
			armados = PONTOS.times_em_matchpoint(pts, meta)
			if r + 1 >= PONTOS.valor("maximo_rounds", 12) and armados.is_empty():
				break
		total_min += t / 60.0
	return total_min / float(partidas)
