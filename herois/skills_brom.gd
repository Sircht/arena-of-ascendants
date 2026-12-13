extends RefCounted
# BROM: tanque de martelo. Bater e apanhar enche a FÚRIA (a barra da ult).
# Com a Fúria no máximo, R transforma Brom no Colosso: maior, mais forte, resistente e imparável.
# Os números vêm de data/balance.json -> "brom".

const COL := Color(1.0, 0.55, 0.25)
const RAGE := Color(1.0, 0.25, 0.15)


static func act(g, m) -> void:
	if m.pe and m.cd["e"] <= 0.0:
		e_roar(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_slam(g, m)
	elif m.pr and g.ult_ready(m) and m.rage_t <= 0.0:
		r_colossus(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basic(g, m)


# ---- Botão esquerdo: duas marteladas (a segunda é pesada e atordoa rapidinho).
# Transformado: as marteladas viram ondas de choque maiores.
static func basic(g, m) -> void:
	g.fx.atlas_skill("brom_b", m.x, m.y, m.f, m)  # atlas na arma (arte deslocada para a frente)
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var last: bool = m.combo == 1
	m.combo = (m.combo + 1) % 2
	m.combo_t = 1.0
	var rage: bool = m.rage_t > 0.0
	var R: Dictionary = g.sk(m, "r")
	m.lock = S.get("recarga_final", 0.55) if last else S.get("recarga", 0.38)
	if rage:
		m.lock *= R.get("ataque_mais_rapido", 0.85)
	m.lmv = 0.15
	m.cd["b"] = m.lock
	g.set_sp(m, ["atk3", "atk4", "atk5"] if last else ["atk1", "atk2"], m.lock)
	var r: float = S.get("raio_final", 84.0) if last else S.get("raio", 72.0)
	if rage:
		r *= R.get("alcance_transformado", 1.35)
	var arc: float = deg_to_rad(S.get("arco_final", 150.0) if last else S.get("arco", 120.0))
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": r, "arc": arc, "delay": 0.14 if last else 0.1,
		"dmg": S.get("dano_final", 130.0) if last else S.get("dano", 80.0),
		"stun": S.get("atordoa_final", 0.3) if last else 0.0,
		"kb": S.get("empurrao_final", 320.0) if last else S.get("empurrao", 90.0), "col": RAGE if rage else COL,
		"fx": "quake" if (last or rage) else "slash", "snd": "brom_martelo_forte" if last else "brom_martelo",
		"vfx": {"nm": "impacto_fogo", "w": r * (2.2 if rage else 1.8), "anchor": "b", "oy": 16.0, "fps": 14.0}
			if (last or rage) else {"nm": "slash_branco", "w": r * 1.5, "fps": 20.0, "oy": -10.0}})
	var adv: float = S.get("avanco", 260.0)
	m.kx += cos(m.f) * adv
	m.ky += sin(m.f) * adv
	g.sfx.play("brom_martelo_forte" if last else "brom_martelo", 0.0, 0.8 if last else 0.9)
	g.fx.slash(m.x + cos(m.f) * 22.0, m.y - 8.0, m.f, r * 0.8, arc, RAGE if rage else COL, 0.24 if last else 0.18)
	g.fx.vfx3d("martelada_brom", m.x, m.y, m.f, r, RAGE if rage else COL, 0.14 if last else 0.1, last or rage)


# ---- Q: Terremoto: crava o martelo no chão, área em volta que deixa lento
static func q_slam(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	g.fx.atlas_skill("brom_q", m.x + cos(m.f) * S.get("deslocamento", 24.0), m.y + sin(m.f) * S.get("deslocamento", 24.0), m.f, m)  # atlas no centro da area (deslocamento do balance)
	m.cd["q"] = S.get("recarga", 6.0)
	m.lock = 0.6
	m.lmv = 0.0
	m.armor = maxf(m.armor, 0.6)
	g.set_sp(m, ["q1", "q2", "q3", "q4", "q5"], 0.6)
	g.add_area({"o": m, "src": "q", "k": "c", "x": m.x + cos(m.f) * S.get("deslocamento", 24.0), "y": m.y + sin(m.f) * S.get("deslocamento", 24.0), "r": S.get("raio", 135.0),
		"delay": S.get("atraso", 0.35), "dmg": S.get("dano", 160.0), "slow": S.get("lentidao", 1.6),
		"kb": S.get("empurrao", 160.0), "col": COL, "fx": "smash", "snd": "brom_onda",
		"vfx": {"nm": "martelada_chao", "w": S.get("raio", 135.0) * 1.8, "anchor": "b", "oy": 20.0, "fps": 12.0}})
	g.fx.vfx3d("shockwave_brom", m.x + cos(m.f) * S.get("deslocamento", 24.0), m.y + sin(m.f) * S.get("deslocamento", 24.0), m.f, S.get("raio", 135.0), COL, S.get("atraso", 0.35), true)
	g.sfx.play("brom_terremoto", -2.0, 1.0)


# ---- E: Rugido: fica imparável, se cura um pouco, ganha Fúria e deixa lento quem está perto
static func e_roar(g, m) -> void:
	g.fx.atlas_skill("brom_e", m.x, m.y, m.f, m)  # atlas no heroi (rugido em volta)
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 9.0)
	m.armor = maxf(m.armor, S.get("duracao", 2.0))
	m.hp = minf(m.maxhp, m.hp + m.maxhp * S.get("cura", 0.08))
	m.ult = minf(100.0, m.ult + S.get("furia", 15.0))
	var rr: float = S.get("raio", 160.0)
	for f in g.enemies(m):
		if f.hp > 0.0 and g.hyp(f.x - m.x, f.y - m.y) < rr:
			f.slow = maxf(f.slow, S.get("lentidao", 1.2))
	g.set_sp(m, ["roar1", "roar2", "roar3", "roar4"], 0.3)
	m.lock = 0.3
	m.lmv = 0.0
	g.fx.vfx3d("rugido_brom", m.x, m.y, m.f, rr, COL, 0.0, true)
	g.fx.ring(m.x, m.y, rr, COL, 0.45, 5.0)
	g.fx.ring(m.x, m.y, rr * 0.6, Color(1, 0.9, 0.6), 0.3, 3.0)
	g.fx.anim("cura_dourada", m.x, m.y + 14.0, 90.0, {"follow": m, "dy": 14.0, "anchor": "b", "fps": 14.0})
	g.sfx.play("brom_rugido", -2.0, 1.0)
	g.sfx.play("brom_furia", -6.0, 1.0)


# ---- R: Colosso de Fúria: transformação. Salta no lugar e esmaga em volta.
static func r_colossus(g, m) -> void:
	g.fx.atlas_skill("brom_r", m.x, m.y, m.f, m)  # atlas no heroi (transformacao)
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.rage_t = S.get("duracao", 8.0) * (1.0 + g.modv(m, "colosso_duracao"))
	m.armor = maxf(m.armor, m.rage_t)
	m.hp = minf(m.maxhp, m.hp + m.maxhp * S.get("cura", 0.15))
	m.lock = 0.6
	m.lmv = 0.0
	m.jump = 0.45
	m.jump_len = 0.45
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4", "ult5"], 0.6)
	g.add_area({"o": m, "src": "r", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 150.0), "delay": 0.45,
		"dmg": S.get("dano", 240.0), "kb": S.get("empurrao", 420.0), "col": RAGE, "fx": "smash", "snd": "brom_onda",
		"vfx": {"nm": "explosao_rocha", "w": S.get("raio", 150.0) * 2.0, "anchor": "b", "oy": 22.0, "fps": 12.0}})
	g.fx.anim("coluna_fogo", m.x, m.y + 16.0, 120.0, {"follow": m, "dy": 16.0, "anchor": "b", "fps": 10.0, "delay": 0.3})
	g.fx.vfx3d("colosso_brom", m.x, m.y, m.f, S.get("raio", 150.0), RAGE, 0.45, true)
	g.sfx.play("brom_colosso")
	g.sfx.play("ultcast")
	g.sfx.play_voice("brom", "ult")
	g.fx.ring(m.x, m.y + 14.0, 90.0, RAGE, 0.5, 6.0)
	g.fx.burst(m.x, m.y - 20.0, RAGE, 30, 260.0, 0.6, 4.0, -80.0)


# ---- Shift: Avalanche: corrida de ombro curta que empurra (o empurrão está em main.gd -> upd)
static func shift(g, m, a: float) -> void:
	g.fx.atlas_skill("brom_s", m.x, m.y, a, m)  # atlas na origem da avalanche
	var S: Dictionary = g.sk(m, "s")
	var sp: float = S.get("velocidade", 560.0)
	m.dash = S.get("duracao", 0.14)
	m.steer = true
	m.inv = 0.1
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	g.fx.vfx3d("avalanche_brom", m.x, m.y, a, 84.0, COL, 0.0, false)
	g.sfx.play("brom_avalanche", 0.0, 1.0)
