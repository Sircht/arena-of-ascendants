extends Node3D
## Só a skin mag/espectral chama este nó. GLB, rig, pose e estado da luta não são alterados.
const MATERIAL := preload("res://shaders/boreas_coveiro_material.gdshader")
const CONTORNO := preload("res://shaders/boreas_coveiro_contorno.gdshader")
const STATUS := preload("res://shaders/boreas_coveiro_status.gdshader")
const LANTERNA := preload("res://shaders/boreas_lanterna_almas.gdshader")
const MASCARA := preload("res://assets/mag/efeitos/mascara_ponta_capa.png")
const RASTRO := preload("res://arena3d/boreas_rastro_cajado.gd")
const PONTO := Vector3(.578, .873, 1.02)

var _enfeite: MeshInstance3D
var _rastro: MeshInstance3D
var _mascaras: Dictionary = {}


func montar(esq: Skeleton3D, malhas: Array) -> void:
	if esq == null:
		return
	for inst: MeshInstance3D in malhas:
		var tipo := 1 if str(inst.name) == "Boreas_tecido" else (2 if str(inst.name) == "Boreas_cajado" else 0)
		if tipo == 0 or inst.mesh == null:
			continue
		for s in range(inst.mesh.get_surface_count()):
			var base := inst.get_active_material(s) as StandardMaterial3D
			if base == null or (tipo == 2 and not base.resource_name.begins_with("Boreas_gelo")):
				continue
			var mat := _material(MATERIAL, tipo)
			mat.set_shader_parameter("pintura", base.albedo_texture)
			mat.set_shader_parameter("tinta", base.albedo_color)
			mat.set_shader_parameter("em_base", base.emission * base.emission_energy_multiplier if base.emission_enabled else Color.BLACK)
			mat.set_shader_parameter("rim_forca", base.rim)
			mat.set_shader_parameter("rim_tinta", base.rim_tint)
			mat.next_pass = _material(CONTORNO, tipo)
			inst.set_surface_override_material(s, mat)
			# Overlay por malha inteira, mas recorta os mesmos UVs do material base.
			if not _mascaras.has(inst):
				_mascaras[inst] = _material(STATUS, tipo)
	var osso := esq.find_bone("staff")
	if osso < 0:
		return
	var anexo := BoneAttachment3D.new()
	anexo.name = "CoveiroLanterna"
	anexo.bone_name = "staff"
	esq.add_child(anexo)
	var quad := QuadMesh.new()
	quad.size = Vector2(.79, .93)
	_enfeite = MeshInstance3D.new()
	_enfeite.name = "FilamentosEspectrais"
	_enfeite.mesh = quad
	_enfeite.material_override = _material(LANTERNA, 0)
	_enfeite.material_override.render_priority = 2
	_enfeite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_enfeite.position = esq.get_bone_global_rest(osso).affine_inverse() * PONTO
	_enfeite.extra_cull_margin = .4
	anexo.add_child(_enfeite)
	_rastro = RASTRO.new()
	_rastro.name = "RastroCajado"
	add_child(_rastro)
	visibility_changed.connect(_visibilidade)


static func _material(sh: Shader, tipo: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = sh
	if tipo > 0:
		mat.set_shader_parameter("tipo", tipo)
		mat.set_shader_parameter("mascara_ponta", MASCARA)
	return mat


func _visibilidade() -> void:
	if not is_visible_in_tree() and is_instance_valid(_rastro):
		_rastro.limpar()


func passo(andando: bool, ativo: bool, cam: Camera3D, dt: float, opacidade: float, camada: Material) -> void:
	if is_instance_valid(_enfeite):
		_enfeite.visible = ativo
		(_enfeite.material_override as ShaderMaterial).set_shader_parameter("forca", opacidade)
		_rastro.passo(_enfeite.global_position, andando and ativo, cam, dt, ativo, opacidade)
	# Igual ao piscar e à borda de armadura originais, mas sem fazer reaparecer os buracos/anéis.
	for inst: MeshInstance3D in _mascaras:
		var mat: ShaderMaterial = _mascaras[inst]
		if camada is StandardMaterial3D:
			mat.set_shader_parameter("cor", camada.albedo_color)
			mat.set_shader_parameter("contorno", false)
		elif camada is ShaderMaterial:
			mat.set_shader_parameter("cor", Color(1., .56, .04))
			mat.set_shader_parameter("forca", camada.get_shader_parameter("forca"))
			mat.set_shader_parameter("contorno", true)
		if inst.material_overlay != mat:
			inst.material_overlay = mat


func limpar() -> void:
	if is_instance_valid(_rastro):
		_rastro.limpar()
	if is_instance_valid(_enfeite):
		_enfeite.visible = false
	for inst: MeshInstance3D in _mascaras:
		for i in range(inst.mesh.get_surface_count()):
			var mat := inst.get_surface_override_material(i) as ShaderMaterial
			if mat != null and mat.shader == MATERIAL:
				mat.next_pass = null
	_mascaras.clear()
