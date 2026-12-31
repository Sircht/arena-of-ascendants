extends RefCounted
# MORI, o Coveiro que Não Enterra Ninguém. Tanque de suporte: segura golpe com o escudo de caixão,
# cura devagar com lírios e divide a dor dos outros pela lanterna. Sozinho, a lanterna é dele mesmo.
# Os números vêm de data/balance.json -> "mori". Cura e escudo são fração da vida MÁXIMA dele ou do aliado.
#
# Passiva, Chama Teimosa: o golpe que mataria o Mori deixa ele com 1 de vida e um escudo curto. Uma carga só,
#    que ele também gasta para salvar um aliado do Elo. Volta sozinha depois de "chama_recarga" s.
# M1 Pá Fúnebre: dois golpes de pá. Acertando um herói, uma pétala cura o mais ferido do Elo (ou ele mesmo).
# Q  Jazigo de Lírios: círculo de flores que cura o time e fere, deixa lento e prende quem passa de dash.
# E  Elo da Lanterna: liga na hora os aliados por perto. O elo acompanha cada um, cura aos poucos e divide por igual
#    o dano que qualquer ligado leva; arrebenta em quem se afasta. E de novo puxa o Mori até um ligado, uma vez.
#    Sem aliado por perto ele planta a lanterna no chão: ela leva parte do dano dele até quebrar, e o E puxa até ela.
#    A recarga só começa quando o elo ou a lanterna acaba: o botão fica aceso enquanto dá para ir.
# R  Vigília Eterna: ninguém cai por golpe dentro do círculo, nem inimigo. Quem chega ao piso de vida não leva dano
#    nem recebe cura até as velas apagarem. No fim, cura o Mori e os aliados que ficaram.
# SHIFT Marcha Fúnebre: avança com o escudo erguido e atropela (o dano da batida está em main.gd -> upd).
#    Segura tiro de frente e protege quem vem atrás. Atacar não baixa o escudo; a ult e atordoar, sim.
#
# Visual e som de cada skill: data/efeitos_skill/mori.json. A lanterna e o fio de luz: arena3d/mori_lanterna_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem fica em m.chg_t (segundos que restam, posição em px):
#   mg guarda | mj, mj_x, mj_y Jazigo | mvc conjurando a ult | mv, mv_x, mv_y Vigília |
#   ml tempo do E | ml_n quem está no elo, um bit por vaga do time (0 = lanterna no chão) | ml_x, ml_y, ml_v (vida) lanterna
#   mchama_ate = g.gtime em que a Chama volta
# Em "meta", só no anfitrião: mori_area_r, mori_salvos, mori_dash_preso, mori_bloqueou, mori_abriu.

const COL := Color(1.0, 0.78, 0.42)          # vela
const LIRIO := Color(0.96, 0.95, 0.88)       # flor
const SEM_SALVAR := ["zona", "base", "adm"]  # dano que não é golpe: nada segura


static func meta(o, k: String, def = null):
	return o.get_meta(k) if o.has_meta(k) else def


static func tempo(m, k: String) -> float:
	return float(m.chg_t.get(k, 0.0))


static func guardando(m) -> bool:
	return m.cls == "mori" and m.hp > 0.0 and tempo(m, "mg") > 0.0


static func em_vigilia(m) -> bool:
	return m.cls == "mori" and m.hp > 0.0 and tempo(m, "mv") > 0.0


## E em curso, com elo ou com a lanterna no chão.
static func elo_aceso(m) -> bool:
	return m.cls == "mori" and tempo(m, "ml") > 0.0


## A lanterna está plantada no chão (E usado sem aliado por perto).
static func tem_lanterna(m) -> bool:
	return elo_aceso(m) and int(tempo(m, "ml_n")) == 0


static func chama_pronta(g, m) -> bool:
	return m.cls == "mori" and g.gtime >= tempo(m, "mchama_ate")


## Fração da Chama Teimosa que já voltou (1 = pronta), para o anel da passiva no HUD.
static func chama_fracao(g, m) -> float:
	var total := maxf(1.0, float(g.sk(m, "b").get("chama_recarga", 90.0)))
	return clampf(1.0 - (tempo(m, "mchama_ate") - g.gtime) / total, 0.0, 1.0)


static func _dentro(o, x: float, y: float, r: float) -> bool:
	return Vector2(o.x - x, o.y - y).length() <= r


static func aliados(g, m, com_ele := true) -> Array:
	return g.P.filter(func(o): return o.team == m.team and o.hp > 0.0 and o.no_plano(m) and not g.DOJO.so_alvo(g, o) and (com_ele or o != m))


# barra da ult: bloquear, dividir dano e curar aliado também enchem
static func _ganha_ult(g, m, valor: float) -> void:
	m.ult = minf(100.0, m.ult + maxf(0.0, valor) * float(g.sk(m, "r").get("ult_por_protecao", 0.02)))


static func _escudo(g, t, valor: float, dur: float) -> void:
	if valor > t.escudo:
		g.escudar(t, valor)
	t.escudo_t = maxf(t.escudo_t, dur)


static func _curar(g, m, t, valor: float, intervalo_fx := -1.0) -> void:
	var antes: float = t.hp
	g.curar(t, valor, false, intervalo_fx)
	if t != m:
		_ganha_ult(g, m, t.hp - antes)


static func act(g, m) -> void:
	if tempo(m, "mvc") > 0.0:
		return
	if m.pr and g.ult_ready(m) and not em_vigilia(m):
		r_vigilia(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_jazigo(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_elo(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---- todo passo da simulação, mesmo atordoado
static func passo(g, m, dt: float) -> void:
	for k in ["mg", "mj", "ml"]:
		if m.chg_t.has(k):
			var antes := tempo(m, k)
			m.chg_t[k] = maxf(0.0, antes - dt)
			if k == "ml" and antes > 0.0 and m.chg_t[k] <= 0.0:
				m.cd["e"] = maxf(m.cd["e"], float(g.sk(m, "e").get("recarga", 8.0)))   # apagou sozinha
	var travado: bool = m.stun > 0.0 or m.frz > 0.0
	if travado:
		m.chg_t["mg"] = 0.0
	elif guardando(m) and m.lock <= 0.0 and m.seq_left <= 0.0:
		g.set_sp(m, ["guarda"], tempo(m, "mg"))   # depois de um golpe, volta a erguer a tampa
	if bool(meta(m, "mori_dar_escudo", false)):
		m.set_meta("mori_dar_escudo", false)
		var S: Dictionary = g.sk(m, "s")
		_escudo(g, m, m.maxhp * float(S.get("escudo", 0.05)), S.get("escudo_duracao", 2.0))
	_passo_elo(g, m, dt)
	_passo_jazigo(g, m, dt)
	_passo_vigilia(g, m, dt, travado)


# caído: solta tudo que depende dele estar de pé (a recarga da Chama continua correndo)
static func caido(g, m) -> void:
	if tempo(m, "mv") > 0.0 or tempo(m, "mvc") > 0.0:
		_encerrar_vigilia(g, m, false)
	if elo_aceso(m):
		_apagar_lanterna(g, m)
	for k in ["mg", "mj"]:
		if m.chg_t.has(k):
			m.chg_t[k] = 0.0


# quanto ele anda com o escudo erguido e pisando no próprio jardim (main.gd andar)
static func fator_andar(g, m) -> float:
	var f := 1.0 + float(g.sk(m, "q").get("andar_no_jardim", 0.2)) if no_jardim(g, m) else 1.0
	if guardando(m):
		f *= float(g.sk(m, "s").get("andar_guardando", 1.0))
	return f


static func no_jardim(g, m) -> bool:
	var S: Dictionary = g.sk(m, "q")
	var resta := tempo(m, "mj")
	return resta > 0.0 and resta <= float(S.get("duracao", 4.0)) and _dentro(m, tempo(m, "mj_x"), tempo(m, "mj_y"), float(S.get("raio", 120.0)))


# cura recebida enquanto o escudo da Chama dura (main.gd curar)
static func fator_cura(g, m) -> float:
	return 1.0 + float(g.sk(m, "b").get("chama_cura_extra", 0.5)) if g.gtime < tempo(m, "mchama_cura_ate") else 1.0


# ---- M1: Pá Fúnebre
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var segundo: bool = m.combo % 2 == 1
	m.combo = (m.combo + 1) % 2
	m.combo_t = 1.2
	m.cd["b"] = float(S.get("recarga_final", 0.65) if segundo else S.get("recarga", 0.48))
	m.lock = m.cd["b"] * 0.85
	m.lmv = S.get("velocidade_atirando", 0.5)
	g.set_sp(m, ["pa2"] if segundo else ["pa1"], m.cd["b"])
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": S.get("raio_final", 92.0) if segundo else S.get("raio", 78.0),
		"arc": deg_to_rad(S.get("arco_final", 150.0) if segundo else S.get("arco", 130.0)),
		"delay": S.get("atraso_final", 0.25) if segundo else S.get("atraso", 0.17),
		"dmg": S.get("dano_final", 105.0) if segundo else S.get("dano", 70.0),
		"kb": S.get("empurrao_final", 140.0) if segundo else S.get("empurrao", 0.0),
		"col": LIRIO, "efx": "mori/pa2" if segundo else "mori/pa1", "cb": _pa_bate})


static func _pa_bate(g, a: Dictionary) -> void:
	var m = a["o"]
	var pegou := false
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			var r: Dictionary = g.dmg(t, a["dmg"], m, {"src": "b", "kb": a["kb"], "ka": atan2(t.y - a["y"], t.x - a["x"]), "snd": ""})
			g.fx.skill_acerto(str(a.get("efx", "")), m, t)
			pegou = pegou or float(r.get("aplicado", 0.0)) > 0.0
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = float(w["hp"]) - float(a["dmg"])
	if pegou:
		_petala(g, m)


# a pétala que sai do golpe: uma por golpe, mesmo acertando vários
static func _petala(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	var alvo = m
	var fracao: float = S.get("petala", 0.0025)
	if elo_aceso(m):
		fracao = S.get("petala_lanterna", 0.01)
		for o in ligados(g, m):
			if o.hp / o.maxhp < alvo.hp / alvo.maxhp:
				alvo = o
		if alvo != m:
			fracao = S.get("petala_aliado", 0.012)
	_curar(g, m, alvo, alvo.maxhp * fracao)
	g.fx.skill("mori/petala", alvo)


# ---- SHIFT: Marcha Fúnebre
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var vel: float = S.get("velocidade", 500.0)
	m.dash = S.get("duracao", 0.22)
	m.dvx = cos(a) * vel
	m.dvy = sin(a) * vel
	m.steer = false
	m.f = a
	var dur: float = S.get("guarda_duracao", 1.2)
	m.chg_t["mg"] = dur
	m.set_meta("mori_bloqueou", false)
	g.set_sp(m, ["guarda"], dur)
	g.fx.skill("mori/shift", m, {"angulo": a, "saida": dur})
	# quem vem logo atrás ganha escudo: só o aliado mais perto
	var perto = null
	var melhor: float = S.get("alcance_aliado", 170.0)
	for o in aliados(g, m, false):
		var v := Vector2(o.x - m.x, o.y - m.y)
		if v.length() <= melhor and absf(g.adiff(v.angle(), a)) > PI * 0.5:
			melhor = v.length()
			perto = o
	if perto != null:
		_escudo(g, perto, m.maxhp * float(S.get("escudo", 0.05)), S.get("escudo_duracao", 2.0))
		g.fx.skill("mori/escudo", perto)


static func _de_frente(g, m, x: float, y: float) -> bool:
	return absf(g.adiff(atan2(y - m.y, x - m.x), m.f)) <= deg_to_rad(float(g.sk(m, "s").get("arco", 150.0))) * 0.5


# segurou qualquer coisa: ele mesmo ganha o escudo, uma vez por uso
static func _segurou(g, m, valor: float) -> void:
	_ganha_ult(g, m, valor)
	g.fx.skill("mori/guarda_segura", m)
	if bool(meta(m, "mori_bloqueou", false)):
		return
	m.set_meta("mori_bloqueou", true)
	m.set_meta("mori_dar_escudo", true)   # entra no próximo passo: não absorve o golpe que o gerou


## Tiro inimigo que chega de frente no escudo erguido some (main.gd step_proj). Devolve true se segurou.
static func barra_tiro(g, p: Dictionary, ox: float, oy: float) -> bool:
	for m in g.P:
		if not guardando(m) or m.team == p["o"].team or not m.no_plano(p["o"]):
			continue
		if g.distancia_segmento(m.x, m.y, ox, oy, p["x"], p["y"]) >= p["r"] + g.corpo(m) + 10.0:
			continue
		# de onde o tiro vem, e não onde ele está: tiro rápido pode já ter passado do corpo
		if _de_frente(g, m, m.x - p["vx"], m.y - p["vy"]):
			p["dead"] = true
			_segurou(g, m, p["dmg"])
			return true
	return false


# ---- Q: Jazigo de Lírios
static func q_jazigo(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var atraso: float = S.get("atraso", 0.3)
	var dur: float = S.get("duracao", 4.0)
	m.cd["q"] = S.get("recarga", 10.0)
	m.lock = atraso + 0.15
	m.lmv = 0.3
	g.set_sp(m, ["q"], m.lock)
	m.chg_t["mj"] = atraso + dur
	m.chg_t["mj_x"] = m.x
	m.chg_t["mj_y"] = m.y
	m.set_meta("mori_dash_preso", false)
	m.set_meta("mori_abriu", false)
	g.add_area({"o": m, "src": "q", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 120.0), "delay": atraso, "dur": dur,
		"tick": S.get("tick", 0.5), "dmg": S.get("dano", 8.0), "slow": S.get("lentidao", 0.6),
		"slow_forca": S.get("lentidao_forca", 0.3), "col": LIRIO, "efx": "mori/q"})


static func _passo_jazigo(g, m, dt: float) -> void:
	var S: Dictionary = g.sk(m, "q")
	var resta := tempo(m, "mj")
	if resta <= 0.0 or resta > float(S.get("duracao", 4.0)):
		return
	var x := tempo(m, "mj_x")
	var y := tempo(m, "mj_y")
	var r: float = S.get("raio", 120.0)
	if not bool(meta(m, "mori_abriu", true)):   # o jardim rompe o chão: golpe único em quem está em cima
		m.set_meta("mori_abriu", true)
		for t in g.enemies(m):
			if _dentro(t, x, y, r + g.corpo(t)):
				g.dmg(t, float(S.get("dano_abre", 110.0)), m, {"src": "q", "snd": ""})
	for o in aliados(g, m):
		if _dentro(o, x, y, r):
			_curar(g, m, o, o.maxhp * float(S.get("cura", 0.01) if o == m else S.get("cura_aliado", 0.015)) * dt, dt)
	if bool(meta(m, "mori_dash_preso", false)):
		return
	for t in g.enemies(m):
		if t.dash > 0.0 and t.imm <= 0.0 and not t.na_base and _dentro(t, x, y, r):
			m.set_meta("mori_dash_preso", true)
			t.dash = 0.0
			t.dvx = 0.0
			t.dvy = 0.0
			g.cc(t, "root", S.get("prende", 0.8), m)
			g.fx.skill_acerto("mori/raiz", m, t)
			return


# ---- E: Elo da Lanterna
## Quem está ligado ao Mori `m` agora, ele incluído. Com a lanterna no chão é só ele, enquanto estiver na luz.
static func ligados(g, m) -> Array:
	return aliados(g, m).filter(func(o): return no_elo(g, m, o)) if m.hp > 0.0 else []


## Sem olhar a vida de `o`: quem pergunta pode estar caindo agora.
static func no_elo(g, m, o) -> bool:
	if not elo_aceso(m) or o.team != m.team or not o.no_plano(m):
		return false
	if tem_lanterna(m):
		return o == m and _dentro(m, tempo(m, "ml_x"), tempo(m, "ml_y"), float(g.sk(m, "e").get("raio", 200.0)))
	return o == m or (int(tempo(m, "ml_n")) & (1 << o.slot)) != 0


## Aliados que o E ligaria se saísse agora.
static func ao_alcance_do_elo(g, m) -> Array:
	return aliados(g, m, false).filter(func(o): return _dentro(o, m.x, m.y, float(g.sk(m, "e").get("raio", 200.0))))


## Mira do E (main.gd draw_aim): em volta dele com aliado por perto, no chão quando sozinho, nada no segundo toque.
static func indicador_do_elo(g, m, padrao: String) -> String:
	if elo_aceso(m):
		return "nenhum"
	return padrao if ao_alcance_do_elo(g, m).is_empty() else "em_volta"


static func e_elo(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	if elo_aceso(m):
		_puxar(g, m)
		return
	m.lock = 0.3
	m.lmv = 0.6
	g.set_sp(m, ["e"], 0.42)
	m.cd["e"] = S.get("recarga_puxar", 0.5)
	m.chg_t["ml"] = float(S.get("duracao", 6.0))
	var grupo := ao_alcance_do_elo(g, m)
	var bits := 0
	for o in grupo:
		bits |= 1 << o.slot
		g.fx.skill("mori/elo", o)
	m.chg_t["ml_n"] = float(bits)
	if bits != 0:
		g.fx.skill("mori/elo", m)
		return
	var p: Vector2 = g.cur(m, S.get("alcance", 220.0))
	m.chg_t["ml_x"] = p.x
	m.chg_t["ml_y"] = p.y
	m.chg_t["ml_v"] = m.maxhp * float(S.get("vida_lanterna", 0.2))
	g.fx.skill("mori/lanterna", m, {"x": p.x, "y": p.y})


# o elo cura aos poucos e arrebenta em quem caiu ou se afastou; sem ninguém ligado, acaba
static func _passo_elo(g, m, dt: float) -> void:
	if not elo_aceso(m) or tem_lanterna(m):
		return
	var S: Dictionary = g.sk(m, "e")
	var bits := int(tempo(m, "ml_n"))
	for o in g.P:
		if o == m or o.team != m.team or (bits & (1 << o.slot)) == 0:
			continue
		if o.hp <= 0.0 or not o.no_plano(m) or not _dentro(o, m.x, m.y, float(S.get("alcance_quebra", 320.0))):
			bits &= ~(1 << o.slot)
			g.fx.skill("mori/elo_quebra", o)
		else:
			_curar(g, m, o, o.maxhp * float(S.get("cura_aliado", 0.015)) * dt, dt)
	if bits == 0:
		_apagar_lanterna(g, m)
		return
	m.chg_t["ml_n"] = float(bits)
	_curar(g, m, m, m.maxhp * float(S.get("cura", 0.01)) * dt, dt)


# para onde o E de novo leva: a lanterna, ou ao lado do ligado mais perto da mira
static func _puxar(g, m) -> void:
	if tem_lanterna(m):
		_puxar_ate(g, m, tempo(m, "ml_x"), tempo(m, "ml_y"))
		return
	var alvo = null
	var melhor := INF
	for o in ligados(g, m):
		var falta := Vector2(o.x - m.ax, o.y - m.ay).length()
		if o != m and falta < melhor:
			melhor = falta
			alvo = o
	if alvo == null:
		return
	var v := Vector2(alvo.x - m.x, alvo.y - m.y)
	var anda := v.limit_length(maxf(0.0, v.length() - float(g.sk(m, "e").get("puxa_folga", 40.0))))
	_puxar_ate(g, m, m.x + anda.x, m.y + anda.y)


# a luz puxa o Mori: anda rápido até o ponto e chega com um escudo curto. Uma vez por uso do E, que continua aceso.
static func _puxar_ate(g, m, x: float, y: float) -> void:
	var S: Dictionary = g.sk(m, "e")
	var v := Vector2(x - m.x, y - m.y)
	if m.root > 0.0 or v.length() < 1.0:
		return
	var destino: Vector2 = g.medir_destino_dash_ate(m, Vector2(x, y))
	var anda := destino - Vector2(m.x, m.y)
	m.dash = maxf(0.05, anda.length() / maxf(1.0, float(S.get("puxa_velocidade", 850.0))))
	m.dvx = anda.x / m.dash
	m.dvy = anda.y / m.dash
	m.dash_destino_x = destino.x
	m.dash_destino_y = destino.y
	m.dash_preciso = not m.bot
	m.steer = false
	m.pushed = true   # quem está no caminho não leva a batida da Marcha
	m.cd["e"] = tempo(m, "ml") + float(S.get("recarga", 8.0))
	_escudo(g, m, m.maxhp * float(S.get("puxa_escudo", 0.06)), S.get("escudo_duracao", 2.0))
	g.fx.skill("mori/puxa", m)


static func _apagar_lanterna(g, m) -> void:
	m.chg_t["ml"] = 0.0
	m.cd["e"] = float(g.sk(m, "e").get("recarga", 8.0))
	if int(tempo(m, "ml_n")) == 0:
		g.fx.skill("mori/lanterna_quebra", m, {"x": tempo(m, "ml_x"), "y": tempo(m, "ml_y")})


static func _ferir_lanterna(g, m, valor: float) -> void:
	m.chg_t["ml_v"] = tempo(m, "ml_v") - valor
	if tempo(m, "ml_v") <= 0.0:
		_apagar_lanterna(g, m)


## Golpe em área de `a["o"]` que passa por cima da lanterna no chão (main.gd step_areas).
static func golpe_na_lanterna(g, a: Dictionary) -> void:
	if a["o"] == null:
		return
	for m in g.P:
		if tem_lanterna(m) and m.team != a["o"].team and g.in_shape(a, tempo(m, "ml_x"), tempo(m, "ml_y"), 12.0):
			var S: Dictionary = g.sk(a["o"], str(a["src"])) if str(a.get("src", "")) in ["b", "q", "e", "r", "s"] else {}
			_ferir_lanterna(g, m, maxf(float(a["dmg"]), float(S.get("dano", 0.0))))


## Tiro inimigo na lanterna: machuca e some, a não ser que atravesse (main.gd step_proj).
static func tiro_na_lanterna(g, p: Dictionary, ox: float, oy: float) -> bool:
	for m in g.P:
		if not tem_lanterna(m) or m.team == p["o"].team or p["hit"].has("lanterna"):
			continue
		if g.distancia_segmento(tempo(m, "ml_x"), tempo(m, "ml_y"), ox, oy, p["x"], p["y"]) < p["r"] + 12.0:
			p["hit"].append("lanterna")
			_ferir_lanterna(g, m, p["dmg"])
			if p["pierce"] <= 0:
				p["dead"] = true
				return true
	return false


# ---- R: Vigília Eterna
static func r_vigilia(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	var ergue: float = S.get("canalizacao", 0.6)
	g.spend_ult(m)
	m.chg_t["mg"] = 0.0
	m.chg_t["mvc"] = ergue
	m.chg_t["mv_x"] = m.x
	m.chg_t["mv_y"] = m.y
	m.set_meta("mori_salvos", [])
	m.lock = ergue + 0.1
	m.lmv = 0.0
	g.set_sp(m, ["ult"], ergue + 0.45)
	var a := {"o": m, "src": "r", "k": "c", "x": m.x, "y": m.y, "r": S.get("raio", 170.0), "delay": ergue, "dur": S.get("duracao", 4.0),
		"tick": S.get("tick", 0.5), "col": COL, "efx": "mori/r"}
	g.add_area(a)
	m.set_meta("mori_area_r", g.areas.back())
	g.sfx.play_voice("mori", "ult")


static func _passo_vigilia(g, m, dt: float, travado: bool) -> void:
	var S: Dictionary = g.sk(m, "r")
	if tempo(m, "mvc") > 0.0:
		if travado:
			_encerrar_vigilia(g, m, false)   # atordoar antes de a pá descer impede a ult
			return
		m.chg_t["mvc"] = maxf(0.0, tempo(m, "mvc") - dt)
		if tempo(m, "mvc") <= 0.0:
			m.chg_t["mv"] = float(S.get("duracao", 4.0))
		return
	if tempo(m, "mv") <= 0.0:
		return
	m.chg_t["mv"] = maxf(0.0, tempo(m, "mv") - dt)
	if tempo(m, "mv") <= 0.0:
		_encerrar_vigilia(g, m, true)


static func na_vigilia(g, m, o) -> bool:
	return o.no_plano(m) and _dentro(o, tempo(m, "mv_x"), tempo(m, "mv_y"), float(g.sk(m, "r").get("raio", 170.0)))


static func _encerrar_vigilia(g, m, completa: bool) -> void:
	var S: Dictionary = g.sk(m, "r")
	m.chg_t["mv"] = 0.0
	m.chg_t["mvc"] = 0.0
	var a = meta(m, "mori_area_r")
	if a is Dictionary:
		a["dead"] = true
	m.remove_meta("mori_area_r")
	if not completa:
		g.fx.skill_cancelar(m, "mori/r")
		return
	g.fx.skill("mori/r_fim", m, {"x": tempo(m, "mv_x"), "y": tempo(m, "mv_y"), "raio_px": S.get("raio", 170.0)})
	# as velas se gastam de uma vez: cura o Mori e os aliados que ficaram no círculo. Inimigo sai como estava.
	for o in aliados(g, m):
		if na_vigilia(g, m, o):
			_curar(g, m, o, o.maxhp * float(S.get("cura_final", 0.15)))
			g.fx.skill("mori/petala", o, {"variante": "nota_r"})


# menor vida a que um golpe leva `t` agora: o piso da Vigília em que ele está, de qualquer time, ou 0
static func _piso(g, t) -> float:
	for m in g.P:
		if em_vigilia(m) and na_vigilia(g, m, t):
			return t.maxhp * float(g.sk(m, "r").get("piso_vida", 0.1))
	return 0.0


## No piso da Vigília a vida não desce nem sobe (main.gd curar).
static func trava_cura(g, t) -> bool:
	var piso := _piso(g, t)
	return piso > 0.0 and t.hp <= piso + 0.01


## Quanto do golpe ainda passa em quem está na Vigília (combate.gd, antes do Elo).
static func limitar(g, t, n: float, src: String) -> float:
	if n <= 0.0 or g.DOJO.so_alvo(g, t) or src in SEM_SALVAR:
		return n
	var cabe := maxf(0.0, t.hp - _piso(g, t))
	if n <= cabe or _piso(g, t) <= 0.0:
		return n
	for m in g.P:
		if em_vigilia(m) and na_vigilia(g, m, t):
			var salvos: Array = meta(m, "mori_salvos", [])
			if not salvos.has(t):   # a vela acende uma vez em cada um que ela segura
				salvos.append(t)
				m.set_meta("mori_salvos", salvos)
				g.fx.skill("mori/salvo", t, {"variante": "nota_r"})
			break
	return cabe


# ---------------------------------------------------------------- ganchos do combate (combate/combate.gd)
## Antes dos escudos: a guarda segura o golpe de frente.
static func reduzir(g, t, s, n: float, src: String) -> float:
	if s == null or n <= 0.0 or src in SEM_SALVAR:
		return n
	if guardando(t) and _de_frente(g, t, s.x, s.y):
		var segura := n * float(g.sk(t, "s").get("reducao_dano", 0.6))
		_segurou(g, t, segura)
		n -= segura
	return n


## Depois dos escudos: quem está no Elo divide o golpe por igual com os outros ligados. Devolve a parte de quem levou.
## O que vai para os outros encolhe um pouco no caminho (divide_paga) e nunca derruba ninguém: o que não cabe volta.
static func dividir(g, t, n: float, src: String) -> float:
	if n <= 0.0 or g.DOJO.so_alvo(g, t) or src in SEM_SALVAR:
		return n
	for m in g.P:
		if m.cls != "mori" or m.team != t.team or not elo_aceso(m):
			continue
		var grupo := ligados(g, m)
		if not grupo.has(t):
			continue
		var S: Dictionary = g.sk(m, "e")
		if tem_lanterna(m):
			var parte := minf(n * float(S.get("divide_lanterna", 0.35)), tempo(t, "ml_v"))
			_ferir_lanterna(g, t, parte)
			return n - parte
		var cota := n / grupo.size()
		var fica := n
		for o in grupo:
			if o == t:
				continue
			var paga := cota * float(S.get("divide_paga", 0.8))
			if o.hp + o.escudo - paga < maxf(1.0, _piso(g, o)):
				continue
			var no_escudo := minf(o.escudo, paga)
			o.escudo -= no_escudo
			o.hp -= paga - no_escudo
			fica -= cota
		g.boletim.somar(g, m, "abs", n - fica)
		_ganha_ult(g, m, n - fica)
		return fica
	return n


## Golpe fatal: a Chama num aliado do Elo, depois a Chama no próprio Mori. true = ficou de pé.
static func segurar(g, t, src: String) -> bool:
	if g.DOJO.so_alvo(g, t) or src in SEM_SALVAR:
		return false
	for m in g.P:
		if m.cls == "mori" and m.hp > 0.0 and m != t and m.team == t.team and chama_pronta(g, m) and no_elo(g, m, t):
			var E: Dictionary = g.sk(m, "e")
			_gastar_chama(g, m)
			t.hp = 1.0
			_escudo(g, t, m.maxhp * float(E.get("escudo", 0.08)), E.get("escudo_duracao", 2.0))
			m.hp = maxf(1.0, m.hp * (1.0 - float(E.get("custo_salvar", 0.15))))
			_apagar_lanterna(g, m)
			g.fx.skill("mori/salvo", t, {"variante": "nota_e"})
			g.ft(t, "HOJE NÃO!", COL, 18, 0.9)
			return true
	if chama_pronta(g, t):
		var S: Dictionary = g.sk(t, "b")
		_gastar_chama(g, t)
		t.hp = 1.0
		var dur: float = S.get("chama_duracao", 3.0)
		t.chg_t["mchama_cura_ate"] = g.gtime + dur
		_escudo(g, t, t.maxhp * float(S.get("chama_escudo", 0.12)), dur)
		t.buff_vel_t = maxf(t.buff_vel_t, float(S.get("chama_corrida", 1.5)))
		g.set_sp(t, ["teima"], 0.5)
		g.fx.skill("mori/teima", t)
		g.ft(t, "CHAMA TEIMOSA!", COL, 18, 1.1)
		return true
	return false


static func _gastar_chama(g, m) -> void:
	m.chg_t["mchama_ate"] = g.gtime + float(g.sk(m, "b").get("chama_recarga", 90.0))
