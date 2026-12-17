extends RefCounted
# PINGS (avisos no mapa para o time, no estilo do LoL)
#
# Como usar na partida (teclas padrão, dá para trocar em Configurações > Teclas e controle):
# - G simples. ALT ou CTRL + clique: ping no lugar do mouse (em cima de um inimigo vira "ATACAR").
# - Segure G (ou ALT + clique) e arraste: abre a roda -> cima A CAMINHO, direita AJUDA,
#   baixo SUMIU, esquerda PERIGO. Soltar perto do centro cancela a roda e faz o ping normal.
# - V: alerta direto. Botão direito cancela a roda.
# - Controle: D-pad ↑ ping, ← perigo, → a caminho, ↓ sumiu, Y ajuda (no ponto da mira).
#
# Rede: o convidado manda net.send_ping(); o anfitrião confere (rede/validacao.gd) e repassa
# só para o time de quem pingou. Os pings não mexem na partida, são só aviso visual + som.

const VAL := preload("res://rede/validacao.gd")
const UI := preload("res://interface/ui.gd")

const VIDA := 3.2            # segundos que o ping fica na tela
const MAX_NA_TELA := 12
const RODA_RAIO := 64.0      # tamanho da roda (pixels da tela)
const RODA_MIN := 20.0       # arrastar menos que isso = ping normal

# tipo -> [texto, cor, ícone]
const ICONES := {
	"perigo": preload("res://icones/ping_perigo.svg"),
	"caminho": preload("res://icones/ping_caminho.svg"),
	"atacar": preload("res://icones/ping_atacar.svg"),
	"recuar": preload("res://icones/ping_recuar.svg"),
	"objetivo": preload("res://icones/ping_objetivo.svg"),
	"ajuda": preload("res://icones/ping_ajuda.svg"),
	"alvo": preload("res://icones/ping_sinal_simples.svg"),
	"alerta": preload("res://icones/ping_alerta.svg"),
}
const TIPOS := {
	"alerta": ["ALERTA", Color("#ffca55"), "!"],
	"objetivo": ["OBJETIVO", Color("#80eaff"), "O"],
	"recuar": ["RECUAR", Color("#ffa689"), "<"],
	"alvo": ["OLHA AQUI", Color(1.0, 0.86, 0.35), "!"],
	"atacar": ["ATACAR", Color("#ff907f"), "X"],
	"perigo": ["PERIGO", Color("#ff8275"), "!"],
	"caminho": ["A CAMINHO", Color(0.4, 0.72, 1.0), ">>"],
	"sumiu": ["INIMIGO SUMIU", Color(1.0, 0.8, 0.2), "?"],
	"ajuda": ["PRECISO DE AJUDA", Color(0.45, 1.0, 0.55), "+"],
}
# roda: direção -> tipo (ângulo da tela: 0 = direita, PI/2 = baixo)
const RODA := [["ajuda", 0.0], ["sumiu", PI * 0.5], ["perigo", PI], ["caminho", -PI * 0.5],
	["atacar", -PI/4], ["objetivo", PI/4], ["recuar", 3*PI/4], ["alerta", -3*PI/4]]

static var bloquear_clique := false
static var segurando := {}    # roda aberta: {fonte, tela, mundo}
static var _limite := {}      # limite local de spam (mesma regra do anfitrião)


# ---------------------------------------------------------------- criar
# o jogador deste PC pingou (já passa pelo limite de spam)
static func pingar(g, tipo: String, x: float, y: float) -> void:
	if g.P.is_empty() or not TIPOS.has(tipo):
		return
	if not VAL.pode_pingar(_limite, 0, Time.get_ticks_msec() / 1000.0):
		g.sfx.play("click", -10.0, 0.6)
		return
	var me = g.P[0]
	criar(g, tipo, x, y, str(me.pname), true)
	if g.net.is_client_match():
		g.net.send_ping(tipo, x, y)
	elif g.net.playing():
		g.net.host_ping(1, tipo, x, y)


# põe o ping na tela (chamado aqui e pela rede quando um aliado pinga)
static func criar(g, tipo: String, x: float, y: float, quem: String, meu: bool = false) -> void:
	if not TIPOS.has(tipo):
		return
	g.pings.append({"tipo": tipo, "x": x, "y": y, "quem": quem, "t": VIDA, "meu": meu})
	while g.pings.size() > MAX_NA_TELA:
		g.pings.pop_front()
	# o anfitrião grava os sons para mandar a todos: o do ping fica fora (o time inimigo não pode ouvir)
	var rec = g.sfx.rec
	g.sfx.rec = null
	g.sfx.play({"alerta": "ping_perigo", "perigo": "ping_perigo", "atacar": "ping_atacar", "ajuda": "ping_ajuda",
		"caminho": "ping_caminho", "sumiu": "ping_sumiu"}.get(tipo, "ping"))
	g.sfx.rec = rec


# ping "inteligente": em cima de um inimigo vira ATACAR
static func tipo_no_ponto(g, x: float, y: float) -> String:
	if g.P.is_empty():
		return "alvo"
	for o in g.P:
		if o.team != g.P[0].team and o.hp > 0.0 and g.seen_by(g.P[0].team, o) and Vector2(o.x, o.y - 14.0).distance_to(Vector2(x, y)) < 30.0:
			return "atacar"
	return "alvo"


# ---------------------------------------------------------------- roda (segurar G / ALT + clique)
static func ponto_mouse(g) -> Vector2:
	if g.render3d and g.mira3d.is_valid():
		var ponto: Vector2 = g.mira3d.call()
		if ponto.is_finite():
			return ponto
	return g.get_local_mouse_position()


static func comecar_roda(g, fonte: String) -> void:
	if g.P.is_empty():
		return
	segurando = {"fonte": fonte, "tela": g.get_global_mouse_position(), "mundo": ponto_mouse(g)}
	var gravacao = g.sfx.rec
	g.sfx.rec = null
	g.sfx.play("ping_roda", -8.0)
	g.sfx.rec = gravacao


static func roda_escolha(g) -> String:
	if segurando.is_empty():
		return ""
	var d: Vector2 = g.get_global_mouse_position() - segurando["tela"]
	if d.length() < RODA_MIN:
		return ""
	var melhor := ""
	var menor := 99.0
	for r in RODA:
		var dif := absf(angle_difference(d.angle(), r[1]))
		if dif < menor:
			menor = dif
			melhor = r[0]
	return melhor


static func soltar_roda(g, fonte: String) -> void:
	if segurando.is_empty() or segurando["fonte"] != fonte:
		return
	var w: Vector2 = segurando["mundo"]
	var t := roda_escolha(g)
	if t == "":
		t = "alvo" if fonte == "tecla" else tipo_no_ponto(g, w.x, w.y)
	segurando = {}
	pingar(g, t, w.x, w.y)


# ---------------------------------------------------------------- passo e desenho
static func atualizar(g, dt: float) -> void:
	for p in g.pings:
		p["t"] -= dt
	g.pings = g.pings.filter(func(p): return p["t"] > 0.0)
	if g.state != "play":
		segurando = {}


# desenha na tela (chamar depois de draw_set_transform_matrix(transform.affine_inverse()))
static func desenhar(g) -> void:
	# assistindo um inimigo morto, ping do seu time some: ele não vê esse ping
	if not g.P.is_empty() and g.visao_time() != g.P[0].team:
		return
	var tela: Rect2 = g.screen_rect().grow(-24.0)
	for p in g.pings:
		var inf: Array = TIPOS[p["tipo"]]
		var cor: Color = inf[1]
		var idade: float = VIDA - float(p["t"])
		var a := clampf(float(p["t"]) / 0.5, 0.0, 1.0)
		var chao: Vector2 = g.head(p["x"], p["y"], 0.0)
		if tela.has_point(chao):
			# anéis abrindo no chão + plaquinha com ícone
			for k in range(2):
				var f := fmod(idade * 1.4 + k * 0.5, 1.0)
				g.draw_set_transform_matrix(g.transform.affine_inverse() * Transform2D(0.0, Vector2(1.0, 0.45), 0.0, chao))
				g.draw_arc(Vector2.ZERO, 8.0 + f * 34.0, 0.0, TAU, 28, Color(cor.r, cor.g, cor.b, (1.0 - f) * 0.9 * a), 2.5)
				g.draw_set_transform_matrix(g.transform.affine_inverse())
			var pulo := maxf(0.0, 1.0 - idade * 4.0) * 14.0
			var c := chao + Vector2(0.0, -62.0 - pulo)   # acima da cabeça/nome de quem está ali
			g.draw_line(chao, c + Vector2(0, 10), Color(cor.r, cor.g, cor.b, 0.7 * a), 2.0)
			g.draw_circle(c, 12.0, Color(0.04, 0.04, 0.07, 0.9 * a))
			g.draw_arc(c, 12.0, 0.0, TAU, 24, Color(cor.r, cor.g, cor.b, a), 2.5)
			if ICONES.has(p["tipo"]):
				var lado := Vector2.ONE * (16)
				g.draw_texture_rect(ICONES[p["tipo"]], Rect2((c) - lado * 0.5, lado), false, Color(cor, a))
			else:
				UI.text(g, inf[2], Vector2(c.x - 12.0, c.y + 5.5), 15, Color(cor.r, cor.g, cor.b, a), HORIZONTAL_ALIGNMENT_CENTER, 24.0, true)
			UI.text(g, inf[0], Vector2(c.x - 80.0, c.y - 17.0), 10, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 160.0, true)
			if not p["meu"]:
				UI.text(g, str(p["quem"]), Vector2(c.x - 80.0, c.y - 29.0), 8, Color(cor.r, cor.g, cor.b, a * 0.9), HORIZONTAL_ALIGNMENT_CENTER, 160.0, true)
		else:
			# fora da tela: seta na borda apontando para o ping
			var centro: Vector2 = tela.get_center()
			var d := chao - centro
			var k := minf(absf((tela.size.x * 0.5) / maxf(absf(d.x), 0.001)), absf((tela.size.y * 0.5) / maxf(absf(d.y), 0.001)))
			var at := centro + d * k
			var ang := d.angle()
			var pts := PackedVector2Array([at + Vector2(16, 0).rotated(ang), at + Vector2(-6, -10).rotated(ang), at + Vector2(-6, 10).rotated(ang)])
			g.draw_colored_polygon(pts, Color(cor.r, cor.g, cor.b, a))
			g.draw_circle(at - Vector2(14, 0).rotated(ang), 11.0, Color(0.04, 0.04, 0.07, 0.9 * a))
			if ICONES.has(p["tipo"]):
				var lado := Vector2.ONE * (16)
				g.draw_texture_rect(ICONES[p["tipo"]], Rect2((at - Vector2(14, 0).rotated(ang)) - lado * 0.5, lado), false, Color(cor, a))
			else:
				UI.text(g, inf[2], at - Vector2(14, 0).rotated(ang) + Vector2(-10, 4.5), 11, Color(cor.r, cor.g, cor.b, a), HORIZONTAL_ALIGNMENT_CENTER, 20.0, true)
	if not segurando.is_empty():
		desenhar_roda(g)


static func desenhar_roda(g) -> void:
	var c: Vector2 = segurando["tela"]
	var d: Vector2 = g.get_global_mouse_position() - c
	if d.length() < 6.0:
		return   # só aparece quando começa a arrastar (clique rápido = ping normal)
	var esc := roda_escolha(g)
	g.draw_circle(c, RODA_RAIO + 10.0, Color(0.02, 0.02, 0.05, 0.55))
	g.draw_arc(c, RODA_RAIO + 10.0, 0.0, TAU, 40, Color(0.94, 0.7, 0.29, 0.6), 1.5)
	g.draw_arc(c, RODA_MIN, 0.0, TAU, 24, Color(1, 1, 1, 0.35), 1.0)
	for r in RODA:
		var inf: Array = TIPOS[r[0]]
		var cor: Color = inf[1]
		var on: bool = r[0] == esc
		var pos: Vector2 = c + Vector2.from_angle(r[1]) * RODA_RAIO * 0.78
		g.draw_circle(pos, 15.0 if on else 12.0, Color(cor.r * 0.3, cor.g * 0.3, cor.b * 0.3, 0.95) if on else Color(0.05, 0.05, 0.08, 0.9))
		g.draw_arc(pos, 15.0 if on else 12.0, 0.0, TAU, 24, cor if on else Color(cor.r, cor.g, cor.b, 0.6), 2.0)
		if ICONES.has(r[0]):
			var lado := Vector2.ONE * (20 if on else 16)
			g.draw_texture_rect(ICONES[r[0]], Rect2((pos) - lado * 0.5, lado), false, cor)
		else:
			UI.text(g, inf[2], Vector2(pos.x - 12.0, pos.y + 5.5), 14 if on else 12, cor, HORIZONTAL_ALIGNMENT_CENTER, 24.0, true)
		if on:
			UI.text(g, inf[0], Vector2(c.x - 90.0, c.y + RODA_RAIO + 28.0), 12, cor, HORIZONTAL_ALIGNMENT_CENTER, 180.0, true)
	g.draw_line(c, c + d.limit_length(RODA_RAIO), Color(1, 1, 1, 0.6), 1.5)
