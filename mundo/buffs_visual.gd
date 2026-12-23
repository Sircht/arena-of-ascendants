extends RefCounted
# Projeções das fontes solares. Apenas desenho, sem relógio de coleta próprio.
const TIPOS := ["dano", "vel", "regen"]
const CHAVES := ["dano", "velocidade", "regeneracao"]
const COR := {"dano": Color("#ff4328"), "vel": Color("#00c4e4"), "regen": Color("#18d078")}
const MARFIM := Color("#fffae1")
const OURO := Color("#ffda80")

# Chama com centelha, duas plumas abertas e folha em coração com cruz.
const CHAMA := [0,-21, 7,-12, 8,-4, 13,-9, 15,1, 12,10, 5,16, 0,18, -8,15, -14,8, -15,-2, -10,-11, -8,-3, -3,-9]
const FAISCA := [1,-10, 5,2, 8,0, 5,9, 0,13, -5,9, -7,3, -3,4]
const ASA := [1,1, 9,-9, 24,-13, 18,-4, 10,-2, 17,0, 11,5, 6,6, 11,8, 2,14]
const FOLHA := [0,18, -13,7, -18,-2, -16,-11, -8,-15, 0,-10, 8,-15, 16,-11, 18,-2, 13,7]
const CRUZ := [-2,-8, 2,-8, 2,-3, 8,-3, 8,1, 2,1, 2,8, -2,8, -2,1, -8,1, -8,-3, -2,-3]


static func cor(tipo: String) -> Color:
	return COR.get(tipo, MARFIM)


# O transform do jogo já desconta a margem da tela (arena3d/jogo_base.gd, transformacao_chao).
# Descontar de novo aqui jogava os ícones para a esquerda do herói em tela 16:9.
static func _centro(_ci, p: Vector2) -> Vector2:
	return p


static func _vidro(ci: CanvasItem, forma: Array, tinta: Color, alfa: float, espelho := 1.0) -> void:
	var v := PackedVector2Array()
	for i in range(0, forma.size(), 2):
		v.append(Vector2(forma[i] * espelho, forma[i+1]))
	ci.draw_colored_polygon(v, Color(tinta, 0.42 * alfa))
	v.append(v[0])
	# Halo externo suave e linha clara protegida contra pisos de mármore.
	ci.draw_polyline(v, Color(tinta, 0.10 * alfa), 7.0, true)
	ci.draw_polyline(v, Color(tinta.darkened(0.48), 0.78 * alfa), 3.0, true)
	ci.draw_polyline(v, Color(tinta.lerp(MARFIM, 0.73), 0.98 * alfa), 1.25, true)


static func _simbolo(ci: CanvasItem, tipo: String, p: Vector2, t: float, escala: float, alfa: float) -> void:
	# Girar de leve sem nunca mostrar o símbolo de perfil.
	var giro := t * 0.86
	var largura := 0.91 + 0.09 * cos(giro)
	ci.draw_set_transform(p, 0.12 * sin(giro), Vector2(largura, 1.15) * escala)
	var tinta := cor(tipo)
	ci.draw_circle(Vector2.ZERO, 20, Color(tinta, 0.055 * alfa))
	match tipo:
		"dano":
			_vidro(ci, CHAMA, tinta, alfa)
			_vidro(ci, FAISCA, Color("#ffaf37"), alfa)
		"vel":
			_vidro(ci, ASA, tinta, alfa)
			_vidro(ci, ASA, tinta, alfa, -1.0)
			ci.draw_line(Vector2(0,-8), Vector2(0,7), Color(MARFIM,alfa), 1.6, true)
		"regen":
			_vidro(ci, FOLHA, tinta, alfa)
			_vidro(ci, CRUZ, tinta.lightened(0.52), alfa)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


static func _recarga(ci: CanvasItem, p: Vector2, falta: float, duracao: float, t: float) -> void:
	var carga := clampf(1.0 - falta / maxf(0.01, duracao), 0, 1)
	var inicio := -PI * 0.5
	ci.draw_arc(p, 14, 0, TAU, 40, Color("#4b423e88"), 1.8, true)
	if carga > 0.001:
		ci.draw_arc(p, 14, inicio, inicio+TAU*carga, 40, Color(MARFIM,0.87), 1.5, true)
	if falta <= 2.0:
		# A próxima relíquia é sorteada pelo host. Não antecipar a cor anterior.
		for i in range(4):
			var v := Vector2.from_angle(t + i*PI/2)
			ci.draw_line(p+v*16, p+v*(17+falta*2), OURO, 1.4, true)


static func draw_ponto(ci, b: Dictionary, tempo: float, respawn: float) -> void:
	var p := _centro(ci, Vector2(b.x, b.y))
	var cfg: Dictionary = ci.buffs_cfg()
	if not b.ativo or not COR.has(b.tipo):
		var dur := respawn if b.tipo != "" else float(cfg.get("primeiro_spawn",10.0))
		_recarga(ci, p, b.t, dur, tempo)
		return
	var raio := float(cfg.get("raio_coleta",40.0))
	var tinta := cor(b.tipo)
	var fase := tempo + float(b.x) * 0.013
	# A linha de coleta usa o raio real. Só os dois reflexos se deslocam.
	ci.draw_arc(p, raio, 0, TAU, 64, Color(tinta.darkened(0.43),0.42), 1.0, true)
	for i in range(2):
		var ang := fase * 0.67 + PI*i
		ci.draw_arc(p, raio, ang, ang+0.51, 12, Color(tinta.lerp(MARFIM,0.62),0.87), 1.6, true)
	ci.draw_set_transform(p,0,Vector2(1,0.43))
	ci.draw_circle(Vector2.ZERO,14,Color(tinta.darkened(0.60),0.13))
	ci.draw_arc(Vector2.ZERO,10,0,TAU,32,Color(tinta,0.63),1.2,true)
	ci.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var a := 1.0
	if ci.render3d:
		for m in ci.P:
			if absf(m.x-b.x) < 36 and m.y-b.y > -25 and m.y-b.y < 64:
				if ci.body_visible(m) and ci.seen_by(ci.visao_time(),m):
					a = 0.25
					break
	var q := p + Vector2.UP * (27.0 + 2.6*sin(fase*2.2))
	_simbolo(ci,b.tipo,q,fase,0.84,a)
	for i in range(4):
		var f := fposmod(fase*0.62+i*0.25,1.0)
		var v := p+Vector2(cos(i*2.4+fase)*18,-f*38)
		ci.draw_line(v,v+Vector2.UP*2.5,Color(tinta.lightened(0.42),sin(PI*f)*a),1.25,true)


# A duração replicada determina a subida na coleta e a marca enquanto ativo.
# com_voo = false: só o ícone pequeno acima do herói (na partida 3D o voo é a malha 3D).
static func draw_pegou(ci, m, cfg: Dictionary, com_voo := true) -> void:
	if m.hp <= 0:
		return
	var tempos := [m.buff_dano_t,m.buff_vel_t,m.regen_t]
	var ativos := 0
	for restante in tempos:
		if restante > 0:
			ativos += 1
	if ativos == 0:
		return
	var p := _centro(ci,Vector2(m.x,m.y))
	var x := -8.0*(ativos-1)
	for i in range(3):
		if tempos[i] <= 0:
			continue
		var tipo: String = TIPOS[i]
		var dt := float(cfg[CHAVES[i]].duracao) - float(tempos[i])
		var f := clampf(dt/0.85,0,1)
		_simbolo(ci,tipo,p+Vector2(x,23),0.0,0.34,0.95)
		if f < 1 and com_voo:
			var lado := -1.0 if i == 0 else 1.0
			var q := p + Vector2(lado*(22.0+7.0*sin(f*PI))+x, 8.0-76.0*f)
			_simbolo(ci,tipo,q,dt,0.58,1.0-f*f)
			for j in range(3):
				var v := q + Vector2(lado*(j-1)*5,10+j*4)
				ci.draw_line(v,v+Vector2.DOWN*4,Color(cor(tipo),0.7*(1-f)),1.6,true)
		x += 16
