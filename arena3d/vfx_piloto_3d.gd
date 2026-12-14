extends Node3D
# Piloto VFX 3D com máscaras dos pacotes Unreal liberados por Christopher.
# Só entram texturas convertidas e incorporadas ao jogo, nunca o pacote bruto.
# Leitura BAPBAP: forma grande, cor saturada, núcleo quase branco, vida curta.

const SHADER := preload("res://shaders/vfx_mascara_idade.gdshader")
const DIR := "res://assets/vfx/unreal_licenciado/"
const DIR_ATLAS := "res://assets/vfx/atlas_codex/"
const DIR_FLIP := "res://assets/vfx/niagara_p0/"
# Lote de 28 texturas VFX (fonte do Unreal, 14/12). Entram POR CIMA das camadas de antes, só nos
# efeitos genéricos (corte, onda, impacto, fumaça, anel, rastro); o atlas Codex das 30 skills não muda.
# Desligar: UE_FONTE_LIGADO = false.
const DIR_UE := "res://assets/vfx/ue_fonte/"
const UE_FONTE_LIGADO := true
var _efeitos: Array = []
var _tex := {}


func _textura(nome: String, dir: String = DIR) -> Texture2D:
	var chave := dir + nome
	if not _tex.has(chave):
		_tex[chave] = load(dir + nome + ".png")
	return _tex[chave]


func _quad(nome: String, tamanho: Vector2, cor: Color, vida: float, grade := Vector2.ONE, quadros := 1.0, varredura := false, dir: String = DIR, colorido := false, fade := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tamanho
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mascara", _textura(nome, dir))
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("grade", grade)
	mat.set_shader_parameter("quadros", quadros)
	mat.set_shader_parameter("varredura", 1.0 if varredura else 0.0)
	mat.set_shader_parameter("colorido", 1.0 if colorido else 0.0)
	mat.set_shader_parameter("fade", 1.0 if fade else 0.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_efeitos.append({"no": mi, "mat": mat, "t": 0.0, "vida": vida, "escala0": Vector3.ONE, "escala1": Vector3.ONE})
	return mi


func _particulas(pos: Vector3, cor: Color, n: int, velocidade: float, vida: float, tamanho: float) -> void:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = 0.92
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 72.0
	pm.initial_velocity_min = velocidade * 0.45
	pm.initial_velocity_max = velocidade
	pm.gravity = Vector3(0, -5.5, 0)
	pm.damping_min = 1.5
	pm.damping_max = 3.0
	pm.scale_min = tamanho * 0.6
	pm.scale_max = tamanho
	pm.color = cor
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	q.orientation = PlaneMesh.FACE_Z
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _textura("brilho_mascara")
	mat.albedo_color = cor
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = mat
	p.draw_pass_1 = q
	p.position = pos
	add_child(p)
	p.emitting = true
	_efeitos.append({"no": p, "mat": null, "t": 0.0, "vida": vida + 0.25, "escala0": Vector3.ONE, "escala1": Vector3.ONE})


# Atlas Codex: plano no chao, 8x8 quadros, cor propria, mira para +X girada pelo angulo.
func atlas(nome: String, pos: Vector3, angulo: float, lado_m: float, vida: float) -> void:
	if nome == "":
		return
	var lado := clampf(lado_m, 3.0, 18.0)
	var mi := _quad(nome, Vector2(lado, lado), Color(1, 1, 1, 0.95), maxf(vida, 0.15), Vector2(8, 8), 64.0, false, DIR_ATLAS, true, false)
	mi.position = pos + Vector3(0, 0.22, 0)
	mi.rotation_degrees = Vector3(-90.0, 0.0, -rad_to_deg(angulo))


# Flipbook Niagara P0 do Chat: grade 4x4 em cinza, tingido pela cor da skill.
func _flip(nome: String, pos: Vector3, tamanho: Vector2, cor: Color, vida: float, rot: Vector3) -> void:
	var mi := _quad(nome, tamanho, cor, vida, Vector2(4, 4), 16.0, false, DIR_FLIP)
	mi.position = pos
	mi.rotation_degrees = rot


# Flipbook do lote ue_fonte: grade 4 x 2 (8 quadros), branco com alfa, tingido pela cor da skill.
func _ue_flip(nome: String, pos: Vector3, tamanho: Vector2, cor: Color, vida: float, rot: Vector3, grade := Vector2(4, 2), quadros := 8.0) -> void:
	if not UE_FONTE_LIGADO or not ResourceLoader.exists(DIR_UE + nome + ".png"):
		return
	var mi := _quad(nome, tamanho, cor, vida, grade, quadros, false, DIR_UE)
	mi.position = pos
	mi.rotation_degrees = rot


# Valeron: slash nasce na frente da lâmina e varre o arco, trilha atrás.
func slash_valeron(pos: Vector3, angulo: float, grande: bool) -> void:
	var dir := Vector3(cos(angulo), 0, sin(angulo))
	var cor := Color(1.0, 0.32, 0.08, 0.96)
	var tam := Vector2(5.4, 3.0) if grande else Vector2(4.4, 2.4)
	var mi := _quad("valeron_slash", tam, cor, 0.34 if grande else 0.27, Vector2.ONE, 1.0, true)
	mi.position = pos + dir * 1.15 + Vector3(0, 1.15, 0)
	mi.rotation_degrees = Vector3(-75.0, -rad_to_deg(angulo), -18.0)   # plano do slash de frente para a câmera de 75 graus
	var trilha := _quad("valeron_trilha", tam * Vector2(1.05, 0.62), Color(1.0, 0.62, 0.12, 0.72), 0.42, Vector2.ONE, 1.0, true)
	trilha.position = pos + dir * 0.95 + Vector3(0, 1.02, 0)
	trilha.rotation = mi.rotation + Vector3(0, 0, deg_to_rad(9.0))
	_flip("flipbook_energia", pos + dir * 1.5 + Vector3(0, 1.1, 0), tam * 0.9, Color(1.0, 0.5, 0.12, 0.85), 0.4, Vector3(-75.0, -rad_to_deg(angulo), 0.0))
	_ue_flip("FB_VFX_Corte_Arco", pos + dir * 1.25 + Vector3(0, 1.12, 0), tam * 0.85, Color(1.0, 0.6, 0.2, 0.8), 0.3, Vector3(-75.0, -rad_to_deg(angulo), 0.0))
	_particulas(pos + dir * 1.7 + Vector3(0, 0.9, 0), Color(1, 0.55, 0.15), 18 if grande else 12, 4.2, 0.38, 1.0)


# Brom: shockwave no chão, rachadura acesa que fica um pouco mais.
func shockwave_brom(pos: Vector3, raio_m: float) -> void:
	var d := maxf(2.5, raio_m * 1.72)
	var onda := _quad("brom_shockwave", Vector2(d, d), Color(1.0, 0.42, 0.08, 0.78), 0.48)
	onda.position = pos + Vector3(0, 0.08, 0)
	onda.rotation_degrees = Vector3(-90, 0, randf() * 360.0)
	_efeitos[-1]["escala0"] = Vector3(0.35, 0.35, 0.35)
	_efeitos[-1]["escala1"] = Vector3.ONE
	_flip("flipbook_onda", pos + Vector3(0, 0.12, 0), Vector2(d, d), Color(1.0, 0.55, 0.15, 0.8), 0.55, Vector3(-90, 0, 0))
	_ue_flip("FB_VFX_Onda_Choque_Chao", pos + Vector3(0, 0.14, 0), Vector2(d, d) * 1.1, Color(1.0, 0.66, 0.25, 0.7), 0.5, Vector3(-90, 0, 0))
	var rachadura := _quad("brom_rachadura", Vector2(d * 0.92, d * 0.92), Color(0.85, 0.28, 0.04, 0.82), 1.15)
	rachadura.position = pos + Vector3(0, 0.055, 0)
	rachadura.rotation_degrees = Vector3(-90, 0, randf() * 360.0)
	_particulas(pos + Vector3(0, 0.25, 0), Color(1, 0.62, 0.2), 30, 5.2, 0.55, 1.25)


# Brom básico: arco pesado do martelo. Segundo golpe e Colosso racham o chão.
func martelada_brom(pos: Vector3, angulo: float, grande: bool) -> void:
	var dir := Vector3(cos(angulo), 0, sin(angulo))
	var cor := Color(1.0, 0.22, 0.06, 0.96) if grande else Color(1.0, 0.48, 0.1, 0.92)
	var tam := Vector2(5.8, 3.4) if grande else Vector2(4.7, 2.7)
	var arco := _quad("valeron_slash", tam, cor, 0.36 if grande else 0.28, Vector2.ONE, 1.0, true)
	arco.position = pos + dir * 1.35 + Vector3(0, 1.05, 0)
	arco.rotation_degrees = Vector3(-73.0, -rad_to_deg(angulo), 24.0)
	var trilha := _quad("valeron_trilha", tam * Vector2(1.02, 0.58), Color(1.0, 0.66, 0.14, 0.7), 0.44, Vector2.ONE, 1.0, true)
	trilha.position = pos + dir * 1.15 + Vector3(0, 0.92, 0)
	trilha.rotation = arco.rotation + Vector3(0, 0, deg_to_rad(-10.0))
	if grande:
		shockwave_brom(pos + dir * 1.55, 3.4)
	_particulas(pos + dir * 1.9 + Vector3(0, 0.65, 0), Color(1, 0.52, 0.14), 26 if grande else 15, 5.0, 0.48, 1.2)


# Brom E: Rugido comunica área de lentidão e cura, sem fingir barreira.
func rugido_brom(pos: Vector3, raio_m: float) -> void:
	var d := maxf(4.0, raio_m * 1.72)
	var onda := _quad("brom_shockwave", Vector2(d, d), Color(1.0, 0.58, 0.12, 0.72), 0.62)
	onda.position = pos + Vector3(0, 0.1, 0)
	onda.rotation_degrees = Vector3(-90, 0, randf() * 360.0)
	_efeitos[-1]["escala0"] = Vector3(0.22, 0.22, 0.22)
	_efeitos[-1]["escala1"] = Vector3.ONE
	var aura := _quad("valeron_trilha", Vector2(3.4, 4.6), Color(1.0, 0.34, 0.08, 0.58), 0.72, Vector2.ONE, 1.0, true)
	aura.position = pos + Vector3(0, 1.55, 0)
	aura.rotation_degrees = Vector3(-50, 0, -90)
	_ue_flip("T_VFX_Mascara_Anel", pos + Vector3(0, 0.13, 0), Vector2(d, d), Color(1.0, 0.7, 0.3, 0.65), 0.6, Vector3(-90, 0, 0), Vector2.ONE, 1.0)
	_particulas(pos + Vector3(0, 0.8, 0), Color(1, 0.72, 0.24), 34, 4.4, 0.72, 1.25)


# Brom R: impacto da transformação, explosão do Drive mais onda e rachadura.
func colosso_brom(pos: Vector3, raio_m: float) -> void:
	explosao(pos, Color(1.0, 0.3, 0.06, 0.98), raio_m)
	shockwave_brom(pos, raio_m * 1.08)
	var coluna := _quad("valeron_trilha", Vector2(4.8, 6.4), Color(1.0, 0.24, 0.05, 0.72), 0.9, Vector2.ONE, 1.0, true)
	coluna.position = pos + Vector3(0, 2.15, 0)
	coluna.rotation_degrees = Vector3(-50, 0, -90)
	_particulas(pos + Vector3(0, 1.1, 0), Color(1, 0.42, 0.1), 52, 7.2, 0.82, 1.55)


# Brom Shift: Avalanche deixa rastro de fogo e pedra atrás do ombro.
func avalanche_brom(pos: Vector3, angulo: float) -> void:
	var dir := Vector3(cos(angulo), 0, sin(angulo))
	for i in range(3):
		var rastro := _quad("valeron_trilha", Vector2(3.8 - i * 0.55, 1.55), Color(1.0, 0.42, 0.08, 0.66 - i * 0.14), 0.42 + i * 0.08, Vector2.ONE, 1.0, true)
		rastro.position = pos - dir * (0.55 + i * 0.72) + Vector3(0, 0.62, 0)
		rastro.rotation_degrees = Vector3(-62.0, -rad_to_deg(angulo), 0.0)
	_ue_flip("T_VFX_Faixa_Rastro", pos - dir * 1.2 + Vector3(0, 0.5, 0), Vector2(4.2, 1.0), Color(1.0, 0.5, 0.15, 0.6), 0.45, Vector3(-62.0, -rad_to_deg(angulo), 0.0), Vector2.ONE, 1.0)
	_particulas(pos + Vector3(0, 0.55, 0), Color(1, 0.58, 0.16), 24, 4.8, 0.5, 1.15)


# Explosão de ult e Eclipse: flipbook 4x4 recolorido, cauda curta.
func explosao(pos: Vector3, cor: Color, raio_m: float) -> void:
	var d := maxf(3.2, raio_m * 1.62)
	var mi := _quad("explosao_flipbook", Vector2(d, d), cor, 0.62, Vector2(4, 4), 16.0)
	mi.position = pos + Vector3(0, d * 0.28, 0)
	# Billboard simples voltado para a câmera alta do Arena.
	mi.rotation_degrees = Vector3(-50, 0, 0)
	_efeitos[-1]["escala0"] = Vector3(0.72, 0.72, 0.72)
	_efeitos[-1]["escala1"] = Vector3(1.12, 1.12, 1.12)
	_flip("flipbook_explosao", pos + Vector3(0, d * 0.3, 0), Vector2(d, d), Color(cor, 0.9), 0.7, Vector3(-50, 0, 0))
	_ue_flip("FB_VFX_Impacto_Estouro", pos + Vector3(0, d * 0.3, 0), Vector2(d, d) * 0.8, Color(cor.lightened(0.3), 0.85), 0.4, Vector3(-50, 0, 0))
	_ue_flip("FB_VFX_Fumaca_Puff", pos + Vector3(0, d * 0.22, 0), Vector2(d, d) * 0.9, Color(0.55, 0.5, 0.48, 0.45), 0.9, Vector3(-50, 0, 0))
	_particulas(pos + Vector3(0, 0.7, 0), cor.lightened(0.25), 36, 6.0, 0.65, 1.35)


func _process(dt: float) -> void:
	for e in _efeitos:
		e["t"] += dt
		var k: float = clampf(e["t"] / e["vida"], 0.0, 1.0)
		if e["mat"] != null:
			e["mat"].set_shader_parameter("idade", k)
		var no: Node3D = e["no"]
		no.scale = e["escala0"].lerp(e["escala1"], sqrt(k))
	_efeitos = _efeitos.filter(func(e):
		if e["t"] >= e["vida"]:
			e["no"].queue_free()
			return false
		return true)
