extends RefCounted
# FEITICEIRO SOMBRIO (Nyxar). Cada ataque é uma função separada.
# Kit de controle e mobilidade: puxar, teleportar para uma marca e sugar com buraco negro.
# Os números vêm de data/balance.json -> "dk".

const COL := Color(0.72, 0.4, 1.0)
const DARK := Color(0.55, 0.25, 1.0)


static func act(g, m) -> void:
	if m.pe and (m.mark_t > 0.0 or m.cd["e"] <= 0.0):
		e_rift(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_chain(g, m)
	elif m.pr and g.ult_ready(m):
		r_eclipse(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basic_orbs(g, m)


# ---- Botão esquerdo: par de orbes sombrios em leque
static func basic_orbs(g, m) -> void:
	g.fx.atlas_frente("dk_b", m.x, m.y, m.f, m)  # atlas do projetil, cauda no Nyxar e corpo a frente
	var S: Dictionary = g.sk(m, "b")
	m.cd["b"] = S.get("recarga", 0.55)
	m.lock = 0.2
	m.lmv = 0.5
	g.set_sp(m, ["atk1", "atk2", "atk3", "atk4", "atk5"], 0.28)
	var spec := S.duplicate()
	spec["quantidade"] = int(S.get("quantidade", 1)) + int(g.modv(m, "orbes_extra"))
	if spec["quantidade"] > 1 and float(spec.get("espalhamento", 0.0)) <= 0.0:
		spec["espalhamento"] = 14.0
	g.shoot(m, spec, m.f, {"col": COL, "tex": "orb", "tsize": 30.0, "spin": 1.0, "vfx": "orbe_roxo", "vfx_w": 58.0,
		"vfx_hit": {"nm": "explosao_roxa", "w": 96.0, "oy": -10.0, "fps": 22.0}}, "b")
	g.sfx.play("dk_orbe")
	g.fx.burst(m.x + cos(m.f) * 22.0, m.y - 12.0, COL, 6, 150.0, 0.25, 2.5, 0.0, m.f, 0.9)


# ---- Q: Corrente de Almas (projétil rápido: puxa o alvo até você e o atordoa)
static func q_chain(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var alcance_q: float = S.get("alcance", 270.0)
	g.fx.atlas_entre("dk_q", m.x, m.y, m.x + cos(m.f) * alcance_q, m.y + sin(m.f) * alcance_q, m.f, m)  # atlas no meio da corrente
	m.cd["q"] = S.get("recarga", 5.0)
	m.lock = 0.35
	m.lmv = 0.3
	g.set_sp(m, ["q1", "q2", "q3", "q4", "q5", "q6"], 0.35)
	g.shoot(m, S, m.f, {"pull": true, "kb": S.get("forca_puxao", 1100.0), "col": COL,
		"tex": "beam", "tsize": 74.0, "hitsnd": "dk_corrente_puxa"}, "q")
	g.sfx.play("dk_corrente")
	g.fx.anim("correntes", m.x + cos(m.f) * 70.0, m.y - 14.0 + sin(m.f) * 46.0, 120.0, {"rot": m.f - PI * 0.25, "fps": 16.0})
	g.fx.sprite("chain", m.x + cos(m.f) * 62.0, m.y - 8.0 + sin(m.f) * 62.0, 130.0, 0.28, m.f - 0.35)
	g.fx.add_shake(2.5)


# ---- E: Passo Sombrio. 1º uso marca um ponto; apertar E de novo (em até 4s) teleporta
static func e_rift(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	if m.mark_t > 0.0:
		g.fx.atlas_skill("dk_e", m.mark_x, m.mark_y, m.f, m)  # atlas na marca/destino do teleporte
		var ox: float = m.x
		var oy: float = m.y
		g.fx.burst(ox, oy - 10.0, COL, 24, 300.0, 0.5, 3.5)
		if not g.fx.anim("espiral_roxa", ox, oy - 26.0, 96.0, {"fps": 20.0}):
			g.fx.sprite("swirl3", ox, oy - 24.0, 100.0, 0.4, 0.0, 0.0, 0.8)
		g.spawn_ghost(m)
		m.x = m.mark_x
		m.y = m.mark_y
		m.kx = 0.0
		m.ky = 0.0
		m.mark_t = 0.0
		m.inv = 0.25
		m.lock = 0.15
		g.set_sp(m, ["step1", "step2", "step3"], 0.15)
		g.add_area({"o": m, "src": "e", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 72.0), "delay": 0.12,
			"dmg": S.get("dano", 120.0), "kb": S.get("empurrao", 280.0),
			"col": DARK, "fx": "quake", "snd": "tp"})
		if not g.fx.anim("domo_roxo", m.x, m.y + 18.0, S.get("raio", 72.0) * 2.4, {"anchor": "b", "fps": 12.0, "delay": 0.08}):
			g.fx.sprite("spikes", m.x, m.y - 40.0, 150.0, 0.45)
		g.fx.sprite("circle", m.x, m.y, 150.0, 0.45, 0.0, 4.0, 0.6, true)
		g.sfx.play("tp")
	else:
		var t: Vector2 = g.cur(m, S.get("alcance", 340.0))
		g.fx.atlas_skill("dk_e", t.x, t.y, m.f, m)  # atlas na marca, nao no Nyxar
		m.mark_x = t.x
		m.mark_y = t.y
		m.mark_t = S.get("janela", 4.0)
		m.cd["e"] = S.get("recarga", 8.0)
		m.lock = 0.18
		m.lmv = 0.5
		g.set_sp(m, ["step4", "step5"], 0.18)
		g.fx.sprite("circle", t.x, t.y, 80.0, 0.4, 0.0, 3.0, 0.7, true)
		g.fx.burst(t.x, t.y, COL, 12, 160.0, 0.4, 2.5, -40.0)
		g.sfx.play("dk_marca_loop", -6.0, 1.0)


# ---- R: Eclipse (buraco negro: suga os inimigos e explode, atordoando)
static func r_eclipse(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.lock = 0.5
	m.lmv = 0.2
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.5)
	var t: Vector2 = g.cur(m, S.get("alcance", 380.0))
	g.fx.atlas_skill("dk_r", t.x, t.y, m.f, m)  # atlas no centro do Eclipse, nao no Nyxar
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 120.0), "delay": S.get("atraso", 0.6),
		"dur": S.get("duracao", 2.6), "tick": S.get("tick", 0.5), "dmg": S.get("dano", 40.0), "pull": S.get("puxao", 210.0),
		"end_dmg": S.get("dano_final", 220.0), "end_stun": S.get("atordoa_final", 0.8), "col": DARK, "fx": "blackhole",
		"snd": "blackhole", "decal": "circle", "spin": 1.2,
		"vfx_loop": {"nm": "buraco_negro", "w": S.get("raio", 120.0) * 1.6, "oy": -30.0, "fps": 10.0, "loop_from": 1, "loop_to": 2},
		"vfx_end": {"nm": "explosao_roxa", "w": S.get("raio", 120.0) * 2.8, "oy": -30.0, "fps": 18.0}})
	g.sfx.play("blackhole")
	g.sfx.play("ultcast")
	g.sfx.play_voice("dk", "ult")
	g.fx.vfx3d("explosao", t.x, t.y, m.f, S.get("raio", 120.0), Color(0.62, 0.28, 1.0), S.get("atraso", 0.6) + S.get("duracao", 2.6), true)
	g.fx.ring(m.x, m.y + 14.0, 80.0, COL, 0.5, 5.0)
	g.fx.screen(DARK, 0.3)


# ---- Shift: Névoa Sombria (dash com i-frames que deixa um rastro que machuca e lentifica)
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var sp: float = S.get("velocidade", 900.0)
	var dur: float = S.get("duracao", 0.16)
	g.fx.atlas_entre("dk_s", m.x, m.y, m.x + cos(a) * sp * dur, m.y + sin(a) * sp * dur, a, m)  # atlas no meio do rastro
	for i in range(3):
		g.add_area({"o": m, "src": "s", "k": "c", "x": m.x + cos(a) * (30.0 + i * 50.0), "y": m.y + sin(a) * (30.0 + i * 50.0),
			"r": 28.0, "delay": 0.0, "dur": 1.6, "tick": 0.4, "dmg": S.get("dano", 20.0), "slow": S.get("lentidao", 0.5), "col": DARK, "fx": "shadow"})
	m.dash = dur
	m.steer = true
	m.inv = 0.2
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	g.sfx.play("dk_nevoa")
	g.fx.burst(m.x, m.y - 10.0, COL, 16, 240.0, 0.4, 3.0)
