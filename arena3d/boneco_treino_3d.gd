extends Node3D
# BONECO DE PALHA DO DOJO: corpo dos dummies aliados e inimigos (o herói do simulador usa o
# modelo 3D dele). Só desenho: balança quando apanha e pinta alvo, faixa e lenço na cor do time.
# Quem cria e atualiza: arena3d/jogo_base.gd (_sincronizar_corpo). Regra: nucleo/dojo.gd.

const MADEIRA := Color(0.32, 0.18, 0.09)
const PALHA := Color(0.70, 0.47, 0.17)
const PALHA_ESCURA := Color(0.50, 0.32, 0.11)
const CORDA := Color(0.22, 0.13, 0.07)
const CREME := Color(0.80, 0.68, 0.48)

var _pivo: Node3D            # tudo acima da base: é o que balança
var _time_mat: StandardMaterial3D
var _mats: Array = []        # materiais que piscam no golpe
var _balanco := 0.0
var _vel := 0.0
var _flash_antes := 0.0


func _init() -> void:
	name = "BonecoTreino"
	_time_mat = _mat(Color.WHITE)
	_cil(self, 0.46, 0.52, 0.14, Vector3(0, 0.07, 0), _mat(MADEIRA))
	_cil(self, 0.30, 0.36, 0.10, Vector3(0, 0.19, 0), _mat(MADEIRA.lightened(0.12)))
	_pivo = Node3D.new()
	_pivo.position.y = 0.2
	add_child(_pivo)
	var madeira := _mat(MADEIRA)
	var palha := _mat(PALHA)
	var escura := _mat(PALHA_ESCURA)
	var corda := _mat(CORDA)
	_cil(_pivo, 0.075, 0.09, 0.7, Vector3(0, 0.3, 0), madeira)
	# saia de palha, tronco e ombros
	_cil(_pivo, 0.27, 0.40, 0.26, Vector3(0, 0.50, 0), escura)
	_cil(_pivo, 0.34, 0.27, 0.62, Vector3(0, 0.90, 0), palha)
	_esf(_pivo, Vector3(0.34, 0.16, 0.30), Vector3(0, 1.21, 0), palha)
	_cil(_pivo, 0.295, 0.29, 0.07, Vector3(0, 0.64, 0), corda)
	_cil(_pivo, 0.345, 0.34, 0.05, Vector3(0, 1.10, 0), corda)
	# braços: travessa de madeira com punhos de palha
	var travessa := _cil(_pivo, 0.055, 0.055, 1.36, Vector3(0, 1.12, 0), madeira)
	travessa.rotation.z = PI * 0.5
	for lado in [-1.0, 1.0]:
		var manga := _cil(_pivo, 0.12, 0.15, 0.30, Vector3(lado * 0.45, 1.12, 0), palha)
		manga.rotation.z = PI * 0.5
		var punho := _cil(_pivo, 0.13, 0.13, 0.06, Vector3(lado * 0.60, 1.12, 0), _time_mat)
		punho.rotation.z = PI * 0.5
	# cabeça de saco, lenço e topete
	_esf(_pivo, Vector3(0.24, 0.26, 0.24), Vector3(0, 1.52, 0), _mat(CREME.darkened(0.08)))
	_cil(_pivo, 0.20, 0.27, 0.10, Vector3(0, 1.31, 0), _time_mat)
	_cil(_pivo, 0.245, 0.25, 0.07, Vector3(0, 1.60, 0), _time_mat)
	_cil(_pivo, 0.02, 0.10, 0.20, Vector3(0, 1.84, 0), palha)
	for lado in [-1.0, 1.0]:
		_esf(_pivo, Vector3(0.035, 0.045, 0.02), Vector3(lado * 0.085, 1.50, 0.225), corda)
	# alvo no peito e nas costas (a frente do modelo é +Z)
	for frente in [1.0, -1.0]:
		var z := 0.0
		for anel in [[0.21, _time_mat], [0.145, _mat(CREME)], [0.075, _time_mat]]:
			var disco := _cil(_pivo, anel[0], anel[0], 0.03, Vector3(0, 0.90, frente * (0.315 + z)), anel[1])
			disco.rotation.x = PI * 0.5
			z += 0.012


func sincronizar(m, cor: Color, dt: float) -> void:
	_time_mat.albedo_color = cor.darkened(0.12)
	rotation.y = PI * 0.5 - m.f
	# mola: cada golpe novo dá um empurrão, que morre sozinho
	if m.flash > _flash_antes + 0.01:
		_vel = 5.0
	_flash_antes = m.flash
	_vel += (-90.0 * _balanco - 6.0 * _vel) * minf(dt, 0.033)
	_balanco = clampf(_balanco + _vel * minf(dt, 0.033), -0.5, 0.5)
	_pivo.rotation.x = -_balanco
	var brilho := Color.BLACK
	if m.flash > 0.0:
		brilho = Color(0.24, 0.18, 0.09) * smoothstep(0.0, 0.10, float(m.flash))
	elif m.frz > 0.0:
		brilho = Color(0.10, 0.32, 0.55)
	for mat in _mats:
		mat.emission = brilho


func _mat(cor: Color) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = cor
	mt.roughness = 0.95
	mt.emission_enabled = true
	mt.emission = Color.BLACK
	_mats.append(mt)
	return mt


func _cil(pai: Node3D, topo: float, base: float, alt: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = topo
	c.bottom_radius = base
	c.height = alt
	c.radial_segments = 18
	c.rings = 1
	return _peca(pai, c, pos, mat)


func _esf(pai: Node3D, raio: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 18
	e.rings = 9
	var mi := _peca(pai, e, pos, mat)
	mi.scale = raio
	return mi


func _peca(pai: Node3D, malha: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi
