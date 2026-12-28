extends RefCounted
# VESPER, a Lâmina sem Rosto (assassina caçadora de magos). Veio do protótipo 3D (arena-godot-3d).
# Entra, mata em 3 segundos e sai. Pouca vida, dano enorme por trás.
# Os números vêm de data/balance.json -> "ves". Quadros em assets/ves/ (f = frente, b = costas, s = lado).
#
# Passiva, Caça Silenciosa (números no bloco "b"): golpe pelas costas dá "dano_costas" x dano e 1 ponto
#   de Sombra no alvo (dura "sombra_dur"). Com "sombra_max" pontos, o próximo golpe explode (+"dano_sombra").
# M1 Corte Duplo: 2 cortes rápidos e o 3º é um giro em volta que empurra.
# Q  Corte em X: 2 cortes seguidos. No alvo marcado o 2º corte dobra e deixa lento.
# E  Marca da Morte: marca o inimigo mais perto do mouse. Ela bate mais forte nele; matar o marcado zera o SHIFT.
# R  Dança das Lâminas: some invisível e invulnerável, aparece na área do mouse e dá 3 cortes. O último executa.
#    Se não matar ninguém, volta para onde ativou.
# SHIFT Passo Sombrio: blink. Mirando no marcado (perto do mouse), aparece nas costas dele. Fica invisível 1,5 s.
#
# Visual e som de cada skill: data/efeitos_skill/ves.json (g.fx.skill). Aqui só o instante em que entram.
#
# Estado da Vesper e dos alvos fica em "meta" do lutador (set_meta), só no anfitrião:
#   ves_alvo (lutador marcado), ves_marca_ate (tempo do jogo), ves_sombra / ves_sombra_ate (no alvo).

const COL := Color("54f0ff")      # ciano


# lado do desenho pela mira: "f" (virada para a tela), "b" (de costas) ou "s" (de lado)
static func lado(m) -> String:
	var s := sin(m.f)
	if s < -0.6:
		return "b"
	if s > 0.6:
		return "f"
	return "s"


# quadros de ataque por lado: qual = 0, 1 (cortes), 2 (giro) ou 3 (Corte em X)
# O primeiro quadro escolhe o clipe 3D (data/herois_3d.json "ves" golpes): 0 = corte 1, 2 = corte 2, 1 = giro.
static func quadros(m, qual: int) -> Array:
	var d := lado(m)
	var seqs := [
		{"f": ["atk_f0", "atk_f2"], "b": ["atk_b0", "atk_b1"], "s": ["atk_s0", "atk_s1"]},
		{"f": ["atk_f2", "atk_f3"], "b": ["atk_b2", "atk_b3"], "s": ["atk_s2", "atk_s3"]},
		{"f": ["atk_f1", "atk_f2"], "b": ["atk_b1", "atk_b2", "atk_b1"], "s": ["atk_s1", "atk_s2", "atk_s1"]},
		{"f": ["atk_f0", "atk_f1", "atk_f1", "atk_f2"], "b": ["atk_b1", "atk_b2", "atk_b2", "atk_b3"], "s": ["atk_s1", "atk_s2", "atk_s2", "atk_s3"]}]
	return seqs[qual][d]


static func act(g, m) -> void:
	if m.pr and g.ult_ready(m):
		r_danca(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_marca(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_corte_x(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---------------------------------------------------------------- marca e passiva
# lê um valor guardado no lutador (set_meta); def se não tiver
static func meta(o, k: String, def = null):
	return o.get_meta(k) if o.has_meta(k) else def


static func marcado(g, m):
	var t = meta(m, "ves_alvo")
	if t == null or not is_instance_valid(t) or t.hp <= 0.0 or g.gtime > float(meta(m, "ves_marca_ate", 0.0)):
		return null
	return t


# a Vesper está atrás de para onde o alvo olha?
static func pelas_costas(m, t) -> bool:
	var dx: float = m.x - t.x
	var dy: float = m.y - t.y
	var d := sqrt(dx * dx + dy * dy)
	if d < 4.0:
		return true
	return (cos(t.f) * dx + sin(t.f) * dy) / d < -0.3


# dano da Vesper: passiva (costas + pontos de Sombra) e bônus no marcado. Tudo passa por g.dmg.
static func bater(g, m, t, base: float, src: String, kb: float = 0.0) -> void:
	var B: Dictionary = g.sk(m, "b")
	var v := base
	var costas := pelas_costas(m, t)
	if costas:
		v *= float(B.get("dano_costas", 1.5)) + g.modv(m, "dano_costas")
	var pts := int(meta(t, "ves_sombra", 0)) if g.gtime < float(meta(t, "ves_sombra_ate", 0.0)) else 0
	var explodiu := pts >= int(B.get("sombra_max", 3.0))
	if explodiu:
		v += float(B.get("dano_sombra", 150.0))
		pts = 0
		g.fx.skill_acerto("ves/sombra", m, t)
	elif costas:
		pts += 1
		t.set_meta("ves_sombra_ate", g.gtime + float(B.get("sombra_dur", 4.0)))
	t.set_meta("ves_sombra", pts)
	if t == marcado(g, m):
		v *= 1.0 + float(g.sk(m, "e").get("dano_extra", 0.2)) + g.modv(m, "marca_dano")
	g.dmg(t, v, m, {"src": src, "kb": kb, "ka": atan2(t.y - m.y, t.x - m.x), "snd": "ves_explosao" if explodiu else ("ves_costas" if costas else "hit")})
	if costas and not explodiu:
		g.sfx.play("ves_ponto", -6.0)
	if t.hp <= 0.0 and t == meta(m, "ves_alvo"):
		# matou o marcado: SHIFT pronto
		m.cd["s"] = 0.0
		m.set_meta("ves_alvo", null)
		t.ves_marcado_t = 0.0
		g.sfx.play("ves_marca_mata")


# acerta todo inimigo dentro do cone (arc > 0) ou do círculo (arc = 0) em volta de (x, y)
static func golpe_area(g, m, x: float, y: float, r: float, arc_graus: float, dano: float, src: String, kb: float, efx: String, extra = null) -> void:
	r *= 1.0 + g.modv(m, "alcance_perto")   # carta Titã
	var a := {"k": "f" if arc_graus > 0.0 else "c", "x": x, "y": y, "a": m.f, "r": r, "arc": deg_to_rad(arc_graus)}
	g.SK["tekton"].golpe_na_area(g, a.merged({"o": m, "src": src}))
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			var v := dano
			if extra != null:
				v = extra.call(t, v)
			g.fx.skill_acerto(efx, m, t)
			bater(g, m, t, v, src, kb)


# agenda um golpe para daqui a `delay` segundos (área sem dano próprio que chama `cb` ao bater)
static func agendar(g, m, delay: float, cb: Callable) -> void:
	g.add_area({"o": m, "src": "", "k": "c", "x": m.x, "y": m.y, "r": 0.0, "delay": delay, "dmg": 0.0, "col": COL, "cb": cb})


# ---- Botão esquerdo: Corte Duplo Rápido (2 cortes e um giro)
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var c: int = m.combo
	var giro := c == 2
	m.combo = (c + 1) % 3
	m.combo_t = 0.8
	m.lock = S.get("recarga_final", 0.34) if giro else S.get("recarga", 0.2)
	m.lmv = 0.4
	m.cd["b"] = m.lock
	g.set_sp(m, quadros(m, c), m.lock)
	var efx: String = "ves/giro" if giro else "ves/basico%d" % (c + 1)
	g.fx.skill(efx, m, {"impacto": 0.1 if giro else 0.06, "raio_px": (S.get("raio_final", 62.0) if giro else S.get("raio", 58.0)) * (1.0 + g.modv(m, "alcance_perto"))})
	if giro:
		agendar(g, m, 0.1, func(gg, _a):
			golpe_area(gg, m, m.x, m.y, S.get("raio_final", 62.0), 0.0, S.get("dano_final", 120.0), "b", S.get("empurrao_final", 220.0), efx))
	else:
		agendar(g, m, 0.06, func(gg, _a):
			golpe_area(gg, m, m.x, m.y, S.get("raio", 58.0), S.get("arco", 120.0), S.get("dano", 80.0), "b", S.get("empurrao", 60.0), efx))


# ---- Q: Corte em X (2 cortes; no marcado o 2º dobra e deixa lento)
static func q_corte_x(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 6.0)
	m.lock = 0.36
	m.lmv = 0.3
	g.set_sp(m, quadros(m, 3), 0.36)
	for i in range(2):
		var segundo := i == 1
		g.fx.skill("ves/q%d" % (i + 1), m, {"impacto": 0.2 if segundo else 0.06, "raio_px": S.get("raio", 72.0) * (1.0 + g.modv(m, "alcance_perto"))})
		agendar(g, m, 0.06 if not segundo else 0.2, func(gg, _a):
			golpe_area(gg, m, m.x, m.y, S.get("raio", 72.0), S.get("arco", 120.0), S.get("dano", 140.0), "q", 40.0, "ves/q%d" % (i + 1),
				func(t, v):
					if segundo and t == marcado(gg, m):
						g.lentidao(t, float(S.get("lentidao", 1.0)), m)
						return v * 2.0
					return v))


# ---- E: Marca da Morte (inimigo mais perto do mouse, dentro do alcance)
static func e_marca(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	var melhor = null
	var md := INF
	for t in g.enemies(m):
		if t.hp <= 0.0 or g.hyp(t.x - m.x, t.y - m.y) > S.get("alcance", 210.0) or not g.seen_by(m.team, t):   # não marca quem está escondido
			continue
		var dm: float = g.hyp(t.x - m.ax, t.y - m.ay)
		if dm < md:
			md = dm
			melhor = t
	if melhor == null:
		return  # sem alvo nao nasce atlas (antes poluia na Vesper a cada aperto)
	var anterior = meta(m, "ves_alvo")
	if anterior != null and is_instance_valid(anterior) and anterior != melhor:
		anterior.ves_marcado_t = 0.0   # trocou de alvo: símbolo sai da cabeça do antigo
	m.cd["e"] = S.get("recarga", 10.0)
	m.set_meta("ves_alvo", melhor)
	m.set_meta("ves_marca_ate", g.gtime + float(S.get("duracao", 4.0)))
	melhor.ves_marcado_t = float(S.get("duracao", 4.0))   # símbolo sobre a cabeça, segue a pessoa (snapshot)
	melhor.ves_marca_skin = g._skin_de(m)
	m.lock = 0.12
	m.lmv = 0.6
	g.set_sp(m, quadros(m, 0), float(S.get("pose_dur", 0.42)))   # só a pose: a trava continua 0,12 s
	# sem anel nem atlas no chão: a leitura é o símbolo sobre a cabeça (main.gd)
	g.fx.skill("ves/e", m)
	g.fx.skill_acerto("ves/e", m, melhor)


# ---- R: Dança das Lâminas (some, aparece na área e dá 3 cortes; o último executa)
static func r_danca(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	var ox: float = m.x
	var oy: float = m.y
	var alvo: Vector2 = g.cur(m, S.get("alcance", 180.0))
	g.fx.atlas_skill("ves_r", alvo.x, alvo.y, m.f, m)  # atlas no destino da danca, nao na Vesper
	var sumir: float = S.get("atraso", 1.0)
	var raio: float = S.get("raio", 90.0)
	m.inv = sumir + 0.75
	m.invis_t = sumir
	m.lock = sumir + 0.75
	m.lmv = 0.0
	g.set_sp(m, ["ult_some"], sumir)   # gira para dentro da capa e some
	g.spawn_ghost(m)
	g.fx.skill("ves/r_some", m, {"x": ox, "y": oy})
	g.fx.skill("ves/r_area", m, {"x": alvo.x, "y": alvo.y, "raio_px": raio, "impacto": sumir})
	g.sfx.play_voice("ves", "ult")
	var estado := {"matou": false}
	# aparece na borda de dentro da área, do lado de onde veio
	agendar(g, m, sumir, func(gg, _a):
		var vx: float = ox - alvo.x
		var vy: float = oy - alvo.y
		var dv: float = maxf(1.0, gg.hyp(vx, vy))
		var k: float = minf(raio * 0.4, dv) / dv
		var p: Vector2 = gg.clamp_point(Vector2(alvo.x + vx * k, alvo.y + vy * k))
		m.x = p.x
		m.y = p.y
		m.kx = 0.0
		m.ky = 0.0)
	for i in range(3):
		var ultimo := i == 2
		agendar(g, m, sumir + 0.05 + i * 0.22, func(gg, _a):
			gg.set_sp(m, ["ult_c%d" % (i + 1)], 0.22 if not ultimo else 0.4)   # cada corte tem clipe próprio
			m.seq_hit = 0.0   # o golpe acerta agora: a pose já entra no impacto
			var efx := "ves/r%d" % (i + 1)
			gg.fx.skill(efx, m, {"angulo": m.f + i * 2.1, "raio_px": raio})
			for t in gg.enemies(m):
				if t.hp <= 0.0 or gg.hyp(t.x - m.x, t.y - m.y) > raio + gg.corpo(t) - 14.0:
					continue
				gg.fx.skill_acerto(efx, m, t)
				var dano: float = S.get("dano", 220.0)
				if ultimo and t.hp - dano < t.maxhp * float(S.get("executa", 0.25)):
					# execução: tira o que sobrou
					gg.fx.anim("corte_impacto", t.x, t.y + 10.0, 120.0, {"anchor": "b", "fps": 16.0})
					gg.dmg(t, maxf(t.hp, dano), m, {"src": "r", "snd": "ves_executa", "tipo_dano": "verdadeiro", "sem_escala": true})
				else:
					bater(gg, m, t, dano, "r")
				if t.hp <= 0.0:
					estado["matou"] = true)
	# não matou ninguém: volta para onde ativou
	agendar(g, m, sumir + 0.75, func(gg, _a):
		if not estado["matou"] and m.hp > 0.0:
			gg.fx.skill("ves/r_volta", m, {"x": m.x, "y": m.y})
			m.x = ox
			m.y = oy
			gg.fx.skill("ves/r_volta", m, {"x": ox, "y": oy}))


# ---- Shift: Passo Sombrio (blink; no marcado perto do mouse, aparece nas costas dele)
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	g.spawn_ghost(m)
	g.fx.skill("ves/shift_sai", m, {"x": m.x, "y": m.y})
	var t = marcado(g, m)
	if t != null and g.hyp(t.x - m.ax, t.y - m.ay) < 80.0 and g.hyp(t.x - m.x, t.y - m.y) <= S.get("alcance", 240.0):
		var p: Vector2 = g.clamp_point(Vector2(t.x - cos(t.f) * 30.0, t.y - sin(t.f) * 30.0))
		m.x = p.x
		m.y = p.y
		m.f = atan2(t.y - m.y, t.x - m.x)
	else:
		var d: float = S.get("distancia", 150.0)
		var destino := Vector2(m.dash_destino_x, m.dash_destino_y) if m.dash_preciso else Vector2(m.x + cos(a) * d, m.y + sin(a) * d)
		var p: Vector2 = g.clamp_point(destino)
		m.x = p.x
		m.y = p.y
	m.kx = 0.0
	m.ky = 0.0
	m.invis_t = S.get("invis_duracao", 1.5)
	g.set_sp(m, ["passo"], float(S.get("pose_dur", 0.5)))   # só a pose de saída: não trava nada
	g.fx.skill("ves/shift_chega", m)
