extends RefCounted
# SIMULADOR DO DOJO: tudo que existe no Dojo além do mapa e das opções do ESC.
#   - simulador de herói: um terminal traz qualquer herói, com a vida e as defesas reais dele
#   - faixa de buffs: carga suprema (enche a ult), recarga (zera as habilidades) e os três
#     buffs das partidas (dano, velocidade e regeneração), sempre no mesmo lugar
#   - dummies aliados e inimigos (bonecos de palha de vida fixa), em raias, atirando em linha reta
#   - os aliados ficam feridos e tomam os tiros dos inimigos, para dar o que curar, proteger e ligar
#   - medidor de dano ao lado da barra de vida de cada um
# Lugares, nomes e tempos: data/dojo.json (blocos alvos, aliados, disparos, simulador, carga_suprema, recarga, buffs, medidor).
# Desenho das peças em 3D: arena3d/mapa_dojo.gd. Boneco de palha: arena3d/boneco_treino_3d.gd.
# Dano continua só em combate/combate.gd, que avisa aqui cada golpe (registrar_golpe).

const UI := preload("res://interface/ui.gd")
const E := preload("res://interface/hub/estilo.gd")
const TX := preload("res://interface/hub/textos.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const RECARGA := preload("res://nucleo/recarga.gd")
const TECLA := KEY_F            # tecla do terminal; o texto na tela usa o nome dela


# ---------------------------------------------------------------- dados
static func bloco(g, nome: String) -> Dictionary:
	var b = g.dojo_cfg().get(nome, {})
	return b if b is Dictionary else {}


## Ponto da simulação de um bloco com x e y relativos ao centro.
static func ponto(g, b: Dictionary, cx := "x", cy := "y") -> Vector2:
	return g.CENTER + Vector2(float(b.get(cx, 0.0)), float(b.get(cy, 0.0)))


## Dummy do lado do jogador: vale como aliado de verdade para cura, escudo, elo e ult.
static func aliado(g, m) -> bool:
	return m.dummy and not m.dojo_sim and not g.P.is_empty() and m.team == g.P[0].team


## Boneco de treino que NÃO conta como aliado de ninguém: os inimigos de palha e o herói simulado.
static func so_alvo(g, m) -> bool:
	return m.dummy and not aliado(g, m)


static func boneco_simulado(g):
	for m in g.P:
		if m.dummy and m.dojo_sim:
			return m
	return null


# ---------------------------------------------------------------- montar
static func montar(g) -> void:
	g.dojo_carga_t = 0.0
	g.dojo_recarga_t = 0.0
	g.dojo_tiros.clear()
	g.dojo_dentro.clear()
	_montar_buffs(g)
	var vagas := [0, 0]
	for a in g.dojo_cfg().get("alvos", []):
		if a is Dictionary:
			var time := 0 if str(a.get("time", "inimigo")) == "aliado" else 1
			g.add_dummy(ponto(g, a), str(a.get("nome", "Boneco")), time)
			var m = g.P.back()
			vagas[time] += 1
			m.slot = vagas[time]   # vaga própria no time (0 é o herói): é por ela que o Elo e a Égide sabem quem é quem
			if aliado(g, m):
				m.hp = vida_repouso(g, m)
				m.ghost_hp = m.hp
				m.set_meta("dojo_vida", m.hp)
	var S := bloco(g, "simulador")
	if S.is_empty():
		return
	if g.dojo_sim_cls == "":
		g.dojo_sim_cls = str(S.get("heroi_inicial", "war"))
	trazer(g, g.dojo_sim_cls, g.dojo_sim_skin, false)


## Buffs das partidas em lugar fixo. "fixo" avisa main.gd (step_buffs) para não sortear outro tipo.
static func _montar_buffs(g) -> void:
	g.buffs.clear()
	var B := bloco(g, "buffs")
	for b in B.get("pontos", []):
		var c := ponto(g, b)
		g.buffs.append({"tipo": str(b.get("tipo", "dano")), "x": c.x, "y": c.y, "t": 0.0, "ativo": true, "fixo": true,
			"volta_s": float(B.get("volta_s", 3.0)), "raio_px": float(B.get("raio_px", 28.0))})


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
		g.descartar_lutador(velho)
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
	for id in SKINS.ids(cls):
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
	_firmar_simulado(g)
	_ferir_aliados(g)
	_disparos(g)
	g.dojo_carga_t = maxf(0.0, g.dojo_carga_t - g.DT)
	g.dojo_recarga_t = maxf(0.0, g.dojo_recarga_t - g.DT)
	var m = g.P[0]
	for nome in ["carga_suprema", "recarga"]:
		if not _dentro(g, m, nome):
			g.dojo_dentro.erase(nome)   # saiu, até durante a recarga: a próxima pisada responde
	# pisou, responde: mesmo com tudo cheio o círculo avisa. Parado em cima, só age se precisar.
	# No meio de um dash ou da própria ult espera acabar.
	if g.dojo_carga_t <= 0.0 and m.rage_t <= 0.0 and _pisou(g, m, "carga_suprema", m.ult < 100.0):
		m.ult = 100.0
		m.cd["r"] = 0.0
		g.dojo_carga_t = float(bloco(g, "carga_suprema").get("recarga_s", 1.5))
		_festa(g, "carga_suprema", "config.dojo.ult_pronta", Color(1.0, 0.82, 0.3))
	if g.dojo_recarga_t <= 0.0 and _pisou(g, m, "recarga", _tem_recarga(m)):
		RECARGA.aplicar(m.cd, {}, true)  # no Dojo zera também o tempo da ult
		m.chg.clear()
		m.chg_t.clear()
		g.dojo_recarga_t = float(bloco(g, "recarga").get("recarga_s", 1.5))
		_festa(g, "recarga", "config.dojo.recarga_pronta", Color(0.45, 0.75, 1.0))


static func _dentro(g, m, nome: String) -> bool:
	var b := bloco(g, nome)
	return ponto(g, b).distance_to(Vector2(m.x, m.y)) <= float(b.get("raio_px", 30.0))


## Verdade ao entrar no círculo, ou parado nele quando o jogador precisa do efeito.
static func _pisou(g, m, nome: String, precisa: bool) -> bool:
	var b := bloco(g, nome)
	if b.is_empty() or m.hp <= 0.0:
		return false
	if not _dentro(g, m, nome):
		return false
	if m.dash > 0.0 or m.lock > 0.0:
		return false
	var entrou: bool = not g.dojo_dentro.has(nome)
	g.dojo_dentro[nome] = true
	return entrou or precisa


# o ataque básico não conta: ele está sempre voltando e gastaria o círculo à toa
static func _tem_recarga(m) -> bool:
	for k in ["q", "e", "s", "p", "f", "r"]:  # a ult conta: a recarga do Dojo zera o tempo dela
		if float(m.cd.get(k, 0.0)) > 0.0:
			return true
	return not m.chg_t.is_empty()


static func _festa(g, nome: String, texto: String, cor: Color) -> void:
	var c := ponto(g, bloco(g, nome))
	var m = g.P[0]
	g.aviso_circulo(m, TX.t(texto), cor)
	g.fx.ring(c.x, c.y, 60.0, cor, 0.45, 4.0)
	g.fx.burst(m.x, m.y - 20.0, cor, 24, 240.0, 0.5, 3.0)
	g.sfx.play("buff_surge", -3.0)


## Modo "lutando": o herói simulado desce do altar e joga com o cérebro dos bots (nucleo/bot.gd).
static func lutando(g, m) -> bool:
	return m.dojo_sim and g.dojo_inimigo_modo == "lutando"


## Controle do bot no ESC: o que o jogador mexeu, ou o número do perfil da dificuldade.
static func controle_bot(g, nome: String) -> float:
	var p: Dictionary = g.BOT.CEREBRO.perfil(g.BOT.NIVEIS[clampi(g.diff, 0, 2)])
	return float(g.dojo_bot.get(nome, p.get(nome, 0.5)))


## O herói simulado não sai do altar: empurrão, puxão e esbarrão não movem ele.
static func _firmar_simulado(g) -> void:
	var m = boneco_simulado(g)
	if m == null or lutando(g, m):
		return
	m.x = m.dhome.x
	m.y = m.dhome.y
	m.kx = 0.0
	m.ky = 0.0


# ---------------------------------------------------------------- aliados feridos
## Vida em que o dummy aliado descansa: abaixo da cheia, para a cura ter o que curar.
static func vida_repouso(g, m) -> float:
	return m.maxhp * clampf(float(bloco(g, "aliados").get("vida_repouso", 0.5)), 0.05, 1.0)


## Um tempo depois da última cura, a vida do aliado volta aos poucos para o repouso.
static func _ferir_aliados(g) -> void:
	var A := bloco(g, "aliados")
	for m in g.P:
		if not aliado(g, m):
			continue
		if m.hp > float(m.get_meta("dojo_vida", m.hp)) + 0.01:
			m.set_meta("dojo_cura_t", g.gtime)
		if g.gtime - float(m.get_meta("dojo_cura_t", -99.0)) > float(A.get("espera_s", 4.0)):
			m.hp = move_toward(m.hp, vida_repouso(g, m), m.maxhp * float(A.get("volta_por_s", 0.1)) * g.DT)
		m.set_meta("dojo_vida", m.hp)


# ---------------------------------------------------------------- tiros dos dummies
## Lado para onde o dummy olha: o aliado para a direita, o inimigo para a esquerda.
static func frente(g, m) -> float:
	return 0.0 if m.team == g.P[0].team else PI


## Cada dummy atira reto para o da frente, sem mirar em ninguém. Quem entra na raia leva.
static func _disparos(g) -> void:
	if g.dojo_inimigo_modo != "atirando":
		g.dojo_tiros.clear()
		return
	var D := bloco(g, "disparos")
	if D.is_empty():
		return
	var ordem := {}   # raia (altura) -> atraso, para as três não atirarem juntas
	for m in g.P:
		if not m.dummy or m.dojo_sim:
			continue
		if not ordem.has(m.dhome.y):
			ordem[m.dhome.y] = ordem.size() * float(D.get("atraso_raia_s", 0.3))
		if not g.dojo_tiros.has(m):
			g.dojo_tiros[m] = g.gtime + 0.8 + float(ordem[m.dhome.y])
		if g.gtime < float(g.dojo_tiros[m]):
			continue
		g.dojo_tiros[m] = g.gtime + float(D.get("intervalo_s", 1.8))
		# congelado, atordoado ou fora do lugar: perde a vez
		if m.stun > 0.0 or m.frz > 0.0 or m.dhome.distance_to(Vector2(m.x, m.y)) > 10.0:
			continue
		var a := frente(g, m)
		g.spawn_proj(m, a, float(D.get("velocidade", 330.0)), float(D.get("alcance", 420.0)), float(D.get("raio", 7.0)),
			float(D.get("dano", 20.0)), {"src": "dojo", "col": g.team_col(m), "origem_x": m.x + cos(a) * 20.0, "origem_y": m.dhome.y})


## Tiro de um dummy no inimigo de palha ou no herói simulado: só pisca e balança. Não tira vida e não suja o medidor.
## No dummy aliado o tiro vale, para testar escudo, elo e ult de proteção.
static func tiro_de_treino(g, alvo, atacante) -> bool:
	if g.mode != "treino" or atacante == null or not atacante.dummy or not so_alvo(g, alvo):
		return false
	alvo.flash = maxf(alvo.flash, 0.05)
	return true


# ---------------------------------------------------------------- medidor
## combate.gd chama a cada golpe num boneco, com a vida já descontada.
## Sequência nova zera os números: depois da pausa ou de o boneco ter caído.
static func registrar_golpe(g, t, n: float, continuo: bool) -> void:
	if n <= 0.0:
		return
	if aliado(g, t):
		# aliado não tem medidor. Se cair e nada o salvar, volta para a vida de repouso
		if t.hp <= 0.0 and not g.SK["mori"].segurar(g, t, t.hit_src):
			t.hp = vida_repouso(g, t)
			t.ghost_hp = t.hp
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
		t.dultima_queda_t = t.dqueda_t   # fica visível até cair de novo, mesmo com sequência nova no meio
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
	if m.dultima_queda_t >= 0.0:
		out.append([TX.t("config.dojo.eliminado_em"), ("%.1f s" % m.dultima_queda_t).replace(".", ",")])
	return out


## Medidor ao lado da barra de vida. `a` = topo da barra, em coordenadas de tela.
static func desenhar_medidor(g, m, a: Vector2, barra_larg: float) -> void:
	var linhas := linhas_medidor(g, m)
	if g.gtime - m.dlast_t > float(bloco(g, "medidor").get("mostra_s", 8.0)):
		# medidor cheio some, mas o tempo da última queda fica sempre, numa linha só
		if m.dultima_queda_t < 0.0 or not bool(bloco(g, "medidor").get("mostra_ultima_sempre", true)):
			return
		linhas = [linhas[linhas.size() - 1]]
	var r := Rect2(a.x + barra_larg * 0.5 + 9.0, a.y - 6.0, 128.0, linhas.size() * 14.0 + 8.0)
	g.draw_rect(r, Color(E.NOITE, 0.82))
	g.draw_rect(Rect2(r.position, Vector2(2.0, r.size.y)), E.OURO)
	for i in range(linhas.size()):
		var y := r.position.y + 14.0 + i * 14.0
		var forte: bool = i == 0 or (i == linhas.size() - 1 and m.dultima_queda_t >= 0.0)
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
	_rotulo_buff(g, bloco(g, "carga_suprema"), "config.dojo.carga")
	_rotulo_buff(g, bloco(g, "recarga"), "config.dojo.recarga")
	var B := bloco(g, "buffs")
	for b in B.get("pontos", []):
		_rotulo_buff(g, b.merged(B), "config.dojo.buff_" + str(b.get("tipo", "")))
	g.world_begin()


# em cima do círculo o nome do jogador já ocupa o lugar do rótulo
static func _rotulo_buff(g, b: Dictionary, texto: String) -> void:
	if b.is_empty():
		return
	var p := ponto(g, b)
	if p.distance_to(Vector2(g.P[0].x, g.P[0].y)) > float(b.get("raio_px", 30.0)) * 1.5:
		_rotulo(g, TX.t(texto), g._hud_3d(p.x, p.y, float(b.get("rotulo_altura_m", 2.3))))


static func _rotulo(g, s: String, t: Vector2) -> void:
	UI.text(g, s, Vector2(t.x - 90.0, t.y), 12, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, 180.0, true)
