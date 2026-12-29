extends RefCounted
# O bot e o Tekton (herois/skills_tekton.gd): como ele joga com os obeliscos e como os outros lidam com eles.
# Quem enfrenta não atravessa linha acesa nem parede da pirâmide, sai de baixo dela enquanto sobe e, sem o Tekton ao
# alcance, quebra o obelisco mais perto.

const FOLGA := 34.0   # distância que o bot guarda de linha acesa e de parede


## Tektons inimigos com alguma coisa no chão, no mesmo plano que `m`.
static func _donos(g, m) -> Array:
	return g.P.filter(func(t): return not t.tekton_obes.is_empty() and t.team != m.team and t.no_plano(m) and t.hp > 0.0)


## Direção corrigida: tira do rumo a parte que bate em linha acesa ou parede.
static func rumo(g, m, quer: Vector2) -> Vector2:
	var T = g.SK["tekton"]
	var eu := Vector2(m.x, m.y)
	for t in _donos(g, m):
		var barreiras := []
		if T.na_ult(g, t):
			var q: Array = t.tekton_pir
			var falta: float = float(q[6]) - g.gtime
			if falta > 0.0 and T.dentro(q, eu):
				# ainda subindo: corre para a parede mais perto, se dá tempo de passar
				var saida := Vector2.INF
				for i in 3:
					var p := Geometry2D.get_closest_point_to_segment(eu, T.canto(q, i), T.canto(q, (i + 1) % 3))
					if p.distance_to(eu) < eu.distance_to(saida):
						saida = p
				if eu.distance_to(saida) + 16.0 < falta * float(g.CLS[m.cls]["spd"]) * 0.9 and saida.distance_to(eu) > 1.0:
					return (saida - eu).normalized()
			for i in 3:
				if T.parede(q, i):
					barreiras.append([T.canto(q, i), T.canto(q, (i + 1) % 3)])
		if not t.tekton_linha.is_empty() and g.gtime < float(t.tekton_linha[1]):
			barreiras.append_array(T.linhas_do_e(g, t))
		for b in barreiras:
			var perto := Geometry2D.get_closest_point_to_segment(eu, b[0], b[1])
			var fora := eu - perto
			var dist := fora.length()
			if dist > FOLGA:
				continue
			fora = fora / dist if dist > 1.0 else (b[1] - b[0]).normalized().orthogonal()
			var contra := quer.dot(fora)
			if contra < 0.0:
				quer -= fora * contra
			quer += fora * (1.0 - dist / FOLGA) * 0.6
	return quer


## Obelisco inimigo que vale bater agora, ou Vector2.INF. `ocupado` = já tem inimigo ao alcance do básico.
static func quebrar(g, m, ocupado: bool, alcance: float) -> Vector2:
	if ocupado:
		return Vector2.INF
	var T = g.SK["tekton"]
	var eu := Vector2(m.x, m.y)
	var melhor := Vector2.INF
	var perto := 0.0
	for t in _donos(g, m):
		var preso: bool = T.na_ult(g, t) and T.dentro(t.tekton_pir, eu)
		var ate := 260.0 if preso else alcance + 30.0   # preso vai até um canto; solto só bate no que está na mão
		for o in T.de_pe(g, t):
			var p := Vector2(o[0], o[1])
			var nota := ate - p.distance_to(eu) + float(o[3]) * 25.0   # o que já apanhou cai antes
			if p.distance_to(eu) < ate and nota > perto and g.gtime > float(o[2]) + float(g.BAL["tekton"].get("protegido", 1.0)) - 0.3:
				perto = nota
				melhor = p
	return melhor


# ---------------------------------------------------------------- o bot que joga de Tekton
## Obelisco dele que dobra o tiro no alvo, ou Vector2.INF.
static func espelho(g, m, f) -> Vector2:
	var S: Dictionary = g.sk(m, "b")
	var eu := Vector2(m.x, m.y)
	var alvo := Vector2(f.x, f.y)
	for o in g.SK["tekton"].de_pe(g, m):
		var p := Vector2(o[0], o[1])
		if p.distance_to(eu) < float(S.get("alcance", 288.0)) * 0.95 and p.distance_to(alvo) < float(S.get("alcance_dobra", 192.0)) * 0.85 and g.BOT.linha_tiro(g, eu, p) and g.BOT.linha_tiro(g, p, alvo):
			return p
	return Vector2.INF


## Põe o obelisco no alvo ou logo depois dele, para a linha com o que já está de pé passar por cima; fecha a linha
## com alguém em cima; prende na pirâmide; e foge para o obelisco mais longe do perigo.
static func skills(g, m, f, d: float, u: Vector2, r: float, ult: bool, erro: Vector2, previsao: float) -> void:
	var T = g.SK["tekton"]
	var q: Dictionary = g.sk(m, "q")
	var e: Dictionary = g.sk(m, "e")
	var rr: Dictionary = g.sk(m, "r")
	var eu := Vector2(m.x, m.y)
	var vf := Vector2(f.vx, f.vy)
	var onde := func(tempo: float) -> Vector2: return g.BOT.ponto_previsto(Vector2(f.x, f.y), vf, tempo, previsao, erro)
	if float(m.cd.get("s", 0.0)) <= 0.0 and d < 130.0 and (m.hp < m.maxhp * 0.45 or r < 0.25) and not T.na_ult(g, m):
		var longe := []
		for o in T.de_pe(g, m):
			var p := Vector2(o[0], o[1])
			if p.distance_to(eu) < float(g.sk(m, "s").get("alcance", 336.0)) and p.distance_to(Vector2(f.x, f.y)) > 150.0:
				if longe.is_empty() or p.distance_to(Vector2(f.x, f.y)) > longe[0].distance_to(Vector2(f.x, f.y)):
					longe = [p]
		if not longe.is_empty():
			m.ps = true
			m.ax = longe[0].x
			m.ay = longe[0].y
			return
		if m.hp < m.maxhp * 0.45:
			g.BOT._dash_para(m, -u)
			return
	if ult and d < float(rr.get("alcance", 264.0)) and f.inv <= 0.0:
		var c: Vector2 = onde.call(float(rr.get("atraso", 0.6)))
		m.ax = c.x
		m.ay = c.y
		m.pr = true
		return
	if float(m.cd.get("e", 0.0)) <= 0.0 and r < 0.8:
		var ali: Vector2 = onde.call(float(e.get("atraso", 0.3)))
		for l in T.linhas_do_e(g, m):
			if g.distancia_segmento(ali.x, ali.y, l[0].x, l[0].y, l[1].x, l[1].y) < 26.0 or Geometry2D.segment_intersects_segment(Vector2(f.x, f.y), onde.call(0.9), l[0], l[1]) != null:
				m.pe = true
				return
	# Q guarda 3 cargas: com carga acumulada o bot gasta sem segurar, um obelisco por canto do triângulo em volta do alvo
	var cargas_q: int = g.charges(m, "q") if g.has_method("charges") else 1
	var vontade := 0.6 + 0.25 * float(maxi(0, cargas_q - 1))
	if float(m.cd.get("q", 0.0)) <= 0.0 and cargas_q > 0 and d < float(q.get("alcance", 264.0)) + 30.0 and r < vontade and not T.na_ult(g, m):
		var ali: Vector2 = onde.call(float(q.get("atraso", 0.6)))
		var liga := float(g.BAL["tekton"].get("liga", 240.0))
		var par := Vector2.INF
		for o in T.de_pe(g, m):
			var p := Vector2(o[0], o[1])
			if p.distance_to(ali) < liga - 45.0 and p.distance_to(ali) > 50.0 and p.distance_to(ali) < par.distance_to(ali):
				par = p
		if par != Vector2.INF:
			ali += (ali - par).normalized() * 34.0   # ainda fere, e a linha nova passa pelo alvo
		var de_pe: int = T.de_pe(g, m).size()
		if de_pe > 0 and cargas_q > 1:
			# segundo e terceiro Q fecham o triângulo em volta do alvo, sem empilhar no mesmo ponto
			ali += Vector2.from_angle(m.f + TAU * float(de_pe) / 3.0) * 62.0
		m.ax = ali.x
		m.ay = ali.y
		m.pq = true
