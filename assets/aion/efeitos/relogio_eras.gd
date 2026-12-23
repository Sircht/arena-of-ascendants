extends Node3D
# FIM DAS ERAS (R): relógio gigante de lâminas. Só desenho. 1 unidade = o raio da área.
#   canalizando = true  (receita aion/r_canal): as 12 horas nascem uma a uma, no ar, e os ponteiros disparam.
#   canalizando = false (receita aion/r): as 12 lâminas cravam, os ponteiros TRAVAM e a areia para no ar.
#   No último instante o tempo volta: os ponteiros correm uma volta e tudo sobe e some.
# O chão é o selo de arena3d/selo_arcano.gd.

const PECAS := preload("res://assets/aion/efeitos/pecas_tempo.gd")
const CUPULA := preload("res://assets/aion/efeitos/cupula_tempo.gd")

# --- mude aqui ---
const HORAS := 12
const ALTURA_FUNDO := 0.46   # tamanho das lâminas atrás, em raios
const ALTURA_FRENTE := 0.27  # na frente são menores, para não esconder a luta
const FLUTUA := 0.3          # altura em que esperam durante a canalização
const CRAVA_S := 0.12
const VOLTA_S := 0.32        # o tempo voltando a andar, no fim
const GRAOS := 70

@export var canalizando := false

var _horas: MultiMesh
var _maos: MultiMesh
var _areia: MultiMesh
var _parede: ShaderMaterial
var _graos: Array = []


func inimigo(sim_ou_nao: bool) -> void:
	_horas = PECAS.varios(self, PECAS.lamina(sim_ou_nao), HORAS)
	_maos = PECAS.varios(self, PECAS.lamina(sim_ou_nao), 2)
	_areia = PECAS.varios(self, PECAS.grao(sim_ou_nao), GRAOS)
	_parede = ShaderMaterial.new()
	_parede.shader = preload("res://shaders/parede_tempo.gdshader")
	_parede.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
	_parede.set_shader_parameter("cor", PECAS.PERIGO if sim_ou_nao else Color("3f9dff"))
	_parede.set_shader_parameter("brilho", PECAS.BRASA if sim_ou_nao else Color("c9f7ff"))
	_parede.render_priority = 4
	var tubo := CylinderMesh.new()
	tubo.bottom_radius = 0.98
	tubo.top_radius = 0.98
	tubo.height = 0.5
	tubo.radial_segments = 48
	tubo.rings = 1
	tubo.cap_top = false
	tubo.cap_bottom = false
	tubo.material = _parede
	var no := MeshInstance3D.new()
	no.mesh = tubo
	no.position.y = 0.25
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 3
	for i in range(GRAOS):
		_graos.append({"ang": sorteio.randf() * TAU, "r": sqrt(sorteio.randf()) * 0.92, "h": sorteio.randf_range(0.05, 0.5),
			"tam": sorteio.randf_range(0.01, 0.022)})


func andar(t: float, vida: float, _ativa: float) -> void:
	if canalizando:
		_canal(t, vida)
	else:
		_parado(t, vida)


func _canal(t: float, vida: float) -> void:
	var k := clampf(t / maxf(0.05, vida), 0.0, 1.0)
	for i in range(HORAS):
		var nasce := PECAS.salto((k * 1.25 - float(i) / HORAS) * 5.0) if k * 1.25 > float(i) / HORAS else 0.0
		_hora(i, FLUTUA + 0.03 * sin(t * 6.0 + i), nasce)
	_ponteiros(k * k * 3.0 * TAU, minf(1.0, k * 4.0))
	_poeira(t * 2.6 * k, k, k)
	_parede.set_shader_parameter("forca", 0.45 * k)
	_parede.set_shader_parameter("tempo", t)


func _parado(t: float, vida: float) -> void:
	var fim := clampf(1.0 - (vida - t) / VOLTA_S, 0.0, 1.0)   # 0 parado, 1 o tempo já voltou
	var cai := clampf(t / CRAVA_S, 0.0, 1.0)
	for i in range(HORAS):
		_hora(i, FLUTUA * (1.0 - cai * cai) + 0.9 * fim * fim, 1.0 - fim * fim)
	# travados tremendo: querem andar e não conseguem. No fim correm uma volta inteira.
	_ponteiros(0.035 * sin(t * 34.0) * (1.0 - fim) + TAU * fim * fim, 1.0 - fim * fim)
	_poeira(fim * 2.4, 1.0, 1.0 - fim)
	_parede.set_shader_parameter("forca", (0.75 + 0.5 * clampf(1.0 - t / 0.25, 0.0, 1.0)) * (1.0 - fim))
	_parede.set_shader_parameter("tempo", minf(t, 0.2) + fim * 0.6)   # a parede também congela


func _hora(i: int, altura: float, escala: float) -> void:
	var ang := TAU * i / HORAS - PI * 0.5
	var frente := 0.5 + 0.5 * sin(ang)   # +Z é o lado da câmera
	var alto := lerpf(ALTURA_FUNDO, ALTURA_FRENTE, frente) * (1.25 if i % 3 == 0 else 1.0) * maxf(0.001, escala)
	var fora := Vector3(cos(ang), 0.0, sin(ang))
	# lâmina virada para a câmera e um pouco aberta para fora
	var b := Basis(Vector3.UP.cross(fora).normalized(), 0.16).scaled(Vector3.ONE * alto)
	_horas.set_instance_transform(i, Transform3D(b, fora * 0.97 + Vector3.UP * (altura - 0.03)))


func _ponteiros(giro: float, escala: float) -> void:
	_maos.set_instance_transform(0, CUPULA.deitada(-PI * 0.5 + giro, 0.8 * escala, 0.07))
	_maos.set_instance_transform(1, CUPULA.deitada(-PI * 0.5 + 1.1 + giro / 3.0, 0.5 * escala, 0.1))


func _poeira(giro: float, sobe: float, escala: float) -> void:
	for i in range(GRAOS):
		var g: Dictionary = _graos[i]
		var a: float = g["ang"] + giro
		var b := Basis.from_euler(Vector3(a, a * 2.0, i)).scaled(Vector3.ONE * maxf(0.0001, float(g["tam"]) * escala))
		_areia.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * g["r"], float(g["h"]) * sobe, sin(a) * g["r"])))
