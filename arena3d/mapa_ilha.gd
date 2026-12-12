extends "res://arena3d/mapa_base.gd"
# MAPA 3D — Ilha-Templo v2 (66 x 54 m), desenhada pelas regras do doc "Mapas estilo BAPBAP"
# (câmera alta e larga, salas de 8 a 14 m, passagens de 3 a 5 m, nenhuma linha reta que
# cruze o mapa, cobertura a no máximo 5 m de qualquer ponto, borda caindo no vazio).
#
#   centro ....... Santuário: círculo de 16 m, Fonte Rúnica (bloqueia a visão) e 4 tocos
#   NO ........... Bosque: campo de cobertura (troncos, pedras, 3 moitas)
#   NE ........... Geleira: platô aberto com cristais baixos
#   SO ........... Ruínas: labirinto de paredes de arenito
#   SE ........... Forja: vila de forjas pequenas, braseiros, fendas de lava (só pintura)
#   N / S ........ Pátio do Mirante / Cais das Comportas (entre os canais)
#   2 canais ..... curvos, de norte a sul, cruzados por 6 pontes desencontradas
#
# Para mudar o mapa, edite as tabelas abaixo (metros; x = leste, z = sul, câmera ao sul).
# Sólido = [x, z, largura, profundidade, altura, tipo] (altura >= 2,2 bloqueia a visão).
# Os canais são gerados a partir de CANAIS (pontos do traçado) e PONTES.
# Ainda não feito (precisa de regra na simulação): a água dos canais subir e descer,
# a lava dar dano, o Mirante revelar e a alavanca do Cais. Hoje são cenário.

const ILHA_LARG := 66.0
const ILHA_PROF := 54.0
const CANAL_LARG := 5.0      # largura da água (m)
const CANAL_PASSO := 2.5     # comprimento de cada trecho de canal (m)
const PONTE_COMP := 4.2      # comprimento da ponte ao longo do canal (m)

# traçado de cada canal: pontos [x, z] de norte a sul (a água cai da ilha nas duas pontas)
const CANAIS := [
	[[-9.4, -27.5], [-12.7, -18.7], [-14.1, -11.7], [-13.8, -3.1], [-13.0, 0.0], [-9.2, 12.1], [-7.7, 18.9], [-9.4, 27.5]],
	[[9.4, -27.5], [13.3, -16.7], [15.5, -7.8], [13.3, 0.0], [11.8, 4.7], [7.8, 20.6], [8.3, 27.5]],
]
# pontes [canal, z]: as do oeste e do leste ficam em alturas diferentes (sem corredor reto)
const PONTES := [[0, -18.7], [0, -3.1], [0, 18.9], [1, -16.7], [1, 4.7], [1, 20.6]]

const ILHA_SOLIDOS := [
	# vazio: cantos e reentrâncias onde a ilha acaba (bloqueia o corpo; nada é desenhado)
	[-30.5, -24.5, 5.0, 5.0, 0.4, "vazio"],
	[30.5, -24.5, 5.0, 5.0, 0.4, "vazio"],
	[-30.5, 24.5, 5.0, 5.0, 0.4, "vazio"],
	[30.5, 24.5, 5.0, 5.0, 0.4, "vazio"],
	[20.0, -26.0, 7.0, 2.0, 0.4, "vazio"],
	[-20.0, 26.0, 7.0, 2.0, 0.4, "vazio"],
	[-32.0, -13.5, 2.0, 6.0, 0.4, "vazio"],
	[32.0, 13.5, 2.0, 6.0, 0.4, "vazio"],
	# Santuário (centro): Fonte Rúnica alta + 4 tocos girados + pedras soltas na borda
	[0.0, 0.0, 2.4, 2.4, 2.6, "fonte_runica"],
	[-4.3, -4.3, 1.0, 1.0, 1.0, "toco"],
	[4.3, -4.3, 1.0, 1.0, 1.0, "toco"],
	[-4.3, 4.3, 1.0, 1.0, 1.0, "toco"],
	[4.3, 4.3, 1.0, 1.0, 1.0, "toco"],
	[7.5, -2.8, 1.4, 1.4, 0.8, "pedra"],
	[-2.8, -7.6, 1.4, 1.4, 0.8, "pedra"],
	[-7.6, 3.0, 1.4, 1.4, 0.8, "pedra"],
	[3.4, 7.5, 1.4, 1.4, 0.8, "pedra"],
	# meio entre canais: cobertura no caminho do Mirante e do Cais
	[-4.5, -12.5, 2.2, 1.2, 1.0, "mureta"],
	[5.5, -11.0, 1.4, 1.4, 0.9, "pedra"],
	[-5.0, 11.5, 1.4, 1.4, 0.9, "pedra"],
	[4.5, 12.5, 2.2, 1.2, 1.0, "mureta"],
	# Pátio do Mirante (norte): torre que bloqueia a visão + muretas
	[0.0, -22.0, 2.4, 2.4, 3.4, "mirante"],
	[-5.0, -18.5, 3.5, 1.0, 1.0, "mureta"],
	[5.0, -18.5, 3.5, 1.0, 1.0, "mureta"],
	# Cais das Comportas (sul): comporta + muretas
	[0.0, 23.0, 4.0, 1.2, 1.2, "comporta"],
	[-5.0, 18.0, 1.0, 3.5, 1.0, "mureta"],
	[5.0, 18.0, 1.0, 3.5, 1.0, "mureta"],
	# Bosque (NO): campo de cobertura — troncos altos (visão) e pedras baixas
	[-26.5, -20.0, 1.2, 1.2, 3.2, "tronco"],
	[-20.0, -19.5, 1.2, 1.2, 3.2, "tronco"],
	[-25.0, -12.0, 1.2, 1.2, 3.2, "tronco"],
	[-18.5, -8.5, 1.2, 1.2, 3.2, "tronco"],
	[-29.5, -6.0, 1.2, 1.2, 3.2, "tronco"],
	[-23.0, -16.0, 1.8, 1.2, 0.9, "pedra"],
	[-29.0, -15.5, 1.4, 1.4, 0.9, "pedra"],
	[-21.5, -5.0, 1.8, 1.2, 0.9, "pedra"],
	[-17.5, -14.0, 1.4, 1.4, 0.9, "pedra"],
	# Geleira (NE): platô aberto, cristais baixos e um bloco alto
	[20.5, -21.0, 1.3, 1.3, 1.1, "cristal"],
	[25.5, -18.0, 1.3, 1.3, 1.1, "cristal"],
	[22.0, -13.0, 1.3, 1.3, 1.1, "cristal"],
	[28.5, -11.5, 1.3, 1.3, 1.1, "cristal"],
	[20.0, -6.5, 1.3, 1.3, 1.1, "cristal"],
	[26.0, -6.0, 1.3, 1.3, 1.1, "cristal"],
	[27.5, -21.5, 2.2, 2.0, 2.8, "cristal_alto"],
	# Ruínas (SO): labirinto — duas salas de paredes de arenito com portas desencontradas
	[-28.5, 6.0, 3.0, 1.0, 2.6, "ruina"],
	[-22.5, 6.0, 3.0, 1.0, 2.6, "ruina"],
	[-21.0, 8.5, 1.0, 4.0, 2.6, "ruina"],
	[-27.5, 14.0, 5.0, 1.0, 2.6, "ruina"],
	[-30.5, 10.0, 1.0, 5.0, 2.6, "ruina"],
	[-21.5, 17.5, 7.0, 1.0, 2.6, "ruina"],
	[-27.5, 20.0, 1.0, 4.0, 2.6, "ruina"],
	[-18.5, 22.0, 1.0, 4.0, 2.6, "ruina"],
	[-25.5, 10.5, 1.6, 1.0, 1.0, "mureta"],
	[-23.0, 22.5, 1.6, 1.0, 1.0, "mureta"],
	[-17.0, 8.0, 1.0, 1.0, 1.0, "barril"],
	[-24.0, 24.5, 1.0, 1.0, 1.0, "barril"],
	# Forja (SE): forjas pequenas (visão), braseiros e barris baixos
	[21.5, 9.5, 5.0, 4.0, 3.2, "forja"],
	[28.0, 15.5, 4.0, 5.0, 3.2, "forja"],
	[20.5, 21.5, 5.0, 4.0, 3.2, "forja"],
	[25.5, 9.0, 1.0, 1.0, 1.0, "braseiro"],
	[24.0, 18.0, 1.0, 1.0, 1.0, "braseiro"],
	[28.5, 21.5, 1.0, 1.0, 1.0, "braseiro"],
	[17.5, 15.0, 1.0, 1.0, 1.0, "barril"],
	# rotas de fora (oeste e leste): cobertura perto dos spawns de time
	[-25.0, 1.5, 2.2, 1.2, 1.0, "mureta"],
	[24.5, -1.5, 2.2, 1.2, 1.0, "mureta"],
	[-19.0, -1.5, 1.4, 1.4, 0.9, "pedra"],
	[19.0, 2.0, 1.4, 1.4, 0.9, "pedra"],
]
const ILHA_MOITAS := [
	[-24.0, -22.5, 3.6, 2.6],
	[-20.0, -13.0, 3.4, 2.6],
	[-27.0, -9.5, 3.6, 2.6],
	[-12.5, 9.0, 3.0, 2.4],
	[12.0, -9.5, 3.0, 2.4],
	[29.0, 4.0, 3.0, 2.4],
	[-29.0, -1.5, 3.0, 2.4],
]
const ILHA_PROPS := [
	[0, 0, "circulo_tinta"],
	[-5.0, -21.0, "lanterna"],
	[5.0, -21.0, "lanterna"],
	[-3.0, 21.0, "lanterna"],
	[3.0, 21.0, "lanterna"],
]
const ILHA_LOOT := [
	[0.0, 5.8],
	[-21.5, -17.8],
	[24.0, -10.0],
	[-24.0, 8.3],
	[24.5, 13.0],
	[0.0, -16.5],
	[0.0, 16.5],
]
# 1x1/3x3 usam os 2 primeiros (time oeste e leste); o FFA usa todos (pares vizinhos p/ duplas)
const ILHA_SPAWNS := [
	[-28.5, 3.5],
	[28.5, -3.5],
	[-23.5, -24.0],
	[23.5, -22.5],
	[-14.0, 24.0],
	[24.5, 24.0],
	[0.0, -14.5],
	[0.0, 14.5],
	[-19.5, 2.5],
	[19.5, -3.5],
	[4.5, -25.0],
	[-4.0, 25.5],
]

var pontes_m: Array = []     # [x, z] de cada ponte (metros), calculado dos canais
var trechos_canal: Array = []  # Rect2 (metros) de cada trecho de água


func _init() -> void:
	larg = ILHA_LARG
	prof = ILHA_PROF
	props = ILHA_PROPS
	pontos_loot = ILHA_LOOT
	pontos_spawn = ILHA_SPAWNS
	moitas = ILHA_MOITAS
	solidos = ILHA_SOLIDOS.duplicate()
	_gerar_canais()


# x do canal na altura z (interpola o traçado)
func _x_canal(pts: Array, z: float) -> float:
	for i in range(pts.size() - 1):
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		if z >= float(a[1]) and z <= float(b[1]):
			var t := (z - float(a[1])) / maxf(0.001, float(b[1]) - float(a[1]))
			return lerpf(float(a[0]), float(b[0]), t)
	return float(pts[pts.size() - 1][0]) if z > 0.0 else float(pts[0][0])


func _gerar_canais() -> void:
	for p in PONTES:
		pontes_m.append([_x_canal(CANAIS[int(p[0])], float(p[1])), float(p[1]), int(p[0])])
	for ci in range(CANAIS.size()):
		var pts: Array = CANAIS[ci]
		var z := -ILHA_PROF * 0.5
		while z < ILHA_PROF * 0.5:
			var zc := z + CANAL_PASSO * 0.5
			var na_ponte := false
			for p in pontes_m:
				if int(p[2]) == ci and absf(zc - float(p[1])) < PONTE_COMP * 0.5:
					na_ponte = true
			if not na_ponte:
				var xc := _x_canal(pts, zc)
				# água: bloqueia o corpo (baixa: não bloqueia a visão)
				solidos.append([xc, zc, CANAL_LARG, CANAL_PASSO + 0.05, 0.5, "canal"])
				trechos_canal.append(Rect2(xc - CANAL_LARG * 0.5, z, CANAL_LARG, CANAL_PASSO + 0.05))
			z += CANAL_PASSO


# ponto (metros) fora da ilha? (vazio e fora do retângulo)
func _no_vazio(x: float, z: float) -> bool:
	if absf(x) > ILHA_LARG * 0.5 or absf(z) > ILHA_PROF * 0.5:
		return true
	for s in ILHA_SOLIDOS:
		if str(s[5]) == "vazio":
			var r := Rect2(float(s[0]) - float(s[2]) * 0.5, float(s[1]) - float(s[3]) * 0.5, float(s[2]), float(s[3]))
			if r.has_point(Vector2(x, z)):
				return true
	return false


func _na_agua(x: float, z: float) -> bool:
	for r in trechos_canal:
		if (r as Rect2).has_point(Vector2(x, z)):
			return true
	return false


# bioma de cada ponto: 0 meio (templo), 1 bosque, 2 geleira, 3 ruínas, 4 forja
func _bioma(x: float, z: float) -> int:
	if absf(x) < 15.0:
		return 0
	if z < 0.0:
		return 1 if x < 0.0 else 2
	return 3 if x < 0.0 else 4


# ------------------------------------------------------------------ construção
func construir() -> void:
	_ambiente()   # chama _nuvens_e_poeira (trocada abaixo pelo vazio da ilha)
	_chao_unificado()
	_agua_e_pontes()
	for s in solidos:
		if str(s[5]) != "canal":
			_solido(s)
	for p in props:
		_prop(float(p[0]), float(p[1]), str(p[2]))
	for m in moitas:
		_moita(float(m[0]), float(m[1]), float(m[2]), float(m[3]))


# chão pintado por bioma, escuro e pouco saturado (o que é jogo fica saturado).
# Fora da ilha e nos canais o chão é transparente (aparece a água ou o vazio).
func _chao_unificado() -> void:
	var w := 528
	var h := 432
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cores := [Color(0.5, 0.46, 0.4), Color(0.26, 0.33, 0.22), Color(0.4, 0.47, 0.57),
		Color(0.56, 0.42, 0.28), Color(0.24, 0.21, 0.21)]
	for py in range(h):
		for px in range(w):
			var mx := (float(px) / w - 0.5) * ILHA_LARG
			var mz := (float(py) / h - 0.5) * ILHA_PROF
			# borda irregular: o vazio "morde" a ilha com ruído
			var bx := mx + (_ruido(mx * 0.5, mz * 0.5, 5) - 0.5) * 1.4
			var bz := mz + (_ruido(mx * 0.5, mz * 0.5, 9) - 0.5) * 1.4
			if _no_vazio(bx, bz) or _na_agua(mx, mz):
				img.set_pixel(px, py, Color(0, 0, 0, 0))
				continue
			var n := _ruido(mx * 0.4, mz * 0.4, 31)
			var n2 := _ruido(mx * 1.7, mz * 1.7, 47)
			# mistura suave entre biomas (sem fronteira reta)
			var b := _bioma(mx + (n - 0.5) * 4.0, mz + (n2 - 0.5) * 4.0)
			var cor: Color = cores[b]
			cor = cor.darkened(n * 0.12 + n2 * 0.06)
			if b == 4 and absf(sin(mx * 0.9 + mz * 0.35 + n * 6.0)) < 0.05 and n2 > 0.45:
				cor = Color(0.95, 0.42, 0.12)   # fenda de lava
			if b == 0:
				# lajes do templo
				if absf(fmod(absf(mx) + 0.15, 2.4)) < 0.08 or absf(fmod(absf(mz) + 0.15, 2.4)) < 0.08:
					cor = cor.darkened(0.12)
			# Santuário: mármore claro com anel dourado
			var d := Vector2(mx, mz).length()
			if d < 8.0:
				cor = Color(0.7, 0.65, 0.56).darkened(n2 * 0.08)
			if absf(d - 8.0) < 0.25 or absf(d - 5.8) < 0.12:
				cor = Color(0.86, 0.66, 0.28)
			img.set_pixel(px, py, cor)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.92
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(ILHA_LARG, ILHA_PROF)
	mi.mesh = plano
	mi.material_override = mat
	mi.position = Vector3(0, 0.02, 0)
	add_child(mi)


# água dos canais (mais baixa que o chão), beiradas de pedra e as pontes
# vazio em volta da ilha (substitui a rocha e as nuvens da Pedraluz): um poço
# escuro bem abaixo do chão, para a borda ler como "queda" (regra R15), com um
# véu de nuvem bem fraco lá embaixo. Onde mudar: a cor está em _mat("abismo").
func _nuvens_e_poeira() -> void:
	_caixa(Vector3(400.0, 0.2, 400.0), Vector3(0.0, -12.0, 0.0), "abismo")
	# saia de rocha logo abaixo da borda da ilha (dá espessura ao penhasco)
	_caixa(Vector3(larg - 1.0, 2.5, prof - 1.0), Vector3(0.0, -2.0, 0.0), "basalto")
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(300.0, 220.0)
	mi.mesh = plano
	var nm := StandardMaterial3D.new()
	nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nm.albedo_texture = _tex_nuvens()
	nm.albedo_color = Color(0.55, 0.5, 0.75, 0.35)
	nm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = nm
	mi.position = Vector3(0.0, -7.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _agua_e_pontes() -> void:
	for r in trechos_canal:
		var c: Vector2 = (r as Rect2).get_center()
		_caixa(Vector3(r.size.x, 0.12, r.size.y), Vector3(c.x, -0.55, c.y), "agua")
		_caixa(Vector3(r.size.x + 0.6, 0.9, r.size.y), Vector3(c.x, -1.05, c.y), "pedra_escura")
	for p in pontes_m:
		var x := float(p[0])
		var z := float(p[1])
		_caixa(Vector3(CANAL_LARG + 1.6, 0.3, PONTE_COMP), Vector3(x, -0.1, z), "madeira")
		_caixa(Vector3(0.3, 0.5, PONTE_COMP), Vector3(x - CANAL_LARG * 0.5 - 0.65, 0.2, z), "pedra_media")
		_caixa(Vector3(0.3, 0.5, PONTE_COMP), Vector3(x + CANAL_LARG * 0.5 + 0.65, 0.2, z), "pedra_media")


func _moita(x: float, z: float, l: float, p: float) -> void:
	# bolha verde-limão saturada: a única coisa do cenário tão viva quanto um herói
	var mat := _mat("moita")
	for k in range(5):
		var ang := k * 1.3
		var off := Vector3(cos(ang) * l * 0.25, 0.0, sin(ang) * p * 0.22)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = minf(l, p) * 0.42
		sm.height = minf(l, p) * 0.55
		sm.radial_segments = 10
		sm.rings = 5
		mi.mesh = sm
		mi.material_override = mat
		mi.position = Vector3(x, 0.45, z) + off
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _solido(s: Array) -> void:
	var x := float(s[0])
	var z := float(s[1])
	var lg := float(s[2])
	var pf := float(s[3])
	var alt := float(s[4])
	var tipo := str(s[5])
	var rect := Rect2(x - lg * 0.5, z - pf * 0.5, lg, pf)
	match tipo:
		"vazio":
			return
		"fonte_runica":
			altos.append(rect)
			_caixa(Vector3(lg + 1.2, 0.5, pf + 1.2), Vector3(x, 0.25, z), "pedra_media")
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "marmore", rect)
			_caixa(Vector3(lg * 0.5, 0.5, pf * 0.5), Vector3(x, alt + 0.25, z), "runa")
		"mirante":
			altos.append(rect)
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "pedra_media", rect)
			_caixa(Vector3(lg + 0.5, 0.3, pf + 0.5), Vector3(x, alt + 0.15, z), "ouro", rect)
			_chama(x, alt + 0.6, z)
		"tronco":
			altos.append(rect)
			var tr := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = lg * 0.32
			cil.bottom_radius = lg * 0.45
			cil.height = alt
			cil.radial_segments = 8
			tr.mesh = cil
			tr.material_override = _mat("madeira")
			tr.position = Vector3(x, alt * 0.5, z)
			add_child(tr)
			_copa(x, alt + 0.3, z, 1.7)
		"cristal", "cristal_alto":
			if alt >= ALTURA_VISAO:
				altos.append(rect)
			var cr := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.05
			cc.bottom_radius = minf(lg, pf) * 0.55
			cc.height = alt
			cc.radial_segments = 5
			cr.mesh = cc
			cr.material_override = _mat("cristal")
			cr.position = Vector3(x, alt * 0.5, z)
			cr.rotation_degrees.y = x * 17.0
			add_child(cr)
		"ruina":
			altos.append(rect)
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "arenito", rect)
			_caixa(Vector3(lg + 0.2, 0.2, pf + 0.2), Vector3(x, alt + 0.1, z), "arenito_topo", rect)
		"forja":
			altos.append(rect)
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "basalto", rect)
			_telhado(x, z, lg, pf, alt, rect, "telha", 30.0)
			_chama(x + lg * 0.3, 0.6, z + pf * 0.5 + 0.2)
		"braseiro":
			_caixa(Vector3(lg, alt * 0.7, pf), Vector3(x, alt * 0.35, z), "basalto")
			_chama(x, alt * 0.7 + 0.2, z)
		"barril":
			var br := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = lg * 0.45
			bc.bottom_radius = lg * 0.45
			bc.height = alt
			bc.radial_segments = 10
			br.mesh = bc
			br.material_override = _mat("barril")
			br.position = Vector3(x, alt * 0.5, z)
			add_child(br)
		"toco", "pedra":
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "pedra_media")
		"comporta":
			_caixa(Vector3(lg, alt, pf), Vector3(x, alt * 0.5, z), "madeira")
			_caixa(Vector3(0.4, alt + 0.8, 0.4), Vector3(x - lg * 0.5, (alt + 0.8) * 0.5, z), "ouro")
			_caixa(Vector3(0.4, alt + 0.8, 0.4), Vector3(x + lg * 0.5, (alt + 0.8) * 0.5, z), "ouro")
		_:
			super._solido(s)


func _mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	match kind:
		"abismo":
			var a := StandardMaterial3D.new()
			a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			a.albedo_color = Color(0.07, 0.06, 0.13)   # roxo quase preto
			_mats[kind] = a
			return a
		"moita", "cristal", "runa", "barril", "arenito", "arenito_topo", "basalto":
			var m := StandardMaterial3D.new()
			m.roughness = 0.9
			match kind:
				"moita":
					m.albedo_color = Color(0.55, 0.85, 0.18)   # verde-limão: informação de jogo
				"cristal":
					m.albedo_color = Color(0.62, 0.86, 1.0)
					m.emission_enabled = true
					m.emission = Color(0.35, 0.65, 1.0)
					m.emission_energy_multiplier = 0.45
					m.roughness = 0.3
				"runa":
					m.albedo_color = Color(0.4, 0.95, 1.0)
					m.emission_enabled = true
					m.emission = Color(0.3, 0.85, 1.0)
					m.emission_energy_multiplier = 1.6
				"barril":
					m.albedo_color = Color(0.85, 0.22, 0.16)   # interativo: cor própria e forte
				"arenito":
					m.albedo_color = Color(0.36, 0.27, 0.2)    # parede escura sobre areia clara
				"arenito_topo":
					m.albedo_color = Color(0.75, 0.62, 0.45)   # topo bem mais claro que o chão
				"basalto":
					m.albedo_color = Color(0.17, 0.15, 0.16)
			_mats[kind] = m
			return m
	return super._mat(kind)
