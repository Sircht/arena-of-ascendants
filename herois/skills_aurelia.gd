extends RefCounted
# AURELIA, a Paladina da Aurora. Healer de linha de frente: bate de maça,
# protege com luz e, na ult, abre as asas. Sozinha, toda cura e barreira é dela.
# Os números vêm de data/balance.json -> "aurelia". Cura e barreira são fração da vida MÁXIMA de quem recebe.
#
# M1 Maça da Aurora: três golpes em sequência. Passiva, Luz da Aurora: o terceiro que acerta cura ela e o aliado
#    mais ferido por perto.
# Q  Golpe Solar: círculo de luz onde ela mira. Fere inimigos e cura quem do time estiver dentro, ela também.
# E  Égide da Aurora: barreira nela e no aliado mais perto da mira. O que sobrar da barreira no fim vira cura.
# R  Ascensão Seráfica: abre as asas, drena a luz de todos em volta e cura ela e os aliados na área. Cada inimigo
#    drenado estica o tempo até "duracao_max". R de novo (ou o fim) solta o acumulado.
# SHIFT Queda do Julgamento: salta e crava a maça onde cai, com uma onda que fere e empurra.
#
# Visual e som: data/efeitos_skill/aurelia.json. Círculo e fios da ult, asas e auréola: arena3d/aurelia_ult_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem fica em m.chg_t:
#   au_eg quanto falta da Égide | au_eg_n vaga do aliado protegido + 1 (0 = só ela) | au_r quanto falta da ult |
#   au_ac dano acumulado na ult
# Em "meta", só no anfitrião: au_cai (salto no ar), au_eg_v (barreira dada a cada um), au_r_tk (tempo até o próximo
#   pulso), au_r_uso (tempo de ult já usado), au_r_so (tempo sem ninguém por perto).

const Skins := preload("res://nucleo/skins_heroi.gd")
const COL := Color(1.0, 0.84, 0.42)          # ouro da aurora
const LUZ := Color(1.0, 0.96, 0.85)


static func meta(o, k: String, def = 0.0):
	return o.get_meta(k) if o.has_meta(k) else def


static func tempo(m, k: String) -> float:
	return float(m.chg_t.get(k, 0.0))


static func na_ult(m) -> bool:
	return m.cls == "aurelia" and m.hp > 0.0 and tempo(m, "au_r") > 0.0


static func com_egide(m) -> bool:
	return m.cls == "aurelia" and m.hp > 0.0 and tempo(m, "au_eg") > 0.0


## Quanto falta para o golpe que cura (1 = o próximo acerto cura), para o anel da passiva no HUD.
static func luz_fracao(m) -> float:
	return clampf(float(m.combo if m.combo_t > 0.0 else 0) / 2.0, 0.0, 1.0)


static func _perto(g, m, o) -> bool:
	return Vector2(o.x - m.x, o.y - m.y).length() <= float(g.sk(m, "r").get("raio", 180.0)) * g.CARTAS.mult_alcance_mira(g, m, "r") + g.corpo(o)


## Inimigos que a ult drena agora.
static func em_volta(g, m) -> Array:
	return g.enemies(m).filter(func(t): return _perto(g, m, t))


static func aliados(g, m) -> Array:
	return g.P.filter(func(o): return o != m and o.team == m.team and o.hp > 0.0 and o.no_plano(m) and not g.DOJO.so_alvo(g, o))


## Aliados que a ult cura agora, sem ela.
static func aliados_na_ult(g, m) -> Array:
	return aliados(g, m).filter(func(o): return _perto(g, m, o))


# cura de aliado também enche a barra da ult
static func _curar(g, m, o, valor: float, intervalo_fx := -1.0) -> void:
	var antes: float = o.hp
	g.curar(o, valor, false, intervalo_fx)
	if o != m:
		m.ult = minf(100.0, m.ult + maxf(0.0, o.hp - antes) * float(g.sk(m, "r").get("ult_por_cura", 0.02)))


## Round novo ou queda: nada fica aceso.
static func zerar(m) -> void:
	for k in ["au_eg", "au_eg_n", "au_r", "au_ac"]:
		if m.chg_t.has(k):
			m.chg_t[k] = 0.0
	m.set_meta("au_cai", false)


# ---------------------------------------------------------------- comandos
# Exceção da Poção de Midas: petrificada em ouro, só a ult da Aurelia funciona.
# Começa, drena e solta no segundo R, sem liberar básico, Q, E ou Shift.
static func act_ult(g, m) -> void:
	if m.pr and na_ult(m):
		m.cd["r"] = float(m.cd.get("r", 0.0)) + 0.1   # a recarga subir avisa a fila de comandos que este R já saiu
		_soltar_ult(g, m)
	elif m.pr and g.ult_ready(m) and not na_ult(m):
		r_ascensao(g, m)


static func act(g, m) -> void:
	if m.pr and (na_ult(m) or g.ult_ready(m)):
		act_ult(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_egide(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_golpe_solar(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---- todo passo da simulação, mesmo atordoada ou no meio do salto
static func passo(g, m, dt: float) -> void:
	if m.hp <= 0.0:
		return
	if bool(meta(m, "au_cai", false)) and m.dash <= 0.0:
		m.set_meta("au_cai", false)
		if m.stun <= 0.0 and m.frz <= 0.0:   # derrubada no ar: não bate
			_cravar(g, m)
	if tempo(m, "au_eg") > 0.0:
		m.chg_t["au_eg"] = maxf(0.0, tempo(m, "au_eg") - dt)
		if tempo(m, "au_eg") <= 0.0:
			_fim_egide(g, m)
	_passo_r(g, m, dt)


static func caido(_g, m) -> void:
	zerar(m)


# main.gd andar (e a previsão do convidado)
static func fator_andar(g, m) -> float:
	return 1.0 + float(g.sk(m, "r").get("velocidade_extra", 0.15)) if na_ult(m) else 1.0


# ---- M1: Maça da Aurora
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var n: int = m.combo % 3
	var fim: bool = n == 2
	m.combo = (n + 1) % 3
	m.combo_t = 1.4
	m.cd["b"] = float(S.get("recarga_final", 0.7) if fim else S.get("recarga", 0.48))
	m.lock = m.cd["b"] * 0.8
	m.lmv = S.get("velocidade_atirando", 0.55)
	var nome := "maca%d" % (n + 1)
	g.set_sp(m, [nome], m.cd["b"])
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": S.get("raio_final", 92.0) if fim else S.get("raio", 80.0),
		"arc": deg_to_rad(S.get("arco_final", 150.0) if fim else S.get("arco", 130.0)),
		"delay": S.get("atraso_final", 0.24) if fim else S.get("atraso", 0.16),
		"dmg": S.get("dano_final", 95.0) if fim else S.get("dano", 62.0),
		"kb": S.get("empurrao_final", 120.0) if fim else 0.0,
		"col": COL, "efx": "aurelia/" + nome, "au_luz": fim, "cb": _maca_bate})


static func _maca_bate(g, a: Dictionary) -> void:
	var m = a["o"]
	var pegou := false
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			var r: Dictionary = g.dmg(t, a["dmg"], m, {"src": "b", "kb": a["kb"], "ka": atan2(t.y - a["y"], t.x - a["x"]), "snd": ""})
			g.fx.skill_acerto(str(a["efx"]), m, t)
			pegou = pegou or float(r.get("aplicado", 0.0)) > 0.0
	_paredes(g, a)
	if pegou and bool(a["au_luz"]):
		_luz(g, m)


static func _paredes(g, a: Dictionary) -> void:
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = float(w["hp"]) - float(a["dmg"])


# passiva: uma cura por golpe, mesmo acertando vários
static func _luz(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var ferido = null
	for o in aliados(g, m):
		if o.hp < o.maxhp and Vector2(o.x - m.x, o.y - m.y).length() <= float(S.get("luz_alcance", 260.0)) \
				and (ferido == null or o.hp / o.maxhp < ferido.hp / ferido.maxhp):
			ferido = o
	var cura := float(S.get("luz_cura", 0.02))
	if ferido == null:
		cura *= float(S.get("luz_sozinha", 1.5))
	else:
		_curar(g, m, ferido, ferido.maxhp * float(S.get("luz_aliado", 0.03)))
		g.fx.skill("aurelia/cura", ferido)
	_curar(g, m, m, m.maxhp * cura)
	g.fx.skill("aurelia/cura", m)


# ---- Q: Golpe Solar
static func q_golpe_solar(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var atraso: float = S.get("atraso", 0.45)
	m.cd["q"] = S.get("recarga", 6.5)
	m.lock = 0.3
	m.lmv = 0.5
	g.set_sp(m, ["q"], 0.5)
	var p: Vector2 = g.cur(m, S.get("alcance", 260.0))
	g.add_area({"o": m, "src": "q", "k": "c", "x": p.x, "y": p.y, "r": S.get("raio", 95.0), "delay": atraso,
		"dmg": S.get("dano", 115.0), "col": COL, "efx": "aurelia/q", "cb": _sol_cai})


static func _sol_cai(g, a: Dictionary) -> void:
	var m = a["o"]
	var S: Dictionary = g.sk(m, "q")
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			g.dmg(t, a["dmg"], m, {"src": "q", "snd": ""})
			g.fx.skill_acerto("aurelia/q", m, t)
	_paredes(g, a)
	if m.hp <= 0.0:
		return
	for o in aliados(g, m) + [m]:
		if g.in_shape(a, o.x, o.y, g.corpo(o)):
			_curar(g, m, o, o.maxhp * float(S.get("cura", 0.06) if o == m else S.get("cura_aliado", 0.08)))
			g.fx.skill("aurelia/cura", o, {"variante": "nota_q"})


# ---- E: Égide da Aurora
## Aliado que a Égide pegaria agora: o mais perto da mira, dentro do alcance. null = só ela.
static func alvo_da_egide(g, m):
	var melhor = null
	var falta := INF
	for o in aliados(g, m):
		if Vector2(o.x - m.x, o.y - m.y).length() > float(g.sk(m, "e").get("alcance", 280.0)):
			continue
		var d := Vector2(o.x - m.ax, o.y - m.ay).length()
		if d < falta:
			falta = d
			melhor = o
	return melhor


static func e_egide(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	var dur: float = S.get("duracao", 3.0)
	m.cd["e"] = S.get("recarga", 10.0)
	m.lock = 0.2
	m.lmv = 0.7
	g.set_sp(m, ["e"], 0.45)
	var alvo = alvo_da_egide(g, m)
	var dados := {}
	var pele := Skins.na_luta(g, m)
	for o in [m, alvo]:
		if o == null:
			continue
		var valor: float = o.maxhp * float(S.get("escudo", 0.13)) * (float(S.get("escudo_sozinha", 1.35)) if alvo == null else 1.0)
		dados[o] = valor
		if valor > o.escudo:
			g.escudar(o, valor)
		o.escudo_t = maxf(o.escudo_t, dur + 0.2)   # a folga deixa a sobra viva até virar cura
		g.fx.skill("aurelia/e", o, {"saida": dur, "variante": pele})   # no aliado, a cor é a da skin dela
	m.chg_t["au_eg"] = dur
	m.chg_t["au_eg_n"] = 0.0 if alvo == null else float(alvo.slot + 1)
	m.set_meta("au_eg_v", dados)


# o que sobrou da barreira vira cura
static func _fim_egide(g, m) -> void:
	var dados = meta(m, "au_eg_v", {})
	m.chg_t["au_eg_n"] = 0.0
	m.set_meta("au_eg_v", {})
	for o in dados:
		var sobra := minf(o.escudo, float(dados[o]))
		if o.hp <= 0.0 or sobra <= 0.0:
			continue
		o.escudo -= sobra
		_curar(g, m, o, sobra * float(g.sk(m, "e").get("sobra_vira_cura", 0.6)))
		g.fx.skill("aurelia/cura", o, {"variante": "nota_e"})


# ---- SHIFT: Queda do Julgamento
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var vel: float = S.get("velocidade", 560.0)
	m.dash = S.get("duracao", 0.36)
	m.dvx = cos(a) * vel
	m.dvy = sin(a) * vel
	m.steer = false
	m.pushed = true   # passa por cima: quem está no caminho não leva batida
	m.jump = m.dash
	m.jump_len = m.dash
	m.inv = maxf(m.inv, float(S.get("invulneravel", 0.15)))
	m.f = a
	m.set_meta("au_cai", true)
	g.set_sp(m, ["salto"], m.dash)
	g.fx.skill("aurelia/shift", m, {"angulo": a, "saida": m.dash})


static func _cravar(g, m) -> void:
	var S: Dictionary = g.sk(m, "s")
	m.lock = maxf(m.lock, 0.18)
	m.lmv = 0.2
	g.set_sp(m, ["crava"], 0.4)
	g.add_area({"o": m, "src": "s", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 95.0), "delay": 0.0,
		"dmg": S.get("dano", 80.0), "kb": S.get("empurrao", 300.0), "col": COL, "efx": "aurelia/crava", "cb": _onda})


static func _onda(g, a: Dictionary) -> void:
	var m = a["o"]
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			g.dmg(t, a["dmg"], m, {"src": "s", "kb": a["kb"], "ka": atan2(t.y - a["y"], t.x - a["x"]), "snd": ""})
			g.fx.skill_acerto("aurelia/crava", m, t)
	_paredes(g, a)


# ---- R: Ascensão Seráfica
static func r_ascensao(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.chg_t["au_r"] = float(S.get("duracao", 5.0))
	m.chg_t["au_ac"] = 0.0
	m.set_meta("au_r_tk", 0.0)
	m.set_meta("au_r_uso", 0.0)
	m.set_meta("au_r_so", 0.0)
	m.lock = 0.35
	m.lmv = 0.5
	g.set_sp(m, ["ult"], 0.8)
	g.fx.skill("aurelia/r", m, {"raio_px": S.get("raio", 180.0)})
	g.sfx.play("ultcast")


static func _passo_r(g, m, dt: float) -> void:
	if not na_ult(m):
		return
	var S: Dictionary = g.sk(m, "r")
	var uso := float(meta(m, "au_r_uso")) + dt
	m.set_meta("au_r_uso", uso)
	m.chg_t["au_r"] = maxf(0.0, tempo(m, "au_r") - dt)
	var alvos := em_volta(g, m)
	var so := 0.0 if not alvos.is_empty() else float(meta(m, "au_r_so")) + dt
	m.set_meta("au_r_so", so)
	if tempo(m, "au_r") <= 0.0 or so >= float(S.get("acaba_sozinho", 2.0)):
		_soltar_ult(g, m)
		return
	if m.midas_t <= 0.0 and (m.stun > 0.0 or m.frz > 0.0):
		return   # atordoada: o tempo corre, o dreno para. Na Midas a ult segue drenando
	var falta := float(meta(m, "au_r_tk")) - dt
	if falta <= 0.0:
		var tick := float(S.get("tick", 0.25))
		falta += tick
		var pegos := 0
		for alvo in alvos:
			var antes: float = alvo.hp
			var r: Dictionary = g.dmg(alvo, float(S.get("dano", 14.0)), m, {"src": "r", "dot": true, "sem_flash": true, "snd": ""})
			if float(r.get("aplicado", 0.0)) > 0.0:
				g.fx.skill_acerto("aurelia/r", m, alvo)
				pegos += 1
				m.chg_t["au_ac"] = tempo(m, "au_ac") + maxf(0.0, antes - maxf(0.0, alvo.hp))
		if pegos > 0:
			# cada inimigo drenado estica a transformação, até o teto do tempo total
			var teto := maxf(0.0, float(S.get("duracao_max", 10.0)) - uso)
			m.chg_t["au_r"] = maxf(tempo(m, "au_r"), minf(teto, tempo(m, "au_r") + float(S.get("estica", 0.35)) * tick * pegos))
			var time := aliados_na_ult(g, m)
			var cura := minf(float(S.get("cura_max", 0.06)), float(S.get("cura", 0.03)) * pegos) * tick
			_curar(g, m, m, m.maxhp * cura * (float(S.get("cura_sozinho", 1.3)) if time.is_empty() else 1.0), tick)   # sozinha, a parte do time volta para ela
			for o in time:
				_curar(g, m, o, o.maxhp * cura * float(S.get("cura_aliado", 0.7)), tick)
	m.set_meta("au_r_tk", falta)


# solta a luz acumulada: fere em volta e dá o último pulso de cura
static func _soltar_ult(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	var acumulado := tempo(m, "au_ac")
	m.chg_t["au_r"] = 0.0
	m.chg_t["au_ac"] = 0.0
	g.set_sp(m, ["ult_fim"], 0.45)
	g.fx.skill("aurelia/r_fim", m, {"raio_px": S.get("raio", 180.0)})
	var forca := clampf(acumulado / maxf(1.0, float(S.get("acumulo_cheio", 600.0))), 0.0, 1.0)
	for t in em_volta(g, m):
		g.dmg(t, lerpf(float(S.get("dano_final_min", 40.0)), float(S.get("dano_final", 180.0)), forca), m, {"src": "r", "snd": "hit"})
	var cura := float(S.get("cura_final", 0.1)) * forca
	_curar(g, m, m, m.maxhp * cura)
	for o in aliados_na_ult(g, m):
		_curar(g, m, o, o.maxhp * cura)
		g.fx.skill("aurelia/cura", o, {"variante": "nota_r"})
