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


# Meta vinda da sala ou da rede: sempre dentro dos limites e no passo do slider.
static func meta_limpa(bruta) -> int:
	var minima := valor("meta_minima", 300)
	var maxima := valor("meta_maxima", 3000)
	var passo := maxi(1, valor("meta_passo", 100))
	if typeof(bruta) not in [TYPE_INT, TYPE_FLOAT]:
		return clampi(valor("meta_padrao", 1000), minima, maxima)
	var meta := clampi(int(round(float(bruta) / float(passo))) * passo, minima, maxima)
	return meta


# Soma pontos para um time. Devolve o placar novo e quem atingiu a meta
# (vencedor -1 = ninguém ainda). Time fora da lista cresce a lista, para o
# Caos com mais de dois lados usar a mesma regra.
static func somar(pontos: Array, time: int, quantos: int, meta: int) -> Dictionary:
	var novo := pontos.duplicate()
	if time < 0 or quantos <= 0:
		return {"pontos": novo, "vencedor": vencedor(novo, meta)}
	while novo.size() <= time:
		novo.append(0)
	novo[time] = int(novo[time]) + quantos
	return {"pontos": novo, "vencedor": vencedor(novo, meta)}


# Primeiro time na meta vence. Se dois cruzarem no mesmo evento, vence quem
# tiver mais pontos; empatados na meta é empate (-2).
static func vencedor(pontos: Array, meta: int) -> int:
	var melhor := -1
	var melhor_pts := meta - 1
	var empate := false
	for i in range(pontos.size()):
		var p := int(pontos[i])
		if p < meta:
			continue
		if p > melhor_pts:
			melhor = i
			melhor_pts = p
			empate = false
		elif p == melhor_pts:
			empate = true
	if empate:
		return -2
	return melhor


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
