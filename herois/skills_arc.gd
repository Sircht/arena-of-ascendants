extends RefCounted
# ARQUEIRA (Lyra). Cada ataque é uma função separada.
# Os números vêm de data/balance.json -> "arc". Os tiros usam g.shoot(), que entende
# perfura / quica / salta / quantidade / espalhamento / teleguiado etc.

const COL := Color(0.8, 1.0, 0.5)
const FB := preload("res://combate/feedback.gd")


static func act(g, m) -> void:
	if m.pq and m.cd["q"] <= 0.0:
		q_pierce(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_trap(g, m)
	elif m.pr and g.ult_ready(m):
		r_rain(g, m)
	else:
		basic_shot(g, m)


# ---- Botão esquerdo: tiro rápido; segure para carregar um tiro mais forte
static func basic_shot(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var cmax: float = S.get("carga_max", 0.8)
	if m.fire and m.cd["b"] <= 0.0:
		if m.ch <= 0.0:
			g.sfx.play("charge", -8.0, 1.2)
		m.ch = minf(cmax, m.ch + g.DT)
		if m.ch >= cmax and randf() < 0.3:
			g.fx.burst(m.x + cos(m.f) * 20.0, m.y - 12.0, COL, 1, 60.0, 0.3, 2.5)
	elif m.ch > 0.0 and not m.fire:
		var p: float = m.ch / cmax
		if g.modv(m, "so_carregado") > 0.0 and p < 0.999:
			return   # Skilled Sniper: soltou antes da carga cheia, a flecha fica no arco
		var spec := S.duplicate()
		spec["dano"] = lerpf(S.get("dano", 70.0), S.get("dano_carregado", 150.0), p)
		spec["velocidade"] = lerpf(S.get("velocidade", 650.0), S.get("velocidade_carregado", 930.0), p)
		spec["raio"] = lerpf(S.get("raio", 4.0), S.get("raio_carregado", 7.0), p)
		g.shoot(m, spec, m.mira_f, {"col": COL, "tracer_lyra": true}, "b")
		m.recuo_t = FB.num("recuo_s", 0.14)
		m.recuo_f = m.mira_f
		g.fx.atlas_frente("arc_b", m.x, m.y, m.mira_f, m)  # atlas do projetil, cauda no arco e corpo a frente
		if p > 0.7:
			g.set_sp(m, ["pierce3", "shot4", "shot5"], 0.34)
		else:
			g.set_sp(m, ["shot3", "shot4", "shot5"], 0.24)
		m.cd["b"] = S.get("recarga", 0.28)
		m.ch = 0.0
		g.sfx.play("shot_big" if p > 0.7 else "shot", 0.0, 0.9 + 0.3 * (1.0 - p))
		g.fx.burst(m.x + cos(m.f) * 24.0, m.y - 12.0, COL, 4 + int(6.0 * p), 140.0, 0.2, 2.0, 0.0, m.f, 0.8)


# ---- Q: Flecha Perfurante (atravessa e causa mais dano à distância)
static func q_pierce(g, m) -> void:
	g.fx.atlas_frente("arc_q", m.x, m.y, m.mira_f, m)  # atlas do projetil, cauda no arco e corpo a frente
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 4.5)
	m.lock = 0.3
	m.lmv = FB.num("q_andando_fator", 0.85)
	g.set_sp(m, ["pierce2", "pierce3", "pierce4", "pierce5", "pierce6"], 0.42)
	g.shoot(m, S, m.mira_f, {"col": Color(0.85, 1.0, 0.55), "tracer_lyra": true, "marca_lyra": true}, "q")
	m.recuo_t = FB.num("recuo_s", 0.14)
	m.recuo_f = m.mira_f
	g.sfx.play("pierce")
	g.fx.slash(m.x + cos(m.f) * 26.0, m.y - 12.0, m.f, 34.0, 1.4, COL, 0.18)
	g.fx.add_shake(2.0)


# ---- E: Armadilha de Espinhos (prende por 1s ao pisar)
static func e_trap(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 7.0)
	m.lock = 0.25
	m.lmv = FB.num("e_andando_fator", 0.85)
	g.set_sp(m, ["trap1", "trap2", "trap3", "trap4", "trap5"], 0.5)
	var t: Vector2 = g.cur(m, S.get("alcance", 230.0))
	g.fx.atlas_skill("arc_e", t.x, t.y, m.f, m)  # atlas na armadilha, nao na Lyra
	var max_armadilhas: int = 1 + int(g.modv(m, "armadilhas_extra"))
	var minhas: Array = g.traps.filter(func(x): return x["o"] == m)
	while minhas.size() >= max_armadilhas:
		g.traps.erase(minhas.pop_front())   # Jardim de Espinhos: a mais antiga sai
	g.traps.append({"o": m, "x": t.x, "y": t.y, "t": 0.0, "dead": false, "arm": S.get("armar", 0.6),
		"rad": S.get("raio_gatilho", 42.0), "dmg": S.get("dano", 60.0), "root": S.get("prende", 1.0),
		"visao_raio": FB.num("armadilha_visao_raio_px", 170.0), "revela": FB.num("armadilha_revela_s", 2.5)})
	g.sfx.play("arc_armadilha", -6.0, 1.0)
	g.fx.ring(t.x, t.y, 24.0, COL, 0.3, 3.0)


# ---- R: Chuva de Flechas (área grande por 3s)
static func r_rain(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.lock = 0.4
	m.lmv = FB.num("r_andando_fator", 0.7)
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.7)
	var t: Vector2 = g.cur(m, S.get("alcance", 420.0))
	g.fx.atlas_skill("arc_r", t.x, t.y, m.f, m)  # atlas no centro da chuva, nao na Lyra
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 115.0), "delay": S.get("atraso", 0.6),
		"dur": S.get("duracao", 3.0), "tick": S.get("tick", 0.5),
		"dmg": S.get("dano", 85.0), "col": Color(0.55, 1.0, 0.45), "fx": "rain", "snd": "rain"})
	g.ft(m, FB.texto_impacto("ult_lyra"), COL.lightened(0.25), 20, 1.0)
	g.sfx.play("arc_chuva_lanca")
	g.sfx.play("ultcast")
	g.sfx.play_voice("arc", "ult")
	g.fx.ring(m.x, m.y + 14.0, 60.0, COL, 0.4, 4.0)


# ---- Shift: rolamento para trás atirando
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var back: float = m.f + PI
	g.fx.atlas_skill("arc_s", m.x, m.y, back, m)  # atlas na origem, virado para onde ela rola
	var sp: float = S.get("velocidade", 520.0)
	m.dash = S.get("duracao", 0.22)
	m.steer = true
	m.inv = 0.16
	m.dvx = cos(back) * sp
	m.dvy = sin(back) * sp
	# quadros do rolamento seguem o dash; depois aterrissa atirando
	g.set_sp(m, ["land", "land", "land2"], m.dash + 0.2)
	g.shoot(m, S.get("tiro", {}), m.mira_f, {"col": COL, "tracer_lyra": true}, "s")
	g.sfx.play("arc_rolamento")
	g.sfx.play("shot", -6.0, 1.3)
