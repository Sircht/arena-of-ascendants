extends Node3D
# JARDIM DO MORI: lírios que nascem em volta (Q) e, na ult, velas acesas e a cúpula de luz.
# Só desenho: não cura nem fere. 1 unidade = o raio da zona (quem escala é a receita mori/q e mori/r).
# arena3d/vfx_camadas_3d.gd chama andar() a cada quadro com o tempo da luta, então pausa e câmera lenta valem
# aqui, e a duração vem sempre do balance.json.

# Skin Grand Circus (jardim_circo.tscn e vigilia_circo.tscn, circo = true): cataventos no lugar dos lírios, pedestais de
# picadeiro com lâmpada no lugar das velas, lona listrada no lugar da redoma e acrobatas fantasmas voando em volta.

const PECAS := preload("res://assets/mori/efeitos/pecas_jardim.gd")

# --- mude na cena (jardim.tscn e vigilia.tscn) ---
@export var raio_m := 5.0          # raio da zona em metros: mantém flor e vela do tamanho certo
@export var na_borda := 26         # lírios do contorno: é ele que diz onde a zona acaba
@export var no_meio := 16          # lírios soltos por dentro
@export var velas := 0
@export var cupula := false
@export var nasce_s := 0.35        # a borda inteira abre neste tempo, em volta

@export var circo := false         # peças da skin Grand Circus
@export var acrobatas := 0         # fantasmas que voam em volta (assets/mori/efeitos/fantasmas.gd)

const ALIADO := Color(1.0, 0.80, 0.48)
const INIMIGO := Color(1.0, 0.36, 0.26)
const AZUL_LONA := Color(0.16, 0.30, 0.95)     # as mesmas cores de time da lona do Tekton
const VERMELHO_LONA := Color(1.0, 0.16, 0.12)

var _chao := ShaderMaterial.new()
var _teto: ShaderMaterial
var _grupos: Array = []            # {mm, itens: [{pos, giro, tam, atraso, fase}]}
var _halos: MultiMesh
var _voam: Node3D


func _ready() -> void:
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 11   # sempre o mesmo desenho: igual em todos os PCs
	_chao.shader = preload("res://shaders/jardim_chao.gdshader")
	_chao.set_shader_parameter("ruido", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Perlin_Tile.png"))
	_chao.set_shader_parameter("circo", 1.0 if circo else 0.0)
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.2, 2.2)
	_por(plano, _chao, 0.03)
	var flores: Array = []
	for i in na_borda:
		var a := TAU * (i + sorteio.randf_range(-0.22, 0.22)) / na_borda
		flores.append(_item(sorteio, a, sorteio.randf_range(0.90, 0.985), sorteio.randf_range(0.95, 1.35), 0.0))
	for i in no_meio:
		flores.append(_item(sorteio, sorteio.randf() * TAU, sqrt(sorteio.randf_range(0.12, 0.70)), sorteio.randf_range(0.55, 0.85), 0.25))
	_grupos.append(_grupo(PECAS.catavento() if circo else PECAS.lirio(), flores))
	if velas > 0:
		var acesas: Array = []
		for i in velas:
			var it := _item(sorteio, TAU * (i + 0.5) / velas, 0.93, 1.25, 0.05)
			acesas.append(it)
			var par := it.duplicate()                    # uma menor encostada: vela nunca anda sozinha
			par["pos"] = (it["pos"] as Vector3) + Vector3(0.30, 0, 0.12).rotated(Vector3.UP, sorteio.randf() * TAU) / raio_m
			par["tam"] = float(it["tam"]) * 0.62
			acesas.append(par)
		_grupos.append(_grupo(PECAS.pedestal() if circo else PECAS.vela(), acesas))
		_criar_halos(acesas.size())
	if cupula:
		_teto = ShaderMaterial.new()
		_teto.shader = preload("res://shaders/lona_circo.gdshader") if circo else preload("res://shaders/cupula_vela.gdshader")
		var esfera := SphereMesh.new()
		esfera.radius = 1.0
		esfera.height = 1.0
		esfera.is_hemisphere = true
		esfera.radial_segments = 40
		esfera.rings = 10
		_por(esfera, _teto, 0.0).scale.y = 0.62
	if acrobatas > 0:
		_voam = preload("res://assets/mori/efeitos/fantasmas.gd").new()
		_voam.quantos = acrobatas
		_voam.raio = 0.70
		_voam.altura = 2.5 / raio_m
		_voam.tamanho = 3.6 / raio_m
		add_child(_voam)
	inimigo(false)


func inimigo(sim: bool) -> void:
	_chao.set_shader_parameter("borda", INIMIGO if sim else ALIADO)
	if _teto != null and circo:
		_teto.set_shader_parameter("cor", VERMELHO_LONA if sim else AZUL_LONA)
	elif _teto != null:
		_teto.set_shader_parameter("cor", INIMIGO.lerp(ALIADO, 0.45) if sim else ALIADO)


func _item(s: RandomNumberGenerator, a: float, r: float, tam: float, atraso: float) -> Dictionary:
	return {"pos": Vector3(cos(a) * r, 0, sin(a) * r), "giro": s.randf_range(-0.9, 0.9), "tam": tam,
		"atraso": atraso + nasce_s * fposmod(a / TAU + 0.25, 1.0), "fase": s.randf() * TAU}


func _por(malha: Mesh, mat: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _multi(malha: Mesh, n: int, cores: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cores
	mm.mesh = malha
	mm.instance_count = n
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 1.0, 2.4))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return mm


func _grupo(malha: Mesh, itens: Array) -> Dictionary:
	return {"mm": _multi(malha, itens.size(), false), "itens": itens}


func _criar_halos(n: int) -> void:
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/halo_cristal.gdshader")
	quadro.material = mat
	_halos = _multi(quadro, n, true)


# t: segundos desde que a cena nasceu; vida: quando a zona acaba; ativa: quando ela começa a valer
func andar(t: float, vida: float, ativa: float) -> void:
	var fim := clampf((vida - t) / 0.4, 0.0, 1.0)      # 1 durante a zona, cai a 0 no final
	var desde := t - ativa * 0.55                       # começa a brotar antes de valer, inteiro na hora certa
	_chao.set_shader_parameter("tempo", t)
	_chao.set_shader_parameter("abre", 1.0 - pow(1.0 - clampf(t / maxf(0.05, ativa), 0.0, 1.0), 2.0))
	_chao.set_shader_parameter("forca", fim)
	if _teto != null:
		_teto.set_shader_parameter("tempo", t)
		_teto.set_shader_parameter("forca", smoothstep(0.0, 0.35, t - ativa) * fim)
	if _voam != null:
		_voam.andar(t - ativa * 0.5, vida - ativa * 0.5, 0.0)
	for g in _grupos:
		var mm: MultiMesh = g["mm"]
		var itens: Array = g["itens"]
		for i in itens.size():
			var it: Dictionary = itens[i]
			var k := clampf((desde - float(it["atraso"])) / 0.28, 0.0, 1.0)
			var s := (1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)) * fim if k > 0.0 else 0.0
			var balanco := 0.07 * sin(t * 2.1 + float(it["fase"])) if mm != null and i < itens.size() and g == _grupos[0] else 0.0
			var b := Basis.from_euler(Vector3(0.0, float(it["giro"]), balanco)).scaled(Vector3.ONE * maxf(0.0001, s * float(it["tam"]) / raio_m))
			mm.set_instance_transform(i, Transform3D(b, it["pos"]))
			if _halos != null and g == _grupos[1]:
				var treme := 1.0 + 0.10 * sin(t * 9.0 + float(it["fase"]) * 3.0)
				var alto := 0.55 * s * float(it["tam"]) / raio_m
				_halos.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.0001, 1.05 * s * treme * float(it["tam"]) / raio_m)), (it["pos"] as Vector3) + Vector3(0, alto, 0)))
				_halos.set_instance_color(i, Color(1.0, 0.68, 0.30, 0.55 * minf(1.0, s)))
