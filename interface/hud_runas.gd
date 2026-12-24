extends RefCounted
# TELA DA DISPUTA DAS RUNAS: placar do topo (pontos dos dois times, três runas e relógio do ciclo),
# barra de captura sobre a pedra, marcas no minimapa e avisos. Só lê g.runas e g.pontos_time; a regra
# mora em nucleo/modo_runas.gd. Os avisos são montados em cada PC, do ponto de vista de quem joga.

const UI := preload("res://interface/ui.gd")
const CORES := preload("res://interface/cores_leitura.gd")
const REGRA := preload("res://nucleo/modo_runas.gd")
const OURO := Color(0.94, 0.72, 0.32)
const NEUTRO := Color(0.80, 0.80, 0.84)
const NOITE := Color(0.03, 0.04, 0.08, 0.82)
const ORDEM_TELA := [2, 0, 1]      # no topo, na ordem do mapa: runa do oeste, do centro e do leste

static var _lido := 0              # último aviso já mostrado neste PC
static var _descontos: Array = []  # números que sobem ao lado do placar: [time, pontos perdidos, tempo que resta]
static var _avisou_ciclo := -1
static var _msec := 0
static var _mostra := [150.0, 150.0]   # a barra desce devagar até o valor de verdade


static func cor_time(g, time: int) -> Color:
	if time < 0:
		return NEUTRO
	return CORES.cor_relacao("aliado" if time == g.visao_time() else "inimigo")


static func comecar(g) -> void:
	_zerar()
	g._aviso_local("DISPUTA DAS RUNAS", OURO, 40, "round_1")
	g._aviso_local("Zere os %d pontos do outro time: abate vale %d, runa vale %d" % [int(REGRA.n("pontos_iniciais", 150)),
		int(REGRA.n("perda_por_abate", 6)), int(REGRA.n("perda_por_captura", 1))], Color.WHITE, 20)


static func _zerar() -> void:
	_lido = 0
	_descontos = []
	_avisou_ciclo = -1
	var cheio := REGRA.n("pontos_iniciais", 150)
	_mostra = [cheio, cheio]


# ------------------------------------------------------------------ avisos (chamado uma vez por quadro)
static func avisar(g) -> void:
	if g.runas.is_empty() or g.P.is_empty() or g.fx == null:
		return
	if int(g.runas["avisos_n"]) < _lido:
		_zerar()   # partida nova no convidado
	var eu: int = g.P[0].team
	for a in g.runas["avisos"]:
		if int(a[0]) <= _lido:
			continue
		_lido = int(a[0])
		_um_aviso(g, eu, str(a[1]), int(a[2]), int(a[3]))
	# últimos segundos do ciclo
	var resta := float(g.runas["ciclo_t"])
	if g.state == "play" and resta <= REGRA.n("aviso_ciclo_s", 15.0) and _avisou_ciclo != int(g.runas["ciclo"]):
		_avisou_ciclo = int(g.runas["ciclo"])
		var c: Array = REGRA.contagem(g)
		var dif: int = c[eu] - c[1 - eu]
		var texto := "FIM DO CICLO EM %d s · RUNAS EMPATADAS" % int(ceil(resta))
		if dif > 0:
			texto = "FIM DO CICLO EM %d s · SEGURE AS RUNAS" % int(ceil(resta))
		elif dif < 0:
			texto = "FIM DO CICLO EM %d s · TOME UMA RUNA" % int(ceil(resta))
		g._aviso_local(texto, OURO, 24, "zona_aviso")


static func _um_aviso(g, eu: int, tipo: String, time: int, valor: int) -> void:
	var nosso := time == eu
	var bom := CORES.cor_relacao("aliado").lightened(0.35)
	var ruim := CORES.cor_relacao("inimigo").lightened(0.25)
	match tipo:
		"abate":
			_desconto(1 - time, valor, 1.6)
		"captura":
			_desconto(1 - time, int(REGRA.n("perda_por_captura", 1)), 1.6)
			g._aviso_local("%s %s" % [REGRA.NOMES[valor], "É NOSSA" if nosso else "É DO INIMIGO"], bom if nosso else ruim, 24,
				"brilho_cristal" if nosso else "zona_borda")
		"interrompida":
			# a espera é guardada pela posição na lista do anfitrião
			if nosso and g.runas["espera"].has(int(g.net.my_idx) if g.net.is_client_match() else 0):
				g._aviso_local("CAPTURA INTERROMPIDA", ruim, 22, "bate_parede")
		"ciclo":
			if time < 0:
				g._aviso_local("CICLO EMPATADO · RUNAS NEUTRAS", Color.WHITE, 30, "round")
				return
			_desconto(1 - time, valor, 2.4)
			g._aviso_local(("O INIMIGO PERDE %d PONTOS" if nosso else "SEU TIME PERDE %d PONTOS") % valor, bom if nosso else ruim, 34,
				"round_win" if nosso else "round_lose")
			g._aviso_local("Novo ciclo: as três runas estão neutras", Color.WHITE, 18)


# perdas seguidas do mesmo time somam num número só
static func _desconto(time: int, valor: int, segundos: float) -> void:
	for d in _descontos:
		if int(d[0]) == time:
			d[1] = int(d[1]) + valor
			d[2] = segundos
			return
	_descontos.append([time, valor, segundos])


# ------------------------------------------------------------------ topo da tela
static func desenhar(g) -> void:
	if g.runas.is_empty() or g.P.is_empty() or g.pontos_time.size() < 2:
		return
	var agora := Time.get_ticks_msec()
	var dt := clampf(float(agora - _msec) / 1000.0, 0.0, 0.1)
	_msec = agora
	var eu: int = g.visao_time()
	g.draw_rect(Rect2(384, 6, 192, 62), NOITE)
	g.draw_rect(Rect2(384, 6, 192, 62), Color(OURO, 0.7), false, 1.5)
	# relógio do ciclo
	var resta := maxi(0, int(ceil(float(g.runas["ciclo_t"]))))
	var perto: bool = resta <= int(REGRA.n("aviso_ciclo_s", 15))
	var cor_t := Color(1.0, 0.55, 0.35) if perto and int(g.gtime * 3.0) % 2 == 0 else Color.WHITE
	UI.title(g, "%d:%02d" % [resta / 60, resta % 60], Vector2(384, 28), 19, cor_t, HORIZONTAL_ALIGNMENT_CENTER, 192.0)
	# três runas: cor do dono, e um arco enquanto alguém canaliza
	for k in range(3):
		if k >= g.runas["lista"].size():
			break
		var r: Dictionary = g.runas["lista"][ORDEM_TELA[k]]
		_icone_runa(g, Vector2(432 + k * 48, 49), 12.0, int(r["dono"]), r)
	for lado in range(2):
		var time: int = eu if lado == 0 else 1 - eu
		_lado(g, lado, time, dt)
	_previsao(g, eu)
	_renascer(g)
	_na_base(g)
	for d in _descontos:
		d[2] = float(d[2]) - dt
	_descontos = _descontos.filter(func(d): return float(d[2]) > 0.0)


# metade do placar: barra de pontos crescendo do relógio para fora, número grande e retratos do time
static func _lado(g, lado: int, time: int, dt: float) -> void:
	var cor := cor_time(g, time)
	var pts := int(g.pontos_time[time])
	var cheio := REGRA.n("pontos_iniciais", 150)
	_mostra[time] = move_toward(float(_mostra[time]), float(pts), maxf(12.0, absf(float(_mostra[time]) - pts) * 2.0) * dt)
	var barra := Rect2(176, 12, 204, 20) if lado == 0 else Rect2(580, 12, 204, 20)
	g.draw_rect(barra.grow(2.0), NOITE)
	for par in [[float(_mostra[time]), Color(1, 1, 1, 0.55)], [float(pts), cor]]:
		var w := barra.size.x * clampf(float(par[0]) / cheio, 0.0, 1.0)
		g.draw_rect(Rect2(barra.end.x - w if lado == 0 else barra.position.x, barra.position.y, w, barra.size.y), par[1])
	g.draw_rect(Rect2(barra.position, Vector2(barra.size.x, 6)), Color(1, 1, 1, 0.16))
	g.draw_rect(barra.grow(2.0), Color(OURO, 0.55), false, 1.0)
	UI.title(g, str(pts), Vector2(barra.position.x + 8, 30), 21, Color.WHITE,
		HORIZONTAL_ALIGNMENT_RIGHT if lado == 0 else HORIZONTAL_ALIGNMENT_LEFT, barra.size.x - 16.0)
	var i := 0
	for m in g.P:
		if m.team != time or i >= 5:
			continue
		var x := barra.end.x - 26.0 - i * 31.0 if lado == 0 else barra.position.x + i * 31.0
		var q := Rect2(x, 38, 26, 26)
		var caido: bool = m.hp <= 0.0
		UI.portrait(g, m.cls, q, caido)
		g.draw_rect(q, OURO if m == g.P[0] else Color(cor, 0.9), false, 1.5)
		if caido:
			UI.text(g, str(int(ceil(m.respawn))), Vector2(x, 56), 14, Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 26.0, true)
		elif time == g.visao_time():
			# vida só do próprio time: a do inimigo entregaria quem está fora da visão
			g.draw_rect(Rect2(x, 65, 26, 3), Color(0, 0, 0, 0.7))
			g.draw_rect(Rect2(x, 65, 26.0 * clampf(m.hp / maxf(1.0, m.maxhp), 0.0, 1.0), 3), Color(0.35, 0.95, 0.5))
		i += 1
	for d in _descontos:
		if int(d[0]) != time:
			continue
		var x := barra.position.x - 46.0 if lado == 0 else barra.end.x + 6.0
		UI.title(g, "-%d" % int(d[1]), Vector2(x, 30.0), 20, Color(1.0, 0.45, 0.35, clampf(float(d[2]) * 1.5, 0.0, 1.0)),
			HORIZONTAL_ALIGNMENT_RIGHT if lado == 0 else HORIZONTAL_ALIGNMENT_LEFT, 40.0)


# o que acontece se o ciclo acabar agora
static func _previsao(g, eu: int) -> void:
	var c: Array = REGRA.contagem(g)
	var dif: int = c[eu] - c[1 - eu]
	if dif == 0:
		return
	var perda: int = REGRA.perda_do_ciclo(absi(dif))
	UI.text(g, ("No fim do ciclo o inimigo perde %d" if dif > 0 else "No fim do ciclo seu time perde %d") % perda, Vector2(384, 82), 11,
		cor_time(g, eu if dif > 0 else 1 - eu).lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, 192.0, true)


static func _renascer(g) -> void:
	var m = g.P[0]
	if g.state != "play" or m.hp > 0.0 or g.adm_fantasma:
		return
	UI.title(g, "VOCÊ VOLTA EM %d" % int(ceil(m.respawn)), Vector2(0, 402), 22, OURO, HORIZONTAL_ALIGNMENT_CENTER, 960.0)


# aviso de base: proteção na sua, perigo na do inimigo
static func _na_base(g) -> void:
	var m = g.P[0]
	if g.state != "play" or m.hp <= 0.0 or g.adm_fantasma:
		return
	var de: int = REGRA.base_em(g, m.x, m.y)
	if de == m.team:
		UI.text(g, "SUA BASE · protegido" + (", recuperando vida" if m.hp < m.maxhp - 1.0 else ""), Vector2(0, 468), 14, CORES.cor_relacao("aliado").lightened(0.45), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	elif de >= 0:
		UI.title(g, "BASE INIMIGA · SAIA", Vector2(0, 468), 22, Color(1.0, 0.42, 0.35, 0.7 + 0.3 * sin(g.gtime * 9.0)), HORIZONTAL_ALIGNMENT_CENTER, 960.0)


# símbolo do pilar que se canaliza: a mesma pedra do mapa, com o pé dourado, na cor do dono.
# O arco em volta mostra a captura em andamento.
static func _icone_runa(g, c: Vector2, raio: float, dono: int, r: Dictionary) -> void:
	var cor := cor_time(g, dono)
	g.draw_circle(c, raio + 3.0, Color(0, 0, 0, 0.6))
	var forma := PackedVector2Array([Vector2(0, -1.0), Vector2(0.34, -0.66), Vector2(0.50, 0.52), Vector2(-0.50, 0.52), Vector2(-0.34, -0.66)])
	for i in range(forma.size()):
		forma[i] = c + forma[i] * raio
	g.draw_colored_polygon(forma, cor.darkened(0.25) if dono < 0 else cor)
	g.draw_colored_polygon(PackedVector2Array([forma[0], c + Vector2(0, 0.52) * raio, forma[3], forma[4]]), cor.lightened(0.35))
	g.draw_rect(Rect2(c + Vector2(-0.68, 0.52) * raio, Vector2(1.36, 0.30) * raio), OURO)
	var sinal := PackedVector2Array([c + Vector2(0, -0.42) * raio, c + Vector2(0.20, -0.08) * raio, c + Vector2(0, 0.26) * raio, c + Vector2(-0.20, -0.08) * raio])
	g.draw_colored_polygon(sinal, Color(0.05, 0.06, 0.12, 0.85))
	forma.append(forma[0])
	g.draw_polyline(forma, Color(1, 1, 1, 0.85), 1.2)
	if r["quem"] != null:
		var k := clampf(float(r["t"]) / REGRA.n("capturar_s", 4.0), 0.0, 1.0)
		g.draw_arc(c, raio + 3.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(k, 0.02), 28, cor_time(g, r["quem"].team).lightened(0.2), 2.5)


# símbolo da base: torre com ameias e porta, na cor do time
static func _icone_base(g, c: Vector2, raio: float, cor: Color) -> void:
	var forma := PackedVector2Array([Vector2(-0.80, 0.80), Vector2(-0.62, -0.20), Vector2(-0.86, -0.34), Vector2(-0.86, -0.86), Vector2(-0.46, -0.86), Vector2(-0.46, -0.56),
		Vector2(-0.20, -0.56), Vector2(-0.20, -0.86), Vector2(0.20, -0.86), Vector2(0.20, -0.56), Vector2(0.46, -0.56), Vector2(0.46, -0.86), Vector2(0.86, -0.86),
		Vector2(0.86, -0.34), Vector2(0.62, -0.20), Vector2(0.80, 0.80)])
	for i in range(forma.size()):
		forma[i] = c + forma[i] * raio
	g.draw_circle(c, raio + 3.0, Color(0, 0, 0, 0.6))
	g.draw_colored_polygon(forma, cor)
	g.draw_rect(Rect2(c + Vector2(-0.24, 0.16) * raio, Vector2(0.48, 0.64) * raio), Color(0.05, 0.06, 0.12, 0.9))
	forma.append(forma[0])
	g.draw_polyline(forma, Color(1, 1, 1, 0.9), 1.2)


# ------------------------------------------------------------------ sobre o mundo
## Runa embaixo do cursor (ou da mira do controle); -1 = nenhuma. Vale a pedra inteira na tela, não só o pé.
static func no_cursor(g) -> int:
	if g.runas.is_empty() or g.P.is_empty() or g.state != "play":
		return -1
	var mira: Vector2 = g.local_controls()["aim"]
	var mouse: Vector2 = g.get_global_mouse_position()
	var melhor := -1
	var perto := INF
	for i in range(g.runas["lista"].size()):
		var p := Vector2(float(g.runas["lista"][i]["x"]), float(g.runas["lista"][i]["y"]))
		var d := mira.distance_to(p) / (1.1 * REGRA.PPM)
		if g.render3d and not g.CTRL.usando_controle:
			var pe: Vector2 = g.head(p.x, p.y, 8.0)
			var topo: Vector2 = g.head(p.x, p.y, 88.0)
			d = minf(d, mouse.distance_to(Geometry2D.get_closest_point_to_segment(mouse, pe, topo)) / maxf(16.0, pe.distance_to(topo) * 0.36))
		if d <= 1.0 and d < perto:
			perto = d
			melhor = i
	return melhor


## Barra de captura em cima da pedra, e a dica para quem está perto ou com o cursor numa runa que pode tomar.
static func no_mundo(g) -> void:
	if g.runas.is_empty() or g.P.is_empty() or g.adm_fantasma:
		return
	var cursor := no_cursor(g)
	for i in range(g.runas["lista"].size()):
		var r: Dictionary = g.runas["lista"][i]
		var p := Vector2(float(r["x"]), float(r["y"]))
		var quem = r["quem"]
		var eu = g.P[0]
		var dentro: bool = eu.hp > 0.0 and REGRA.no_circulo(eu, r)
		var topo: Vector2 = g.head(p.x, p.y, 118.0) if g.render3d else g.transform * (p + Vector2(0, -70))
		if quem != null and g.seen_by(g.visao_time(), quem):
			g.screen_begin()
			var cor := cor_time(g, quem.team)
			var caixa := Rect2(topo.x - 48.0, topo.y, 96, 9)
			g.draw_rect(caixa.grow(2.0), Color(0, 0, 0, 0.8))
			g.draw_rect(Rect2(caixa.position, Vector2(caixa.size.x * clampf(float(r["t"]) / REGRA.n("capturar_s", 4.0), 0.0, 1.0), caixa.size.y)), cor)
			g.draw_rect(caixa.grow(2.0), Color(OURO, 0.8), false, 1.0)
			UI.text(g, "CAPTURANDO" if quem.team == g.visao_time() else "INIMIGO CAPTURANDO", Vector2(topo.x - 90.0, topo.y - 5.0), 12, Color.WHITE,
				HORIZONTAL_ALIGNMENT_CENTER, 180.0, true)
			g.world_begin()
		elif eu.hp > 0.0 and int(r["dono"]) != eu.team and (dentro or cursor == i):
			g.screen_begin()
			g.draw_rect(Rect2(topo.x - 106.0, topo.y - 24.0, 212, 19), Color(0, 0, 0, 0.62))
			UI.text(g, "Clique na runa para capturar" if dentro else "Chegue mais perto para capturar", Vector2(topo.x - 110.0, topo.y - 10.0), 13, OURO.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, 220.0, true)
			g.world_begin()


## Bases e runas no minimapa (interface/minimapa.gd passa a conta que converte a posição, o quadro e o tamanho
## dos símbolos). Com zoom, o que está fora do quadro encosta na borda: dá para saber para que lado fica.
static func no_minimapa(g, ponto: Callable, quadro: Rect2, simb := 1.0) -> void:
	var bases: Array = g.runas.get("bases", [])
	var borda := quadro.grow(-7.0 * simb - 1.0)
	for i in range(bases.size()):
		var c: Vector2 = ponto.call(Vector2(float(bases[i][0]), float(bases[i][1])))
		var raio: float = ponto.call(Vector2(float(bases[i][0]) + REGRA.base("raio_m", 6.5) * REGRA.PPM, float(bases[i][1]))).x - c.x
		var cor := cor_time(g, i)
		if quadro.grow(-raio).has_point(c):
			g.draw_circle(c, raio, Color(cor, 0.35))
			g.draw_arc(c, raio, 0.0, TAU, 28, cor.lightened(0.2), 1.5)
		_icone_base(g, c.clamp(borda.position, borda.end), 6.5 * simb, cor)
	for r in g.runas.get("lista", []):
		_icone_runa(g, (ponto.call(Vector2(float(r["x"]), float(r["y"]))) as Vector2).clamp(borda.position, borda.end), 7.5 * simb, int(r["dono"]), r)


# ------------------------------------------------------------------ placar do TAB e fim
static func linha_do_time(g, time: int) -> String:
	return "%d pontos · runas: %d" % [g.pontos_do_time(time), REGRA.contagem(g)[time]]


static func fim(g) -> void:
	var venc: int = g.vencedor_pontos_final()
	var eu: int = g.P[0].team
	var titulo := "EMPATE" if venc == -2 else ("VITÓRIA" if venc == eu else "DERROTA")
	var cor := OURO if venc == eu else (Color.WHITE if venc == -2 else CORES.cor_relacao("inimigo").lightened(0.2))
	g.draw_rect(Rect2(-400, 226, 1760, 132), Color(0.02, 0.03, 0.06, 0.78))
	g.draw_line(Vector2(-400, 226), Vector2(1360, 226), Color(cor, 0.7), 2.0)
	g.draw_line(Vector2(-400, 358), Vector2(1360, 358), Color(cor, 0.7), 2.0)
	UI.title(g, titulo, Vector2(0, 288), 50, cor, HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	UI.text(g, "%d x %d" % [g.pontos_do_time(eu), g.pontos_do_time(1 - eu)] + ("  ·  tempo esgotado" if str(g.runas.get("por", "")) == "tempo" else ""),
		Vector2(0, 318), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	if g.msg_t > 0.35:
		UI.text(g, "ESPAÇO continua", Vector2(0, 345), 11, Color(1, 1, 1, 0.55 + 0.25 * sin(g.gtime * 4.0)), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
