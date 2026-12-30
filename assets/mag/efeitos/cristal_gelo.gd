extends RefCounted
# Cristal 3D facetado do BOREAS: a mesma peça serve para a ult (zero_absoluto.gd) e para a
# parede (muralha_gelo.gd). 1 de altura e 1 de largura; base escura, ponta clara, contorno azul.

# --- mude aqui ---
const CORES := [Color("2f7fdc"), Color("5cbcff"), Color("b8f0ff")]   # base, corpo, ponta
const CONTORNO := Color("0d2360")


static func malha(gelo: Material, contorno_m: float, cores := CORES, contorno := CONTORNO) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponta := Vector3(0.04, 1.0, 0.02)
	for i in range(5):
		var a0 := TAU * i / 5.0
		var a1 := TAU * (i + 1) / 5.0
		var luz: float = [0.0, 0.32, 0.12, 0.42, 0.2][i]   # cada face com um tom: lê como gelo lapidado
		var baixo0 := Vector3(cos(a0) * 0.36, -0.08, sin(a0) * 0.36)
		var baixo1 := Vector3(cos(a1) * 0.36, -0.08, sin(a1) * 0.36)
		var meio0 := Vector3(cos(a0) * 0.5, 0.58, sin(a0) * 0.5)
		var meio1 := Vector3(cos(a1) * 0.5, 0.58, sin(a1) * 0.5)
		var c0: Color = (cores[0] as Color).lerp(cores[1], luz)
		var c1: Color = (cores[1] as Color).lerp(cores[2], luz)
		var c2: Color = (cores[2] as Color).lerp(Color.WHITE, luz)
		for v in [[baixo0, c0], [meio1, c1], [meio0, c1], [baixo0, c0], [baixo1, c0], [meio1, c1], [meio0, c1], [meio1, c1], [ponta, c2]]:
			st.set_normal((Vector3(v[0].x, 0.0, v[0].z) + Vector3.UP * (0.6 if v[0] == ponta else 0.0)).normalized())
			st.set_color(v[1])
			st.add_vertex(v[0])
	var borda := StandardMaterial3D.new()
	borda.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	borda.cull_mode = BaseMaterial3D.CULL_FRONT
	borda.albedo_color = contorno
	borda.grow = true
	borda.grow_amount = contorno_m
	gelo.next_pass = borda
	var m := st.commit()
	m.surface_set_material(0, gelo)
	return m


# gelo liso, sem rachadura
static func material_liso() -> StandardMaterial3D:
	var gelo := StandardMaterial3D.new()
	gelo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gelo.vertex_color_use_as_albedo = true
	gelo.vertex_color_is_srgb = true
	return gelo
