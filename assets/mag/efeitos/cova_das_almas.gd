extends Node3D
# ULT DO BOREAS na skin Coveiro Espectral: a cova se abre no chão, as almas sobem dela e as lápides marcam a borda.
# Só desenho: área, dano e tempo são os do Zero Absoluto. 1 unidade = o raio da zona (receita mag/r).
# arena3d/vfx_camadas_3d.gd chama andar() a cada quadro com o tempo da luta. Três desenhos ao todo: chão, lápides e almas.

const LAPIDE := preload("res://assets/mag/efeitos/lapide_alma.gd")

# --- mude aqui ---
const LAPIDES := 8
const ALTURA_FUNDO := 0.27      # lápide de trás (em raios)
const ALTURA_FRENTE := 0.19     # mais baixa na frente, para não esconder quem está dentro
const COVA := 0.42              # raio da cova
const ALMAS := [[0.0, 0.0, 0.62, 0.0], [0.25, 0.4, 0.36, 0.3], [0.27, 1.5, 0.31, 0.62], [0.28, 2.6, 0.37, 0.15],
	[0.24, 3.7, 0.34, 0.8], [0.28, 4.7, 0.30, 0.45], [0.26, 5.6, 0.38, 0.95]]   # distância do centro, ângulo, altura, fase

var _chao: ShaderMaterial
var _fumo: ShaderMaterial
var _pedras: MultiMesh
var _almas: MultiMesh
var _em_pe := 0


func _init() -> void:
	_chao = ShaderMaterial.new()
	_chao.shader = preload("res://shaders/cova_almas.gdshader")
	_chao.set_shader_parameter("rachadura", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Voronoi_Tile.png"))
	_chao.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
	_chao.set_shader_parameter("cova", COVA)
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.1, 2.1)
	plano.material = _chao
	var no := MeshInstance3D.new()
	no.mesh = plano
	no.position.y = 0.035
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	var gelo := StandardMaterial3D.new()
	gelo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gelo.vertex_color_use_as_albedo = true
	gelo.vertex_color_is_srgb = true
	_pedras = _varios(LAPIDE.malha(gelo, 0.035), LAPIDES)
	_fumo = ShaderMaterial.new()
	_fumo.shader = preload("res://shaders/alma.gdshader")
	_fumo.set_shader_parameter("some_no_pe", 0.35)
	_fumo.set_shader_parameter("cor", Color("4fe6cb"))   # mais clara que a cova, para a silhueta saltar
	_fumo.set_shader_parameter("balanco", 0.10)
	_fumo.render_priority = 1
	var alma := malha_alma()
	alma.surface_set_material(0, _fumo)
	_almas = _varios(alma, ALMAS.size())


func cristais_em_pe() -> int:
	return _em_pe


# t: segundos desde o começo da ult; vida: quando a zona acaba; ativa: quando ela começa a machucar
func andar(t: float, vida: float, ativa: float) -> void:
	var fim := clampf((vida - t) / 0.35, 0.0, 1.0)            # 1 durante a zona, cai a 0 no final
	var desde := t - ativa
	_chao.set_shader_parameter("tempo", t)
	_chao.set_shader_parameter("abre", 1.0 - pow(1.0 - clampf(t / maxf(0.05, ativa), 0.0, 1.0), 2.0))
	_chao.set_shader_parameter("fecha", 1.0 - fim)
	_chao.set_shader_parameter("brilho", 0.6 * clampf(1.0 - absf(desde) / 0.22, 0.0, 1.0) + 0.5 * (1.0 - fim))
	_em_pe = 0
	for i in range(LAPIDES):
		var ang := TAU * (i + 0.5) / LAPIDES
		var k := clampf((desde - 0.03 * i + 0.05) / 0.22, 0.0, 1.0)
		var s := 0.0
		if k > 0.0:
			_em_pe += 1
			s = (1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)) * (1.0 + 0.14 * (1.0 - fim))
		var alto := lerpf(ALTURA_FUNDO, ALTURA_FRENTE, 0.5 + 0.5 * sin(ang))   # +Z é o lado da câmera
		var b := Basis(Vector3.RIGHT, -0.30) * Basis(Vector3.UP, -cos(ang) * 0.45)
		_pedras.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(alto * 0.62, alto, alto * 0.62) * maxf(0.0001, s)),
			Vector3(cos(ang), 0.0, sin(ang)) * 0.97))
	_fumo.set_shader_parameter("tempo", t)
	_fumo.set_shader_parameter("opacidade", 0.92 * smoothstep(0.0, 0.25, desde) * fim)
	for i in range(ALMAS.size()):
		var a: Array = ALMAS[i]
		var sobe := smoothstep(0.0, 0.55, desde - float(a[3]) * 0.5)
		var ang: float = float(a[1]) + t * 0.22
		var flutua := sin(t * 1.7 + float(a[3]) * TAU) * 0.03
		var giro := Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.UP, sin(t * 0.9 + float(a[3]) * 9.0) * 0.5 + (0.0 if i % 2 == 0 else PI))
		_almas.set_instance_transform(i, Transform3D(giro.scaled(Vector3.ONE * maxf(0.0001, float(a[2]) * (0.35 + 0.65 * sobe))),
			Vector3(cos(ang) * float(a[0]), lerpf(-0.30, 0.0, sobe) + flutua * sobe, sin(ang) * float(a[0]))))


func _varios(malha: Mesh, quantos: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = quantos
	mm.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 1.0, 2.4))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return mm


## Alma: cauda de fumaça, tronco magro, cabeça e dois braços pedindo ajuda. 1 de altura até a mão erguida.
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
