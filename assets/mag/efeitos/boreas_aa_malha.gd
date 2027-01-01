extends RefCounted
# Malha original da prévia, partilhada por todas as instâncias do AA.
static var _cache: ArrayMesh

static func malha() -> ArrayMesh:
	if _cache == null:
		_cache = malha_alma()
	return _cache

static func malha_alma() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [pontos], [raios], achatamento em Z
	_tubo(st, [Vector3(0.10, 0, 0.02), Vector3(-0.05, 0.16, 0), Vector3(0.02, 0.32, 0), Vector3(0, 0.44, 0), Vector3(0, 0.56, 0.01), Vector3(0, 0.63, 0.01), Vector3(0, 0.67, 0.015)],
		[0.020, 0.075, 0.085, 0.078, 0.122, 0.095, 0.038], 0.66)
	_tubo(st, [Vector3(0, 0.655, 0.015), Vector3(0, 0.69, 0.03), Vector3(0, 0.735, 0.03), Vector3(0, 0.78, 0.015), Vector3(0, 0.80, 0.0)], [0.030, 0.052, 0.066, 0.056, 0.015], 1.05)
	for braco in [[Vector3(0.07, 0.61, 0), Vector3(0.155, 0.66, 0.03), Vector3(0.17, 0.80, 0.06), Vector3(0.175, 0.88, 0.07)],
			[Vector3(-0.07, 0.61, 0), Vector3(-0.16, 0.55, 0.05), Vector3(-0.24, 0.63, 0.12), Vector3(-0.275, 0.69, 0.15)]]:
		_tubo(st, braco, [0.044, 0.036, 0.028, 0.034], 0.9)
		var mao: Vector3 = braco[3]
		var rumo: Vector3 = (mao - (braco[2] as Vector3)).normalized()
		for d: float in [-0.5, 0.0, 0.5]:   # dedos abertos
			_tubo(st, [mao, mao + rumo.rotated(Vector3.BACK, d) * 0.055, mao + rumo.rotated(Vector3.BACK, d * 1.2) * 0.11], [0.016, 0.014, 0.003], 1.0, 3)
	st.generate_normals()
	return st.commit()


static func _tubo(st: SurfaceTool, c: Array, r: Array, achata: float, lados := 6) -> void:
	st.set_smooth_group(0)
	for i in range(c.size() - 1):
		var d: Vector3 = ((c[i + 1] as Vector3) - (c[i] as Vector3)).normalized()
		var x := Vector3(0, 0, 1).cross(d).normalized()
		var z := x.cross(d)
		for j in range(lados):
			var a0 := TAU * j / lados
			var a1 := TAU * (j + 1) / lados
			var e0 := x * cos(a0) + z * sin(a0) * achata
			var e1 := x * cos(a1) + z * sin(a1) * achata
			var p0: Vector3 = c[i] + e0 * r[i]
			var p1: Vector3 = c[i] + e1 * r[i]
			var p2: Vector3 = c[i + 1] + e1 * r[i + 1]
			var p3: Vector3 = c[i + 1] + e0 * r[i + 1]
			var ordem := [p0, p1, p2, p0, p2, p3]
			if (p1 - p0).cross(p2 - p0).dot(e0 + e1) > 0.0:
				ordem = [p0, p2, p1, p0, p3, p2]
			for p in ordem:
				st.add_vertex(p)

