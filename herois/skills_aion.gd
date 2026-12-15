extends RefCounted
# AION, o Último Éon, duas formas (tecla C, recarga em balance.json aion.skills.f):
#   Tecelão das Eras (aion_forma 0, mago do tempo): Q projétil longo, Bolha maior.
#   Ponteiro do Ocaso (aion_forma 1, espada ponteiro dourada): básico e Q curtos
#   mais fortes e mais velocidade (main.gd andar). Visual: anel e nome da forma
#   sobre a barra (main.gd) e escala/emissão no modelo 3D (heroi_visual_3d.gd).
# Os números vêm de data/balance.json -> "aion". Arte em assets/aion/selecao.png
# (sprite provisório de corpo inteiro até o modelo 3D entrar em data/herois_3d.json).
#
# Teclas do jogo (b, q, e, r, s) x kit: o kit tem Q, W, E e R, mas o jogo só tem
# Q, E, R e SHIFT. Então Bolha de Duração (W do kit) fica no E e Passo Anterior
# (E do kit) fica no SHIFT, que é a tecla de deslocamento de todos os heróis.
#
# Passiva, Última Hora (números no bloco "b"): a cada "marca_intervalo" o olho
#   relógio marca o inimigo visível mais perto por "marca_duracao". Acerto de
#   básico ou Q no marcado reduz as recargas de Q, E e SHIFT em "areia_recarga"
#   e gera 1 de Areia. Com "areia_max" de Areia, a próxima skill (Q, E, R ou
#   SHIFT) sai ampliada e consome tudo.
# M1 Ponteiro: corte curto em arco. Terceiro acerto seguido no mesmo alvo solta
#   onda de areia (dano extra e lentidão em volta do alvo).
# Q  Corte do Segundo: projétil de areia que atravessa o primeiro alvo (o segundo
#   leva "dano_segundo" do dano). Com Areia cheia, volta para a mão batendo na volta.
# E  Bolha de Duração: círculo no chão. Inimigo dentro fica lento e as recargas
#   dele pausam ("pausa_recarga" 1 = pausa total). Aliado dentro recarrega mais rápido.
# R  Fim das Eras: canaliza "canalizacao" (interrompe com atordoar, congelar ou
#   SHIFT) e para o tempo na área por "duracao": inimigos e projéteis inimigos
#   congelam, aliados ficam lentos, Aion anda e ataca normal. No fim, quem ficou
#   parado leva "dano_por_segundo" por segundo parado.
# SHIFT Passo Anterior: volta à posição de "janela" segundos atrás, recuperando
#   "fracao_recupera" do dano sofrido no intervalo. Sem histórico (começo do
#   round), vira um passo curto na direção do movimento.
#
# Estado só do anfitrião fica em "meta" do lutador (set_meta), igual à Vesper:
#   aion_alvo, aion_marca_ate, aion_proxima_marca (passiva),
#   aion_ultimo_alvo, aion_sequencia, aion_sequencia_ate (básico),
#   aion_historico = [[tempo, x, y, vida], ...] dos últimos segundos (SHIFT),
#   aion_canal_ate, aion_canal_x, aion_canal_y, aion_canal_ampliada (R),
#   aion_ult_tempos = {lutador: segundos parado} (dano do fim do R).
# O que os outros PCs precisam ver vai em campo do lutador (snapshot):
#   aion_areia (no Aion) e aion_marcado_t (no alvo marcado).

const COL := Color(0.94, 0.75, 0.32)      # dourado da areia e do relógio
const AZUL := Color(0.16, 0.32, 0.85)     # azul royal do casaco


static func meta(o, k: String, def = null):
	return o.get_meta(k) if o.has_meta(k) else def


static func nome_forma(m) -> String:
	return "PONTEIRO DO OCASO" if int(m.aion_forma) == 1 else "TECELÃO DAS ERAS"


static func trocar_forma(g, m) -> void:
	var S: Dictionary = g.sk(m, "f")
	if float(m.cd.get("f", 0.0)) > 0.0:
		return
	m.cd["f"] = float(S.get("recarga", 6.0))
	m.aion_forma = 1 - int(m.aion_forma)
	m.lock = maxf(m.lock, 0.25)
	var cor := COL if m.aion_forma == 1 else AZUL
	g.fx.ring(m.x, m.y + 12.0, 52.0, cor, 0.5, 6.0)
	g.fx.burst(m.x, m.y - 24.0, cor, 24, 260.0, 0.5, 3.5, -80.0)
	g.sfx.play("portal", -2.0, 1.2 if m.aion_forma == 1 else 0.8)
	if m == g.P[0]:
		g.fx.banner(nome_forma(m), cor, 24, 0.9, 170.0)


static func act(g, m) -> void:
	if m.pf:
		trocar_forma(g, m)
	elif m.pr and g.ult_ready(m):
		r_fim_das_eras(g, m)
	elif m.pe and m.cd["e"] <= 0.0:
		e_bolha(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_corte(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# chamado todo passo pelo main.gd (upd), mesmo durante lock: passiva, histórico
# do Passo Anterior, canalização do R e os efeitos contínuos da Bolha e do R.
static func passo(g, m, dt: float) -> void:
	if m.hp <= 0.0:
		return
	_registrar_historico(g, m)
	_passiva(g, m)
	_canal(g, m)
	_areas_temporais(g, m, dt)


# ---------------------------------------------------------------- passiva e Areia
static func marcado(g, m):
	var t = meta(m, "aion_alvo")
	if t == null or not is_instance_valid(t) or t.hp <= 0.0 or g.gtime > float(meta(m, "aion_marca_ate", 0.0)):
		return null
	return t


static func _passiva(g, m) -> void:
	var B: Dictionary = g.sk(m, "b")
	if not m.has_meta("aion_proxima_marca"):
		m.set_meta("aion_proxima_marca", g.gtime + float(B.get("marca_intervalo", 12.0)))
		return
	if g.gtime < float(m.get_meta("aion_proxima_marca")) or marcado(g, m) != null:
		return
	var melhor = null
	var md := float(B.get("marca_alcance", 340.0))
	for t in g.enemies(m):
		var d: float = g.hyp(t.x - m.x, t.y - m.y)
		if d < md and g.seen_by(m.team, t):   # não marca quem está escondido
			md = d
			melhor = t
	if melhor == null:
		m.set_meta("aion_proxima_marca", g.gtime + 0.5)   # ninguém à vista: tenta já já
		return
	m.set_meta("aion_alvo", melhor)
	m.set_meta("aion_marca_ate", g.gtime + float(B.get("marca_duracao", 3.0)))
	m.set_meta("aion_proxima_marca", g.gtime + float(B.get("marca_intervalo", 12.0)))
	melhor.aion_marcado_t = float(B.get("marca_duracao", 3.0))
	g.fx.ring(melhor.x, melhor.y + 12.0, 30.0, COL, 0.5, 4.0)
	g.fx.burst(melhor.x, melhor.y - 50.0, COL, 10, 120.0, 0.4, 3.0)
	g.sfx.play("portal", -6.0, 1.4)


# acerto de básico ou Q: se foi no marcado, recargas caem e nasce Areia
static func registrar_acerto(g, m, t, src: String) -> void:
	if src != "b" and src != "q":
		return
	if t == null or t != marcado(g, m):
		return
	var B: Dictionary = g.sk(m, "b")
	var corte := float(B.get("areia_recarga", 0.5))
	for k in ["q", "e", "s"]:
		m.cd[k] = maxf(0.0, float(m.cd.get(k, 0.0)) - corte)
	m.aion_areia = mini(int(B.get("areia_max", 5.0)), m.aion_areia + 1)
	g.fx.burst(t.x, t.y - 34.0, COL, 6, 90.0, 0.35, 2.5, -60.0)
	if m.aion_areia >= int(B.get("areia_max", 5.0)) and m == g.P[0]:
		g.fx.banner("AREIA CHEIA", COL, 22, 0.8, 160.0)


# Areia cheia amplia a próxima skill e consome tudo. Devolve se ampliou.
static func _consumir_areia(g, m) -> bool:
	var maximo := int(g.sk(m, "b").get("areia_max", 5.0))
	if m.aion_areia < maximo:
		return false
	m.aion_areia = 0
	g.fx.ring(m.x, m.y + 12.0, 44.0, COL, 0.4, 4.0)
	g.fx.burst(m.x, m.y - 20.0, COL, 16, 200.0, 0.4, 3.0)
	return true


static func _agendar(g, m, delay: float, cb: Callable) -> void:
	g.add_area({"o": m, "src": "", "k": "c", "x": m.x, "y": m.y, "r": 0.0, "delay": delay, "dmg": 0.0, "col": COL, "cb": cb})


# ---- Botão esquerdo: Ponteiro (corte em arco; 3º acerto no mesmo alvo = onda de areia)
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	m.cd["b"] = S.get("recarga", 0.42)
	m.lock = 0.18
	m.lmv = 0.45
	g.set_sp(m, ["selecao"], 0.18)
	g.sfx.play("swing", -2.0, 1.15)
	_agendar(g, m, 0.07, func(gg, _a):
		var forma := {"k": "f", "x": m.x, "y": m.y, "a": m.f, "r": float(S.get("raio", 78.0)), "arc": deg_to_rad(float(S.get("arco", 130.0)))}
		gg.fx.slash(m.x + cos(m.f) * 24.0, m.y - 10.0, m.f, float(S.get("raio", 78.0)) * 0.85, deg_to_rad(float(S.get("arco", 130.0))), COL, 0.16)
		for t in gg.enemies(m):
			if not gg.in_shape(forma, t.x, t.y):
				continue
			gg.dmg(t, float(S.get("dano", 75.0)) * (float(gg.sk(m, "f").get("dano_basico_ponteiro", 1.35)) if m.aion_forma == 1 else 1.0), m, {"src": "b", "kb": float(S.get("empurrao", 50.0)), "ka": m.f, "snd": "hit"})
			registrar_acerto(gg, m, t, "b")
			_sequencia(gg, m, t, S))


# conta acertos seguidos no mesmo alvo; no terceiro, onda de areia em volta dele
static func _sequencia(g, m, t, S: Dictionary) -> void:
	var mesmo: bool = t == meta(m, "aion_ultimo_alvo") and g.gtime <= float(meta(m, "aion_sequencia_ate", 0.0))
	var n: int = int(meta(m, "aion_sequencia", 0)) + 1 if mesmo else 1
	m.set_meta("aion_ultimo_alvo", t)
	m.set_meta("aion_sequencia_ate", g.gtime + float(S.get("sequencia_janela", 1.6)))
	if n < 3:
		m.set_meta("aion_sequencia", n)
		return
	m.set_meta("aion_sequencia", 0)
	var raio := float(S.get("raio_onda", 62.0))
	g.fx.ring(t.x, t.y + 10.0, raio, COL, 0.35, 5.0)
	g.fx.burst(t.x, t.y - 8.0, COL, 18, 240.0, 0.4, 3.0)
	g.sfx.play("portal", -4.0, 0.9)
	for o in g.enemies(m):
		if g.hyp(o.x - t.x, o.y - t.y) <= raio + 14.0:
			g.lentidao(o, float(S.get("lentidao_onda", 0.8)), m)
			g.dmg(o, float(S.get("dano_onda", 45.0)), m, {"src": "b", "snd": ""})


# ---- Q: Corte do Segundo (atravessa o primeiro; com Areia cheia, volta batendo)
static func q_corte(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	m.cd["q"] = S.get("recarga", 4.5)
	m.lock = 0.3
	m.lmv = 0.35
	g.set_sp(m, ["selecao"], 0.3)
	var ampliada := _consumir_areia(g, m)
	var ang: float = m.f
	var ox: float = m.x
	var oy: float = m.y
	if m.aion_forma == 1:
		S = S.duplicate()
		S["alcance"] = float(S.get("alcance", 320.0)) * float(g.sk(m, "f").get("alcance_q_ponteiro", 0.45))
		S["dano"] = float(S.get("dano", 120.0)) * float(g.sk(m, "f").get("dano_q_ponteiro", 1.25))
	g.shoot(m, S, ang, {"col": COL, "aion_q": true, "dano_apos_primeiro": float(S.get("dano_segundo", 0.6))}, "q")
	g.sfx.play("swing", 0.0, 0.8)
	g.fx.ring(m.x, m.y + 12.0, 38.0, COL, 0.3, 3.0)
	if not ampliada:
		return
	# volta para a mão: nasce no fim do caminho e mira onde o Aion estiver
	var alcance := float(S.get("alcance", 320.0))
	var espera := alcance / maxf(60.0, float(S.get("velocidade", 560.0)))
	_agendar(g, m, espera, func(gg, _a):
		var fim: Vector2 = gg.clamp_point(Vector2(ox + cos(ang) * alcance, oy + sin(ang) * alcance))
		var volta := atan2(m.y - fim.y, m.x - fim.x)
		var dist: float = maxf(60.0, gg.hyp(m.x - fim.x, m.y - fim.y))
		gg.spawn_proj(m, volta, float(S.get("velocidade", 560.0)), dist + 40.0, float(S.get("raio", 14.0)),
			float(S.get("dano_volta", 100.0)), {"col": COL, "src": "q", "aion_q": true, "pierce": 1,
			"dano_apos_primeiro": float(S.get("dano_segundo", 0.6))})
		var p: Dictionary = gg.proj[gg.proj.size() - 1]
		p["x"] = fim.x
		p["y"] = fim.y
		gg.fx.ring(fim.x, fim.y, 30.0, COL, 0.3, 3.0)
		gg.sfx.play("swing", -4.0, 1.3))


# ---- E: Bolha de Duração (inimigo lento e sem recarregar; aliado recarrega rápido)
static func e_bolha(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 10.0)
	m.lock = 0.3
	m.lmv = 0.35
	g.set_sp(m, ["selecao"], 0.3)
	var ampliada := _consumir_areia(g, m)
	var t: Vector2 = g.cur(m, float(S.get("alcance", 240.0)))
	var raio := (float(S.get("raio_ampliado", 135.0)) if ampliada else float(S.get("raio", 105.0))) * (float(g.sk(m, "f").get("raio_bolha_tecelao", 1.2)) if m.aion_forma == 0 else 1.0)
	var dur := float(S.get("duracao_ampliada", 4.0)) if ampliada else float(S.get("duracao", 3.0))
	g.add_area({"o": m, "src": "e", "k": "c", "x": t.x, "y": t.y, "r": raio, "delay": 0.0,
		"dur": dur, "tick": float(S.get("tick", 0.2)), "dmg": 0.0,
		"slow": float(S.get("lentidao", 0.35)), "col": COL, "aion_bolha": true})
	g.fx.ring(t.x, t.y, raio, COL, 0.45, 5.0)
	g.fx.burst(t.x, t.y - 6.0, COL, 20, 160.0, 0.5, 3.0, -40.0)
	g.sfx.play("portal", -2.0, 0.8)


# ---- R: Fim das Eras (canaliza, depois para o tempo na área)
static func r_fim_das_eras(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	var ampliada := _consumir_areia(g, m)
	var t: Vector2 = g.cur(m, float(S.get("alcance", 300.0)))
	var canal := float(S.get("canalizacao", 1.0))
	m.lock = canal
	m.lmv = 0.0
	g.set_sp(m, ["selecao"], canal)
	m.set_meta("aion_canal_ate", g.gtime + canal)
	m.set_meta("aion_canal_x", t.x)
	m.set_meta("aion_canal_y", t.y)
	m.set_meta("aion_canal_ampliada", ampliada)
	# aviso da área durante a canalização (vermelho para o inimigo, como toda área)
	var raio := float(S.get("raio_ampliado", 185.0)) if ampliada else float(S.get("raio", 150.0))
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": raio, "delay": canal,
		"dur": 0.0, "dmg": 0.0, "col": AZUL, "aion_aviso": true})
	g.fx.ring(m.x, m.y + 12.0, 60.0, COL, 0.5, 5.0)
	g.sfx.play("ultcast")
	g.sfx.play("zero", -4.0, 0.7)


static func _canal(g, m) -> void:
	if not m.has_meta("aion_canal_ate"):
		return
	var ate := float(m.get_meta("aion_canal_ate"))
	if g.gtime < ate:
		# interrompe: atordoado, congelado ou cancelou o lock com SHIFT
		if m.stun > 0.0 or m.frz > 0.0 or m.lock <= 0.0:
			m.remove_meta("aion_canal_ate")
			g.fx.burst(m.x, m.y - 20.0, AZUL, 14, 160.0, 0.35, 3.0)
			g.sfx.play("freeze", -6.0, 0.7)
		return
	m.remove_meta("aion_canal_ate")
	if g.gtime - ate > 0.5:
		return   # morreu ou renasceu no meio: a canalização não completa atrasada
	var S: Dictionary = g.sk(m, "r")
	var ampliada := bool(meta(m, "aion_canal_ampliada", false))
	var x := float(meta(m, "aion_canal_x", m.x))
	var y := float(meta(m, "aion_canal_y", m.y))
	var raio := float(S.get("raio_ampliado", 185.0)) if ampliada else float(S.get("raio", 150.0))
	var dur := float(S.get("duracao", 2.0))
	var mult := float(S.get("multiplicador_ampliado", 1.35)) if ampliada else 1.0
	m.set_meta("aion_ult_tempos", {})
	g.add_area({"o": m, "src": "r", "k": "c", "x": x, "y": y, "r": raio, "delay": 0.0,
		"dur": dur, "tick": 0.2, "dmg": 0.0, "col": AZUL, "aion_ult": true})
	g.fx.ring(x, y, raio, COL, 0.6, 7.0)
	g.fx.screen(Color(0.05, 0.08, 0.25), 0.35)
	g.sfx.play("zero", 0.0, 0.8)
	# dano do fim: proporcional ao tempo que cada inimigo ficou parado na área
	_agendar(g, m, dur, func(gg, _a):
		var tempos: Dictionary = meta(m, "aion_ult_tempos", {})
		gg.fx.ring(x, y, raio * 1.05, COL, 0.5, 8.0)
		gg.fx.burst(x, y - 8.0, COL, 30, 320.0, 0.55, 3.5, 120.0)
		gg.sfx.play("portal", 0.0, 0.6)
		for t in tempos:
			if is_instance_valid(t) and t.hp > 0.0 and float(tempos[t]) > 0.05:
				gg.dmg(t, float(S.get("dano_por_segundo", 90.0)) * mult * float(tempos[t]), m, {"src": "r", "snd": "hit"})
		m.set_meta("aion_ult_tempos", {}))


# efeitos contínuos da Bolha e do Fim das Eras, todo passo, só no anfitrião
static func _areas_temporais(g, m, dt: float) -> void:
	for a in g.areas:
		if a.get("o") != m:
			continue
		if a.get("aion_bolha", false) and float(a["t"]) >= float(a["delay"]):
			var S: Dictionary = g.sk(m, "e")
			for t in g.P:
				if t == m or t.hp <= 0.0 or not g.in_shape(a, t.x, t.y):
					continue
				if t.team != m.team:
					# pausa a recarga: devolve o tempo que o upd tirou
					for k in ["q", "e", "s", "r"]:
						if float(t.cd.get(k, 0.0)) > 0.0:
							t.cd[k] = float(t.cd[k]) + dt * float(S.get("pausa_recarga", 1.0))
				else:
					for k in ["q", "e", "s", "r"]:
						t.cd[k] = maxf(0.0, float(t.cd.get(k, 0.0)) - dt * float(S.get("bonus_recarga_aliado", 0.6)))
		elif a.get("aion_ult", false) and float(a["t"]) >= float(a["delay"]):
			var S: Dictionary = g.sk(m, "r")
			var tempos: Dictionary = meta(m, "aion_ult_tempos", {})
			for t in g.P:
				if t == m or t.hp <= 0.0 or not g.in_shape(a, t.x, t.y):
					continue
				if t.team != m.team:
					t.frz = maxf(t.frz, 0.15)   # tempo parado: renova enquanto estiver dentro
					tempos[t] = float(tempos.get(t, 0.0)) + dt
				else:
					g.lentidao(t, float(S.get("lentidao_aliado", 0.25)), m)
			m.set_meta("aion_ult_tempos", tempos)
			# projétil inimigo dentro da área também para (main.gd devolve a velocidade)
			for p in g.proj:
				if p["o"].team == m.team or p.get("dead", false):
					continue
				if g.hyp(float(p["x"]) - float(a["x"]), float(p["y"]) - float(a["y"])) <= float(a["r"]) + float(p["r"]):
					if not p.has("aion_vx"):
						p["aion_vx"] = p["vx"]
						p["aion_vy"] = p["vy"]
						p["vx"] = 0.0
						p["vy"] = 0.0
					p["aion_congelado_ate"] = g.gtime + 0.15


# ---------------------------------------------------------------- histórico e SHIFT
static func _registrar_historico(g, m) -> void:
	var janela := float(g.sk(m, "s").get("janela_ampliada", 3.0)) + 0.5
	var hist: Array = meta(m, "aion_historico", [])
	if not hist.is_empty():
		var ultimo: Array = hist[hist.size() - 1]
		# teleporte de renascimento ou round novo: histórico velho não vale
		if g.hyp(m.x - float(ultimo[1]), m.y - float(ultimo[2])) > 400.0:
			hist = []
	hist.append([g.gtime, m.x, m.y, m.hp])
	while hist.size() > 2 and g.gtime - float(hist[0][0]) > janela:
		hist.pop_front()
	m.set_meta("aion_historico", hist)


# ---- Shift: Passo Anterior (volta no tempo; sem histórico, passo curto)
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	var ampliada := _consumir_areia(g, m)
	var janela := float(S.get("janela_ampliada", 3.0)) if ampliada else float(S.get("janela", 2.0))
	var fracao := float(S.get("fracao_ampliada", 1.0)) if ampliada else float(S.get("fracao_recupera", 0.6))
	var hist: Array = meta(m, "aion_historico", [])
	var alvo: Array = []
	for ponto in hist:
		if float(ponto[0]) <= g.gtime - janela:
			alvo = ponto
		else:
			break
	g.spawn_ghost(m)
	g.fx.burst(m.x, m.y - 14.0, COL, 18, 220.0, 0.4, 3.0)
	if alvo.is_empty():
		var d := float(S.get("distancia_reserva", 120.0))
		var p: Vector2 = g.clamp_point(Vector2(m.x + cos(a) * d, m.y + sin(a) * d))
		m.x = p.x
		m.y = p.y
	else:
		var p: Vector2 = g.clamp_point(Vector2(float(alvo[1]), float(alvo[2])))
		m.x = p.x
		m.y = p.y
		var perdido: float = float(alvo[3]) - m.hp
		if perdido > 0.0:
			g.curar(m, perdido * fracao)
	m.kx = 0.0
	m.ky = 0.0
	m.inv = maxf(m.inv, float(S.get("invulneravel", 0.25)))
	m.set_meta("aion_historico", [[g.gtime, m.x, m.y, m.hp]])
	g.fx.burst(m.x, m.y - 14.0, COL, 18, 220.0, 0.4, 3.0)
	g.fx.ring(m.x, m.y + 12.0, 36.0, COL, 0.35, 4.0)
	g.sfx.play("blink", -2.0, 0.8)
