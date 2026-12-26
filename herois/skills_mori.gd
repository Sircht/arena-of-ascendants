extends RefCounted
# MORI, o Coveiro que Não Enterra Ninguém. Tanque de suporte: segura golpe com o escudo de caixão,
# cura devagar com lírios e divide a dor dos outros pela lanterna. Sozinho, a lanterna é dele mesmo.
# Os números vêm de data/balance.json -> "mori". Cura e escudo são fração da vida MÁXIMA dele ou do aliado.
#
# Passiva, Chama Teimosa: o golpe que mataria o Mori deixa ele com 1 de vida e um escudo curto. Uma carga só,
#    que ele também gasta para salvar o aliado do Elo. Volta sozinha depois de "chama_recarga" s.
# M1 Pá Fúnebre: dois golpes de pá. Acertando um herói, uma pétala cura quem está no Elo (ou ele mesmo).
# Q  Jazigo de Lírios: círculo de flores que cura o time e fere, deixa lento e prende quem passa de dash.
# E  Elo da Lanterna: mirou num aliado, parte do dano dele vem para o Mori. Mirou no chão, planta a lanterna,
#    que leva parte do dano do próprio Mori até quebrar. Um por vez.
# R  Vigília Eterna: ninguém do time cai por golpe dentro do círculo enquanto ele estiver lá.
# SHIFT Marcha Fúnebre: um passo com o escudo erguido. Segura tiro de frente e protege quem vem atrás.
#
# Visual e som de cada skill: data/efeitos_skill/mori.json. A lanterna e o fio de luz: arena3d/mori_lanterna_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem fica em m.chg_t (segundos que restam, posição em px):
#   mg guarda | mj, mj_x, mj_y Jazigo | mvc conjurando a ult | mv, mv_x, mv_y Vigília |
#   ml, ml_x, ml_y, ml_v (vida) lanterna no chão | mchama_ate = g.gtime em que a Chama volta
# Aliado do Elo: m.mori_elo. Em "meta", só no anfitrião: mori_area_r, mori_salvos, mori_dash_preso, mori_bloqueou.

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


static func tem_lanterna(m) -> bool:
	return m.cls == "mori" and tempo(m, "ml") > 0.0


static func chama_pronta(g, m) -> bool:
	return m.cls == "mori" and g.gtime >= tempo(m, "mchama_ate")


## Fração da Chama Teimosa que já voltou (1 = pronta), para o anel da passiva no HUD.
static func chama_fracao(g, m) -> float:
	var total := maxf(1.0, float(g.sk(m, "b").get("chama_recarga", 90.0)))
	return clampf(1.0 - (tempo(m, "mchama_ate") - g.gtime) / total, 0.0, 1.0)


static func _dentro(o, x: float, y: float, r: float) -> bool:
	return Vector2(o.x - x, o.y - y).length() <= r


static func aliados(g, m, com_ele := true) -> Array:
	return g.P.filter(func(o): return o.team == m.team and o.hp > 0.0 and not o.dummy and (com_ele or o != m))


static func fala(m, texto: String) -> void:
	m.say = texto
	m.say_t = 1.8


# barra da ult: bloquear, dividir dano e curar aliado também enchem
static func _ganha_ult(g, m, valor: float) -> void:
	m.ult = minf(100.0, m.ult + maxf(0.0, valor) * float(g.sk(m, "r").get("ult_por_protecao", 0.02)))


static func _escudo(g, t, valor: float, dur: float) -> void:
	if valor > t.escudo:
		g.escudar(t, valor)
	t.escudo_t = maxf(t.escudo_t, dur)


static func _curar(g, m, t, valor: float) -> void:
	var antes: float = t.hp
	g.curar(t, valor)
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
			m.chg_t[k] = maxf(0.0, tempo(m, k) - dt)
	var travado: bool = m.stun > 0.0 or m.frz > 0.0
	if travado:
		m.chg_t["mg"] = 0.0
	if bool(meta(m, "mori_dar_escudo", false)):
		m.set_meta("mori_dar_escudo", false)
		var S: Dictionary = g.sk(m, "s")
		_escudo(g, m, m.maxhp * float(S.get("escudo", 0.05)), S.get("escudo_duracao", 2.0))
	_passo_jazigo(g, m, dt)
	_passo_vigilia(g, m, dt, travado)
	_passo_elo(g, m)
	if tem_lanterna(m) and not _dentro(m, tempo(m, "ml_x"), tempo(m, "ml_y"), float(g.sk(m, "e").get("alcance_quebra", 340.0))):
		_apagar_lanterna(g, m)


# caído: solta tudo que depende dele estar de pé (a recarga da Chama continua correndo)
static func caido(g, m) -> void:
	if tempo(m, "mv") > 0.0 or tempo(m, "mvc") > 0.0:
		_encerrar_vigilia(g, m, false)
	if tem_lanterna(m):
		_apagar_lanterna(g, m)
	m.mori_elo = null
	for k in ["mg", "mj"]:
		if m.chg_t.has(k):
			m.chg_t[k] = 0.0


# quanto ele anda com o escudo erguido ou segurando a Vigília (main.gd andar)
static func fator_andar(g, m) -> float:
	if em_vigilia(m):
		return 1.0 - float(g.sk(m, "r").get("lentidao_propria", 0.4))
	if guardando(m):
		return float(g.sk(m, "s").get("andar_guardando", 0.75))
	return 1.0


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
	m.chg_t["mg"] = 0.0   # atacar baixa o escudo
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
	if m.mori_elo != null and m.mori_elo.hp > 0.0:
		alvo = m.mori_elo
		fracao = S.get("petala_aliado", 0.008)
	elif tem_lanterna(m):
		fracao = S.get("petala_lanterna", 0.005)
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
		fala(m, "Fica atrás de mim, por favor.")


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
		if not guardando(m) or m.team == p["o"].team:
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
	m.chg_t["mg"] = 0.0
	m.lock = atraso + 0.15
	m.lmv = 0.3
	g.set_sp(m, ["q"], m.lock)
	m.chg_t["mj"] = atraso + dur
	m.chg_t["mj_x"] = m.x
	m.chg_t["mj_y"] = m.y
	m.set_meta("mori_dash_preso", false)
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
	for o in aliados(g, m):
		if _dentro(o, x, y, r):
			_curar(g, m, o, o.maxhp * float(S.get("cura", 0.01) if o == m else S.get("cura_aliado", 0.015)) * dt)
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
## O aliado debaixo da mira (null = ninguém: a lanterna vai para o chão). Também usado pelo desenho da mira.
static func aliado_na_mira(g, m):
	var melhor = null
	var md: float = g.sk(m, "e").get("raio_mira", 60.0)
	for o in aliados(g, m, false):
		var d := Vector2(o.x - m.ax, o.y - m.ay).length()
		if d < md:
			md = d
			melhor = o
	return melhor


static func e_elo(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	var alvo = aliado_na_mira(g, m)
	if alvo != null:
		if alvo == m.mori_elo:
			return
		if not _dentro(alvo, m.x, m.y, float(S.get("alcance_elo", 260.0))):
			if g.gtime >= float(meta(m, "mori_aviso", 0.0)):
				m.set_meta("mori_aviso", g.gtime + 0.6)
				g.ft(m, "LONGE DEMAIS", Color(0.85, 0.85, 0.85), 14, 0.6)
			return
	m.chg_t["mg"] = 0.0
	m.lock = 0.3
	m.lmv = 0.6
	g.set_sp(m, ["e"], 0.42)
	if alvo != null:
		if tem_lanterna(m):
			_apagar_lanterna(g, m)
		m.mori_elo = alvo
		m.cd["e"] = S.get("recarga_entre", 2.0)
		g.fx.skill("mori/elo", alvo)
		fala(m, "Eu aguento por você.")
		return
	m.mori_elo = null
	m.cd["e"] = S.get("recarga", 14.0)
	var p: Vector2 = g.cur(m, S.get("alcance", 160.0))
	m.chg_t["ml"] = float(S.get("duracao", 4.0))
	m.chg_t["ml_x"] = p.x
	m.chg_t["ml_y"] = p.y
	m.chg_t["ml_v"] = m.maxhp * float(S.get("vida_lanterna", 0.08))
	g.fx.skill("mori/lanterna", m, {"x": p.x, "y": p.y})


static func _soltar_elo(g, m, recarga: float) -> void:
	if m.mori_elo != null:
		g.fx.skill("mori/elo_quebra", m.mori_elo)
	m.mori_elo = null
	m.cd["e"] = maxf(m.cd["e"], recarga)


static func _passo_elo(g, m) -> void:
	var o = m.mori_elo
	if o == null:
		return
	var S: Dictionary = g.sk(m, "e")
	if o.hp <= 0.0 or not g.P.has(o) or not _dentro(o, m.x, m.y, float(S.get("alcance_quebra", 340.0))):
		_soltar_elo(g, m, S.get("recarga_quebra", 8.0))


static func _apagar_lanterna(g, m) -> void:
	m.chg_t["ml"] = 0.0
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
		"tick": S.get("tick", 0.5), "slow": S.get("lentidao", 0.6), "slow_forca": S.get("lentidao_forca", 0.35), "col": COL, "efx": "mori/r"}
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
	if tempo(m, "mv") <= 0.0 or not na_vigilia(g, m, m):
		_encerrar_vigilia(g, m, true)
		return
	for o in aliados(g, m):
		if na_vigilia(g, m, o):
			_curar(g, m, o, o.maxhp * float(S.get("cura", 0.025) if o == m else S.get("cura_aliado", 0.03)) * dt)


static func na_vigilia(g, m, o) -> bool:
	return _dentro(o, tempo(m, "mv_x"), tempo(m, "mv_y"), float(g.sk(m, "r").get("raio", 170.0)))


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
	# quem a vela segurou em pé ganha um escudo para sair de lá
	for o in meta(m, "mori_salvos", []):
		if o.hp > 0.0:
			_escudo(g, o, m.maxhp * float(S.get("escudo", 0.12)), S.get("escudo_duracao", 2.5))
	for t in g.enemies(m):
		if na_vigilia(g, m, t) and t.armor <= 0.0 and not t.na_base:
			var fora := atan2(t.y - tempo(m, "mv_y"), t.x - tempo(m, "mv_x"))
			t.kx += cos(fora) * float(S.get("empurrao", 420.0))
			t.ky += sin(fora) * float(S.get("empurrao", 420.0))


# ---------------------------------------------------------------- ganchos do combate (combate/combate.gd)
## Antes dos escudos: Vigília enfraquece quem bate de dentro dela, e a guarda segura o golpe de frente.
static func reduzir(g, t, s, n: float, src: String) -> float:
	if s == null or n <= 0.0 or src in SEM_SALVAR:
		return n
	for m in g.P:
		if em_vigilia(m) and m.team != s.team and na_vigilia(g, m, s):
			n *= 1.0 - float(g.sk(m, "r").get("reducao_dano", 0.3))
			break
	if guardando(t) and _de_frente(g, t, s.x, s.y):
		var segura := n * float(g.sk(t, "s").get("reducao_dano", 0.6))
		_segurou(g, t, segura)
		n -= segura
	return n


## Depois dos escudos: parte do dano vai para o Mori do Elo ou para a lanterna no chão. Devolve o que sobra.
static func dividir(g, t, n: float, src: String) -> float:
	if n <= 0.0 or t.dummy or src in SEM_SALVAR:
		return n
	if tem_lanterna(t):
		var parte := minf(n * float(g.sk(t, "e").get("divide_lanterna", 0.35)), tempo(t, "ml_v"))
		_ferir_lanterna(g, t, parte)
		return n - parte
	for m in g.P:
		if m.cls != "mori" or m.mori_elo != t or m.hp <= 0.0:
			continue
		var S: Dictionary = g.sk(m, "e")
		var vem := n * float(S.get("divide_aliado", 0.25))
		var paga := vem * float(S.get("divide_paga", 0.7))
		if m.hp - paga < 1.0:
			_soltar_elo(g, m, S.get("recarga_quebra", 8.0))   # o Elo nunca mata o Mori: antes disso ele solta
			return n
		var no_escudo := minf(m.escudo, paga)
		m.escudo -= no_escudo
		m.hp -= paga - no_escudo
		g.boletim.somar(g, m, "abs", vem)
		_ganha_ult(g, m, vem)
		return n - vem
	return n


## Golpe fatal: Vigília, depois a Chama no aliado do Elo, depois a Chama no próprio Mori. true = ficou de pé.
static func segurar(g, t, src: String) -> bool:
	if t.dummy or src in SEM_SALVAR:
		return false
	for m in g.P:
		if m.cls == "mori" and tempo(m, "mv") > 0.0 and m.team == t.team and na_vigilia(g, m, t):   # sem olhar a vida: pode ser ele mesmo caindo
			t.hp = 1.0
			var salvos: Array = meta(m, "mori_salvos", [])
			if not salvos.has(t):
				salvos.append(t)
				m.set_meta("mori_salvos", salvos)
				g.fx.skill("mori/salvo", t)
				g.ft(t, "HOJE NÃO!", COL, 18, 0.9)
			return true
	for m in g.P:
		if m.cls == "mori" and m.hp > 0.0 and m != t and m.mori_elo == t and chama_pronta(g, m):
			var E: Dictionary = g.sk(m, "e")
			_gastar_chama(g, m)
			t.hp = 1.0
			_escudo(g, t, m.maxhp * float(E.get("escudo", 0.08)), E.get("escudo_duracao", 2.0))
			m.hp = maxf(1.0, m.hp * (1.0 - float(E.get("custo_salvar", 0.15))))
			_soltar_elo(g, m, E.get("recarga_salvar", 18.0))
			g.fx.skill("mori/salvo", t)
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
		fala(t, "Eu não quero ir.")
		return true
	return false


static func _gastar_chama(g, m) -> void:
	m.chg_t["mchama_ate"] = g.gtime + float(g.sk(m, "b").get("chama_recarga", 90.0))
