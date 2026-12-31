extends MeshInstance3D
# Distorção de impacto que substitui o hitstop: mesma refração do prisma da Aurelia,
# formato, tamanho, direção e duração vêm da receita da skill (nucleo/efeitos_skill.gd).
const DISTORCAO := preload("res://shaders/distorcao_impacto.gdshader")
var _mat := ShaderMaterial.new()
var _formato := 0


func _ready() -> void:
	_mat.shader = DISTORCAO
	_mat.render_priority = -100
	_mat.set_shader_parameter("formato", _formato)
	material_override = _mat


func configurar(c: Dictionary) -> void:
	_formato = int(c.get("formato_distorcao", 0))
	if _mat.shader != null:
		_mat.set_shader_parameter("formato", _formato)


func andar(t: float, vida: float, _ativa: float) -> void:
	var k := clampf(t / maxf(vida, 0.01), 0.0, 1.0)
	visible = k > 0.0 and k < 1.0
	if visible:
		_mat.set_shader_parameter("idade", k)
