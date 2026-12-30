extends MeshInstance3D
## Fita curta do Coveiro Espectral: posição MUNDIAL da lanterna e deslocamento.
## Chamada pela apresentação 3D depois que posição e pose já foram atualizadas.
const SHADER := preload("res://shaders/boreas_rastro_cajado.gdshader")
const DURACAO := 0.19
const AMOSTRA := 0.018
const MEIA_LARGURA := 0.20
const SALTO_MAX_M := 1.0
var pontos: Array[Vector3] = []
var idades: Array[float] = []
var espera := 0.0
var _malha := ImmediateMesh.new()

func _ready() -> void:
	mesh = _malha
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY

func passo(pos_lanterna: Vector3, andando: bool, cam: Camera3D, dt: float, visivel: bool = true, opacidade: float = 1.0) -> void:
	if not visivel or cam == null or not is_visible_in_tree():
		limpar()
		return
	(material_override as ShaderMaterial).set_shader_parameter("forca", opacidade)
	for j in range(idades.size()):
		idades[j] += dt
	while not idades.is_empty() and idades[-1] >= DURACAO:
		idades.pop_back()
		pontos.pop_back()
	if andando:
		if not pontos.is_empty() and pontos[0].distance_to(pos_lanterna) > SALTO_MAX_M:
			limpar() # teleporte/oclusão: não costura a arena
		espera += dt
		if pontos.is_empty() or espera >= AMOSTRA:
			pontos.push_front(pos_lanterna)
			idades.push_front(0.0)
			espera = 0.0
	if _malha.get_surface_count() > 0:
		_malha.clear_surfaces()
	if pontos.size() < 2:
		return
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados: Array[Vector3] = []
	for j in range(pontos.size()):
		var antes := pontos[maxi(0, j - 1)]
		var depois := pontos[mini(pontos.size() - 1, j + 1)]
		var tang := depois - antes
		var lado := tang.cross(cam.global_basis.z).normalized()
		lados.append(lado * MEIA_LARGURA * maxf(0.0, 1.0 - idades[j] / DURACAO))
	for j in range(pontos.size() - 1):
		var a := pontos[j]
		var b := pontos[j + 1]
		var x := idades[j] / DURACAO
		var y := idades[j + 1] / DURACAO
		for v in [[a-lados[j], Vector2(x,0)], [b-lados[j+1], Vector2(y,0)], [b+lados[j+1], Vector2(y,1)],
			[a-lados[j], Vector2(x,0)], [b+lados[j+1], Vector2(y,1)], [a+lados[j], Vector2(x,1)]]:
			_malha.surface_set_uv(v[1])
			_malha.surface_add_vertex(v[0])
	_malha.surface_end()

func limpar() -> void:
	pontos.clear()
	idades.clear()
	espera = 0.0
	_malha.clear_surfaces()
