extends RefCounted
# ATLAS: tanque controlador de zona. Humanoide todo de pedra cinza que carrega
# a esfera do céu nas costas. Controla onde a luta acontece: puxa para a órbita,
# levanta pilares destrutíveis, marcha empurrando e derruba o firmamento.
# Passiva Placas do Firmamento: parado, ganha placas que reduzem o dano;
# andar derruba as placas. Números em data/balance.json -> "atlas".

const COL := Color(0.62, 0.65, 0.70)        # pedra cinza
const CEU := Color(0.16, 0.42, 1.0)         # esfera do céu
const CIANO := Color(0.18, 0.91, 0.96)      # veios e constelação


static func act(g, m) -> void:
	if m.pe and m.cd["e"] <= 0.0:
		e_pilares(g, m)
	elif m.pq and m.cd["q"] <= 0.0:
		q_orbita(g, m)
	elif m.pr and g.ult_ready(m):
		r_firmamento(g, m)
	elif m.fire and m.cd["b"] <= 0.0:
		basico(g, m)


# Passiva: parado de verdade (sem andar e sem dash) acumula placas.
# Cada placa reduz o dano recebido (combate/combate.gd lê atlas_placas).
static func passo(g, m, dt: float) -> void:
	if m.atlas_corrida_t >= 0.0:
		_corrida(g, m, dt)
	var S: Dictionary = g.sk(m, "b")
	var max_placas := int(S.get("placas_max", 4))
	var parado: bool = absf(m.mx) < 0.05 and absf(m.my) < 0.05 and m.dash <= 0.0 and m.hp > 0.0
	if parado:
		m.atlas_parado_t += dt
		var novas: int = mini(max_placas, int(m.atlas_parado_t / maxf(0.1, float(S.get("placas_tempo", 0.8)))))
		if novas > m.atlas_placas:
			m.atlas_placas = novas
			g.fx.ring(m.x, m.y + 14.0, 34.0 + 8.0 * novas, COL, 0.35, 4.0)
			g.fx.burst(m.x, m.y - 30.0, CIANO, 6, 90.0, 0.35, 2.5, -60.0)
	else:
		m.atlas_parado_t = 0.0
		m.atlas_placas = 0


# ---- Botão esquerdo: socos alternados com o tronco girando junto, um
# braço de cada vez (atk1 direito, atk2 esquerdo, clipes em herois_3d.json).
# O terceiro é marretada dos dois punhos para baixo: dano em volta dele,
# círculo inteiro, sem arco frontal. Números em balance.json -> atlas.b.
static func basico(g, m) -> void:
	var S: Dictionary = g.sk(m, "b")
	if m.combo_t <= 0.0:
		m.combo = 0
	var golpe: int = m.combo
	var terceiro: bool = golpe == 2
	m.combo = (m.combo + 1) % 3
	m.combo_t = 1.2
	m.lock = S.get("recarga_final", 0.72) if terceiro else S.get("recarga", 0.46)
	m.lmv = 0.25
	m.cd["b"] = m.lock
	g.set_sp(m, [["atk1"], ["atk2"], ["atk3"]][golpe], m.lock)
	var r: float = S.get("raio_final", 110.0) if terceiro else S.get("raio", 78.0)
	if terceiro:
		# marretada: círculo em volta do Atlas, empurrão radial para fora
		g.add_area({"o": m, "src": "b", "k": "c", "x": m.x, "y": m.y, "r": r,
			"delay": S.get("atraso_final", 0.34),
			"dmg": S.get("dano_final", 150.0),
			"kb": S.get("empurrao_final", 380.0),
			"col": CIANO, "fx": "quake", "snd": "brom_martelo_forte"})
	else:
		g.add_area({"o": m, "src": "b", "k": "f", "x": m.x, "y": m.y, "a": m.f, "r": r,
			"arc": deg_to_rad(S.get("arco", 130.0)), "delay": S.get("atraso", 0.18),
			"dmg": S.get("dano", 95.0), "kb": S.get("empurrao", 110.0),
			"col": COL, "fx": "slash", "snd": "brom_martelo"})
	var adv: float = S.get("avanco_final", 60.0) if terceiro else S.get("avanco", 200.0)
	m.kx += cos(m.f) * adv
	m.ky += sin(m.f) * adv
	g.sfx.play("brom_martelo_forte" if terceiro else "brom_martelo", 0.0, 0.75)
	if terceiro:
		# projeção da marretada: anel inteiro em volta, rachadura no chão
		g.fx.ring(m.x, m.y + 14.0, r, CIANO, 0.45, 7.0)
		g.fx.ring(m.x, m.y + 14.0, r * 0.55, COL, 0.4, 6.0)
		g.fx.burst(m.x, m.y + 10.0, COL, 18, 300.0, 0.5, 4.5, -420.0)
		g.fx.add_shake(5.0)
	else:
		# arco do soco sai do lado do braço que bateu
		var lado: float = 1.0 if golpe == 0 else -1.0
		var px: float = m.x + cos(m.f) * 26.0 - sin(m.f) * 22.0 * lado
		var py: float = m.y + sin(m.f) * 26.0 + cos(m.f) * 22.0 * lado
		g.fx.slash(px, py - 10.0, m.f, r * 0.8, deg_to_rad(S.get("arco", 130.0)), COL, 0.16)
		g.fx.ring(m.x + cos(m.f) * r * 0.7, m.y + sin(m.f) * r * 0.7 + 12.0, 30.0, COL, 0.3, 4.0)


# ---- Q: Órbita Celeste. A esfera gira e puxa quem está em volta para perto do
# Atlas, com dano e lentidão. Quem tenta fugir luta contra a gravidade dele.
static func q_orbita(g, m) -> void:
	var S: Dictionary = g.sk(m, "q")
	var t: Vector2 = g.cur(m, float(S.get("alcance", 160.0)))  # centro no ponto posicionado, alcance honesto
	m.cd["q"] = S.get("recarga", 9.0)
	m.lock = 0.55
	m.lmv = 0.35
	g.set_sp(m, ["q1", "q2", "q3"], 0.55)
	g.add_area({"o": m, "src": "q", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 120.0),
		"delay": S.get("atraso", 0.3), "dur": S.get("duracao", 1.6), "tick": S.get("tick", 0.4),
		"dmg": S.get("dano", 30.0), "pull": S.get("puxao", 300.0), "slow": S.get("lentidao", 0.8),
		"col": CEU, "fx": "zone", "snd": "blackhole"})
	g.fx.ring(t.x, t.y + 14.0, S.get("raio", 120.0), CIANO, 0.6, 5.0)
	g.fx.ring(t.x, t.y + 14.0, S.get("raio", 120.0) * 0.6, CEU, 0.8, 4.0)
	g.sfx.play("blackhole", -2.0, 0.8)


# ---- E: Pilares do Firmamento. Ele abre os bracos, bate as palmas na
# frente do peito e a parede de rocha emerge do chao no impacto: o pilar
# do meio sobe primeiro e os lados logo depois. Barram passagem e tiro e
# tem vida propria: da para derrubar.
static func e_pilares(g, m) -> void:
	var S: Dictionary = g.sk(m, "e")
	m.cd["e"] = S.get("recarga", 12.0)
	var palma: float = S.get("palma_atraso", 0.32)
	m.lock = palma + 0.25
	m.lmv = 0.2
	g.set_sp(m, ["e1", "e2", "e3"], palma + 0.25)
	var t: Vector2 = g.cur(m, S.get("alcance", 240.0))
	var pa: float = m.f + PI * 0.5
	var n: int = int(S.get("blocos", 3))
	var espaco: float = S.get("espacamento", 52.0)
	var intervalo: float = S.get("emergir_intervalo", 0.07)
	# knockup uma vez por inimigo por conjuracao, mesmo com pilares vizinhos
	var atingidos: Array = []
	# ordem de emergencia: centro primeiro, depois os lados
	var ordem: Array = []
	for i in range(n):
		ordem.append(i)
	ordem.sort_custom(func(a, b): return absf(float(a) - (n - 1) * 0.5) < absf(float(b) - (n - 1) * 0.5))
	for pos in range(n):
		var i: int = ordem[pos]
		var k := float(i) - (n - 1) * 0.5
		var wx: float = t.x + cos(pa) * k * espaco
		var wy: float = t.y + sin(pa) * k * espaco
		var atraso: float = palma + intervalo * float(pos)
		g.add_area({"o": m, "src": "", "k": "c", "x": wx, "y": wy, "r": 0.0,
			"delay": atraso, "dmg": 0.0, "col": COL,
			"cb": func(gg, _a):
				gg.walls.append({"x": wx, "y": wy, "r": S.get("raio_bloco", 26.0),
					"hp": S.get("vida_bloco", 320.0), "hp_max": S.get("vida_bloco", 320.0),
					"t": S.get("duracao", 6.0), "t_total": S.get("duracao", 6.0),
					"atlas_pilar": true, "skin": load("res://nucleo/skins_atlas.gd").equipada(g.prof) if not m.bot else "", "dono_time": m.team})
				# pilar surgindo onde alguem esta: joga para cima (jump),
				# dano e atordoamento dos numeros do balance (atlas.e)
				for foe in gg.enemies(m):
					if foe.hp <= 0.0 or foe in atingidos:
						continue
					if Vector2(foe.x - wx, foe.y - wy).length() > S.get("raio_bloco", 26.0) + S.get("knockup_raio_extra", 14.0):
						continue
					atingidos.append(foe)
					var afastamento := Vector2(foe.x - wx, foe.y - wy)
					var direcao_empurrao: float = afastamento.angle() if afastamento.length() > 0.01 else atan2(wy - m.y, wx - m.x)
					var sobe: float = S.get("knockup_duracao", 0.55)
					foe.jump = sobe
					foe.jump_len = sobe
					gg.dmg(foe, S.get("dano", 70.0), m, {"stun": S.get("atordoa", 0.7),
						"kb": S.get("empurrao", 260.0),
						"ka": direcao_empurrao, "src": "e", "snd": "brom_terremoto"})
					gg.fx.ring(foe.x, foe.y + 12.0, 44.0, CIANO, 0.45, 6.0)
					gg.fx.burst(foe.x, foe.y, COL, 16, 240.0, 0.5, 4.0, -380.0)
				gg.fx.ring(wx, wy + 12.0, 38.0, COL, 0.45, 6.0)
				gg.fx.burst(wx, wy, COL, 14, 190.0, 0.5, 3.5, -260.0)
				gg.sfx.play("wall", -4.0, 0.7)})
	# impacto da palma: onda nas maos, rachadura correndo ate a parede
	var hx: float = m.x + cos(m.f) * 34.0
	var hy: float = m.y + sin(m.f) * 34.0
	g.add_area({"o": m, "src": "", "k": "c", "x": hx, "y": hy, "r": 0.0,
		"delay": palma, "dmg": 0.0, "col": CIANO,
		"cb": func(gg, _a):
			gg.fx.ring(hx, hy, 46.0, CIANO, 0.35, 6.0)
			gg.fx.ring(hx, hy, 26.0, Color(1, 1, 1), 0.25, 4.0)
			gg.fx.burst(hx, hy, CIANO, 18, 260.0, 0.4, 3.0)
			for j in range(1, 7):
				var f := float(j) / 7.0
				gg.fx.burst(lerpf(hx, t.x, f), lerpf(hy, t.y, f) + 10.0, COL, 4, 90.0, 0.45, 3.0, -200.0)
			gg.sfx.play("brom_terremoto", -5.0, 0.85)})


# ---- R: Queda do Firmamento. Canaliza erguendo a esfera e derruba o
# firmamento na área marcada: só nuke de dano em área, sem puxar ninguém.
# A marca firmamento desenha o meteoro de céu em arena3d/jogo_base.gd.
static func r_firmamento(g, m) -> void:
	var S: Dictionary = g.sk(m, "r")
	g.spend_ult(m)
	m.lock = S.get("canalizacao", 0.9)
	m.lmv = 0.0
	m.armor = maxf(m.armor, S.get("canalizacao", 0.9))
	g.set_sp(m, ["ult1", "ult2", "ult3", "ult4"], S.get("canalizacao", 0.9))
	var t: Vector2 = g.cur(m, S.get("alcance", 220.0))
	g.add_area({"o": m, "src": "r", "k": "c", "x": t.x, "y": t.y, "r": S.get("raio", 140.0),
		"delay": S.get("canalizacao", 0.9), "dur": S.get("duracao", 0.5), "tick": S.get("tick", 0.5),
		"dmg": S.get("dano", 0.0),
		"end_dmg": S.get("dano_final", 340.0), "end_stun": S.get("atordoa_final", 0.0),
		"col": CEU, "fx": "zone", "snd": "blackhole", "firmamento": true})
	g.fx.ring(t.x, t.y + 14.0, S.get("raio", 140.0), CIANO, 0.9, 6.0)
	g.fx.banner("QUEDA DO FIRMAMENTO!", CIANO, 30, 1.6, 300.0)
	g.sfx.play("ultcast")
	g.sfx.play("blackhole", 0.0, 0.65)


# ---- Shift: Marcha do Colosso. Corrida gradual estilo ult do Sion, por
# 3,2 s e controlada pelo mouse: sai pesado, acelera sem parar, vira mal
# (o giro cai conforme embala) e bate. O WASD nao comanda a corrida, e
# isso e excecao propria dela, independente do slider Mouse no WASD:
# no inimigo, na parede ou no fim, o impacto joga para cima (knockup) e
# atordoa, mais forte quanto mais velocidade juntou. Apertar Shift de novo
# no meio encerra batendo no chao. Numeros em balance.json -> atlas.skills.s.
static func shift(g, m, a: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	# nasce para o mouse, nao para o WASD que o despacho generico mandou
	if bool(S.get("controle_mouse", true)):
		a = m.mira_f
	m.dash = S.get("duracao", 3.2)
	m.dash_preciso = false
	m.steer = false   # o giro e nosso, lento de proposito (passo/_corrida)
	m.atlas_corrida_t = 0.0
	m.atlas_rebocado = null
	m.atlas_reboque_dist = 0.0
	var sp: float = S.get("velocidade_inicial", 250.0)
	m.dvx = cos(a) * sp
	m.dvy = sin(a) * sp
	m.push_list = []
	g.fx.ring(m.x, m.y + 14.0, 52.0, COL, 0.4, 5.0)
	g.sfx.play("brom_avalanche", 0.0, 0.7)


# fracao do embalo: 0 saindo, 1 na velocidade maxima
static func _embalo(S: Dictionary, m) -> float:
	var v0: float = S.get("velocidade_inicial", 250.0)
	var vmax: float = S.get("velocidade_maxima", 700.0)
	return clampf((Vector2(m.dvx, m.dvy).length() - v0) / maxf(1.0, vmax - v0), 0.0, 1.0)


static func _corrida(g, m, dt: float) -> void:
	var S: Dictionary = g.sk(m, "s")
	if m.hp <= 0.0 or m.stun > 0.0 or m.frz > 0.0:
		m.atlas_corrida_t = -1.0
		m.atlas_rebocado = null
		m.dash = 0.0
		return
	m.atlas_corrida_t += dt
	# apertou Shift de novo: bate no chao onde esta, com o embalo que juntou
	if m.ps and m.atlas_corrida_t > 0.15:
		m.ps = false
		_impacto(g, m, S)
		return
	# acelera em curva suave ate o teto, sem tranco
	# acelera em tempo_aceleracao e segura o embalo ate o fim dos 3,2 s
	var tempo_aceleracao: float = maxf(0.1,
		S.get("tempo_aceleracao", S.get("duracao", 3.2)))
	var f: float = clampf(m.atlas_corrida_t / tempo_aceleracao, 0.0, 1.0)
	var sp: float = lerpf(S.get("velocidade_inicial", 250.0),
		S.get("velocidade_maxima", 700.0), f * f * (3.0 - 2.0 * f))
	# direcao pesada controlada pelo mouse: o alvo e sempre a mira, o
	# WASD e ignorado na corrida, e o corpo vira devagar, cada vez mais
	# devagar conforme embala (nao da para fazer curva fechada)
	var alvo := atan2(m.dvy, m.dvx)
	if bool(S.get("controle_mouse", true)):
		alvo = m.mira_f
	elif absf(m.mx) + absf(m.my) > 0.1:
		alvo = atan2(m.my, m.mx)
	elif not m.bot:
		alvo = m.mira_f
	var giro: float = deg_to_rad(lerpf(S.get("giro_inicial_graus", 150.0),
		(float(S.get("giro_inicial_graus", 150.0)) * float(S["giro_final_porcentagem"]) / 100.0 if S.has("giro_final_porcentagem") else float(S.get("giro_final_graus", 80.0))), _embalo(S, m))) * dt
	var na: float = atan2(m.dvy, m.dvx) + clampf(g.adiff(alvo, atan2(m.dvy, m.dvx)), -giro, giro)
	m.dvx = cos(na) * sp
	m.dvy = sin(na) * sp
	m.f = na
	# poeira e tremor crescendo com o embalo
	if randf() < 0.35 + 0.6 * _embalo(S, m):
		g.fx.burst(m.x - cos(na) * 22.0, m.y + 14.0, Color(0.62, 0.58, 0.5, 0.8),
			2, 70.0 + 130.0 * _embalo(S, m), 0.4, 3.5, -160.0)
	# reboque: encostou em inimigo, ele vai na frente empurrado enquanto
	# a corrida dura. Solta no fim, na distancia maxima ou na parede
	# (parede com rebocado da dano extra, ver _impacto).
	if m.atlas_corrida_t > 0.12:
		if m.atlas_rebocado == null:
			for foe in g.enemies(m):
				if foe.hp > 0.0 and Vector2(m.x - foe.x, m.y - foe.y).length() < S.get("raio", 46.0) + 14.0:
					m.atlas_rebocado = foe
					m.atlas_reboque_dist = 0.0
					g.fx.ring(foe.x, foe.y + 14.0, 40.0, CIANO, 0.35, 5.0)
					g.sfx.play("brom_martelo_forte", -2.0, 0.8)
					break
		if m.atlas_rebocado != null:
			var foe = m.atlas_rebocado
			if foe.hp <= 0.0:
				m.atlas_rebocado = null
			else:
				m.atlas_reboque_dist += sp * dt
				var frente: float = S.get("reboque_distancia_frente", 52.0)
				var ponto_frente := Vector2(m.x + cos(na) * frente, m.y + sin(na) * frente)
				# inimigo nao atravessa parede: se o ponto da frente bate
				# em parede, pilar ou construcao, e impacto na parede
				if _bateu_cenario(g, ponto_frente.x, ponto_frente.y, 14.0):
					_impacto(g, m, S, true)
					return
				foe.x = ponto_frente.x
				foe.y = ponto_frente.y
				foe.f = na + PI
				foe.dash = 0.0
				foe.root = maxf(foe.root, 0.15)
				foe.lock = maxf(foe.lock, 0.15)
				if randf() < 0.5:
					g.fx.burst(foe.x - cos(na) * 16.0, foe.y + 12.0, Color(0.62, 0.58, 0.5, 0.85), 2, 90.0, 0.35, 3.0, -140.0)
				if m.atlas_reboque_dist >= S.get("reboque_distancia_maxima", 650.0):
					_impacto(g, m, S)
					return
		# bateu em parede, pilar ou construcao (sem rebocado, impacto normal)
		if _bateu_cenario(g, m.x, m.y, 18.0):
			_impacto(g, m, S, m.atlas_rebocado != null)
			return
	# acabou o folego: bate no chao no fim da corrida
	if m.dash <= dt:
		_impacto(g, m, S)


# ponto bate em parede, pilar ou construcao do cenario?
static func _bateu_cenario(g, x: float, y: float, folga: float) -> bool:
	for w in g.walls:
		if Vector2(x - w["x"], y - w["y"]).length() < float(w["r"]) + folga:
			return true
	for r in g.obstacles:
		var cx := clampf(x, r.position.x, r.end.x)
		var cy := clampf(y, r.position.y, r.end.y)
		if Vector2(x - cx, y - cy).length() < folga:
			return true
	return false


# impacto da corrida: dano, knockup e atordoamento escalam com o embalo
# parede=true: bateu na parede rebocando, dano e atordoamento extras no rebocado
static func _impacto(g, m, S: Dictionary, parede: bool = false) -> void:
	var emb := _embalo(S, m)
	var dano: float = lerpf(S.get("dano", 60.0), S.get("dano_maximo", 190.0), emb)
	var atordoa: float = lerpf(S.get("atordoa", 0.45), S.get("atordoa_maximo", 1.15), emb)
	var raio: float = S.get("raio_impacto", 118.0)
	var dir := atan2(m.dvy, m.dvx)
	var rebocado = m.atlas_rebocado
	m.atlas_rebocado = null
	m.atlas_corrida_t = -1.0
	m.dash = 0.0
	m.lock = maxf(m.lock, 0.35)
	m.lmv = 0.0
	for foe in g.enemies(m):
		if foe.hp <= 0.0 or Vector2(m.x - foe.x, m.y - foe.y).length() > raio:
			continue
		var dano_foe := dano
		var atordoa_foe := atordoa
		if parede and foe == rebocado:
			dano_foe += S.get("reboque_dano_parede_extra", 90.0) * (0.5 + 0.5 * emb)
			atordoa_foe += S.get("reboque_atordoa_parede_extra", 0.5)
		# knockup: sobe no z do jogo e cai atordoado
		foe.jump = atordoa_foe
		foe.jump_len = atordoa_foe
		g.dmg(foe, dano_foe, m, {"stun": atordoa_foe, "kb": S.get("empurrao", 520.0) * (0.5 + 0.5 * emb),
			"ka": dir, "src": "s", "snd": "brom_terremoto"})
	g.fx.ring(m.x, m.y + 14.0, raio, CIANO if emb > 0.66 else COL, 0.5, 7.0)
	g.fx.ring(m.x, m.y + 14.0, raio * 0.55, COL, 0.4, 6.0)
	g.fx.burst(m.x, m.y + 10.0, COL, int(14 + 22 * emb), 260.0 + 260.0 * emb, 0.55, 4.5, -420.0)
	if parede and rebocado != null:
		# leitura do esmagamento na parede: anel ciano no rebocado e tremor maior
		g.fx.ring(rebocado.x, rebocado.y + 14.0, 64.0, CIANO, 0.55, 8.0)
		g.fx.burst(rebocado.x, rebocado.y + 10.0, CIANO, 22, 340.0, 0.5, 4.0, -380.0)
	g.fx.add_shake(4.0 + 9.0 * emb + (5.0 if parede and rebocado != null else 0.0))
	g.sfx.play("brom_terremoto", 0.0, 0.65)
	g.sfx.play("brom_martelo_forte", -2.0, 0.7)
