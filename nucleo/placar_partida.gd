extends RefCounted
## Coordena placar e avisos. O estado fica na partida para preservar os snapshots.
const PONTOS := preload("res://nucleo/pontos_partida.gd")

# ---------------------------------------------------------------- meta de pontos
# Eliminação, rodada vencido e objetivo somam para o time. Quem atingir a meta
# entra em MATCHPOINT e só vence ganhando uma rodada que comece depois disso;
# no limite de rodadas, mais pontos vence e igual empata.
# Só a simulação local/anfitriã soma: o convidado recebe o placar no snapshot.
static func pcfg(_jogo, k: String, def: int) -> int:
	return PONTOS.valor(k, def)


static func definir_meta_pontos(jogo, bruta) -> void:
	jogo.meta_pontos_partida = PONTOS.meta_limpa(bruta)


static func somar_pontos_time(jogo, time: int, quantos: int, motivo := "") -> void:
	if jogo.mode in ["treino", "runas"] or jogo.pontos_encerrada or quantos <= 0 or time < 0:
		return
	if jogo.net.is_client_match():
		return
	var r: Dictionary = PONTOS.somar(jogo.pontos_time, time, quantos, jogo.meta_pontos_partida)
	jogo.pontos_time = r["pontos"]
	# Popup acima das skills e SO do seu time: ponto de kill alheia (outro
	# time no FFA, rival no 3x3) lia como se fosse seu. Rival le no placar
	# e nos avisos de matchpoint (passo_matchpoint).
	if motivo != "" and not jogo.P.is_empty() and jogo.fx != null and time == jogo.P[0].team:
		jogo.fx.pontos("+%d %s" % [quantos, motivo], Color(1, 0.85, 0.3))   # acima das skills, nao no meio da tela


# times que já bateram a meta pelo placar (matchpoint pendente ou armado)
static func times_em_matchpoint(jogo) -> Array:
	return PONTOS.times_em_matchpoint(jogo.pontos_time, jogo.meta_pontos_partida)


static func em_matchpoint(jogo, time: int) -> bool:
	return time in times_em_matchpoint(jogo)


# foto do começo da rodada: quem já estava na meta joga esta rodada pelo título.
# Quem bater a meta no meio da rodada só entra na rodada seguinte.
static func armar_matchpoint_do_round(jogo) -> void:
	jogo.pontos_matchpoint = times_em_matchpoint(jogo)


# Avisos de matchpoint, olhando só o placar que cada PC já tem (o convidado
# recebe pelo snapshot). Assim cada jogador lê do ponto de vista dele: "vença"
# para quem está em matchpoint, "não deixe fechar" para os outros.
static func passo_matchpoint(jogo) -> void:
	if jogo.mode == "runas":
		jogo.HUD_RUNAS.avisar(jogo)
		return
	if jogo.state != "play" or jogo.mode == "treino" or jogo.P.is_empty() or jogo.fx == null or jogo.pontos_vencedor != -1:
		return
	var na_meta := times_em_matchpoint(jogo)
	# rodada decisiva começou (cartas já escolhidas): avisa uma vez por rodada
	if not jogo.card_open and jogo.round_end_t < 0.0 and not jogo.pontos_matchpoint.is_empty():
		var chave := [jogo.rodada, jogo.score.duplicate(), jogo.pontos_matchpoint.duplicate()]
		if chave != jogo.matchpoint_rodada_avisada:
			jogo.matchpoint_rodada_avisada = chave
			jogo.matchpoint_avisados = na_meta.duplicate()
			var meu: bool = jogo.P[0].team in jogo.pontos_matchpoint
			_aviso_local(jogo, matchpoint_texto(jogo) + (" · VENÇA O ROUND E FECHE!" if meu else " RIVAL · NÃO DEIXE FECHAR!"),
				Color(1.0, 0.85, 0.3) if meu else Color(1.0, 0.5, 0.4), 40, "match_point")
			jogo.narracao_anunciar("matchpoint_jogador" if meu else "matchpoint_rival")
			return
	# alguém acabou de bater a meta: a próxima rodada é a decisiva
	var novos := na_meta.filter(func(t): return not t in jogo.matchpoint_avisados)
	if not novos.is_empty():
		jogo.matchpoint_avisados = na_meta.duplicate()
		var eu: bool = jogo.P[0].team in novos
		_aviso_local(jogo, "MATCHPOINT! VENÇA O PRÓXIMO ROUND" if eu else "MATCHPOINT RIVAL NO PRÓXIMO ROUND",
			Color(1.0, 0.85, 0.3) if eu else Color(1.0, 0.5, 0.4), 40, "round_final")
		return
	# quase lá: só o seu time, uma vez por partida
	var meus := pontos_do_time(jogo, jogo.P[0].team)
	var limiar := int(ceil(float(jogo.meta_pontos_partida) * float(pcfg(jogo, "matchpoint_pct", 90)) / 100.0))
	if not jogo.quase_avisado and meus >= limiar and meus < jogo.meta_pontos_partida:
		jogo.quase_avisado = true
		_aviso_local(jogo, "QUASE LÁ · FALTAM %d PONTOS PARA O MATCHPOINT" % (jogo.meta_pontos_partida - meus), Color(1.0, 0.85, 0.3), 30)


# aviso e som só deste PC: não vai para os convidados, que montam o deles
static func _aviso_local(jogo, texto: String, cor: Color, tamanho: int, som := "") -> void:
	var gravando = jogo.fx.rec
	jogo.fx.rec = null
	jogo.fx.banner(texto, cor, tamanho, 2.0, 220.0)
	jogo.fx.rec = gravando
	if som != "":
		var gravando_som = jogo.sfx.rec
		jogo.sfx.rec = null
		jogo.sfx.play(som, -2.0)
		jogo.sfx.rec = gravando_som


# fim de rodada: fecha a partida só se o vencedor da rodada começou em
# matchpoint. Perdeu a rodada, continua em matchpoint no próximo.
static func fechar_matchpoint(jogo, vencedor_do_round: int) -> bool:
	var v := PONTOS.vencedor_matchpoint(jogo.pontos_matchpoint, vencedor_do_round)
	if v == -1:
		return false
	jogo.pontos_vencedor = v
	return true


# teto de rodadas (maximo_rounds em data/pontos_partida.json): é só uma trava
# para a partida não ficar sem fim. Se alguém já bateu a meta, mesmo que na
# última rodada, o teto espera a rodada decisiva (rounds_extra_matchpoint).
static func limite_de_rounds(jogo, rounds_jogados: int, teto: int) -> bool:
	if rounds_jogados < teto:
		return false
	if times_em_matchpoint(jogo).is_empty():
		return true
	return rounds_jogados >= teto + pcfg(jogo, "rounds_extra_matchpoint", 6)


static func matchpoint_texto(jogo) -> String:
	var n := times_em_matchpoint(jogo).size()
	if n == 0:
		return ""
	return "MATCHPOINT" if n == 1 else ("MATCHPOINT DUPLO" if n == 2 else "MATCHPOINT MÚLTIPLO")


static func pontos_do_time(jogo, time: int) -> int:
	return int(jogo.pontos_time[time]) if time >= 0 and time < jogo.pontos_time.size() else 0


static func placar_pontos_texto(jogo) -> String:
	# formato livre por cor: só as cores em jogo, na ordem das cores
	var cores: Array = jogo.equipes_partida.duplicate()
	if cores.is_empty() and jogo.mode == "ffa":
		for m in jogo.P:
			if not m.team in cores:
				cores.append(m.team)
		cores.sort()
	if not cores.is_empty():
		return " x ".join(cores.map(func(c): return _pontos_marcados(jogo, int(c))))
	if jogo.pontos_time.size() == 2:
		return "%s x %s" % [_pontos_marcados(jogo, 0), _pontos_marcados(jogo, 1)]
	var partes: Array = []
	for i in range(jogo.pontos_time.size()):
		partes.append(_pontos_marcados(jogo, i))
	return " x ".join(partes)


# placar marca quem está em matchpoint com estrela: 1350★ x 900
static func _pontos_marcados(jogo, time: int) -> String:
	return str(pontos_do_time(jogo, time)) + ("★" if em_matchpoint(jogo, time) else "")


# Nome do formato pelo tamanho das equipes: todos contra todos, duplas ou equipes.
static func ffa_rotulo_formato(jogo) -> String:
	var tamanhos := {}
	for m in jogo.P:
		tamanhos[m.team] = int(tamanhos.get(m.team, 0)) + 1
	if tamanhos.is_empty():
		return "TODOS CONTRA TODOS"
	var maior := 0
	for cor in tamanhos:
		maior = maxi(maior, int(tamanhos[cor]))
	if maior == 1:
		return "TODOS CONTRA TODOS"
	if maior == 2 and tamanhos.size() > 2:
		return "DUPLAS"
	return "EQUIPES POR COR"


# vencedor final: quem fechou o matchpoint, senão mais pontos no limite (-2 empate)
static func vencedor_pontos_final(jogo) -> int:
	if jogo.pontos_vencedor != -1:
		return jogo.pontos_vencedor
	return PONTOS.vencedor_por_pontos(jogo.pontos_time)
