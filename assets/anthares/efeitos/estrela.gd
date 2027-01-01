extends Node3D
# A receita fornece o diâmetro de combate. A malha ocupa um raio de 0,5.
@export_enum("Direita", "Esquerda", "Queda", "Estocada", "Marcha", "Sentenca", "Acender") var modo := 0
static var grade: PlaneMesh
var materiais: Array[ShaderMaterial] = []
var mat := ShaderMaterial.new()

func _init() -> void:
	mat.shader = preload("estrela.gdshader")

func cores(cor: Color, nucleo: Color) -> void:
	mat.set_shader_parameter("brasa", cor)
	mat.set_shader_parameter("ouro", nucleo)

func _ready() -> void:
	if modo == 5:
		mat.shader = preload("res://shaders/anthares_sentenca.gdshader")
	if grade == null:
		grade = PlaneMesh.new()
		grade.size = Vector2.ONE
		grade.subdivide_width = 47
		grade.subdivide_depth = 9
	mat.set_shader_parameter("modo", modo)
	for camada in (3 if modo == 5 else 2):
		var m := MeshInstance3D.new()
		m.mesh = grade
		m.custom_aabb = AABB(Vector3(-.65,-.2,-.65), Vector3(1.3,1.6,1.3))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := mat.duplicate() as ShaderMaterial
		materiais.append(material)
		m.material_override = material
		m.position.y = camada * .001
		material.set_shader_parameter("camada", float(camada))
		add_child(m)

func andar(t: float, vida: float, _ativa: float) -> void:
	for material in materiais:
		material.set_shader_parameter("idade", clampf(t / maxf(.001, vida), 0., 1.))
