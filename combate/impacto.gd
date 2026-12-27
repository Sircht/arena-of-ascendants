extends RefCounted
# ---------------------------------------------------------------- impacto (EFEITO)
# Tudo o que o combate MOSTRA ou TOCA, sem mudar o resultado da luta:
# partículas (g.fx), sons (g.sfx), textos/números flutuantes (g.ft), banners,
# hitstop, tremor de tela, zoom e o contador de combo do jogador.
# Quem decide QUANDO chamar é combate/combate.gd (a regra). Aqui só se decide COMO fica.
# Para trocar cor, tamanho de número, som ou intensidade de tremor: mexa aqui.
# Nada aqui deve alterar hp, cd, ult ou status de lutador.
# Numeros e cores do feedback: data/feedback_combate.json.

const FB := preload("res://combate/feedback.gd")


# som posicional: o volume dos próximos sons depende da distância do alvo à câmera
static func preparar_som(g, t) -> void:
	g.sfx.bias = g.dist_db(t.x, t.y)


static func limpar_som(g) -> void:
	g.sfx.bias = 0.0


# som de retorno do PRÓPRIO jogador (acerto, abate, anúncios): nunca abaixa pela distância.
# data/audio.json: "interface e anúncios não" atenuam. Mudar volume: o vol de cada chamada.
static func som_meu(g, kind: String, vol := 0.0, pitch := 1.0) -> void:
	var b: float = g.sfx.bias
	g.sfx.bias = 0.0
	g.sfx.play(kind, vol, pitch)
	g.sfx.bias = b


static func voz_minha(g, cls: String, kind: String, vol := 0.0) -> void:
	var b: float = g.sfx.bias
	g.sfx.bias = 0.0
	g.sfx.play_voice(cls, kind, vol)
	g.sfx.bias = b


static func critico(g, t) -> void:
	g.ft(t, "CRÍTICO!", Color(1, 0.4, 0.2), 18, 0.7)


static func esquiva(g, t, near: bool) -> void:
	g.ft(t, "ESQUIVA PERFEITA!", Color(0.5, 1, 1), 20, 1.0)
	g.sfx.play("dodge")
	g.fx.ring(t.x, t.y + 12.0, 34.0, Color(0.5, 1, 1), 0.3, 3.0)
	g.fx.ring(t.x, t.y + 12.0, 70.0, Color(1, 1, 1), 0.45, 2.0)
	if near:
		g.fx.slow(0.28, 0.25)
		g.fx.screen(Color(0.5, 1, 1), 0.12)
	if t == g.P[0]:
		g.fx.punch_zoom(1.08, Vector2(t.x, t.y), 0.25)


static func parry(g, t, near: bool) -> void:
	g.ft(t, "PARRY!", Color(1, 0.85, 0.3), 26, 1.0)
	if not _receita(g, t, "e_parry"):
		g.sfx.play("parry_confirmacao")
		g.fx.ring(t.x, t.y, 44.0, Color(1, 0.9, 0.5), 0.35, 5.0)
		g.fx.burst(t.x + cos(t.f) * 24.0, t.y - 10.0, Color(1, 0.95, 0.6), 16, 280.0, 0.3, 2.5)
	if near:
		g.fx.slow(0.35, 0.15)
		g.fx.screen(Color(1, 0.95, 0.7), 0.25)
		g.fx.punch_zoom(1.15, Vector2(t.x, t.y), 0.35)
		g.fx.add_shake(6.0)
		g.fx.stop(0.1)
	if t == g.P[0]:
		g.fx.banner("PARRY!", Color(1, 0.85, 0.3), 46, 0.8, 170.0)


# herói com receita própria em data/efeitos_skill/<heroi>.json (ex.: war/e_parry): ela troca o efeito genérico
static func _receita(g, t, skill: String) -> bool:
	var chave := "%s/%s" % [t.cls, skill]
	if not g.fx.EFEITOS.existe(chave):
		return false
	g.fx.skill(chave, t)
	return true


static func bloqueio(g, t) -> void:
	g.ft(t, "bloqueado", Color.GRAY)
	if _receita(g, t, "e_bloqueio"):
		return
	g.sfx.play("block")
	g.fx.burst(t.x + cos(t.f) * 22.0, t.y - 10.0, Color(1, 0.9, 0.6), 6, 180.0, 0.2, 2.0)


# golpe que entrou: som, empurrão de câmera, estrelinha, combo do jogador, faíscas, hitstop, número de dano
static func golpe(g, t, s, n: float, o: Dictionary, near: bool) -> void:
	# peso do golpe (básico, final de combo, skill, ult): data/feedback_combate.json, bloco peso_golpe
	var peso := FB.peso(str(o.get("nivel", "basico")))
	var snd: String = o.get("snd", "hit")
	if snd != "":
		g.sfx.play(snd, 0.0, float(peso["tom"]))
	if s != null and near:
		g.fx.kick(atan2(t.y - s.y, t.x - s.x), float(peso["empurrao"]))
	# estrelinha de impacto nos golpes que não são dano contínuo (maior quanto mais forte)
	if not o.get("dot", false) and n >= 4.0 and near:
		g.fx.anim("brilho_hit", t.x + randf_range(-6, 6), t.y - 34.0 + randf_range(-6, 6), clampf(34.0 + n * 2.2, 40.0, 96.0), {"fps": 24.0, "rot": randf() * TAU})
	if t == g.P[0]:
		g.sfx.play("hurt")
		if n >= 12.0 and not o.get("dot", false):
			g.sfx.play_voice(t.cls, "dor", -6.0)
		g.fx.screen(Color(0.9, 0.1, 0.1), minf(0.4, 0.1 + n * 0.01))
		g.combo_n = 0
		g.combo_left = 0.0
	elif s == g.P[0]:
		g.combo_n += 1
		g.combo_left = g.COMBO_WINDOW
		g.best_combo = maxi(g.best_combo, g.combo_n)
		# o "tick" de acerto sobe de tom a cada golpe do combo
		som_meu(g, "confirm", 0.0, 1.0 + minf(12, g.combo_n) * 0.06)
		if not o.get("dot", false):
			g.registrar_acerto(false)   # X de acerto na mira, data/feedback_combate.json
	g.fx.burst(t.x, t.y - 10.0, Color(1, 0.88, 0.65), clampi(int(n), 3, 16), 150.0 + n * 5.0, 0.3, 2.5)
	# impacto: faíscas na direção do golpe, estrelinha branca, clarão e uma pausa curtinha (hitstop)
	var hit_a := atan2(t.y - s.y, t.x - s.x) if s != null and s != t else randf() * TAU
	var hcol: Color = g.UI.CLS_COL.get(s.cls, Color(1, 0.85, 0.5)) if s != null else Color(1, 0.85, 0.5)
	if n >= 3.0 and not o.get("dot", false):
		g.fx.sparks(t.x, t.y - 14.0, hit_a, hcol.lightened(0.3), int(peso["faiscas"]), 300.0 + minf(n, 50.0) * 8.0)
		g.fx.ring(t.x, t.y - 14.0, 16.0 + minf(20.0, n), Color(1, 1, 1), 0.12, 3.0)
		g.fx.light(t.x, t.y + 8.0, 34.0 + minf(40.0, n * 1.5), hcol, 0.18)
		if s != null and s != t and (s == g.P[0] or t == g.P[0]):
			g.fx.stop(float(peso["pausa_s"]))
		if bool(peso["som_pesado"]) and near:
			g.sfx.play("heavy", -10.0, 1.25)
	if near:
		if float(peso["tremor"]) > 0.0:
			g.fx.add_shake(float(peso["tremor"]))
	# Número de dano na escala atual do jogo (vida na casa dos mil, golpe comum
	# 60 a 95, habilidade 100 a 300): fonte de 15 a 24, crítico até 28 em laranja
	# com rótulo, golpe grande (180+) dourado com "!". A fonte (atacante +
	# habilidade) vai junto para o ft agrupar só repetições da mesma origem.
	var critico := bool(o.get("critico", false))
	var big := n >= 180.0
	var ncol := Color(1, 0.42, 0.12) if critico else (Color(1, 0.82, 0.3) if big else (Color(1, 0.25, 0.3) if t == g.P[0] else Color.WHITE))
	if not near and not big and not critico:
		ncol.a = 0.75
	if g.settings.get("numeros_dano", true):
		var src := str(o.get("src", ""))
		if src == "":
			src = str(t.hit_src)
		var fonte := "%d:%s" % [s.get_instance_id() if s != null else 0, src]
		var nsz := clampi(14 + int(sqrt(maxf(n, 0.0)) * 0.55) + (4 if critico else 0), 15, 28 if critico else 24)
		g.ft(t, str(int(round(n))) + ("!" if big or critico else ""), ncol, nsz, 0.9 if big or critico else 0.72,
			{"fonte": fonte, "critico": critico,
			"pop": FB.num("numero_pop_critico", 0.55) if critico else FB.num("numero_pop", 0.38)})
	if s == g.P[0] and not critico and n >= FB.num("texto_dano_limiar", 180.0) and not o.get("dot", false):
		g.ft(t, FB.texto_impacto("dano_grande"), Color(1, 0.82, 0.3), 20, 0.85)


# atordoado / congelado / preso
static func controle(g, t, k: String) -> void:
	var label := "ENRAIZADO!" if k == "root" else FB.texto_impacto(k)
	g.ft(t, label, Color.html("ffb020"), 13, 0.6)   # flash em maiusculas, familia duro
	g.sfx.play("freeze" if k == "frz" else "stun")
	g.fx.burst(t.x, t.y - 14.0, Color(0.7, 0.95, 1.0) if k == "frz" else Color(1, 0.95, 0.4), 10, 160.0, 0.4, 2.5)


# som da cura de uma vez (poção, abate). O número "+N" sai de numero_cura, chamado por main.gd curar()
static func som_cura(g) -> void:
	g.sfx.play("cura", -8.0)


# "+N" verde de toda vida recuperada. Recebe só o que curou de verdade (vida cheia não mostra nada).
# Cura forte, ou com na_hora, sobe na hora. Pulso pequeno (base, regeneração, elo, roubo de vida) vai
# somando em g.cura_soma e sobe num número só, para não encher a tela.
# Limites: data/feedback_combate.json, bloco numero_cura.
static func numero_cura(g, t, valor: float, na_hora := false) -> void:
	if valor <= 0.0 or t.hp <= 0.0 or not g.settings.get("numeros_dano", true):
		return
	if na_hora or valor >= t.maxhp * FB.cura("na_hora_pct", 0.02):
		_subir_cura(g, t, int(valor), "cura")
		return
	var soma: Dictionary = g.cura_soma.get_or_add(t, {"v": 0.0, "t": 0.0, "parado": 0.0})
	soma["v"] += valor
	soma["parado"] = 0.0


# uma vez por passo da simulação: solta as somas que já deram o tempo, ou cuja cura parou
static func passo_cura(g, dt: float) -> void:
	if g.cura_soma.is_empty():
		return
	for t in g.cura_soma.keys():
		var soma: Dictionary = g.cura_soma[t]
		soma["t"] += dt
		soma["parado"] += dt
		var parou: bool = soma["parado"] >= FB.cura("parou_s", 0.5)
		if t.hp <= 0.0 or (parou and soma["v"] < 1.0):
			g.cura_soma.erase(t)
			continue
		var pronto: bool = soma["t"] >= FB.cura("intervalo_s", 1.0) and soma["v"] >= t.maxhp * FB.cura("minimo_pct", 0.015)
		# tela cheia de números: a cura aos poucos espera, sem tirar o lugar do dano
		if (parou or pronto) and g.txt.size() < int(FB.cura("espera_com_textos", 18.0)):
			_subir_cura(g, t, int(soma["v"]), "cura_aos_poucos")
			g.cura_soma.erase(t)


static func _subir_cura(g, t, n: int, fonte: String) -> void:
	if n < 1:
		return
	var cor := Color(0.5, 1, 0.6)
	if not g.near_player(t, null):
		cor.a = 0.75
	g.ft(t, "+%d" % n, cor, 14 + int(sqrt(float(n)) * 0.55), 0.8, {"fonte": fonte})


# ---------------------------------------------------------------- cartas (todos contra todos)
# carta "volta da morte": o golpe fatal não derrubou
static func volta_da_morte(g, t) -> void:
	g.fx.burst(t.x, t.y - 20.0, Color(1.0, 0.6, 0.25), 30, 260.0, 0.7, 3.5, -160.0)
	g.fx.ring(t.x, t.y + 8.0, 90.0, Color(1.0, 0.8, 0.4), 0.6, 6.0)
	g.fx.light(t.x, t.y - 20.0, 140.0, Color(1.0, 0.6, 0.25), 0.5)
	g.ft(t, "VOLTOU DA MORTE!", Color(1.0, 0.75, 0.35), 18, 1.2)
	g.sfx.bias = g.dist_db(t.x, t.y)
	g.sfx.play("respawn")
	if t == g.P[0]:
		g.fx.banner("VOLTOU DA MORTE!", Color(1.0, 0.75, 0.35), 34, 1.2, 200.0)


# queda com cartas: explosão (Bomba-Relógio / Supernova) e coroa derrubada
static func queda_cartas(g, t, killer, ev: Dictionary) -> void:
	var r: float = ev.get("explodiu", 0.0)
	if r > 0.0:
		g.fx.ring(t.x, t.y + 6.0, r, Color(1.0, 0.55, 0.2), 0.45, 8.0)
		g.fx.burst(t.x, t.y - 10.0, Color(1.0, 0.6, 0.25), 40, 380.0, 0.6, 4.0)
		g.fx.light(t.x, t.y, r * 1.4, Color(1.0, 0.55, 0.2), 0.35)
		g.fx.add_shake(6.0 if g.near_player(t, null) else 2.0)
		g.sfx.bias = g.dist_db(t.x, t.y)
		g.sfx.play("slam")
	if ev.get("coroa", false) and killer != null:
		g.fx.burst(t.x, t.y - 60.0, Color(1.0, 0.85, 0.35), 26, 240.0, 0.8, 3.0, -120.0)
		g.ft(killer, "+%d COROA!" % int(g.ccfg("pontos_por_derrubar_coroa", 2)), Color(1.0, 0.85, 0.35), 18, 1.2)
		if killer == g.P[0]:
			g.fx.banner("COROA DERRUBADA!", Color(1.0, 0.85, 0.35), 36, 1.3, 240.0)
			som_meu(g, "round_win", -6.0)
		elif t == g.P[0]:
			g.fx.banner("PERDEU A COROA", Color(1.0, 0.6, 0.4), 28, 1.2, 240.0)


# carta Pé de Coelho: o golpe passou de raspão
static func sorte(g, t) -> void:
	g.ft(t, "ERROU!", Color(0.6, 1.0, 0.7), 15, 0.6)
	g.fx.burst(t.x, t.y - 20.0, Color(0.6, 1.0, 0.7), 8, 140.0, 0.35, 2.5)


# queda no 3x3 / ffa: explosão, som de abate e banners (a sequência g.streak_n já foi contada pela regra)
static func morte(g, t, killer, helpers: Array) -> void:
	g.ft(t, FB.texto_impacto("abate" if killer == g.P[0] else "caiu"),
		Color(1, 0.35, 0.3) if killer == g.P[0] else Color(1, 0.85, 0.5), 22, 1.1)
	if killer == g.P[0]:
		g.registrar_acerto(true)   # X vermelho de abate na mira
	g.fx.burst(t.x, t.y - 14.0, g.UI.CLS_COL[t.cls], 24, 300.0, 0.6, 3.0)
	g.fx.ring(t.x, t.y + 10.0, 80.0, Color(1, 0.9, 0.5), 0.5, 5.0)
	g.sfx.bias = g.dist_db(t.x, t.y)
	g.sfx.play("kill")
	g.sfx.play("morte", -4.0)
	g.sfx.play_voice(t.cls, "morte", -4.0)
	if killer != null and killer != g.P[0]:
		g.sfx.play_voice(killer.cls, "abate", -8.0)
	if t.team == g.P[0].team and t != g.P[0]:
		som_meu(g, "aliado_cai", -2.0)
	if killer == g.P[0]:
		var names := {1: "ABATE!", 2: "ABATE DUPLO!", 3: "ABATE TRIPLO!", 4: "MASSACRE!"}
		g.fx.banner(names.get(mini(g.streak_n, 4), "MASSACRE!"), Color(1, 0.85, 0.3), 44 + g.streak_n * 4, 1.2, 170.0)
		g.fx.slow(0.4, 0.3)
		g.fx.punch_zoom(1.15, Vector2(t.x, t.y - 20.0), 0.4)
		g.fx.add_shake(8.0)
		som_meu(g, "killconfirm", 0.0, 1.0 + g.streak_n * 0.08)
		voz_minha(g, g.P[0].cls, "abate", -4.0)
		if g.streak_n >= 2:
			som_meu(g, "sequencia_%d" % mini(g.streak_n, 4), -2.0)
	elif helpers.has(g.P[0]):
		g.fx.banner("ASSISTÊNCIA", Color(0.6, 0.9, 1.0), 26, 0.9, 170.0)
		som_meu(g, "assist", -2.0)
	elif t == g.P[0]:
		g.fx.banner("VOCÊ CAIU", Color(1, 0.35, 0.3), 40, 1.4, 200.0)
		g.fx.screen(Color(0.4, 0, 0), 0.5)
		som_meu(g, "round_lose", -4.0)


# Último golpe: o abate que decide o round (1x1, 3x3 e todos contra todos).
# Câmera lenta + zoom em quem caiu + som "golpe_final" bem alto (sem abaixar pela distância)
# e a linha desse abate no feed ganha destaque dourado ("fim") e fica mais tempo na tela.
# Mudar a duração/velocidade: data/balance.json, geral.golpe_final_segundos e geral.golpe_final_velocidade.
static func golpe_final(g, t) -> void:
	if t == null:
		return
	g.fx.golpe_final(t.x, t.y, g.gv("golpe_final_segundos", 1.1), g.gv("golpe_final_velocidade", 0.18))
	var bias: float = g.sfx.bias
	g.sfx.bias = 0.0
	g.sfx.play("golpe_final")
	g.sfx.bias = bias
	for e in g.feed:
		if e["v"] == t:
			e["fim"] = true
			e["t"] = maxf(float(e["t"]), 8.0)
			break
