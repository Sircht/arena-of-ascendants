extends RefCounted
# GUERREIRO (Valeron). Cada ataque é uma função separada.
# g = main.gd (acesso a spawn_proj, add_area, set_sp, sfx, fx...), m = lutador.
# Os números (dano, raio, recarga...) vêm de data/balance.json -> "war".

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
	g.fx.atlas_skill("war_b", m.x, m.y, m.f, m)  # atlas na arma (arte deslocada para a frente)
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var c: int = m.combo
	var last := c == 2
	m.combo = (c + 1) % 3
	m.combo_t = 0.9
	m.lock = S.get("recarga_final", 0.42) if last else S.get("recarga", 0.26)
	m.lmv = 0.2
	m.cd["b"] = m.lock
	var seqs := [["atk1", "atk2"], ["atk3", "atk4"], ["atk5", "atk6"]]
	g.set_sp(m, seqs[c], m.lock)
	var r: float = S.get("raio_final", 78.0) if last else S.get("raio", 68.0)
	var arc: float = deg_to_rad(S.get("arco_final", 126.0) if last else S.get("arco", 109.0))
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": r, "arc": arc, "delay": 0.1,
		"dmg": (S.get("dano_final", 110.0) * (1.0 + g.modv(m, "dano_final_combo"))) if last else S.get("dano", 70.0),
		"kb": S.get("empurrao_final", 300.0) if last else S.get("empurrao", 80.0), "col": COL,
		"fx": "slash", "snd": "heavy" if last else "hit"})
	var adv: float = S.get("avanco", 420.0)
	m.kx += cos(m.f) * adv
	m.ky += sin(m.f) * adv
	g.sfx.play("war_corte_forte" if last else "war_corte", 0.0, 0.9 if last else 1.0 + c * 0.06)
	# efeito animado (arte de terceiros, placeholder); se não existir, usa o corte desenhado
	var fl: bool = cos(m.f) < 0.0
	var ok: bool = g.fx.anim("corte_impacto" if last else "slash_branco", m.x + cos(m.f) * r * 0.55, m.y + sin(m.f) * r * 0.35 + (14.0 if last else -10.0),
		r * (2.0 if last else 1.5), {"flip": fl, "anchor": "b" if last else "c", "fps": 20.0, "delay": 0.04,
		"rot": 0.0 if last else (atan2(sin(m.f), absf(cos(m.f))) * 0.5 * (-1.0 if fl else 1.0))})
	g.fx.vfx3d("slash_valeron", m.x, m.y, m.f, r, COL, 0.04, last)
	g.fx.slash(m.x + cos(m.f) * 22.0, m.y - 8.0, m.f, r * 0.8, arc, COL, (0.22 if last else 0.16) * (0.6 if ok else 1.0))


# ---- Q: Golpe Sísmico (cone com delay, atordoa, super armor)
static func q_seismic(g, m) -> void:
	g.fx.atlas_skill("war_q", m.x, m.y, m.f, m)  # atlas na origem do cone
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 5.0)
	m.lock = 0.75
	m.lmv = 0.3
	m.armor = S.get("armadura", 0.75)
	g.set_sp(m, ["q1", "q2", "q3", "q4", "q5", "q6"], 0.75)
	g.add_area({"o": m, "src": "q", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": S.get("raio", 115.0),
		"arc": deg_to_rad(S.get("arco", 103.0)), "delay": S.get("atraso", 0.45),
		"dmg": S.get("dano", 180.0), "stun": S.get("atordoa", 0.5), "kb": S.get("empurrao", 260.0), "fx": "quake", "snd": "war_sismico",
		"vfx": {"nm": "vento_chao", "w": S.get("raio", 115.0) * 1.9, "anchor": "b", "oy": 16.0, "fps": 14.0}})
	g.sfx.play("war_sismico_prep", -4.0, 1.0)
	g.sfx.play("war_sismico", -2.0, 1.0)


# ---- E: Guarda de Ferro (segure). Bloqueio nos primeiros 0,25s = parry
static func e_guard(g, m) -> void:
	g.fx.atlas_skill("war_e", m.x, m.y, m.f, m)  # atlas no heroi (guarda)
	m.blk = true
	m.blk_t = g.sk(m, "e").get("janela_parry", 0.25) * (1.0 + g.modv(m, "janela_parry"))
	STATUS.registrar(m, "contra", m.blk_t)
	g.ft(m, "CONTRA-ATAQUE!", STATUS.cor_familia("buff"), 17, 0.8)
	m.blk_d = 0.0
	g.fx.anim("escudo_runico", m.x, m.y + 14.0, 96.0, {"follow": m, "dy": 14.0, "anchor": "b", "fps": 14.0})
	g.sfx.play("war_guarda", -6.0, 1.0)


static func e_hold(g, m) -> void:
	m.blk_d += g.DT
	if not m.eh or m.blk_d > g.sk(m, "e").get("duracao_max", 2.5):
		m.blk = false
		m.cd["e"] = g.CLS["war"]["e"]


# ---- R: Quebra-Terra (salta até o cursor e esmaga a área)
static func r_quake(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	var t: Vector2 = g.cur(m, S.get("alcance", 300.0))
	g.fx.atlas_skill("war_r", t.x, t.y, m.f, m)  # atlas no destino do salto, nao no heroi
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
		"stun": S.get("atordoa", 0.6), "kb": S.get("empurrao", 500.0), "fx": "smash", "snd": "war_quebra_impacto",
		"vfx": {"nm": "corte_impacto", "w": S.get("raio", 100.0) * 2.6, "anchor": "b", "oy": 18.0, "fps": 14.0, "flip": t.x < m.x}})
	g.fx.anim("espada_fogo", m.x, m.y - 96.0, 44.0, {"follow": m, "dy": -96.0, "fps": 10.0})
	g.sfx.play("war_quebra_salto")
	g.sfx.play("ultcast")
	g.sfx.play_voice("war", "ult")
	g.fx.ring(m.x, m.y + 14.0, 70.0, COL, 0.4, 5.0)
	g.fx.vfx3d("explosao", t.x, t.y, m.f, S.get("raio", 100.0), Color(1.0, 0.42, 0.1), 0.5, true)


# ---- Shift: investida de ombro (empurra quem estiver na frente; o dano está em main.gd -> upd)
static func shift(g, m, a: float) -> void:
	g.fx.atlas_skill("war_s", m.x, m.y, a, m)  # atlas na origem da investida
	var S: Dictionary = g.sk(m, "s")
	var sp: float = S.get("velocidade", 650.0)
	m.dash = S.get("duracao", 0.2)
	m.steer = true
	m.inv = 0.12
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	g.sfx.play("war_investida")
