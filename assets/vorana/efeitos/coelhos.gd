extends Node3D
# COELHOS DE FOGO E CARTOLA da skin Grand Circus da Ember. Só desenho: dano, área e tempo são os de herois/skills_vorana.gd.
# Duas cenas de uso: coelhos que saem correndo do centro (correm) e a cartola que cai de boca para cima e solta o coelho (cartola).
# arena3d/vfx_camadas_3d.gd chama andar() com o tempo da luta. Medidas na escala da cena que os cria.
# As figuras são as da folha de modelo: ferramentas/vorana/coelho_circo.py.

@export var correm := 0            # quantos saem correndo
@export var de := 0.1              # raio de onde saem e até onde vão
@export var ate := 1.0
@export var tamanho := 0.9         # altura do coelho
@export var corrida_s := 0.45
@export var cartola := false
@export var salto := 1.3           # quanto o coelho sobe ao pular da cartola
@export var abre_s := 0.14         # a cartola aparece neste tempo

const ALIADO := Color(1.0, 1.0, 1.0)
const INIMIGO := Color(1.0, 0.50, 0.62)        # puxa para o vermelho, como os outros efeitos do outro time
const PANO := Color("3f1a3a")                  # mesmas cores de ferramentas/vorana/circo.py
const FAIXA := Color("c01a22")
const OURO := Color("cf9032")

static var _chapeu: ArrayMesh
static var _tinta: ShaderMaterial

var _mm := MultiMesh.new()
var _copa: MeshInstance3D
var _cor := ALIADO


func _ready() -> void:
	if _tinta == null:
		_tinta = ShaderMaterial.new()
		_tinta.shader = preload("res://shaders/coelho_fogo.gdshader")
		_tinta.set_shader_parameter("figuras", preload("res://assets/vfx/vorana/coelhos.png"))
		_tinta.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
		_tinta.render_priority = 2
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	quadro.center_offset = Vector3(0, 0.5, 0)
	quadro.material = _tinta
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = quadro
	_mm.instance_count = correm + (1 if cartola else 0)
	var no := MultiMeshInstance3D.new()
	no.multimesh = _mm
	no.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 8, 8))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	if cartola:
		_copa = MeshInstance3D.new()
		_copa.mesh = chapeu()
		add_child(_copa)
	andar(0.0, 1.0, 0.0)


func inimigo(sim: bool) -> void:
	_cor = INIMIGO if sim else ALIADO


func andar(t: float, vida: float, _ativa: float) -> void:
	var fim := clampf((t - vida * 0.62) / (vida * 0.38), 0.0, 1.0)      # queima no fim da vida
	for i in correm:
		var a := TAU * (i + 0.25) / correm
		var k := clampf(t / corrida_s, 0.0, 1.0)
		var r := lerpf(de, ate, 1.0 - pow(1.0 - k, 1.8))
		var pulo := absf(sin(k * PI * 2.0)) * tamanho * 0.45
		_por(i, Vector3(cos(a) * r, pulo, sin(a) * r), tamanho * smoothstep(0.0, 0.12, t), 0.0, 1.0 if cos(a) >= 0.0 else -1.0, t + i * 0.37, fim)
	if not cartola:
		return
	# cai de boca para cima dando meia cambalhota, quica, solta o coelho e some encolhendo
	var abre := clampf(t / abre_s, 0.0, 1.0)
	var some := 1.0 - smoothstep(0.82, 1.0, t / vida)
	_copa.position.y = tamanho * (0.8 * (1.0 - abre) * (1.0 - abre) + 0.10 * absf(sin(clampf((t - abre_s) / 0.16, 0.0, 1.0) * PI)))
	_copa.basis = Basis(Vector3(1, 0, 0.35).normalized(), PI * (1.0 - abre)).scaled(Vector3.ONE * maxf(0.001, tamanho * 0.95 * some * lerpf(0.4, 1.0, abre)))
	var u := clampf((t - abre_s) / maxf(0.05, vida * 0.55), 0.0, 1.0)
	var alto := tamanho * 0.42 + salto * (1.0 - pow(1.0 - u, 2.6))
	_por(correm, Vector3(0, alto, 0), tamanho * 1.25 * smoothstep(0.0, 0.22, u), 1.0, 1.0, t, fim)


func _por(i: int, p: Vector3, tam: float, desenho: float, lado: float, tempo: float, queimou: float) -> void:
	_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, tam)), p))
	_mm.set_instance_color(i, _cor)
	_mm.set_instance_custom_data(i, Color(desenho, lado, tempo, queimou))


## Cartola de boca para cima, com 1 de largura de aba e a boca acesa. Feita uma vez.
static func chapeu() -> ArrayMesh:
	if _chapeu != null:
		return _chapeu
	# [raio, altura, cor do trecho que sai daqui]
	var fora := [[0.0, 0.0, PANO], [0.33, 0.0, PANO], [0.335, 0.03, PANO], [0.27, 0.54, FAIXA], [0.262, 0.68, PANO], [0.48, 0.74, OURO], [0.50, 0.77, OURO], [0.475, 0.785, PANO], [0.25, 0.73, OURO], [0.235, 0.71, PANO], [0.235, 0.60, PANO]]
	var brasa := [[0.237, 0.66, Color("ff6a14")], [0.15, 0.62, Color("ffc23c")], [0.0, 0.60, Color("fff2b0")]]
	_chapeu = ArrayMesh.new()
	for parte in [fora, brasa]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(parte.size() - 1):
			for j in 14:
				var v := []
				for q in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
					var a: float = TAU * q[1] / 14.0
					var r: float = parte[q[0]][0]
					v.append(Vector3(cos(a) * r, float(parte[q[0]][1]) + (0.07 * cos(a) * cos(a) if r > 0.4 else 0.0), sin(a) * r))      # aba enrolada dos lados
				for n in [0, 1, 2, 0, 2, 3]:
					var cor: Color = parte[i][2]
					if parte == brasa:
						cor = parte[i + (1 if n > 1 else 0)][2]
					elif j % 2 == 0:
						cor = cor.lightened(0.07)                  # gomos: o mesmo lapidado do modelo
					st.set_color(cor)
					st.add_vertex(v[n])
		st.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.9
		if parte == brasa:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		st.set_material(mat)
		st.commit(_chapeu)
	return _chapeu
