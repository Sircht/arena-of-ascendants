extends Node3D
# ULT DO BOREAS (Zero Absoluto): chão congelado, nevasca girando e cristais 3D na borda.
# Só desenho: não dá dano. 1 unidade = o raio da zona (quem escala é a receita mag/r).
# arena3d/vfx_camadas_3d.gd chama andar() a cada quadro com o tempo da luta, então pausa e
# câmera lenta valem aqui, e a duração vem sempre do balance.json.

const CRISTAL := preload("res://assets/mag/efeitos/cristal_gelo.gd")   # cores do gelo ficam lá

# --- mude aqui ---
const CRISTAIS := 22            # pontas grandes em volta da zona
const LASCAS_POR_CRISTAL := 2   # pontas pequenas ao pé de cada uma
const ALTURA_FUNDO := 0.36      # altura atrás (em raios)
const ALTURA_FRENTE := 0.2     # mais baixo na frente, para não esconder quem está dentro
const NASCE_S := 0.4            # a borda inteira sobe neste tempo, em volta
const FLOCOS := 46

var _chao: ShaderMaterial
var _ventos: Array = []
var _gelo: MultiMesh
var _neve: MultiMesh
var _pontas: Array = []   # {pos, base, alto, largo, atraso}
var _flocos: Array = []   # {ang, r, h, vel, tam}
var _em_pe := 0


func _init() -> void:
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 7   # sempre o mesmo desenho: igual em todos os PCs
	_criar_chao()
	_criar_vento()
	_criar_cristais(sorteio)
	_criar_flocos(sorteio)


func cristais_em_pe() -> int:
	return _em_pe


# t: segundos desde o começo da ult; vida: quando a zona acaba; ativa: quando ela começa a machucar
func andar(t: float, vida: float, ativa: float) -> void:
	var fim := clampf((vida - t) / 0.35, 0.0, 1.0)            # 1 durante a zona, cai a 0 no final
	var desde := t - ativa
	var forte := smoothstep(-0.1, 0.5, desde)
	_chao.set_shader_parameter("tempo", t)
	_chao.set_shader_parameter("abre", 1.0 - pow(1.0 - clampf(t / maxf(0.05, ativa), 0.0, 1.0), 2.0))
	_chao.set_shader_parameter("vento", lerpf(0.35, 1.0, forte))
	_chao.set_shader_parameter("brilho", 0.6 * clampf(1.0 - absf(desde) / 0.22, 0.0, 1.0) + 0.6 * (1.0 - fim))
	for v in _ventos:
		v.set_shader_parameter("tempo", t)
		v.set_shader_parameter("forca", forte * minf(1.0, fim * 1.5))
	_em_pe = 0
	for i in range(_pontas.size()):
		var c: Dictionary = _pontas[i]
		var k := clampf((desde - float(c["atraso"])) / 0.22, 0.0, 1.0)
		var s := 0.0
		if k > 0.0:
			_em_pe += 1
			s = 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)   # passa do ponto e assenta
			s *= 1.0 + 0.14 * (1.0 - fim)                                  # incha antes de estourar
		var b: Basis = c["base"]
		b = b.scaled_local(Vector3(c["largo"], c["alto"], c["largo"]) * maxf(0.0001, s))
		_gelo.set_instance_transform(i, Transform3D(b, c["pos"]))
	for i in range(_flocos.size()):
		var f: Dictionary = _flocos[i]
		var a: float = f["ang"] + t * float(f["vel"])
		var h := fposmod(float(f["h"]) - t * 0.16, 0.5)
		var tam: float = float(f["tam"]) * forte * fim * minf(1.0, h * 12.0)
		var giro := Basis.from_euler(Vector3(a * 2.0, a * 3.0, 0.0)).scaled(Vector3.ONE * maxf(0.0001, tam))
		_neve.set_instance_transform(i, Transform3D(giro, Vector3(cos(a) * f["r"], h, sin(a) * f["r"])))


func _criar_chao() -> void:
	_chao = ShaderMaterial.new()
	_chao.shader = preload("res://shaders/chao_nevasca.gdshader")
	_chao.set_shader_parameter("rachadura", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Voronoi_Tile.png"))
	_chao.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.1, 2.1)
	plano.material = _chao
	_por(plano, 0.035)


func _criar_vento() -> void:
	# [raio de baixo, raio de cima, altura, centro, velocidade]
	for v in [[0.88, 0.96, 0.24, 0.17, 0.42], [0.55, 0.66, 0.2, 0.24, 0.6]]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/vento_nevasca.gdshader")
		mat.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
		mat.set_shader_parameter("velocidade", v[4])
		mat.set_shader_parameter("semente", float(v[0]))
		mat.render_priority = 1
		var tubo := CylinderMesh.new()
		tubo.bottom_radius = v[0]
		tubo.top_radius = v[1]
		tubo.height = v[2]
		tubo.radial_segments = 40
		tubo.rings = 1
		tubo.cap_top = false
		tubo.cap_bottom = false
		tubo.material = mat
		_por(tubo, v[3])
		_ventos.append(mat)


func _criar_cristais(sorteio: RandomNumberGenerator) -> void:
	for i in range(CRISTAIS):
		var ang := TAU * (i + sorteio.randf_range(-0.22, 0.22)) / CRISTAIS
		var frente := 0.5 + 0.5 * sin(ang)   # +Z é o lado da câmera
		var alto := lerpf(ALTURA_FUNDO, ALTURA_FRENTE, frente) * sorteio.randf_range(0.75, 1.2)
		var atraso := NASCE_S * float(i) / CRISTAIS * 0.55
		_ponta(ang, 0.97, alto, alto * 0.42, sorteio.randf_range(0.22, 0.42), 0.0, atraso, sorteio)
		for j in range(LASCAS_POR_CRISTAL):
			var lado := -1.0 if j == 0 else 1.0
			_ponta(ang + lado * sorteio.randf_range(0.055, 0.1), sorteio.randf_range(0.93, 1.02), alto * sorteio.randf_range(0.35, 0.6),
				alto * 0.27, sorteio.randf_range(0.3, 0.6), lado * 0.4, atraso + 0.07, sorteio)
	_gelo = _varios(CRISTAL.malha(CRISTAL.material_liso(), 0.075), _pontas.size())


func _ponta(ang: float, r: float, alto: float, largo: float, inclina: float, lado: float, atraso: float, sorteio: RandomNumberGenerator) -> void:
	var fora := Vector3(cos(ang), 0.0, sin(ang))
	var eixo := Vector3.UP.cross(fora).normalized()
	var b := Basis(fora, -lado) * Basis(eixo, inclina) * Basis(Vector3.UP, sorteio.randf() * TAU)
	_pontas.append({"pos": fora * r, "base": b, "alto": alto, "largo": largo, "atraso": atraso})


func _criar_flocos(sorteio: RandomNumberGenerator) -> void:
	for i in range(FLOCOS):
		var r := sqrt(sorteio.randf_range(0.04, 0.9))
		_flocos.append({"ang": sorteio.randf() * TAU, "r": r, "h": sorteio.randf() * 0.5,
			"vel": -lerpf(2.6, 1.3, r), "tam": sorteio.randf_range(0.012, 0.026)})
	var floco := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("f2fdff")
	floco.material = mat
	_neve = _varios(floco, FLOCOS)


func _varios(malha: Mesh, quantos: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = quantos
	mm.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 0.9, 2.4))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return mm


func _por(malha: Mesh, altura: float) -> void:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position.y = altura
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
