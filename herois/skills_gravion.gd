extends RefCounted
# GRAVION, o Gume Suspenso. Assassino de lâminas: planta o campo de batalha e depois anda por ele.
# Os números vêm de data/balance.json -> "gravion".
#
# M1 Lâmina Cravada: arremessa uma lâmina que corta e fica cravada "duracao_lamina" s, até "limite" no chão.
#    Nunca faltam lâminas: passou do limite, a mais antiga sai.
# Q  Desvio: esfera que ele guia. Q de novo dobra o caminho para o mouse. Estoura e arremessa;
#    quem bate na parede ou em outro inimigo leva "dano_batida" e atordoa.
# E  Retorno: as lâminas cravadas voltam cortando. Duas ou mais no mesmo inimigo deixam a marca.
# R  Suspensão: onda guiada que ergue quem estiver na área e derruba com as seis lâminas, que ficam cravadas ali.
# SHIFT Atração: é puxado até a lâmina cravada mais perto do mouse, cortando no caminho. Sem lâmina ao alcance,
#    lança uma à frente e vai até ela. Cortar um marcado gasta a marca e zera a recarga.
#
# Visual e som: data/efeitos_skill/gravion.json. Lâminas, esfera, onda e marca: arena3d/gravion_laminas_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem (nucleo/lutador.gd):
#   gravion_laminas  lista de [x, y, ângulo, nasceu, some]; voltando no E ganha um sexto valor, a hora em que saiu
#   gravion_marca_ate e gravion_marca_de  no inimigo marcado: até quando e de quem
# As horas são g.gtime: a lista só muda quando uma lâmina entra ou sai, e não pesa na rede.
# Em "meta", só no anfitrião: gv_mao, gv_dash (corte da Atração), gv_volta (acertos do Retorno), gv_voando (arremessados).

const COL := Color(0.36, 0.55, 1.0)
const VOLTA_S := 0.34          # tempo da lâmina até a mão no Retorno
const MAX_VOANDO_S := 0.45     # por quanto tempo um arremessado ainda conta batida


static func meta(o, k: String, def = 0.0):
	return o.get_meta(k) if o.has_meta(k) else def


## Com `agora`, deixa de fora a que o Shift lançou e ainda está no ar (nasce no futuro).
static func cravadas(m, agora := INF) -> Array:
	return m.gravion_laminas.filter(func(l): return l.size() < 6 and l[3] <= agora)


static func marcado(g, m, alvo) -> bool:
	return g.gtime < alvo.gravion_marca_ate and alvo.gravion_marca_de == m


## A esfera do Q que ainda pode dobrar o caminho, ou null. Vale também no convidado (lê os projéteis do snapshot).
static func esfera(g, m):
	for p in g.proj:
		if p["o"] == m and str(p.get("src", "")) == "q" and not p["dead"] and not bool(p.get("gv_dobrou", false)):
			return p
	return null


## Lâmina que a Atração usaria agora: a cravada mais perto do mouse, dentro do alcance. [] = nenhuma.
static func lamina_do_shift(g, m) -> Array:
	var melhor := []
	var falta := INF
	var alc := float(g.sk(m, "s").get("distancia", 240.0))
	for l in cravadas(m, g.gtime):
		if Vector2(l[0] - m.x, l[1] - m.y).length() > alc:
			continue
		var d := Vector2(l[0] - m.ax, l[1] - m.ay).length()
		if d < falta:
			falta = d
			melhor = l
	return melhor


## Onde está a lâmina que volta, `t` segundos depois de sair. Mesma conta no anfitrião e no desenho.
static func na_volta(l: Array, m, t: float) -> Vector2:
	var k := clampf(t / VOLTA_S, 0.0, 1.0)
	return Vector2(l[0], l[1]).lerp(Vector2(m.x, m.y), k * k * (1.6 - 0.6 * k))


## Round novo ou queda: nenhuma lâmina fica.
static func zerar(m) -> void:
	if not m.gravion_laminas.is_empty():
		m.gravion_laminas = []
	m.gravion_marca_ate = 0.0
	m.gravion_marca_de = null
	m.set_meta("gv_pisadas", [])
	m.set_meta("gv_afiada", false)
	for k in ["gv_dash", "gv_puxa", "gv_volta", "gv_voando"]:
		m.set_meta(k, {})


static func caido(_g, m) -> void:
	if not m.gravion_laminas.is_empty():
		zerar(m)


static func cravar(g, m, x: float, y: float, ang: float) -> Array:
	var B: Dictionary = g.sk(m, "b")
	var lista: Array = m.gravion_laminas.duplicate()
	var hora: float = g.gtime
	while lista.any(func(o): return absf(o[3] - hora) < 0.0005):
		hora += 0.001   # a hora em que nasceu também é o nome da lâmina: nunca repete (as seis da ult nascem juntas)
	var l := [x, y, ang, hora, g.gtime + float(B.get("duracao_lamina", 4.0))]
	lista.append(l)
	var no_chao: Array = lista.filter(func(o): return o.size() < 6)
	if no_chao.size() > int(B.get("limite", 6)):
		lista.erase(no_chao[0])
	m.gravion_laminas = lista
	return l


# ---- Passiva, Seis Lâminas: passar por uma lâmina cravada dá velocidade e afia o próximo básico. Uma vez por lâmina.
static func _passo_passiva(g, m) -> void:
	if m.gravion_laminas.is_empty():
		return
	var B: Dictionary = g.BAL["gravion"]
	var raio := float(B.get("passiva_raio", 36.0))
	var pisadas: Array = meta(m, "gv_pisadas", [])
	for l in cravadas(m, g.gtime):
		if l[3] in pisadas or Vector2(l[0] - m.x, l[1] - m.y).length() > raio:
			continue
		m.set_meta("gv_pisadas", pisadas.slice(-11) + [l[3]])
		m.buff_vel_t = maxf(m.buff_vel_t, float(B.get("passiva_corrida", 1.5)))
		m.set_meta("gv_afiada", true)
		g.fx.skill("gravion/passiva", m)
		return


# ---------------------------------------------------------------- comandos
static func act(g, m) -> void:
	if m.pr and g.ult_ready(m) and m.root <= 0.0:
		r_suspensao(g, m)
	elif m.pq and esfera(g, m) != null:
		_dobrar(g, m, esfera(g, m))
	elif m.pq and m.cd["q"] <= 0.0:
		q_desvio(g, m)
	elif m.pe and m.cd["e"] <= 0.0 and not cravadas(m, g.gtime).is_empty():
		e_retorno(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# ---- todo passo da simulação, mesmo no meio do dash
static func passo(g, m) -> void:
	if m.hp <= 0.0:
		return
	if m.gravion_laminas.any(func(l): return g.gtime >= l[4] or (l.size() > 5 and g.gtime >= l[5] + VOLTA_S)):
		m.gravion_laminas = m.gravion_laminas.filter(func(l): return g.gtime < (l[5] + VOLTA_S if l.size() > 5 else l[4]))
	_passo_passiva(g, m)
	_passo_volta(g, m)
	_passo_puxao(g, m)
	_passo_atracao(g, m)
	_passo_arremessados(g, m)
	for p in g.proj:
		if p["o"] == m and str(p.get("src", "")) == "r" and not p["dead"]:
			_guiar(g, p, Vector2(m.ax, m.ay), deg_to_rad(float(g.sk(m, "r").get("curva_graus", 200.0))) * g.DT)


static func _guiar(g, p: Dictionary, alvo: Vector2, giro: float) -> void:
	var d := alvo - Vector2(p["x"], p["y"])
	if d.length() < 12.0:
		p["dead"] = true   # chegou no mouse: solta ali
		return
	var a := atan2(p["vy"], p["vx"])
	a += clampf(g.adiff(d.angle(), a), -giro, giro)
	var v := Vector2(p["vx"], p["vy"]).length()
	p["vx"] = cos(a) * v
	p["vy"] = sin(a) * v


# ---- M1: Lâmina Cravada
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if bool(meta(m, "gv_afiada", false)):   # passiva: a próxima lâmina corta mais fundo
		m.set_meta("gv_afiada", false)
		S = S.duplicate()
		S["dano"] = float(S.get("dano", 62.0)) * (1.0 + float(g.BAL["gravion"].get("passiva_dano", 0.4)))
	var n := int(meta(m, "gv_mao", 0))
	m.set_meta("gv_mao", n + 1)
	m.cd["b"] = S.get("recarga", 0.38)
	m.lock = S.get("trava_movimento_s", 0.16)
	m.lmv = S.get("velocidade_atirando", 0.7)
	g.set_sp(m, ["lanca2" if n % 2 == 1 else "lanca1"], maxf(0.3, float(m.cd["b"])))
	g.shoot(m, S, m.f, {"col": COL, "gravion": true}, "b")
	g.fx.skill("gravion/lanca", m)


# ---- Q: Desvio
static func q_desvio(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 7.0)
	m.lock = 0.22
	m.lmv = 0.6
	g.set_sp(m, ["q"], 0.5)
	g.shoot(m, S, m.f, {"col": COL, "gravion": true}, "q")
	g.fx.skill("gravion/q", m)


static func _dobrar(g, m, p: Dictionary) -> void:
	m.cd["q"] = float(m.cd["q"]) + 0.1   # a recarga subir avisa a fila de comandos que este Q já saiu
	var d := Vector2(m.ax - p["x"], m.ay - p["y"])
	if d.length() < 1.0:
		d = Vector2(p["vx"], p["vy"])
	var v := Vector2(p["vx"], p["vy"]).length() * float(g.sk(m, "q").get("impulso_curva", 1.25))
	p["vx"] = d.normalized().x * v
	p["vy"] = d.normalized().y * v
	p["dist"] = 0.0
	p["rng"] = clampf(d.length(), 40.0, float(g.sk(m, "q").get("alcance_curva", 150.0)))   # estoura no mouse
	p["gv_dobrou"] = true
	g.fx.skill("gravion/q_curva", m, {"x": p["x"], "y": p["y"], "angulo": d.angle()})


## main.gd chama quando um projétil dele acaba: acertou, bateu ou chegou ao fim.
static func projetil_acabou(g, p: Dictionary) -> void:
	var m = p["o"]
	if m.hp <= 0.0:
		return
	var v := Vector2(p["vx"], p["vy"]).normalized()
	var pos := Vector2(p["x"], p["y"])
	match str(p["src"]):
		"b":
			if not p["hit"].is_empty():   # crava logo atrás de quem foi cortado: na volta corta de novo
				var atras := pos + v * 30.0
				pos = atras if g.obstacle_at(atras.x, atras.y) == null else pos
				if p["hit"][-1] is Object:   # objeto do mapa entra na lista pelo nome, sem corpo para o corte
					g.fx.skill_acerto("gravion/lanca", m, p["hit"][-1])
			elif g.obstacle_at(pos.x, pos.y) != null:
				pos -= v * 14.0
			cravar(g, m, pos.x, pos.y, v.angle())
			g.fx.skill("gravion/crava", m, {"x": pos.x, "y": pos.y})
		"q":
			_estourar(g, m, pos)
		"r":
			_erguer(g, m, pos)


static func _estourar(g, m, pos: Vector2) -> void:
	var S: Dictionary = g.sk(m, "q")
	var a := {"k": "c", "x": pos.x, "y": pos.y, "r": float(S.get("raio_estouro", 60.0)) * g.CARTAS.mult_alcance_mira(g, m, "q")}
	g.fx.skill("gravion/q_estouro", m, {"x": pos.x, "y": pos.y, "raio_px": a["r"]})
	var voando: Dictionary = meta(m, "gv_voando", {}).duplicate()
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			var d := Vector2(t.x, t.y) - pos
			var ka: float = d.angle() if d.length() > 4.0 else atan2(t.y - m.y, t.x - m.x)
			g.dmg(t, float(S.get("dano", 95.0)), m, {"src": "q", "kb": float(S.get("empurrao", 550.0)), "ka": ka, "snd": ""})
			g.fx.skill_acerto("gravion/q", m, t)
			if t.hp > 0.0 and t.armor <= 0.0:
				voando[t] = g.gtime + MAX_VOANDO_S
	m.set_meta("gv_voando", voando)
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = float(w["hp"]) - float(S.get("dano", 95.0))


# quem foi arremessado bate na parede ou em outro inimigo: dano a mais e atordoa, uma vez
static func _passo_arremessados(g, m) -> void:
	var voando: Dictionary = meta(m, "gv_voando", {})
	if voando.is_empty():
		return
	var S: Dictionary = g.sk(m, "q")
	for t in voando.keys():
		var v := Vector2(t.kx, t.ky)
		if t.hp <= 0.0 or g.gtime > float(voando[t]) or v.length() < 90.0:
			voando.erase(t)
			continue
		var frente := Vector2(t.x, t.y) + v.normalized() * 22.0
		var bateu: bool = g.obstacle_at(frente.x, frente.y) != null or g.walls.any(func(w): return frente.distance_to(Vector2(w["x"], w["y"])) < w["r"] + 6.0)
		var outro = null
		for o in g.enemies(m):
			if o != t and Vector2(o.x - t.x, o.y - t.y).length() < g.corpo(o) + g.corpo(t) + 4.0:
				outro = o
		if not bateu and outro == null:
			continue
		voando.erase(t)
		t.kx = 0.0
		t.ky = 0.0
		for o in [t, outro]:
			if o != null:
				g.dmg(o, float(S.get("dano_batida", 60.0)), m, {"src": "q", "stun": float(S.get("atordoa_batida", 0.6)), "sem_escala": true, "snd": ""})
		g.fx.skill_acerto("gravion/q_batida", m, t)
	m.set_meta("gv_voando", voando)


# ---- E: Retorno
static func e_retorno(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 9.0)
	m.lock = 0.2
	m.lmv = 0.7
	g.set_sp(m, ["e"], 0.5)
	g.fx.skill("gravion/e", m, {"saida": VOLTA_S})
	var lista := []
	for l in m.gravion_laminas:
		var n: Array = l.duplicate()
		if n.size() < 6 and n[3] <= g.gtime:
			n.append(g.gtime)
			n[4] = g.gtime + 5.0
		lista.append(n)
	m.gravion_laminas = lista
	m.set_meta("gv_volta", {})


static func _passo_volta(g, m) -> void:
	if m.gravion_laminas.is_empty() or not m.gravion_laminas.any(func(l): return l.size() > 5):
		return
	var S: Dictionary = g.sk(m, "e")
	var raio := float(S.get("raio", 20.0))
	var cortes: Dictionary = meta(m, "gv_volta", {})
	for l in m.gravion_laminas:
		if l.size() < 6:
			continue
		var de := na_volta(l, m, g.gtime - l[5] - g.DT)
		var ate := na_volta(l, m, g.gtime - l[5])
		for t in g.enemies(m):
			var feitos: Array = cortes.get(t, [])
			if feitos.size() >= int(S.get("max_por_alvo", 3)) or l[3] in feitos \
					or g.distancia_segmento(t.x, t.y, de.x, de.y, ate.x, ate.y) > raio + g.corpo(t):
				continue
			feitos.append(l[3])   # a hora em que nasceu identifica a lâmina
			cortes[t] = feitos
			g.dmg(t, float(S.get("dano", 45.0)), m, {"src": "e", "snd": ""})
			g.fx.skill_acerto("gravion/e", m, t)
			if feitos.size() == 2 and t.hp > 0.0:
				t.gravion_marca_ate = g.gtime + float(S.get("marca_duracao", 4.0))
				t.gravion_marca_de = m
	m.set_meta("gv_volta", cortes)


# ---- SHIFT: Atração
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var l := lamina_do_shift(g, m)
	if l.is_empty():
		var alvo: Vector2 = Vector2(m.x, m.y) + Vector2.from_angle(a) * float(S.get("distancia_sem_lamina", 120.0))
		alvo = g.medir_destino_dash_ate(m, alvo)
		l = cravar(g, m, alvo.x, alvo.y, a)
		var voo := float(S.get("voo_lamina", 0.2))   # a lâmina voa, crava e só então puxa
		l[3] += voo
		l[4] += voo
		m.f = a
		m.lock = voo + 0.02
		m.lmv = 0.35
		g.set_sp(m, ["lanca1"], voo + 0.1)
		g.fx.skill("gravion/lanca", m)
		m.set_meta("gv_puxa", {"lamina": l})
		return
	_puxar(g, m, l, float(S.get("velocidade", 1050.0)))


# espera a lâmina lançada cravar; atordoado ou preso antes disso, ela fica no chão e ele não vai
static func _passo_puxao(g, m) -> void:
	var c: Dictionary = meta(m, "gv_puxa", {})
	if c.is_empty():
		return
	var l: Array = c["lamina"]
	if m.stun <= 0.0 and m.root <= 0.0 and g.gtime < l[3]:
		return
	m.set_meta("gv_puxa", {})
	if m.stun > 0.0 or m.root > 0.0 or not l in m.gravion_laminas:
		return
	g.fx.skill("gravion/crava", m, {"x": l[0], "y": l[1]})
	m.lock = 0.0
	_puxar(g, m, l, float(g.sk(m, "s").get("velocidade_voo", 460.0)))


static func _puxar(g, m, l: Array, velocidade: float) -> void:
	var destino: Vector2 = g.medir_destino_dash_ate(m, Vector2(l[0], l[1]))
	var d := destino - Vector2(m.x, m.y)
	m.dash = clampf(d.length() / velocidade, 0.09, 0.28)
	m.steer = false
	m.dash_destino_x = destino.x
	m.dash_destino_y = destino.y
	m.dvx = d.x / m.dash
	m.dvy = d.y / m.dash
	if d.length() > 1.0:
		m.f = d.angle()
	g.set_sp(m, ["atracao"], m.dash + 0.12)
	m.set_meta("gv_dash", {"lamina": l, "x": m.x, "y": m.y, "hit": []})
	g.fx.skill("gravion/shift", m, {"angulo": m.f, "saida": m.dash})


static func _passo_atracao(g, m) -> void:
	var c: Dictionary = meta(m, "gv_dash", {})
	if c.is_empty():
		return
	var S: Dictionary = g.sk(m, "s")
	for t in g.enemies(m):
		if t in c["hit"] or g.distancia_segmento(t.x, t.y, c["x"], c["y"], m.x, m.y) > float(S.get("raio", 26.0)) + g.corpo(t):
			continue
		c["hit"].append(t)
		var era: bool = marcado(g, m, t)
		g.dmg(t, float(S.get("dano", 70.0)), m, {"src": "s", "snd": ""})
		g.fx.skill_acerto("gravion/shift", m, t)
		if era:
			t.gravion_marca_ate = 0.0
			m.cd["s"] = 0.0
			g.fx.skill("gravion/zera", m)
	c["x"] = m.x
	c["y"] = m.y
	if m.dash <= 0.0:   # chegou: a lâmina volta para a mão
		m.gravion_laminas = m.gravion_laminas.filter(func(o): return o != c["lamina"])
		c = {}
	m.set_meta("gv_dash", c)


# ---- R: Suspensão
static func r_suspensao(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.lock = 0.3
	m.lmv = 0.5
	g.set_sp(m, ["ult"], 0.6)
	g.shoot(m, S, m.f, {"col": COL, "gravion": true}, "r")
	g.fx.skill("gravion/r", m)
	g.sfx.play("ultcast")


static func _erguer(g, m, pos: Vector2) -> void:
	var S: Dictionary = g.sk(m, "r")
	var dura := float(S.get("suspende", 1.1))
	var raio: float = float(S.get("raio_area", 96.0)) * g.CARTAS.mult_alcance_mira(g, m, "r")
	var a := {"k": "c", "x": pos.x, "y": pos.y, "r": raio}
	g.set_sp(m, ["ult2"], dura + 0.45)
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)) and t.armor <= 0.0:
			g.cc(t, "stun", dura, m)
			if t.stun > 0.0:   # imune a controle não sobe
				t.kx = 0.0
				t.ky = 0.0
				t.jump = dura
				t.jump_len = dura
	g.add_area({"o": m, "src": "r", "k": "c", "x": pos.x, "y": pos.y, "r": raio, "delay": dura, "col": COL,
		"dmg": S.get("dano", 320.0), "efx": "gravion/r_queda", "cb": _derrubar})


static func _derrubar(g, a: Dictionary) -> void:
	var m = a["o"]
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			g.dmg(t, float(a["dmg"]), m, {"src": "r", "snd": ""})
			g.fx.skill_acerto("gravion/r_queda", m, t)
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = 0.0
	var n := int(g.sk(m, "b").get("limite", 6))
	for i in n:   # as lâminas caem em roda e ficam cravadas: já dá para puxar ou chamar de volta
		var ang := TAU * i / n
		var p := Vector2(a["x"], a["y"]) + Vector2.from_angle(ang) * float(a["r"]) * 0.62
		if g.obstacle_at(p.x, p.y) != null:
			p = Vector2(a["x"], a["y"]) + Vector2.from_angle(ang) * 20.0
		cravar(g, m, p.x, p.y, ang + PI)
