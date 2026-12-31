extends RefCounted
# ANTHARES, o Rei da Estrela Vermelha. Lutador pesado: lâmina de fogo que cresce enquanto ele acerta e um duelo sem plateia.
# Os números vêm de data/balance.json -> "anthares".
#
# Passiva Lâmina Acesa: cada golpe que acerta um herói sobe um nível (até "passiva_niveis") e cada nível alonga o
#    básico em "passiva_alcance". Sem acertar por "passiva_duracao" s, apaga.
# M1 Corte Real: dois cortes largos e um de cima para baixo, mais pesado.
# Q  Maré de Fogo: onda reta que atravessa todo mundo.
# E  Exílio: estocada longa que espeta o primeiro inimigo e arremessa para onde está o mouse.
# SHIFT Marcha do Rei: 2 s mais rápido, sem parar por nada, deixando o chão em brasa atrás dele. Não é dash.
# R  Duelo Real: trava no inimigo mais perto do mouse e o leva para outro plano. Os dois ficam no mesmo lugar do mapa, mas ninguém de fora
#    acerta, cura ou esbarra neles, e eles não alcançam ninguém. O anel de fogo fecha até os dois ficarem cara a
#    cara e a lança desce. Acaba na hora se um cair. A zona da Ascensão continua valendo para os dois.
#
# Quem está em qual plano: nucleo/lutador.gd `no_plano`. main.gd (enemies, dmg, cc, lentidao) usa isso em tudo.
# Visual e som: data/efeitos_skill/anthares.json. Lâmina, onda, anel, arena e vultos: arena3d/anthares_3d.gd.
# Estado que a rede, o HUD, o bot e o desenho leem (nucleo/lutador.gd), com as horas em g.gtime:
#   anthares_nivel, anthares_ate, anthares_marcha_ate; nos dois do duelo: duelo_com, duelo_desde, duelo_ate,
#   duelo_x, duelo_y; duelo_rei só em quem chamou.
# Em "meta", só no anfitrião: an_preso (espetado no Exílio), an_brasa (rastro da Marcha), an_sentenca.

const COL := Color(1.0, 0.3, 0.16)
const SENTENCA_S := 0.4        # do começo do último golpe do duelo até a lança chegar


static func meta(o, k: String, def = null):
	return o.get_meta(k) if o.has_meta(k) else def


static func _p(g, k: String, def: float) -> float:
	return float(g.BAL["anthares"].get(k, def))


# ---------------------------------------------------------------- passiva: Lâmina Acesa
static func nivel(g, m) -> int:
	return m.anthares_nivel if g.gtime < m.anthares_ate else 0


## Quanto a lâmina acesa alonga o básico agora, em px.
static func alcance_extra(g, m) -> float:
	return nivel(g, m) * _p(g, "passiva_alcance", 10.0)


## Quanto falta para a lâmina apagar, de 0 a 1 (HUD).
static func fracao(g, m) -> float:
	return clampf((m.anthares_ate - g.gtime) / _p(g, "passiva_duracao", 5.0), 0.0, 1.0)


static func acender(g, m, tecla := "") -> void:
	var antes := nivel(g, m)
	m.anthares_nivel = mini(antes + 1, int(_p(g, "passiva_niveis", 3.0)))
	m.anthares_ate = g.gtime + _p(g, "passiva_duracao", 5.0)
	if m.anthares_nivel > antes:
		g.fx.skill("anthares/passiva", m, {"variante": "nota_" + tecla})


## Bate em `t` e acende a lâmina se o golpe entrou.
static func _golpe(g, m, t, dano: float, o: Dictionary) -> bool:
	return float(g.dmg(t, dano, m, o).get("aplicado", 0.0)) > 0.0


static func _paredes(g, a: Dictionary) -> void:
	for w in g.walls:
		if g.in_shape(a, w["x"], w["y"], w["r"]):
			w["hp"] = float(w["hp"]) - float(a["dmg"])


# a lança não atravessa pedra: olha o caminho de 8 em 8 px
static func _parede_no_meio(g, m, t) -> bool:
	var de := Vector2(m.x, m.y)
	var ate := Vector2(t.x, t.y)
	var n := int(de.distance_to(ate) / 8.0)
	for i in range(1, n):
		var p := de.lerp(ate, float(i) / n)
		if g.obstacle_at(p.x, p.y) != null:
			return true
	return false


# ---------------------------------------------------------------- estado
static func marchando(g, m) -> bool:
	return g.gtime < m.anthares_marcha_ate


# main.gd andar (e a previsão do convidado)
static func fator_andar(g, m) -> float:
	return 1.0 + float(g.sk(m, "s").get("velocidade_extra", 0.35)) if marchando(g, m) else 1.0


## Round novo ou queda: nada fica aceso e o duelo acaba.
static func zerar(m) -> void:
	m.anthares_nivel = 0
	m.anthares_ate = 0.0
	m.anthares_marcha_ate = 0.0
	m.set_meta("an_preso", {})
	m.set_meta("an_brasa", [])
	m.set_meta("an_sentenca", false)


static func caido(g, m) -> void:
	if m.anthares_marcha_ate > 0.0 or m.anthares_nivel > 0:
		zerar(m)
	if m.duelo_com != null:
		encerrar_duelo(g, m)


# ---------------------------------------------------------------- comandos
static func act(g, m) -> void:
	if m.pr and g.ult_ready(m) and m.duelo_com == null:
		r_duelo(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_mare(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_exilio(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)
	elif marchando(g, m) and m.seq_left <= 0.0:
		g.set_sp(m, ["marcha"], m.anthares_marcha_ate - g.gtime)   # depois de um golpe, volta a marchar


# ---- todo passo da simulação, mesmo atordoado
static func passo(g, m) -> void:
	if m.hp <= 0.0:
		return
	_passo_preso(g, m)
	_passo_marcha(g, m)
	_passo_sentenca(g, m)


# ---- M1: Corte Real
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var n: int = m.combo % 3
	var fim: bool = n == 2
	m.combo = (n + 1) % 3
	m.combo_t = 1.5
	m.cd["b"] = float(S.get("recarga_final", 0.7) if fim else S.get("recarga", 0.5))
	m.lock = m.cd["b"] * 0.8
	m.lmv = S.get("velocidade_atirando", 0.6)
	var nome := "corte_%d" % (n + 1)
	g.set_sp(m, [nome], m.cd["b"])
	g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f,
		"r": float(S.get("raio_final", 66.0) if fim else S.get("raio", 60.0)) + alcance_extra(g, m),
		"arc": deg_to_rad(S.get("arco_final", 60.0) if fim else S.get("arco", 140.0)),
		"delay": S.get("atraso_final", 0.28) if fim else S.get("atraso", 0.18),
		"dmg": S.get("dano_final", 125.0) if fim else S.get("dano", 75.0),
		"kb": S.get("empurrao_final", 140.0) if fim else 0.0,
		"col": COL, "efx": "anthares/" + nome, "cb": _corta})


static func _corta(g, a: Dictionary) -> void:
	var m = a["o"]
	var pegou := false
	for t in g.enemies(m):
		if g.in_shape(a, t.x, t.y, g.corpo(t)):
			pegou = _golpe(g, m, t, a["dmg"], {"src": "b", "kb": a["kb"], "ka": a["a"], "snd": ""}) or pegou
			g.fx.skill_acerto(str(a["efx"]), m, t)
	_paredes(g, a)
	if pegou:
		acender(g, m, "b")


# ---- Q: Maré de Fogo
static func q_mare(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var atraso: float = S.get("atraso", 0.3)
	m.cd["q"] = S.get("recarga", 6.5)
	m.lock = atraso + 0.12
	m.lmv = 0.45
	g.set_sp(m, ["q_mare"], atraso + 0.35)
	g.add_area({"o": m, "src": "q", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": 30.0, "arc": 1.0, "delay": atraso,
		"col": COL, "efx": "anthares/q", "cb": _solta_mare})


static func _solta_mare(g, a: Dictionary) -> void:
	g.shoot(a["o"], g.sk(a["o"], "q"), a["a"], {"col": COL, "anthares": true, "hitsnd": ""}, "q")


## A onda passou por alguém (main.gd step_proj).
static func onda_acertou(g, m, t, golpe: Dictionary) -> void:
	g.fx.skill_acerto("anthares/q", m, t)
	if float(golpe.get("aplicado", 0.0)) > 0.0:
		acender(g, m, "q")


# ---- E: Exílio
static func e_exilio(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	var atraso: float = S.get("atraso", 0.2)
	m.cd["e"] = S.get("recarga", 10.0)
	m.lock = atraso + 0.1
	m.lmv = 0.3
	g.set_sp(m, ["e_espeta"], atraso + 0.2)
	g.add_area({"o": m, "src": "e", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": S.get("alcance", 96.0), "arc": 0.3,
		"delay": atraso, "dmg": S.get("dano", 100.0), "col": COL, "efx": "anthares/e", "cb": _espeta})


static func _espeta(g, a: Dictionary) -> void:
	var m = a["o"]
	var S: Dictionary = g.sk(m, "e")
	var u := Vector2.from_angle(a["a"])
	var ponta := Vector2(m.x, m.y) + u * float(a["r"])
	var alvo = null
	var perto := INF
	for t in g.enemies(m):
		if g.distancia_segmento(t.x, t.y, m.x, m.y, ponta.x, ponta.y) > float(S.get("raio", 16.0)) + g.corpo(t):
			continue
		var d := Vector2(t.x - m.x, t.y - m.y).length()
		if d < perto and not _parede_no_meio(g, m, t):
			perto = d
			alvo = t
	for w in g.walls:
		if g.distancia_segmento(w["x"], w["y"], m.x, m.y, ponta.x, ponta.y) < w["r"] + 10.0:
			w["hp"] = float(w["hp"]) - float(a["dmg"])
	if alvo == null:
		return
	g.fx.skill_acerto("anthares/e", m, alvo)
	if not _golpe(g, m, alvo, a["dmg"], {"src": "e", "snd": ""}):
		return
	acender(g, m, "e")
	if alvo.hp <= 0.0 or alvo.armor > 0.0 or alvo.inabalavel_t > 0.0 or alvo.z > 0.0 or m.stun > 0.0 or m.frz > 0.0:
		return   # imparável não sai do lugar
	var segura: float = S.get("segura", 0.18)
	alvo.dash = 0.0
	alvo.kx = 0.0
	alvo.ky = 0.0
	alvo.stun = maxf(alvo.stun, segura + 0.2)   # preso na lança: não é atordoar, é carregar
	m.set_meta("an_preso", {"t": alvo, "solta": g.gtime + segura, "d": minf(perto, 58.0)})
	m.lock = segura + 0.3
	m.lmv = 0.0
	g.set_sp(m, ["e_joga"], segura + 0.4)
	m.seq_hit = segura


static func _passo_preso(g, m) -> void:
	var p: Dictionary = meta(m, "an_preso", {})
	if p.is_empty():
		return
	var t = p["t"]
	if t.hp <= 0.0 or not (t in g.P) or not m.no_plano(t) or m.stun > 0.0 or m.frz > 0.0:
		m.set_meta("an_preso", {})
		return
	var mira := atan2(m.ay - m.y, m.ax - m.x)
	if g.gtime < float(p["solta"]):
		m.f = mira
		var dest: Vector2 = Vector2(m.x, m.y) + Vector2.from_angle(m.f) * float(p["d"])
		var ir := Vector2(t.x, t.y).lerp(dest, 0.35)
		t.x = ir.x
		t.y = ir.y
		return
	m.set_meta("an_preso", {})
	# o empurrão perde força sozinho (main.gd upd): distância = velocidade / 7,6
	var v := Vector2.from_angle(mira) * float(g.sk(m, "e").get("arremesso", 120.0)) * -log(0.0005)
	t.kx = v.x
	t.ky = v.y
	g.fx.skill("anthares/e_joga", m, {"angulo": mira})


# ---- Shift: Marcha do Rei
static func shift(g, m, _a: float) -> void:
	var dur: float = g.sk(m, "s").get("duracao", 2.0)
	m.anthares_marcha_ate = g.gtime + dur
	m.armor = dur
	m.imm = maxf(m.imm, dur)
	m.slow = 0.0
	m.root = 0.0
	m.set_meta("an_brasa", [])
	g.set_sp(m, ["marcha"], dur)
	g.fx.skill("anthares/shift", m, {"saida": dur})


# O rastro é uma lista de pontos com hora para apagar; cada inimigo sente uma queimadura por vez, não uma por ponto.
static func _passo_marcha(g, m) -> void:
	var S: Dictionary = g.sk(m, "s")
	var brasa: Array = meta(m, "an_brasa", [])
	var aqui := Vector2(m.x, m.y)
	if marchando(g, m):
		m.armor = maxf(m.armor, m.anthares_marcha_ate - g.gtime)
		if brasa.is_empty() or aqui.distance_to(brasa[-1]["p"]) >= 22.0:
			brasa.append({"p": aqui, "ate": g.gtime + float(S.get("brasa_duracao", 2.0))})
			m.set_meta("an_brasa", brasa)
	if brasa.is_empty():
		return
	while not brasa.is_empty() and g.gtime >= float(brasa[0]["ate"]):
		brasa.pop_front()
	if g.gtime < float(meta(m, "an_brasa_t", 0.0)) and g.gtime > float(meta(m, "an_brasa_t", 0.0)) - 1.0:
		return
	m.set_meta("an_brasa_t", g.gtime + float(S.get("brasa_tique", 0.4)))
	for t in g.enemies(m):
		for b in brasa:
			if b["p"].distance_to(Vector2(t.x, t.y)) < float(S.get("brasa_raio", 24.0)) + g.corpo(t) * 0.5:
				g.dmg(t, float(S.get("dano", 16.0)), m, {"src": "s", "snd": "", "dot": true})
				break


# ---------------------------------------------------------------- R: Duelo Real
## Quem o R desafiaria agora: o inimigo à vista mais perto do mouse, dentro do alcance. null = ninguém, e a ult não sai.
static func alvo_do_duelo(g, m):
	var alcance: float = g.sk(m, "r").get("alcance", 144.0)
	var melhor = null
	var perto := INF
	for t in g.enemies(m):
		if not _pode_duelar(t) or g.hyp(t.x - m.x, t.y - m.y) > alcance + g.corpo(t) or not g.seen_by(m.team, t) or _parede_no_meio(g, m, t):
			continue
		var d: float = g.hyp(t.x - m.ax, t.y - m.ay)
		if d < perto:
			perto = d
			melhor = t
	return melhor


static func _pode_duelar(t) -> bool:
	return t.hp > 0.0 and not t.na_base and t.inv <= 0.0 and t.duelo_com == null


static func r_duelo(g, m) -> void:
	var alvo = null if m.na_base else alvo_do_duelo(g, m)
	if alvo == null:
		return
	var S: Dictionary = g.sk(m, "r")
	var atraso: float = S.get("atraso", 0.4)
	g.spend_ult(m)
	m.f = atan2(alvo.y - m.y, alvo.x - m.x)
	m.lock = atraso + 0.15
	m.lmv = 0.4
	g.set_sp(m, ["ult_duelo"], atraso + 0.4)
	g.fx.skill_acerto("anthares/r_alvo", m, alvo)   # o aviso no pé de quem foi escolhido: dá tempo de reagir
	g.add_area({"o": m, "src": "r", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": float(S.get("alcance", 144.0)),
		"arc": deg_to_rad(20.0), "delay": atraso, "col": COL, "efx": "anthares/r", "cb": _desafia, "desafiado": alvo})


# A lança desce e leva o alvo travado. Ele escapa se nesse instante estiver longe demais ("alcance_foge"), invulnerável
# ou na base, ou se alguém atordoar, congelar ou derrubar o Anthares antes. Aí volta só metade da barra.
static func _desafia(g, a: Dictionary) -> void:
	var m = a["o"]
	var alvo = a["desafiado"]
	var S: Dictionary = g.sk(m, "r")
	if alvo == null or not (alvo in g.P) or not _pode_duelar(alvo) or m.duelo_com != null or m.na_base or m.hp <= 0.0 \
			or m.stun > 0.0 or m.frz > 0.0 or g.hyp(alvo.x - m.x, alvo.y - m.y) > float(S.get("alcance_foge", 204.0)):
		m.ult = maxf(m.ult, 100.0 * float(S.get("devolve_erro", 0.5)))
		return
	comecar_duelo(g, m, alvo)


static func comecar_duelo(g, m, t) -> void:
	var S: Dictionary = g.sk(m, "r")
	var centro := Vector2(m.x + t.x, m.y + t.y) * 0.5
	if g.render3d:   # a arena inteira cabe dentro do mapa, mesmo chamada na beirada
		var folga: Vector2 = (g.HALF3D * 0.95 - Vector2.ONE * float(S.get("anel", 190.0))).max(Vector2.ZERO)
		centro = centro.clamp(g.CENTER - folga, g.CENTER + folga)
	for o in [m, t]:
		o.duelo_com = t if o == m else m
		o.duelo_desde = g.gtime
		o.duelo_ate = g.gtime + float(S.get("duracao", 7.0))
		o.duelo_x = centro.x
		o.duelo_y = centro.y
		o.duelo_rei = o == m
		o.ai_tg = o.duelo_com
	m.set_meta("an_sentenca", false)
	g.fx.skill("anthares/duelo", m, {"x": centro.x, "y": centro.y})


## Raio do anel agora: abre inteiro, fecha devagar e acaba cara a cara. Mesma conta no anfitrião e no desenho.
static func raio_anel(g, m) -> float:
	var S: Dictionary = g.BAL["anthares"]["skills"]["r"]
	var k := clampf((g.gtime - m.duelo_desde) / maxf(0.1, m.duelo_ate - m.duelo_desde - SENTENCA_S), 0.0, 1.0)
	return lerpf(float(S.get("anel", 190.0)), float(S.get("anel_final", 44.0)), k * k * (3.0 - 2.0 * k))


## Ninguém passa do anel (main.gd colidir_cenario, também na previsão do convidado).
static func prender_no_anel(g, m) -> void:
	var d := Vector2(m.x - m.duelo_x, m.y - m.duelo_y)
	var r := maxf(4.0, raio_anel(g, m) - 12.0)
	if d.length() > r:
		d = d.normalized() * r
		m.x = m.duelo_x + d.x
		m.y = m.duelo_y + d.y


## Todo passo, para quem estiver em duelo, seja qual for o herói (main.gd upd).
static func passo_duelo(g, m) -> void:
	var o = m.duelo_com
	if o.hp <= 0.0 or m.hp <= 0.0 or not (o in g.P) or o.duelo_com != m or g.gtime > m.duelo_ate + 0.05:
		encerrar_duelo(g, m)
		return
	if not m.duelo_rei:
		# encostar no anel queima quem foi desafiado
		var S: Dictionary = g.BAL["anthares"]["skills"]["r"]
		if Vector2(m.x - m.duelo_x, m.y - m.duelo_y).length() > raio_anel(g, m) - 14.0 and g.gtime >= float(meta(m, "an_anel_t", 0.0)) \
				and g.gtime < m.duelo_ate - SENTENCA_S:
			m.set_meta("an_anel_t", g.gtime + 0.5)
			g.dmg(m, float(S.get("dano_anel", 15.0)), o, {"src": "r", "snd": "", "dot": true, "sem_escala": true})


# a sentença: no fim do anel os dois param cara a cara e a lança desce
static func _passo_sentenca(g, m) -> void:
	if m.duelo_com == null or not m.duelo_rei:
		return
	var t = m.duelo_com
	if not bool(meta(m, "an_sentenca", false)):
		if g.gtime < m.duelo_ate - SENTENCA_S:
			return
		m.set_meta("an_sentenca", true)
		m.stun = 0.0
		m.frz = 0.0
		m.armor = maxf(m.armor, SENTENCA_S + 0.2)
		m.lock = SENTENCA_S + 0.3
		m.lmv = 0.0
		m.f = atan2(t.y - m.y, t.x - m.x)
		if t.inabalavel_t <= 0.0:
			t.stun = maxf(t.stun, SENTENCA_S + 0.05)
			t.dash = 0.0
		g.set_sp(m, ["ult_sentenca"], SENTENCA_S + 0.4)
		m.seq_hit = SENTENCA_S
		g.fx.skill("anthares/sentenca", m)
		return
	if g.gtime < m.duelo_ate:
		return
	g.fx.skill_acerto("anthares/sentenca", m, t)
	if _golpe(g, m, t, float(g.sk(m, "r").get("dano", 200.0)), {"src": "r", "snd": "", "kb": 260.0, "ka": m.f}):
		acender(g, m, "r")
	encerrar_duelo(g, m)


static func encerrar_duelo(g, m) -> void:
	var o = m.duelo_com
	if o == null:
		return
	g.fx.skill("anthares/duelo_fim", m if m.duelo_rei else o, {"x": m.duelo_x, "y": m.duelo_y})
	var plano: int = g.plano_de(m)
	g.walls = g.walls.filter(func(w): return int(w.get("plano", -1)) != plano)   # o que foi erguido na arena some com ela
	for x in [m, o]:
		x.set_meta("an_volta", true)
		x.duelo_com = null
		x.duelo_ate = 0.0
		x.duelo_rei = false
		x.set_meta("an_sentenca", false)


## Fim do duelo: quem acabou em cima de pedra ou parede vai para o chão livre mais perto.
static func voltar_ao_mapa(g, m) -> void:
	m.remove_meta("an_volta")
	if m.hp <= 0.0 or not g.render3d:
		return
	var aqui := Vector2(m.x, m.y)
	for raio in range(0, 300, 12):
		var voltas := maxi(1, int(raio / 3.0))
		for i in voltas:
			var p := aqui + Vector2.from_angle(TAU * i / voltas) * float(raio)
			if g.ellipse_u(p.x, p.y) < 0.96 and not g.corpo_apertado(p.x, p.y) and not g.blocked(p.x, p.y):
				m.x = p.x
				m.y = p.y
				m.okx = p.x
				m.oky = p.y
				return
	if m.okx != INF:
		m.x = m.okx
		m.y = m.oky
