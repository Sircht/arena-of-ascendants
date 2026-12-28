extends RefCounted
# ZoneManager: regra independente da zona segura circular.
# Calcula centro, raio contínuo por fases, dano percentual, avisos e
# ponto seguro dos bots. Quem aplica dano continua sendo main.gd por dmg(),
# a via existente de combate. Quem desenha é arena3d/jogo_base.gd.
# Números configuráveis em data/balance.json, bloco "zona".

const PPM := 24.0
const Zona := preload("res://nucleo/zona.gd")  # contas puras: k_em, raio, centro, u e dano

# O círculo abre em base_m e anda até base_m + destino_m conforme fecha. Como destino_m é menor que o raio
# inicial, o círculo novo sempre cabe dentro do anterior: nenhum lugar volta a ficar seguro.
# O centro sai do raio atual, então o convidado só precisa do raio e do destino.
var base_px := Vector2.ZERO
var base_m := Vector2.ZERO
var destino_m := Vector2.ZERO
var centro_m: Vector2:
	get: return base_m + destino_m * (1.0 - fracao_atual())
var centro_px: Vector2:
	get: return base_px + destino_m * PPM * (1.0 - fracao_atual())
var raio_inicial_px := 1.0
var raio_final_px := 0.0
var raio_atual_px := 1.0
var tempo := 0.0
var duracao_total := 90.0
var tempo_maximo_round := 90.0
var comeca_em := 30.0
var aviso_antes := 5.0
var pulso_fase_antes := 3.0
var tolerancia_primeira_exposicao := 0.5
var tick_dano := 0.5
var morte_subita_dano_inicial := 0.2
var morte_subita_aumento_s := 0.05
var morte_subita_dano_maximo := 1.0
var margem_bot_px := 54.0
var antecipacao_bot := 6.0
var decisao_bot := 0.35
var fases: Array = []
var _avisou := false
var _comecou := false
var _pulsos_avisados := {}


func configurar(cfg: Dictionary, centro_base_px: Vector2, meia_diagonal_px: float) -> void:
	base_m = _vetor(cfg.get("centro_m", [0.0, 0.0]))
	base_px = Zona.centro_px(centro_base_px, base_m)
	var raio_m := float(cfg.get("raio_inicial_m", 0.0))
	if raio_m > 0.0:
		raio_inicial_px = raio_m * PPM
	else:
		raio_inicial_px = meia_diagonal_px * clampf(float(cfg.get("raio_inicial_fracao_diagonal", 0.85)), 0.05, 1.5)
	fases = cfg.get("fases", []).duplicate(true)
	if fases.is_empty():
		fases = [{"inicio": 0.0, "fim": 90.0, "raio_inicio": 1.0, "raio_fim": 0.0, "dano_pct_maxhp_s": 0.01}]
	fases.sort_custom(func(a, b): return float(a.get("inicio", 0.0)) < float(b.get("inicio", 0.0)))
	duracao_total = float(cfg.get("duracao_total", float(fases[-1].get("fim", 90.0))))
	tempo_maximo_round = maxf(0.001, float(cfg.get("tempo_maximo_round", duracao_total)))
	raio_final_px = raio_inicial_px * clampf(float(fases[-1].get("raio_fim", 0.0)), 0.0, 1.0)
	comeca_em = duracao_total
	for fase in fases:
		if float(fase.get("raio_fim", 1.0)) < float(fase.get("raio_inicio", 1.0)):
			comeca_em = float(fase.get("inicio", 0.0))
			break
	aviso_antes = maxf(0.0, float(cfg.get("aviso_antes", 5.0)))
	pulso_fase_antes = maxf(0.0, float(cfg.get("pulso_fase_antes", 3.0)))
	tolerancia_primeira_exposicao = maxf(0.0, float(cfg.get("tolerancia_primeira_exposicao", 0.5)))
	tick_dano = clampf(float(cfg.get("tick_dano", 0.5)), 0.05, 2.0)
	morte_subita_dano_inicial = maxf(0.0, float(cfg.get("morte_subita_dano_inicial", 0.2)))
	morte_subita_aumento_s = maxf(0.0, float(cfg.get("morte_subita_aumento_por_segundo", 0.05)))
	morte_subita_dano_maximo = maxf(morte_subita_dano_inicial, float(cfg.get("morte_subita_dano_maximo", 1.0)))
	margem_bot_px = clampf(float(cfg.get("bot_margem_m", 2.25)), 1.5, 3.0) * PPM
	antecipacao_bot = maxf(0.0, float(cfg.get("bot_antecipacao_segundos", 6.0)))
	decisao_bot = clampf(float(cfg.get("bot_decisao_segundos", 0.35)), 0.25, 0.5)
	reiniciar()


func reiniciar() -> void:
	tempo = 0.0
	raio_atual_px = raio_em(0.0)
	_avisou = false
	_comecou = false
	_pulsos_avisados.clear()


func avancar(dt: float) -> Dictionary:
	var antes := tempo
	tempo += maxf(0.0, dt)
	raio_atual_px = raio_em(tempo)
	var eventos := {"aviso": false, "comecou": false, "pulso_fase": false, "encerramento": antes < tempo_maximo_round and tempo >= tempo_maximo_round, "fase": fase_atual()}
	if not _avisou and antes < comeca_em - aviso_antes and tempo >= comeca_em - aviso_antes:
		_avisou = true
		eventos["aviso"] = true
	if not _comecou and tempo >= comeca_em:
		_comecou = true
		eventos["comecou"] = true
	for i in range(fases.size()):
		var inicio := float(fases[i].get("inicio", 0.0))
		if inicio <= 0.0:
			continue
		var instante := inicio - pulso_fase_antes
		if not _pulsos_avisados.has(i) and antes < instante and tempo >= instante:
			_pulsos_avisados[i] = true
			eventos["pulso_fase"] = true
			eventos["fase"] = i
	return eventos


func fase_em(t: float) -> int:
	return Zona.fase_em(fases, t)


func fase_atual() -> int:
	return fase_em(tempo)


func fracao_em(t: float) -> float:
	return Zona.k_em(fases, t)


func raio_em(t: float) -> float:
	return Zona.raio_px(raio_inicial_px, fases, t)


# Centro do círculo no instante t.
func centro_em(t: float) -> Vector2:
	return base_px + destino_m * PPM * (1.0 - fracao_em(t))


# Onde o círculo termina, em px.
func final_px() -> Vector2:
	return base_px + destino_m * PPM


# Centro para onde os bots olham: o de daqui a alguns segundos.
func centro_futuro() -> Vector2:
	return centro_em(tempo + antecipacao_efetiva())


# Quanto a borda anda mais rápido (acima de 1) ou mais devagar (abaixo de 1) no lado de pos,
# porque o centro também se move.
func pressa_da_borda(pos: Vector2) -> float:
	return 1.0 - (pos - centro_px).normalized().dot(destino_m) * PPM / maxf(1.0, raio_inicial_px)


# Velocidade atual da fronteira em metros por segundo, negativa fechando.
func velocidade_m_s(t: float = -1.0) -> float:
	var instante := tempo if t < 0.0 else t
	var fase: Dictionary = fases[fase_em(instante)]
	var dur := maxf(0.001, float(fase.get("fim", 0.0)) - float(fase.get("inicio", 0.0)))
	return raio_inicial_px / PPM * (float(fase.get("raio_fim", 0.0)) - float(fase.get("raio_inicio", 1.0))) / dur


func progresso() -> float:
	return clampf(tempo / maxf(0.001, duracao_total), 0.0, 1.0)


func fracao_atual() -> float:
	return raio_atual_px / maxf(1.0, raio_inicial_px)


func fracao_final() -> float:
	return raio_final_px / maxf(1.0, raio_inicial_px)


func fechando() -> bool:
	return tempo >= comeca_em and tempo < duracao_total


func avisando() -> bool:
	return tempo >= comeca_em - aviso_antes and tempo < comeca_em


func segundos_para_proxima_fase() -> float:
	for fase in fases:
		var inicio := float(fase.get("inicio", 0.0))
		if inicio > tempo:
			return inicio - tempo
	return INF


func pulsando_para_fase() -> bool:
	var resta := segundos_para_proxima_fase()
	return resta <= pulso_fase_antes and resta > 0.0


func distancia_px(pos: Vector2) -> float:
	return pos.distance_to(centro_px)


func u(pos: Vector2) -> float:
	if tempo >= tempo_maximo_round:
		return INF
	return Zona.u(pos, centro_px, raio_atual_px)


func dentro(pos: Vector2, margem_px: float = 0.0) -> bool:
	return tempo < tempo_maximo_round and distancia_px(pos) <= maxf(0.0, raio_atual_px - margem_px)


# Antecipação adaptativa: perto do fim, olhar 6 s à frente só apontaria para
# raio zero. O horizonte encolhe com o tempo restante e a margem acompanha o
# raio futuro, para o bot mirar um anel possível e não empilhar no centro.
func antecipacao_efetiva() -> float:
	return clampf(tempo_maximo_round - tempo, 0.0, antecipacao_bot)


func margem_efetiva_px() -> float:
	return minf(margem_bot_px, raio_em(tempo + antecipacao_efetiva()) * 0.35)


func ponto_seguro(pos: Vector2) -> Vector2:
	return Zona.ponto_seguro(pos, centro_futuro(), raio_em(tempo + antecipacao_efetiva()), margem_efetiva_px())


func precisa_buscar_seguranca(pos: Vector2) -> bool:
	return tempo >= tempo_maximo_round or pos.distance_to(centro_futuro()) > maxf(0.0, raio_em(tempo + antecipacao_efetiva()) - margem_efetiva_px())


func dano_pct_maxhp_s(t: float = -1.0) -> float:
	var instante := tempo if t < 0.0 else t
	if instante >= tempo_maximo_round:
		# Morte súbita: dano crescente garante morte decisiva, sem empate.
		return minf(morte_subita_dano_maximo, morte_subita_dano_inicial + (instante - tempo_maximo_round) * morte_subita_aumento_s)
	return Zona.dano_pct_maxhp_s(fases, instante)


func estado() -> Dictionary:
	return {
		"centro_m": centro_m,
		"centro_px": centro_px,
		"raio_m": raio_atual_px / PPM,
		"raio_futuro_m": raio_em(tempo + antecipacao_efetiva()) / PPM,
		"raio_2s_m": raio_em(tempo + 2.0) / PPM,
		"velocidade_m_s": velocidade_m_s(),
		"raio_inicial_m": raio_inicial_px / PPM,
		"raio_final_m": raio_final_px / PPM,
		"tempo": tempo,
		"duracao_total": duracao_total,
		"tempo_maximo_round": tempo_maximo_round,
		"segundos_restantes": maxf(0.0, tempo_maximo_round - tempo),
		"comeca_em": comeca_em,
		"progresso": progresso(),
		"fase": fase_atual(),
		"segundos_para_proxima_fase": segundos_para_proxima_fase(),
		"pulsando_para_fase": pulsando_para_fase(),
		"fechando": fechando(),
		"avisando": avisando(),
		"dano_pct_maxhp_s": dano_pct_maxhp_s(),
		"antecipacao_bot": antecipacao_efetiva(),
		"decisao_bot": decisao_bot,
	}


static func _vetor(v) -> Vector2:
	if v is Vector2:
		return v
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return Vector2.ZERO
