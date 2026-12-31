extends Node3D
# Piloto VFX 3D com máscaras dos pacotes Unreal liberados por Christopher.
# Só entram texturas convertidas e incorporadas ao jogo, nunca o pacote bruto.
# Leitura: forma grande, cor saturada, núcleo quase branco, vida curta.

const SHADER := preload("res://shaders/vfx_mascara_idade.gdshader")
const SHADER_SLASH := preload("res://shaders/slash_espada.gdshader")
const CFG_SLASH := "res://data/slash_espada.json"
# Magnus V5 (PR 426, 31/12/2026): kit completo ligado nos eventos reais.
# Impacto com fissura magmatica, detritos e brasas MultiMesh, ondas de
# pressao, rugido, avalanche e brasa de corpo. Limite de impactos
# simultaneos para partida cheia nao estourar geometria nem overdraw.
const MAGNUS_IMPACTO := preload("res://assets/brom/efeitos/v5/impacto_terreno.tscn")
const MAGNUS_KIT := preload("res://assets/brom/efeitos/v5/kit_secundarios.tscn")
const MAGNUS_V5_MAX := 6
var _magnus_v5: Array = []
# slash de espada: numeros por heroi, sem codigo
var _cfg_slash := {}
const DIR := "res://assets/vfx/unreal_licenciado/"
const DIR_ATLAS := "res://assets/vfx/atlas_skills/"
const DIR_FLIP := "res://assets/vfx/niagara_p0/"
# Lote de 28 texturas VFX (fonte do Unreal, 14/12), 22 ativas. Limpeza 16/12: camada
# extra so onde nao duplica a arte principal, slash/projetil/onda/explosao ficam com uma
# forma so. Aposentadas por duplicar forma: FB_VFX_Corte_Arco, FB_VFX_Fumaca_Puff,
# FB_VFX_Impacto_Estouro, FB_VFX_Onda_Choque_Chao, T_VFX_Faixa_Rastro e
# T_VFX_Mascara_Anel, travadas fora no teste_ue_fonte. O atlas das 30 skills não muda.
# Desligar: UE_FONTE_LIGADO = false.
const DIR_UE := "res://assets/vfx/ue_fonte/"
const UE_FONTE_LIGADO := true
# Build-65: as outras 22 do lote entram por skill, em cima do atlas das skills (que continua a arte
# principal). Cada herói tem o seu gradiente nas partículas; Perlin e Voronoi dissolvem fumaça,
# sombra e gelo. Tabela: nome do atlas -> camadas. Contagem por textura em `uso_ue` (testes).
const UE_GRADIENTE := {"Valeron": "T_VFX_Gradiente_Fogo", "Brom": "T_VFX_Gradiente_Fogo",
	"Thalion": "T_VFX_Gradiente_Gelo", "Nyxar": "T_VFX_Gradiente_Sombra",
	"Lyra": "T_VFX_Gradiente_Natureza", "Vesper": "T_VFX_Gradiente_Ciano"}
const UE_DASH := ["T_Valeron_Investida", "T_Lyra_Rolamento", "T_Thalion_Blink", "T_Nyxar_Nevoa",
	"T_Brom_Avalanche", "T_Vesper_PassoSombrio"]
const UE_BLINK := ["T_Thalion_Blink", "T_Vesper_PassoSombrio", "T_Nyxar_PassoSombrio"]
const UE_PEDRA := ["T_Valeron_GolpeSismico", "T_Valeron_QuebraTerra", "T_Brom_Terremoto", "T_Brom_Martelada"]
const UE_BRILHO := ["T_Lyra_FlechaPerfurante", "T_Thalion_Estilhaco", "T_Nyxar_Orbes", "T_Lyra_Tiro"]
var uso_ue := {}                 # textura do lote -> vezes que entrou (prova nos testes e prints)
var _efeitos: Array = []
var _tex := {}
var _poeiras := {}   # receita da partícula -> [movimento, malha com material]; ver _poeira()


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
	if dir == DIR_UE:
		uso_ue[nome] = int(uso_ue.get(nome, 0)) + 1
	return mi


# Movimento e malha da partícula, guardados por receita: são os mesmos em todo golpe igual. Criar de novo a cada um
# custava alguns milissegundos no meio da luta, porque o Godot joga fora o shader do material que ninguém mais usa.
func _poeira(cor: Color, velocidade: float, tamanho: float, gradiente: String, textura_ue: String, folhas: int) -> Array:
	var chave := [cor, velocidade, tamanho, gradiente, textura_ue, folhas]
	if _poeiras.has(chave):
		return _poeiras[chave]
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
	if gradiente != "" and _ue_existe(gradiente):
		pm.color = Color(1, 1, 1, cor.a)
		pm.color_ramp = _textura(gradiente, DIR_UE)
	if folhas > 1:
		pm.anim_offset_max = 1.0   # cada partícula pega uma variação da tira (lascas de pedra)
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	q.orientation = PlaneMesh.FACE_Z
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _textura("brilho_mascara")
	if textura_ue != "" and _ue_existe(textura_ue):
		mat.albedo_texture = _textura(textura_ue, DIR_UE)
		if folhas > 1:
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			mat.particles_anim_h_frames = folhas
			mat.particles_anim_v_frames = 1
			mat.particles_anim_loop = false
	mat.albedo_color = cor
	if gradiente != "":
		mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = mat
	_poeiras[chave] = [pm, q]
	return _poeiras[chave]


func _particulas(pos: Vector3, cor: Color, n: int, velocidade: float, vida: float, tamanho: float, gradiente := "", textura_ue := "", folhas := 1) -> void:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = 0.92
	p.local_coords = false
	for usada in [gradiente, textura_ue]:
		if usada != "" and _ue_existe(usada):
			uso_ue[usada] = int(uso_ue.get(usada, 0)) + 1
	var pronta := _poeira(cor, velocidade, tamanho, gradiente, textura_ue, folhas)
	p.process_material = pronta[0]
	p.draw_pass_1 = pronta[1]
	p.position = pos
	add_child(p)
	p.emitting = true
	_efeitos.append({"no": p, "mat": null, "t": 0.0, "vida": vida + 0.25, "escala0": Vector3.ONE, "escala1": Vector3.ONE})


# Atlas das skills: plano no chao, 8x8 quadros, cor propria, mira para +X girada pelo angulo.
func atlas(nome: String, pos: Vector3, angulo: float, lado_m: float, vida: float) -> void:
	if nome == "":
		return
	var lado := clampf(lado_m, 3.0, 18.0)
	var mi := _quad(nome, Vector2(lado, lado), Color(1, 1, 1, 0.95), maxf(vida, 0.15), Vector2(8, 8), 64.0, false, DIR_ATLAS, true, false)
	mi.position = pos + Vector3(0, 0.22, 0)
	mi.rotation_degrees = Vector3(-90.0, 0.0, -rad_to_deg(angulo))
	camada_ue(nome, pos, angulo, lado, vida)


func _ue_existe(nome: String) -> bool:
	return UE_FONTE_LIGADO and ResourceLoader.exists(DIR_UE + nome + ".png")


# Quadro do lote ue_fonte com ruído de erosão opcional e deslocamento (p0 -> p1 na vida).
func _ue(nome: String, pos: Vector3, tamanho: Vector2, cor: Color, vida: float, rot: Vector3, grade := Vector2.ONE, quadros := 1.0, ruido := "", erosao := 0.0, quadro_fixo := -1) -> MeshInstance3D:
	if not _ue_existe(nome):
		return null
	var mi := _quad(nome, tamanho, cor, vida, grade, quadros, false, DIR_UE)
	mi.position = pos
	mi.rotation_degrees = rot
	var mat: ShaderMaterial = _efeitos[-1]["mat"]
	if ruido != "" and _ue_existe(ruido):
		mat.set_shader_parameter("ruido", _textura(ruido, DIR_UE))
		mat.set_shader_parameter("erosao", erosao)
		uso_ue[ruido] = int(uso_ue.get(ruido, 0)) + 1
	mat.set_shader_parameter("quadro_fixo", float(quadro_fixo))
	return mi


func _mover(mi: MeshInstance3D, ate: Vector3) -> void:
	if mi == null:
		return
	_efeitos[-1]["p0"] = mi.position
	_efeitos[-1]["p1"] = ate


## Camada do lote ue_fonte por skill (nome do atlas das skills). Público para os prints de prova.
func camada_ue(nome: String, pos: Vector3, angulo: float, lado: float, vida: float) -> void:
	if not UE_FONTE_LIGADO:
		return
	var dir := Vector3(cos(angulo), 0, sin(angulo))
	var giro := -rad_to_deg(angulo)
	var chao := Vector3(-90, 0, giro)
	var heroi := nome.trim_prefix("T_").get_slice("_", 0)
	var grad := str(UE_GRADIENTE.get(heroi, ""))
	var v := clampf(vida, 0.25, 1.6)
	match nome:
		"T_Nyxar_Eclipse":
			_ue("FB_dk_r_Buraco_Negro", pos + Vector3(0, 0.3, 0), Vector2(lado, lado) * 0.8, Color(0.75, 0.4, 1.0, 0.9), v, Vector3(-90, 0, 0), Vector2(4, 2), 8.0, "T_VFX_Ruido_Perlin_Tile", 0.9)
		"T_Valeron_GuardadeFerro":
			_ue("FB_war_e_Escudo_Runico", pos + Vector3(0, 1.2, 0), Vector2(3.2, 3.2), Color(1.0, 0.7, 0.25, 0.85), v, Vector3(-50, 0, 0), Vector2(4, 2), 8.0)
		"T_Valeron_QuebraTerra":
			var espada := _ue("T_war_r_Espada_Fogo", pos + Vector3(0, 4.0, 0), Vector2(1.4, 2.8), Color(1.0, 0.5, 0.15, 0.95), 0.5, Vector3(-50, 0, 0))
			_mover(espada, pos + Vector3(0, 1.2, 0))
		"T_Lyra_ChuvadeFlechas":
			for i in 8:
				var a := TAU * i / 8.0 + 0.3
				var alvo := pos + Vector3(cos(a), 0, sin(a)) * (lado * 0.28) * (0.4 + 0.6 * float(i % 3) / 2.0)
				var f := _ue("T_arc_Flecha", alvo + Vector3(0, 6.0 + i * 0.4, 0), Vector2(1.6, 0.4), Color(0.85, 1.0, 0.6, 0.95), 0.45 + i * 0.05, Vector3(0, 0, -90))
				_mover(f, alvo + Vector3(0, 0.4, 0))
		"T_Nyxar_CorrentedeAlmas":
			_ue("T_dk_q_Elo_Corrente", pos + Vector3(0, 0.6, 0), Vector2(lado * 0.8, 0.5), Color(0.8, 0.5, 1.0, 0.9), v, Vector3(-60, giro, 0))
		"T_Thalion_ZeroAbsoluto", "T_Thalion_MuralhadeGelo":
			var n := 8 if nome == "T_Thalion_ZeroAbsoluto" else 5
			var raio := lado * (0.32 if n == 8 else 0.18)
			for i in n:
				var a := TAU * i / n
				var lado_cr := Vector3(cos(a), 0, sin(a)) if n == 8 else dir.rotated(Vector3.UP, PI * 0.5) * (i - 2) / 2.0
				_ue("T_mag_Cristal_Gelo", pos + lado_cr * raio + Vector3(0, 0.9, 0), Vector2(0.9, 1.8), Color(0.6, 0.9, 1.0, 0.9), v, Vector3(-40, 0, 180), Vector2(4, 1), 1.0, "T_VFX_Ruido_Voronoi_Tile", 0.8, i % 4)
			if nome == "T_Thalion_MuralhadeGelo":
				_ue("T_mag_Gelo_Superficie_Tile", pos + Vector3(0, 0.25, 0), Vector2(lado * 0.5, 1.6), Color(0.7, 0.92, 1.0, 0.6), v, chao, Vector2.ONE, 1.0, "T_VFX_Ruido_Voronoi_Tile", 0.7)
		"T_Thalion_LancadeGelo":
			var lanca := _ue("T_mag_q_Lanca_Gelo", pos - dir * lado * 0.3 + Vector3(0, 0.8, 0), Vector2(2.6, 0.65), Color(0.7, 0.95, 1.0, 0.95), 0.45, Vector3(-60, giro, 0), Vector2.ONE, 1.0, "T_VFX_Ruido_Voronoi_Tile", 0.5)
			_mover(lanca, pos + dir * lado * 0.3 + Vector3(0, 0.8, 0))
		"T_Lyra_Armadilha":
			_ue("FB_arc_e_Armadilha_Espinhos", pos + Vector3(0, 0.15, 0), Vector2(2.4, 2.4), Color(0.75, 1.0, 0.45, 0.9), v, Vector3(-90, 0, 0), Vector2(4, 2), 8.0)
		"T_Vesper_MarcadaMorte":
			_ue("FB_ves_e_Marca_Morte", pos + Vector3(0, 2.6, 0), Vector2(1.3, 1.3), Color(0.55, 1.0, 1.0, 0.95), v, Vector3(-50, 0, 0), Vector2(4, 2), 8.0)
		"T_Nyxar_PassoSombrio":
			_ue("T_dk_e_Runa_Portal", pos + Vector3(0, 0.14, 0), Vector2(2.6, 2.6), Color(0.75, 0.4, 1.0, 0.85), v, Vector3(-90, 0, 0))
	if nome in UE_BLINK:
		_ue("FB_VFX_Blink_Vortice", pos + Vector3(0, 1.0, 0), Vector2(2.2, 2.2), Color(0.8, 0.85, 1.0, 0.9), 0.5, Vector3(-50, 0, 0), Vector2(4, 2), 8.0)
	if nome in UE_DASH:
		_ue("T_VFX_Linhas_Velocidade", pos - dir * 1.2 + Vector3(0, 0.8, 0), Vector2(3.6, 0.9), Color(1, 1, 1, 0.7), 0.3, Vector3(-62, giro, 0))
	if nome in UE_PEDRA:
		_particulas(pos + Vector3(0, 0.3, 0), Color(0.75, 0.7, 0.65), 14, 6.0, 0.7, 2.2, "", "T_VFX_Lasca_Rocha", 4)
	if nome in UE_BRILHO:
		_ue("T_VFX_Mascara_Brilho_Radial", pos + Vector3(0, 1.0, 0), Vector2(1.8, 1.8), Color(1, 1, 1, 0.8), 0.2, Vector3(-50, 0, 0))
	if grad != "":
		_particulas(pos + Vector3(0, 0.6, 0), Color(1, 1, 1, 0.95), 14, 3.6, 0.6, 1.0, grad)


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



# Slash de espada (trail de 2 pontos dos videos RXmW8aVcR-U e dCH6c30oBcQ):
# fita de verdade entre a base e a ponta da lamina varrendo o arco do golpe,
# nao quad parado com textura. Cabeca brilhante cruza o arco na fracao
# "varredura" da vida e a cauda apaga atras, igual ao tutorial. Lado 0 varre
# de um lado, lado 1 espelha (combo alterna). Numeros em data/slash_espada.json.
func slash_espada(pos: Vector3, angulo: float, heroi: String, grande: bool, lado: int) -> void:
	if _cfg_slash.is_empty():
		var f := FileAccess.open(CFG_SLASH, FileAccess.READ)
		if f != null:
			_cfg_slash = JSON.parse_string(f.get_as_text())
	var cfg: Dictionary = (_cfg_slash.get("herois", {}) as Dictionary).get(heroi, {})
	if cfg.is_empty():
		return
	var g: Dictionary = _cfg_slash.get("grande", {})
	var arco := deg_to_rad(float(cfg.get("arco_graus", 140.0)))
	var r_in := float(cfg.get("raio_interno_m", 0.55))
	var r_out := float(cfg.get("raio_externo_m", 2.4)) * (float(g.get("raio_extra", 1.18)) if grande else 1.0)
	var h0 := float(cfg.get("altura_inicio_m", 1.6))
	var h1 := float(cfg.get("altura_fim_m", 0.7))
	if lado % 2 == 1:
		var tmp := h0
		h0 = h1
		h1 = tmp
	var sinal := 1.0 if lado % 2 == 0 else -1.0
	var seg := int(_cfg_slash.get("segmentos", 28))
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in range(seg + 1):
		var t := float(i) / float(seg)
		var a := sinal * arco * (t - 0.5)
		# ponta acelera no meio do golpe: raio externo abre um pouco no centro do arco
		var abre := 1.0 + 0.07 * sin(t * PI)
		var dir := Vector3(cos(a), 0, sin(a))
		var h := lerpf(h0, h1, t * t * (3.0 - 2.0 * t))
		verts.append(dir * r_in + Vector3(0, h - 0.18, 0))
		verts.append(dir * r_out * abre + Vector3(0, h, 0))
		uvs.append(Vector2(t, 0.0))
		uvs.append(Vector2(t, 1.0))
		if i < seg:
			var b := i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_SLASH
	var c: Array = cfg.get("cor", [1.0, 0.55, 0.15])
	var n: Array = cfg.get("nucleo", [1.0, 0.95, 0.85])
	mat.set_shader_parameter("cor", Color(float(c[0]), float(c[1]), float(c[2]), 0.96))
	mat.set_shader_parameter("nucleo", Color(float(n[0]), float(n[1]), float(n[2]), 1.0))
	mat.set_shader_parameter("varredura", float(cfg.get("varredura", 0.4)))
	mat.set_shader_parameter("cauda", float(cfg.get("cauda", 3.0)))
	mat.set_shader_parameter("intensidade", float(cfg.get("intensidade", 1.3)) * (float(g.get("intensidade_extra", 1.15)) if grande else 1.0))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation.y = -angulo
	add_child(mi)
	var vida := float(cfg.get("vida_s", 0.25)) * (float(g.get("vida_extra", 1.25)) if grande else 1.0)
	_efeitos.append({"no": mi, "mat": mat, "t": 0.0, "vida": vida, "escala0": Vector3.ONE, "escala1": Vector3.ONE})
	# faiscas na ponta no fim da varredura, onde a lamina termina o arco
	var fim := pos + Vector3(cos(angulo + sinal * arco * 0.5), 0, sin(angulo + sinal * arco * 0.5)) * r_out * 0.92 + Vector3(0, h1, 0)
	_particulas(fim, Color(float(c[0]), float(c[1]), float(c[2])), 10 if grande else 7, 3.4, 0.3, 0.85)

# Valeron: slash de espada em fita (trail de 2 pontos), sem quad parado.
func slash_valeron(pos: Vector3, angulo: float, grande: bool) -> void:
	var dir := Vector3(cos(angulo), 0, sin(angulo))
	slash_espada(pos, angulo, "valeron", grande, 1 if grande else 0)
	_particulas(pos + dir * 1.7 + Vector3(0, 0.9, 0), Color(1, 0.55, 0.15), 18 if grande else 12, 4.2, 0.38, 1.0)



func _magnus_impacto(pos: Vector3, raio_m: float, forca: float) -> void:
	_magnus_v5 = _magnus_v5.filter(func(e): return is_instance_valid(e["no"]))
	if _magnus_v5.size() >= MAGNUS_V5_MAX:
		var velho: Dictionary = _magnus_v5.pop_front()
		velho["no"].queue_free()
	var no: Node3D = MAGNUS_IMPACTO.instantiate()
	no.position = Vector3(pos.x, 0.02, pos.z)
	add_child(no)
	no.setup(clampf(raio_m, 1.2, 6.5), forca, randi())
	_magnus_v5.append({"no": no, "t": 0.0, "vida": no.duration, "tipo": "impacto"})


func _magnus_kit(pos: Vector3, tipo: String, raio_m: float, angulo := 0.0) -> void:
	_magnus_v5 = _magnus_v5.filter(func(e): return is_instance_valid(e["no"]))
	if _magnus_v5.size() >= MAGNUS_V5_MAX:
		var velho: Dictionary = _magnus_v5.pop_front()
		velho["no"].queue_free()
	var no: Node3D = MAGNUS_KIT.instantiate()
	no.position = Vector3(pos.x, 0.02, pos.z)
	no.rotation.y = -angulo + PI * 0.5
	add_child(no)
	no.configure(tipo, clampf(raio_m, 1.2, 7.0), randi())
	no.pose(0.0)
	_magnus_v5.append({"no": no, "t": 0.0, "vida": no.duration, "tipo": "kit"})


# Brom: shockwave no chão, rachadura acesa que fica um pouco mais.
func shockwave_brom(pos: Vector3, raio_m: float) -> void:
	_magnus_impacto(pos, raio_m, 1.15)
	_magnus_kit(pos, "shock", raio_m)


# Brom básico: arco pesado do martelo. Segundo golpe e Colosso racham o chão.
func martelada_brom(pos: Vector3, angulo: float, grande: bool) -> void:
	var dir := Vector3(cos(angulo), 0, sin(angulo))
	slash_espada(pos, angulo, "brom", grande, 0)
	if grande:
		shockwave_brom(pos + dir * 1.55, 3.4)
	_particulas(pos + dir * 1.9 + Vector3(0, 0.65, 0), Color(1, 0.52, 0.14), 26 if grande else 15, 5.0, 0.48, 1.2)


# Brom E: Rugido comunica área de lentidão e cura, sem fingir barreira.
func rugido_brom(pos: Vector3, raio_m: float) -> void:
	_magnus_kit(pos, "roar", raio_m)
	_magnus_kit(pos, "body", raio_m)


# Brom R: impacto da transformação, explosão do Drive mais onda e rachadura.
func colosso_brom(pos: Vector3, raio_m: float) -> void:
	explosao(pos, Color(1.0, 0.3, 0.06, 0.98), raio_m)
	_magnus_impacto(pos, raio_m * 1.08, 1.45)
	_magnus_kit(pos, "shock", raio_m * 1.08)
	_magnus_kit(pos, "body", raio_m)


# Brom Shift: Avalanche deixa rastro de fogo e pedra atrás do ombro.
func avalanche_brom(pos: Vector3, angulo: float) -> void:
	_magnus_kit(pos, "dash", 4.667, angulo)


# Explosão de ult e Eclipse: flipbook 4x4 recolorido, cauda curta.
func explosao(pos: Vector3, cor: Color, raio_m: float) -> void:
	var d := maxf(3.2, raio_m * 1.62)
	var mi := _quad("explosao_flipbook", Vector2(d, d), cor, 0.62, Vector2(4, 4), 16.0)
	mi.position = pos + Vector3(0, d * 0.28, 0)
	# Billboard simples voltado para a câmera alta do Arena.
	mi.rotation_degrees = Vector3(-50, 0, 0)
	_efeitos[-1]["escala0"] = Vector3(0.72, 0.72, 0.72)
	_efeitos[-1]["escala1"] = Vector3(1.12, 1.12, 1.12)
	_particulas(pos + Vector3(0, 0.7, 0), cor.lightened(0.25), 36, 6.0, 0.65, 1.35)


## Duelo Real: os golpes que estavam no ar ficaram no outro plano.
func trocar_plano() -> void:
	for e in _magnus_v5:
		e["no"].queue_free()
	_magnus_v5.clear()
	for e in _efeitos:
		e["no"].queue_free()
	_efeitos.clear()


func _process(dt: float) -> void:
	for e in _magnus_v5:
		e["t"] += dt
		if e["tipo"] == "impacto":
			e["no"].andar(e["t"], e["vida"], true)
		else:
			e["no"].pose(e["t"])
	_magnus_v5 = _magnus_v5.filter(func(e):
		if e["t"] >= e["vida"]:
			e["no"].queue_free()
			return false
		return true)
	for e in _efeitos:
		e["t"] += dt
		var k: float = clampf(e["t"] / e["vida"], 0.0, 1.0)
		if e["mat"] != null:
			e["mat"].set_shader_parameter("idade", k)
		var no: Node3D = e["no"]
		no.scale = e["escala0"].lerp(e["escala1"], sqrt(k))
		if e.has("p0"):
			no.position = (e["p0"] as Vector3).lerp(e["p1"], k * k)
	_efeitos = _efeitos.filter(func(e):
		if e["t"] >= e["vida"]:
			e["no"].queue_free()
			return false
		return true)
