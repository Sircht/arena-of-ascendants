extends Node3D
## Visual exclusivo de Anthares_Fogo. A lança metálica e o rig continuam intactos.
## Três fitas compartilhadas + um MultiMesh de brasas; não usa luzes, física ou rede.
const SHADER := preload("res://shaders/anthares_lamina_viva.gdshader")
const SEGMENTOS := 30
const LARGURA := 0.44
const MAX_BRASAS := 22
const COR_BRASA := Color(1.0, 0.33, 0.045)
const COR_QUENTE := Color(1.0, 0.90, 0.48)

static var _malha_fogo: ArrayMesh
static var _malha_brasa: ArrayMesh
static var _mat_brasa: StandardMaterial3D

var _sk: Skeleton3D
var _osso := -1
var _arma := -1
var _antiga: MeshInstance3D
var _chama: MeshInstance3D
var _mat: ShaderMaterial
var _brasas_no: MultiMeshInstance3D
var _brasas: MultiMesh
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _vida := PackedFloat32Array()
var _idade := PackedFloat32Array()
var _tamanho := PackedFloat32Array()
var _cursor := 0
var _spawn := 0.0
var _rng := RandomNumberGenerator.new()
var _tempo := 0.0
var _vigor := 0.0
var _nivel := 1.0
var _comprimento := 0.80
var _arrasto := Vector2.ZERO
var _ponta_ant := Vector3.ZERO
var _base_ant := Vector3.ZERO
var _tem_ant := false

func montar(sk: Skeleton3D, malhas: Array) -> bool:
	if sk == null:
		return false
	_osso = sk.find_bone("fogo")
	_arma = sk.find_bone("lanca")
	if _osso < 0 or _arma < 0:
		return false
	for mi in malhas:
		if mi is MeshInstance3D and String(mi.name).to_lower() == "anthares_fogo":
			_antiga = mi
			break
	if _antiga == null:
		return false # skins com outro rig ou malha continuam com o visual antigo.
	_sk = sk
	_antiga.hide()
	_antiga.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_recursos()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_chama = MeshInstance3D.new()
	_chama.name = "FitasDePlasma"
	_chama.mesh = _malha_fogo
	_chama.material_override = _mat
	_chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chama.custom_aabb = AABB(Vector3(-0.9, -2.8, -0.9), Vector3(1.8, 3.0, 1.8))
	_chama.hide()
	add_child(_chama)
	_brasas = MultiMesh.new()
	_brasas.transform_format = MultiMesh.TRANSFORM_3D
	_brasas.use_colors = true
	_brasas.mesh = _malha_brasa
	_brasas.instance_count = MAX_BRASAS
	_brasas.visible_instance_count = 0
	_brasas_no = MultiMeshInstance3D.new()
	_brasas_no.name = "BrasasSoltas"
	_brasas_no.multimesh = _brasas
	_brasas_no.material_override = _mat_brasa
	_brasas_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brasas_no.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
	add_child(_brasas_no)
	_brasas_no.top_level = true
	_pos.resize(MAX_BRASAS)
	_vel.resize(MAX_BRASAS)
	_vida.resize(MAX_BRASAS)
	_idade.resize(MAX_BRASAS)
	_tamanho.resize(MAX_BRASAS)
	_rng.seed = 41357 + get_instance_id() % 9001
	visibility_changed.connect(_ao_mudar_visibilidade)
	return true

static func _recursos() -> void:
	if _malha_fogo != null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Duas direções oblíquas completam a principal, evitando o desaparecimento de perfil.
	for plane in 3:
		var dir := Vector3(cos(float(plane) * PI / 3.0), 0, sin(float(plane) * PI / 3.0))
		var inicio := plane * (SEGMENTOS + 1) * 2
		for row in SEGMENTOS + 1:
			var s := float(row) / SEGMENTOS
			for side in 2:
				st.set_color(Color(float(plane) / 2.0, 0, 0, 1))
				st.set_uv(Vector2(float(side), s))
				st.add_vertex(dir * (float(side) * 2.0 - 1.0) * LARGURA - Vector3.UP * s)
		for row in SEGMENTOS:
			var b := inicio + row * 2
			for k in [0, 1, 2, 1, 3, 2]:
				st.add_index(b + k)
	_malha_fogo = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Uma brasa em forma de lasca, não uma bolinha ou quadrado de billboard.
	var ring := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for j in 4:
		var a: Vector3 = ring[j]
		var b: Vector3 = ring[(j + 1) % 4]
		for v in [Vector3.UP * 1.0, a, b, -Vector3.UP * 1.0, b, a]:
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	_malha_brasa = st.commit()
	_mat_brasa = StandardMaterial3D.new()
	_mat_brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_brasa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_brasa.vertex_color_use_as_albedo = true
	_mat_brasa.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_brasa.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

func _ao_mudar_visibilidade() -> void:
	if not is_visible_in_tree():
		_limpar_brasas()
		_tem_ant = false

func _limpar_brasas() -> void:
	_vida.fill(0.0)
	_spawn = 0.0
	_arrasto = Vector2.ZERO
	if _brasas != null:
		_brasas.visible_instance_count = 0

## dt acompanha o relógio visual do jogo. Sem animação em hitstop/congelamento.
## nivel vem da passiva (0..3); mostrar desliga a projeção fora do plano, na morte ou no debug.
func passo(dt: float, nivel: int, opacidade: float, mostrar: bool) -> void:
	if not is_instance_valid(_sk):
		return
	_antiga.hide()
	if not mostrar or not is_visible_in_tree() or opacidade <= 0.01:
		_chama.hide()
		_limpar_brasas()
		_tem_ant = false
		_vigor = 0.0
		_comprimento = 0.8
		return
	dt = clampf(dt, 0.0, 0.10)
	_tempo += dt
	var alvo := clampi(nivel, 0, 3)
	var k := 1.0 - exp(-dt * (16.0 if alvo > 0 else 9.0))
	_vigor = lerpf(_vigor, 1.0 if alvo > 0 else 0.0, k)
	if alvo > 0:
		_nivel = lerpf(_nivel, float(alvo), 1.0 - exp(-dt * 13.0))
		# Base do fogo a 0,94m do cabo. A geometria anterior tinha 1,18m,
		# alongada em 32% por nível. Conserva a ponta e a leitura de alcance.
		_comprimento = lerpf(_comprimento, 1.18 * (1.0 + 0.32 * float(alvo)), 1.0 - exp(-dt * 15.0))
	elif _vigor < 0.012:
		_comprimento = 0.80
		_vigor = 0.0
	_sk.force_update_all_bone_transforms()
	var f := _sk.global_transform * _sk.get_bone_global_pose(_osso)
	var a := _sk.global_transform * _sk.get_bone_global_pose(_arma)
	# A base é o osso fogo; a orientação da lança não usa a escala animada desse osso.
	global_transform = Transform3D(a.basis, f.origin)
	var ponta := global_transform * Vector3(0, -_comprimento, 0)
	var movimento := Vector3.ZERO
	if _tem_ant and dt > 0.0001:
		if f.origin.distance_to(_base_ant) > 2.5 or ponta.distance_to(_ponta_ant) > 3.5:
			_limpar_brasas() # respawn, teleporte ou mudança de plano
		else:
			movimento = ((ponta - _ponta_ant) / dt).limit_length(24.0)
	elif not _tem_ant:
		_arrasto = Vector2.ZERO
	_ponta_ant = ponta
	_base_ant = f.origin
	_tem_ant = true
	var v_local := a.basis.inverse() * movimento
	var arrasto_alvo := -Vector2(v_local.x, v_local.z) * 0.044
	arrasto_alvo = arrasto_alvo.limit_length(0.34)
	_arrasto = _arrasto.lerp(arrasto_alvo, 1.0 - exp(-dt * 12.0))
	_chama.visible = _vigor > 0.012
	if _chama.visible:
		_mat.set_shader_parameter("tempo", _tempo)
		_mat.set_shader_parameter("vigor", _vigor)
		_mat.set_shader_parameter("nivel", _nivel)
		_mat.set_shader_parameter("comprimento", _comprimento)
		_mat.set_shader_parameter("opacidade", opacidade)
		_mat.set_shader_parameter("arrasto", _arrasto)
		# Poucas brasas discretas ficam no mundo em vez de girar rigidamente junto da arma.
		if alvo > 0 and dt > 0.0:
			_spawn += dt * (9.0 + 4.0 * _nivel + minf(movimento.length() * 0.5, 11.0)) * _vigor
			while _spawn >= 1.0:
				_spawn -= 1.0
				_nascer(movimento)
	_passo_brasas(dt, f.origin, opacidade)

func _nascer(movimento: Vector3) -> void:
	var i := _cursor
	_cursor = (_cursor + 1) % MAX_BRASAS
	var u := _rng.randf_range(0.17, 0.93)
	var phi := _rng.randf_range(0.0, TAU)
	var lado := Vector3(cos(phi), 0, sin(phi))
	_pos[i] = global_transform * (Vector3(0, -u * _comprimento, 0) + lado * _rng.randf_range(0.06, 0.19))
	_vel[i] = global_basis.orthonormalized() * (lado * _rng.randf_range(0.25, 0.7) + Vector3.UP * _rng.randf_range(0.35, 0.95))
	_vel[i] += Vector3.UP * _rng.randf_range(0.5, 1.05) + movimento * 0.10
	_vel[i] = _vel[i].limit_length(3.3)
	_vida[i] = _rng.randf_range(0.22, 0.53)
	_idade[i] = 0.0
	_tamanho[i] = _rng.randf_range(0.017, 0.033) * global_basis.get_scale().length() / sqrt(3.0)

func _passo_brasas(dt: float, origem: Vector3, opacidade: float) -> void:
	_brasas_no.global_transform = Transform3D(Basis.IDENTITY, origem)
	var usadas := 0
	for i in MAX_BRASAS:
		if _vida[i] <= 0.0:
			continue
		_idade[i] += dt
		var u := _idade[i] / _vida[i]
		if u >= 1.0:
			_vida[i] = 0.0
			continue
		_vel[i] += Vector3.UP * 0.85 * dt
		_vel[i] *= exp(-1.8 * dt)
		_pos[i] += _vel[i] * dt
		var dir := _vel[i].normalized()
		if dir.is_zero_approx():
			dir = Vector3.UP
		var lado := dir.cross(Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.95 else Vector3.UP).normalized()
		var z := lado.cross(dir).normalized()
		var s := _tamanho[i] * (1.0 - 0.72 * u)
		var ext := s * (1.9 + minf(_vel[i].length(), 2.1))
		var basis := Basis(lado * s, dir * ext, z * s)
		_brasas.set_instance_transform(usadas, Transform3D(basis, _pos[i] - origem))
		var cor := COR_QUENTE.lerp(COR_BRASA, smoothstep(0.1, 0.8, u))
		cor.a = (1.0 - smoothstep(0.25, 1.0, u)) * smoothstep(0.0, 0.09, u) * opacidade
		_brasas.set_instance_color(usadas, cor)
		usadas += 1
	_brasas.visible_instance_count = usadas
