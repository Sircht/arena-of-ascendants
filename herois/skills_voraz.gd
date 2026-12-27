extends RefCounted
# VORAZ (nome provisório, herói EM TESTE: veja HEROIS.EM_TESTE). Healer que cura com a própria vida e
# recupera drenando os inimigos. Sozinho, a mesma fome cura só ele.
# Os números vêm de data/balance.json -> "voraz". Cura e custo são fração da vida MÁXIMA (dele, ou de quem recebe a cura).
#
# Passiva, Reserva: cura dele que passaria da vida cheia vira uma segunda barra, que apanha antes da vida e paga a
#    Oferenda primeiro. Depois de um tempo sem encher, ela escorre.
# M1 Mordida Sombria: tiro médio e fraco que devolve um pouco de vida ao acertar.
# Q  Drenar: SEGURA a tecla. Cone à frente que suga todos por até "duracao" s, cada vez mais forte. Ele anda devagar e
#    vira a mira. Soltar encerra; atordoar, congelar ou empurrar corta.
# E  Oferenda: paga "custo" da vida e derrama numa área: cura aliados e fere inimigos. Nunca mata ele. Acertar um
#    inimigo devolve parte do custo.
# R  Ascensão Voraz: transformação que drena todos em volta e cura ele e os aliados na área. Cada inimigo drenado
#    estica o tempo até "duracao_max". A Oferenda sai de graça. R de novo (ou o fim) solta o acumulado.
# SHIFT Revoada: vira um bando de sombras e atravessa os inimigos. Não corta o Q.
#
# Visual e som: data/efeitos_skill/voraz.json. Cone, círculo e fios de luz: arena3d/voraz_dreno_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem fica em m.chg_t:
#   vz_res Reserva (vida) | vz_res_t segundos até ela começar a escorrer | vz_q há quantos segundos drena (0 = não) |
#   vz_r quanto falta da ult | vz_ac dano acumulado na ult
# Em "meta", só no anfitrião: vz_q_tk, vz_r_tk (tempo até o próximo pulso), vz_r_uso (tempo de ult já usado),
#   vz_r_so (tempo sem ninguém por perto).

const COL := Color(0.86, 0.16, 0.3)          # sangue
const SOMBRA := Color(0.36, 0.1, 0.42)


static func meta(o, k: String, def = 0.0):
	return o.get_meta(k) if o.has_meta(k) else def


static func tempo(m, k: String) -> float:
	return float(m.chg_t.get(k, 0.0))


static func drenando(m) -> bool:
	return m.cls == "voraz" and m.hp > 0.0 and tempo(m, "vz_q") > 0.0


static func na_ult(m) -> bool:
	return m.cls == "voraz" and m.hp > 0.0 and tempo(m, "vz_r") > 0.0


static func reserva_max(g, m) -> float:
	return m.maxhp * float(g.sk(m, "b").get("reserva_max", 0.3))


static func reserva_fracao(g, m) -> float:
	return clampf(tempo(m, "vz_res") / maxf(1.0, reserva_max(g, m)), 0.0, 1.0)


## Quem o Q pega agora. O desenho usa a mesma conta.
static func no_cone(g, m) -> Array:
	var S: Dictionary = g.sk(m, "q")
	var forma := {"k": "f", "x": m.x, "y": m.y, "a": m.f, "arc": deg_to_rad(float(S.get("arco", 60.0))),
		"r": float(S.get("raio", 185.0)) * g.CARTAS.mult_alcance_mira(g, m, "q")}
	return g.enemies(m).filter(func(t): return g.in_shape(forma, t.x, t.y, g.corpo(t)))


static func _perto(g, m, o) -> bool:
	return Vector2(o.x - m.x, o.y - m.y).length() <= float(g.sk(m, "r").get("raio", 180.0)) * g.CARTAS.mult_alcance_mira(g, m, "r") + g.corpo(o)


## Inimigos que a ult drena agora.
static func em_volta(g, m) -> Array:
	return g.enemies(m).filter(func(t): return _perto(g, m, t))


## Aliados que a ult cura agora, sem ele.
static func aliados_na_ult(g, m) -> Array:
	return g.P.filter(func(o): return o != m and o.team == m.team and o.hp > 0.0 and not o.dummy and _perto(g, m, o))


# ---------------------------------------------------------------- vida e Reserva
## Cura dele: o que não cabe na vida vai para a Reserva.
static func _beber(g, m, valor: float) -> void:
	if valor <= 0.0 or m.hp <= 0.0:
		return
	var antes: float = m.hp
	g.curar(m, valor)
	if m.hp < m.maxhp:
		return
	var sobra: float = valor * (1.0 - (m.ferida if m.ferida_t > 0.0 else 0.0)) - (m.hp - antes)
	if sobra > 0.0:
		m.chg_t["vz_res"] = minf(reserva_max(g, m), tempo(m, "vz_res") + sobra)
		m.chg_t["vz_res_t"] = float(g.sk(m, "b").get("reserva_segura", 4.0))


static func _curar_aliado(g, m, o, valor: float) -> void:
	var antes: float = o.hp
	g.curar(o, valor)
	m.ult = minf(100.0, m.ult + maxf(0.0, o.hp - antes) * float(g.sk(m, "r").get("ult_por_cura", 0.02)))


## Dano que chega nele bate primeiro na Reserva (combate/combate.gd, depois dos escudos). Devolve o que sobra.
static func absorver(g, t, n: float) -> float:
	if t.cls != "voraz" or n <= 0.0 or tempo(t, "vz_res") <= 0.0:
		return n
	var parte := minf(n, tempo(t, "vz_res"))
	t.chg_t["vz_res"] = tempo(t, "vz_res") - parte
	g.boletim.somar(g, t, "abs", parte)
	return n - parte


## Paga a Oferenda: Reserva primeiro, depois a vida, sem nunca passar do piso. Devolve quanto pagou.
static func _pagar(g, m) -> float:
	var S: Dictionary = g.sk(m, "e")
	if na_ult(m):
		return 0.0
	var custo: float = m.maxhp * float(S.get("custo", 0.12))
	var da_reserva := minf(custo, tempo(m, "vz_res"))
	m.chg_t["vz_res"] = tempo(m, "vz_res") - da_reserva
	var da_vida := clampf(custo - da_reserva, 0.0, maxf(0.0, m.hp - m.maxhp * float(S.get("piso_vida", 0.05))))
	m.hp -= da_vida
	return da_reserva + da_vida


## Round novo ou queda: nada fica aceso.
static func zerar(m) -> void:
	for k in ["vz_res", "vz_res_t", "vz_q", "vz_r", "vz_ac"]:
		if m.chg_t.has(k):
			m.chg_t[k] = 0.0


# ---------------------------------------------------------------- comandos
static func act(g, m) -> void:
	if m.pr and na_ult(m):
		m.cd["r"] = float(m.cd.get("r", 0.0)) + 0.1   # a recarga subir avisa a fila de comandos que este R já saiu
		_soltar_ult(g, m)
	elif m.pr and g.ult_ready(m) and not na_ult(m):
		r_ascensao(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_oferenda(g, m)   # sai mesmo no meio do Q: gastar e recuperar ao mesmo tempo é o jogo dele
	elif m.pq and m.cd["q"] <= 0.0 and not drenando(m):
		q_drenar(g, m)
	elif m.fire and m.cd["b"] <= 0.0 and not drenando(m):
		basico(g, m)


# ---- todo passo da simulação, mesmo atordoado ou no meio do dash
static func passo(g, m, dt: float) -> void:
	if m.hp <= 0.0:
		return
	if tempo(m, "vz_res_t") > 0.0:
		m.chg_t["vz_res_t"] = maxf(0.0, tempo(m, "vz_res_t") - dt)
	elif tempo(m, "vz_res") > 0.0:
		m.chg_t["vz_res"] = maxf(0.0, tempo(m, "vz_res") - m.maxhp * float(g.sk(m, "b").get("reserva_escorre", 0.03)) * dt)
	_passo_q(g, m, dt)
	_passo_r(g, m, dt)


static func caido(_g, m) -> void:
	zerar(m)


# main.gd andar (e a previsão do convidado)
static func fator_andar(g, m) -> float:
	var f := 1.0
	if drenando(m):
		f *= float(g.sk(m, "q").get("andar_drenando", 0.55))
	if na_ult(m):
		f *= 1.0 + float(g.sk(m, "r").get("velocidade_extra", 0.15))
	return f


# ---- M1: Mordida Sombria
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	m.cd["b"] = S.get("recarga", 0.6)
	m.lock = S.get("trava_movimento_s", 0.15)
	m.lmv = S.get("velocidade_atirando", 0.7)
	g.set_sp(m, ["vz_b"], 0.4)
	g.shoot(m, S, m.f, {"col": COL, "voraz": true}, "b")
	g.fx.skill("voraz/b", m)


## O tiro acertou `alvo` (main.gd step_proj).
static func mordeu(g, m, alvo) -> void:
	_beber(g, m, m.maxhp * float(g.sk(m, "b").get("cura", 0.01)))
	g.fx.skill_acerto("voraz/b", m, alvo)


# ---- Q: Drenar
static func q_drenar(g, m) -> void:
	m.chg_t["vz_q"] = 0.001
	m.set_meta("vz_q_tk", 0.0)
	m.cd["q"] = float(g.sk(m, "q").get("recarga", 6.0))   # recomeça a contar quando ele solta
	g.fx.skill("voraz/q", m)


static func _passo_q(g, m, dt: float) -> void:
	if not drenando(m):
		return
	var S: Dictionary = g.sk(m, "q")
	var t := tempo(m, "vz_q") + dt
	var cortou: bool = m.stun > 0.0 or m.frz > 0.0 or Vector2(m.kx, m.ky).length() > float(S.get("corta_empurrao", 160.0))
	# o começo é garantido: um toque curto ainda drena, e na rede dá tempo de a tecla segurada chegar
	var soltou: bool = not m.eh and t > float(S.get("minimo", 0.35))
	if cortou or soltou or t >= float(S.get("duracao", 3.0)):
		m.chg_t["vz_q"] = 0.0
		m.cd["q"] = float(S.get("recarga", 6.0))
		if m.seq_left > 0.0 and m.seq == ["vz_q"]:
			m.seq_left = 0.0
		if cortou:
			g.fx.skill("voraz/q_corta", m)
		return
	m.chg_t["vz_q"] = t
	m.cd["q"] = float(S.get("recarga", 6.0))
	if m.dash <= 0.0 and m.seq_left <= 0.0 and m.lock <= 0.0:
		g.set_sp(m, ["vz_q"], 0.5)
	var falta := float(meta(m, "vz_q_tk")) - dt
	if falta <= 0.0:
		falta += float(S.get("tick", 0.25))
		var k := lerpf(1.0, float(S.get("cresce", 2.0)), clampf(t / maxf(0.1, float(S.get("duracao", 3.0))), 0.0, 1.0))
		var bebeu := 0.0
		for alvo in no_cone(g, m):
			if _sugar(g, m, alvo, float(S.get("dano", 12.0)) * k, "q", k):
				# o primeiro alvo alimenta cheio, os outros somam menos
				bebeu += 1.0 if bebeu == 0.0 else float(S.get("cura_outros", 0.4))
		_beber(g, m, m.maxhp * float(S.get("cura", 0.01)) * k * bebeu)
	m.set_meta("vz_q_tk", falta)


# um pulso de dreno num inimigo. true = tirou vida dele
static func _sugar(g, m, alvo, dano: float, src: String, escala: float) -> bool:
	var r: Dictionary = g.dmg(alvo, dano, m, {"src": src, "dot": true, "sem_flash": true, "snd": "", "escala_mult": escala})
	if float(r.get("aplicado", 0.0)) <= 0.0:
		return false
	g.fx.skill_acerto("voraz/" + src, m, alvo)
	return true


# ---- E: Oferenda
static func e_oferenda(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	var pago := _pagar(g, m)
	m.cd["e"] = S.get("recarga", 2.5)
	m.lock = 0.2
	m.lmv = 0.6
	g.set_sp(m, ["vz_e"], 0.4)
	var p: Vector2 = g.cur(m, S.get("alcance", 230.0))
	g.add_area({"o": m, "src": "e", "k": "c", "x": p.x, "y": p.y, "r": S.get("raio", 85.0), "delay": S.get("atraso", 0.25),
		"dmg": S.get("dano", 80.0), "col": COL, "efx": "voraz/e", "vz_pago": pago, "cb": _oferenda_cai})


static func _oferenda_cai(g, a: Dictionary) -> void:
	var m = a["o"]
	var S: Dictionary = g.sk(m, "e")
	var feriu := false
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			var r: Dictionary = g.dmg(t, a["dmg"], m, {"src": "e", "snd": ""})
			g.fx.skill_acerto("voraz/e", m, t)
			feriu = feriu or float(r.get("aplicado", 0.0)) > 0.0
	for o in g.P:
		if o != m and o.team == m.team and o.hp > 0.0 and not o.dummy and g.in_shape(a, o.x, o.y, g.corpo(o)):
			_curar_aliado(g, m, o, o.maxhp * float(S.get("cura_aliado", 0.07)))
			g.fx.skill("voraz/cura", o)
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = float(w["hp"]) - float(a["dmg"])
	if feriu:
		_beber(g, m, float(a["vz_pago"]) * float(S.get("devolve", 0.6)))


# ---- SHIFT: Revoada
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var vel: float = S.get("velocidade", 620.0)
	m.dash = S.get("duracao", 0.3)
	m.dvx = cos(a) * vel
	m.dvy = sin(a) * vel
	m.steer = true
	m.pushed = true
	m.inv = maxf(m.inv, float(S.get("invulneravel", 0.3)))
	if not drenando(m):
		m.f = a   # drenando, a mira do cone não vira com o voo
	g.fx.skill("voraz/shift", m, {"angulo": a, "saida": m.dash})


# ---- R: Ascensão Voraz
static func r_ascensao(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.chg_t["vz_r"] = float(S.get("duracao", 5.0))
	m.chg_t["vz_ac"] = 0.0
	m.set_meta("vz_r_tk", 0.0)
	m.set_meta("vz_r_uso", 0.0)
	m.set_meta("vz_r_so", 0.0)
	m.lock = 0.35
	m.lmv = 0.5
	g.set_sp(m, ["vz_r"], 0.8)
	g.fx.skill("voraz/r", m, {"raio_px": S.get("raio", 180.0)})
	g.sfx.play("ultcast")


static func _passo_r(g, m, dt: float) -> void:
	if not na_ult(m):
		return
	var S: Dictionary = g.sk(m, "r")
	var uso := float(meta(m, "vz_r_uso")) + dt
	m.set_meta("vz_r_uso", uso)
	m.chg_t["vz_r"] = maxf(0.0, tempo(m, "vz_r") - dt)
	var alvos := em_volta(g, m)
	var so := 0.0 if not alvos.is_empty() else float(meta(m, "vz_r_so")) + dt
	m.set_meta("vz_r_so", so)
	if tempo(m, "vz_r") <= 0.0 or so >= float(S.get("acaba_sozinho", 2.0)):
		_soltar_ult(g, m)
		return
	if m.stun > 0.0 or m.frz > 0.0:
		return   # atordoado: o tempo corre, o dreno para
	var falta := float(meta(m, "vz_r_tk")) - dt
	if falta <= 0.0:
		var tick := float(S.get("tick", 0.25))
		falta += tick
		var pegos := 0
		for alvo in alvos:
			var antes: float = alvo.hp
			if _sugar(g, m, alvo, float(S.get("dano", 14.0)), "r", 1.0):
				pegos += 1
				m.chg_t["vz_ac"] = tempo(m, "vz_ac") + maxf(0.0, antes - maxf(0.0, alvo.hp))
		if pegos > 0:
			# cada inimigo drenado estica a transformação, até o teto do tempo total
			var teto := maxf(0.0, float(S.get("duracao_max", 10.0)) - uso)
			m.chg_t["vz_r"] = maxf(tempo(m, "vz_r"), minf(teto, tempo(m, "vz_r") + float(S.get("estica", 0.35)) * tick * pegos))
			var time := aliados_na_ult(g, m)
			var cura := minf(float(S.get("cura_max", 0.06)), float(S.get("cura", 0.03)) * pegos) * tick
			if time.is_empty():
				_beber(g, m, m.maxhp * cura * float(S.get("cura_sozinho", 1.3)))   # a parte do time volta para ele
			else:
				_beber(g, m, m.maxhp * cura)
				for o in time:
					_curar_aliado(g, m, o, o.maxhp * cura * float(S.get("cura_aliado", 0.7)))
	m.set_meta("vz_r_tk", falta)


# solta o que bebeu: fere em volta e dá o último pulso de cura
static func _soltar_ult(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	var acumulado := tempo(m, "vz_ac")
	m.chg_t["vz_r"] = 0.0
	m.chg_t["vz_ac"] = 0.0
	g.set_sp(m, ["vz_e"], 0.4)
	g.fx.skill("voraz/r_fim", m, {"raio_px": S.get("raio", 180.0)})
	var forca := clampf(acumulado / maxf(1.0, float(S.get("acumulo_cheio", 600.0))), 0.0, 1.0)
	for t in em_volta(g, m):
		g.dmg(t, lerpf(float(S.get("dano_final_min", 40.0)), float(S.get("dano_final", 180.0)), forca), m, {"src": "r", "snd": "hit"})
	var cura := float(S.get("cura_final", 0.1)) * forca
	_beber(g, m, m.maxhp * cura)
	for o in aliados_na_ult(g, m):
		_curar_aliado(g, m, o, o.maxhp * cura)
		g.fx.skill("voraz/cura", o)


# ---------------------------------------------------------------- bot
## A tecla segurada do bot, todo quadro (nucleo/bot.gd): segura enquanto alguém está no cone.
static func bot_segura(g, m) -> bool:
	return drenando(m) and (tempo(m, "vz_q") < 0.5 or not no_cone(g, m).is_empty())
