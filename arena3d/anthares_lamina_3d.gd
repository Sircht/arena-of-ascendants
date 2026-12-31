extends Node3D
# Lâmina Acesa. A chama é um cartão orientado ao redor do eixo da lança, sem alterar o osso que ancora os rastros.
# Um material por lutador, uma malha compartilhada e nenhuma partícula/luz extra.
const CHAMA := preload("res://shaders/anthares_lamina_acesa.gdshader")
static var _malha: QuadMesh

var _mat: ShaderMaterial
var _osso := -1
var _sk: Skeleton3D
var _relogio := 0.0


# Só substitui a peça de fogo confirmada deste GLB; modelos sem essa peça mantêm o caminho antigo.
func montar(sk: Skeleton3D, malhas: Array) -> bool:
	if sk == null:
		return false
	_osso = sk.find_bone("fogo")
	if _osso < 0:
		return false
	var antiga: MeshInstance3D
	for mi: MeshInstance3D in malhas:
		if str(mi.name).to_lower() == "anthares_fogo":
			antiga = mi
			break
	if antiga == null:
		return false
	_sk = sk
	if _malha == null:
		_malha = QuadMesh.new()
		_malha.size = Vector2(0.78, 1.38)
		_malha.center_offset = Vector3(0.0, -0.61, 0.0)
	_mat = ShaderMaterial.new()
	_mat.shader = CHAMA
	_mat.set_shader_parameter("fase", float(get_instance_id() % 97) * 0.37)
	var chama := MeshInstance3D.new()
	chama.name = "FogoVivo"
	chama.mesh = _malha
	chama.set_surface_override_material(0, _mat)
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chama)
	# Instância apenas: não toca no GLB, na lança metálica ou nos materiais do corpo.
	malhas.erase(antiga)
	antiga.free()
	visible = false
	return true


func passo(dt: float, nivel: float, opacidade: float, cam: Camera3D) -> void:
	visible = nivel > 0.005 and opacidade > 0.005 and is_instance_valid(_sk)
	if not visible:
		return
	_relogio += maxf(dt, 0.0)
	var osso := _sk.global_transform * _sk.get_bone_global_pose(_osso)
	var eixo := osso.basis.y.normalized()
	var direita := osso.basis.x.normalized()
	if cam != null:
		var vista := cam.global_basis.z if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else (cam.global_position - osso.origin).normalized()
		var lado := eixo.cross(vista)
		if lado.length_squared() > 0.0001:
			direita = lado.normalized()
	var normal := direita.cross(eixo).normalized()
	# Usa a escala do osso real da passiva, inclusive o tamanho do corpo e os três níveis.
	global_transform = Transform3D(Basis(direita * osso.basis.x.length(), eixo * osso.basis.y.length(),
		normal * osso.basis.z.length()), osso.origin)
	_mat.set_shader_parameter("relogio", _relogio)
	_mat.set_shader_parameter("nivel", clampf(nivel, 0.0, 3.0))
	_mat.set_shader_parameter("forca", smoothstep(0.0, 0.70, nivel) * clampf(opacidade, 0.0, 1.0))
