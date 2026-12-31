extends Node3D
# LANÇA DO PONTEIRO (R do Ponteiro do Ocaso): a lâmina cai do céu, crava e some. Só desenho.
# Medidas em metros. "ativa" = segundos até o golpe: a ponta toca o chão no instante do dano.

const PECAS := preload("res://assets/aion/efeitos/pecas_tempo.gd")

# --- mude aqui ---
const TAMANHO_M := 3.5
const ALTURA_M := 9.0
const SOME_S := 0.42
const DEITA := 0.62   # radianos: cai de trás para a frente, senão a câmera do alto vê só o cabo

var _selo: MeshInstance3D
var _choque: ShaderMaterial
var _lamina: MeshInstance3D
var _luz: MeshInstance3D
var _mat_luz: ShaderMaterial


func inimigo(sim_ou_nao: bool) -> void:
	_selo = MeshInstance3D.new()
	_choque = ShaderMaterial.new()
	_choque.shader = preload("res://shaders/aion_crava.gdshader")
	_choque.set_shader_parameter("cor", PECAS.PERIGO if sim_ou_nao else PECAS.OURO)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 3.5
	plano.material = _choque
	_selo.mesh = plano
	_selo.position.y = 0.24
	_selo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_selo)
	_lamina = MeshInstance3D.new()
	_lamina.mesh = PECAS.lamina(sim_ou_nao)
	_lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamina)
	_mat_luz = ShaderMaterial.new()
	_mat_luz.shader = preload("res://shaders/parede_tempo.gdshader")
	_mat_luz.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
	_mat_luz.set_shader_parameter("cor", PECAS.PERIGO if sim_ou_nao else PECAS.OURO)
	_mat_luz.set_shader_parameter("brilho", Color("fff6d8"))
	var tubo := CylinderMesh.new()
	tubo.bottom_radius = 0.34
	tubo.top_radius = 0.12
	tubo.height = 5.0
	tubo.radial_segments = 12
	tubo.rings = 1
	tubo.cap_top = false
	tubo.cap_bottom = false
	tubo.material = _mat_luz
	_luz = MeshInstance3D.new()
	_luz.mesh = tubo
	_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_luz)


func andar(t: float, vida: float, ativa: float) -> void:
	_selo.visible = t < ativa + 0.29
	_choque.set_shader_parameter("delta_t",t-ativa)
	var cai := clampf(t / maxf(0.03, ativa), 0.0, 1.0)
	var some := clampf(1.0 - (vida - t) / SOME_S, 0.0, 1.0)
	var eixo := Basis(Vector3(1, 0, 0), -DEITA) * Basis(Vector3(0, 0, 1), 0.14)
	var longe := ALTURA_M * (1.0 - cai * cai * cai) - 0.4   # a ponta entra no chão
	var treme := 0.09 * sin(t * 60.0) * clampf(1.0 - (t - ativa) / 0.22, 0.0, 1.0) if cai >= 1.0 else 0.0
	_lamina.position = eixo.y * longe
	_lamina.basis = (eixo * Basis(Vector3(0, 0, 1), treme)).scaled_local(Vector3(1.15, 1.0, 1.15) * TAMANHO_M * maxf(0.001, 1.0 - some * some))
	_luz.position = eixo.y * (longe + 3.0)
	_luz.basis = eixo
	_mat_luz.set_shader_parameter("tempo", t)
	_mat_luz.set_shader_parameter("forca", 1.1 * cai if cai < 1.0 else maxf(0.0, 1.1 - (t - ativa) * 5.0))
