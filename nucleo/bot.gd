extends RefCounted
# ---------------------------------------------------------------- IA DOS BOTS
# Tudo que o bot "pensa" mora aqui: escolher o alvo, andar pelo mapa sem prender em parede,
# mirar, desviar e usar as skills. main.gd só chama BOT.alvo(g, m) e BOT.pensar(g, m, alvo, dt).
# Tudo recebe `g` = o main.gd. Só roda no PC que simula a partida (anfitrião ou jogo solo).
#
# DIFICULDADE: os números ficam em data/balance.json -> "bots" -> "facil" / "normal" / "dificil".
#   reacao          segundos entre uma decisão e outra (skills, desvio)
#   erro_mira       quantos px a mira erra, no máximo
#   previsao        0..1: quanto o bot adianta a mira para onde o alvo está andando
#   desvio          chance de usar o SHIFT para fugir de um projétil/área que vai acertar
#   uso_skill       multiplica a vontade de usar Q/E/SHIFT (1 = sempre que dá)
#   ult_espera      segundos que o bot espera com a ultimate pronta antes de usar
#   cadencia        0..1: quanto do tempo o bot fica atacando quando já está no alcance
#   pocao_vida      usa a poção com a vida abaixo desta fração
#   carta_aleatoria chance de pegar uma carta qualquer em vez da melhor (modo caos)
#   dividir_alvos   modo caos: quanto o bot evita o alvo que outros bots já estão caçando
#   esquiva_andando chance de sair andando da frente de um tiro/área quando não usa o SHIFT
#   vida_recuo      abaixo desta fração da vida, e com menos vida que o alvo, o bot se afasta um pouco
#   recuo_segundos  quanto tempo dura esse afastamento (depois volta a lutar)
#   recuo_espera    segundos até poder se afastar de novo
#   busca_buff      distância (px) em que vai pegar um buff do mapa (0 = ignora)
#   recuo           0..1: herói de longe, chance de recuar quando o inimigo chega perto (senão anda de lado)
#
# CÉREBRO: a escolha do que fazer (atacar, caçar, manter distância, recuar, buff, zona, ult, poção, carta) fica em
# nucleo/bot_decisao.gd, com o que o bot enxerga vindo de nucleo/bot_estado.gd e os números em data/ia_bots.json.
# Este arquivo é o corpo: anda, mira, desvia e aperta as teclas para cumprir a decisão.
#
# ONDE MUDAR: comportamento de cada herói em `skills()`; caminho/paredes em `livre()` e `caminho()`.

const ESTADO := preload("res://nucleo/bot_estado.gd")
const CONTAS := preload("res://nucleo/contas.gd")   # contas em C++, quando a biblioteca abre
const CEREBRO := preload("res://nucleo/bot_decisao.gd")
const SIRIUS := preload("res://nucleo/bot_sirius.gd")   # Sirius: carga da Lança, hora de virar Raijin e feixe
const OBELISCOS := preload("res://nucleo/bot_obeliscos.gd")   # Tekton: jogar com ele e contra ele
const RAIO := 18.0          # folga do corpo (px) para não raspar em parede, pilar ou água
const CELULA := 24.0        # tamanho do quadrado da grade de caminhos (px)
const DESVIO_FIRME := 0.6   # segundos sem dar meia-volta depois de escolher por onde desviar
const PLANO_S := 0.1       # Disputa das Runas: de quanto em quanto tempo o bot escolhe de novo a runa
const NIVEIS := ["facil", "normal", "dificil"]
# valores usados se faltar algo no balance.json (os mesmos do arquivo)
const PADRAO := {
	"facil": {"reacao": 0.65, "erro_mira": 55.0, "previsao": 0.35, "desvio": 0.12, "uso_skill": 0.4, "ult_espera": 3.0,
		"cadencia": 0.45, "pocao_vida": 0.25, "carta_aleatoria": 0.6, "dividir_alvos": 0.4, "recuo": 0.3, "passeio_frac": 0.6,
		"esquiva_andando": 0.1, "vida_recuo": 0.0, "recuo_segundos": 0.0, "recuo_espera": 12.0, "busca_buff": 150.0},
	"normal": {"reacao": 0.32, "erro_mira": 24.0, "previsao": 0.7, "desvio": 0.35, "uso_skill": 0.8, "ult_espera": 1.2,
		"cadencia": 0.78, "pocao_vida": 0.35, "carta_aleatoria": 0.3, "dividir_alvos": 0.4, "recuo": 0.55, "passeio_frac": 0.6,
		"esquiva_andando": 0.4, "vida_recuo": 0.22, "recuo_segundos": 1.5, "recuo_espera": 9.0, "busca_buff": 300.0},
	"dificil": {"reacao": 0.2, "erro_mira": 14.0, "previsao": 0.9, "desvio": 0.6, "uso_skill": 1.0, "ult_espera": 0.4,
		"cadencia": 0.9, "pocao_vida": 0.4, "carta_aleatoria": 0.1, "dividir_alvos": 0.4, "recuo": 0.8, "passeio_frac": 0.35,
		"esquiva_andando": 0.75, "vida_recuo": 0.3, "recuo_segundos": 2.0, "recuo_espera": 7.0, "busca_buff": 450.0},
}

# grade de caminhos do mapa atual (refeita quando o mapa muda)
static var _grade: AStarGrid2D = null
static var _chave := ""
static var _org := Vector2.ZERO


# número de dificuldade do bot (m.ai_nivel >= 0 vale só para ele; -1 = a dificuldade escolhida no menu)
static func nivel(g, m) -> int:
	return clampi(m.ai_nivel if m.ai_nivel >= 0 else g.diff, 0, 2)


static func cfg(g, m, k: String) -> float:
	var nome: String = NIVEIS[nivel(g, m)]
	var d: Dictionary = g.BAL.get("bots", {}).get(nome, {})
	return float(d.get(k, PADRAO[nome].get(k, 0.0)))


# Perfil do cérebro: o do próprio bot (ai_perfil) ou o da dificuldade. No Dojo, os controles do ESC entram por cima.
static func perfil(g, m) -> Dictionary:
	var p: Dictionary = CEREBRO.perfil(m.ai_perfil if m.ai_perfil != "" else NIVEIS[nivel(g, m)])
	return p.merged(g.dojo_bot, true) if m.dojo_sim else p


# Pensa de novo a cada "reacao" segundos e guarda a decisão em m.ai_dec. Recuo tem duração e descanso (data/ia_bots.json):
# sem isso o bot passaria a rodada fugindo.
static func decidir(g, m, f, dt: float) -> void:
	m.ai_dec_t -= dt
	m.ai_retirada_t -= dt
	if m.ai_dec_t > 0.0:
		return
	m.ai_dec_t = cfg(g, m, "reacao")
	var p := perfil(g, m)
	if not bool(p.get("decide", false)):
		m.ai_dec = {}
		return
	var e := ESTADO.ler(g, m, f, float(p["raio_luta_m"]) * 24.0)
	var d := CEREBRO.decidir(e, p)
	if d["acao"] == "recuar":
		if m.ai_retirada_t <= -float(p["recuo_espera"]):
			m.ai_retirada_t = float(p["recuo_segundos"])
		elif m.ai_retirada_t <= 0.0:
			d["acao"] = "atacar"
			d["motivo"] = "já recuou há pouco"
	if d["acao"] in ["recuar", "manter"]:
		d["rumo"] = rumo_fuga(g, m, e)
	m.ai_dec = d


# Melhor direção para abrir distância: longe de todos os inimigos perto, com chão livre à frente,
# para o lado do aliado e sem sair da zona.
static func rumo_fuga(g, m, e: Dictionary) -> Vector2:
	var pos: Vector2 = e["pos"]
	var quer := Vector2.ZERO
	for o in e["inimigos"]:
		quer += (pos - o["pos"]).normalized() * 100.0 / maxf(40.0, o["dist"])
	for a in e["aliados"]:
		quer += (a["pos"] - pos).normalized() * 0.4
	var zona: Dictionary = e["zona"]
	if zona["ativa"] and zona["margem"] < 200.0:
		quer += (zona["centro"] - pos).normalized() * (1.0 - zona["margem"] / 200.0)
	var base: Vector2 = quer.normalized() if quer.length() > 0.05 else Vector2.RIGHT * m.ai_sd
	var melhor := base
	var nota := -INF
	for i in range(12):
		var d := base.rotated(i * TAU / 12.0)
		var n: float = d.dot(base) + (0.0 if linha_livre(g, pos, pos + d * 130.0, 6.0) else -1.0)
		if zona["ativa"] and g.zone_u(pos.x + d.x * 130.0, pos.y + d.y * 130.0) > 1.0:
			n -= 1.0
		if n > nota:
			nota = n
			melhor = d
	return melhor


# Combina antecipação e erro de mira. O peso da previsão não escala o erro:
# o erro vem do tier e continua independente da precisão da antecipação.
static func ponto_previsto(posicao: Vector2, velocidade: Vector2, tempo: float, peso: float, erro: Vector2 = Vector2.ZERO) -> Vector2:
	var precisao := clampf(peso, 0.0, 1.0)
	return posicao + velocidade * tempo * precisao + erro


# ---------------------------------------------------------------- alvo
# inimigo visto mais perto, com preferência por quem está com pouca vida. No modo caos os bots
# caçam quem usa a coroa e evitam se amontoar todos no mesmo alvo.
static func alvo(g, m):
	m.ai_tg_t -= g.DT
	if m.ai_tg_t > 0.0 and g.alive(m.ai_tg) and not m.ai_tg.na_base and m.ai_tg.team != m.team and m.ai_tg.no_plano(m) and g.seen_by(m.team, m.ai_tg) and (g.crown == null or m.ai_tg == g.crown):
		return m.ai_tg
	m.ai_tg_t = 0.6 + randf() * 0.6
	var best = null
	var bs := INF
	var meu_perfil := perfil(g, m)
	# A escolha anterior de cada bot já vale para o próximo. Contar uma vez por
	# decisão, nunca guardar entre bots ou quadros.
	var perseguidores := {}
	if g.mode == "ffa" or g.mode == "caos":
		for x in g.P:
			if x.team != m.team and x.hp > 0.0 and x.ai_tg != null and x.ai_tg != x:
				perseguidores[x.ai_tg] = int(perseguidores.get(x.ai_tg, 0)) + 1
	for o in g.enemies(m):
		if o.na_base:
			continue   # Disputa das Runas: protegido na base dele, não adianta bater
		if not g.seen_by(m.team, o) and not (o == g.crown and g.mode in ["ffa", "caos"]):
			continue
		var sc: float = g.hyp(o.x - m.x, o.y - m.y) * (0.6 + 0.4 * o.hp / o.maxhp)
		# bot entende a meta e o matchpoint: em matchpoint foca quem cai fácil
		# para fechar o round; rival em matchpoint, caça o mais fraco e a coroa
		# para salvar o round e manter o matchpoint aberto
		if g.has_method("pontos_do_time"):
			var falta_meu: int = g.meta_pontos_partida - g.pontos_do_time(m.team)
			var falta_rival: int = g.meta_pontos_partida - g.pontos_do_time(o.team)
			if falta_meu <= g.pcfg("pontos_eliminacao", 100) + g.pcfg("pontos_round", 200):
				sc *= 0.55 + 0.45 * o.hp / o.maxhp
			if falta_rival <= g.pcfg("pontos_eliminacao", 100) + g.pcfg("pontos_round", 200):
				sc *= 0.7
				if o == g.crown:
					sc *= 0.6
			if g.has_method("em_matchpoint"):
				if g.em_matchpoint(m.team):
					sc *= 0.5 + 0.5 * o.hp / o.maxhp
				if g.em_matchpoint(o.team):
					sc *= 0.55
					if o == g.crown:
						sc *= 0.6
		if g.mode == "ffa" or g.mode == "caos":
			if o == g.crown:
				sc *= g.ccfg("bots_cacam_coroa", 0.7)
			if o == m.nemesis and g.modv(m, "vinganca") > 0.0:
				sc *= g.ccfg("bots_cacam_rancor", 0.8)
			# quantos outros (de outros times) já estão caçando esse alvo
			var n := int(perseguidores.get(o, 0))
			sc *= 1.0 + cfg(g, m, "dividir_alvos") * n
		# confronto ruim afasta, confronto bom atrai (data/ia_bots.json -> confrontos)
		sc *= CEREBRO.peso_alvo(m.cls, o.cls, meu_perfil)
		if sc < bs:
			bs = sc
			best = o
	m.ai_tg = best
	return best if best != null else g.foe(m)


# ---------------------------------------------------------------- onde dá para andar
# o ponto (x, y) está livre para um lutador? Olha a borda da arena, o chão (água/buraco),
# os obstáculos do mapa e (com paredes = true) as paredes de skill, como a Muralha de Gelo.
static func livre(g, x: float, y: float, folga: float = RAIO, paredes: bool = true, obs: Array = []) -> bool:
	if not (g.floor_on and g.floor_free) or g.render3d:
		# borda da arena redonda: a folga também afasta da borda (folga pequena = só não sair do chão)
		if g.ellipse_u(x, y) > 0.955 - folga * 0.0015:
			return false
	if g.floor_on and not g.render3d:
		var CH = g.CH
		var f2 := folga * 0.75
		if not (CH.walk_ok(g, x, y) and CH.walk_ok(g, x + f2, y) and CH.walk_ok(g, x - f2, y)
				and CH.walk_ok(g, x, y + f2 * 0.7) and CH.walk_ok(g, x, y - f2 * 0.7)):
			return false
	var p := Vector2(x, y)
	var lista: Array = obs if not obs.is_empty() else g.obstacles
	if CONTAS.mapa != null:
		if CONTAS.mapa.dentro(lista, p, folga, 0) >= 0:
			return false
	else:
		for r: Rect2 in lista:
			if r.grow(folga).has_point(p):
				return false
	if paredes:
		for w in g.walls:
			if g.hyp(x - w["x"], y - w["y"]) < w["r"] + folga:
				return false
	return true


# só os obstáculos perto do trecho a-b (para não testar o mapa inteiro a cada passo)
static func obs_perto(g, a: Vector2, b: Vector2, folga: float) -> Array:
	var caixa := Rect2(a, Vector2.ZERO).expand(b).grow(folga + 2.0)
	var out: Array = []
	if CONTAS.mapa != null:
		out = CONTAS.mapa.perto(g.obstacles, caixa)
	else:
		for r: Rect2 in g.obstacles:
			if caixa.intersects(r):
				out.append(r)
	if out.is_empty():
		out.append(Rect2(-99999, -99999, 1, 1))   # lista nunca vazia (vazia = "use todos")
	return out


# dá para andar em linha reta de a até b?
static func linha_livre(g, a: Vector2, b: Vector2, folga: float = RAIO) -> bool:
	if CONTAS.mapa != null and g.render3d:
		return CONTAS.mapa.linha(g.obstacles, g.walls, Rect2(g.CENTER, g.HALF3D), a, b, folga)
	var obs := obs_perto(g, a, b, folga)
	var n := maxi(1, int(a.distance_to(b) / 14.0))
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if not livre(g, p.x, p.y, folga, true, obs):
			return false
	return true


# Direção para sair do perigo da zona, ou zero se já está seguro com margem.
# O ponto seguro vem do ZoneManager; a rota continua sendo o A* dos bots.
static func rumo_zona_segura(g, m) -> Vector2:
	if g.mode not in ["ffa", "3x3"]:
		return Vector2.ZERO
	var pos := Vector2(m.x, m.y)
	var fora: bool = g.zone_u(m.x, m.y) > 1.0
	var risco_alto: bool = fora and (m.hp / maxf(1.0, m.maxhp) < 0.45 or g.zona_dano_atual() >= 0.03)
	m.ai_zona_t -= g.DT
	if m.ai_zona_t > 0.0 and not risco_alto:
		return m.ai_zona_rumo
	m.ai_zona_t = g.zone_manager.decisao_bot
	if not g.zona_precisa_seguranca(pos):
		m.ai_zona_rumo = Vector2.ZERO
		return Vector2.ZERO
	var destino: Vector2 = g.zona_ponto_seguro(pos)
	# No fim, espalha os bots pelo anel seguro em vez de empilhar todos no centro.
	var estado: Dictionary = g.zona_estado()
	if float(estado["raio_futuro_m"]) < 6.0:
		var centro: Vector2 = g.zone_manager.centro_futuro()
		var raio_seguro := maxf(0.0, destino.distance_to(centro))
		var ang := (destino - centro).angle() + float(m.slot) * 0.55
		destino = centro + Vector2(cos(ang), sin(ang)) * raio_seguro
	if pos.distance_to(destino) < 8.0:
		m.ai_zona_rumo = (g.zone_manager.centro_futuro() - pos).normalized()
	else:
		m.ai_zona_rumo = caminho(g, m, destino)
	return m.ai_zona_rumo


# o tiro passa de a até b? (projéteis batem nos obstáculos, mas voam por cima da água)
static func linha_tiro(g, a: Vector2, b: Vector2) -> bool:
	# mesma lista que o projétil usa (main.gd): cobertura baixa e beirada de platô não param tiro
	var caixa := Rect2(a, Vector2.ZERO).expand(b)
	for r: Rect2 in (g.obstacles_tiro if not g.obstacles_tiro.is_empty() else g.obstacles):
		var obstaculo := r.grow(4.0)
		if obstaculo.intersects(caixa):
			var n := maxi(1, int(a.distance_to(b) / 12.0))
			for i in range(1, n):
				if obstaculo.has_point(a.lerp(b, float(i) / n)):
					return false
	for w in g.walls:
		var c := Vector2(w["x"], w["y"])
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < w["r"]:
			return false
	return true


# ---------------------------------------------------------------- grade de caminhos (A*)
static func grade(g) -> AStarGrid2D:
	var area: Rect2
	if g.floor_on and not g.render3d:
		area = Rect2(g.CH.origin(g), Vector2(g.floor_cols, g.floor_rows) * g.CH.cell_size(g))
	elif g.render3d:
		area = Rect2(g.CENTER - g.HALF3D, g.HALF3D * 2.0)
	else:
		area = Rect2(g.CENTER - g.RAD, g.RAD * 2.0)
	var chave := "%s|%s|%s|%d|%d|%s|%s" % [g.map_name, str(area), str(hash(g.obstacles)), hash(g.floor_cells), int(g.floor_free), str(g.floor_on), str(g.render3d)]
	if _grade != null and chave == _chave:
		return _grade
	var w := maxi(1, int(ceil(area.size.x / CELULA)))
	var h := maxi(1, int(ceil(area.size.y / CELULA)))
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, w, h)
	a.cell_size = Vector2(CELULA, CELULA)
	a.offset = area.position + Vector2(CELULA, CELULA) * 0.5
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.update()
	for cy in range(h):
		for cx in range(w):
			var p: Vector2 = a.offset + Vector2(cx, cy) * CELULA
			if not livre(g, p.x, p.y, RAIO - 4.0, false):
				a.set_point_solid(Vector2i(cx, cy), true)
	_grade = a
	_chave = chave
	_org = area.position
	return a


# quadrado livre da grade mais perto do ponto p
static func celula_livre(a: AStarGrid2D, p: Vector2) -> Vector2i:
	var c := Vector2i(floori((p.x - _org.x) / CELULA), floori((p.y - _org.y) / CELULA))
	c = c.clamp(Vector2i.ZERO, a.region.size - Vector2i.ONE)
	if not a.is_point_solid(c):
		return c
	for r in range(1, 6):
		var best := Vector2i(-1, -1)
		var bd := INF
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != r or not a.is_in_boundsv(q) or a.is_point_solid(q):
					continue
				var d := (a.offset + Vector2(q) * CELULA).distance_to(p)
				if d < bd:
					bd = d
					best = q
		if best.x >= 0:
			return best
	return c


# direção (comprimento 1) para chegar ao ponto `destino` desviando de tudo. Em linha reta quando dá;
# senão segue o caminho da grade, sempre mirando no ponto mais longe do caminho que já está à vista.
static func caminho(g, m, destino: Vector2) -> Vector2:
	var pos := Vector2(m.x, m.y)
	if pos.distance_to(destino) < 4.0:
		return Vector2.ZERO
	m.ai_linha_t -= g.DT
	if m.ai_linha_t <= 0.0 or m.ai_linha_alvo.distance_to(destino) > 40.0:
		m.ai_linha_t = 0.25
		m.ai_linha_alvo = destino
		m.ai_linha_ok = linha_livre(g, pos, destino)
	if m.ai_linha_ok:
		m.ai_path = PackedVector2Array()
		return (destino - pos).normalized()
	# recalcula o caminho de tempos em tempos ou quando o destino andou bastante
	m.ai_path_t -= g.DT
	if m.ai_path.is_empty() or m.ai_path_t <= 0.0 or m.ai_path_alvo.distance_to(destino) > 60.0:
		m.ai_path_t = 0.5
		m.ai_path_alvo = destino
		var a := grade(g)
		m.ai_path = a.get_point_path(celula_livre(a, pos), celula_livre(a, destino), true)
		# pula os pontos do começo que já dá para cortar em linha reta
		var corte := 0
		for i in range(mini(m.ai_path.size(), 10) - 1, 0, -1):
			if linha_livre(g, pos, m.ai_path[i]):
				corte = i
				break
		if corte > 0:
			m.ai_path = m.ai_path.slice(corte)
	# chegou no ponto: vai para o próximo
	while m.ai_path.size() > 1 and pos.distance_to(m.ai_path[0]) < CELULA * 0.75:
		m.ai_path = m.ai_path.slice(1)
	if m.ai_path.is_empty():
		return (destino - pos).normalized()
	var alvo_p: Vector2 = m.ai_path[0]
	if pos.distance_to(alvo_p) < 2.0:
		return (destino - pos).normalized()
	return (alvo_p - pos).normalized()


# desvio fino: se a direção desejada bate em algo logo à frente (parede de skill, outro canto),
# gira aos poucos para o lado até achar caminho livre. Depois de escolher um desvio, não dá meia-volta por
# DESVIO_FIRME segundos: num beco ou na frente de pilares ele mudava de ideia a cada passo e não saía do lugar.
static func desviar(g, m, quer: Vector2) -> Vector2:
	m.ai_desvio_t = maxf(0.0, m.ai_desvio_t - g.DT)
	var l := quer.length()
	if l < 0.05:
		return quer
	var base := quer / l
	var pos := Vector2(m.x, m.y)
	var obs := obs_perto(g, pos - Vector2(70, 70), pos + Vector2(70, 70), RAIO)
	var d := _direcao_desvio(g, m, base, pos, obs)
	if m.ai_desvio_t > 0.0 and d.dot(m.ai_desvio) < 0.0 and _reto_livre(g, pos, m.ai_desvio, obs, 2.0):
		return m.ai_desvio * maxf(l, 0.8)
	if d == base:
		return quer
	m.ai_desvio = d
	m.ai_desvio_t = DESVIO_FIRME
	return d * maxf(l, 0.8)


# a direção livre mais perto da desejada (a própria `base` se nada atrapalha)
static func _direcao_desvio(g, m, base: Vector2, pos: Vector2, obs: Array) -> Vector2:
	# indo para um ponto do caminho que já foi conferido: basta olhar até ele. Olhar além fazia o bot
	# desviar da quina que o próprio caminho ia contornar e ficar dançando no mesmo lugar.
	var ate := 52.0
	if not m.ai_path.is_empty():
		var falta: Vector2 = m.ai_path[0] - pos
		if falta.length() < ate and falta.normalized().dot(base) > 0.98:
			ate = falta.length()
	if CONTAS.mapa != null and g.render3d:
		var r: Vector3 = CONTAS.mapa.desvio(g.obstacles, g.walls, Rect2(g.CENTER, g.HALF3D), pos, base, ate, m.ai_lado, RAIO - 4.0)
		m.ai_lado = r.z
		return Vector2(r.x, r.y)
	# já está raspando em algo (empurrão, blink, zona): testa com folga mínima para conseguir sair
	var folga := RAIO - 4.0 if livre(g, pos.x, pos.y, RAIO - 4.0, true, obs) else 2.0
	# se nada passa com a folga normal, tenta de novo raspando: é a saída de uma fresta apertada
	for f in ([folga, 2.0] if folga > 2.0 else [folga]):
		if _reto_livre(g, pos, base, obs, f, ate):
			return base
		for i in range(1, 9):
			for s in [m.ai_lado, -m.ai_lado]:
				var d := base.rotated(s * i * PI / 8.0)
				if _reto_livre(g, pos, d, obs, f):
					if s != m.ai_lado and i <= 4:
						m.ai_lado = s
					return d
	return -base


static func _reto_livre(g, pos: Vector2, d: Vector2, obs: Array, folga: float = RAIO - 4.0, ate: float = 52.0) -> bool:
	for k in [16.0, 32.0, 52.0]:
		var p: Vector2 = pos + d * minf(k, ate)
		if not livre(g, p.x, p.y, folga, true, obs):
			return false
	return true


# ponto livre aleatório perto do centro (para procurar quem sumiu na moita/névoa)
static func ponto_passeio(g, m) -> Vector2:
	var frac: float = cfg(g, m, "passeio_frac")
	for i in range(30):
		var p: Vector2 = g.CENTER + Vector2(randf_range(-frac, frac) * g.RAD.x, randf_range(-frac, frac) * g.RAD.y)
		if livre(g, p.x, p.y):
			return p
	return g.CENTER


# ---------------------------------------------------------------- buffs do mapa e sobrevivência
# buff ativo mais perto que vale a pena buscar, ou Vector2.INF. Só usa o que está na tela de todos:
# o ponto precisa estar dentro do alcance "busca_buff", na zona segura e mais perto dele que do inimigo visto.
static func buff_perto(g, m, visivel: bool, fp: Vector2) -> Vector2:
	var pos := Vector2(m.x, m.y)
	var melhor := Vector2.INF
	var md := cfg(g, m, "busca_buff")
	for b in g.buffs:
		if not bool(b.get("ativo", false)):
			continue
		var p := Vector2(float(b["x"]), float(b["y"]))
		var d := pos.distance_to(p)
		if d >= md or (visivel and fp.distance_to(p) < d):
			continue
		if g.mode in ["ffa", "3x3"] and g.zona_precisa_seguranca(p):
			continue
		md = d
		melhor = p
	return melhor


# pouca vida e perdendo a troca: se afasta por um tempo curto e volta. O limite de tempo evita bot que só foge.
static func quer_recuar(g, m, f, d: float, dt: float) -> bool:
	m.ai_retirada_t -= dt
	if m.ai_retirada_t > 0.0:
		return true
	if m.ai_retirada_t > -cfg(g, m, "recuo_espera"):
		return false
	var vida: float = m.hp / maxf(1.0, m.maxhp)
	if d < 260.0 and vida < cfg(g, m, "vida_recuo") and vida < f.hp / maxf(1.0, f.maxhp):
		m.ai_retirada_t = cfg(g, m, "recuo_segundos")
		return m.ai_retirada_t > 0.0
	return false


# Lado por onde se sai mais rápido da frente de um projétil: o lado em que o corpo já está em
# relação à linha do tiro. `rel` = posição do bot menos a do tiro. Bem no meio, vale o lado `reserva`.
static func lado_esquiva(rel: Vector2, vel: Vector2, reserva: float = 1.0) -> Vector2:
	var perp := Vector2(-vel.y, vel.x).normalized()
	var lado := rel.dot(perp)
	return perp * (signf(lado) if absf(lado) > 1.0 else signf(reserva))


# ---------------------------------------------------------------- o bot pensa (todo passo)
static func pensar(g, m, f, dt: float) -> void:
	var c: String = m.cls
	if f == null:
		f = g.foe(m)
	decidir(g, m, f, dt)
	var dec: Dictionary = m.ai_dec
	var acao: String = dec.get("acao", "")   # "" = perfil sem cérebro: só as regras antigas
	if m.hp > 0.0 and (bool(dec["pocao"]) if dec.has("pocao") else m.hp < m.maxhp * cfg(g, m, "pocao_vida")) and float(m.cd.get("p", 0.0)) <= 0.0:
		g.use_pocao(m)
	var pos := Vector2(m.x, m.y)
	var visivel: bool = f != m and f.hp > 0.0 and g.seen_by(m.team, f)
	var fp := Vector2(f.x, f.y)
	if visivel:
		m.ai_visto = fp
	var d := maxf(1.0, pos.distance_to(fp))
	var u := (fp - pos) / d
	# ---- mira: adianta para onde o alvo anda e erra um pouco (os dois dependem da dificuldade)
	var b: Dictionary = g.SK["aion"].numeros(g, m, "b") if c == "aion" else g.sk(m, "b")
	var longe: bool = b.has("alcance") and not (c == "aion" and int(m.aion_forma) == 1)
	var alc := float(b.get("alcance", 0.0))
	var alcance_corpo := maxf(float(b.get("raio", 50.0)) + 32.0, alc if not longe else 0.0)
	if c == "anthares":
		alcance_corpo += g.SK[c].alcance_extra(g, m)   # lâmina acesa alcança mais longe
	m.ai_nt -= dt
	if m.ai_nt <= 0.0:
		m.ai_nt = 0.3
		var e := cfg(g, m, "erro_mira")
		m.ai_nx = (randf() - 0.5) * 2.0 * e
		m.ai_ny = (randf() - 0.5) * 2.0 * e
	var vel_tiro := float(b.get("velocidade", 650.0)) if longe else 0.0
	var adianta := clampf(d / vel_tiro, 0.0, 0.6) if vel_tiro > 0.0 else 0.15
	if longe and str(b.get("indicador", "")) == "area":
		# básico que cai no chão (Boreas): mira onde o alvo vai estar quando o gelo explodir
		adianta = float(b.get("atraso", 0.4)) * (g.SK[c].tempo_no_ritmo(g, m) if c == "mag" else 1.0)
	if visivel:
		var mira := ponto_previsto(fp, Vector2(f.vx, f.vy), adianta, cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
		m.ax = mira.x
		m.ay = mira.y
		if c == "anthares" and not m.get_meta("an_preso", {}).is_empty() and m.hp > m.maxhp * 0.3:
			# espetou: joga para trás de si, para o inimigo não ganhar distância. Quase caindo, joga para longe
			m.ax = pos.x * 2.0 - fp.x
			m.ay = pos.y * 2.0 - fp.y
		if c == "tekton" and cfg(g, m, "previsao") > 0.4:
			var espelho := OBELISCOS.espelho(g, m, f)
			if espelho != Vector2.INF:
				m.ax = espelho.x
				m.ay = espelho.y
	else:
		# não vê (moita, névoa, parede): não mira na posição real, senão o boneco vira para
		# quem está escondido e entrega onde ele está. Olha para onde viu por último ou para onde anda.
		var olhar: Vector2 = m.ai_visto if m.ai_visto != Vector2.INF else pos + Vector2(m.mx, m.my) * 100.0
		if olhar.distance_to(pos) > 8.0:
			m.ax = olhar.x
			m.ay = olhar.y
	# ---- linha de tiro (cache curto: é a conta mais cara)
	m.ai_tiro_t -= dt
	if m.ai_tiro_t <= 0.0:
		m.ai_tiro_t = 0.2
		m.ai_tiro_ok = visivel and linha_tiro(g, pos, fp)
	var tiro_ok: bool = m.ai_tiro_ok and visivel
	# ---- para onde andar
	m.ai_st -= dt
	if m.ai_st <= 0.0:
		m.ai_sd = -1.0 if randf() < 0.5 else 1.0
		m.ai_st = 0.8 + randf() * 1.2
		m.ai_recua = randf() < cfg(g, m, "recuo")
	var lado: Vector2 = Vector2(-u.y, u.x) * m.ai_sd
	var quer := Vector2.ZERO
	var pref := alc * 0.72 if longe else 0.0
	if longe and acao == "manter":
		pref = alc * 0.9    # perdendo a troca: atira do limite do alcance
	elif longe and acao == "cacar":
		pref = alc * 0.62   # ganhando: encurta para não deixar escapar
	if not visivel:
		# não vê o alvo: vai até onde o viu por último; chegando lá, procura pelo mapa.
		# Sumiu colado numa moita = entrou nela: o bot perde o rastro e não vai atrás
		# (margem em data/balance.json geral.moita_bot_desiste_margem).
		if m.ai_visto != Vector2.INF and g.perto_de_moita(m.ai_visto.x, m.ai_visto.y, g.gv("moita_bot_desiste_margem", 36.0)):
			m.ai_visto = Vector2.INF
		# Rastro que ficou fora da zona segura também não vale: a zona manda voltar, o rastro manda ir,
		# e o bot ficava indo e voltando na borda sem sair do lugar.
		if m.ai_visto != Vector2.INF and g.mode in ["ffa", "3x3"] and g.zona_precisa_seguranca(m.ai_visto):
			m.ai_visto = Vector2.INF
		if m.ai_visto == Vector2.INF or pos.distance_to(m.ai_visto) < 40.0:
			m.ai_visto = Vector2.INF
			m.ai_passeio_t -= dt
			if m.ai_passeio == Vector2.INF or m.ai_passeio_t <= 0.0 or pos.distance_to(m.ai_passeio) < 40.0:
				m.ai_passeio = ponto_passeio(g, m)
				m.ai_passeio_t = 4.0
			quer = caminho(g, m, m.ai_passeio)
		else:
			quer = caminho(g, m, m.ai_visto)
	elif not tiro_ok or (longe and d > pref + 40.0) or (not longe and d > alcance_corpo * 0.8):
		# corpo a corpo corta caminho: vai para onde o alvo vai estar daqui a pouco
		var mira_p := fp if longe else ponto_previsto(fp, Vector2(f.vx, f.vy), clampf(d / 400.0, 0.0, 0.4), cfg(g, m, "previsao"))
		quer = caminho(g, m, mira_p)
		if tiro_ok and d < pref + 160.0:
			quer += lado * 0.5   # já quase no alcance: chega andando de lado
	elif longe and d < pref - 70.0 and m.ai_recua:
		# de longe: recua para manter distância (nem sempre: chance "recuo" da dificuldade)
		var parede_atras := not livre(g, pos.x - u.x * 90.0, pos.y - u.y * 90.0)
		var estado := estado_decisao(float(m.hp) / maxf(1.0, float(m.maxhp)), d, pref, parede_atras, false)
		quer = lado * 0.95 if estado == "desviar_parede" else -u + lado * 0.6
	elif c == "aion" and int(m.aion_forma) == 1:
		# Ponteiro agressivo: pressiona colado para manter o combo, só um
		# passo de lado curto para não ficar parado na frente do alvo.
		quer = u * 0.95 + lado * 0.25
	else:
		quer = lado * 0.7 + (u * 0.3 if not longe else Vector2.ZERO)
	# pouca vida: abre distância (de lado, para não levar tiro em linha reta)
	# só herói de longe: corpo a corpo que vira as costas só apanha mais (medido em bot novo x antigo)
	if acao == "" and visivel and longe and quer_recuar(g, m, f, d, dt):
		quer = -u + lado * 0.45
	# decisões do cérebro que mudam para onde anda
	if visivel and acao == "recuar":
		quer = dec["rumo"] + lado * 0.3
	elif visivel and acao == "manter":
		if longe and d < pref - 30.0:
			quer = dec["rumo"] + lado * 0.5
		elif not longe and d < alcance_corpo + 60.0:
			quer = dec["rumo"] + lado * 0.6   # fora do alcance dele até uma skill voltar
		elif not longe and d < alcance_corpo + 120.0:
			quer = lado
	# buff do mapa: busca quando está perto e ninguém está colado
	if acao == "buff":
		quer = caminho(g, m, dec["buff"])
	elif acao == "" and (not visivel or d > 170.0):
		var pb := buff_perto(g, m, visivel, fp)
		if pb != Vector2.INF:
			quer = caminho(g, m, pb)
	# Disputa das Runas: sem inimigo por perto, vai pegar ou guardar uma runa (nucleo/modo_runas.gd)
	# O plano vale por PLANO_S: escolher a runa olha todos os lutadores e não muda de um quadro para o outro.
	var plano: Dictionary = {}
	if g.mode == "runas":
		# guardado em meta: campo novo no lutador mudaria o formato da partida em rede
		var falta: float = m.get_meta("plano_t", 0.0) - dt
		if falta <= 0.0:
			falta = PLANO_S + 0.01 * (m.slot % 5)   # cada um num quadro diferente
			m.set_meta("plano", g.RUNAS.plano_bot(g, m, visivel, d))
		m.set_meta("plano_t", falta)
		plano = m.get_meta("plano")
	if not plano.is_empty():
		if plano["parar"]:
			m.mx = 0.0
			m.my = 0.0
			m.fire = false
			m.eh = false
			m.ai_preso = 0
			return
		quer = caminho(g, m, plano["destino"])
	# baú de cartas perto: larga a briga e corre para abrir
	var rumo: Vector2 = g.CARTAS.bau_rumo(g, m)
	if rumo != Vector2.ZERO and acao != "recuar":
		quer = Vector2.ZERO if rumo.length() < 0.01 else caminho(g, m, Vector2(float(g.bau["x"]), float(g.bau["y"])))
	# saindo andando da frente de um tiro ou área (decidido lá embaixo, no desvio)
	if m.ai_esquiva_t > 0.0:
		m.ai_esquiva_t -= dt
		quer = m.ai_esquiva
	# aviso de meteoro: sai de baixo, nem que seja do baú
	var fuga: Vector2 = g.CARTAS.meteoro_perigo(g, m)
	if fuga != Vector2.ZERO:
		quer = fuga
	# Zona: informação legítima e igual para todos. O bot antecipa a fronteira,
	# escolhe ponto seguro com margem e usa o caminho A* existente até lá.
	var rumo_zona := rumo_zona_segura(g, m)
	if rumo_zona != Vector2.ZERO:
		quer = rumo_zona
	# ---- preso? (queria andar e quase não saiu do lugar): anda um tempo para um lado livre
	m.ai_chk_t -= dt
	if m.ai_chk_t <= 0.0:
		m.ai_chk_t = 0.25
		var travado: bool = m.stun > 0.0 or m.root > 0.0 or m.frz > 0.0 or m.lock > 0.0
		if Vector2(m.mx, m.my).length() > 0.5 and not travado and m.ai_ult_pos.distance_to(pos) < 14.0:
			m.ai_preso += 1
		else:
			m.ai_preso = 0
		m.ai_ult_pos = pos
		if m.ai_preso >= 2:
			m.ai_preso = 0
			m.ai_lado = -m.ai_lado
			m.ai_path = PackedVector2Array()
			m.ai_fuga = _direcao_livre(g, pos, quer)
			m.ai_fuga_t = 0.9
	if m.ai_fuga_t > 0.0:
		m.ai_fuga_t -= dt
		quer = m.ai_fuga
	# obeliscos do Tekton inimigo: não atravessa linha acesa nem parede, e quebra o que estiver na mão
	var ha_obelisco: bool = g.P.any(func(t): return not t.tekton_obes.is_empty() and t.team != m.team)
	var obelisco := Vector2.INF
	if ha_obelisco and acao != "recuar":
		var alc_obe := alc * 0.9 if longe else alcance_corpo - 22.0
		obelisco = OBELISCOS.quebrar(g, m, visivel and tiro_ok and d < (alc if longe else alcance_corpo), alc_obe)
		if obelisco != Vector2.INF:
			m.ax = obelisco.x
			m.ay = obelisco.y
			if pos.distance_to(obelisco) > alc_obe * 0.8:
				quer = obelisco - pos
	if ha_obelisco:
		quer = OBELISCOS.rumo(g, m, quer)
	var mv := desviar(g, m, quer)
	m.mx = mv.x
	m.my = mv.y
	# ---- ataque básico: no alcance, com linha de tiro, em rajadas (cadência pela dificuldade)
	m.ai_fire -= dt
	if m.ai_fire < -m.ai_pausa:
		var cad := clampf(cfg(g, m, "cadencia"), 0.1, 1.0)
		m.ai_fire = randf_range(0.5, 1.2)
		if b.has("carga_max"):
			# tiro que carrega segurando e sai ao soltar (Lyra): segura um pouco e solta
			m.ai_fire = randf_range(0.1, float(b["carga_max"]) * 1.05)
		m.ai_pausa = maxf(dt * 2.0, m.ai_fire * (1.0 - cad) / cad)
	# básico corpo a corpo não avança (Aion Ponteiro e Valeron): bot só
	# bate dentro do raio real e fecha o resto andando, dash ou Q
	var alcance_fogo := alcance_corpo
	var no_alcance: bool = d < alc * 0.95 if longe else d < alcance_fogo
	m.fire = visivel and tiro_ok and no_alcance and m.ai_fire > 0.0
	if obelisco != Vector2.INF:
		m.fire = m.ai_fire > 0.0 and pos.distance_to(obelisco) < (alc if longe else alcance_corpo)
	# ---- ultimate pronta: conta quanto tempo está esperando
	if g.ult_ready(m):
		m.ai_ult_t += dt
	else:
		m.ai_ult_t = 0.0
	m.ai_desv_t -= dt
	# ---- decisões (skills, desvio): só de tempos em tempos, como o tempo de reação de uma pessoa
	m.ai_t -= dt
	if m.ai_t > 0.0:
		return
	m.ai_t = cfg(g, m, "reacao")
	if c == "war" and m.blk:
		m.eh = m.blk_d < 0.7
	elif not m.blk:
		m.eh = false
	if not visivel:
		return
	# vai levar um projétil ou uma área? Uma chance de desviar por ameaça (não fica tentando até dar certo)
	var th = null
	for p in g.proj:
		if p["o"].team != m.team:
			var sp: float = g.hyp(p["vx"], p["vy"])
			if sp < 1.0:
				continue
			var rx: float = m.x - p["x"]
			var ry: float = m.y - p["y"]
			var dot: float = (rx * p["vx"] + ry * p["vy"]) / sp
			if dot > 0.0 and dot < 240.0 and absf(rx * p["vy"] - ry * p["vx"]) / sp < 32.0:
				th = lado_esquiva(Vector2(rx, ry), Vector2(p["vx"], p["vy"]), m.ai_lado)
	for a in g.areas:
		if a["o"].team != m.team and a["t"] < a["delay"] and g.in_shape(a, m.x, m.y, 20.0):
			var ax: float = m.x - a["x"]
			var ay: float = m.y - a["y"]
			var al: float = maxf(1.0, g.hyp(ax, ay))
			th = Vector2(ax / al, ay / al)
	if (th != null or fuga != Vector2.ZERO) and m.ai_desv_t <= 0.0:
		m.ai_desv_t = 0.7
		var dd := Vector2.ZERO
		if th != null:
			# corpo a corpo sorteia o lado: metade das vezes passa pelo inimigo e continua colado
			dd = th if longe or randf() < 0.5 else -th
			if not _reto_livre(g, pos, dd, g.obstacles):
				dd = -dd
		# o SHIFT do Atlas é uma corrida longa para a mira e o do Aion volta ao relógio: não servem de esquiva
		if randf() < cfg(g, m, "desvio") and m.cd["s"] <= 0.0 and not c in ["atlas", "aion"]:
			m.ps = true
			if th != null:
				m.mx = dd.x
				m.my = dd.y
				if c == "arc":
					m.mx = 0.0
					m.my = 0.0
			return
		# sem SHIFT: sai andando, e continua podendo atacar e usar skill
		# (corpo a corpo já colado no alvo não larga a troca de golpes para isso)
		if th != null and (longe or d > alcance_corpo) and randf() < cfg(g, m, "esquiva_andando"):
			m.ai_esquiva = dd
			m.ai_esquiva_t = 0.35
	skills(g, m, f, d, u)
	# recuando: o SHIFT serve para sair, nunca para entrar. Atlas, Aion e Lyra têm SHIFT próprio, tratado em skills()
	if acao == "recuar" and not c in ["atlas", "aion", "arc"]:
		m.ps = false
		if d < 200.0 and float(m.cd.get("s", 0.0)) <= 0.0:
			_dash_para(m, dec["rumo"])


# momento da partida na hora de escolher a carta (nucleo/cartas.gd, escolha_do_bot)
static func contexto_carta(g, m) -> Dictionary:
	var times: int = maxi(2, g.ffa_times())
	return {
		"morre": clampf(float(m.deaths) / maxf(1.0, float(m.kills + m.deaths)), 0.0, 1.0) if m.deaths + m.kills > 0 else 0.5,
		"atras": clampf(float(g.ffa_rank(m) - 1) / float(times - 1), 0.0, 1.0),
		"multidao": clampf(float(g.enemies(m).size()) / 6.0, 0.0, 1.0),
		"longe": ESTADO.de_longe(g, m),
	}


# primeira direção livre perto da que o bot queria (para sair de onde encalhou)
static func _direcao_livre(g, pos: Vector2, quer: Vector2) -> Vector2:
	var base := quer.normalized() if quer.length() > 0.05 else Vector2.RIGHT.rotated(randf() * TAU)
	var opc: Array = []
	var folga := RAIO if livre(g, pos.x, pos.y) else 2.0
	for i in range(16):
		var d := base.rotated(i * TAU / 16.0)
		var ok := true
		for k in [24.0, 48.0, 72.0, 96.0]:
			if not livre(g, pos.x + d.x * k, pos.y + d.y * k, folga):
				ok = false
				break
		if ok:
			opc.append(d)
	if opc.is_empty():
		return (g.CENTER - pos).normalized()
	# prefere as que ainda vão mais ou menos para onde queria, com um pouco de sorte
	var best: Vector2 = opc[0]
	var bs := -INF
	for o in opc:
		var sc: float = o.dot(base) + randf() * 0.25
		if sc > bs:
			bs = sc
			best = o
	return best


# ---------------------------------------------------------------- skills de cada herói
# Mori: planta a lanterna no meio do time (sozinho, do lado), abre o jardim na briga e guarda a
# Vigília para quando ele ou um aliado estão perto de cair. Durante ela, não sai do círculo.
static func _skills_mori(g, m, d: float, u: Vector2, r: float, ult: bool, q: Dictionary, e: Dictionary, rr: Dictionary) -> void:
	var MORI = g.SK["mori"]
	if MORI.em_vigilia(m):   # fica no círculo: a cura do fim só pega quem está dentro
		var volta := Vector2(MORI.tempo(m, "mv_x") - m.x, MORI.tempo(m, "mv_y") - m.y)
		if volta.length() > float(rr.get("raio", 170.0)) * 0.6:
			m.mx = volta.normalized().x
			m.my = volta.normalized().y
		m.ps = false
	var ferido = null
	for o in MORI.aliados(g, m, false):
		if not o.dummy and Vector2(o.x - m.x, o.y - m.y).length() < float(e.get("raio", 200.0)) * 1.4 and (ferido == null or o.hp / o.maxhp < ferido.hp / ferido.maxhp):
			ferido = o
	var vida: float = m.hp / maxf(1.0, m.maxhp)
	var vida_aliado: float = ferido.hp / maxf(1.0, ferido.maxhp) if ferido != null else 1.0
	if ult and d < float(rr.get("raio", 170.0)) * 1.3 and minf(vida, vida_aliado) < 0.45:
		m.pr = true
		return
	if float(m.cd.get("q", 0.0)) <= 0.0 and r < 0.45 and d < float(q.get("raio", 120.0)) * 0.95:
		m.pq = true
	if float(m.cd.get("e", 0.0)) <= 0.0 and r < 0.5:
		if MORI.elo_aceso(m) and not MORI.tem_lanterna(m):
			# corre até o ligado mais ferido quando ele está longe
			if ferido != null and Vector2(ferido.x - m.x, ferido.y - m.y).length() > 130.0 and vida_aliado < 0.6:
				m.pe = true
				m.ax = ferido.x
				m.ay = ferido.y
		elif MORI.tem_lanterna(m):
			# volta para a luz quando a briga o tirou de lá
			var falta := Vector2(MORI.tempo(m, "ml_x") - m.x, MORI.tempo(m, "ml_y") - m.y).length()
			m.pe = falta > float(e.get("raio", 200.0)) * 0.7 and vida < 0.5
		elif d < 260.0 or (vida_aliado < 0.8 and not MORI.ao_alcance_do_elo(g, m).is_empty()):
			var onde := u.orthogonal() * (1.0 if randf() < 0.5 else -1.0) * 70.0 - u * 40.0
			m.pe = true
			m.ax = m.x + onde.x
			m.ay = m.y + onde.y
	if float(m.cd.get("s", 0.0)) <= 0.0 and d > 130.0 and d < 330.0 and r < 0.3 and not MORI.em_vigilia(m):
		_dash_para(m, u)


# Aurelia: luz em cima de quem está ferido (ou do inimigo), Égide quando a briga chega e salto para entrar ou
# sair dela. A ult fica para quando há mais de um por perto ou a vida aperta; o segundo R sai com o tempo acabando.
static func _skills_aurelia(g, m, f, d: float, u: Vector2, r: float, ult: bool, q: Dictionary, e: Dictionary, rr: Dictionary) -> void:
	var A = g.SK["aurelia"]
	var vida: float = m.hp / maxf(1.0, m.maxhp)
	var na_ult: bool = A.na_ult(m)
	var perto: int = A.em_volta(g, m).size()
	var ferido = null
	for o in A.aliados(g, m):
		if Vector2(o.x - m.x, o.y - m.y).length() < float(e.get("alcance", 280.0)) and (ferido == null or o.hp / o.maxhp < ferido.hp / ferido.maxhp):
			ferido = o
	var vida_aliado: float = ferido.hp / maxf(1.0, ferido.maxhp) if ferido != null else 1.0
	if na_ult:
		if A.tempo(m, "au_r") < 0.6 and perto > 0:
			m.pr = true
			return
	elif ult and d < float(rr.get("raio", 180.0)) and (perto > 1 or minf(vida, vida_aliado) < 0.55 or f.hp < f.maxhp * 0.5):
		m.pr = true
		return
	if float(m.cd.get("e", 0.0)) <= 0.0 and r < 0.7 and d < 260.0 and (minf(vida, vida_aliado) < 0.75 or d < 120.0):
		m.pe = true
		if ferido != null:
			m.ax = ferido.x
			m.ay = ferido.y
		return
	if float(m.cd.get("q", 0.0)) <= 0.0:
		var alc := float(q.get("alcance", 260.0))
		var atraso := float(q.get("atraso", 0.45))
		if ferido != null and vida_aliado < 0.7:
			m.pq = true
			_mirar(m, ferido, atraso, 1.0, Vector2.ZERO)
		elif vida < 0.6 and d < float(q.get("raio", 95.0)) * 1.5:
			m.pq = true   # no meio do caminho: fere o inimigo e cura ela junto
			m.ax = m.x + u.x * d * 0.5
			m.ay = m.y + u.y * d * 0.5
		elif d < alc and r < 0.45:
			m.pq = true
			_mirar(m, f, atraso, cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
	if float(m.cd.get("s", 0.0)) <= 0.0 and r < 0.35 and not m.pq:
		if vida < 0.3 and d < 130.0 and not na_ult:
			_dash_para(m, -u)
		elif d > 140.0 and d < 300.0 and vida > 0.4:
			_dash_para(m, u)


# Gravion: planta com o básico, chama de volta quando o inimigo está no caminho das lâminas, dobra a esfera se ele
# desviou e é puxado para a lâmina perto do alvo (ou, com pouca vida, para a mais longe dele).
static func _skills_gravion(g, m, f, d: float, u: Vector2, r: float, ult: bool, linha: bool, q: Dictionary, rr: Dictionary, s: Dictionary) -> void:
	var G = g.SK["gravion"]
	var alvo := Vector2(f.x, f.y)
	var eu := Vector2(m.x, m.y)
	var chao: Array = G.cravadas(m, g.gtime)
	var bola = G.esfera(g, m)
	if bola != null:
		var falta := alvo - Vector2(bola["x"], bola["y"])
		if absf(g.adiff(falta.angle(), atan2(bola["vy"], bola["vx"]))) > 0.35 and falta.length() < 150.0:
			m.pq = true
			_mirar(m, f, 0.15, cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
			return
	if ult and d < float(rr.get("alcance", 216.0)) and linha:
		m.pr = true
		return
	if float(m.cd.get("e", 0.0)) <= 0.0:
		var no_caminho := chao.filter(func(l): return g.distancia_segmento(f.x, f.y, l[0], l[1], m.x, m.y) < 34.0).size()
		if no_caminho >= 3 or (no_caminho == 2 and r < 0.35) or (no_caminho > 0 and f.hp < 70.0 * no_caminho):
			m.pe = true
			return
	if float(m.cd.get("q", 0.0)) <= 0.0 and bola == null and linha and d < float(q.get("alcance", 192.0)) and r < 0.35:
		m.pq = true
		_mirar(m, f, d / maxf(200.0, float(q.get("velocidade", 430.0))), cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
		return
	if float(m.cd.get("s", 0.0)) > 0.0 or r > 0.45:
		return
	var foge: bool = m.hp < m.maxhp * 0.3 and f.hp > m.hp
	var melhor := []
	var nota := 0.0
	for l in chao:
		var p := Vector2(l[0], l[1])
		if p.distance_to(eu) > float(s.get("distancia", 240.0)):
			continue
		# quanto mais perto do alvo melhor; atravessar o alvo vale mais, marcado vale muito
		var n := (p.distance_to(alvo) - d) / 100.0
		if not foge:
			n = 1.2 - p.distance_to(alvo) / 100.0
			if g.distancia_segmento(f.x, f.y, m.x, m.y, p.x, p.y) < 34.0:
				n += 2.0 if G.marcado(g, m, f) else 0.8
		if n > nota:
			nota = n
			melhor = l
	if not melhor.is_empty() and (foge or d > 60.0 or G.marcado(g, m, f)):
		_dash_para(m, (Vector2(melhor[0], melhor[1]) - eu).normalized())
		m.ax = melhor[0]
		m.ay = melhor[1]
	elif chao.is_empty() and d > 110.0 and d < 230.0 and r < 0.2:
		_dash_para(m, u)


# Anthares: a Marcha é para chegar (ou sair) sem ser parado, a onda sai com linha livre, o Exílio joga o alvo para
# trás dele, na direção dos aliados, e o duelo vai em quem ele consegue ganhar sozinho.
static func _skills_anthares(g, m, f, d: float, u: Vector2, r: float, ult: bool, linha: bool, q: Dictionary, e: Dictionary, rr: Dictionary) -> void:
	var vida: float = m.hp / maxf(1.0, m.maxhp)
	var vida_f: float = f.hp / maxf(1.0, f.maxhp)
	if ult and linha and d < float(rr.get("alcance", 144.0)) * 0.95 and f.inv <= 0.0 and f.dash <= 0.0 and (vida > vida_f * 0.7 or vida_f < 0.45):
		m.pr = true
		_mirar(m, f, float(rr.get("atraso", 0.4)), cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
		return
	if float(m.cd.get("e", 0.0)) <= 0.0 and linha and d < float(e.get("alcance", 96.0)) * 0.9 and r < 0.4:
		m.pe = true
		_mirar(m, f, float(e.get("atraso", 0.2)), cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
		return
	if float(m.cd.get("q", 0.0)) <= 0.0 and linha and d < float(q.get("alcance", 192.0)) * 0.9 and r < 0.4:
		m.pq = true
		_mirar(m, f, float(q.get("atraso", 0.3)) + d / maxf(200.0, float(q.get("velocidade", 520.0))), cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
		return
	if float(m.cd.get("s", 0.0)) <= 0.0:
		if (d > 90.0 and d < 330.0 and r < 0.5 and vida > 0.3) or m.slow > 0.0:
			_dash_para(m, u)
		elif vida < 0.25 and d < 150.0:
			_dash_para(m, -u)


# Solenne: guarda a ult para quando o cone pega gente, joga o frasco em quem está mais ferido, atira por cima do aliado
# e usa o recuo quando colam nela. Sem inimigo na mira boa, o básico vai no aliado ferido.
static func _skills_solenne(g, m, f, d: float, u: Vector2, r: float, ult: bool, linha: bool, q: Dictionary, e: Dictionary, rr: Dictionary) -> void:
	var L = g.SK["solenne"]
	var vida: float = m.hp / maxf(1.0, m.maxhp)
	var ferido = null
	for o in L.aliados(g, m):
		if g.hyp(o.x - m.x, o.y - m.y) < float(q.get("alcance", 336.0)) * 0.9 and (ferido == null or o.hp / o.maxhp < ferido.hp / ferido.maxhp):
			ferido = o
	var vida_a: float = ferido.hp / maxf(1.0, ferido.maxhp) if ferido != null else 1.0
	var longe_a: float = g.hyp(ferido.x - m.x, ferido.y - m.y) if ferido != null else 9999.0
	if L.carregando(m):
		if vida_a < 0.35 and d > 200.0:
			_mirar(m, ferido, 0.1, 1.0, Vector2.ZERO)
		return
	if ult and d > 60.0:
		var cone := {"k": "f", "x": m.x, "y": m.y, "a": atan2(u.y, u.x), "r": float(rr.get("raio", 264.0)) * 0.85, "arc": deg_to_rad(float(rr.get("arco", 70.0)))}
		var pega := 0.0
		for o in g.enemies(m):
			if g.in_shape(cone, o.x, o.y, 0.0):
				pega += 1.0 + (1.0 if o.hp < o.maxhp * 0.4 else 0.0)
		for o in L.aliados(g, m):
			if g.in_shape(cone, o.x, o.y, 0.0):
				pega += 1.6 * (1.0 - o.hp / maxf(1.0, o.maxhp))
		if pega >= 1.8 or (pega >= 1.0 and f.stun + f.root + f.frz > 0.3):
			m.pr = true
			_mirar(m, f, float(rr.get("carga", 0.9)) * 0.5, cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
			return
	if float(m.cd.get("s", 0.0)) <= 0.0 and d < 78.0 and r < 0.6 and m.root <= 0.0:
		m.ps = true   # atira na cara dele e voa para o outro lado
		m.ax = f.x
		m.ay = f.y
		return
	if float(m.cd.get("e", 0.0)) <= 0.0 and r < 0.7:
		if ferido != null and vida_a < 0.75 and longe_a < float(e.get("alcance", 240.0)):
			m.pe = true
			_mirar(m, ferido, 0.3, 0.6, Vector2.ZERO)
			return
		if d < 230.0 and (vida < 0.7 or d < 130.0):
			m.pe = true   # no meio dos dois: ela atira através da luz
			m.ax = m.x + u.x * minf(60.0, d * 0.5)
			m.ay = m.y + u.y * minf(60.0, d * 0.5)
			return
	if float(m.cd.get("q", 0.0)) <= 0.0:
		if ferido != null and vida_a < 0.6:
			m.pq = true
			_mirar(m, ferido, 0.3, 1.0, Vector2.ZERO)
			return
		if linha and d < float(q.get("alcance", 336.0)) * 0.9 and r < 0.4:
			m.pq = true
			_mirar(m, f, float(q.get("atraso", 0.22)) + d / maxf(200.0, float(q.get("velocidade", 1500.0))), cfg(g, m, "previsao"), Vector2(m.ai_nx, m.ai_ny))
			return
	if ferido != null and vida_a < 0.8 and longe_a < float(g.sk(m, "b").get("alcance", 180.0)) and (d > 200.0 or r < 0.25):
		m.fire = true
		_mirar(m, ferido, 0.1, 1.0, Vector2.ZERO)


# Os alcances vêm do balance.json (g.sk), então mudar um número lá já muda o bot.
# `uso` (dificuldade) multiplica as chances de Q/E/SHIFT.
static func skills(g, m, f, d: float, u: Vector2) -> void:
	var c: String = m.cls
	var dec: Dictionary = m.ai_dec
	var r := randf() / maxf(0.05, cfg(g, m, "uso_skill") * float(dec.get("skill", 1.0)))
	var peso_previsao := cfg(g, m, "previsao")
	var erro_mira := Vector2(m.ai_nx, m.ai_ny)
	var ult: bool = g.ult_ready(m) and m.ai_ult_t >= cfg(g, m, "ult_espera") and bool(dec.get("ult", true))
	var q: Dictionary = g.SK["aion"].numeros(g, m, "q") if c == "aion" else g.sk(m, "q")
	var e: Dictionary = g.SK["aion"].numeros(g, m, "e") if c == "aion" else g.sk(m, "e")
	var rr: Dictionary = g.SK["aion"].numeros(g, m, "r") if c == "aion" else g.sk(m, "r")
	var s: Dictionary = g.sk(m, "s")
	var pronto := func(k: String) -> bool: return float(m.cd.get(k, 0.0)) <= 0.0
	# alvo parado (atordoado, preso, congelado) ou quase caindo: hora de emendar as skills
	if f.stun > 0.0 or f.root > 0.0 or f.frz > 0.0 or f.hp < f.maxhp * 0.3:
		r *= 0.5
	var vida_m: float = m.hp / maxf(1.0, m.maxhp)
	# tiro de skill não atravessa parede: sem linha livre, guarda a recarga
	var linha: bool = m.ai_tiro_ok
	if c == "atlas":
		# Atlas: a Órbita puxa para perto, os Pilares fecham a saída, a corrida reboca quem está na frente
		if d < float(q.get("alcance", 160.0)) + float(q.get("raio", 120.0)) * 0.5 and r < 0.35 and pronto.call("q"):
			m.pq = true
			_mirar(m, f, float(q.get("atraso", 0.3)), peso_previsao, erro_mira)
		if d > 70.0 and d < float(e.get("alcance", 240.0)) and r < 0.12 and pronto.call("e"):
			m.pe = true
			_mirar(m, f, float(e.get("palma_atraso", 0.32)), peso_previsao, erro_mira)
		if ult and d < float(rr.get("alcance", 150.0)) + float(rr.get("raio", 140.0)) * 0.5:
			m.pr = true
			_mirar(m, f, float(rr.get("canalizacao", 0.7)), peso_previsao, erro_mira)
		# m.atlas_corrida_t >= 0 = já está correndo; apertar de novo encerraria a corrida
		if d < 200.0 and linha and m.atlas_corrida_t < 0.0 and pronto.call("s") and r < 0.5:
			_dash_para(m, u)
	elif c == "daiken":
		# Daiken: entra com o Passo do Sino, emenda as três badaladas e solta a onda da ult para fechar
		var badalada: bool = float(m.chg_t.get("dq", 0.0)) > 0.0
		var alc_q := float(q.get("raio", 88.0)) + 30.0
		if pronto.call("q") and d < alc_q + (40.0 if badalada else 0.0) and (badalada or r < 0.4):
			m.pq = true
		if d < float(e.get("raio", 110.0)) * 0.9 and not badalada and r < 0.35 and pronto.call("e"):
			m.pe = true
		var aura := float(m.chg_t.get("dult", 0.0))
		if aura > 0.0:
			# segundo R: finaliza quem está fraco ou não deixa a aura acabar sem a onda
			if d < float(rr.get("raio_onda", 250.0)) * 0.85 and (f.hp < f.maxhp * 0.35 or aura < 1.5):
				m.pr = true
		elif ult and d < 180.0:
			m.pr = true
		if d > 110.0 and d < 300.0 and pronto.call("s") and r < 0.35:
			_dash_para(m, u)
	elif c == "vorana":
		# Vorana: Q para deixar Brasa (o básico explode sozinho), aro quando colam, dash para sair ou,
		# na ult, os três dashes seguidos em cima do alvo
		var piao := float(m.chg_t.get("vult", 0.0)) > 0.0
		if d < float(q.get("alcance", 400.0)) * 0.85 and linha and r < 0.3 and pronto.call("q") and not piao:
			m.pq = true
			_mirar(m, f, float(q.get("atraso", 0.27)) + d / maxf(200.0, float(q.get("velocidade", 1150.0))), peso_previsao, erro_mira)
		if d < float(e.get("raio", 82.0)) * 0.95 and r < 0.4 and pronto.call("e"):
			m.pe = true
		# o dash da ult vai até a mira: passa perto do alvo e a rajada pega nos dois lados
		if (ult or piao) and d < float(rr.get("alcance", 185.0)) + 60.0 and r < 0.5:
			m.pr = true
		if pronto.call("s"):
			if not piao and d < 100.0 and r < 0.5:
				_dash_para(m, -u)
	elif c == "mori":
		_skills_mori(g, m, d, u, r, ult, q, e, rr)
	elif c == "aurelia":
		_skills_aurelia(g, m, f, d, u, r, ult, q, e, rr)
	elif c == "gravion":
		_skills_gravion(g, m, f, d, u, r, ult, linha, q, rr, s)
	elif c == "sirius":
		SIRIUS.skills(g, m, f, d, u, r, ult, erro_mira, peso_previsao)
	elif c == "tekton":
		OBELISCOS.skills(g, m, f, d, u, r, ult, erro_mira, peso_previsao)
	elif c == "anthares":
		_skills_anthares(g, m, f, d, u, r, ult, linha, q, e, rr)
	elif c == "solenne":
		_skills_solenne(g, m, f, d, u, r, ult, linha, q, e, rr)
	elif c == "brom":
		if d < float(e.get("raio", 160.0)) * 0.9 and r < 0.3 and pronto.call("e"):
			m.pe = true
		if d < float(q.get("raio", 135.0)) and r < 0.35 and pronto.call("q"):
			m.pq = true
		if ult and m.rage_t <= 0.0 and d < 220.0:
			m.pr = true
		if d > 200.0 and d < 360.0 and pronto.call("s") and r < 0.3:
			_dash_para(m, u)
	elif c == "war":
		if not m.blk and f.lock > 0.0 and f.stun <= 0.0 and d < 140.0 and r < 0.3 and pronto.call("e"):
			m.pe = true
			m.eh = true
		if d < float(q.get("raio", 198.0)) * 0.63 and r < 0.35 and pronto.call("q"):
			m.pq = true
		if ult and d < float(rr.get("alcance", 360.0)) * 0.9:
			m.pr = true
		if d > 200.0 and d < 380.0 and pronto.call("s") and r < 0.3:
			_dash_para(m, u)
	elif c == "ves":
		if d < float(e.get("alcance", 168.0)) + 30.0 and r < 0.3 and pronto.call("e"):
			m.pe = true
		if d < float(q.get("raio", 56.0)) + 20.0 and r < 0.4 and pronto.call("q"):
			m.pq = true
		if ult and d < float(rr.get("alcance", 144.0)) + 25.0:
			m.pr = true
		if d > 120.0 and d < float(s.get("alcance", 192.0)) + 50.0 and pronto.call("s") and r < 0.3:
			_dash_para(m, u)
	elif c == "arc":
		if d < minf(580.0, float(q.get("alcance", 800.0))) and linha and r < 0.25 and pronto.call("q"):
			m.pq = true
			_mirar(m, f, d / maxf(200.0, float(q.get("velocidade", 1600.0))), peso_previsao, erro_mira)
		if d < float(e.get("alcance", 250.0)) + 10.0 and r < 0.15 and pronto.call("e"):
			m.pe = true
			var mira_armadilha := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), float(e.get("armar", 0.0)), peso_previsao, erro_mira)
			m.ax = mira_armadilha.x
			m.ay = mira_armadilha.y
		if ult and d < float(rr.get("alcance", 500.0)):
			m.pr = true
			_mirar(m, f, float(rr.get("atraso", 0.7)), peso_previsao, erro_mira)
		if d < 140.0 and r < 0.5 and pronto.call("s"):
			m.ps = true
	elif c == "aion":
		# Bot do Aion joga as duas formas de verdade, não só troca por distância:
		# Tecelão controla de longe (Q em linha, Bolha no agrupamento ou em si
		# quando é diveado, ult mirado de longe), Ponteiro entra para combo
		# (Q dash cortando, E arremesso com previsão e linha livre para
		# teleportar, ult de lanças no meio da briga). Areia cheia amplia a
		# próxima skill, então o bot gasta Q/E/R com muito mais vontade nela.
		var F: Dictionary = g.sk(m, "f")
		var areia_cheia: bool = int(m.aion_areia) >= int(g.sk(m, "b").get("areia_max", 5.0))
		var ra: float = r * (0.35 if areia_cheia else 1.0)
		var vida: float = m.hp / maxf(1.0, m.maxhp)
		var alvo_fraco: bool = f.hp < f.maxhp * float(F.get("bot_alvo_fraco", 0.35))
		# quantos inimigos a ult/Bolha pegariam mirando no alvo (agrupamento)
		var agrupados := 0
		for o in g.enemies(m):
			if o.hp > 0.0 and g.hyp(o.x - f.x, o.y - f.y) <= float(rr.get("raio", 150.0)):
				agrupados += 1
		# Forma com histerese e espera para não oscilar, mais leitura de luta:
		# entra Ponteiro perto, ou de mais longe para finalizar alvo fraco com
		# o E pronto (teleporte). Sai do Ponteiro longe, ou bem antes se a
		# vida estiver baixa, porque Ponteiro exposto com pouca vida morre.
		var espera_ate := float(m.get_meta("aion_bot_troca_ate")) if m.has_meta("aion_bot_troca_ate") else 0.0
		var dist_entra := float(F.get("bot_distancia_ponteiro", 132.0))
		if alvo_fraco and pronto.call("e"):
			dist_entra = float(e.get("alcance", 240.0)) * 0.9
		var dist_sai := float(F.get("bot_distancia_tecelao", 216.0))
		if vida < float(F.get("bot_vida_volta_tecelao", 0.35)):
			dist_sai = float(F.get("bot_distancia_volta_vida_baixa", 150.0))
		if pronto.call("f") and g.gtime >= espera_ate and ((d <= dist_entra and m.aion_forma == 0) or (d > dist_sai and m.aion_forma == 1)):
			m.pf = true
			m.set_meta("aion_bot_troca_ate", g.gtime + float(F.get("recarga", 5.0)) + float(F.get("bot_espera_troca", 2.5)))
		if int(m.aion_forma) == 1:
			# Ponteiro: Q dash só se atravessar o alvo (não gasta colado nem
			# curto demais), mirando onde ele vai estar.
			if d > 70.0 and d < float(q.get("alcance", 144.0)) * 1.05 and ra < 0.55 and pronto.call("q"):
				m.pq = true
				var mira_q_ponteiro := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), 0.12, peso_previsao, erro_mira)
				m.ax = mira_q_ponteiro.x
				m.ay = mira_q_ponteiro.y
			# E target: arremesso rápido (720) com previsão pela velocidade do
			# projétil e só com linha livre, parede bloqueia e não teleporta.
			# Não gasta colado, onde o combo já resolve, salvo finalizar fraco.
			var vel_e := maxf(200.0, float(e.get("velocidade", 720.0)))
			if (d > 80.0 or alvo_fraco) and d < float(e.get("alcance", 240.0)) * 0.95 and ra < 0.6 and pronto.call("e") and linha_tiro(g, Vector2(m.x, m.y), Vector2(f.x, f.y)):
				m.pe = true
				var mira_e_ponteiro := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), clampf(d / vel_e, 0.0, 0.4), peso_previsao, erro_mira)
				m.ax = mira_e_ponteiro.x
				m.ay = mira_e_ponteiro.y
		else:
			# Tecelão: Q em linha com previsão, só com linha livre.
			if d < float(q.get("alcance", 288.0)) * 0.95 and ra < 0.35 and pronto.call("q") and linha_tiro(g, Vector2(m.x, m.y), Vector2(f.x, f.y)):
				m.pq = true
				var mira_q_tecelao := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), clampf(d / maxf(200.0, float(q.get("velocidade", 560.0))), 0.0, 0.5), peso_previsao, erro_mira)
				m.ax = mira_q_tecelao.x
				m.ay = mira_q_tecelao.y
			# Bolha: diveado, põe em si para frear quem entrou. Senão põe no
			# agrupamento ou no alvo, adiantando para onde ele anda.
			if pronto.call("e") and ra < 0.3:
				if d < 110.0:
					m.pe = true
					m.ax = m.x
					m.ay = m.y
				elif d < float(e.get("alcance", 264.0)) + float(e.get("raio", 120.0)) * 0.5 and (agrupados >= 2 or ra < 0.15):
					m.pe = true
					var mira_bolha := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), 0.35, peso_previsao, erro_mira)
					m.ax = mira_bolha.x
					m.ay = mira_bolha.y
		# Ult: vale por agrupamento, alvo fraco ou Areia cheia. Tecelão
		# canaliza 1 s interrompível, então não ulta colado nem na borda do
		# alcance. Ponteiro ulta no meio da briga, lanças em volta dele.
		var ult_vale: bool = agrupados >= 2 or alvo_fraco or areia_cheia or m.ai_ult_t > 20.0
		if ult and ult_vale:
			if int(m.aion_forma) == 1:
				if d < float(rr.get("raio", 120.0)) + 60.0:
					m.pr = true
					# Mantém a mira do Ponteiro sem inventar tempo de voo.
					var mira_r_ponteiro := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), 0.0, peso_previsao, erro_mira)
					m.ax = mira_r_ponteiro.x
					m.ay = mira_r_ponteiro.y
			elif d > 90.0 and d < float(rr.get("alcance", 288.0)) * 0.92:
				m.pr = true
				var mira_r_tecelao := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), 0.5, peso_previsao, erro_mira)
				m.ax = mira_r_tecelao.x
				m.ay = mira_r_tecelao.y
		# Passo Anterior só para fugir de verdade: vida baixa, ou diveado
		# colado, e com o relógio bem mais longe do inimigo que ele agora.
		var d_relogio: float = g.hyp(m.aion_marcador_x - f.x, m.aion_marcador_y - f.y)
		if pronto.call("s") and m.aion_marcador_ativo > 0 and (vida < 0.45 or d < 85.0) and d_relogio > d + 60.0 and r < 0.5:
			m.ps = true
	elif c == "dk":
		# Nyxar: corrente e eclipse têm alcance curto; passo sombrio pula em cima de quem está fraco
		if d < float(q.get("alcance", 270.0)) * 0.95 and linha and r < 0.3 and pronto.call("q"):
			m.pq = true
			_mirar(m, f, d / maxf(200.0, float(q.get("velocidade", 500.0))), peso_previsao, erro_mira)
		if m.mark_t > 0.0:
			# já marcou: aperta E de novo quando o alvo está dentro da explosão, se não estiver quase morto
			if vida_m > 0.25 and g.hyp(m.mark_x - f.x, m.mark_y - f.y) < float(e.get("raio", 65.0)) * 0.9:
				m.pe = true
		elif d < float(e.get("alcance", 280.0)) * 0.9 and f.hp < f.maxhp * 0.45 and r < 0.2 and pronto.call("e"):
			m.pe = true
			var mira_e_nyxar := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), 0.0, peso_previsao, erro_mira)
			m.ax = mira_e_nyxar.x
			m.ay = mira_e_nyxar.y
		if ult and d < float(rr.get("alcance", 260.0)) * 0.95:
			m.pr = true
			_mirar(m, f, float(rr.get("atraso", 0.78)), peso_previsao, erro_mira)
		if d < 110.0 and r < 0.5 and pronto.call("s"):
			_dash_para(m, -u)
	else:
		# Thalion (e qualquer herói novo de longe): Q de longe, E quando chegam perto, SHIFT para fugir
		if d < float(q.get("alcance", 520.0)) and linha and r < 0.25 and pronto.call("q"):
			m.pq = true
			_mirar(m, f, d / maxf(200.0, float(q.get("velocidade", 520.0))), peso_previsao, erro_mira)
		if d < float(e.get("alcance", 210.0)) + 10.0 and r < 0.12 and pronto.call("e"):
			m.pe = true
		if ult and d < float(rr.get("alcance", 380.0)) + 40.0:
			m.pr = true
			_mirar(m, f, float(rr.get("atraso", 0.7)), peso_previsao, erro_mira)
		if d < 110.0 and r < 0.5 and pronto.call("s"):
			_dash_para(m, -u)


# mira a skill onde o alvo vai estar quando ela chegar (previsão e erro são da dificuldade)
static func _mirar(m, f, tempo: float, peso: float, erro: Vector2) -> void:
	var p := ponto_previsto(Vector2(f.x, f.y), Vector2(f.vx, f.vy), clampf(tempo, 0.0, 0.8), peso, erro)
	m.ax = p.x
	m.ay = p.y


static func _dash_para(m, dir: Vector2) -> void:
	m.ps = true
	m.mx = dir.x
	m.my = dir.y

## Estado de decisao explicito (testavel): fugir > desviar_parede > kite > avancar/segurar.
static func estado_decisao(frac_vida: float, dist_alvo: float, alcance: float, parede_atras: bool, parede_frente: bool) -> String:
	if frac_vida < 0.28:
		return "desviar_parede" if parede_atras else "fugir"
	if parede_frente and dist_alvo > alcance:
		return "desviar_parede"
	if dist_alvo < alcance * 0.72:
		return "desviar_parede" if parede_atras else "kite"
	if dist_alvo > alcance * 1.15:
		return "avancar"
	return "segurar"
