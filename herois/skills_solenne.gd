extends RefCounted
# SOLENNE, a Guardiã do Sol Nascente. Suporte de espingarda: o mesmo tiro fere o inimigo e cura o aliado no caminho.
# Os números vêm de data/balance.json -> "solenne". Toda cura é fração da vida MÁXIMA de quem recebe,
# com piso fixo por cartucho no básico (cura_minima no primeiro aliado; cura_minima_outros no segundo e nela).
#
# Passiva, Luz Atravessada: fragmento ou raio que passa por um aliado ou pela luz do frasco causa mais dano e, ao
#    acertar um inimigo, cura ela. Uma cura por tiro.
# M1 Fragmentos Solares: um tiro em cone por cano e depois a recarga. Cura até "aliados_max" aliados por tiro.
# Q  Luz Concentrada: raio que atravessa todo mundo. O primeiro aliado recebe a cura maior.
# E  Essência do Alvorecer: joga um frasco do cinto. A luz no chão cura o time e aumenta a cura que ele recebe;
#    o inimigo na luz recebe menos cura e causa menos dano.
# R  Nascer do Sol: carrega e solta um cone enorme. Fere, cura e tira lentidão e atordoamento dos aliados.
# SHIFT Propulsão Solar: o tiro joga ela para trás, empurra quem está na frente e recarrega os dois canos.
#
# Visual e som: data/efeitos_skill/solenne.json. Fragmentos, frasco, luz no chão e cone da ult: arena3d/solenne_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem fica em m.chg_t:
#   sl_canos tiros que faltam até recarregar | sl_ocio tempo sem atirar | sl_r quanto falta para a ult sair |
#   sl_voo quanto falta para o frasco cair | sl_ox sl_oy de onde ele saiu | sl_x sl_y onde cai | sl_luz quanto falta da luz
# Em "meta", só no anfitrião: sl_tiro (número do último tiro), sl_curou (último tiro que já curou ela), sl_tk (próximo
#   pulso da luz), sl_tiros (quem cada tiro já curou), sl_f (para onde o cone da ult aponta). Em cada projétil: sl_id (número do tiro) e sl_forte (já atravessou).

const STATUS := preload("res://interface/status_personagem.gd")
const COL := Color(1.0, 0.80, 0.32)          # ouro: dano
const CURA := Color(0.50, 1.0, 0.74)         # verde-menta: cura


static func meta(o, k: String, def = 0.0):
	return o.get_meta(k) if o.has_meta(k) else def


static func tempo(m, k: String) -> float:
	return float(m.chg_t.get(k, 0.0))


static func carregando(m) -> bool:
	return m.cls == "solenne" and m.hp > 0.0 and tempo(m, "sl_r") > 0.0


static func canos_max(g, m) -> float:
	# carta Terceiro Cartucho (cartuchos_extra em data/cartas.json) soma no limite: 2 vira 3
	return maxf(1.0, float(g.sk(m, "b").get("canos", 2.0)) + g.modv(m, "cartuchos_extra"))


## Tiros que ainda saem antes da recarga.
static func canos(g, m) -> float:
	return clampf(float(m.chg_t.get("sl_canos", canos_max(g, m))), 0.0, canos_max(g, m))


# O que a faixa embaixo da barra de vida mostra (interface/barra_vida.gd): canos prontos, limite e quanto falta para
# encher os vazios (0 a 1). Depois do último tiro os canos já valem cheios nas contas, mas ela só atira no fim da
# recarga: até lá aparecem vazios, enchendo.
static func municao(g, m) -> Dictionary:
	var S: Dictionary = g.sk(m, "b")
	var maximo := int(canos_max(g, m))
	var tem := int(canos(g, m))
	if tem < maximo:
		return {"atual": tem, "maximo": maximo, "enchendo": clampf(tempo(m, "sl_ocio") / maxf(0.05, float(S.get("recarga_parada", 1.6))), 0.0, 1.0)}
	var falta := float(m.cd.get("b", 0.0))
	if falta <= 0.0:
		return {"atual": maximo, "maximo": maximo, "enchendo": 0.0}
	return {"atual": 0, "maximo": maximo, "enchendo": clampf(1.0 - falta / maxf(0.05, float(S.get("recarga_canos", 1.0))), 0.0, 1.0)}


static func aliados(g, m) -> Array:
	return g.P.filter(func(o): return o != m and o.team == m.team and o.hp > 0.0 and o.no_plano(m) and not g.DOJO.so_alvo(g, o))


## Nenhum aliado vivo por perto: a parte do time fica com ela.
static func sozinha(g, m) -> bool:
	var perto := float(g.BAL["solenne"].get("sozinha_raio", 360.0))
	return not aliados(g, m).any(func(o): return Vector2(o.x - m.x, o.y - m.y).length() <= perto)


## Este ponto está dentro da luz do frasco dela?
static func na_luz(g, m, x: float, y: float, folga := 0.0) -> bool:
	return tempo(m, "sl_luz") > 0.0 and Vector2(x - tempo(m, "sl_x"), y - tempo(m, "sl_y")).length() <= float(g.sk(m, "e").get("raio", 84.0)) + folga


# cura de aliado também enche a barra da ult
static func _curar(g, m, o, valor: float, enche := true, intervalo_fx := 0.0) -> void:
	var antes: float = o.hp
	g.curar(o, valor, false, intervalo_fx)
	if o != m and enche:
		m.ult = minf(100.0, m.ult + maxf(0.0, o.hp - antes) * float(g.sk(m, "r").get("ult_por_cura", 0.02)))


## Round novo ou queda: nada fica aceso.
static func zerar(m) -> void:
	for k in ["sl_canos", "sl_ocio", "sl_r", "sl_voo", "sl_luz"]:
		m.chg_t.erase(k)
	m.luz_cura_t = 0.0
	m.luz_fraco_t = 0.0


static func caido(_g, m) -> void:
	m.chg_t.erase("sl_r")
	m.chg_t.erase("sl_voo")
	m.chg_t.erase("sl_luz")


# ---------------------------------------------------------------- comandos
static func act(g, m) -> void:
	if carregando(m):
		return
	if m.pr and g.ult_ready(m):
		r_nascer(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_frasco(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_raio(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---- todo passo da simulação, mesmo atordoada ou no meio do recuo
static func passo(g, m, dt: float) -> void:
	if m.hp <= 0.0:
		return
	_passo_canos(g, m, dt)
	_passo_frasco(g, m, dt)
	if tempo(m, "sl_r") > 0.0:
		_passo_ult(g, m, dt)


# ---- M1: Fragmentos Solares
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var resta := canos(g, m) - 1.0
	var ultimo := resta <= 0.0
	m.chg_t["sl_canos"] = canos_max(g, m) if ultimo else resta
	m.chg_t["sl_ocio"] = 0.0
	m.cd["b"] = float(S.get("recarga_canos", 1.0) if ultimo else S.get("recarga", 0.5))
	m.lock = S.get("trava_movimento_s", 0.14)
	m.lmv = S.get("velocidade_atirando", 0.6)
	g.set_sp(m, ["tiro2" if ultimo else "tiro1"], float(m.cd["b"]))
	g.shoot(m, S, m.f, _do_tiro(m), "b")
	g.fx.skill("solenne/tiro", m, {"angulo": m.f})
	if ultimo:
		g.fx.skill("solenne/recarrega", m)


# o que todo projétil dela carrega
static func _do_tiro(m) -> Dictionary:
	var id := int(meta(m, "sl_tiro", 0)) + 1
	m.set_meta("sl_tiro", id)
	var tiros: Dictionary = meta(m, "sl_tiros", {})
	tiros[id] = {}
	tiros.erase(id - 6)   # os antigos já saíram do ar
	m.set_meta("sl_tiros", tiros)
	return {"col": COL, "solenne": true, "sl_id": id, "sl_forte": false, "hitsnd": ""}


# parou de atirar com um cano vazio: recarrega sozinha
static func _passo_canos(g, m, dt: float) -> void:
	if canos(g, m) >= canos_max(g, m):
		return
	m.chg_t["sl_ocio"] = tempo(m, "sl_ocio") + dt
	if tempo(m, "sl_ocio") >= float(g.sk(m, "b").get("recarga_parada", 1.6)):
		m.chg_t["sl_canos"] = canos_max(g, m)
		g.fx.skill("solenne/recarrega", m)


# Chamado por main.gd (step_proj) a cada passo do projétil, antes de ele acertar inimigo: quem é do time e está no
# caminho é curado, e a luz atravessada deixa o projétil mais forte.
static func no_voo(g, p: Dictionary, ox: float, oy: float) -> void:
	var m = p["o"]
	var src := str(p["src"])
	var S: Dictionary = g.sk(m, src)
	var curados: Dictionary = meta(m, "sl_tiros", {}).get(int(p["sl_id"]), {})
	for o in aliados(g, m):
		if g.distancia_segmento(o.x, o.y, ox, oy, p["x"], p["y"]) >= p["r"] + g.corpo(o):
			continue
		_atravessou(g, p)
		if curados.has(o) or curados.size() >= int(S.get("aliados_max", 2.0)):
			continue
		var cura := float(S.get("cura", 0.015) if curados.is_empty() else S.get("cura_outros", S.get("cura", 0.015)))
		var piso := float(S.get("cura_minima" if curados.is_empty() else "cura_minima_outros", 0.0))
		curados[o] = true
		_curar(g, m, o, maxf(o.maxhp * cura, piso))
		g.fx.skill("solenne/cura", o, {"variante": "nota_" + src})
	if tempo(m, "sl_luz") > 0.0 and g.distancia_segmento(tempo(m, "sl_x"), tempo(m, "sl_y"), ox, oy, p["x"], p["y"]) <= float(g.sk(m, "e").get("raio", 84.0)):
		_atravessou(g, p)


static func _atravessou(g, p: Dictionary) -> void:
	if p["sl_forte"]:
		return
	p["sl_forte"] = true
	p["dmg"] = float(p["dmg"]) * (1.0 + float(g.BAL["solenne"].get("passiva_dano", 0.25)))


# Chamado por main.gd quando um projétil dela acerta um inimigo.
static func acertou(g, m, alvo, p: Dictionary, golpe: Dictionary) -> void:
	g.fx.skill_acerto("solenne/q" if str(p["src"]) == "q" else "solenne/tiro", m, alvo)
	if not p["sl_forte"] or float(golpe.get("aplicado", 0.0)) <= 0.0 or m.hp <= 0.0 or int(meta(m, "sl_curou", 0)) == int(p["sl_id"]):
		return
	m.set_meta("sl_curou", int(p["sl_id"]))
	var B: Dictionary = g.BAL["solenne"]
	_curar(g, m, m, maxf(m.maxhp * float(B.get("passiva_cura_sozinha", 0.025) if sozinha(g, m) else B.get("passiva_cura", 0.015)), float(g.sk(m, "b").get("cura_minima_outros", 0.0))))
	g.fx.skill("solenne/cura", m, {"variante": "nota_" + str(p["src"])})


# ---- Q: Luz Concentrada
static func q_raio(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var atraso: float = S.get("atraso", 0.22)
	m.cd["q"] = S.get("recarga", 6.5)
	m.lock = atraso + 0.16
	m.lmv = 0.35
	g.set_sp(m, ["q"], 0.62)
	g.add_area({"o": m, "src": "q", "k": "c", "x": m.x, "y": m.y, "a": m.f, "r": 20.0, "delay": atraso, "efx": "solenne/q", "cb": _raio_sai})


static func _raio_sai(g, a: Dictionary) -> void:
	var m = a["o"]
	if m.hp <= 0.0 or m.stun > 0.0 or m.frz > 0.0:
		return
	g.shoot(m, g.sk(m, "q"), a["a"], _do_tiro(m), "q")


# ---- E: Essência do Alvorecer
static func e_frasco(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 10.0)
	m.lock = 0.26
	m.lmv = 0.6
	g.set_sp(m, ["e"], 0.5)
	m.seq_hit = 0.12
	var p: Vector2 = g.cur(m, S.get("alcance", 240.0))
	m.chg_t["sl_ox"] = m.x
	m.chg_t["sl_oy"] = m.y
	m.chg_t["sl_x"] = p.x
	m.chg_t["sl_y"] = p.y
	m.chg_t["sl_luz"] = 0.0
	m.chg_t["sl_voo"] = maxf(0.05, float(S.get("voo", 0.4)))
	g.fx.skill("solenne/e", m)


static func _passo_frasco(g, m, dt: float) -> void:
	var S: Dictionary = g.sk(m, "e")
	if tempo(m, "sl_voo") > 0.0:
		m.chg_t["sl_voo"] = maxf(0.0, tempo(m, "sl_voo") - dt)
		if tempo(m, "sl_voo") <= 0.0:
			m.chg_t["sl_luz"] = float(S.get("duracao", 4.0))
			m.set_meta("sl_tk", 0.0)
			g.fx.skill("solenne/quebra", m, {"x": tempo(m, "sl_x"), "y": tempo(m, "sl_y"), "raio_px": S.get("raio", 84.0)})
		return
	if tempo(m, "sl_luz") <= 0.0:
		return
	m.chg_t["sl_luz"] = maxf(0.0, tempo(m, "sl_luz") - dt)
	var falta := float(meta(m, "sl_tk")) - dt
	if falta <= 0.0:
		var tick := float(S.get("tick", 0.25))
		falta += tick
		_pulso_da_luz(g, m, S, tick)
	m.set_meta("sl_tk", falta)


# A luz não fere. Aliado: cura aos poucos e recebe mais de qualquer cura. Inimigo: recebe menos cura e bate mais fraco.
static func _pulso_da_luz(g, m, S: Dictionary, tick: float) -> void:
	var segura := tick + 0.35   # quem sai da luz perde o efeito logo em seguida
	for o in aliados(g, m) + [m]:
		if not na_luz(g, m, o.x, o.y, g.corpo(o)):
			continue
		o.luz_cura = maxf(float(S.get("cura_extra", 0.25)), o.luz_cura if o.luz_cura_t > 0.0 else 0.0)
		STATUS.registrar(o, "luz", segura)
		o.luz_cura_t = maxf(o.luz_cura_t, segura)
		_curar(g, m, o, o.maxhp * tick * float(S.get("cura_sozinha", 0.02) if o == m and sozinha(g, m) else S.get("cura", 0.01)), true, tick)
	for o in g.enemies(m):
		if o.na_base or not na_luz(g, m, o.x, o.y, g.corpo(o)):
			continue
		o.ferida = maxf(float(S.get("corta_cura", 0.35)), o.ferida if o.ferida_t > 0.0 else 0.0)
		STATUS.registrar(o, "ferida", segura)
		o.ferida_t = maxf(o.ferida_t, segura)
		o.luz_fraco = maxf(float(S.get("corta_dano", 0.15)), o.luz_fraco if o.luz_fraco_t > 0.0 else 0.0)
		STATUS.registrar(o, "fraqueza", segura)
		o.luz_fraco_t = maxf(o.luz_fraco_t, segura)


# ---- SHIFT: Propulsão Solar (atira na mira, voa para o lado contrário)
static func shift(g, m, _a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	if carregando(m):
		_cancelar_ult(g, m)
	var mira := atan2(m.ay - m.y, m.ax - m.x) if absf(m.ax - m.x) + absf(m.ay - m.y) > 1.0 else float(m.f)
	var dur: float = maxf(0.05, float(S.get("duracao", 0.24)))
	var vel: float = float(S.get("distancia", 120.0)) / dur
	m.f = mira
	m.dash = dur
	m.dvx = -cos(mira) * vel
	m.dvy = -sin(mira) * vel
	m.steer = false
	m.inv = maxf(m.inv, float(S.get("invulneravel", 0.12)))
	m.chg_t["sl_canos"] = canos_max(g, m)
	m.cd["b"] = 0.0
	g.set_sp(m, ["recuo"], dur + 0.18)
	g.add_area({"o": m, "src": "s", "k": "f", "x": m.x, "y": m.y, "a": mira, "r": S.get("raio", 84.0), "arc": deg_to_rad(S.get("arco", 80.0)),
		"delay": 0.0, "dmg": S.get("dano", 60.0), "kb": S.get("empurrao", 340.0), "col": COL, "efx": "solenne/s", "cb": _estouro})


static func _estouro(g, a: Dictionary) -> void:
	var m = a["o"]
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			g.dmg(t, a["dmg"], m, {"src": "s", "kb": a["kb"], "ka": atan2(t.y - a["y"], t.x - a["x"]), "snd": ""})
			g.fx.skill_acerto("solenne/s", m, t)
	_paredes(g, a)


static func _paredes(g, a: Dictionary) -> void:
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = float(w["hp"]) - float(a["dmg"])


# ---- R: Nascer do Sol
static func r_nascer(g, m) -> void:
	var carga: float = maxf(0.05, float(g.sk(m, "r").get("carga", 0.9)))
	g.spend_ult(m)
	m.chg_t["sl_r"] = carga
	m.set_meta("sl_f", m.mira_f)
	g.set_sp(m, ["ult"], carga + 0.6)
	m.seq_hit = carga
	g.fx.skill("solenne/r_carga", m, {"saida": carga})


static func _passo_ult(g, m, dt: float) -> void:
	if m.stun > 0.0 or m.frz > 0.0:
		_cancelar_ult(g, m)
		return
	m.chg_t["sl_r"] = maxf(0.0, tempo(m, "sl_r") - dt)
	m.lock = maxf(m.lock, 0.1)          # nada mais sai enquanto carrega; ela ainda anda, devagar, e mira
	m.lmv = float(g.sk(m, "r").get("velocidade_carregando", 0.35))
	# ela gira devagar com a ult armada: dá para corrigir a mira, não para virar o cone para qualquer lado
	var gira := deg_to_rad(float(g.sk(m, "r").get("giro_graus_s", 120.0))) * dt
	m.f = rotate_toward(float(meta(m, "sl_f", m.mira_f)), m.mira_f, gira)
	m.corpo_f = m.f
	m.set_meta("sl_f", m.f)
	if tempo(m, "sl_r") <= 0.0:
		_nascer_sai(g, m)


# atordoaram antes de sair (ou ela mesma recuou): parte da barra volta
static func _cancelar_ult(g, m) -> void:
	m.chg_t["sl_r"] = 0.0
	m.lock = 0.0
	m.seq_left = 0.0
	m.ult = maxf(m.ult, 100.0 * float(g.sk(m, "r").get("devolve_erro", 0.5)))


static func _nascer_sai(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	m.lock = 0.4
	m.lmv = 0.1
	g.add_area({"o": m, "src": "r", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": S.get("raio", 264.0), "arc": deg_to_rad(S.get("arco", 70.0)),
		"delay": 0.0, "dmg": S.get("dano", 200.0), "col": COL, "efx": "solenne/r", "cb": _amanhece})


static func _amanhece(g, a: Dictionary) -> void:
	var m = a["o"]
	var S: Dictionary = g.sk(m, "r")
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			g.dmg(t, a["dmg"], m, {"src": "r", "kb": S.get("empurrao", 160.0), "ka": atan2(t.y - a["y"], t.x - a["x"]), "snd": ""})
			g.fx.skill_acerto("solenne/r", m, t)
	_paredes(g, a)
	if m.hp <= 0.0:
		return
	for o in aliados(g, m):
		if not g.in_shape(a, o.x, o.y, g.corpo(o)):
			continue
		o.slow = 0.0
		o.stun = 0.0
		_curar(g, m, o, o.maxhp * float(S.get("cura", 0.18)), false)   # a própria ult não enche a próxima
		g.fx.skill("solenne/cura_forte", o)
	if sozinha(g, m):
		_curar(g, m, m, m.maxhp * float(S.get("cura_sozinha", 0.09)))
		g.fx.skill("solenne/cura_forte", m)
