extends Node3D
# Golpe Solar da Aurelia: um sol no chão e uma coluna de luz que desce em cima dele.
# Na skin Guardiã Lunar a mesma peça desenha a lua crescente do cajado (golpe_lunar.tscn, lua = true)
# e a coluna desce em azul prata: quem troca a cena e a cor é data/efeitos_skill/aurelia.json.
# Só desenho, 3 malhas simples. 1 unidade = o raio da área (quem escala é a receita aurelia/q).
# arena3d/vfx_camadas_3d.gd chama andar() com o tempo da luta: pausa e câmera lenta valem aqui.

const SOMBREADOR := preload("res://shaders/aurelia_sol.gdshader")
const ALTURA := 3.0      # da coluna, em raios
const DESCE_S := 0.07

@export var lua := false   # true só na cena da skin Guardiã Lunar

var _sol: ShaderMaterial
var _colunas: Array[ShaderMaterial] = []
var _nos: Array[MeshInstance3D] = []


func _init() -> void:
	var chao := PlaneMesh.new()
	chao.size = Vector2(2.0, 2.0)
	_sol = _peca(chao, 0, 0.05)
	for raio in [0.62, 0.3]:
		var tubo := CylinderMesh.new()
		tubo.top_radius = raio * 0.8
		tubo.bottom_radius = raio
		tubo.height = ALTURA
		tubo.cap_top = false
		tubo.cap_bottom = false
		tubo.radial_segments = 20
		tubo.rings = 0
		_colunas.append(_peca(tubo, 1, ALTURA * 0.5))


func _ready() -> void:
	_sol.set_shader_parameter("lua", 1 if lua else 0)


## Cor da paleta da skin (camada "cena" da receita): sol dourado na normal, lua azul prata na lunar.
func tingir(cor: Color, nucleo: Color) -> void:
	for mat in [_sol] + _colunas:
		mat.set_shader_parameter("cor", Vector3(cor.r, cor.g, cor.b))
		mat.set_shader_parameter("nucleo", Vector3(nucleo.r, nucleo.g, nucleo.b))


func _peca(malha: PrimitiveMesh, modo: int, alto: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SOMBREADOR
	mat.set_shader_parameter("modo", modo)
	malha.material = mat
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position.y = alto
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	_nos.append(no)
	return mat


func andar(t: float, vida: float, _ativa: float) -> void:
	var k := clampf(t / maxf(0.01, vida), 0.0, 1.0)
	_sol.set_shader_parameter("giro", sin(t * 2.2) * 0.08 if lua else t * 0.5)   # a lua não gira, só balança
	_sol.set_shader_parameter("forca", 1.0 - smoothstep(0.45, 1.0, k))
	for i in range(_colunas.size()):
		var mat := _colunas[i]
		mat.set_shader_parameter("giro", t * (1.0 + i))
		mat.set_shader_parameter("queda", clampf(t / DESCE_S, 0.0, 1.0))
		mat.set_shader_parameter("forca", 1.0 - smoothstep(0.25, 0.8, k))
		var fino := 1.0 - 0.75 * smoothstep(0.2, 0.8, k)     # a coluna afina enquanto apaga
		_nos[i + 1].scale = Vector3(fino, 1.0, fino)
