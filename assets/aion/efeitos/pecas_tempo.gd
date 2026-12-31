extends RefCounted
# PEÇAS DO TEMPO (Aion): a lâmina-ponteiro em 3D e as cores que as cenas desta pasta dividem.
# Só desenho. Quem usa: cupula_tempo.gd (E do Tecelão), relogio_eras.gd (R) e lanca_ponteiro.gd (R do Ponteiro).

# --- mude aqui --- cor do time do jogador e cor de perigo (Aion inimigo)
const OURO := Color("ffc23a")
const OURO_ESCURO := Color("9a5a14")
const CIANO := Color("5fe9ff")
const PERIGO := Color("ff5a3c")
const PERIGO_ESCURO := Color("7a1420")
const BRASA := Color("ffd08a")

static var _laminas := {}


# lâmina-ponteiro em pé, ponta em y = 0 e pomo em y = 1. Uma malha por time, reaproveitada.
static func lamina(inimigo: bool) -> ArrayMesh:
	if _laminas.has(inimigo):
		return _laminas[inimigo]
	var claro := PERIGO if inimigo else OURO
	var escuro := PERIGO_ESCURO if inimigo else OURO_ESCURO
	var gema := BRASA if inimigo else CIANO
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# cada linha: [altura, meia largura, meia espessura]
	_torre(st, [[0.0, 0.0, 0.0], [0.16, 0.065, 0.03], [0.53, 0.026, 0.025], [0.7, 0.045, 0.025]], claro, escuro)
	_torre(st, [[0.68, 0.0, 0.0], [0.72, 0.135, 0.045], [0.76, 0.0, 0.0]], claro.lightened(0.25), escuro)
	_torre(st, [[0.74, 0.025, 0.025], [0.9, 0.025, 0.025]], escuro.lightened(0.15), escuro)
	_torre(st, [[0.88, 0.0, 0.0], [0.94, 0.078, 0.045], [1.0, 0.0, 0.0]], claro, escuro)
	_torre(st, [[0.655, 0.0, 0.0], [0.72, 0.05, 0.075], [0.785, 0.0, 0.0]], gema.lightened(0.4), gema)
	_torre(st, [[0.08, 0.0, 0.0], [0.22, 0.018, 0.042], [0.62, 0.012, 0.034], [0.64, 0.0, 0.0]], gema.lightened(0.55), gema)
	_torre(st, [[0.48,0.0,0.0],[0.64,0.082,0.044],[0.71,0.0,0.0]], claro.lightened(0.45), escuro)
	_torre(st, [[0.53,0.0,0.0],[0.64,0.042,0.062],[0.69,0.0,0.0]], gema.lightened(0.62), gema)
	var malha := st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, mat)
	_laminas[inimigo] = malha
	return malha


static func _torre(st: SurfaceTool, linhas: Array, claro: Color, escuro: Color) -> void:
	for i in range(linhas.size() - 1):
		var a := _losango(linhas[i])
		var b := _losango(linhas[i + 1])
		for k in range(4):
			st.set_color([claro, claro.lerp(escuro, 0.45), escuro, claro.lerp(escuro, 0.2)][k])   # quatro tons: metal pintado
			var n := (k + 1) % 4
			for v in [a[k], b[k], b[n], a[k], b[n], a[n]]:
				st.add_vertex(v)


static func _losango(l: Array) -> Array:
	return [Vector3(-l[1], l[0], 0), Vector3(0, l[0], l[2]), Vector3(l[1], l[0], 0), Vector3(0, l[0], -l[2])]


# várias cópias da mesma malha num desenho só
static func varios(dono: Node3D, malha: Mesh, quantos: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = quantos
	mm.custom_aabb = AABB(Vector3(-1.4, -0.2, -1.4), Vector3(2.8, 2.4, 2.8))
	for i in range(quantos):   # nada aparece antes do primeiro andar()
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dono.add_child(no)
	return mm


static func grao(inimigo: bool, lado := 1.0) -> Mesh:
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE * lado
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = BRASA if inimigo else Color("ffe9a8")
	caixa.material = mat
	return caixa


# passa um pouco do ponto e assenta (0 a 1)
static func salto(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)
