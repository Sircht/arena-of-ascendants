extends RefCounted
# PESO DE CADA PARTE DO QUADRO: quanto a luta, os bots, a cena 3D, a interface e o envio do desenho gastam.
#
# Só mede partida de verdade (nunca treino), com a janela em foco e com "Enviar dados anônimos" ligado. No fim da
# partida sai um evento só, "quadro_partes" (nucleo/telemetria.gd), com médias em milissegundos. Nada do jogador vai junto.
#
# Os quadros são guardados em faixas de 1 ms, com a soma das partes de cada faixa. Assim dá para comparar o quadro
# comum com o 1% mais lento, que é o que se sente como travada, sem guardar quadro por quadro.
#
# Uso: `var t := MEDIDOR.agora()` antes do trecho e `MEDIDOR.somar(MEDIDOR.BOTS, t)` depois.

enum { LUTA, BOTS, CENA, INTERFACE, ENVIO, PLACA }
const NOMES := ["luta", "bots", "cena", "interface", "envio", "placa"]
const PARTES := 6
const FAIXAS := 200          # a última junta tudo de 199 ms para cima
const MINIMO_QUADROS := 600  # partida curta demais não diz nada
const LENTO_MS := 50.0

static var ligado := false
static var _inicio_us := 0
static var _atual := PackedFloat64Array()
static var _quantos := PackedInt32Array()
static var _duracao := PackedFloat64Array()
static var _somas := PackedFloat64Array()


static func zerar() -> void:
	ligado = false
	_inicio_us = 0
	_atual.resize(PARTES)
	_atual.fill(0.0)
	_quantos.resize(FAIXAS)
	_quantos.fill(0)
	_duracao.resize(FAIXAS)
	_duracao.fill(0.0)
	_somas.resize(FAIXAS * PARTES)
	_somas.fill(0.0)


static func agora() -> int:
	return Time.get_ticks_usec() if ligado else 0


static func somar(parte: int, desde_us: int) -> void:
	if ligado and desde_us > 0:
		_atual[parte] += (Time.get_ticks_usec() - desde_us) / 1000.0


## Começo de um quadro: fecha o anterior e diz se o próximo conta.
static func quadro(jogo, vale: bool) -> void:
	var us := Time.get_ticks_usec()
	if ligado and _inicio_us > 0:
		var tela: RID = jogo.get_viewport().get_viewport_rid()
		_atual[ENVIO] = RenderingServer.viewport_get_measured_render_time_cpu(tela) + RenderingServer.get_frame_setup_time_cpu()
		_atual[PLACA] = RenderingServer.viewport_get_measured_render_time_gpu(tela)
		_atual[LUTA] = maxf(0.0, _atual[LUTA] - _atual[BOTS])   # os bots pensam dentro da luta
		guardar((us - _inicio_us) / 1000.0, _atual)
	if _quantos.is_empty():
		zerar()
	ligado = vale
	_inicio_us = us if vale else 0
	_atual.fill(0.0)


static func guardar(ms: float, partes: PackedFloat64Array) -> void:
	var f := clampi(int(ms), 0, FAIXAS - 1)
	_quantos[f] += 1
	_duracao[f] += ms
	for p in PARTES:
		_somas[f * PARTES + p] += partes[p]


## O resumo da partida, ou vazio quando mediu pouco.
static func resumo() -> Dictionary:
	var total := 0
	for n in _quantos:
		total += n
	if total < MINIMO_QUADROS:
		return {}
	var r := {"quadros": total}
	_juntar(r, "", total)
	_juntar(r, "_lento", maxi(1, total / 100))
	r["fps"] = snappedf(1000.0 / maxf(0.01, r["quadro"]), 0.1)
	r["fps_1_pior"] = snappedf(1000.0 / maxf(0.01, r["quadro_lento"]), 0.1)
	var acima := 0
	for f in range(int(LENTO_MS), FAIXAS):
		acima += _quantos[f]
	r["acima_50ms"] = acima
	return r


# médias dos `alvo` quadros mais lentos; a faixa onde a conta acaba entra na proporção que falta
static func _juntar(r: Dictionary, fim: String, alvo: int) -> void:
	var falta := float(alvo)
	var ms := 0.0
	var soma := PackedFloat64Array()
	soma.resize(PARTES)
	for f in range(FAIXAS - 1, -1, -1):
		if _quantos[f] == 0:
			continue
		var parte := minf(1.0, falta / _quantos[f])
		ms += _duracao[f] * parte
		for p in PARTES:
			soma[p] += _somas[f * PARTES + p] * parte
		falta -= _quantos[f] * parte
		if falta <= 0.0:
			break
	r["quadro" + fim] = snappedf(ms / alvo, 0.01)
	var medido := 0.0
	for p in PARTES:
		r[NOMES[p] + fim] = snappedf(soma[p] / alvo, 0.01)
		if p != PLACA:   # a placa trabalha ao mesmo tempo que o processador
			medido += soma[p]
	r["resto" + fim] = snappedf(maxf(0.0, ms - medido) / alvo, 0.01)
