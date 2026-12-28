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
# R  Pião de Fogo: dash até o mouse girando, com uma rajada de fogo em volta do corpo. Pode apertar R de novo
#    até completar "dashes" dashes dentro de "duracao" s. O último fecha com uma explosão.
# SHIFT Risca-Fósforo: dash até o mouse que deixa uma trilha queimando.
#
# Visual e som de cada skill: data/efeitos_skill/vorana.json. Aqui só o instante em que entram.
# Estado da ult em m.chg_t, que o HUD e o bot leem: vult (segundos que restam da janela), vult_n (dashes que faltam).
# Em "meta", só no anfitrião: vor_mao (tiro par ou ímpar), vor_brasa_ate, vor_brasa_dono e vor_pisca (no alvo).

const BOT := preload("res://nucleo/bot.gd")
const COL := Color(1.0, 0.48, 0.12)


static func meta(o, k: String, def = 0.0):
	return o.get_meta(k) if o.has_meta(k) else def


static func na_ult(m) -> bool:
	return m.hp > 0.0 and float(m.chg_t.get("vult", 0.0)) > 0.0 and float(m.chg_t.get("vult_n", 0.0)) > 0.0


static func act(g, m) -> void:
	_piscar_brasa(g, m)
	if na_ult(m):
		m.buff_vel_t = maxf(m.buff_vel_t, 0.2)
	if m.pr and na_ult(m) and m.root <= 0.0:
		m.cd["r"] = float(m.cd.get("r", 0.0)) + 0.1   # a recarga subir avisa a fila de comandos que este R já saiu
		_dash_piao(g, m)
	elif m.pr and not na_ult(m) and g.ult_ready(m) and m.root <= 0.0:
		r_piao(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_engatilhado(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_aro(g, m)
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
	m.chg_t["vult_n"] = float(S.get("dashes", 3.0))
	m.chg_t["vult"] = float(S.get("duracao", 5.0))
	g.sfx.play_voice("vorana", "ult")
	_dash_piao(g, m)


static func _dash_piao(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	m.chg_t["vult_n"] = float(m.chg_t["vult_n"]) - 1.0
	var ultimo: bool = float(m.chg_t["vult_n"]) <= 0.0
	var dura: float = S.get("tempo_dash", 0.26)
	var destino: Vector2 = g.medir_destino_dash(m, float(S.get("alcance", 185.0)))
	m.dash = dura
	m.steer = false
	m.dash_preciso = g._dash_preciso(m)
	m.dash_destino_x = destino.x
	m.dash_destino_y = destino.y
	m.dvx = (destino.x - m.x) / dura
	m.dvy = (destino.y - m.y) / dura
	m.lock = 0.0
	m.armor = maxf(m.armor, dura)   # girando não é empurrada nem atordoada
	g.set_sp(m, ["giro"], dura + 0.14)
	g.fx.skill("vorana/r", m)
	# a rajada acompanha o corpo: cada batida mede quem está em volta de onde ela está naquele instante
	var batidas := int(S.get("batidas", 3))
	for i in batidas:
		g.add_area({"o": m, "src": "r", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 130.0),
			"delay": 0.03 + dura * i / maxf(1.0, batidas - 1.0), "col": COL, "cb": _rajada})
	if ultimo:
		m.chg_t["vult"] = 0.0
		g.add_area({"o": m, "src": "r", "k": "c", "x": destino.x, "y": destino.y, "r": S.get("raio_impacto", 96.0),
			"delay": dura + 0.08, "dmg": S.get("dano_final", 120.0), "kb": S.get("empurrao", 260.0), "col": COL, "efx": "vorana/r_fim"})


static func _rajada(g, a: Dictionary) -> void:
	var m = a["o"]
	var S: Dictionary = g.sk(m, "r")
	a["x"] = m.x
	a["y"] = m.y
	g.fx.skill("vorana/r_rajada", m)
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)) and BOT.linha_tiro(g, Vector2(m.x, m.y), Vector2(t.x, t.y)):
			g.dmg(t, float(S.get("dano", 30.0)), m, {"src": "r", "ka": atan2(t.y - m.y, t.x - m.x), "snd": ""})
			g.fx.skill_acerto("vorana/r_rajada", m, t)


# o relógio da janela anda em todo passo, também no meio do dash
static func passo(g, m) -> void:
	if float(m.chg_t.get("vult", 0.0)) <= 0.0:
		return
	m.chg_t["vult"] = maxf(0.0, float(m.chg_t["vult"]) - g.DT) if m.hp > 0.0 else 0.0
	if m.chg_t["vult"] <= 0.0:
		m.chg_t["vult_n"] = 0.0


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
	# três áreas no trecho percorrido, acendendo na ordem em que ela passa; o desenho é uma faixa só (arena3d/chao_vivo_3d.gd)
	var nome := "%d|%.2f" % [m.get_instance_id(), g.gtime]
	var i := 0
	for p in g.pontos_rastro_dash(ini, fim, float(S.get("raio_rastro", 30.0))):
		g.add_area({"o": m, "src": "s", "k": "c", "x": p.x, "y": p.y, "r": p.z, "delay": 0.06 + 0.06 * i,
			"dur": S.get("duracao_rastro", 1.6), "tick": S.get("tick", 0.4), "dmg": S.get("dano", 24.0),
			"col": COL, "efx": "vorana/trilha", "trilha": nome, "ordem": i})
		i += 1
