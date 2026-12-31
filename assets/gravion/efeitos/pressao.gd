extends MeshInstance3D

@export var queda := false
var _mat := ShaderMaterial.new()


func _ready() -> void:
	_mat.shader = preload("res://shaders/gravion_pressao.gdshader")
	_mat.render_priority = -100
	_mat.set_shader_parameter("queda", queda)
	material_override = _mat


func andar(t: float, vida: float, _ativa: float) -> void:
	_mat.set_shader_parameter("fase", clampf(t / maxf(0.01, vida), 0.0, 1.0))
