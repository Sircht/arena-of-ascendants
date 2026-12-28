extends RefCounted
# GUERREIRO (Valeron). Cada ataque é uma função separada.
# g = main.gd (acesso a spawn_proj, add_area, set_sp, sfx, fx...), m = lutador.
# Os números (dano, raio, recarga...) vêm de data/balance.json -> "war".
# O que aparece e toca (VFX + SFX) vem de data/efeitos_skill/war.json, guia docs/EFEITOS_SKILL.md.

const COL := Color(1.0, 0.78, 0.4)
const STATUS := preload("res://interface/status_personagem.gd")


static func act(g, m) -> void:
	if m.blk:
		e_hold(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_guard(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_seismic(g, m)
	elif m.pr and g.ult_ready(m):
		r_quake(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basic_combo(g, m)


# ---- Botão esquerdo: combo de 3 golpes (o último é o mais forte)
static func basic_combo(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var c: int = m.combo
	var last := c == 2
	m.combo = (c + 1) % 3
	m.combo_t = 0.9
	m.lock = S.get("recarga_final", 0.42) if last else S.get("recarga", 0.26)
	m.lmv = S.get("velocidade_atirando", 0.5)   # anda devagar enquanto bate
	m.cd["b"] = m.lock
	var seqs := [["atk1", "atk2"], ["atk3", "atk4"], ["atk5", "atk6"]]
	g.set_sp(m, seqs[c], m.lock)
	var r: float = S.get("raio_final", 78.0) if last else S.get("raio", 68.0)
	var arc: float = deg_to_rad(S.get("arco_final", 126.0) if last else S.get("arco", 109.0))
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": r, "arc": arc, "delay": 0.1,
		"dmg": (S.get("dano_final", 110.0) * (1.0 + g.modv(m, "dano_final_combo"))) if last else S.get("dano", 70.0),
		"kb": 0.0, "col": COL,
		"fx": "slash", "snd": "heavy" if last else "hit", "efx": "war/basico%d" % (c + 1)})
	# sem empurrao e sem mini dash no basico: ele só continua andando para onde o jogador manda, mais devagar


# ---- Q: Golpe Sísmico (cone com delay, atordoa, super armor)
static func q_seismic(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 5.0)
	m.lock = 0.75
	m.lmv = 0.3
	m.armor = S.get("armadura", 0.75)
	g.set_sp(m, ["q1", "q2", "q3", "q4", "q5", "q6"], 0.75)
	g.add_area({"o": m, "src": "q", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": S.get("raio", 115.0),
		"arc": deg_to_rad(S.get("arco", 103.0)), "delay": S.get("atraso", 0.45),
		"dmg": S.get("dano", 180.0), "stun": S.get("atordoa", 0.5), "kb": S.get("empurrao", 260.0), "fx": "quake", "snd": "war_sismico", "efx": "war/q"})


# ---- E: Guarda de Ferro (segure). Bloqueio nos primeiros 0,25s = parry
static func e_guard(g, m) -> void:
	m.blk = true
	m.blk_t = g.sk(m, "e").get("janela_parry", 0.25) * (1.0 + g.modv(m, "janela_parry"))
	STATUS.registrar(m, "contra", m.blk_t)
	g.ft(m, "CONTRA-ATAQUE!", STATUS.cor_familia("buff"), 17, 0.8)
	m.blk_d = 0.0
	g.fx.skill("war/e", m, {"impacto": m.blk_t})   # o leão fica aceso só enquanto o parry vale


static func e_hold(g, m) -> void:
	m.blk_d += g.DT
	g.fx.skill_nivel("war/e_segura", m, 1.0)
	if not m.eh or m.blk_d > g.sk(m, "e").get("duracao_max", 2.5):
		m.blk = false
		m.cd["e"] = g.CLS["war"]["e"]


# ---- R: Quebra-Terra (salta até o cursor e esmaga a área)
static func r_quake(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	var t: Vector2 = g.cur(m, S.get("alcance", 300.0))
	m.dvx = (t.x - m.x) / 0.5
	m.dvy = (t.y - m.y) / 0.5
	m.dash = 0.5
	m.steer = false
	m.inv = 0.5
	m.pushed = true
	m.lock = 0.95
	m.lmv = 0.0
	m.armor = 0.95
	m.jump = 0.5
	m.jump_len = 0.5
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.95)
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 100.0), "delay": 0.5, "dmg": S.get("dano", 300.0),
		"stun": S.get("atordoa", 0.6), "kb": S.get("empurrao", 500.0), "fx": "smash", "snd": "war_quebra_impacto", "efx": "war/r"})
	g.sfx.play("ultcast")
	g.sfx.play_voice("war", "ult")


# ---- Shift: investida de ombro (empurra quem estiver na frente; o dano está em main.gd -> upd)
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var sp: float = S.get("velocidade", 650.0)
	m.dash = S.get("duracao", 0.2)
	m.dash_preciso = false
	m.steer = true
	m.inv = 0.12
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	g.fx.skill("war/s", m, {"angulo": a, "impacto": 0.0, "saida": m.dash})
