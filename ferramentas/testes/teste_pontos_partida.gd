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
	# teto de rounds espera o matchpoint armado
	g.pontos_matchpoint = [0]
	if g.limite_de_rounds(12, 12) or not g.limite_de_rounds(12 + g.pcfg("rounds_extra_matchpoint", 6), 12):
		problemas.append("teto deveria esperar o round decisivo do matchpoint")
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
	var main_txt := FileAccess.get_file_as_string("res://main.gd")
	if not main_txt.contains('fx.pontos("+%d %s"') or main_txt.contains('fx.banner("+%d %s"'):
		problemas.append("pontos deveriam usar fx.pontos acima das skills, nao banner central")
	# popup de pontos e so do seu time: +100 de kill alheia nao pode parecer seu
	if not main_txt.contains("time == P[0].team:\n\t\tfx.pontos"):
		problemas.append("popup de pontos deveria ser so do time do jogador")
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
	return problemas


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
