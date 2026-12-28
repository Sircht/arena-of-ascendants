extends RefCounted
# TEKTON, o Arquiteto Astral. Mago de controle: ergue obeliscos e fecha o espaço entre eles.
# Os números vêm de data/balance.json -> "tekton".
#
# Passiva Geometria Viva: até "limite" obeliscos, ligados por linhas de luz quando estão perto um do outro. Cruzar uma
#    linha deixa lento. Longe demais do Tekton, o obelisco volta para ele. O novo dá lugar ao mais antigo.
#    Só ataque básico quebra obelisco, em "golpes" golpes, no máximo um a cada "intervalo_golpe" s.
# M1 Prisma: tiro que, ao tocar um obelisco dele, dobra e vai mais forte no inimigo mais perto dali.
# Q  Erguer Obelisco: cai do céu, fere e empurra. Três cargas acumuláveis, recarga por carga (data/balance.json).
# E  Fechar a Linha: as linhas acendem; quem cruza leva dano e fica preso. Com um obelisco só, a linha vai até o Tekton.
# R  Pirâmide Celeste: três obeliscos viram uma prisão. Tocar na parede atordoa, dentro dói e atrasa, no fim desaba.
#    Quebrar um obelisco abre as duas paredes dele e cancela o desabamento.
# SHIFT Trânsito Astral: viaja até um obelisco, que se quebra. Sem nenhum ao alcance, desliza.
#
# Visual e som: data/efeitos_skill/tekton.json. Obeliscos, linhas, tiro e pirâmide: arena3d/tekton_obeliscos_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem (nucleo/lutador.gd), horas em g.gtime:
#   tekton_obes   lista de [x, y, hora em que toca o chão, golpes que levou]. A hora também é o nome do obelisco.
#   tekton_linha  [acende, apaga] do E, ou []
#   tekton_pir    [x0, y0, x1, y1, x2, y2, sobe, acaba, cantos quebrados (um bit cada)], ou []
# Em "meta", só no anfitrião: tk_mao, tk_golpe (hora do último golpe em cada obelisco), tk_presos, tk_cantos, tk_tick,
# tk_parede, tk_lentos, tk_via. Em qualquer lutador, tk_ant: onde estava no passo anterior, para a parede não ser pulada.

const COL := Color(0.45, 0.72, 1.0)
const PULO_PX := 60.0        # andou mais que isso num passo = teleporte: a parede não segura
const GROSSURA := 15.0       # do meio da parede ao centro do corpo


static func meta(o, k: String, def = null):
	return o.get_meta(k) if o.has_meta(k) else def


static func _p(g) -> Dictionary:
	return g.BAL["tekton"]


## Obeliscos que já tocaram o chão.
static func de_pe(g, m) -> Array:
	return m.tekton_obes.filter(func(o): return o[2] <= g.gtime)


## Pirâmide de pé ou subindo.
static func na_ult(g, m) -> bool:
	return not m.tekton_pir.is_empty() and g.gtime < float(m.tekton_pir[7])


## Linhas entre obeliscos: lista de [Vector2, Vector2].
static func linhas(g, m) -> Array:
	var out := []
	var liga := float(_p(g).get("liga", 240.0))
	var l := de_pe(g, m)
	for i in l.size():
		for j in range(i + 1, l.size()):
			var a := Vector2(l[i][0], l[i][1])
			var b := Vector2(l[j][0], l[j][1])
			if a.distance_to(b) <= liga:
				out.append([a, b])
	return out


## Linhas que o E acende: as que existem ou, sem nenhuma, a do obelisco mais perto até o Tekton.
static func linhas_do_e(g, m) -> Array:
	var out := linhas(g, m)
	if not out.is_empty():
		return out
	var eu := Vector2(m.x, m.y)
	var perto := float(_p(g).get("liga", 240.0))
	for o in de_pe(g, m):
		var p := Vector2(o[0], o[1])
		if p.distance_to(eu) <= perto:
			perto = p.distance_to(eu)
			out = [[p, eu]]
	return out


## Obelisco para onde o Shift iria agora: o mais perto do mouse, dentro do alcance. [] = nenhum.
static func obelisco_do_shift(g, m) -> Array:
	var melhor := []
	var falta := INF
	for o in de_pe(g, m):
		if Vector2(o[0] - m.x, o[1] - m.y).length() > float(g.sk(m, "s").get("alcance", 336.0)):
			continue
		var d := Vector2(o[0] - m.ax, o[1] - m.ay).length()
		if d < falta:
			falta = d
			melhor = o
	return melhor


static func zerar(m) -> void:
	for k in ["tekton_obes", "tekton_linha", "tekton_pir"]:
		if not m.get(k).is_empty():
			m.set(k, [])
	for k in ["tk_golpe", "tk_lentos", "tk_via"]:
		m.set_meta(k, {})
	for k in ["tk_presos", "tk_cantos", "tk_parede"]:
		m.set_meta(k, [])


static func caido(_g, m) -> void:
	if not m.tekton_obes.is_empty() or not m.tekton_pir.is_empty():
		zerar(m)


## Ponto do chão onde um obelisco cabe: fora de pedra e parede do mapa, vindo na direção do Tekton.
static func _livre(g, m, p: Vector2) -> Vector2:
	p = g.clamp_point(p)
	var eu := Vector2(m.x, m.y)
	for i in 24:
		if not g.corpo_apertado(p.x, p.y):
			break
		p = p.move_toward(eu, 12.0)
	return p


static func _por(g, m, p: Vector2, cai_em: float, golpes := 0) -> Array:
	var hora: float = g.gtime + cai_em
	while m.tekton_obes.any(func(o): return absf(o[2] - hora) < 0.0005):
		hora += 0.001
	var o := [p.x, p.y, hora, golpes]
	m.tekton_obes = m.tekton_obes + [o]
	return o


static func _tirar(m, o: Array) -> void:
	m.tekton_obes = m.tekton_obes.filter(func(x): return x[2] != o[2])


## Devolve parte da recarga de uma carga do Q (obelisco quebrado ou que voltou).
static func _devolver(g, m) -> void:
	var cheio := float(g.sk(m, "q").get("recarga", 7.0))
	var parte := cheio * float(_p(g).get("devolve", 0.5))
	if int(m.chg.get("q", g.max_charges(m, "q"))) >= g.max_charges(m, "q"):
		return
	var soma: float = float(m.chg_t.get("q", 0.0)) + parte
	if int(m.chg["q"]) <= 0:
		m.cd["q"] = maxf(0.0, float(m.cd["q"]) - parte)
	if soma >= cheio:
		soma -= cheio
		m.chg["q"] = int(m.chg["q"]) + 1
		if int(m.chg["q"]) == 1:
			m.cd["q"] = 0.0
	m.chg_t["q"] = soma


# ---------------------------------------------------------------- comandos
static func act(g, m) -> void:
	if m.pr and g.ult_ready(m) and m.root <= 0.0:
		r_piramide(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_erguer(g, m)
	elif m.pe and m.cd["e"] <= 0.0 and not linhas_do_e(g, m).is_empty():
		e_fechar(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---- todo passo da simulação, mesmo com ele atordoado
static func passo(g, m) -> void:
	if m.hp <= 0.0:
		return
	_passo_via(g, m)
	_passo_volta(g, m)
	_passo_linhas(g, m)
	_passo_piramide(g, m)


# ---- M1: Prisma
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var n := int(meta(m, "tk_mao", 0))
	m.set_meta("tk_mao", n + 1)
	m.cd["b"] = S.get("recarga", 0.7)
	m.lock = S.get("trava_movimento_s", 0.2)
	m.lmv = S.get("velocidade_atirando", 0.6)
	g.set_sp(m, ["prisma2" if n % 2 == 1 else "prisma1"], maxf(0.4, float(m.cd["b"]) * 0.8))
	g.shoot(m, S, m.f, {"col": COL, "tekton": true}, "b")
	g.fx.skill("tekton/prisma", m)


## O tiro passou por um obelisco dele? Dobra para o inimigo mais perto dali (main.gd step_proj).
## Na ult, ricocheteia por todos os pilares uma vez e só depois vai ao jogador, bônus com teto.
static func dobrar(g, p: Dictionary, ox: float, oy: float) -> void:
	var m = p["o"]
	var S: Dictionary = g.sk(m, "b")
	var ult: bool = na_ult(g, m)
	if bool(p.get("tk_dobrou", false)) and not ult:
		return
	var visitados: Array = p.get("tk_pilares", [])
	for o in de_pe(g, m):
		if o[2] in visitados:
			continue
		if g.distancia_segmento(o[0], o[1], ox, oy, p["x"], p["y"]) > float(p["r"]) + float(_p(g).get("raio_obelisco", 14.0)):
			continue
		var v := Vector2(p["vx"], p["vy"]).length()
		if ult:
			visitados.append(o[2])
			p["tk_pilares"] = visitados
			var restantes := de_pe(g, m).filter(func(x): return not x[2] in visitados)
			var bonus: float = minf(float(S.get("bonus_pilar", 0.15)), maxf(0.0, float(S.get("teto_bonus_pilar", 0.45)) - float(p.get("tk_bonus", 0.0))))
			p["tk_bonus"] = float(p.get("tk_bonus", 0.0)) + bonus
			p["dmg"] = float(p["dmg"]) * (1.0 + bonus)
			p["x"] = o[0]
			p["y"] = o[1]
			p["dist"] = 0.0
			p["rng"] = 520.0
			var rumo := Vector2.ZERO
			if not restantes.is_empty():
				rumo = Vector2(restantes[0][0] - o[0], restantes[0][1] - o[1])
			else:
				var alvo = null
				var perto := INF
				for t in g.enemies(m):
					var d := Vector2(t.x - o[0], t.y - o[1]).length()
					if d < perto and not p["hit"].has(t) and g.seen_by(m.team, t):
						perto = d
						alvo = t
				if alvo == null:
					continue
				rumo = Vector2(alvo.x - o[0], alvo.y - o[1])
				p["homing"] = maxf(float(p["homing"]), deg_to_rad(float(S.get("curva_dobra", 160.0))))
				p["tk_dobrou"] = true
			rumo = rumo.normalized() if rumo.length() > 1.0 else Vector2.from_angle(m.f)
			p["vx"] = rumo.x * v
			p["vy"] = rumo.y * v
			g.fx.skill("tekton/dobra", m, {"x": o[0], "y": o[1], "angulo": rumo.angle()})
			return
		var alvo = null
		var perto := float(S.get("alcance_dobra", 192.0))
		for t in g.enemies(m):
			var d := Vector2(t.x - o[0], t.y - o[1]).length()
			if d < perto and not p["hit"].has(t) and g.seen_by(m.team, t):
				perto = d
				alvo = t
		if alvo == null:
			continue
		var rumo := Vector2(alvo.x - o[0], alvo.y - o[1])
		rumo = rumo.normalized() if rumo.length() > 1.0 else Vector2.from_angle(m.f)
		p["tk_dobrou"] = true
		p["x"] = o[0]
		p["y"] = o[1]
		p["vx"] = rumo.x * v
		p["vy"] = rumo.y * v
		p["dist"] = 0.0
		p["rng"] = float(S.get("alcance_dobra", 192.0)) + 30.0
		p["homing"] = maxf(float(p["homing"]), deg_to_rad(float(S.get("curva_dobra", 160.0))))
		p["dmg"] = float(p["dmg"]) * (1.0 + float(S.get("bonus_dobra", 0.4)))
		p["tk_mult"] = 1.0 + float(S.get("bonus_dobra", 0.4))
		g.fx.skill("tekton/dobra", m, {"x": o[0], "y": o[1], "angulo": rumo.angle()})
		return


# ---- Q: Erguer Obelisco
static func q_erguer(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var p := _livre(g, m, g.cur(m, float(S.get("alcance", 264.0))))
	m.cd["q"] = S.get("recarga", 7.0)
	m.lock = 0.24
	m.lmv = 0.5
	g.set_sp(m, ["q"], 0.6)
	var cai := float(S.get("atraso", 0.6))
	var o := _por(g, m, p, cai)
	g.add_area({"o": m, "src": "q", "k": "c", "x": p.x, "y": p.y, "r": S.get("raio", 48.0), "delay": cai, "col": COL,
		"dmg": S.get("dano", 90.0), "kb": S.get("empurrao", 300.0), "efx": "tekton/q", "cb": _caiu.bind(o)})


static func _caiu(g, a: Dictionary, o: Array) -> void:
	var m = a["o"]
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			var d := Vector2(t.x - a["x"], t.y - a["y"])
			var ka: float = d.angle() if d.length() > 4.0 else atan2(t.y - m.y, t.x - m.x)
			g.dmg(t, float(a["dmg"]), m, {"src": "q", "kb": a["kb"], "ka": ka, "snd": ""})
			g.fx.skill_acerto("tekton/q", m, t)
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = float(w["hp"]) - float(a["dmg"])
	if na_ult(g, m) and not o[2] in meta(m, "tk_cantos", []):   # os três estão na pirâmide: este volta para ele
		_voltar(g, m, o)
		return
	while m.tekton_obes.size() > int(_p(g).get("limite", 3)):
		var velho: Array = m.tekton_obes[0]
		_tirar(m, velho)
		g.fx.skill("tekton/some", m, {"x": velho[0], "y": velho[1]})


# ---- obelisco longe demais volta para ele
static func _passo_volta(g, m) -> void:
	if m.tekton_obes.is_empty() or na_ult(g, m):
		return
	for o in de_pe(g, m):
		if Vector2(o[0] - m.x, o[1] - m.y).length() > float(_p(g).get("volta", 336.0)):
			_voltar(g, m, o)


static func _voltar(g, m, o: Array) -> void:
	_tirar(m, o)
	_devolver(g, m)
	g.fx.skill("tekton/some", m, {"x": o[0], "y": o[1]})


# ---- golpes nos obeliscos: só ataque básico
static func _levar(g, m, o: Array) -> void:
	var P := _p(g)
	var ultimo: Dictionary = meta(m, "tk_golpe", {})
	if g.gtime < float(o[2]) + float(P.get("protegido", 1.0)) or g.gtime < float(ultimo.get(o[2], -9.0)) + float(P.get("intervalo_golpe", 0.4)) - 0.001:
		return
	ultimo[o[2]] = g.gtime
	m.set_meta("tk_golpe", ultimo)
	var canto: int = meta(m, "tk_cantos", []).find(o[2]) if na_ult(g, m) else -1
	var aguenta := int(P.get("golpes_ult", 8.0) if canto >= 0 else P.get("golpes", 5.0))
	var golpes := int(o[3]) + 1
	if golpes < aguenta:
		m.tekton_obes = m.tekton_obes.map(func(x): return [x[0], x[1], x[2], golpes] if x[2] == o[2] else x)
		g.fx.skill("tekton/lasca", m, {"x": o[0], "y": o[1]})
		return
	_tirar(m, o)
	ultimo.erase(o[2])
	_devolver(g, m)
	g.fx.skill("tekton/quebra", m, {"x": o[0], "y": o[1]})
	if canto >= 0:
		var q: Array = m.tekton_pir.duplicate()
		q[8] = int(q[8]) | (1 << canto)
		m.tekton_pir = q


## Básico em área de `a["o"]` (main.gd step_areas; Vesper e Aion chamam direto, porque o corte deles não é área).
static func golpe_na_area(g, a: Dictionary) -> void:
	if a["o"] == null or str(a.get("src", "")) != "b":
		return
	for m in g.P:
		if m.tekton_obes.is_empty() or m.team == a["o"].team or not m.no_plano(a["o"]):
			continue
		for o in de_pe(g, m):
			if g.in_shape(a, o[0], o[1], float(_p(g).get("raio_obelisco", 14.0))):
				_levar(g, m, o)


## Tiro básico inimigo que passa por um obelisco: conta o golpe e segue. Obelisco não é escudo (main.gd step_proj).
static func tiro_no_obelisco(g, p: Dictionary, ox: float, oy: float) -> void:
	if str(p["src"]) != "b":
		return
	for m in g.P:
		if m.tekton_obes.is_empty() or m.team == p["o"].team or not m.no_plano(p["o"]):
			continue
		for o in de_pe(g, m):
			var nome := "obe%.3f" % float(o[2])
			if not p["hit"].has(nome) and g.distancia_segmento(o[0], o[1], ox, oy, p["x"], p["y"]) < float(p["r"]) + float(_p(g).get("raio_obelisco", 14.0)):
				p["hit"].append(nome)
				_levar(g, m, o)


# ---- E: Fechar a Linha
static func e_fechar(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 10.0)
	m.lock = 0.3
	m.lmv = 0.5
	g.set_sp(m, ["e"], 0.7)
	var acende: float = g.gtime + float(S.get("atraso", 0.3))
	m.tekton_linha = [acende, acende + float(S.get("duracao", 2.0))]
	m.set_meta("tk_presos", [])
	m.set_meta("tk_tick_e", {})
	g.fx.skill("tekton/e", m, {"impacto": S.get("atraso", 0.3)})


static func _passo_linhas(g, m) -> void:
	if not m.tekton_linha.is_empty() and g.gtime >= float(m.tekton_linha[1]):
		m.tekton_linha = []
	if m.tekton_obes.is_empty():
		return
	var acesa: bool = not m.tekton_linha.is_empty() and g.gtime >= float(m.tekton_linha[0])
	var ls := linhas_do_e(g, m) if acesa else linhas(g, m)
	if ls.is_empty():
		return
	var S: Dictionary = g.sk(m, "e")
	var P := _p(g)
	var presos: Array = meta(m, "tk_presos", [])
	var lentos: Dictionary = meta(m, "tk_lentos", {})
	for t in g.enemies(m):
		for l in ls:
			var d: float = g.distancia_segmento(t.x, t.y, l[0].x, l[0].y, l[1].x, l[1].y)
			if acesa:
				if d > float(S.get("raio", 10.0)) + g.corpo(t):
					continue
				var ticks: Dictionary = meta(m, "tk_tick_e", {})
				if g.gtime >= float(ticks.get(t, -9.0)) + float(S.get("intervalo_tick", 0.25)) - 0.001:
					ticks[t] = g.gtime
					m.set_meta("tk_tick_e", ticks)
					g.dmg(t, float(S.get("dano_tick", 10.0)), m, {"src": "e", "dot": true, "snd": ""})
					g.fx.skill_acerto("tekton/e", m, t)
				if not t in presos:
					presos.append(t)
					if t.hp > 0.0:
						g.cc(t, "root", float(S.get("prende", 0.8)), m)
				break
			if d < 12.0 and g.gtime >= float(lentos.get(t, 0.0)):
				lentos[t] = g.gtime + 0.5   # parado em cima da linha, renova duas vezes por segundo
				g.lentidao(t, float(P.get("linha_lentidao_s", 1.0)), m, float(P.get("linha_lentidao", 0.2)))
				break
	m.set_meta("tk_presos", presos)
	m.set_meta("tk_lentos", lentos)


# ---- SHIFT: Trânsito Astral
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var o := obelisco_do_shift(g, m)
	var eu := Vector2(m.x, m.y)
	if o.is_empty():
		var alvo: Vector2 = g.medir_destino_dash_ate(m, eu + Vector2.from_angle(a) * float(S.get("distancia", 72.0)))
		_correr(m, alvo, float(S.get("duracao", 0.16)))
		g.set_sp(m, ["transito"], 0.3)
		g.fx.skill("tekton/desliza", m, {"angulo": a})
		return
	var destino := Vector2(o[0], o[1])
	_correr(m, destino, float(S.get("viagem", 0.2)))
	if eu.distance_to(destino) > 1.0:
		m.f = (destino - eu).angle()
	g.set_sp(m, ["transito"], m.dash + 0.3)
	m.set_meta("tk_via", {"de": eu, "ate": destino, "ini": g.gtime, "dur": m.dash, "o": o})
	g.fx.skill("tekton/shift", m, {"angulo": m.f, "saida": m.dash})


static func _correr(m, destino: Vector2, dura: float) -> void:
	m.dash = dura
	m.steer = false
	m.dash_destino_x = destino.x
	m.dash_destino_y = destino.y
	m.dvx = (destino.x - m.x) / dura
	m.dvy = (destino.y - m.y) / dura


# vira luz: segue a linha reta até o obelisco, por cima de qualquer coisa. Atordoado no caminho, para ali.
static func _passo_via(g, m) -> void:
	var c: Dictionary = meta(m, "tk_via", {})
	if c.is_empty():
		return
	if m.stun > 0.0 or m.root > 0.0:
		m.set_meta("tk_via", {})
		m.dash = 0.0
		_soltar_de_parede(g, m, c["de"])
		return
	var k := clampf((g.gtime - float(c["ini"])) / maxf(0.01, float(c["dur"])), 0.0, 1.0)
	var p: Vector2 = c["de"].lerp(c["ate"], k)
	m.x = p.x
	m.y = p.y
	if k < 1.0:
		return
	m.set_meta("tk_via", {})
	m.dash = 0.0
	m.dvx = 0.0
	m.dvy = 0.0
	if m.tekton_obes.any(func(x): return x[2] == c["o"][2]):
		var canto: int = meta(m, "tk_cantos", []).find(c["o"][2]) if na_ult(g, m) else -1
		_tirar(m, c["o"])
		if canto >= 0:
			var q: Array = m.tekton_pir.duplicate()
			q[8] = int(q[8]) | (1 << canto)
			m.tekton_pir = q
	g.fx.skill("tekton/chega", m, {"x": p.x, "y": p.y})


static func _soltar_de_parede(g, m, volta: Vector2) -> void:
	for i in 40:
		if not g.corpo_apertado(m.x, m.y):
			return
		var p := Vector2(m.x, m.y).move_toward(volta, 10.0)
		m.x = p.x
		m.y = p.y


# ---- R: Pirâmide Celeste
## Os três cantos da pirâmide se ela saísse agora: lista de [Vector2, obelisco que já está ali ou []].
## Obeliscos já ligados viram os cantos onde estão. Os que faltam, ou estão longe, caem em volta do mouse.
static func cantos(g, m) -> Array:
	var S: Dictionary = g.sk(m, "r")
	var P := _p(g)
	var liga := float(P.get("liga", 240.0))
	var prontos := de_pe(g, m)
	var c: Vector2 = g.cur(m, float(S.get("alcance", 264.0)))
	var out := []
	var juntos: bool = prontos.size() == 3
	for i in prontos.size():
		for j in range(i + 1, prontos.size()):
			if Vector2(prontos[i][0] - prontos[j][0], prontos[i][1] - prontos[j][1]).length() > liga:
				juntos = false
	var raio := float(S.get("raio", 108.0))
	for o in prontos:
		if juntos or Vector2(o[0], o[1]).distance_to(c) <= raio * 1.5:
			out.append([Vector2(o[0], o[1]), o])
	if out.size() == 3 and not juntos:   # perto do mouse, mas um deles longe dos outros: esse sai do lugar
		out.sort_custom(func(a, b): return a[0].distance_to(c) < b[0].distance_to(c))
		out.resize(2)
	# os que faltam abrem o triângulo em volta do mouse: 120 graus de um só, no meio do vão maior de dois
	var angs := out.map(func(q): return (q[0] - c).angle() if q[0].distance_to(c) > 4.0 else m.f + PI)
	var base: float = angs[0] if angs.size() == 1 else m.f + PI / 3.0
	if angs.size() == 2:
		var vao: float = fposmod(angs[1] - angs[0], TAU)
		base = angs[0] + vao / 2.0 + (0.0 if vao > PI else PI) - TAU * 2.0 / 3.0
	for i in range(out.size(), 3):
		out.append([_livre(g, m, c + Vector2.from_angle(base + TAU * i / 3.0) * raio), []])
	_alargar(g, m, out, float(S.get("largura_minima", 72.0)))
	return out


# em linha reta não há prisão: o do meio se afasta até ela ter a largura mínima
static func _alargar(g, m, out: Array, minimo: float) -> void:
	var meio := 0
	var maior := -1.0
	for i in 3:
		var lado: float = out[(i + 1) % 3][0].distance_to(out[(i + 2) % 3][0])
		if lado > maior:
			maior = lado
			meio = i
	var a: Vector2 = out[(meio + 1) % 3][0]
	var b: Vector2 = out[(meio + 2) % 3][0]
	if maior < minimo:   # os três quase no mesmo ponto: abre o lado também
		b = a + (Vector2.from_angle(m.f) if maior < 1.0 else (b - a).normalized()) * minimo
		out[(meio + 2) % 3] = [b, []]
	var normal := (b - a).normalized().orthogonal()
	var p: Vector2 = out[meio][0]
	var alto := (p - a).dot(normal)
	if absf(alto) >= minimo:
		return
	var lado := 1.0 if alto >= 0.0 else -1.0
	for s in [lado, -lado]:   # se de um lado há pedra, tenta o outro
		var q: Vector2 = p + normal * (s * minimo - alto)
		if not g.corpo_apertado(q.x, q.y) or s == -lado:
			out[meio] = [q, []]
			return


static func r_piramide(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	var cs := cantos(g, m)
	g.spend_ult(m)
	m.lock = 0.4
	m.lmv = 0.4
	g.set_sp(m, ["ult"], 1.2)
	var sobe := float(S.get("atraso", 0.6))
	var fica: Array = cs.filter(func(c): return not c[1].is_empty()).map(func(c): return c[1][2])
	var movidos: Array = m.tekton_obes.filter(func(o): return not o[2] in fica and o[2] <= g.gtime)
	m.tekton_obes = m.tekton_obes.filter(func(o): return o[2] in fica)   # o que ainda caía com o Q cede o lugar
	var ids := []
	var pir := []
	for c in cs:
		var o: Array = c[1]
		if o.is_empty():
			var golpes := 0
			if not movidos.is_empty():
				var velho: Array = movidos.pop_front()
				golpes = int(velho[3])   # os golpes que já levou contam
				g.fx.skill("tekton/some", m, {"x": velho[0], "y": velho[1]})
			o = _por(g, m, c[0], sobe, golpes)
			g.fx.skill("tekton/queda", m, {"x": o[0], "y": o[1], "impacto": sobe})
		ids.append(o[2])
		pir.append_array([o[0], o[1]])
	pir.append_array([g.gtime + sobe, g.gtime + sobe + float(S.get("duracao", 3.5)), 0])
	m.tekton_pir = pir
	m.set_meta("tk_cantos", ids)
	m.set_meta("tk_parede", [])
	m.set_meta("tk_tick", 0)
	var meio := centro(pir)
	g.fx.skill("tekton/r", m, {"x": meio.x, "y": meio.y, "impacto": sobe})
	g.sfx.play("ultcast")


static func canto(q: Array, i: int) -> Vector2:
	return Vector2(q[i * 2], q[i * 2 + 1])


static func centro(q: Array) -> Vector2:
	return (canto(q, 0) + canto(q, 1) + canto(q, 2)) / 3.0


## A parede entre o canto i e o seguinte ainda está de pé?
static func parede(q: Array, i: int) -> bool:
	return int(q[8]) & ((1 << i) | (1 << ((i + 1) % 3))) == 0


static func dentro(q: Array, p: Vector2) -> bool:
	return Geometry2D.point_is_inside_triangle(p, canto(q, 0), canto(q, 1), canto(q, 2))


static func _passo_piramide(g, m) -> void:
	var q: Array = m.tekton_pir
	if q.is_empty() or g.gtime < float(q[6]):
		return
	var S: Dictionary = g.sk(m, "r")
	var pegos: Array = g.enemies(m).filter(func(t): return dentro(q, Vector2(t.x, t.y)))
	var n := int(meta(m, "tk_tick", 0))
	var cada := float(S.get("intervalo", 0.5))
	if n < int(S.get("pulsos", 7)) and g.gtime >= float(q[6]) + n * cada:
		m.set_meta("tk_tick", n + 1)
		for t in pegos:
			g.lentidao(t, cada + 0.15, m, float(S.get("lentidao_forca", 0.3)))
			g.dmg(t, float(S.get("dano", 24.0)), m, {"src": "r", "dot": true, "snd": ""})
	if g.gtime < float(q[7]):
		return
	m.tekton_pir = []
	m.set_meta("tk_cantos", [])
	if int(q[8]) != 0:
		return   # quebraram um canto: não desaba
	var meio := centro(q)
	g.set_sp(m, ["ult2"], 0.6)
	g.fx.skill("tekton/r_desaba", m, {"x": meio.x, "y": meio.y})
	for t in g.enemies(m):
		if t in pegos:
			g.dmg(t, float(S.get("dano_final", 140.0)), m, {"src": "r", "snd": "", "escala_mult": float(S.get("escala_final", 0.45)) / maxf(0.01, float(S.get("escala_magia", 0.12)))})
			g.fx.skill_acerto("tekton/r_desaba", m, t)


## Paredes das pirâmides inimigas: ninguém atravessa andando, empurrado ou de dash; teleporte passa.
## Chamado em main.gd colidir_cenario, também na previsão do convidado (lá só segura, quem atordoa é o anfitrião).
static func barrar(g, t) -> void:
	var achou := false
	for m in g.P:
		var q: Array = m.tekton_pir
		if q.is_empty() or m.team == t.team or g.gtime < float(q[6]) or g.gtime >= float(q[7]) or not m.no_plano(t) or m.hp <= 0.0:
			continue
		achou = true
		var antes: Vector2 = meta(t, "tk_ant", Vector2(t.x, t.y))
		var agora := Vector2(t.x, t.y)
		if antes.distance_to(agora) > PULO_PX or not meta(t, "tk_via", {}).is_empty():
			continue
		for volta in 2:   # num canto, sair de uma parede pode encostar na outra
			for i in 3:
				if not parede(q, i):
					continue
				var a := canto(q, i)
				var b := canto(q, (i + 1) % 3)
				var perto := Geometry2D.get_closest_point_to_segment(agora, a, b)
				var cruza = Geometry2D.segment_intersects_segment(antes, agora, a, b)
				if cruza == null and perto.distance_to(agora) >= GROSSURA:
					continue
				var normal := (b - a).normalized().orthogonal()
				var lado := signf((antes - a).dot(normal))
				if lado == 0.0:
					lado = signf((centro(q) - a).dot(normal))
				if cruza != null:
					perto = cruza
				agora = perto + normal * lado * GROSSURA
				t.x = agora.x
				t.y = agora.y
				_tocou(g, m, t)
	if achou:
		t.set_meta("tk_ant", Vector2(t.x, t.y))
	elif t.has_meta("tk_ant"):
		t.remove_meta("tk_ant")


static func _tocou(g, m, t) -> void:
	t.dash = 0.0
	if g.net.is_client_match():
		return
	var ja: Array = meta(m, "tk_parede", [])
	if t in ja:
		return
	ja.append(t)
	m.set_meta("tk_parede", ja)
	g.cc(t, "stun", float(g.sk(m, "r").get("atordoa", 0.6)), m)
	g.fx.skill_acerto("tekton/parede", m, t)
