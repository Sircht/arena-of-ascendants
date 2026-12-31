extends Node3D
# Básico do Boreas na skin Coveiro Espectral: um fantasminha cai de cabeça no ponto
# clicado, bracinhos para cima e cauda ondulando, e se dissipa no impacto (a receita
# mag/basico manda altura, queda e impacto; aqui é só o desenho da queda).
# A malha é a mesma alma da ult (cova_das_almas.gd), reaproveitada sem duplicar.

const COVA := preload("res://assets/mag/efeitos/cova_das_almas.gd")

var _corpo: Node3D
var _fumo: ShaderMaterial
var _ecos: Array[ShaderMaterial] = []
var _eco_nos: Array[Node3D] = []
var _inimigo := false


func _init() -> void:
	_corpo = Node3D.new()
	add_child(_corpo)
	_fumo = _material(0.95)
	_corpo.add_child(_alma(_fumo, Vector3.ZERO, 1.0))
	# Ecos do rastro: cópias menores e mais apagadas atrás da queda.
	for i in range(1, 4):
		var m := _material(0.42 - 0.11 * i)
		_ecos.append(m)
		var eco := Node3D.new()
		eco.add_child(_alma(m, Vector3.ZERO, 1.0 - 0.13 * i))
		_eco_nos.append(eco)
		add_child(eco)
	# Olhos e boca escuros na cabeça, para ler como fantasminha e não como chama.
	var escuro := StandardMaterial3D.new()
	escuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	escuro.albedo_color = Color(0.02, 0.16, 0.14, 0.92)
	escuro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for lado in [-1.0, 1.0]:
		_corpo.add_child(_bolinha(escuro, Vector3(0.030 * lado, 0.745, 0.055), Vector3(0.020, 0.030, 0.014)))
	_corpo.add_child(_bolinha(escuro, Vector3(0.0, 0.692, 0.058), Vector3(0.022, 0.032, 0.014)))


func _material(opacidade: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/alma.gdshader")
	m.set_shader_parameter("cor", Color("4fe6cb"))
	m.set_shader_parameter("beira", Color("eafff8"))
	m.set_shader_parameter("balanco", 0.14)
	m.set_shader_parameter("some_no_pe", 0.30)
	m.set_shader_parameter("opacidade", opacidade)
	m.render_priority = 1
	return m


func _alma(mat: ShaderMaterial, pos: Vector3, escala: float) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = COVA.malha_alma()
	no.material_override = mat
	no.position = pos
	no.scale = Vector3.ONE * escala
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no


func _bolinha(mat: Material, pos: Vector3, tamanho: Vector3) -> MeshInstance3D:
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 10
	esfera.rings = 6
	var no := MeshInstance3D.new()
	no.mesh = esfera
	no.material_override = mat
	no.position = pos
	no.scale = tamanho
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no


# Cor de perigo: dono do outro time ganha beira vermelha, igual ao sinal do Q espectral.
func inimigo(sim: bool) -> void:
	_inimigo = sim
	var beira := Color(1.0, 0.30, 0.26) if sim else Color("eafff8")
	_fumo.set_shader_parameter("beira", beira)
	for m in _ecos:
		m.set_shader_parameter("beira", beira)


# t: segundos desde o clique; vida: quando cai (impacto); ativa: tempo até o impacto.
func andar(t: float, vida: float, _ativa: float) -> void:
	var k := clampf(t / maxf(0.05, vida), 0.0, 1.0)
	# Mergulha de cabeça: começa quase em pé lá em cima e inclina conforme acelera.
	_corpo.rotation.x = lerpf(0.25, 1.85, k * k)
	_corpo.rotation.z = sin(t * 9.0) * 0.10 * (1.0 - k)
	_corpo.position.y = -0.45 * k
	_corpo.scale = Vector3(1.6, 1.0 + 0.22 * k, 1.6)
	_fumo.set_shader_parameter("tempo", t)
	_fumo.set_shader_parameter("opacidade", 0.95 * smoothstep(0.0, 0.12, k))
	for i in _ecos.size():
		_eco_nos[i].rotation = _corpo.rotation
		_eco_nos[i].scale = _corpo.scale
		_eco_nos[i].position = _corpo.position + Vector3(0.0, 0.38 * (i + 1), -0.04 * (i + 1))
		_ecos[i].set_shader_parameter("tempo", t - 0.05 * (i + 1))
		_ecos[i].set_shader_parameter("opacidade", (0.42 - 0.11 * (i + 1)) * smoothstep(0.05, 0.3, k))
