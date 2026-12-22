extends RefCounted
# DAIKEN, o Monge das Ondas. Lutador de mobilidade e ritmo estilo Riven.
# Sem sino fisico: o poder le em ondas sonoras (aneis) e explosao de aura.
# Binds: basico mouse, Q Tres Badaladas, Shift Passo do Sino, E Toque que Para
# o Ar, R Grande Badalada. W e movimento, nunca skill.
# R estilo Riven: primeiro R ativa a aura (combo maior, mais alcance e dano),
# segundo R solta a onda espiritual em cone e encerra a aura. Estado da aura
# em m.chg_t["dult"] (segundos restantes), nao em m.chg: o treino sem recarga
# limpa m.chg todo frame e mataria a aura no Dojo. Q em
# m.chg_t["dq_n"] (qual badalada) + m.chg_t["dq"] (janela), e a Ressonancia em
# m.chg_t["resson"], pelo mesmo motivo: em m.chg o Dojo sem recarga so mostrava o Q1.

const COL := Color(0.35, 0.75, 1.0)
const OURO := Color(1.0, 0.82, 0.35)


static func ult_ativa(m) -> bool:
	return m.chg_t.get("dult", 0.0) > 0.0


static func _mult_dano(g, m) -> float:
	return 1.0 + float(g.sk(m, "r").get("dano_extra", 0.35)) if ult_ativa(m) else 1.0


static func _mult_alcance(g, m) -> float:
	return float(g.sk(m, "r").get("multiplicador_ampliado", 1.4)) if ult_ativa(m) else 1.0


static func act(g, m) -> void:
	# janela da sequencia do Q esfria com o tempo
	if m.chg_t.get("dq", 0.0) > 0.0:
		m.chg_t["dq"] = maxf(0.0, m.chg_t["dq"] - g.DT)
		if m.chg_t["dq"] <= 0.0:
			m.chg_t["dq_n"] = 0.0
	# aura da ult: conta o tempo e apaga sem recast, sem anel antigo
	if ult_ativa(m):
		if m.hp <= 0.0:
			m.chg_t["dult"] = 0.0
		else:
			m.chg_t["dult"] = maxf(0.0, m.chg_t["dult"] - g.DT)
			if m.chg_t["dult"] <= 0.0:
				g.fx.skill("daiken/r_fim", m)
	if m.pq:
		m.chg_t["dq_buf"] = 0.4
	elif m.chg_t.get("dq_buf", 0.0) > 0.0:
		m.chg_t["dq_buf"] = maxf(0.0, m.chg_t["dq_buf"] - g.DT)
	# R tem prioridade: recast durante a aura, ativacao com a barra cheia
	if m.pr and ult_ativa(m):
		r_onda_cone(g, m)
	elif m.pr and g.ult_ready(m):
		r_ativar_aura(g, m)
	elif m.chg_t.get("dq_buf", 0.0) > 0.0 and m.cd["q"] <= 0.0:
		m.chg_t["dq_buf"] = 0.0
		q_badalada(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_giro(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# Efeitos e sons de cada golpe: data/efeitos_skill/daiken.json (guia docs/EFEITOS_SKILL.md).
# "aura" = R ligado; "carregada" = palma com Ressonancia (ouro).
static func _variante(m, carregada := false) -> String:
	return "carregada" if carregada else ("aura" if ult_ativa(m) else "")


# ---- Botao esquerdo: combo rapido de tres palmas, passiva Ressonancia
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var c: int = m.combo
	var last := c == 2
	m.combo = (c + 1) % 3
	m.combo_t = 0.9
	m.lock = S.get("recarga_final", 0.46) if last else S.get("recarga", 0.34)
	m.lmv = 0.35
	m.cd["b"] = m.lock
	var aura := ult_ativa(m)
	g.set_sp(m, [["atk1u"], ["atk2u"], ["atk3u"]][c] if aura else [["atk1"], ["atk2"], ["atk3"]][c], m.lock)
	var carregada: bool = m.chg_t.get("resson", 0.0) > 0.0
	m.chg_t["resson"] = 0.0
	var dano: float = (S.get("dano_final", 112.0) if last else S.get("dano", 78.0)) * _mult_dano(g, m)
	if carregada:
		dano *= 1.35
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": (S.get("raio_final", 84.0) if last else S.get("raio", 72.0)) * _mult_alcance(g, m),
		"arc": deg_to_rad((S.get("arco_final", 132.0) if last else S.get("arco", 118.0)) + (14.0 if aura else 0.0)),
		"delay": 0.08, "dmg": dano,
		"kb": S.get("empurrao_final", 220.0) if last else S.get("empurrao", 70.0),
		"col": OURO if (carregada or aura) else COL, "fx": "slash", "snd": "hit",
		"efx": "daiken/palma%d" % (c + 1), "efx_variante": _variante(m, carregada)})


# ---- Q: Tres Badaladas com corpo inteiro, clipe proprio por instancia
# (Q1/Q2/Q3_Badalada: antecipacao, torcao, perna de apoio, bandana e pano),
# passinho na mira e palma com onda. A terceira bate no chao e levanta.
static func q_badalada(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var passo: int = int(m.chg_t.get("dq_n", 0.0))
	var last := passo >= 2
	m.chg_t["resson"] = 1.0
	if last:
		m.chg_t["dq_n"] = 0.0
		m.chg_t["dq"] = 0.0
		m.cd["q"] = S.get("recarga", 7.0)
	else:
		m.chg_t["dq_n"] = float(passo + 1)
		m.chg_t["dq"] = S.get("janela", 2.6)
		m.cd["q"] = S.get("recarga_entre", 0.32)
	m.lock = 0.6 if last else 0.38
	m.lmv = 0.15
	# passinho para frente na direcao da mira, sem atravessar parede (dash curto guiado)
	var av: float = (S.get("avanco_final", 320.0) if last else S.get("avanco", 260.0)) * _mult_alcance(g, m)
	m.dash = 0.26 if last else 0.22
	m.steer = false
	m.dvx = cos(m.f) * av
	m.dvy = sin(m.f) * av
	var aura := ult_ativa(m)
	g.set_sp(m, [["q1u"], ["q2u"], ["q3u"]][passo] if aura else [["q1"], ["q2"], ["q3"]][passo], m.lock)
	g.add_area({"o": m, "src": "q", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": (S.get("raio_final", 112.0) if last else S.get("raio", 88.0)) * _mult_alcance(g, m),
		"arc": deg_to_rad(S.get("arco", 124.0)), "delay": 0.34 if last else 0.16,
		"dmg": (S.get("dano_final", 138.0) if last else S.get("dano", 88.0)) * _mult_dano(g, m),
		"stun": S.get("atordoa_final", 0.45) if last else 0.0,
		"kb": S.get("empurrao_final", 300.0) if last else S.get("empurrao", 90.0),
		"col": OURO if (last or aura) else COL, "fx": "smash" if last else "slash", "snd": "heavy" if last else "hit",
		"efx": "daiken/q%d" % (passo + 1), "efx_variante": _variante(m)})


# ---- E: Toque que Para o Ar, giro atordoante em volta e velocidade
static func e_giro(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 9.0)
	m.chg_t["resson"] = 1.0
	m.lock = 0.55
	m.lmv = 0.35
	g.set_sp(m, ["e"], 0.55)
	g.add_area({"o": m, "src": "e", "k": "c", "x": m.x, "y": m.y,
		"r": S.get("raio", 110.0) * _mult_alcance(g, m), "delay": 0.3, "dmg": S.get("dano", 96.0) * _mult_dano(g, m),
		"stun": S.get("atordoa", 0.55), "kb": S.get("empurrao", 180.0),
		"col": OURO if ult_ativa(m) else COL, "fx": "smash", "snd": "heavy",
		"efx": "daiken/e", "efx_variante": _variante(m)})
	m.buff_vel_t = maxf(m.buff_vel_t, S.get("duracao_bonus", 1.6))


# ---- R (1o aperto): Grande Badalada ativa a aura, igual a Riven.
# Nao solta dano ainda: o combo cresce e o recast fica guardado na janela.
static func r_ativar_aura(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.chg_t["resson"] = 1.0
	m.chg_t["dult"] = float(S.get("duracao", 8.0))
	m.lock = 0.45
	m.lmv = 0.2
	m.armor = maxf(m.armor, 0.45)
	g.set_sp(m, ["ult"], 0.45)
	# A aura na silhueta e a marca no chao sao do visual 3D; aqui entram as palmas batendo.
	g.fx.skill("daiken/r", m)
	g.sfx.play_voice("daiken", "ult")


# ---- R (2o aperto, recast): onda espiritual em cone, encerra a aura
static func r_onda_cone(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	m.chg_t["dult"] = 0.0
	m.chg_t["resson"] = 1.0
	m.lock = 0.7
	m.lmv = 0.1
	m.armor = maxf(m.armor, 0.4)
	g.set_sp(m, ["ult_recast"], 0.7)
	g.add_area({"o": m, "src": "r", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": S.get("raio_onda", 250.0), "arc": deg_to_rad(S.get("arco", 95.0)),
		"delay": S.get("atraso", 0.28), "dmg": S.get("dano_onda", 300.0),
		"stun": S.get("atordoa", 0.35), "kb": S.get("empurrao", 520.0),
		"col": COL, "fx": "nenhum", "snd": "heavy", "efx": "daiken/onda"})   # o leque de agua sai da mao no visual 3D


# ---- Shift: Passo do Sino, dash curto com escudo de onda, sem invulneravel
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	m.chg_t["resson"] = 1.0
	m.dash = S.get("duracao", 0.24)
	m.dash_preciso = false
	m.steer = true
	var sp: float = S.get("velocidade", 720.0)
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	m.escudo = maxf(m.escudo, S.get("escudo", 140.0))
	m.escudo_t = maxf(m.escudo_t, S.get("escudo_duracao", 1.8))
	# rastro, disco de pouso e escudo sao do visual 3D; o impacto daqui e o pe no chao
	g.fx.skill("daiken/shift", m, {"impacto": float(m.dash) * 0.9})
