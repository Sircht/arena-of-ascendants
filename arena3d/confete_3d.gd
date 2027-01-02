extends Node3D
# CONFETE E ESTRELAS da linha de skins Grand Circus, para qualquer herói. Só desenho, uma chamada para todos os papéis.
# Quem pede: camada {"tipo": "confete", "quantidade": n} numa receita de data/efeitos_skill/ (campos em docs/EFEITOS_SKILL.md).
# Cores: as mesmas de ferramentas/grand_circus/linha.py. Medidas em metros.

const PAPEL := preload("res://shaders/confete.gdshader")
const MAX := 140
const CORES := [Color("d81e26"), Color("2a48e0"), Color("ffcf5a"), Color("fff0d2"), Color("7a3ce8")]
const OURO := Color("ffd873")

var _mm: MultiMesh
var _vivos: Array = []      # {p, v, t, vida, giro, roda, eixo, tam, cor, estrela, sorte}


func _init() -> void:
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = quadro
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	var mat := ShaderMaterial.new()
	mat.shader = PAPEL
	var no := MultiMeshInstance3D.new()
	no.multimesh = _mm
	no.material_override = mat
	no.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


func vivos() -> int:
	return _vivos.size()


## Estouro de papel picado. c: quantidade, estrelas (fração que vira estrela de ouro), espalha_m, forca, altura_m.
func estourar(onde: Vector3, c: Dictionary, parte := 1.0) -> void:
	var n := ceili(float(c.get("quantidade", 10)) * parte)
	var forca := float(c.get("forca", 1.0))
	var perto := float(c.get("espalha_m", 0.3))
	for i in n:
		if _vivos.size() >= MAX:
			_vivos.pop_front()
		var a := TAU * (i + randf()) / n
		var rumo := Vector3(cos(a), 0, sin(a))
		var estrela := randf() < float(c.get("estrelas", 0.25))
		_vivos.append({"p": onde + rumo * perto * randf() + Vector3(0, float(c.get("altura_m", 1.0)) * randf_range(0.7, 1.3), 0),
			"v": (rumo * randf_range(1.2, 4.2) + Vector3(0, randf_range(2.4, 5.6), 0)) * forca, "t": 0.0, "vida": randf_range(0.8, 1.5),
			"giro": randf() * TAU, "roda": randf_range(5.0, 13.0), "eixo": Vector3(randf() - 0.5, randf() * 0.4, randf() - 0.5).normalized(),
			"tam": randf_range(0.26, 0.42) if estrela else randf_range(0.13, 0.22), "cor": OURO if estrela else CORES[randi() % CORES.size()],
			"estrela": 1.0 if estrela else 0.0, "sorte": randf() * TAU})


func passo(dt: float) -> void:
	if _vivos.is_empty() and _mm.visible_instance_count == 0:
		return
	_vivos = _vivos.filter(func(e): return e["t"] + dt < e["vida"])
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var n := 0
	for e in _vivos:
		e["t"] += dt
		var v: Vector3 = e["v"]
		var p: Vector3 = e["p"]
		v.y = maxf(v.y - 9.0 * dt, -1.5)            # sobe no estouro e desce planando
		v.x *= maxf(0.0, 1.0 - 2.6 * dt)
		v.z *= maxf(0.0, 1.0 - 2.6 * dt)
		p += v * dt + Vector3(sin(e["t"] * 6.0 + e["sorte"]), 0, cos(e["t"] * 5.0 + e["sorte"])) * 0.5 * dt
		if p.y > 0.06 or v.y > 0.0:
			e["giro"] += e["roda"] * dt
			e["p"] = p
			e["v"] = v
		var b: Basis
		if e["estrela"] > 0.5 and cam != null:      # a estrela olha para a câmera
			b = cam.global_basis.orthonormalized() * Basis(Vector3.BACK, e["giro"] * 0.25)
		else:
			b = Basis(e["eixo"], e["giro"]) * Basis(Vector3.RIGHT, 1.2)
		_mm.set_instance_transform(n, Transform3D(b.scaled(Vector3.ONE * float(e["tam"])), e["p"]))
		_mm.set_instance_color(n, e["cor"])
		_mm.set_instance_custom_data(n, Color(e["t"] / e["vida"], e["estrela"], 0.0, 0.0))
		n += 1
	_mm.visible_instance_count = n


func limpar() -> void:
	_vivos.clear()
	_mm.visible_instance_count = 0
