extends RefCounted
# DAIKEN, o Monge das Ondas. Lutador de mobilidade e ritmo estilo Riven.
# Sem sino fisico: o poder le em ondas sonoras (aneis) e explosao de aura.
# Binds: basico mouse, Q Tres Badaladas, Shift Passo do Sino, E Toque que Para
# o Ar, R Grande Badalada. W e movimento, nunca skill.
# Numeros em data/balance.json -> "daiken". Estado da sequencia do Q mora em
# m.chg["dq"] (passo) e m.chg_t["dq"] (janela), sem campo novo no lutador.

const COL := Color(0.35, 0.75, 1.0)
const OURO := Color(1.0, 0.82, 0.35)


static func act(g, m) -> void:
	# janela da sequencia do Q esfria com o tempo
	if m.chg_t.get("dq", 0.0) > 0.0:
		m.chg_t["dq"] = maxf(0.0, m.chg_t["dq"] - g.DT)
		if m.chg_t["dq"] <= 0.0:
			m.chg["dq"] = 0
	if m.pq and m.cd["q"] <= 0.0:
		q_badalada(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_giro(g, m)
	elif m.pr and g.ult_ready(m):
		r_grande_badalada(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


static func _onda(g, m, raio: float, cor: Color, vida: float, largura: float) -> void:
	g.fx.ring(m.x, m.y + 14.0, raio, cor, vida, largura)
	g.fx.burst(m.x + cos(m.f) * 26.0, m.y - 10.0, cor, 10, 220.0, 0.28, 2.5, 0.0, m.f, 0.9)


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
	g.set_sp(m, [["atk1"], ["atk2"], ["atk3"]][c], m.lock)
	var carregada: bool = m.chg.get("ressonancia", 0) > 0
	m.chg["ressonancia"] = 0
	var dano: float = S.get("dano_final", 112.0) if last else S.get("dano", 78.0)
	if carregada:
		dano *= 1.35
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": S.get("raio_final", 84.0) if last else S.get("raio", 72.0),
		"arc": deg_to_rad(S.get("arco_final", 132.0) if last else S.get("arco", 118.0)),
		"delay": 0.08, "dmg": dano,
		"kb": S.get("empurrao_final", 220.0) if last else S.get("empurrao", 70.0),
		"col": OURO if carregada else COL, "fx": "slash", "snd": "hit"})
	_onda(g, m, 46.0 if not last else 64.0, OURO if carregada else COL, 0.25, 3.0)
	g.sfx.play("hit", -4.0, 1.15 + c * 0.08)


# ---- Q: Tres Badaladas, sequencia com passinho, terceira levanta
static func q_badalada(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var passo: int = int(m.chg.get("dq", 0))
	var last := passo >= 2
	m.chg["ressonancia"] = 1
	if last:
		m.chg["dq"] = 0
		m.chg_t["dq"] = 0.0
		m.cd["q"] = S.get("recarga", 7.0)
	else:
		m.chg["dq"] = passo + 1
		m.chg_t["dq"] = S.get("janela", 2.6)
		m.cd["q"] = S.get("recarga_entre", 1.1)
	m.lock = 0.55 if last else 0.35
	m.lmv = 0.2
	# passinho para frente na direcao da mira, sem atravessar parede (dash curto guiado)
	var av: float = S.get("avanco", 230.0)
	m.dash = 0.16
	m.steer = false
	m.dvx = cos(m.f) * av
	m.dvy = sin(m.f) * av
	g.set_sp(m, [["q1"], ["q2"], ["q3"]][passo], m.lock)
	g.add_area({"o": m, "src": "q", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": S.get("raio_final", 104.0) if last else S.get("raio", 82.0),
		"arc": deg_to_rad(S.get("arco", 124.0)), "delay": 0.3 if last else 0.14,
		"dmg": S.get("dano_final", 138.0) if last else S.get("dano", 88.0),
		"stun": S.get("atordoa_final", 0.45) if last else 0.0,
		"kb": S.get("empurrao_final", 300.0) if last else S.get("empurrao", 90.0),
		"col": OURO if last else COL, "fx": "smash" if last else "slash", "snd": "heavy" if last else "hit"})
	_onda(g, m, 92.0 if last else 58.0 + passo * 12.0, OURO if last else COL, 0.4 if last else 0.28, 5.0 if last else 3.5)
	if last:
		g.fx.ring(m.x, m.y + 14.0, 130.0, OURO, 0.5, 6.0)
	g.sfx.play("heavy" if last else "hit", -2.0, 0.85 + passo * 0.12)


# ---- E: Toque que Para o Ar, giro atordoante em volta e velocidade
static func e_giro(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 9.0)
	m.chg["ressonancia"] = 1
	m.lock = 0.7
	m.lmv = 0.45
	g.set_sp(m, ["e"], 0.7)
	g.add_area({"o": m, "src": "e", "k": "c", "x": m.x, "y": m.y,
		"r": S.get("raio", 96.0), "delay": 0.3, "dmg": S.get("dano", 96.0),
		"stun": S.get("atordoa", 0.55), "kb": S.get("empurrao", 180.0),
		"col": COL, "fx": "smash", "snd": "heavy"})
	m.buff_vel_t = maxf(m.buff_vel_t, S.get("duracao_bonus", 1.6))
	_onda(g, m, 96.0, COL, 0.45, 5.0)
	g.fx.ring(m.x, m.y + 14.0, 64.0, OURO, 0.35, 4.0)
	g.sfx.play("ultcast", -6.0, 1.3)


# ---- R: Grande Badalada, explosao de aura e onda em cone
static func r_grande_badalada(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.chg["ressonancia"] = 1
	m.lock = 1.1
	m.lmv = 0.1
	m.armor = maxf(m.armor, 0.6)
	g.set_sp(m, ["ult"], 1.1)
	g.add_area({"o": m, "src": "r", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": S.get("raio", 150.0), "arc": deg_to_rad(S.get("arco", 110.0)),
		"delay": S.get("atraso", 0.35), "dmg": S.get("dano", 320.0),
		"stun": S.get("atordoa", 0.5), "kb": S.get("empurrao", 520.0),
		"col": OURO, "fx": "smash", "snd": "heavy"})
	for i in range(3):
		g.fx.ring(m.x, m.y + 14.0, 60.0 + i * 45.0, OURO if i == 2 else COL, 0.55, 6.0)
	g.fx.burst(m.x, m.y - 20.0, OURO, 36, 340.0, 0.6, 3.5)
	g.sfx.play("ultcast", 0.0, 0.9)
	g.sfx.play_voice("daiken", "ult")


# ---- Shift: Passo do Sino, dash curto com escudo de onda, sem invulneravel
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	m.chg["ressonancia"] = 1
	m.dash = S.get("duracao", 0.24)
	m.steer = true
	var sp: float = S.get("velocidade", 720.0)
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	m.escudo = maxf(m.escudo, S.get("escudo", 140.0))
	m.escudo_t = maxf(m.escudo_t, S.get("escudo_duracao", 1.8))
	_onda(g, m, 52.0, COL, 0.3, 4.0)
	g.sfx.play("dash", -4.0, 1.2)
