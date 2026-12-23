extends RefCounted
# SIMULADOR DO DOJO: tudo que existe no Dojo além do mapa e das opções do ESC.
#   - simulador de herói: um terminal traz qualquer herói, com a vida e as defesas reais dele
#   - carga suprema: círculo no chão que enche a ult de quem pisa
#   - dummies aliados e inimigos (bonecos de palha de vida fixa)
#   - medidor de dano ao lado da barra de vida de cada um
# Lugares, nomes e tempos: data/dojo.json (blocos alvos, simulador, carga_suprema, medidor).
# Desenho das peças em 3D: arena3d/mapa_dojo.gd. Boneco de palha: arena3d/boneco_treino_3d.gd.
# Dano continua só em combate/combate.gd, que avisa aqui cada golpe (registrar_golpe).

const UI := preload("res://interface/ui.gd")
const E := preload("res://interface/hub/estilo.gd")
const TX := preload("res://interface/hub/textos.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const TECLA := KEY_F            # tecla do terminal; o texto na tela usa o nome dela


# ---------------------------------------------------------------- dados
static func bloco(g, nome: String) -> Dictionary:
	var b = g.dojo_cfg().get(nome, {})
	return b if b is Dictionary else {}


## Ponto da simulação de um bloco com x e y relativos ao centro.
static func ponto(g, b: Dictionary, cx := "x", cy := "y") -> Vector2:
	return g.CENTER + Vector2(float(b.get(cx, 0.0)), float(b.get(cy, 0.0)))


static func boneco_simulado(g):
	for m in g.P:
		if m.dummy and m.dojo_sim:
			return m
	return null


# ---------------------------------------------------------------- montar
static func montar(g) -> void:
	g.dojo_carga_t = 0.0
	for a in g.dojo_cfg().get("alvos", []):
		if a is Dictionary:
			g.add_dummy(ponto(g, a), str(a.get("nome", "Boneco")), 0 if str(a.get("time", "inimigo")) == "aliado" else 1)
	var S := bloco(g, "simulador")
	if S.is_empty():
		return
	if g.dojo_sim_cls == "":
		g.dojo_sim_cls = str(S.get("heroi_inicial", "war"))
	trazer(g, g.dojo_sim_cls, g.dojo_sim_skin, false)


## Põe o herói escolhido na plataforma, no lugar do anterior. Vida e defesas são as do herói.
static func trazer(g, cls: String, skin := "", avisar := true) -> void:
	if not g.CLS.has(cls):
		return
	var S := bloco(g, "simulador")
	var onde := ponto(g, S, "plataforma_x", "plataforma_y")
	var m = g.make_fighter(cls, onde.x, false)
	m.dummy = true
	m.dojo_sim = true
	m.team = 1
	m.y = onde.y
	m.f = PI * 0.5
	m.dhome = onde
	m.pname = str(g.BAL.get(cls, {}).get("heroi", g.CLS[cls].get("name", cls)))
	m.skin_eq = skin
	var velho = boneco_simulado(g)
	if velho != null:
		# o que ainda ia sair do antigo some junto com ele
		g.proj = g.proj.filter(func(p): return p["o"] != velho)
		g.areas = g.areas.filter(func(a): return a["o"] != velho)
		g.P[g.P.find(velho)] = m
	else:
		g.P.append(m)
	g.dojo_sim_cls = cls
	g.dojo_sim_skin = skin
	if avisar:
		var cor: Color = UI.CLS_COL.get(cls, Color.WHITE)
		g.fx.burst(m.x, m.y - 20.0, cor, 20, 220.0, 0.5, 3.0)
		g.fx.ring(m.x, m.y + 12.0, 46.0, cor, 0.4, 3.0)
		g.sfx.play("respawn", -4.0)


## Skins que dá para escolher para o herói simulado: [[id, nome]], a primeira é a normal.
static func skins_de(cls: String) -> Array:
	var out: Array = [["", TX.t("config.dojo.visual_normal")]]
	for id in ["alpha", "beta"]:
		var s := SKINS.dados(cls, id)
		if not s.is_empty():
			out.append([id, str(s.get("nome", id))])
	return out


# ---------------------------------------------------------------- terminal
static func perto_terminal(g) -> bool:
	var S := bloco(g, "simulador")
	if S.is_empty() or g.P.is_empty() or g.P[0].hp <= 0.0:
		return false
	return ponto(g, S).distance_to(Vector2(g.P[0].x, g.P[0].y)) <= float(S.get("raio_px", 90.0))


# ---------------------------------------------------------------- cada passo da simulação
static func passo(g) -> void:
	g.dojo_carga_t = maxf(0.0, g.dojo_carga_t - g.DT)
	var C := bloco(g, "carga_suprema")
	if C.is_empty() or g.dojo_carga_t > 0.0:
		return
	var m = g.P[0]
	# ult já cheia não gasta o buff; no meio de um dash ou da própria ult também não
	if m.hp <= 0.0 or m.ult >= 100.0 or m.rage_t > 0.0 or m.dash > 0.0 or m.lock > 0.0:
		return
	var c := ponto(g, C)
	if c.distance_to(Vector2(m.x, m.y)) > float(C.get("raio_px", 40.0)):
		return
	m.ult = 100.0
	m.cd["r"] = 0.0
	g.dojo_carga_t = float(C.get("recarga_s", 1.5))
	var cor := Color(1.0, 0.82, 0.3)
	g.ft(m, TX.t("config.dojo.ult_pronta"), cor, 20, 1.0)
	g.fx.ring(c.x, c.y, 60.0, cor, 0.45, 4.0)
	g.fx.burst(m.x, m.y - 20.0, cor, 24, 240.0, 0.5, 3.0)
	g.sfx.play("buff_surge", -3.0)


# ---------------------------------------------------------------- medidor
## combate.gd chama a cada golpe num boneco, com a vida já descontada.
## Sequência nova zera os números: depois da pausa ou de o boneco ter caído.
static func registrar_golpe(g, t, n: float, continuo: bool) -> void:
	if n <= 0.0:
		return
	if t.dnova or g.gtime - t.dlast_t > recupera_s(g):
		t.dnova = false
		t.dhits.clear()
		t.dtotal = 0.0
		t.dbig = 0.0
		t.dgolpes = 0
		t.dinicio = g.gtime
		t.dqueda_t = -1.0
	t.dhits.append([g.gtime, n])
	t.dtotal += n
	t.dbig = maxf(t.dbig, n)
	t.dlast = n
	t.dlast_t = g.gtime
	if not continuo:
		t.dgolpes += 1   # queimadura e outros danos por segundo não contam como golpe
	if t.hp <= 0.0:
		# caiu: guarda quanto demorou e volta inteiro para a próxima tentativa
		t.dqueda_t = g.gtime - t.dinicio
		t.dnova = true
		t.hp = t.maxhp
		t.ghost_hp = t.maxhp
		g.ft(t, TX.t("config.dojo.eliminado"), Color(1.0, 0.45, 0.35), 20, 1.1)


static func recupera_s(g) -> float:
	return float(bloco(g, "medidor").get("recupera_s", 3.0))


## Linhas do medidor: [rótulo, valor].
static func linhas_medidor(g, m) -> Array:
	var out: Array = [[TX.t("config.dojo.dps"), "%d" % roundi(g.dummy_dps(m))],
		[TX.t("config.dojo.total"), "%d" % roundi(m.dtotal)],
		[TX.t("config.dojo.maior"), "%d" % roundi(m.dbig)],
		[TX.t("config.dojo.golpes"), "%d" % m.dgolpes]]
	if m.dqueda_t >= 0.0:
		out.append([TX.t("config.dojo.eliminado_em"), ("%.1f s" % m.dqueda_t).replace(".", ",")])
	return out


## Medidor ao lado da barra de vida. `a` = topo da barra, em coordenadas de tela.
static func desenhar_medidor(g, m, a: Vector2, barra_larg: float) -> void:
	if g.gtime - m.dlast_t > float(bloco(g, "medidor").get("mostra_s", 8.0)):
		return
	var linhas := linhas_medidor(g, m)
	var r := Rect2(a.x + barra_larg * 0.5 + 9.0, a.y - 6.0, 128.0, linhas.size() * 14.0 + 8.0)
	g.draw_rect(r, Color(E.NOITE, 0.82))
	g.draw_rect(Rect2(r.position, Vector2(2.0, r.size.y)), E.OURO)
	for i in range(linhas.size()):
		var y := r.position.y + 14.0 + i * 14.0
		var forte: bool = i == 0 or i == 4
		UI.text(g, linhas[i][0], Vector2(r.position.x + 8.0, y), 10, E.APAGADO)
		UI.text(g, linhas[i][1], Vector2(r.position.x + 8.0, y), 12 if forte else 11, E.OURO_CLARO if forte else E.MARFIM,
			HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14.0, forte)


# ---------------------------------------------------------------- nomes das peças do mapa
static func desenhar_rotulos(g) -> void:
	if not g.render3d or not g.proj3d.is_valid():
		return
	g.screen_begin()
	var S := bloco(g, "simulador")
	if not S.is_empty():
		var p := ponto(g, S)
		var t: Vector2 = g._hud_3d(p.x, p.y, float(S.get("rotulo_altura_m", 2.9)))
		if perto_terminal(g):
			var s := TX.t("config.dojo.trazer_heroi")
			var larg := UI.body_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 36.0
			var r := Rect2(t.x - larg * 0.5, t.y - 12.0, larg, 24.0)
			g.draw_rect(r, Color(E.NOITE, 0.88))
			g.draw_rect(r, E.OURO, false, 1.0)
			var tecla := Rect2(r.position + Vector2(4, 4), Vector2(16, 16))
			g.draw_rect(tecla, E.OURO_CLARO)
			UI.text(g, OS.get_keycode_string(TECLA), Vector2(tecla.position.x, tecla.end.y - 3.5), 12, E.NOITE, HORIZONTAL_ALIGNMENT_CENTER, 16.0)
			UI.text(g, s, Vector2(tecla.end.x + 6.0, r.end.y - 7.5), 13, E.MARFIM)
		else:
			_rotulo(g, TX.t("config.dojo.simulador"), t)
	var C := bloco(g, "carga_suprema")
	if not C.is_empty():
		var p := ponto(g, C)
		# em cima do círculo o nome do jogador já ocupa o lugar do rótulo
		if p.distance_to(Vector2(g.P[0].x, g.P[0].y)) > float(C.get("raio_px", 40.0)) * 1.6:
			_rotulo(g, TX.t("config.dojo.carga"), g._hud_3d(p.x, p.y, float(C.get("rotulo_altura_m", 2.3))))
	g.world_begin()


static func _rotulo(g, s: String, t: Vector2) -> void:
	UI.text(g, s, Vector2(t.x - 90.0, t.y), 12, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, 180.0, true)
