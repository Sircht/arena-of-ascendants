extends MeshInstance3D
# A captura contém só os opacos. Desenhar antes dos avisos e da luz das skills.
const PRISMA := preload("res://shaders/aurelia_prisma.gdshader")
@export var maca := false
@export var converge := false
var _mat := ShaderMaterial.new()


func _ready() -> void:
	_mat.shader = PRISMA
	_mat.render_priority = -100
	_mat.set_shader_parameter("maca", maca)
	_mat.set_shader_parameter("converge", converge)
	material_override = _mat


func andar(t: float, vida: float, _ativa: float) -> void:
	var k := clampf(t / maxf(vida, 0.01), 0.0, 1.0)
	visible = k > 0.0 and k < (0.66 if maca else 1.0)
	if visible:
		_mat.set_shader_parameter("idade", k)
