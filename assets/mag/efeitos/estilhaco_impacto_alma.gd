extends Node3D
## Quebra visual de cinco lascas e a alma que sobe: não tem corpo de colisão nem dano.
## O relógio vem da mesma receita visual do básico (não é relógio autônomo).
const CHAMA := preload("res://shaders/boreas_alma_cadente.gdshader")
const NUCLEO := preload("res://shaders/boreas_nucleo_alma.gdshader")

var _alma: MeshInstance3D
var _mat_alma: ShaderMaterial
var _mat_lascas: ShaderMaterial
var _lascas: Array[MeshInstance3D] = []


func _init() -> void:
	_mat_alma = ShaderMaterial.new()
	_mat_alma.shader = CHAMA
	_mat_alma.render_priority = 1
	var quad := QuadMesh.new()
	quad.size = Vector2(2.7, 1.9)
	_alma = MeshInstance3D.new()
	_alma.mesh = quad
	_alma.material_override = _mat_alma
	_alma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_alma)
	_mat_lascas = ShaderMaterial.new()
	_mat_lascas.shader = NUCLEO
	var lasca := CylinderMesh.new()
	lasca.top_radius = 0.0
	lasca.bottom_radius = .09
	lasca.height = .25
	lasca.radial_segments = 4
	lasca.rings = 1
	for i in range(5):
		var no := MeshInstance3D.new()
		no.mesh = lasca
		no.material_override = _mat_lascas
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
		_lascas.append(no)


func andar(t: float, vida: float, _ativa: float) -> void:
	var k := clampf(t / maxf(.03, vida), 0.0, 1.0)
	_alma.position.y = .55 + 1.25 * k
	_alma.scale = Vector3(.75 + .45 * k, 1., 1.)
	_mat_alma.set_shader_parameter("idade", k * .9)
	_mat_lascas.set_shader_parameter("idade", k)
	for i in range(_lascas.size()):
		var ang := TAU * i / 5.0
		var r := t * (2.6 + .45 * (i % 3))
		var no := _lascas[i]
		no.position = Vector3(cos(ang) * r, maxf(.05, 3.5*t - 7.*t*t), sin(ang)*r)
		no.rotation.y = deg_to_rad(i * 37.)
		no.scale = Vector3.ONE * (1. - .45 * k)
