extends RefCounted
# META DE PONTOS DA PARTIDA: regra pura, sem desenho e sem rede.
# Números em data/pontos_partida.json. Quem manda é o anfitrião (main.gd chama
# somar e o snapshot leva o placar aos convidados). Testes em
# ferramentas/testes/teste_pontos_partida.gd.

const ARQ := "res://data/pontos_partida.json"

static var _cfg_cache := {}


static func dados() -> Dictionary:
	if _cfg_cache.is_empty():
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(ARQ)) == OK and j.data is Dictionary:
			_cfg_cache = j.data
	return _cfg_cache


static func valor(chave: String, padrao: int) -> int:
	return int(dados().get(chave, padrao))


static func meta_padrao() -> int:
	var cfg := dados()
	assert(cfg.has("meta_padrao"), "data/pontos_partida.json precisa definir meta_padrao")
	var bruta = cfg["meta_padrao"]
	assert(typeof(bruta) in [TYPE_INT, TYPE_FLOAT], "meta_padrao precisa ser um número")
	assert(float(bruta) == floor(float(bruta)), "meta_padrao precisa ser inteiro")
	var meta := int(bruta)
	var minima := valor("meta_minima", 500)
	var maxima := valor("meta_maxima", 3000)
	var passo := maxi(1, valor("meta_passo", 100))
	assert(meta >= minima and meta <= maxima and posmod(meta - minima, passo) == 0,
		"meta_padrao precisa respeitar os limites e o passo configurados")
	return meta


# Meta vinda da sala ou da rede: sempre dentro dos limites e no passo do slider.
static func meta_limpa(bruta) -> int:
	var minima := valor("meta_minima", 500)
	var maxima := valor("meta_maxima", 3000)
	var passo := maxi(1, valor("meta_passo", 100))
	if typeof(bruta) not in [TYPE_INT, TYPE_FLOAT]:
		return clampi(meta_padrao(), minima, maxima)
	var meta := clampi(int(round(float(bruta) / float(passo))) * passo, minima, maxima)
	return meta


# Soma pontos para um time. Atingir a meta NÃO encerra a partida: o time
# entra em MATCHPOINT e precisa vencer um round que comece depois disso.
# Devolve o placar novo e os times em matchpoint pelo placar. Time fora da
# lista cresce a lista, para o Caos com mais de dois lados usar a mesma regra.
static func somar(pontos: Array, time: int, quantos: int, meta: int) -> Dictionary:
	var novo := pontos.duplicate()
	if time < 0 or quantos <= 0:
		return {"pontos": novo, "matchpoint": times_em_matchpoint(novo, meta)}
	while novo.size() <= time:
		novo.append(0)
	novo[time] = int(novo[time]) + quantos
	return {"pontos": novo, "matchpoint": times_em_matchpoint(novo, meta)}


# Times que já bateram a meta e estão em matchpoint (um, ou vários no duplo).
static func times_em_matchpoint(pontos: Array, meta: int) -> Array:
	var times: Array = []
	for i in range(pontos.size()):
		if int(pontos[i]) >= meta:
			times.append(i)
	return times


# Fecha a partida: só vence quem começou o round em matchpoint (armados é a
# foto do começo do round) e venceu esse round. Se o time em matchpoint
# perder, continua em matchpoint no round seguinte, porque os pontos não
# descem. Se o rival também bater a meta, vira matchpoint duplo e o próximo
# round decide. Empate de round (-1) não fecha nada.
static func vencedor_matchpoint(armados: Array, vencedor_do_round: int) -> int:
	return vencedor_do_round if vencedor_do_round in armados else -1


# Fim pelo limite de rounds ou de tempo: mais pontos vence, igual é empate (-2).
static func vencedor_por_pontos(pontos: Array) -> int:
	var melhor := -1
	var melhor_pts := -1
	var empate := false
	for i in range(pontos.size()):
		var p := int(pontos[i])
		if p > melhor_pts:
			melhor = i
			melhor_pts = p
			empate = false
		elif p == melhor_pts:
			empate = true
	if empate:
		return -2
	return melhor
