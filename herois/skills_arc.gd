extends RefCounted
# ARQUEIRA (Lyra). Cada ataque é uma função separada.
# Os números vêm de data/balance.json -> "arc". Os tiros usam g.shoot(), que entende
# perfura / quica / salta / quantidade / espalhamento / teleguiado etc.

const COL := Color(0.8, 1.0, 0.5)
const FB := preload("res://combate/feedback.gd")


static func act(g, m) -> void:
	# Soltou com carga completa: o tiro guardado no buffer sai antes de Q/E/R.
	# Assim animacao, comando guardado e chegada da rede nao engolem o disparo.
	if m.tiro_carregado_carga > 0.0 and m.cd["b"] <= 0.0:
		basic_shot(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_pierce(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_trap(g, m)
	elif m.pr and g.ult_ready(m):
		r_rain(g, m)
	else:
		basic_shot(g, m)


# Passo da carga todo quadro da simulação, mesmo durante lock de animação.
# Segurar carrega; soltar completo guarda so o disparo no buffer; soltar antes
# durante outra acao zera na hora, sem guardar progresso para o proximo clique.
static func passo_carga(g, m, dt: float) -> void:
	var S: Dictionary = g.sk(m, "b")
	var cmax: float = maxf(0.01, float(S.get("carga_max", 0.8)))
	if m.tiro_carregado_buf > 0.0:
		m.tiro_carregado_buf = maxf(0.0, m.tiro_carregado_buf - dt)
	if m.fire:
		if m.tiro_carregado_carga <= 0.0 and m.cd["b"] <= 0.0 and m.dash <= 0.0:
			if m.ch < 0.12 and m.ch + dt >= 0.12:
				g.sfx.play("arc_tensao", -10.0)
			m.ch = minf(cmax, m.ch + dt)
			if m.ch >= cmax and randf() < 0.3:
				g.fx.burst(m.x + cos(m.f) * 20.0, m.y - 12.0, COL, 1, 60.0, 0.3, 2.5)
	elif m.ch > 0.0:
		var p: float = clampf(m.ch / cmax, 0.0, 1.0)
		var completa: float = clampf(float(S.get("carga_completa_frac", 0.98)), 0.5, 1.0)
		if p >= completa:
			m.tiro_carregado_carga = maxf(m.tiro_carregado_carga, p)
			m.tiro_carregado_buf = maxf(0.05, float(S.get("carga_buffer_s", 0.35)))
			m.ch = 0.0
		elif m.fire_antes and (m.lock > 0.0 or m.dash > 0.0 or m.pq or m.pe or m.pr):
			# Soltou incompleto no meio de animação/outra skill: cancela e zera.
			# Nao vira progresso guardado nem tiro atrasado.
			m.ch = 0.0
	m.fire_antes = m.fire


# ---- Botao esquerdo: toque para tiro rápido; segure para carregar um tiro forte
static func basic_shot(g, m) -> void:
	if m.cd["b"] > 0.0:
		return
	if m.tiro_carregado_carga > 0.0:
		var p_guardado: float = m.tiro_carregado_carga
		m.tiro_carregado_carga = 0.0
		m.tiro_carregado_buf = 0.0
		_disparar(g, m, p_guardado)
	elif not m.fire and m.ch > 0.0:
		var S: Dictionary = g.sk(m, "b")
		var cmax: float = maxf(0.01, float(S.get("carga_max", 0.8)))
		var p: float = clampf(m.ch / cmax, 0.0, 1.0)
		m.ch = 0.0
		_disparar(g, m, p)


static func _disparar(g, m, p: float) -> void:
	var S: Dictionary = g.sk(m, "b")
	var spec := S.duplicate()
	spec["dano"] = lerpf(float(S.get("dano", 70.0)), float(S.get("dano_carregado", 150.0)), p)
	spec["velocidade"] = lerpf(float(S.get("velocidade", 650.0)), float(S.get("velocidade_carregado", 930.0)), p)
	spec["alcance"] = lerpf(float(S.get("alcance", 300.0)), float(S.get("alcance_carregado", 420.0)), p)
	spec["raio"] = lerpf(float(S.get("raio", 4.0)), float(S.get("raio_carregado", 7.0)), p)
	# Skilled Sniper não forca mais carga cheia: o tiro rápido continua, e o
	# bonus da carta cresce com a carga (total na carga completa).
	spec["dano"] = float(spec["dano"]) * (1.0 + g.modv(m, "dano_tiro_carregado") * p)
	spec["alcance"] = float(spec["alcance"]) * (1.0 + g.modv(m, "alcance_tiro_carregado") * p)
	var precisao: float = g.modv(m, "precisao_tiro_carregado") * p
	spec["velocidade"] = float(spec["velocidade"]) * (1.0 + precisao)
	spec["raio"] = float(spec["raio"]) * (1.0 + precisao * 0.5)
	g.shoot(m, spec, m.mira_f, {"col": COL, "hitsnd": "arc_flecha_hit"}, "b")
	# Tiro planta os pes: andar mirando so mira, disparar para a Lyra.
	m.lock = lerpf(float(S.get("trava_movimento_s", 0.24)), float(S.get("trava_movimento_carregado_s", 0.34)), p)
	m.lmv = 0.0
	m.sx = 0.0
	m.sy = 0.0
	m.recuo_t = FB.num("recuo_s", 0.14)
	m.recuo_f = m.mira_f
	# sem atlas parado duplicando o projétil: a flecha real é o visual, colada na hitbox
	if p > 0.7:
		g.set_sp(m, ["pierce3", "shot4", "shot5"], 0.34)
	else:
		g.set_sp(m, ["shot3", "shot4", "shot5"], 0.24)
	m.cd["b"] = S.get("recarga", 0.28)
	m.ch = 0.0
	g.sfx.play("arc_forte" if p > 0.7 else "arc_tiro", 0.0, 1.05 - 0.1 * p)


# ---- Q: Flecha Perfurante (atravessa e causa mais dano à distância)
static func q_pierce(g, m) -> void:
	# sem atlas parado duplicando o projétil: a esfera/flecha real é o visual, colada na hitbox
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 4.5)
	# Q tambem planta os pes durante o disparo.
	m.lock = float(S.get("trava_movimento_s", 0.42))
	m.lmv = 0.0
	m.sx = 0.0
	m.sy = 0.0
	g.set_sp(m, ["pierce2", "pierce3", "pierce4", "pierce5", "pierce6"], 0.42)
	g.shoot(m, S, m.mira_f, {"col": Color(0.85, 1.0, 0.55), "hitsnd": "arc_flecha_hit", "marca_lyra": true}, "q")
	m.recuo_t = FB.num("recuo_s", 0.14)
	m.recuo_f = m.mira_f
	g.sfx.play("arc_perfurante")
	g.fx.add_shake(2.0)


# ---- E: Armadilha de Espinhos (prende por 1s ao pisar)
static func e_trap(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 7.0)
	m.lock = 0.25
	m.lmv = FB.num("e_andando_fator", 0.85)
	g.set_sp(m, ["trap1", "trap2", "trap3", "trap4", "trap5"], 0.5)
	var t: Vector2 = g.cur(m, S.get("alcance", 230.0))
	if not g.get("lyra_vfx_3d"):
		g.fx.atlas_skill("arc_e", t.x, t.y, m.f, m)  # atlas na armadilha, nao na Lyra
	var max_armadilhas: int = 1 + int(g.modv(m, "armadilhas_extra"))
	var minhas: Array = g.traps.filter(func(x): return x["o"] == m)
	while minhas.size() >= max_armadilhas:
		g.traps.erase(minhas.pop_front())   # Jardim de Espinhos: a mais antiga sai
	g.traps.append({"o": m, "x": t.x, "y": t.y, "t": 0.0, "dead": false, "arm": S.get("armar", 0.6),
		"rad": S.get("raio_gatilho", 42.0), "dmg": S.get("dano", 60.0), "root": S.get("prende", 1.0),
		"visao_raio": FB.num("armadilha_visao_raio_px", 170.0), "revela": FB.num("armadilha_revela_s", 2.5),
		"conjuro": g.COMBATE.nova_conjuracao_lyra(m)})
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
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 115.0), "delay": S.get("atraso", 0.6),
		"dur": S.get("duracao", 3.0), "tick": S.get("tick", 0.5),
		"dmg": S.get("dano", 85.0), "col": Color(0.55, 1.0, 0.45), "fx": "rain", "snd": ""})
	g.sfx.play("arc_chuva_lanca")
	g.sfx.play("ultcast")
	g.sfx.play_voice("arc", "ult")
	g.fx.ring(m.x, m.y + 14.0, 60.0, COL, 0.4, 4.0)


# ---- Shift: rolamento para trás atirando
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var back: float = m.f + PI
	var sp: float = S.get("velocidade", 520.0)
	m.dash = S.get("duracao", 0.22)
	m.dash_preciso = false
	m.steer = true
	m.inv = 0.16
	m.dvx = cos(back) * sp
	m.dvy = sin(back) * sp
	# quadros do rolamento seguem o dash; depois aterrissa atirando
	g.set_sp(m, ["land", "land", "land2"], m.dash + 0.2)
	g.shoot(m, S.get("tiro", {}), m.mira_f, {"col": COL, "hitsnd": "arc_flecha_hit"}, "s")
	g.sfx.play("arc_rolamento")
	g.sfx.play("arc_tiro", -2.0, 1.12)
