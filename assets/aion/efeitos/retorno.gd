extends Node3D
@export var chegada := false
var material := ShaderMaterial.new()
func inimigo(hostil: bool) -> void:
	material.shader = preload("res://shaders/aion_retorno.gdshader")
	material.set_shader_parameter("volta",chegada)
	material.set_shader_parameter("tom",Color("ff462a") if hostil else Color("ffbc39" if chegada else "35daff"))
	var n := MeshInstance3D.new()
	n.mesh = PlaneMesh.new()
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position.y = 0.16
	add_child(n)
func andar(t: float, vida: float, _ativa: float) -> void:
	material.set_shader_parameter("fase",clampf(t/maxf(.001,vida),0,1))
