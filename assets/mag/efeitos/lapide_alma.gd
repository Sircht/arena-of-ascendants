extends RefCounted
# Lápide de gelo espectral da skin Coveiro Espectral do Boreas: a mesma peça serve para a muralha
# (muralha_lapides.gd) e para a borda da ult (cova_das_almas.gd). 1 de altura, 1 de largura, de pé, face em +Z e -Z.

# --- mude aqui ---
const CORES := [Color("0c5f5c"), Color("2fc4ac"), Color("c4fff0")]   # miolo, corpo, aresta
const CONTORNO := Color("052c2c")
const PERFIL := [Vector2(-0.5, -0.06), Vector2(-0.5, 0.74), Vector2(-0.34, 0.91), Vector2(0.0, 1.0),
	Vector2(0.34, 0.91), Vector2(0.5, 0.74), Vector2(0.5, -0.06)]
const LASCAS := [[-0.5, 0.16, 0.34, -0.3], [0.52, 0.12, 0.42, 0.28], [-0.18, 0.24, 0.26, -0.1], [0.24, 0.24, 0.3, 0.14],
	[-0.4, -0.18, 0.3, -0.24], [0.3, -0.2, 0.36, 0.2]]   # x, z, altura, inclinação


static func malha(gelo: Material, contorno_m: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := PERFIL.size()
	var centro := Vector2(0.0, 0.42)
	for lado: float in [1.0, -1.0]:
		var frente := Vector3(0, 0, lado)
		for i in range(n):
			var a: Vector2 = PERFIL[i]
			var b: Vector2 = PERFIL[(i + 1) % n]
			var ai := centro + (a - centro) * 0.80
			var bi := centro + (b - centro) * 0.80
			var fora := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5 - centro.y, 0)
			var luz := 0.75 if a.y + b.y > 1.4 else 0.35   # chanfro de cima pega mais luz
			# espessura, chanfro e miolo
			_quad(st, _p(a, 0.0), _p(b, 0.0), _p(b, 0.10 * lado), _p(a, 0.10 * lado), fora, _cor(a, 0.2), _cor(b, 0.2))
			_quad(st, _p(a, 0.10 * lado), _p(b, 0.10 * lado), _p(bi, 0.15 * lado), _p(ai, 0.15 * lado), frente, _cor(a, luz), _cor(b, luz))
			_tri(st, _p(ai, 0.15 * lado), _p(bi, 0.15 * lado), _p(centro, 0.13 * lado), frente, _miolo(ai), _miolo(bi), _miolo(centro))
		# cruz de pontas finas, acesa
		var z := 0.165 * lado
		for braco in [[Vector2(0, 0.80), Vector2(0.055, 0.60), Vector2(0, 0.22), Vector2(-0.055, 0.60)],
				[Vector2(0.23, 0.60), Vector2(0, 0.655), Vector2(-0.23, 0.60), Vector2(0, 0.545)]]:
			_quad(st, _p(braco[0], z), _p(braco[1], z), _p(braco[2], z), _p(braco[3], z), frente, CORES[2], CORES[2])
	for l in LASCAS:   # gelo que brota no pé
		var base := Vector3(l[0], -0.06, l[1])
		var ponta := base + Vector3(l[3], l[2] + 0.06, l[1] * 0.6)
		for i in range(4):
			var a0 := TAU * i / 4.0
			var a1 := TAU * (i + 1) / 4.0
			var p0 := base + Vector3(cos(a0), 0, sin(a0)) * 0.10
			var p1 := base + Vector3(cos(a1), 0, sin(a1)) * 0.10
			var c: Color = (CORES[1] as Color).lerp(CORES[2], [0.1, 0.5, 0.25, 0.7][i])
			_tri(st, p0, p1, ponta, (p0 + p1) * 0.5 - base, c, c, CORES[2])
	if contorno_m > 0.0:
		var borda := StandardMaterial3D.new()
		borda.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		borda.cull_mode = BaseMaterial3D.CULL_FRONT
		borda.albedo_color = CONTORNO
		borda.grow = true
		borda.grow_amount = contorno_m
		gelo.next_pass = borda
	var m := st.commit()
	m.surface_set_material(0, gelo)
	return m


static func _p(v: Vector2, z: float) -> Vector3:
	return Vector3(v.x, v.y, z)


# mais aceso no pé, de onde a alma sobe
static func _cor(v: Vector2, luz: float) -> Color:
	return (CORES[1] as Color).lerp(CORES[2], clampf(luz + (0.25 - v.y) * 0.6, 0.0, 1.0))


static func _miolo(v: Vector2) -> Color:
	return (CORES[0] as Color).lerp(CORES[1], clampf(0.75 - v.y, 0.0, 1.0))


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, fora: Vector3, ca: Color, cb: Color) -> void:
	_tri(st, a, b, c, fora, ca, cb, cb)
	_tri(st, a, c, d, fora, ca, cb, ca)


# põe os três cantos na ordem em que o Godot vê a face de `fora`
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, fora: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var pontos := [[a, ca], [b, cb], [c, cc]]
	if (b - a).cross(c - a).dot(fora) > 0.0:
		pontos = [[a, ca], [c, cc], [b, cb]]
	for v in pontos:
		st.set_normal(((v[0] as Vector3) - Vector3(0, 0.42, 0)).normalized())   # normal do centro para fora: o contorno cresce sem abrir fresta
		st.set_color(v[1])
		st.add_vertex(v[0])
