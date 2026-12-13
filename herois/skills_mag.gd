extends RefCounted
# MAGO DE GELO (Thalion). Cada ataque é uma função separada.
# Os números vêm de data/balance.json -> "mag".

const COL := Color(0.55, 0.88, 1.0)


static func act(g, m) -> void:
	if m.pq and m.cd["q"] <= 0.0:
		q_lance(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_wall(g, m)
	elif m.pr and g.ult_ready(m):
		r_zero(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basic_shard(g, m)


# ---- Botão esquerdo: estilhaço rápido (1 acúmulo de Frio)
static func basic_shard(g, m) -> void:
	g.fx.atlas_frente("mag_b", m.x, m.y, m.f, m)  # atlas do projetil, cauda no cajado e corpo a frente
	var S: Dictionary = g.sk(m, "b")
	m.cd["b"] = S.get("recarga", 0.38)
	m.lock = 0.12
	m.lmv = 0.6
	g.set_sp(m, ["atk1", "atk3", "atk4", "atk6"], 0.2)
	var spec := S.duplicate()
	spec["frio"] = float(S.get("frio", 1.0)) + g.modv(m, "frio_extra")
	g.shoot(m, spec, m.f, {"col": Color(0.75, 1.0, 1.0), "vfx_hit": {"nm": "explosao_gelo", "w": 70.0, "anchor": "b", "oy": 10.0, "fps": 18.0}}, "b")
	g.sfx.play("mag_estilhaco")
	g.fx.burst(m.x + cos(m.f) * 22.0, m.y - 12.0, COL, 4, 120.0, 0.2, 2.0, 0.0, m.f, 0.7)
	g.fx.anim("rajada_gelo", m.x + cos(m.f) * 46.0, m.y - 14.0 + sin(m.f) * 30.0, 90.0, {"rot": m.f, "fps": 24.0})


# ---- Q: Lança de Gelo (lenta e forte, 2 acúmulos de Frio)
static func q_lance(g, m) -> void:
	g.fx.atlas_frente("mag_q", m.x, m.y, m.f, m)  # atlas do projetil, cauda no cajado e corpo a frente
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 4.0)
	m.lock = 0.4
	m.lmv = 0.3
	g.set_sp(m, ["q1", "q2", "q3", "q4", "q5"], 0.4)
	var spec := S.duplicate()
	spec["frio"] = float(S.get("frio", 2.0)) + g.modv(m, "frio_extra")
	g.shoot(m, spec, m.f, {"col": COL, "vfx": "flecha_gelo", "vfx_w": 70.0, "vfx_fps": 14.0,
		"vfx_hit": {"nm": "explosao_gelo", "w": 130.0, "anchor": "b", "oy": 12.0, "fps": 14.0}}, "q")
	g.sfx.play("mag_lanca")
	g.fx.ring(m.x, m.y + 14.0, 40.0, COL, 0.3, 3.0)
	g.fx.burst(m.x + cos(m.f) * 24.0, m.y - 12.0, COL, 8, 160.0, 0.3, 2.5, 0.0, m.f, 1.2)


# ---- E: Muralha de Gelo (bloqueia projéteis e movimento, dá para quebrar)
static func e_wall(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 8.0)
	m.lock = 0.3
	m.lmv = 0.3
	g.set_sp(m, ["wall1", "wall2", "wall3", "wall4"], 0.3)
	var t: Vector2 = g.cur(m, S.get("alcance", 230.0))
	g.fx.atlas_skill("mag_e", t.x, t.y, m.f, m)  # atlas no centro da muralha, nao no Thalion
	var pa: float = m.f + PI * 0.5
	var n: int = int(S.get("blocos", 5)) + int(g.modv(m, "muralha_extra"))
	for i in range(n):
		var k := float(i) - (n - 1) * 0.5
		var wx: float = t.x + cos(pa) * k * 26.0
		var wy: float = t.y + sin(pa) * k * 26.0
		g.walls.append({"x": wx, "y": wy, "r": 15.0, "hp": S.get("vida_bloco", 280.0), "t": S.get("duracao", 3.5)})
		g.fx.burst(wx, wy, COL, 6, 120.0, 0.4, 2.5, -60.0, -PI * 0.5, 1.0)
	g.fx.ring(t.x, t.y, 70.0, COL, 0.4, 4.0)
	g.fx.anim("muro_gelo_surge", t.x, t.y + 16.0, n * 26.0 + 50.0, {"anchor": "b", "fps": 14.0})
	g.sfx.play("mag_muralha")


# ---- R: Zero Absoluto (zona gigante: dano por tick, lentidão e Frio até congelar)
static func r_zero(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.lock = 0.4
	m.lmv = 0.3
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.4)
	var t: Vector2 = g.cur(m, S.get("alcance", 420.0))
	g.fx.atlas_skill("mag_r", t.x, t.y, m.f, m)  # atlas no centro do Zero Absoluto, nao no Thalion
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 150.0), "delay": S.get("atraso", 0.5),
		"dur": S.get("duracao", 5.0), "tick": S.get("tick", 0.5),
		"zone": true, "cold": S.get("frio", 0.5), "dmg": S.get("dano", 0.0), "slow": S.get("lentidao", 0.0), "col": Color(0.47, 0.78, 1.0), "fx": "zone", "snd": "zero",
		"vfx_loop": {"nm": "espada_gelo", "w": S.get("raio", 150.0) * 1.7, "anchor": "b", "oy": 14.0, "fps": 10.0, "loop_from": 3, "loop_to": 4}})
	g.sfx.play("zero")
	g.sfx.play("ultcast")
	g.sfx.play_voice("mag", "ult")
	g.fx.ring(m.x, m.y + 14.0, 70.0, COL, 0.45, 5.0)
	g.fx.anim("anel_gelo", t.x, t.y, S.get("raio", 150.0) * 2.2, {"squash": 0.55, "under": true, "fps": 12.0, "delay": S.get("atraso", 0.5) * 0.6})


# ---- Shift: blink curto
static func shift(g, m, a: float) -> void:
	var d: float = g.sk(m, "s").get("distancia", 144.0)
	g.fx.atlas_entre("mag_s", m.x, m.y, m.x + cos(a) * d, m.y + sin(a) * d, a, m)  # atlas no meio do blink
	g.fx.burst(m.x, m.y - 10.0, COL, 14, 200.0, 0.35, 3.0)
	g.fx.anim("vortice_gelo", m.x, m.y - 24.0, 90.0, {"fps": 20.0})
	m.dash = 0.08
	m.steer = false
	m.inv = 0.1
	m.dvx = cos(a) * d / 0.08
	m.dvy = sin(a) * d / 0.08
	g.sfx.play("blink")
