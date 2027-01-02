extends RefCounted
# PEÇAS 3D DO JARDIM DO MORI: o lírio e a vela que nascem no chão. Malha feita uma vez, cor no vértice, sem textura.
# Medidas em metros, base no zero, de frente para +Z (a câmera do jogo).

const PETALA := Color("f1ead9")
const PETALA_FUNDO := Color("c9b795")
const ESTAME := Color("e8a53c")
const FOLHA := Color("5f7a49")
const FOLHA_ESCURA := Color("36492f")
const CERA := Color("eadcb8")
const CERA_ESCURA := Color("a98f62")
const FOGO := Color("ffc25a")

const VERMELHO := Color("c4161c")          # skin Grand Circus: mesmas cores de ferramentas/grand_circus/linha.py
const CREME := Color("ecd9b8")
const OURO := Color("e0a032")

static var _catavento: ArrayMesh
static var _pedestal: ArrayMesh
static var _lirio: ArrayMesh
static var _vela: ArrayMesh
static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
		_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	for p in [[a, ca], [b, cb], [c, cc]]:
		st.set_color(p[1])
		st.add_vertex(p[0])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
	_tri(st, a, b, c, ca, ca, cb)
	_tri(st, a, c, d, ca, cb, cb)


# folha ou pétala: tira que segue `linha` (pontos) com meia largura `largo` e um vinco no meio
static func _tira(st: SurfaceTool, linha: Array, largo: Array, lado: Vector3, vinco: Vector3, cor0: Color, cor1: Color) -> void:
	for i in range(linha.size() - 1):
		var k0 := float(i) / (linha.size() - 1)
		var k1 := float(i + 1) / (linha.size() - 1)
		var c0 := cor0.lerp(cor1, k0)
		var c1 := cor0.lerp(cor1, k1)
		for s: float in [-1.0, 1.0]:
			var a: Vector3 = linha[i] + lado * float(largo[i]) * s
			var b: Vector3 = linha[i + 1] + lado * float(largo[i + 1]) * s
			_quad(st, linha[i] - vinco * float(largo[i]), a, b, linha[i + 1] - vinco * float(largo[i + 1]), c0, c1)


## Lírio aberto com haste e duas folhas: cerca de 0,75 m de altura.
static func lirio() -> ArrayMesh:
	if _lirio != null:
		return _lirio
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topo := Vector3(0, 0.50, 0.07)
	_tira(st, [Vector3.ZERO, Vector3(0.015, 0.26, -0.01), topo], [0.030, 0.024, 0.020], Vector3.RIGHT, Vector3(0, 0, -0.6), FOLHA_ESCURA, FOLHA)
	for s: float in [-1.0, 1.0]:
		var fora := Vector3(s * 0.9, 0, 0.45).normalized()
		_tira(st, [Vector3.ZERO, fora * 0.15 + Vector3(0, 0.20, 0), fora * 0.32 + Vector3(0, 0.24, 0), fora * 0.44 + Vector3(0, 0.12, 0)],
			[0.03, 0.075, 0.06, 0.004], fora.cross(Vector3.UP), Vector3(0, 0.5, 0), FOLHA_ESCURA, FOLHA)
	# a flor olha para cima e para a câmera
	var eixo := Vector3(0, 0.80, 0.60).normalized()
	var u := Vector3.RIGHT
	var v := eixo.cross(u)
	for k in 6:
		var a := TAU * k / 6.0 + (0.1 if k % 2 else 0.0)
		var d := u * cos(a) + v * sin(a)
		var l := eixo.cross(d)
		var t := 1.0 if k % 2 == 0 else 0.9
		var base := topo + eixo * (0.012 if k % 2 else 0.0)
		_tira(st, [base, base + d * 0.09 * t + eixo * 0.10, base + d * 0.20 * t + eixo * 0.13, base + d * 0.30 * t + eixo * 0.08, base + d * 0.36 * t - eixo * 0.01],
			[0.02, 0.066, 0.078, 0.048, 0.003], l, eixo * 0.35, PETALA_FUNDO, PETALA)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var d := (u * cos(a) + v * sin(a)) * 0.09
		_tira(st, [topo + eixo * 0.03, topo + d * 0.5 + eixo * 0.12, topo + d + eixo * 0.17], [0.008, 0.008, 0.022], eixo.cross(d).normalized(), Vector3.ZERO, ESTAME, ESTAME)
	st.generate_normals()
	_lirio = st.commit()
	_lirio.surface_set_material(0, material())
	return _lirio


## Vela gorda com cera escorrida; a chama é uma gota sem sombra por cima.
static func vela() -> ArrayMesh:
	if _vela != null:
		return _vela
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil := [[0.0, 0.17], [0.03, 0.155], [0.06, 0.11], [0.30, 0.095], [0.40, 0.105], [0.425, 0.085], [0.405, 0.0]]
	var n := 9
	for i in range(perfil.size() - 1):
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var onda0 := 0.02 * sin(a0 * 3.0) if i in [3, 4] else 0.0
			var onda1 := 0.02 * sin(a1 * 3.0) if i in [3, 4] else 0.0
			var p := func(q: int, a: float, o: float) -> Vector3:
				return Vector3(cos(a) * perfil[q][1], perfil[q][0] - (o if q == 4 else 0.0), sin(a) * perfil[q][1])
			_quad(st, p.call(i, a0, onda0), p.call(i, a1, onda1), p.call(i + 1, a1, onda1), p.call(i + 1, a0, onda0),
				CERA_ESCURA.lerp(CERA, i / 4.0), CERA_ESCURA.lerp(CERA, minf(1.0, (i + 1) / 4.0)))
	st.generate_normals()
	st.set_material(material())
	_vela = st.commit()
	# chama em malha própria: material sem luz
	var fg := SurfaceTool.new()
	fg.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gota := [[0.42, 0.0], [0.47, 0.042], [0.52, 0.045], [0.60, 0.022], [0.68, 0.0]]
	for i in range(gota.size() - 1):
		for j in 6:
			var a0 := TAU * j / 6.0
			var a1 := TAU * (j + 1) / 6.0
			var q := func(g: int, a: float) -> Vector3: return Vector3(cos(a) * gota[g][1], gota[g][0], sin(a) * gota[g][1])
			_quad(fg, q.call(i, a0), q.call(i, a1), q.call(i + 1, a1), q.call(i + 1, a0),
				Color.WHITE.lerp(FOGO, i / 3.0), Color.WHITE.lerp(FOGO, minf(1.0, (i + 1) / 3.0)))
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.vertex_color_use_as_albedo = true
	luz.vertex_color_is_srgb = true
	luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	fg.set_material(luz)
	fg.commit(_vela)
	return _vela


## Catavento de papel da skin Grand Circus, da altura do lírio: haste de ouro, seis pás dobradas em vermelho e creme.
static func catavento() -> ArrayMesh:
	if _catavento != null:
		return _catavento
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topo := Vector3(0, 0.50, 0.07)
	_tira(st, [Vector3.ZERO, Vector3(0, 0.26, 0.0), topo], [0.026, 0.022, 0.020], Vector3.RIGHT, Vector3(0, 0, -0.6), OURO.darkened(0.45), OURO)
	var eixo := Vector3(0, 0.80, 0.60).normalized()
	var u := Vector3.RIGHT
	var v := eixo.cross(u)
	for k in 6:
		var a := TAU * k / 6.0
		var d := u * cos(a) + v * sin(a)
		var l := u * cos(a + 0.95) + v * sin(a + 0.95)
		var cor := VERMELHO if k % 2 == 0 else CREME
		var meio := topo + eixo * 0.03
		_tri(st, meio, topo + d * 0.36, topo + l * 0.27 + eixo * 0.02, cor.darkened(0.35), cor, cor)
		_tri(st, meio, topo + l * 0.27 + eixo * 0.02, topo + (d * 0.5 + l * 0.5) * 0.24 + eixo * 0.15, cor.darkened(0.1), cor.lightened(0.15), cor.lightened(0.25))
	for k in 5:                                # miolo de ouro
		var a0 := TAU * k / 5.0
		var a1 := TAU * (k + 1) / 5.0
		_tri(st, topo + eixo * 0.17, topo + eixo * 0.11 + (u * cos(a0) + v * sin(a0)) * 0.055, topo + eixo * 0.11 + (u * cos(a1) + v * sin(a1)) * 0.055, OURO.lightened(0.4), OURO, OURO)
	st.generate_normals()
	_catavento = st.commit()
	_catavento.surface_set_material(0, material())
	return _catavento


## Pedestal de picadeiro da skin Grand Circus, no lugar da vela: tambor listrado com aros de ouro e uma lâmpada acesa.
static func pedestal() -> ArrayMesh:
	if _pedestal != null:
		return _pedestal
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	# [altura, raio, cor do trecho que sai daqui]: null = listrado
	var perfil := [[0.0, 0.21, OURO], [0.045, 0.21, null], [0.25, 0.155, OURO], [0.25, 0.18, OURO], [0.29, 0.18, VERMELHO], [0.29, 0.06, OURO], [0.38, 0.045, OURO], [0.41, 0.07, OURO], [0.43, 0.0, OURO]]
	for i in range(perfil.size() - 1):
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var p := func(q: int, a: float) -> Vector3: return Vector3(cos(a) * perfil[q][1], perfil[q][0], sin(a) * perfil[q][1])
			var cor: Color = perfil[i][2] if perfil[i][2] != null else (VERMELHO if j % 2 == 0 else CREME)
			_quad(st, p.call(i, a0), p.call(i, a1), p.call(i + 1, a1), p.call(i + 1, a0), cor.darkened(0.15), cor)
	st.generate_normals()
	st.set_material(material())
	_pedestal = st.commit()
	var fg := SurfaceTool.new()                # lâmpada: material sem luz
	fg.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bola := [[0.42, 0.0], [0.45, 0.055], [0.51, 0.075], [0.57, 0.055], [0.60, 0.0]]
	for i in range(bola.size() - 1):
		for j in 7:
			var a0 := TAU * j / 7.0
			var a1 := TAU * (j + 1) / 7.0
			var q := func(g: int, a: float) -> Vector3: return Vector3(cos(a) * bola[g][1], bola[g][0], sin(a) * bola[g][1])
			_quad(fg, q.call(i, a0), q.call(i, a1), q.call(i + 1, a1), q.call(i + 1, a0), FOGO.lerp(Color.WHITE, i / 3.0), FOGO.lerp(Color.WHITE, minf(1.0, (i + 1) / 3.0)))
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.vertex_color_use_as_albedo = true
	luz.vertex_color_is_srgb = true
	luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	fg.set_material(luz)
	fg.commit(_pedestal)
	return _pedestal
