extends Node3D
# BOLHA DE DURAÇÃO (E do Tecelão): cúpula de vidro do tempo com areia caindo devagar e dois
# ponteiros no meio. Só desenho. 1 unidade = o raio da bolha (quem escala é a receita aion/e).
# O chão (anel e gemas) é o selo de arena3d/selo_arcano.gd.

const PECAS := preload("res://assets/aion/efeitos/pecas_tempo.gd")

# --- mude aqui ---
const ALTURA := 0.62     # altura da cúpula, em raios: baixa para não tampar quem está dentro
const GRAOS := 54
const ABRE_S := 0.32
const FECHA_S := 0.3

var _vidro: ShaderMaterial
var _areia: MultiMesh
var _maos: MultiMesh
var _graos: Array = []   # {ang, r, h, vel, tam}


func inimigo(sim_ou_nao: bool) -> void:
	_vidro = ShaderMaterial.new()
	_vidro.shader = preload("res://shaders/cupula_tempo.gdshader")
	_vidro.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
	_vidro.set_shader_parameter("vidro", PECAS.PERIGO if sim_ou_nao else Color("38a8ff"))
	_vidro.set_shader_parameter("ouro", PECAS.BRASA if sim_ou_nao else PECAS.OURO)
	_vidro.render_priority = 4   # por cima do selo do chão
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 1.0
	esfera.is_hemisphere = true
	esfera.radial_segments = 48
	esfera.rings = 14
	esfera.material = _vidro
	var no := MeshInstance3D.new()
	no.mesh = esfera
	no.scale.y = ALTURA
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	_maos = PECAS.varios(self, PECAS.lamina(sim_ou_nao), 2)
	_areia = PECAS.varios(self, PECAS.grao(sim_ou_nao), GRAOS)
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 12
	for i in range(GRAOS):
		_graos.append({"ang": sorteio.randf() * TAU, "r": sqrt(sorteio.randf()) * 0.86, "h": sorteio.randf(),
			"vel": sorteio.randf_range(0.05, 0.1), "tam": sorteio.randf_range(0.012, 0.024)})


# t: segundos desde o começo; vida: quando a bolha acaba
func andar(t: float, vida: float, _ativa: float) -> void:
	var abre := PECAS.salto(t / ABRE_S)
	var fim := clampf((vida - t) / FECHA_S, 0.0, 1.0)
	_vidro.set_shader_parameter("tempo", t)
	_vidro.set_shader_parameter("abre", clampf(t / ABRE_S, 0.0, 1.0))
	_vidro.set_shader_parameter("fim", 1.0 - fim)
	# ponteiros deitados no meio: o grande dá uma volta na duração, o pequeno quase não anda
	for i in range(2):
		var giro := -t / maxf(0.1, vida) * TAU * (1.0 if i == 0 else 0.25) + (0.0 if i == 0 else 2.0)
		var comp := (0.62 if i == 0 else 0.4) * abre * maxf(0.001, fim)
		_maos.set_instance_transform(i, deitada(giro, comp, 0.05 + 0.02 * i))
	for i in range(GRAOS):
		var g: Dictionary = _graos[i]
		var a: float = g["ang"] + t * 0.25
		var teto := ALTURA * 0.9 * sqrt(maxf(0.0, 1.0 - pow(float(g["r"]), 2.0)))
		var h := fposmod(float(g["h"]) - t * float(g["vel"]) / maxf(0.1, teto), 1.0)
		var tam: float = float(g["tam"]) * clampf(abre, 0.001, 1.0) * maxf(0.001, fim) * minf(1.0, h * 8.0 + 0.01)
		_areia.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(a, a * 2.0, 0)).scaled(Vector3.ONE * maxf(0.0001, tam)),
			Vector3(cos(a) * g["r"], h * teto, sin(a) * g["r"])))


# lâmina deitada no chão, pomo no centro e ponta para fora
static func deitada(giro: float, comp: float, altura: float) -> Transform3D:
	var c := maxf(0.001, comp)
	var fora := Vector3(cos(giro), 0.0, sin(giro))
	var b := Basis(fora.cross(Vector3.UP).normalized() * c, -fora * c, Vector3.UP * c)
	return Transform3D(b, fora * c * 0.94 + Vector3.UP * altura)
