extends RefCounted
# VORANA, a Faísca Errante. Maga de fogo que atira com o dedo, como se fosse uma pistola.
# Joga em movimento: atira andando, risca o chão no dash e na ult vira um pião de fogo.
# Os números vêm de data/balance.json -> "vorana". Só recarga e barra de ult, como os outros heróis.
#
# Passiva, Pavio Aceso: o Q deixa Brasa no alvo por "marca_duracao" s. O próximo tiro dela nesse alvo
#    explode a Brasa em área (dano_brasa, raio_brasa, no bloco "q").
# M1 Dedo no Gatilho: tiros rápidos, uma mão de cada vez. Atira andando.
# Q  Tiro Engatilhado: puxa o gatilho e solta um tiro que atravessa todo mundo e deixa Brasa.
# E  Aro de Fogo: roda no calcanhar e abre um aro em volta. Lentidão em quem pega; escudo se acertar alguém.
# R  Pião de Fogo: gira atirando para todos os lados por "duracao" s, mais rápida. Andando atira no ritmo
#    cheio; parada, na metade. Cada "recarga_por_px" px andados tira 1 s da recarga do SHIFT.
#    Tiro que sai perto da mira vai no alvo (g.shoot corrige), então mirar bem ainda vale.
# SHIFT Risca-Fósforo: dash até o mouse que deixa uma trilha queimando.
#
# Visual e som de cada skill: data/efeitos_skill/vorana.json. Aqui só o instante em que entram.
# Estado guardado em "meta", só no anfitrião: vor_fim (quando a ult acaba), vor_ini (início da volta),
#   vor_mao (tiro par ou ímpar), vor_brasa_ate (no alvo), vor_brasa_dono (no alvo), vor_pisca (desenho da Brasa).

const COL := Color(1.0, 0.48, 0.12)
const VOLTA_S := 0.6      # uma volta do pião: igual ao clipe "ult_giro" (ferramentas/vorana/animacao.py)


static func meta(o, k: String, def = 0.0):
	return o.get_meta(k) if o.has_meta(k) else def


static func girando(g, m) -> bool:
	return m.hp > 0.0 and g.gtime < float(meta(m, "vor_fim"))


static func act(g, m) -> void:
	_piscar_brasa(g, m)
	var na_ult := girando(g, m)
	m.chg_t["vult"] = maxf(0.0, float(meta(m, "vor_fim")) - g.gtime) if na_ult else 0.0   # o bot lê daqui
	if m.pr and not na_ult and g.ult_ready(m):
		r_piao(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_engatilhado(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_aro(g, m)
	elif na_ult:
		_girar(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---- M1: Dedo no Gatilho
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var esquerda: bool = int(meta(m, "vor_mao", 0)) % 2 == 1
	m.set_meta("vor_mao", int(meta(m, "vor_mao", 0)) + 1)
	m.cd["b"] = S.get("recarga", 0.26)
	m.lock = S.get("trava_movimento_s", 0.1)
	m.lmv = S.get("velocidade_atirando", 0.8)
	g.set_sp(m, ["tiro2"] if esquerda else ["tiro1"], float(m.cd["b"]))
	g.shoot(m, S, m.f, {"col": COL, "vorana": true}, "b")
	g.fx.skill("vorana/tiro_e" if esquerda else "vorana/tiro_d", m)


# ---- Q: Tiro Engatilhado (o tiro sai "atraso" s depois, para onde ela mira na hora)
static func q_engatilhado(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var atraso: float = S.get("atraso", 0.27)
	m.cd["q"] = S.get("recarga", 5.5)
	m.lock = atraso + 0.12
	m.lmv = S.get("velocidade_atirando", 0.45)
	g.set_sp(m, ["q"], m.lock)
	g.add_area({"o": m, "src": "q", "k": "c", "x": m.x, "y": m.y, "a": m.f, "r": 20.0, "delay": atraso, "efx": "vorana/q",
		"cb": func(jogo, _a): jogo.shoot(m, S, m.f, {"col": COL, "vorana": true}, "q")})


# chamado pelo main.gd quando um tiro dela acerta alguém
static func acertou(g, m, alvo, src: String) -> void:
	var Q: Dictionary = g.sk(m, "q")
	if src == "q":
		g.fx.skill_acerto("vorana/q", m, alvo)
		if alvo.hp > 0.0:
			alvo.set_meta("vor_brasa_ate", g.gtime + float(Q.get("marca_duracao", 4.0)))
			alvo.set_meta("vor_brasa_dono", m.get_instance_id())
			alvo.set_meta("vor_pisca", 0.0)
		return
	g.fx.skill_acerto("vorana/tiro_d", m, alvo)
	if not com_brasa(g, m, alvo):
		return
	alvo.set_meta("vor_brasa_ate", 0.0)
	g.add_area({"o": m, "src": "q", "k": "c", "x": alvo.x, "y": alvo.y, "r": Q.get("raio_brasa", 54.0), "delay": 0.03,
		"dmg": Q.get("dano_brasa", 80.0), "kb": Q.get("empurrao", 0.0), "col": COL, "efx": "vorana/brasa_explode"})


static func com_brasa(g, m, alvo) -> bool:
	return g.gtime < float(meta(alvo, "vor_brasa_ate")) and int(meta(alvo, "vor_brasa_dono", 0)) == m.get_instance_id()


# a chama em cima de quem está com Brasa: desenho curto que se repete, some logo depois da explosão
static func _piscar_brasa(g, m) -> void:
	for t in g.enemies(m):
		if com_brasa(g, m, t) and g.gtime >= float(meta(t, "vor_pisca")):
			t.set_meta("vor_pisca", g.gtime + 0.45)
			g.fx.skill_acerto("vorana/brasa", m, t)


# ---- E: Aro de Fogo
static func e_aro(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 9.0)
	m.lock = 0.42
	m.lmv = S.get("velocidade_atirando", 0.6)
	g.set_sp(m, ["e"], 0.5)
	g.add_area({"o": m, "src": "e", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 82.0), "delay": S.get("atraso", 0.2),
		"col": COL, "efx": "vorana/e", "cb": _aro_bate})


static func _aro_bate(g, a: Dictionary) -> void:
	var m = a["o"]
	var S: Dictionary = g.sk(m, "e")
	var pegou := false
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			pegou = true
			g.dmg(t, float(S.get("dano", 90.0)), m, {"src": "e", "slow": float(S.get("lentidao", 1.2)),
				"kb": float(S.get("empurrao", 160.0)), "ka": atan2(t.y - a["y"], t.x - a["x"]), "snd": ""})
			g.fx.skill_acerto("vorana/e", m, t)
	if pegou:
		m.escudo = maxf(m.escudo, float(S.get("escudo", 110.0)))
		m.escudo_t = maxf(m.escudo_t, float(S.get("escudo_duracao", 2.0)))


# ---- R: Pião de Fogo
static func r_piao(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	var entrada: float = S.get("atraso", 0.33)
	m.lock = entrada + 0.17
	m.lmv = 0.5
	m.set_meta("vor_fim", g.gtime + m.lock + float(S.get("duracao", 6.0)))
	m.set_meta("vor_ini", -1.0)
	g.set_sp(m, ["ult_liga"], m.lock)
	g.add_area({"o": m, "src": "r", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio_impacto", 84.0), "delay": entrada,
		"dmg": S.get("dano_final", 120.0), "kb": S.get("empurrao", 260.0), "col": COL, "efx": "vorana/r"})
	g.sfx.play_voice("vorana", "ult")


# cada passo da simulação enquanto a ult está ligada e ela está livre
static func _girar(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	var resta: float = float(meta(m, "vor_fim")) - g.gtime
	var vel := Vector2(m.vx, m.vy).length()
	m.buff_vel_t = maxf(m.buff_vel_t, 0.2)
	# correr recarrega o dash
	if m.cd["s"] > 0.0:
		m.cd["s"] = maxf(0.0, float(m.cd["s"]) - vel * g.DT / maxf(1.0, float(S.get("recarga_por_px", 60.0))))
	# o clipe de giro volta sozinho depois de um dash ou de outra skill
	if m.seq.is_empty() or str(m.seq[0]) != "giro" or m.seq_left <= 0.0:
		g.set_sp(m, ["giro"], resta + 0.05)
		m.set_meta("vor_ini", g.gtime)
		m.set_meta("vor_mao", 0)
	if m.cd["b"] > 0.0:
		return
	var n := int(meta(m, "vor_mao", 0))
	m.set_meta("vor_mao", n + 1)
	m.cd["b"] = float(S.get("tick", 0.066)) * (1.0 if vel > 40.0 else 2.0)
	# mão da frente e mão de trás se alternam: o tiro sai de onde o dedo está nesta volta
	var ang: float = m.f + TAU * fposmod((g.gtime - float(meta(m, "vor_ini"))) / VOLTA_S, 1.0) + (PI if n % 2 == 1 else 0.0)
	g.shoot(m, S, ang, {"col": COL, "vorana": true}, "r")
	if n % 3 == 0:
		g.fx.skill("vorana/r_tiro", m, {"angulo": ang})
	if n % 9 == 0:
		g.fx.skill("vorana/r_giro", m)


# ---- SHIFT: Risca-Fósforo
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	m.dash = S.get("duracao", 0.2)
	m.steer = true
	var sp: float = S.get("velocidade", 640.0)
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	var ini := Vector2(m.x, m.y)
	var fim: Vector2 = ini + Vector2(m.dvx, m.dvy) * float(m.dash)
	if m.dash_preciso:
		fim = Vector2(m.dash_destino_x, m.dash_destino_y)
	g.fx.skill("vorana/shift", m, {"angulo": a})
	# três poças de fogo no trecho percorrido, acendendo na ordem em que ela passa
	var i := 0
	for p in g.pontos_rastro_dash(ini, fim, float(S.get("raio_rastro", 30.0))):
		g.add_area({"o": m, "src": "s", "k": "c", "x": p.x, "y": p.y, "r": p.z, "delay": 0.06 + 0.06 * i,
			"dur": S.get("duracao_rastro", 1.6), "tick": S.get("tick", 0.4), "dmg": S.get("dano", 24.0),
			"col": COL, "efx": "vorana/trilha"})
		i += 1
