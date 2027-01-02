extends Node3D
# ACROBATAS FANTASMAS da skin Grand Circus do Mori. Só desenho: voam em roda (Vigília) ou sobem em espiral (Chama Teimosa).
# Uma chamada de desenho para todos. A figura é a da folha de modelo: ferramentas/mori/fantasmas_circo.py.
# arena3d/vfx_camadas_3d.gd ou o jardim chamam andar() com o tempo da luta. Medidas na escala da cena que os cria.

@export var quantos := 3
@export var raio := 0.9
@export var altura := 0.6
@export var tamanho := 1.9
@export var giro := 1.1            # voltas em radianos por segundo
@export var sobe := 0.0            # metros por segundo para cima

const COR := Color(0.72, 0.90, 1.0)

var _mm := MultiMesh.new()


func _ready() -> void:
	var quadro := QuadMesh.new()
	quadro.size = Vector2(0.5, 1.0)
	quadro.subdivide_depth = 6     # a cauda ondula
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/fantasma_circo.gdshader")
	mat.set_shader_parameter("figura", preload("res://assets/vfx/mori/fantasma.png"))
	quadro.material = mat
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = quadro
	_mm.instance_count = quantos
	var no := MultiMeshInstance3D.new()
	no.multimesh = _mm
	no.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 8, 8))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	andar(0.0, 1.0, 0.0)


func andar(t: float, vida: float, _ativa: float) -> void:
	var forca := clampf(t / 0.3, 0.0, 1.0) * clampf((vida - t) / 0.35, 0.0, 1.0)
	for i in quantos:
		var a := TAU * i / quantos + t * giro
		var p := Vector3(cos(a) * raio, altura + tamanho * 0.18 * sin(t * 2.2 + i * 2.4) + sobe * t, sin(a) * raio)
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * tamanho), p))
		_mm.set_instance_color(i, Color(COR, forca))
		# x = para que lado da tela voa (-1 a 1), y = tempo da cauda
		_mm.set_instance_custom_data(i, Color(clampf(-sin(a) * signf(giro) * 4.0, -1.0, 1.0), t * 4.0 + i * 1.7, 0.0, 0.0))
