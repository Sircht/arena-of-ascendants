extends Node3D
# MAPA BASE 3D — Cidade-templo de Pedraluz (90 x 64 m), o mapa onde o jogo acontece.
# Inspirado na complexidade do BAPBAP (quarteirões densos, ruas e becos estreitos,
# pátios de luta, cobertura baixa, distritos com identidade), mas no tema do Arena:
# pedra clara, telhados de telha, tinta sumi-e, praça do templo, mercado, biblioteca.
#
# Distritos (simetria de rotação de 180°, nenhum lado nasce com vantagem):
#   centro ....... Praça do Templo (aberta, pórticos N/S, altares, círculo de tinta)
#   NO / SE ...... Biblioteca / Arquivo (salas fechadas de 1 porta, estantes, santuário com loot)
#   NE / SO ...... Mercado (barracas baixas em fileiras, quarteirões nos cantos)
#   E / O ........ Pátio das Lanternas (arena de luta cercada de prédios, fonte no meio)
#   N / S ........ Quarteirões residenciais com becos e quintais
#   volta ........ anel de ruas, avenida N-S, beco perimetral atrás dos prédios, muralha
#
# O desenho mora nas tabelas abaixo (metros; x = leste, z = sul, câmera ao sul).
# Sólido = [x, z, largura, profundidade, altura, tipo]. Altura >= 2,2 bloqueia a
# visão (fog); altura baixa é cobertura: bloqueia corpo e projétil, não a visão.
# A simulação continua em x/y (main.gd): jogo_base.gd converte os sólidos em
# obstáculos dela e usa linha_visao_livre() para o fog. Quem monta o jogo é
# jogo_base.gd / jogo_base.tscn (abrir e apertar F6). Ver LEIA-ME.md.

const LARG := 90.0          # metros (eixo X)
const PROF := 64.0          # metros (eixo Z)
const ALTURA_VISAO := 2.2   # a partir daqui o sólido bloqueia a linha de visão
const ALTURA_TIRO := 1.3    # a partir daqui (classe média) o sólido bloqueia o tiro; cobertura baixa o tiro passa por cima

const SOLIDOS := [
	[0, -32, 92, 1.6, 5, "muralha"],
	[0, 32, 92, 1.6, 5, "muralha"],
	[-45, 0, 1.6, 64, 5, "muralha"],
	[45, 0, 1.6, 64, 5, "muralha"],
	[-2.4, -2.4, 1.7, 1.7, 1, "altar"],
	[-11, -4.8, 3.4, 1.1, 1.1, "mureta"],
	[-14.5, -6.8, 1.1, 1.1, 3.6, "pilar"],
	[-2.4, 2.4, 1.7, 1.7, 1, "altar"],
	[-11, 4.8, 3.4, 1.1, 1.1, "mureta"],
	[-14.5, 6.8, 1.1, 1.1, 3.6, "pilar"],
	[2.4, -2.4, 1.7, 1.7, 1, "altar"],
	[11, -4.8, 3.4, 1.1, 1.1, "mureta"],
	[14.5, -6.8, 1.1, 1.1, 3.6, "pilar"],
	[2.4, 2.4, 1.7, 1.7, 1, "altar"],
	[11, 4.8, 3.4, 1.1, 1.1, "mureta"],
	[14.5, 6.8, 1.1, 1.1, 3.6, "pilar"],
	[-12, -7.6, 1, 1, 3.6, "pilar"],
	[-8, -7.6, 1, 1, 3.6, "pilar"],
	[-4, -7.6, 1, 1, 3.6, "pilar"],
	[4, -7.6, 1, 1, 3.6, "pilar"],
	[8, -7.6, 1, 1, 3.6, "pilar"],
	[12, -7.6, 1, 1, 3.6, "pilar"],
	[-12, 7.6, 1, 1, 3.6, "pilar"],
	[-8, 7.6, 1, 1, 3.6, "pilar"],
	[-4, 7.6, 1, 1, 3.6, "pilar"],
	[4, 7.6, 1, 1, 3.6, "pilar"],
	[8, 7.6, 1, 1, 3.6, "pilar"],
	[12, 7.6, 1, 1, 3.6, "pilar"],
	[-30.5, -27, 19, 1, 3.4, "parede_biblio"],
	[30.5, 27, 19, 1, 3.4, "parede_biblio"],
	[-40, -19.75, 1, 14.5, 3.4, "parede_biblio"],
	[40, 19.75, 1, 14.5, 3.4, "parede_biblio"],
	[-30.5, -12.5, 19, 1, 3.4, "parede_biblio"],
	[30.5, 12.5, 19, 1, 3.4, "parede_biblio"],
	[-21, -22, 1, 10, 3.4, "parede_biblio"],
	[21, 22, 1, 10, 3.4, "parede_biblio"],
	[-21, -13.5, 1, 2, 3.4, "parede_biblio"],
	[21, 13.5, 1, 2, 3.4, "parede_biblio"],
	[-31, -23.5, 9, 1, 2.4, "estante"],
	[31, 23.5, 9, 1, 2.4, "estante"],
	[-31, -19, 9, 1, 2.4, "estante"],
	[31, 19, 9, 1, 2.4, "estante"],
	[-25.5, -21.25, 1, 3.5, 2.4, "estante"],
	[25.5, 21.25, 1, 3.5, 2.4, "estante"],
	[-33, -14, 1, 2, 3.4, "parede_biblio"],
	[33, 14, 1, 2, 3.4, "parede_biblio"],
	[-36.5, -18, 6, 1, 3.4, "parede_biblio"],
	[36.5, 18, 6, 1, 3.4, "parede_biblio"],
	[-36, -24.8, 2.2, 1.2, 1, "caixa"],
	[36, 24.8, 2.2, 1.2, 1, "caixa"],
	[-23.5, -25, 1.6, 1.6, 1, "caixa"],
	[23.5, 25, 1.6, 1.6, 1, "caixa"],
	[36, -24, 8, 6, 4.6, "predio"],
	[-36, 24, 8, 6, 4.6, "predio"],
	[24.5, -24.5, 6, 5, 4, "predio"],
	[-24.5, 24.5, 6, 5, 4, "predio"],
	[38.5, -14.5, 3.5, 4, 4.2, "predio"],
	[-38.5, 14.5, 3.5, 4, 4.2, "predio"],
	[24.5, -18.5, 3.6, 1.4, 1.3, "barraca"],
	[-24.5, 18.5, 3.6, 1.4, 1.3, "barraca"],
	[24.5, -14.8, 3.6, 1.4, 1.3, "barraca"],
	[-24.5, 14.8, 3.6, 1.4, 1.3, "barraca"],
	[30.5, -18.5, 3.6, 1.4, 1.3, "barraca"],
	[-30.5, 18.5, 3.6, 1.4, 1.3, "barraca"],
	[30.5, -14.8, 3.6, 1.4, 1.3, "barraca"],
	[-30.5, 14.8, 3.6, 1.4, 1.3, "barraca"],
	[36.5, -18.5, 3.6, 1.4, 1.3, "barraca"],
	[-36.5, 18.5, 3.6, 1.4, 1.3, "barraca"],
	[36.5, -14.8, 3.6, 1.4, 1.3, "barraca"],
	[-36.5, 14.8, 3.6, 1.4, 1.3, "barraca"],
	[27.5, -21.2, 1.2, 1.2, 1, "caixa"],
	[-27.5, 21.2, 1.2, 1.2, 1, "caixa"],
	[33.5, -16.6, 1.2, 1.2, 1, "caixa"],
	[-33.5, 16.6, 1.2, 1.2, 1, "caixa"],
	[21.8, -16, 1, 5, 1.1, "mureta"],
	[-21.8, 16, 1, 5, 1.1, "mureta"],
	[25.5, -6.5, 9, 5, 4.6, "predio"],
	[-25.5, 6.5, 9, 5, 4.6, "predio"],
	[36.5, -6.5, 7, 5, 5.2, "predio"],
	[-36.5, 6.5, 7, 5, 5.2, "predio"],
	[25.5, 6.5, 9, 5, 4.6, "predio"],
	[-25.5, -6.5, 9, 5, 4.6, "predio"],
	[36.5, 6.5, 7, 5, 5.2, "predio"],
	[-36.5, -6.5, 7, 5, 5.2, "predio"],
	[39, 0, 3, 8, 5, "predio"],
	[-39, 0, 3, 8, 5, "predio"],
	[30, 0, 4, 4, 1, "fonte"],
	[-30, 0, 4, 4, 1, "fonte"],
	[24, -2.8, 1.2, 1.2, 1, "caixa"],
	[-24, 2.8, 1.2, 1.2, 1, "caixa"],
	[24, 2.8, 1.2, 1.2, 1, "caixa"],
	[-24, -2.8, 1.2, 1.2, 1, "caixa"],
	[34.2, -2.1, 1.8, 1, 1.1, "mureta"],
	[-34.2, 2.1, 1.8, 1, 1.1, "mureta"],
	[34.2, 2.1, 1.8, 1, 1.1, "mureta"],
	[-34.2, -2.1, 1.8, 1, 1.1, "mureta"],
	[-13, -23, 7, 8, 5, "predio"],
	[13, 23, 7, 8, 5, "predio"],
	[-6, -16, 5, 7, 4.2, "predio"],
	[6, 16, 5, 7, 4.2, "predio"],
	[-13.5, -13.8, 4, 1, 1.1, "mureta"],
	[13.5, 13.8, 4, 1, 1.1, "mureta"],
	[-15.8, -15.5, 1, 2.6, 1.1, "mureta"],
	[15.8, 15.5, 1, 2.6, 1.1, "mureta"],
	[-10.5, -20.5, 1.2, 1.2, 1, "caixa"],
	[10.5, 20.5, 1.2, 1.2, 1, "caixa"],
	[10, -22, 11, 9, 5.6, "predio"],
	[-10, 22, 11, 9, 5.6, "predio"],
	[5.2, -14.5, 1.2, 1.2, 1, "caixa"],
	[-5.2, 14.5, 1.2, 1.2, 1, "caixa"],
	[14.8, -14.5, 1.2, 1.2, 1, "caixa"],
	[-14.8, 14.5, 1.2, 1.2, 1, "caixa"],
	[10, -12.8, 5, 1, 1.1, "mureta"],
	[-10, 12.8, 5, 1, 1.1, "mureta"],
	[18.75, -5.5, 1.2, 1.2, 1, "caixa"],
	[-18.75, 5.5, 1.2, 1.2, 1, "caixa"],
	[18.75, 5.5, 1.2, 1.2, 1, "caixa"],
	[-18.75, -5.5, 1.2, 1.2, 1, "caixa"],
	[-18.75, -24, 1.2, 1.2, 1, "caixa"],
	[18.75, 24, 1.2, 1.2, 1, "caixa"],
]
const CHAO := [
	[0, 0, 34, 18, "praca"],
	[-30.5, -19.75, 20, 15.5, "biblioteca"],
	[30.5, 19.75, 20, 15.5, "biblioteca"],
	[30.5, -19.75, 20, 15.5, "mercado"],
	[-30.5, 19.75, 20, 15.5, "mercado"],
	[30.5, 0, 20, 18, "patio"],
	[-30.5, 0, 20, 18, "patio"],
	[-10, -19.75, 14, 15.5, "quarteirao"],
	[10, 19.75, 14, 15.5, "quarteirao"],
	[10, -19.75, 14, 15.5, "quarteirao"],
	[-10, 19.75, 14, 15.5, "quarteirao"],
	[0, -19.75, 6, 15.5, "rua"],
	[0, 19.75, 6, 15.5, "rua"],
	[-18.75, 0, 3.5, 64, "rua"],
	[18.75, 0, 3.5, 64, "rua"],
	[0, -10.5, 90, 3, "rua"],
	[0, 10.5, 90, 3, "rua"],
]
const PROPS := [
	[-43.6, -30.6, "torre"],
	[-43.6, 30.6, "torre"],
	[43.6, -30.6, "torre"],
	[43.6, 30.6, "torre"],
	[-7.5, -6.2, "arvore"],
	[-15.5, -2.8, "lanterna"],
	[-7.5, 6.2, "arvore"],
	[-15.5, 2.8, "lanterna"],
	[7.5, -6.2, "arvore"],
	[15.5, -2.8, "lanterna"],
	[7.5, 6.2, "arvore"],
	[15.5, 2.8, "lanterna"],
	[0, -7.6, "portico"],
	[0, 7.6, "portico"],
	[0, 0, "circulo_tinta"],
	[-30.5, -19.75, "telhado_biblio"],
	[30.5, 19.75, "telhado_biblio"],
	[30.5, -21.6, "lanterna"],
	[-30.5, 21.6, "lanterna"],
	[24, -12.8, "arvore"],
	[-24, 12.8, "arvore"],
	[22.3, -3.5, "lanterna"],
	[-22.3, 3.5, "lanterna"],
	[22.3, 3.5, "lanterna"],
	[-22.3, -3.5, "lanterna"],
	[36, 0, "arvore"],
	[-36, 0, "arvore"],
	[-13, -16.5, "arvore"],
	[13, 16.5, "arvore"],
	[10, -15.8, "lanterna"],
	[-10, 15.8, "lanterna"],
	[18.75, -10.5, "lanterna"],
	[-18.75, 10.5, "lanterna"],
	[-18.75, 10.5, "lanterna"],
	[18.75, -10.5, "lanterna"],
	[0, -24, "lanterna"],
	[0, 24, "lanterna"],
	[42, 0, "arvore"],
	[-42, 0, "arvore"],
	[-42, 14, "arvore"],
	[42, -14, "arvore"],
]
const LOOT := [
	[0, 0],
	[-36.5, -15.2],
	[36.5, 15.2],
	[-23.5, -21.2],
	[23.5, 21.2],
	[30.5, -16.6],
	[-30.5, 16.6],
	[30, -3.2],
	[-30, 3.2],
]
const SPAWNS := [
	[-13.5, -4.2],
	[-18.75, -15.75],
	[30.5, -13.2],
	[7.5, -14.5],
	[35.5, 0],
	[13.5, 4.2],
	[13.5, -4.2],
	[18.75, -15.75],
	[-30.5, 13.2],
	[-7.5, 14.5],
	[-35.5, 0],
	[-13.5, 4.2],
]

# O mapa que o jogo usa lê estas variáveis (não as constantes): outro mapa pode estender
# este arquivo e trocar as tabelas no _init (ex.: arena3d/mapa_ilha.gd).
var larg: float = LARG
var prof: float = PROF
var solidos: Array = SOLIDOS
var props: Array = PROPS
var pontos_loot: Array = LOOT
var pontos_spawn: Array = SPAWNS
var moitas: Array = []      # [x, z, largura, profundidade] (metros): quem está dentro some para o inimigo

var altos: Array = []       # Rect2 (metros) dos sólidos que bloqueiam a visão
var _fade: Array = []       # {mat, rect, alfa}: telhados/paredes que somem p/ não esconder o jogador
var _tex := {}
var _mats := {}
var _mat_zona_superficie: ShaderMaterial  # cor fora da zona nas superfícies do mapa


func loot() -> Array:
	return pontos_loot


func spawns() -> Array:
	return pontos_spawn


# moitas no formato que main.gd (bush_at) entende: {r (px), tipo "moita"}
func moitas_obs(ppm: float, centro: Vector2) -> Array:
	var out: Array = []
	for m in moitas:
		var c := centro + Vector2(float(m[0]), float(m[1])) * ppm
		var tam := Vector2(float(m[2]), float(m[3])) * ppm
		out.append({"r": Rect2(c - tam * 0.5, tam), "h": 30.0, "tipo": "moita", "solido": false})
	return out


# obstáculos da simulação (Rect2 em pixels), a partir dos sólidos
func retangulos_obstaculo(ppm: float, centro: Vector2) -> Array:
	var out: Array = []
	for s in solidos:
		var c := centro + Vector2(float(s[0]), float(s[1])) * ppm
		out.append(Rect2(c - Vector2(float(s[2]), float(s[3])) * ppm * 0.5,
			Vector2(float(s[2]), float(s[3])) * ppm))
	return out


# classe de altura de um sólido (data/mapas3d/kit_modular.json, bloco alturas):
# baixa = movimento sim, tiro e visão não; média = movimento e tiro; marco = tudo + orientação
func classe_altura(alt: float) -> String:
	if alt >= 7.2:
		return "marco"
	if alt >= ALTURA_TIRO:
		return "media"
	return "baixa"


# obstáculos que param o TIRO (Rect2 em pixels): só média e marco. Cobertura baixa
# continua em retangulos_obstaculo (para o corpo), mas o tiro passa por cima dela.
func retangulos_tiro(ppm: float, centro: Vector2) -> Array:
	var out: Array = []
	for s in solidos:
		# canal e vazio param o tiro como antes; cobertura baixa de peça, não
		if float(s[4]) < ALTURA_TIRO and not str(s[5]) in ["canal", "vazio"]:
			continue
		var c := centro + Vector2(float(s[0]), float(s[1])) * ppm
		out.append(Rect2(c - Vector2(float(s[2]), float(s[3])) * ppm * 0.5,
			Vector2(float(s[2]), float(s[3])) * ppm))
	return out


# a linha de visão a->b (metros) está livre de prédio/parede alta?
# `paredes` limita a conta às que interessam (o fog passa só as de perto do olho)
func linha_visao_livre(a: Vector2, b: Vector2, paredes: Array = altos) -> bool:
	# caixa do segmento primeiro: parede longe da linha nem entra no teste fino
	var caixa := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)),
		Vector2(absf(b.x - a.x), absf(b.y - a.y)))
	for r in paredes:
		var parede: Rect2 = (r as Rect2).grow(-0.04)
		if caixa.intersects(parede) and _segmento_cruza_rect(a, b, parede):
			return false
	return true


func _segmento_cruza_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	# método das lajes: intervalo do parâmetro t dentro do retângulo em cada eixo
	var t0 := 0.0
	var t1 := 1.0
	for eixo in range(2):
		var ini: float = a[eixo]
		var dir: float = b[eixo] - a[eixo]
		var lo: float = r.position[eixo]
		var hi: float = r.end[eixo]
		if absf(dir) < 0.0001:
			if ini < lo or ini > hi:
				return false
		else:
			var ta := (lo - ini) / dir
			var tb := (hi - ini) / dir
			if ta > tb:
				var tmp := ta
				ta = tb
				tb = tmp
			t0 = maxf(t0, ta)
			t1 = minf(t1, tb)
			if t0 > t1:
				return false
	return true


# telhado/parede entre a câmera (sul) e o jogador fica translúcido; idem o teto
# da biblioteca quando o jogador está dentro dela. pos em metros.
func atualizar_fade(pos: Vector2, dt: float) -> void:
	for f in _fade:
		var r: Rect2 = f["rect"]
		var dentro: bool = r.grow(1.2).has_point(pos)
		var na_frente: bool = r.end.y > pos.y + 0.8 and pos.y > r.position.y - 7.0 \
			and pos.x > r.position.x - 2.0 and pos.x < r.end.x + 2.0
		var alvo := 0.35 if (dentro or na_frente) else 1.0  # parcial, igual fade_parede do kit
		var alfa: float = lerpf(float(f["alfa"]), alvo, minf(1.0, dt * 5.0))
		f["alfa"] = alfa
		(f["mat"] as StandardMaterial3D).albedo_color.a = alfa
		if f.has("zona_mat"):
			(f["zona_mat"] as ShaderMaterial).set_shader_parameter("alfa_fade", alfa)


# ------------------------------------------------------------------ construção
func construir() -> void:
	_ambiente()
	# chão base (tinta/grama escura fora das ruas) + manchas de chão por distrito
	_caixa(Vector3(LARG + 3, 1, PROF + 3), Vector3(0, -0.52, 0), "pedra_media")
	_chao_unificado()
	for s in solidos:
		_solido(s)
	for p in props:
		_prop(float(p[0]), float(p[1]), str(p[2]))


# chão como uma peça só: textura grande pintada (praça de mármore, ruas claras,
# distritos em tons próximos com transição suave) — nada de retalhos/grade
func _chao_unificado() -> void:
	var w := 512
	var h := 364
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for py in range(h):
		for px in range(w):
			var mx := (float(px) / w - 0.5) * LARG
			var mz := (float(py) / h - 0.5) * PROF
			var n := _ruido(mx * 0.35, mz * 0.35, 31)
			var n2 := _ruido(mx * 1.6, mz * 1.6, 47)
			# base: pedra clara quente com variação ampla
			var cor := Color(0.66, 0.57, 0.45).darkened(n * 0.1 + n2 * 0.05)
			# distritos: véu de cor suave (mercado quente, biblioteca fria, pátio azulado)
			var veu := Color(0, 0, 0, 0)
			if absf(mx) > 20.5 and absf(mz) > 12.0:
				var mercado := (mx > 0) == (mz < 0)
				veu = Color(0.85, 0.62, 0.4, 0.22) if mercado else Color(0.45, 0.55, 0.78, 0.2)
			elif absf(mx) > 20.5:
				veu = Color(0.5, 0.62, 0.8, 0.16)
			cor = cor.lerp(Color(veu.r, veu.g, veu.b), veu.a)
			# ruas: faixas mais claras e lisas
			var rua := minf(absf(absf(mx) - 18.75), absf(absf(mz) - 10.5))
			rua = minf(rua, absf(mx) - 1.2 if absf(mz) > 9.0 else 99.0)
			if rua < 1.9:
				cor = cor.lerp(Color(0.88, 0.83, 0.72), clampf((1.9 - rua) / 1.9, 0.0, 1.0) * 0.75)
			# praça central de mármore com anel dourado pintado
			var dp := Vector2(mx / 1.35, mz).length()
			if absf(mx) < 17.0 and absf(mz) < 9.0:
				var veio := absf(sin((mx * 0.5 + mz * 1.1 + n * 5.0) * PI))
				cor = Color(0.8, 0.73, 0.6).darkened(n2 * 0.06)
				if veio < 0.08:
					cor = Color(0.74, 0.62, 0.4)
			if absf(dp - 8.6) < 0.22:
				cor = Color(0.85, 0.64, 0.28)
			img.set_pixel(px, py, cor)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.roughness = 0.92
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(LARG + 3, PROF + 3)
	mi.mesh = plano
	mi.material_override = mat
	mi.position = Vector3(0, 0.02, 0)
	add_child(mi)


func _chao_kind(tipo: String) -> String:
	match tipo:
		"praca":
			return "marmore"
		"rua":
			return "calcadao"
		"patio":
			return "pedra_clara"
		"biblioteca":
			return "madeira"
		"mercado":
			return "terra"
		_:
			return "calcadao"


func _solido(s: Array) -> void:
	var x := float(s[0])
	var z := float(s[1])
	var larg := float(s[2])
	var prof := float(s[3])
	var alt := float(s[4])
	var tipo := str(s[5])
	var rect := Rect2(x - larg * 0.5, z - prof * 0.5, larg, prof)
	if alt >= ALTURA_VISAO:
		altos.append(rect)
	match tipo:
		"predio":
			# volume único de enxaimel + telhado contínuo de duas águas
			_caixa(Vector3(larg, alt, prof), Vector3(x, alt * 0.5, z), "reboco", rect)
			_vitrais(x, z, larg, prof, alt, rect)
			_telhado(x, z, larg, prof, alt, rect, _telha_do_lugar(x, z), 42.0)
		"parede_biblio":
			_caixa(Vector3(larg, alt, prof), Vector3(x, alt * 0.5, z), "reboco_biblio", rect)
			_caixa(Vector3(larg + 0.24, 0.22, prof + 0.24), Vector3(x, alt + 0.08, z), "madeira", rect)
		"muralha":
			_caixa(Vector3(larg, alt, prof), Vector3(x, alt * 0.5, z), "pedra_escura")
			_caixa(Vector3(larg + 0.3, 0.4, prof + 0.3), Vector3(x, alt + 0.2, z), "pedra_media")
		"pilar":
			# coluna do templo: fuste canelado de mármore, capitel dourado
			var fuste := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = larg * 0.42
			cil.bottom_radius = larg * 0.48
			cil.height = alt
			cil.radial_segments = 14
			fuste.mesh = cil
			fuste.material_override = _mat("marmore")
			fuste.position = Vector3(x, alt * 0.5, z)
			add_child(fuste)
			_caixa(Vector3(larg + 0.34, 0.26, prof + 0.34), Vector3(x, alt + 0.1, z), "ouro")
			_caixa(Vector3(larg + 0.45, 0.4, prof + 0.45), Vector3(x, 0.2, z), "pedra_media")
		"estante":
			_caixa(Vector3(larg, alt, prof), Vector3(x, alt * 0.5, z), "estante", rect)
		"barraca":
			_caixa(Vector3(larg, alt, prof), Vector3(x, alt * 0.5, z), "madeira")
			var toldo := _caixa(Vector3(larg + 0.7, 0.12, prof + 1.1),
				Vector3(x, alt + 0.42, z), "toldo")
			toldo.rotation_degrees.x = 16.0
		"fonte":
			var bacia := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = larg * 0.52
			bc.bottom_radius = larg * 0.44
			bc.height = alt
			bc.radial_segments = 18
			bacia.mesh = bc
			bacia.material_override = _mat("marmore")
			bacia.position = Vector3(x, alt * 0.5, z)
			add_child(bacia)
			var agua := MeshInstance3D.new()
			var ac := CylinderMesh.new()
			ac.top_radius = larg * 0.44
			ac.bottom_radius = larg * 0.44
			ac.height = 0.1
			ac.radial_segments = 18
			agua.mesh = ac
			agua.material_override = _mat("agua")
			agua.position = Vector3(x, alt + 0.03, z)
			add_child(agua)
			_estatua(x, z, 0.75)
		"altar":
			_caixa(Vector3(larg, alt, prof), Vector3(x, alt * 0.5, z), "marmore")
			_caixa(Vector3(larg + 0.15, 0.14, prof + 0.15), Vector3(x, alt + 0.05, z), "ouro")
		"mureta":
			_caixa(Vector3(larg, alt, prof), Vector3(x, alt * 0.5, z), "marmore")
		_:  # floreira de pedra com arbusto aparado em cone
			_caixa(Vector3(larg, alt * 0.62, prof), Vector3(x, alt * 0.31, z), "pedra_media")
			var arb := MeshInstance3D.new()
			var ac2 := CylinderMesh.new()
			ac2.top_radius = larg * 0.16
			ac2.bottom_radius = larg * 0.42
			ac2.height = alt * 0.85
			ac2.radial_segments = 10
			arb.mesh = ac2
			arb.material_override = _mat("copa")
			arb.position = Vector3(x, alt * 0.62 + alt * 0.4, z)
			add_child(arb)


func _telha_do_lugar(x: float, z: float) -> String:
	# identidade por distrito: mercado/pátio de terracota, alguns quarteirões de telha azul
	return "telha_azul" if int(absf(x) + absf(z)) % 3 == 0 else "telha"


# telhado de duas águas sobre um retângulo (lajes inclinadas + cumeeira)
func _telhado(x: float, z: float, larg: float, prof: float, base_y: float,
		rect: Rect2, kind: String, angulo: float = 30.0) -> void:
	var rad := deg_to_rad(angulo)
	if larg >= prof:  # cumeeira ao longo do X
		var meia := prof * 0.5
		var subida := tan(rad) * meia
		var laje := meia / cos(rad) + 0.45
		for lado in [-1.0, 1.0]:
			var mi := _caixa(Vector3(larg + 0.7, 0.18, laje),
				Vector3(x, base_y + subida * 0.5, z + lado * meia * 0.5), kind, rect)
			mi.rotation_degrees.x = lado * angulo
		_caixa(Vector3(larg + 0.8, 0.2, 0.34), Vector3(x, base_y + subida + 0.05, z), "ouro", rect)
	else:  # cumeeira ao longo do Z
		var meia := larg * 0.5
		var subida := tan(rad) * meia
		var laje := meia / cos(rad) + 0.45
		for lado in [-1.0, 1.0]:
			var mi := _caixa(Vector3(laje, 0.18, prof + 0.7),
				Vector3(x + lado * meia * 0.5, base_y + subida * 0.5, z), kind, rect)
			mi.rotation_degrees.z = -lado * angulo
		_caixa(Vector3(0.34, 0.2, prof + 0.8), Vector3(x, base_y + subida + 0.05, z), "ouro", rect)


func _prop(x: float, z: float, tipo: String) -> void:
	match tipo:
		"arvore":
			# sem árvore-bola: obelisco de mármore com ponta dourada
			_caixa(Vector3(1.1, 0.5, 1.1), Vector3(x, 0.25, z), "pedra_media")
			var ob := MeshInstance3D.new()
			var oc := CylinderMesh.new()
			oc.top_radius = 0.22
			oc.bottom_radius = 0.42
			oc.height = 3.4
			oc.radial_segments = 4
			ob.mesh = oc
			ob.material_override = _mat("marmore")
			ob.position = Vector3(x, 2.2, z)
			ob.rotation_degrees.y = 45.0
			add_child(ob)
			var ponta := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.02
			pc.bottom_radius = 0.34
			pc.height = 0.7
			pc.radial_segments = 4
			ponta.mesh = pc
			ponta.material_override = _mat("ouro")
			ponta.position = Vector3(x, 4.25, z)
			ponta.rotation_degrees.y = 45.0
			add_child(ponta)
		"lanterna":
			if absf(x) > 17.0:
				return
			_caixa(Vector3(0.5, 0.35, 0.5), Vector3(x, 0.17, z), "pedra_media")
			_caixa(Vector3(0.3, 2.2, 0.3), Vector3(x, 1.3, z), "pedra_media")
			var lamp := _caixa(Vector3(0.44, 0.54, 0.44), Vector3(x, 2.55, z), "lampada")
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var chapeu := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.05
			cc.bottom_radius = 0.48
			cc.height = 0.4
			cc.radial_segments = 4
			chapeu.mesh = cc
			chapeu.material_override = _mat("ouro")
			chapeu.position = Vector3(x, 3.0, z)
			chapeu.rotation_degrees.y = 45.0
			add_child(chapeu)
			if absf(z) < 4.0 and absf(x) < 17.0:  # luz de verdade só na praça (custo)
				var luz := OmniLight3D.new()
				luz.light_color = Color(1.0, 0.62, 0.28)
				luz.light_energy = 1.8
				luz.omni_range = 9.0
				luz.position = Vector3(x, 2.7, z)
				add_child(luz)
		"torre":
			# torre da muralha: pedra, ameias, cone íngreme azul com ponta dourada
			var corpo := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 2.0
			cil.bottom_radius = 2.45
			cil.height = 8.2
			cil.radial_segments = 16
			corpo.mesh = cil
			corpo.material_override = _mat("pedra_escura")
			corpo.position = Vector3(x, 4.1, z)
			add_child(corpo)
			var anel := MeshInstance3D.new()
			var ac := CylinderMesh.new()
			ac.top_radius = 2.35
			ac.bottom_radius = 2.15
			ac.height = 0.7
			ac.radial_segments = 16
			anel.mesh = ac
			anel.material_override = _mat("pedra_media")
			anel.position = Vector3(x, 8.4, z)
			add_child(anel)
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.12
			cm.bottom_radius = 2.75
			cm.height = 3.6
			cm.radial_segments = 16
			cone.mesh = cm
			cone.material_override = _mat("telha_azul")
			cone.position = Vector3(x, 10.5, z)
			add_child(cone)
		"portico":
			# pórtico do templo sobre as colunas: entablamento de mármore, frontão
			# triangular, friso dourado e estandartes pendurados
			var rect := Rect2(x - 13.5, z - 1.7, 27.0, 3.4)
			_caixa(Vector3(27.0, 0.55, 3.2), Vector3(x, 4.05, z), "marmore", rect)
			_caixa(Vector3(27.0, 0.22, 3.45), Vector3(x, 3.72, z), "ouro", rect)
			for bx in [-8.0, 8.0]:
				_estandarte(x + bx, 3.65, z + (1.75 if z > 0 else -1.75),
					"estandarte_azul" if bx < 0 else "estandarte_vermelho")
		"telhado_biblio":
			var rect := Rect2(x - 10.0, z - 7.75, 20.0, 15.5)
			_telhado(x, z, 19.6, 15.1, 3.55, rect, "telha_azul", 24.0)
		"circulo_tinta":
			# estrado de mármore em degraus + enso de tinta com fio dourado
			for i in range(3):
				var degrau := MeshInstance3D.new()
				var dc := CylinderMesh.new()
				dc.top_radius = 4.6 - i * 0.7
				dc.bottom_radius = 4.6 - i * 0.7
				dc.height = 0.16
				dc.radial_segments = 28
				degrau.mesh = dc
				degrau.material_override = _mat("marmore" if i < 2 else "pedra_clara")
				degrau.position = Vector3(x, 0.08 + i * 0.15, z)
				add_child(degrau)
			var enso := MeshInstance3D.new()
			var plano := PlaneMesh.new()
			plano.size = Vector2(6.4, 6.4)
			enso.mesh = plano
			var em := StandardMaterial3D.new()
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			em.albedo_texture = _tex_enso()
			em.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			em.render_priority = 1
			enso.material_override = em
			enso.position = Vector3(x, 0.56, z)
			enso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(enso)


func _copa(x: float, y: float, z: float, raio: float) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = raio
	sm.height = raio * 2.0
	sm.radial_segments = 12
	sm.rings = 7
	mi.mesh = sm
	mi.material_override = _mat("copa")
	mi.position = Vector3(x, y, z)
	mi.scale = Vector3(1.15, 0.72, 1.15)
	add_child(mi)


# estandarte pendurado: tecido com emblema do sol nascente (textura gerada)
func _estandarte(x: float, y_topo: float, z: float, kind: String) -> void:
	_caixa(Vector3(1.5, 0.09, 0.09), Vector3(x, y_topo, z), "ouro")
	var pano := _caixa(Vector3(1.3, 2.1, 0.05), Vector3(x, y_topo - 1.1, z), kind)
	pano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# vitrais acesos na face sul (câmera) e norte dos prédios
func _vitrais(x: float, z: float, larg: float, prof: float, alt: float, rect: Rect2) -> void:
	var n := clampi(int(larg / 3.2), 1, 3)
	for lado in [1.0]:
		for i in range(n):
			var vx := x - larg * 0.5 + larg * (float(i) + 0.5) / float(n)
			var v := _caixa(Vector3(0.62, 1.35, 0.08),
				Vector3(vx, alt * 0.58, z + lado * (prof * 0.5 + 0.03)), "vitral", rect)
			v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_caixa(Vector3(0.8, 0.14, 0.12),
				Vector3(vx, alt * 0.58 + 0.75, z + lado * (prof * 0.5 + 0.04)), "pedra_clara", rect)


# ameias da muralha (dentes de pedra no topo)
func _ameias(x: float, z: float, larg: float, prof: float, alt: float) -> void:
	var ao_longo_x := larg >= prof
	var comp := larg if ao_longo_x else prof
	var n := int(comp / 2.2)
	for i in range(n):
		var t := -comp * 0.5 + comp * (float(i) + 0.5) / float(maxi(n, 1))
		if ao_longo_x:
			_caixa(Vector3(1.1, 0.75, prof + 0.25), Vector3(x + t, alt + 0.75, z), "pedra_media")
		else:
			_caixa(Vector3(larg + 0.25, 0.75, 1.1), Vector3(x, alt + 0.75, z + t), "pedra_media")


# estátua do ascendente: manto de mármore, cabeça e auréola dourada
func _estatua(x: float, z: float, escala: float) -> void:
	var manto := MeshInstance3D.new()
	var mc := CylinderMesh.new()
	mc.top_radius = 0.34 * escala
	mc.bottom_radius = 0.72 * escala
	mc.height = 2.1 * escala
	mc.radial_segments = 12
	manto.mesh = mc
	manto.material_override = _mat("marmore")
	manto.position = Vector3(x, 1.05 * escala + 0.6, z)
	add_child(manto)
	var capuz := MeshInstance3D.new()
	var kc := CylinderMesh.new()
	kc.top_radius = 0.08 * escala
	kc.bottom_radius = 0.36 * escala
	kc.height = 0.75 * escala
	kc.radial_segments = 10
	capuz.mesh = kc
	capuz.material_override = _mat("marmore")
	capuz.position = Vector3(x, 2.5 * escala + 0.6, z)
	add_child(capuz)
	var aureola := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.42 * escala
	tor.outer_radius = 0.5 * escala
	aureola.mesh = tor
	aureola.material_override = _mat("ouro")
	aureola.position = Vector3(x, 2.85 * escala + 0.6, z)
	aureola.rotation_degrees.x = 18.0
	add_child(aureola)


# chama sagrada flutuante (esfera emissiva achatada, sem luz pontual)
func _chama(x: float, y: float, z: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.26
	cm.height = 0.85
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = _mat("lampada")
	mi.position = Vector3(x, y, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# textura do mar de nuvens: manchas macias sobrepostas, centro transparente
# (a cidade flutua no meio) e bordas densas douradas pelo sol
func _tex_nuvens() -> ImageTexture:
	if _tex.has("nuvens"):
		return _tex["nuvens"]
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var fx := float(x) / n
			var fy := float(y) / n
			var d := Vector2(fx - 0.5, (fy - 0.5) * 1.35).length()
			var massa := _ruido(fx * 7.0, fy * 7.0, 91) * 0.6 + _ruido(fx * 15.0, fy * 15.0, 97) * 0.4
			var a := clampf((d - 0.16) * 2.6, 0.0, 1.0) * clampf(massa * 1.7 - 0.25, 0.0, 1.0)
			var cor := Color(1.0, 0.93, 0.85).darkened((1.0 - massa) * 0.22)
			img.set_pixel(x, y, Color(cor.r, cor.g, cor.b, a * 0.96))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex["nuvens"] = t
	return t


# enso: pincelada circular de tinta com pressão variável e fio dourado interno
func _tex_enso() -> ImageTexture:
	if _tex.has("enso"):
		return _tex["enso"]
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var d := Vector2(x - n * 0.5, y - n * 0.5)
			var r := d.length() / (n * 0.5)
			var ang := atan2(d.y, d.x)
			var pressao := 0.55 + 0.45 * sin(ang * 1.0 + 0.7)   # pincel aperta e solta
			var largura := 0.16 * pressao
			var tinta := clampf(1.0 - absf(r - 0.78) / largura, 0.0, 1.0)
			if ang > 2.55 and ang < 3.05:
				tinta *= 0.25   # abertura do enso
			var fio := clampf(1.0 - absf(r - 0.6) / 0.025, 0.0, 1.0)
			var cor := Color(0.08, 0.09, 0.2, tinta * 0.92)
			if fio > tinta:
				cor = Color(1.0, 0.78, 0.3, fio * 0.9)
			img.set_pixel(x, y, cor)
	var t := ImageTexture.create_from_image(img)
	_tex["enso"] = t
	return t


func _ambiente() -> void:
	# céu celestial: azul profundo no alto, horizonte dourado de fim de tarde
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color(0.16, 0.3, 0.62)
	ceu.sky_horizon_color = Color(0.98, 0.76, 0.5)
	ceu.sky_curve = 0.09
	ceu.ground_bottom_color = Color(0.35, 0.3, 0.45)
	ceu.ground_horizon_color = Color(0.95, 0.72, 0.48)
	ceu.sun_angle_max = 18.0
	ceu.sun_curve = 0.06
	var sky := Sky.new()
	sky.sky_material = ceu
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.26  # item 1: sombra mais funda, sol manda
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.94
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.12  # item 1: contraste cinematográfico
	env.adjustment_brightness = 0.96
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.92, 0.76, 0.58)
	env.fog_density = 0.0016
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.76, 0.48)  # item 1: sol quente de fim de tarde
	sol.light_energy = 1.12
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 160.0
	sol.rotation_degrees = Vector3(-42, -38, 0)  # item 1: sombra mais longa
	add_child(sol)
	_nuvens_e_poeira()


# Pedraluz flutua sobre um mar de nuvens: anel de nuvens macias ao redor e
# abaixo da cidade, rocha da ilha por baixo e poeira dourada sobre a praça.
func _nuvens_e_poeira() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# rocha invertida da ilha celestial
	var rocha := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 52.0
	cone.bottom_radius = 6.0
	cone.height = 26.0
	cone.radial_segments = 24
	rocha.mesh = cone
	rocha.material_override = _mat("rocha")
	rocha.position = Vector3(0, -13.5, 0)
	rocha.scale = Vector3(1.0, 1.0, 0.72)
	rocha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rocha)
	# mar de nuvens: planos grandes com textura macia pintada (sem bolas)
	for camada in range(2):
		var mi := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		var tam := 260.0 + camada * 90.0
		plano.size = Vector2(tam, tam * 0.72)
		mi.mesh = plano
		var nm := StandardMaterial3D.new()
		nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nm.albedo_texture = _tex_nuvens()
		nm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = nm
		mi.position = Vector3(0, -4.5 - camada * 5.0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# poeira dourada subindo sobre a praça (ascensão)
	var poeira := GPUParticles3D.new()
	poeira.amount = 90
	poeira.lifetime = 7.0
	poeira.preprocess = 7.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 0.5, 12)
	pm.direction = Vector3(0.15, 1, 0)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.color = Color(1.0, 0.82, 0.45, 0.75)
	poeira.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(1.0, 0.85, 0.5, 0.8)
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = qm
	poeira.draw_pass_1 = quad
	poeira.position = Vector3(0, 0.6, 0)
	poeira.visibility_aabb = AABB(Vector3(-30, -2, -20), Vector3(60, 16, 40))
	add_child(poeira)


# ------------------------------------------------------------------ primitivas e materiais
# caixa com textura pixel art gerada; se rect for dado, entra na lista de fade
func _caixa(tam: Vector3, pos: Vector3, kind: String, rect: Variant = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	if rect != null:
		var m := _mat(kind).duplicate() as StandardMaterial3D
		# fade parcial translúcido (35%): estrutura continua legível, sem caixa preta
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = m
		var entrada := {"mat": m, "rect": rect, "alfa": 1.0}
		if m.next_pass != null:
			# O véu da zona acompanha o fade da parede para não sobrar fantasma.
			m.next_pass = m.next_pass.duplicate()
			entrada["zona_mat"] = m.next_pass
		_fade.append(entrada)
	else:
		mi.material_override = _mat(kind)
	mi.position = pos
	add_child(mi)
	return mi


func _esfera(raio: float, pos: Vector3, kind: String) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = raio
	sm.height = raio * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = _mat(kind)
	mi.position = pos
	add_child(mi)


func _mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex_pixel(kind)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true          # textura em coordenadas do mundo: escala igual em tudo
	m.uv1_world_triplanar = true
	var escalas := {"marmore": 0.12, "calcadao": 0.3, "pedra_clara": 0.34,
		"pedra_media": 0.34, "pedra_escura": 0.34, "reboco": 0.42,
		"reboco_biblio": 0.42, "telha": 0.45, "telha_azul": 0.45,
		"madeira": 0.55, "terra": 0.3, "rocha": 0.12, "copa": 0.8}
	var esc: float = float(escalas.get(kind, 0.7))
	m.uv1_scale = Vector3(esc, esc, esc)
	m.roughness = 0.95
	match kind:
		"lampada":
			m.emission_enabled = true
			m.emission = Color(1.0, 0.58, 0.22)
			m.emission_energy_multiplier = 2.2
		"vitral":
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission = Color(1.0, 0.85, 0.6)
			m.emission_energy_multiplier = 1.15
			m.uv1_triplanar = false
			m.uv1_scale = Vector3.ONE
		"agua":
			m.emission_enabled = true
			m.emission = Color(0.3, 0.55, 0.85)
			m.emission_energy_multiplier = 0.5
			m.roughness = 0.25
			m.metallic = 0.35
		"ouro":
			m.metallic = 0.75
			m.roughness = 0.32
		"nuvem":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.94, 0.88, 0.92)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"estandarte_azul", "estandarte_vermelho":
			m.uv1_triplanar = false
			m.uv1_scale = Vector3.ONE
	if kind != "nuvem":
		m.next_pass = _zona_superficie()
	_mats[kind] = m
	return m


# Véu de cor fora da zona segura, só nos materiais do mapa. Números em
# data/balance.json, bloco zona, campo superficie_forca.
func _zona_superficie() -> ShaderMaterial:
	if _mat_zona_superficie == null:
		_mat_zona_superficie = ShaderMaterial.new()
		_mat_zona_superficie.shader = load("res://shaders/zona_superficie.gdshader")
	return _mat_zona_superficie


# ruído de valor determinístico (para desgaste/veios sem repetir grade)
func _hash2(x: int, y: int, semente: int) -> float:
	var h := (x * 374761393 + y * 668265263 + semente * 974634211) & 0x3fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x3fffffff
	return float((h ^ (h >> 16)) & 1023) / 1023.0


func _ruido(x: float, y: float, semente: int) -> float:
	var xi := int(floor(x))
	var yi := int(floor(y))
	var xf := x - xi
	var yf := y - yi
	var u := xf * xf * (3.0 - 2.0 * xf)
	var v := yf * yf * (3.0 - 2.0 * yf)
	return lerpf(lerpf(_hash2(xi, yi, semente), _hash2(xi + 1, yi, semente), u),
		lerpf(_hash2(xi, yi + 1, semente), _hash2(xi + 1, yi + 1, semente), u), v)


func _fbm(x: float, y: float, semente: int) -> float:
	return _ruido(x, y, semente) * 0.55 + _ruido(x * 2.1, y * 2.1, semente + 7) * 0.3 \
		+ _ruido(x * 4.3, y * 4.3, semente + 13) * 0.15


# texturas pixel art geradas por código (64x64): mármore, pedra, enxaimel,
# telha medieval, vitral, estandarte — tema celestial/medieval de Pedraluz
func _tex_pixel(kind: String) -> ImageTexture:
	if _tex.has(kind):
		return _tex[kind]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var sem := absi(hash(kind)) % 10000
	for y in range(n):
		for x in range(n):
			var fx := float(x) / n
			var fy := float(y) / n
			var desgaste := _ruido(fx * 6.0, fy * 6.0, sem)
			var c := Color.MAGENTA
			match kind:
				"marmore":
					# mármore claro com veios dourados/cinzentos serpenteando
					var veio := absf(sin((fx * 3.0 + fy * 7.0 + _ruido(fx * 5.0, fy * 5.0, sem + 3) * 4.0) * PI))
					var base := 0.86 + desgaste * 0.1
					c = Color(base, base * 0.965, base * 0.9)
					if veio < 0.09:
						c = Color(0.72, 0.6, 0.38)
					elif veio < 0.2:
						c = c.darkened(0.13)
					if x % 32 == 0 or y % 32 == 0:
						c = c.darkened(0.16)   # junta larga da laje, discreta
				"calcadao":
					# pedras irregulares de rua, cada uma com tom próprio
					var cel := Vector2(floor(fx * 5.0 + _ruido(fx * 5.0, fy * 5.0, sem) * 0.7),
						floor(fy * 5.0))
					var tom := 0.52 + _hash2(int(cel.x), int(cel.y), sem) * 0.2
					c = Color(tom * 1.06, tom * 0.98, tom * 0.86)
					var borda := minf(fposmod(fx * 5.0, 1.0), fposmod(fy * 5.0, 1.0))
					if borda < 0.09:
						c = c.darkened(0.38)
					c = c.darkened(desgaste * 0.14)
				"pedra_clara", "pedra_media", "pedra_escura", "rocha":
					# cantaria medieval: fiadas desencontradas, junta escura, desgaste
					var tom := 0.72 if kind == "pedra_clara" else (0.55 if kind == "pedra_media" else 0.4)
					if kind == "rocha":
						tom = 0.36
					var fiada := int(fy * 4.0)
					var desloc := 0.5 if fiada % 2 == 1 else 0.0
					var bloco := int(fx * 2.0 + desloc)
					var var_tom := (_hash2(bloco, fiada, sem) - 0.5) * 0.14
					var base := tom + var_tom + desgaste * 0.08
					c = Color(base * 1.04, base * 0.98, base * 0.88)
					if fposmod(fy * 4.0, 1.0) < 0.07 or fposmod(fx * 2.0 + desloc, 1.0) < 0.045:
						c = c.darkened(0.42)
					elif fposmod(fy * 4.0, 1.0) < 0.14:
						c = c.lightened(0.08)
				"reboco", "reboco_biblio":
					# reboco quente com enxaimel de madeira escura
					var base := 0.8 if kind == "reboco" else 0.68
					c = Color(base, base * 0.92, base * 0.78) if kind == "reboco" \
						else Color(base * 0.92, base * 0.96, base * 1.08)
					c = c.darkened(desgaste * 0.12)
					var viga := x % 32 < 3 or y % 32 < 3
					if viga:
						c = Color(0.3, 0.19, 0.11).lightened(desgaste * 0.25)
				"telha", "telha_azul":
					# telha de barro em escama, fileiras sombreadas
					var fileira := int(fy * 8.0)
					var onda := fposmod(fx * 8.0 + (0.5 if fileira % 2 == 1 else 0.0), 1.0)
					var sombra := 0.72 + 0.4 * sin(onda * PI)
					var var_tom := (_hash2(int(fx * 8.0), fileira, sem) - 0.5) * 0.16
					if kind == "telha":
						c = Color(0.52, 0.22, 0.13) * (sombra + var_tom)
					else:
						c = Color(0.16, 0.26, 0.44) * (sombra + var_tom)
					if fposmod(fy * 8.0, 1.0) > 0.86:
						c = c.darkened(0.35)
				"madeira":
					var tabua := int(fx * 4.0)
					var veio_m := _ruido(fx * 3.0, fy * 26.0, sem)
					var v := 0.34 + veio_m * 0.22 + (_hash2(tabua, 0, sem) - 0.5) * 0.08
					c = Color(v * 1.45, v * 0.92, v * 0.55)
					if fposmod(fx * 4.0, 1.0) < 0.05:
						c = c.darkened(0.45)
				"toldo":
					c = Color(0.66, 0.2, 0.18) if int(fx * 6.0) % 2 == 0 else Color(0.9, 0.82, 0.64)
					c = c.darkened(desgaste * 0.16)
					if fy > 0.92:
						c = Color(0.85, 0.64, 0.25)   # franja dourada
				"estante":
					c = Color(0.3, 0.19, 0.1)
					if fposmod(fy * 3.0, 1.0) < 0.8 and fposmod(fx * 12.0, 1.0) > 0.18:
						var lombadas := [Color(0.5, 0.18, 0.16), Color(0.16, 0.3, 0.48),
							Color(0.2, 0.42, 0.28), Color(0.72, 0.54, 0.22), Color(0.42, 0.26, 0.5),
							Color(0.62, 0.4, 0.2)]
						c = lombadas[(int(fx * 12.0) + int(fy * 3.0) * 5) % lombadas.size()]
						if fposmod(fy * 3.0, 1.0) < 0.14:
							c = Color(0.85, 0.68, 0.3)   # filete dourado da lombada
				"terra":
					var v := 0.4 + desgaste * 0.18
					c = Color(v * 1.3, v * 0.98, v * 0.66)
					if _hash2(x, y, sem) > 0.93:
						c = c.lightened(0.3)   # pedrinhas
				"copa":
					# folhas em cachos, verde profundo com flores douradas
					var cacho := _ruido(fx * 9.0, fy * 9.0, sem)
					c = Color(0.1 + cacho * 0.12, 0.3 + cacho * 0.3, 0.13 + cacho * 0.1)
					if _hash2(x / 2, y / 2, sem + 5) > 0.9:
						c = Color(0.95, 0.72, 0.3)
					elif _hash2(x / 2, y / 2, sem + 9) > 0.93:
						c = Color(0.92, 0.6, 0.66)
				"vitral":
					# vitral em arco: chumbo escuro, vidro âmbar/azul/rubi
					var arco := Vector2(fx - 0.5, fy - 0.28).length()
					var setor := int((atan2(fy - 0.45, fx - 0.5) + PI) / (PI / 4.0))
					var vidros := [Color(0.95, 0.62, 0.18), Color(0.2, 0.42, 0.85),
						Color(0.75, 0.2, 0.28), Color(0.98, 0.8, 0.35)]
					c = vidros[(setor + int(arco * 5.0)) % vidros.size()]
					c = c.lightened(desgaste * 0.2)
					if fx < 0.07 or fx > 0.93 or fy > 0.96 or (fy < 0.3 and arco > 0.44) \
							or fposmod(arco * 5.0, 1.0) < 0.12:
						c = Color(0.14, 0.1, 0.09)
					if arco < 0.13:
						c = Color(1.0, 0.88, 0.5)   # sol no centro
				"estandarte_azul", "estandarte_vermelho":
					var fundo := Color(0.13, 0.2, 0.45) if kind == "estandarte_azul" else Color(0.5, 0.13, 0.16)
					c = fundo.darkened(desgaste * 0.18)
					var d := Vector2(fx - 0.5, fy - 0.36).length()
					var raios := absf(sin(atan2(fy - 0.36, fx - 0.5) * 6.0))
					if d < 0.17 or (d < 0.3 and raios > 0.82):
						c = Color(0.95, 0.74, 0.3)   # sol nascente dourado
					if fx < 0.06 or fx > 0.94 or fy < 0.05:
						c = Color(0.85, 0.64, 0.25)
					if fy > 0.86 and absf(fx - 0.5) < (fy - 0.86) * 3.2:
						c = Color(0.85, 0.64, 0.25)   # ponta em V
				"tinta":
					c = Color(0.07, 0.08, 0.16).lightened(desgaste * 0.12)
				"ouro":
					var brilho := 0.82 + desgaste * 0.3
					c = Color(0.98 * brilho, 0.74 * brilho, 0.28 * brilho)
				"ferro":
					var v := 0.16 + desgaste * 0.12
					c = Color(v, v, v * 1.15)
				"agua":
					var onda_a := sin((fx * 6.0 + _ruido(fx * 4.0, fy * 4.0, sem) * 3.0) * PI)
					c = Color(0.16, 0.42, 0.68).lightened(maxf(onda_a, 0.0) * 0.3)
				"lampada":
					var d2 := Vector2(fx - 0.5, fy - 0.5).length()
					c = Color(1.0, 0.66, 0.28).lightened(clampf(0.5 - d2, 0.0, 0.5))
				"nuvem":
					c = Color(1, 1, 1)
				_:
					c = Color(0.7, 0.65, 0.6)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex[kind] = t
	return t
