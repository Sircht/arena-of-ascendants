extends RefCounted
# O bot que joga de Sirius (herois/skills_sirius.gd). Fica atrás, atira na frente de quem corre, carrega a Lança mais
# quanto mais longe está o alvo, vira Raijin com folga de energia e guarda o bastante para a ult. O erro de mira, a
# previsão e a vontade de usar skill são os da dificuldade, os mesmos de todo bot.

const BOT := preload("res://nucleo/bot.gd")


static func _pronta(m, k: String) -> bool:
	return float(m.cd.get(k, 0.0)) <= 0.0


## Quantos inimigos vistos estão perto da reta que sai do bot na direção `dir`.
static func _na_reta(g, m, dir: Vector2, alcance: float, meia: float) -> int:
	var n := 0
	for o in g.enemies(m):
		if g.seen_by(m.team, o) and g.distancia_segmento(o.x, o.y, m.x, m.y, m.x + dir.x * alcance, m.y + dir.y * alcance) < meia + g.corpo(o):
			n += 1
	return n


static func _em_volta(g, m, p: Vector2, raio: float) -> int:
	return g.enemies(m).filter(func(o): return g.seen_by(m.team, o) and Vector2(o.x, o.y).distance_to(p) < raio).size()


static func skills(g, m, f, d: float, u: Vector2, r: float, ult: bool, erro: Vector2, previsao: float) -> void:
	var S = g.SK["sirius"]
	var linha: bool = m.ai_tiro_ok
	var parado: bool = f.stun > 0.0 or f.root > 0.0 or f.frz > 0.0
	if S.na_ult(m):
		BOT._mirar(m, f, 0.1, previsao, erro)
		if d > float(g.sk(m, "r").get("alcance", 624.0)) * 1.1 or not g.seen_by(m.team, f):
			m.pr = true   # ninguém para acertar: solta o feixe e guarda energia
		return
	if S.lobo(m):
		_raijin(g, m, f, d, u, r, ult, linha, parado, erro, previsao)
	else:
		_humano(g, m, f, d, r, ult, linha, parado, erro, previsao)


static func _humano(g, m, f, d: float, r: float, ult: bool, linha: bool, parado: bool, erro: Vector2, previsao: float) -> void:
	var S = g.SK["sirius"]
	var q: Dictionary = g.sk(m, "q")
	if S.carregando(m):
		var alcance: float = S.mira_da_lanca(g, m, q)["alcance"]
		BOT._mirar(m, f, d / float(q.get("velocidade", 1100.0)), previsao, erro)
		var c: float = S.carga(g, m)
		if (d < alcance * 0.92 and linha and (c >= float(m.get_meta("bot_carga", 0.6)) or parado or d < 110.0)) or m.ch > 2.6:
			S.tecla(m, "qs")
		return
	# Raijin: com folga, ou com a ult na mão e o bastante para gastar o feixe
	var virar_com := 58.0 if ult else 68.0
	if m.sirius_energia >= virar_com and _pronta(m, "f") and d < 420.0 and d > 90.0 and linha and r < 0.35:
		m.pf = true
		return
	var e: Dictionary = g.sk(m, "e")
	if _pronta(m, "e") and d < float(e.get("alcance", 408.0)) * 0.95:
		var juntos := _em_volta(g, m, Vector2(f.x, f.y), float(e.get("raio", 72.0)))
		var previsivel: bool = parado or Vector2(f.vx, f.vy).length() < 60.0 or f.lock > 0.3
		if (previsivel and r < 0.8) or (juntos >= 2 and r < 0.5) or r < 0.06:
			m.pe = true
			BOT._mirar(m, f, float(e.get("atraso", 0.7)), previsao, erro)
			return
	if _pronta(m, "q") and linha and d < float(q.get("alcance_carregado", 480.0)) * 0.9 and d > 80.0 and r < 0.4:
		m.pq = true
		m.set_meta("bot_carga", clampf(d / float(q.get("alcance_carregado", 480.0)) + 0.15 + randf() * 0.2, 0.3, 1.0))


static func _raijin(g, m, f, d: float, u: Vector2, r: float, ult: bool, linha: bool, parado: bool, erro: Vector2, previsao: float) -> void:
	var S = g.SK["sirius"]
	var rr: Dictionary = g.sk(m, "r")
	var energia: float = m.sirius_energia
	if ult and energia >= float(rr.get("energia_minima", 30.0)) + 6.0 and linha and d > 70.0 and d < float(rr.get("alcance", 624.0)) * 0.75:
		var pega := _na_reta(g, m, u, float(rr.get("alcance", 624.0)), 30.0)
		if pega >= 2 or parado or f.hp < f.maxhp * 0.55 or r < 0.08:
			m.pr = true
			BOT._mirar(m, f, 0.4, previsao, erro)
			return
	var guarda := 34.0 if ult else 0.0   # não gasta o que falta para a ult
	var q: Dictionary = g.sk(m, "q")
	var o = S.orbe(g, m)
	if o != null:
		if _em_volta(g, m, Vector2(o["x"], o["y"]), float(q.get("raio_area", 72.0)) * 0.8) > 0:
			m.pq = true   # detona do lado de quem desviou
		return
	if _pronta(m, "q") and energia - S.custo(g, m, "q") >= guarda and linha and d < float(q.get("alcance", 480.0)) * 0.9 and r < 0.45:
		m.pq = true
		BOT._mirar(m, f, d / float(q.get("velocidade", 384.0)), previsao, erro)
		return
	var e: Dictionary = g.sk(m, "e")
	if _pronta(m, "e") and energia - S.custo(g, m, "e") >= guarda and linha and d < float(e.get("alcance", 384.0)) * 0.85 and r < 0.4:
		m.pe = true
		BOT._mirar(m, f, d / float(e.get("velocidade", 520.0)), previsao, erro)
		return
	if d < 80.0 and _pronta(m, "s") and energia - S.custo(g, m, "s") >= guarda and r < 0.4:
		BOT._dash_para(m, -u)   # colaram nele: salta para longe e o rastro pega quem veio
	elif energia < 9.0 and _pronta(m, "f") and energia > 0.0 and d < 130.0:
		m.pf = true   # quase sem energia e com alguém perto: volta antes de acabar
