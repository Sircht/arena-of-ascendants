extends Node3D
# Terceiro golpe da maça da Aurelia: uma lua de luz que nasce onde a maça bate e corre até a beira da área.
# Só desenho, uma malha. 1 unidade = o raio da área; a frente é +X. Cores: a paleta da receita (e da skin).

const SOMBREADOR := preload("res://shaders/onda_maca.gdshader")
const CORRE := 0.45       # fração da vida em que chega na beira

var _mat := ShaderMaterial.new()


func _init() -> void:
	var chao := PlaneMesh.new()
	chao.size = Vector2(2.0, 2.0)
	_mat.shader = SOMBREADOR
	chao.material = _mat
	var no := MeshInstance3D.new()
	no.mesh = chao
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


func cores(cor: Color, nucleo: Color) -> void:
	_mat.set_shader_parameter("cor", cor)
	_mat.set_shader_parameter("nucleo", nucleo)


func andar(t: float, vida: float, _ativa: float) -> void:
	var k := clampf(t / maxf(0.01, vida), 0.0, 1.0)
	var vai := 1.0 - pow(1.0 - clampf(k / CORRE, 0.0, 1.0), 2.0)
	_mat.set_shader_parameter("raio", lerpf(0.38, 1.0, vai))
	_mat.set_shader_parameter("grossura", lerpf(0.34, 0.12, smoothstep(0.3, 1.0, k)))
	_mat.set_shader_parameter("forca", 1.0 - smoothstep(0.5, 1.0, k))
