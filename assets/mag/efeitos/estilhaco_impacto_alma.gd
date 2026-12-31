extends Node3D
## Impacto do básico do Boreas na skin Coveiro Espectral: o shader de impacto
## original da V1 (boreas_impacto_alma.gdshader) num quad deitado no chão,
## anel, névoa e raios espectrais, sem lascas de cristal.
## O relógio vem da mesma receita visual do básico (não é relógio autônomo).

const IMPACTO := preload("res://shaders/boreas_impacto_alma.gdshader")

var _mat: ShaderMaterial


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = IMPACTO
	_mat.render_priority = 1
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2(2.6, 2.6)
	var no := MeshInstance3D.new()
	no.mesh = quad
	no.material_override = _mat
	no.position.y = 0.03
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


# Cor de perigo: dono do outro time ganha anel vermelho.
func inimigo(sim: bool) -> void:
	_mat.set_shader_parameter("inimigo", 1.0 if sim else 0.0)


func andar(t: float, vida: float, _ativa: float) -> void:
	_mat.set_shader_parameter("idade", clampf(t / maxf(0.03, vida), 0.0, 1.0))
