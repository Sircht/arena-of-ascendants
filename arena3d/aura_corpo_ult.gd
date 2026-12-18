extends Node3D
# AURA DE CORPO DA ULT, direto no Godot. Brom Colosso e Daiken amplificado.
#
# Tecnica do video do Christopher, EAZY Energy FX in Blender, do Super
# Normals: casca invertida seguindo a silhueta. Aqui ela vive em tempo
# real: copia de cada malha do heroi com o mesmo Skeleton3D, shader de
# vertice empurrando ao longo da normal com ruido animado, cull_front e
# cor HDR para o glow. Segunda casca maior e escura atras do brilho.
# A marca de chao e textura PNG pintada por heroi, em assets/aura/,
# trocavel por arquivo. O shader dela so anima rotacao, pulso e
# erosao, nao desenha a forma. Particulas entram junto, baixas.
#
# Quem liga: arena3d/heroi_visual_3d.gd, lendo o estado que a simulacao
# ja manda. Brom enquanto m.rage_t vive, Daiken enquanto
# m.chg_t["dult"] vive. Numeros em data/aura_corpo_ult.json, sliders
# aqui no inspetor para ajuste fino sem mexer em codigo.

const CONFIG := "res://data/aura_corpo_ult.json"
const SHADER_BRILHO := "res://shaders/aura_corpo.gdshader"
const SHADER_CONTRASTE := "res://shaders/aura_corpo_contraste.gdshader"
# Malha exportada espelhada inverte o lado do cull. Brom precisa da
# variante invertida, Daiken usa a normal. Campo no JSON por heroi.
const SHADER_BRILHO_INV := "res://shaders/aura_corpo_invertido.gdshader"
const SHADER_CONTRASTE_INV := "res://shaders/aura_corpo_contraste_invertido.gdshader"

@export_range(0.0, 0.30, 0.005) var espessura_slider := 0.0  # 0 usa o JSON
@export_range(0.0, 6.0, 0.1) var intensidade_slider := 0.0   # 0 usa o JSON
@export_range(0.0, 4.0, 0.05) var velocidade_slider := 0.0   # 0 usa o JSON

var cls := ""
var cfg: Dictionary = {}
var ligada := false
var triangulos_casca := 0

var _mat_brilho: StandardMaterial3D
var _mat_contraste: StandardMaterial3D
var _casca: Array = []
var _simplificada: Node3D
var _marca: MeshInstance3D
var _chamas: MeshInstance3D
var _mat_marca: ShaderMaterial
var _mat_chamas: ShaderMaterial
# Crescimento da aura no disparo da onda: a aura aumenta e
# intensifica, nunca dissipa. Quem dissipa e so a ponta do cone.
var _crescimento := 0.0
var _crescimento_t := -1.0
var _crescimento_forca := 1.0
var _desligar_pendente := false
var _particulas: Array = []
var _pulso := 0.0
var _tempo := 0.0
var _cone: MeshInstance3D
var _cone_t := 0.0
# Onda de choque do Daiken saindo da palma da mao.
var _esqueleto: Skeleton3D
var _palma: BoneAttachment3D
var _palmas := {}
var _carga_mao := "R"
var _carga_duracao := 0.14
var _crescimento_atraso := 0.0
var _crescimento_forca_pendente := 0.0
var _brilho_palma: MeshInstance3D
var _ondas: Array = []
var _carga_t := -1.0
var _carga_escala := 1.0
var _carga_yaw := 0.0
# Efeitos das animacoes novas do Daiken, mortal no Shift e giro no E.
var _anexos: Dictionary = {}
var _rastros: Array = []
var _pulsos: Array = []
var _mortal_t := -1.0
var _mortal_yaw := 0.0
var _mortal_impacto_feito := false
var _giro_t := -1.0
var _giro_pulso_feito := false
var _anel_giro: MeshInstance3D
var _giro_extras: Array = []
var _orbitas: Array = []
var _escudo: MeshInstance3D

static var _cfg_tudo := {}



static var _texturas := {}
## Textura do pacote: PNG binario nao sobe pelo conector de texto,
## entao ele viaja em .b64.txt ao lado e decodifica aqui. Trocar a
## arte continua sendo trocar o arquivo da textura.
static func textura(caminho: String) -> Texture2D:
	if _texturas.has(caminho):
		return _texturas[caminho]
	var tex: Texture2D = null
	if ResourceLoader.exists(caminho):
		tex = load(caminho)
	else:
		var b64 := caminho + ".b64.txt"
		if FileAccess.file_exists(b64):
			var img := Image.new()
			if img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string(b64).strip_edges())) == OK:
				tex = ImageTexture.create_from_image(img)
	_texturas[caminho] = tex
	return tex

static func _config() -> Dictionary:
	if _cfg_tudo.is_empty() and FileAccess.file_exists(CONFIG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		_cfg_tudo = d if d is Dictionary else {}
	return _cfg_tudo


func _cor(chave: String, padrao: Color) -> Color:
	var v: Array = cfg.get(chave, [])
	if v.size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return padrao


func _num(chave: String, padrao: float) -> float:
	return float(cfg.get(chave, padrao))


## Monta a aura sobre o modelo ja instanciado. malhas sao os
## MeshInstance3D do heroi. silhueta opcional e a cena da malha
## simplificada com os mesmos ossos, para nao duplicar a malha pesada.
func montar(classe: String, modelo: Node3D, malhas: Array, esqueleto: Skeleton3D, silhueta: Node3D = null) -> void:
	cls = classe
	cfg = _config().get("brom_colosso" if classe == "brom" else "daiken_amplificado", {})
	_limpar()
	_mat_brilho = _material_brilho()
	_mat_contraste = _material_contraste()
	var fontes: Array = []
	if silhueta != null:
		_juntar(silhueta, fontes)
	else:
		fontes = malhas.duplicate()
	triangulos_casca = 0
	for fonte in fontes:
		var src := fonte as MeshInstance3D
		if src == null or src.mesh == null:
			continue
		for i in range(src.mesh.get_surface_count()):
			var arrays := src.mesh.surface_get_arrays(i)
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangulos_casca += (idx.size() if idx.size() > 0 else verts.size()) / 3
		# Contraste primeiro, brilho depois. Copia como irma da malha
		# original quando a fonte e do proprio heroi, para transform e
		# caminho do esqueleto ficarem identicos. Com silhueta, a copia
		# entra no modelo e aponta para o esqueleto do heroi.
		for par in [[_mat_contraste, "AuraContraste_"], [_mat_brilho, "AuraCorpo_"]]:
			var copia := MeshInstance3D.new()
			copia.name = str(par[1]) + src.name
			copia.mesh = src.mesh
			copia.material_override = par[0]
			copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			copia.transparency = 0.0
			if silhueta != null:
				modelo.add_child(copia)
				copia.transform = _relativo(src, silhueta)
				if esqueleto != null:
					copia.skeleton = copia.get_path_to(esqueleto)
			else:
				src.get_parent().add_child(copia)
				copia.transform = src.transform
				copia.skeleton = src.skeleton
			copia.visible = false
			_casca.append(copia)
	_esqueleto = esqueleto
	_montar_simplificada(modelo)
	_montar_particulas(modelo, esqueleto)
	if classe == "daiken":
		_montar_palma(esqueleto)
		_montar_anexos(esqueleto)
	visible = true
	_aplicar_pulso(0.0)


func _relativo(n: Node3D, topo: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != topo:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _juntar(n: Node, lista: Array) -> void:
	if n is MeshInstance3D:
		lista.append(n)
	for c in n.get_children():
		_juntar(c, lista)


func _limpar() -> void:
	for c in _casca:
		if is_instance_valid(c):
			(c as Node).queue_free()
	_casca.clear()
	for p in _particulas:
		if is_instance_valid(p):
			(p as Node).queue_free()
	_particulas.clear()
	if _simplificada != null and is_instance_valid(_simplificada):
		_simplificada.queue_free()
	_simplificada = null
	_marca = null
	_chamas = null
	_mat_marca = null
	_mat_chamas = null
	_cone = null


func _material_brilho() -> StandardMaterial3D:
	# Casca invertida com o grow nativo do Godot, mesma tecnica do
	# contorno escuro que o heroi_visual_3d ja usa: infla ao longo da
	# normal e apaga o lado da camera, sobrando so o contorno alem do
	# corpo. O shader de ruido fica no pacote como variante, mas quem
	# le na partida e esta casca, grossa e estavel no esqueleto.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_BACK if bool(cfg.get("inverter_casca", false)) else BaseMaterial3D.CULL_FRONT
	mat.grow = true
	mat.grow_amount = espessura_slider if espessura_slider > 0.0 else _num("espessura", 0.06)
	var cor := _cor("cor_meio", Color(1.0, 0.32, 0.0))
	mat.albedo_color = Color(cor.r, cor.g, cor.b, 0.85)
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = intensidade_slider if intensidade_slider > 0.0 else _num("intensidade", 2.2)
	mat.render_priority = 10
	return mat


func _material_contraste() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_BACK if bool(cfg.get("inverter_casca", false)) else BaseMaterial3D.CULL_FRONT
	mat.grow = true
	mat.grow_amount = _num("espessura_contraste", 0.08)
	var cor := _cor("cor_contraste", Color(0.16, 0.03, 0.01))
	mat.albedo_color = Color(cor.r, cor.g, cor.b, _num("alfa_contraste", 0.55))
	mat.render_priority = 9
	return mat


func _material_simples(cor: Color, alfa: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(cor.r, cor.g, cor.b, alfa)
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 1.6
	return mat


## Marca de chao texturizada: quad plano com pintura PNG por heroi,
## centro livre e pernas visiveis. O shader so anima a textura.
func _montar_simplificada(modelo: Node3D) -> void:
	_simplificada = Node3D.new()
	_simplificada.name = "MarcaChaoTexturizada"
	add_child(_simplificada)
	_marca = MeshInstance3D.new()
	_marca.name = "MarcaChao"
	var quad := PlaneMesh.new()
	var tamanho := _num("marca_tamanho", 2.6)
	quad.size = Vector2(tamanho, tamanho)
	_marca.mesh = quad
	var caminho := "res://assets/aura/marca_chao_%s.png" % cls
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/marca_chao.gdshader")
	if textura(caminho) != null:
		mat.set_shader_parameter("mascara", textura(caminho))
	mat.set_shader_parameter("intensidade", _num("marca_intensidade", 1.15))
	mat.set_shader_parameter("limiar_mascara", _num("efeito_limiar", 0.30))
	mat.set_shader_parameter("dureza_borda", _num("efeito_dureza_borda", 0.045))
	mat.set_shader_parameter("opacidade", _num("efeito_opacidade", 0.97))
	mat.set_shader_parameter("velocidade_rotacao", _num("marca_rotacao", 0.3))
	mat.set_shader_parameter("cor_borda", _cor("cor_base", Color(0.55, 0.03, 0.0)))
	mat.set_shader_parameter("cor_meio", _cor("cor_meio", Color.ORANGE))
	mat.set_shader_parameter("cor_nucleo", _cor("cor_ponta", Color.YELLOW))
	mat.set_shader_parameter("cor_escura", _cor("cor_contraste", Color(0.008, 0.03, 0.13)))
	if textura("res://assets/aura/ruido_erosao.png") != null:
		mat.set_shader_parameter("ruido", textura("res://assets/aura/ruido_erosao.png"))
	mat.render_priority = 8
	_marca.material_override = mat
	_mat_marca = mat
	_marca.position.y = 0.03
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_simplificada.add_child(_marca)
	# Chamas subindo: cilindro aberto baixo com textura de mascara dele,
	# panning no shader, transparente para as pernas continuarem visiveis.
	var chamas := MeshInstance3D.new()
	chamas.name = "ChamasSubindo"
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = _num("chamas_raio", 0.78)
	cilindro.bottom_radius = _num("chamas_raio", 0.78) * 1.08
	cilindro.height = _num("chamas_altura", 1.7)
	cilindro.radial_segments = 40
	cilindro.rings = 1
	cilindro.cap_top = false
	cilindro.cap_bottom = false
	chamas.mesh = cilindro
	var mat_chamas := ShaderMaterial.new()
	mat_chamas.shader = load("res://shaders/chamas_aura.gdshader")
	# Padrao externo aprovado: a mesma mascara de linguas de chama
	# afiadas nos dois herois, textura_chamas no JSON. Quem muda e a
	# rampa de cor, laranja no Brom e ciano com dourado no Daiken.
	var caminho_chamas := "res://assets/aura/%s.png" % str(cfg.get("textura_chamas", "chamas_" + cls))
	if ResourceLoader.exists(caminho_chamas):
		mat_chamas.set_shader_parameter("mascara", load(caminho_chamas))
	if textura("res://assets/aura/ruido_erosao.png") != null:
		mat_chamas.set_shader_parameter("ruido", textura("res://assets/aura/ruido_erosao.png"))
	mat_chamas.set_shader_parameter("cor_borda", _cor("cor_base", Color(0.55, 0.03, 0.0)))
	mat_chamas.set_shader_parameter("cor_meio", _cor("cor_meio", Color.ORANGE))
	mat_chamas.set_shader_parameter("cor_nucleo", _cor("cor_ponta", Color.YELLOW))
	mat_chamas.set_shader_parameter("cor_escura", _cor("cor_contraste", Color(0.008, 0.03, 0.13)))
	mat_chamas.set_shader_parameter("limiar_mascara", _num("efeito_limiar", 0.30))
	mat_chamas.set_shader_parameter("dureza_borda", _num("efeito_dureza_borda", 0.045))
	mat_chamas.set_shader_parameter("opacidade", _num("efeito_opacidade", 0.97))
	mat_chamas.set_shader_parameter("alfa", _num("chamas_alfa", 0.85))
	mat_chamas.set_shader_parameter("velocidade", _num("chamas_velocidade", 0.55))
	mat_chamas.set_shader_parameter("intensidade", _num("marca_intensidade", 1.15))
	mat_chamas.render_priority = 9
	chamas.material_override = mat_chamas
	_chamas = chamas
	_mat_chamas = mat_chamas
	chamas.position.y = _num("chamas_altura", 1.7) * 0.5
	chamas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_simplificada.add_child(chamas)
	_simplificada.visible = false


## Chamas de superficie: particulas alongadas subindo, presas em ossos
## de ombro, punho e costas quando o esqueleto tem esses ossos.
func _montar_particulas(modelo: Node3D, esqueleto: Skeleton3D) -> void:
	var cor := _cor("cor_ponta", Color.YELLOW)
	var alvos: Array = []
	if esqueleto != null:
		for i in range(esqueleto.get_bone_count()):
			var nome := esqueleto.get_bone_name(i).to_lower()
			if nome.contains("shoulder") or nome.contains("hand") or nome.contains("chest") or nome.contains("spine"):
				alvos.append(esqueleto.get_bone_name(i))
			if alvos.size() >= 5:
				break
	if alvos.is_empty():
		_particulas.append(_criar_particulas(modelo, cor, int(_num("particulas_quantidade", 80)), Vector3(0, 1.0, 0)))
		return
	for nome_osso in alvos:
		var anexo := BoneAttachment3D.new()
		anexo.name = "AuraChama_" + str(nome_osso)
		anexo.bone_name = str(nome_osso)
		esqueleto.add_child(anexo)
		_particulas.append(_criar_particulas(anexo, cor, 26, Vector3.ZERO))


func _criar_particulas(pai: Node3D, cor: Color, quantidade: int, pos: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "ChamasSuperficie"
	p.amount = quantidade
	p.lifetime = 0.75
	p.preprocess = 0.75
	p.position = pos
	p.emitting = false
	var processo := ParticleProcessMaterial.new()
	processo.direction = Vector3(0, 1, 0)
	processo.spread = 28.0
	processo.gravity = Vector3(0, 2.4, 0)
	processo.initial_velocity_min = 0.7
	processo.initial_velocity_max = 1.5
	processo.scale_min = 0.7
	processo.scale_max = 1.4
	processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	processo.emission_sphere_radius = 0.28
	p.process_material = processo
	var gota := SphereMesh.new()
	gota.radius = 0.018
	gota.height = 0.12
	gota.radial_segments = 6
	gota.rings = 3
	gota.material = _material_simples(cor, 0.9)
	p.draw_pass_1 = gota
	pai.add_child(p)
	return p


func ligar() -> void:
	_desligar_pendente = false
	if ligada:
		return
	ligada = true
	for c in _casca:
		(c as MeshInstance3D).visible = true
	if _simplificada != null:
		_simplificada.visible = true
	for p in _particulas:
		(p as GPUParticles3D).emitting = true


## Desliga a aura. Se o pulso de crescimento do disparo ainda
## estiver ativo, espera ele terminar: a aura cresce no disparo e
## so apaga quando a ult acaba de verdade, fora do momento da onda.
func desligar(forcar: bool = false) -> void:
	if not forcar and _crescimento_t >= 0.0:
		_desligar_pendente = true
		return
	_desligar_pendente = false
	ligada = false
	for c in _casca:
		(c as MeshInstance3D).visible = false
	if _simplificada != null:
		_simplificada.visible = false
	for p in _particulas:
		(p as GPUParticles3D).emitting = false
	_aplicar_pulso(0.0)


## Brilho de carregamento preso ao osso da palma da mao.
func _montar_palma(esqueleto: Skeleton3D) -> void:
	if esqueleto == null:
		return
	# As duas palmas: Q1 e recast empurram com a esquerda, Q2 e
	# Q3 com a direita, medido nos clipes. Origem segue a mao certa.
	for lado in ["R", "L"]:
		for candidato in ["Palma." + lado, "FX_Palma." + lado]:
			if esqueleto.find_bone(candidato) >= 0:
				var anexo := BoneAttachment3D.new()
				anexo.name = "OndaPalma" + lado
				anexo.bone_name = candidato
				esqueleto.add_child(anexo)
				_palmas[lado] = anexo
				break
	var osso := ""
	for candidato in ["Palma.R", "Palma.L", "FX_Palma.R", "FX_Palma.L"]:
		if esqueleto.find_bone(candidato) >= 0:
			osso = candidato
			break
	if osso == "":
		for i in range(esqueleto.get_bone_count()):
			var nome := esqueleto.get_bone_name(i).to_lower()
			if nome.contains("palma") or nome.contains("hand"):
				osso = esqueleto.get_bone_name(i)
				break
	if osso == "":
		return
	_palma = BoneAttachment3D.new()
	_palma.name = "OndaPalma"
	_palma.bone_name = osso
	esqueleto.add_child(_palma)
	_brilho_palma = MeshInstance3D.new()
	_brilho_palma.name = "BrilhoPalma"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	_brilho_palma.mesh = quad
	_brilho_palma.material_override = _material_onda("res://assets/aura/brilho_palma_daiken.png", true)
	_brilho_palma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brilho_palma.visible = false
	_palma.add_child(_brilho_palma)
	


func _material_onda(caminho: String, billboard: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/onda_choque.gdshader")
	if textura(caminho) != null:
		mat.set_shader_parameter("mascara", textura(caminho))
	if textura("res://assets/aura/ruido_erosao.png") != null:
		mat.set_shader_parameter("ruido", textura("res://assets/aura/ruido_erosao.png"))
	mat.set_shader_parameter("cor_borda", _cor("cor_base", Color(0.0, 0.35, 0.95)))
	mat.set_shader_parameter("cor_meio", _cor("cor_meio", Color(0.05, 0.8, 1.0)))
	mat.set_shader_parameter("cor_nucleo", _cor("cor_ponta", Color(1.0, 0.72, 0.08)))
	mat.set_shader_parameter("intensidade", _num("onda_intensidade", 1.35))
	mat.set_shader_parameter("billboard", billboard)
	mat.render_priority = 11
	return mat


## Cone de onda saindo da palma da mao, na direcao da mira.
## Apex preso ao osso da mao no disparo, abertura de cerca de 95
## graus, frentes em arco avancando dentro do cone e dissipando por
## erosao so na ponta. A aura do corpo cresce e intensifica no
## disparo, nao dissipa. escala 1 e a badalada do Q, maior e o
## recast da ult. Sino so nos nomes, nenhum sino fisico.
## atraso e o tempo do gesto ate a palma empurrar, medido no
## clipe e guardado no JSON por skill: onda_atraso_q1, q2, q3 e
## onda_atraso_recast. mao e "R" ou "L", a palma que empurra.
func disparar_onda_mao(escala: float = 1.0, direcao_yaw: float = 0.0, atraso: float = -1.0, mao: String = "R", indicador_ult: bool = true) -> void:
	_carga_escala = escala
	_carga_yaw = direcao_yaw
	_carga_mao = mao
	_carga_duracao = atraso if atraso >= 0.0 else _num("onda_carga", 0.14)
	_carga_t = _carga_duracao
	# Indicador vivo do modo ultado: ultado, cada golpe gera a onda
	# com forca total e a aura aumenta a cada golpe. Fora da ult a
	# onda sai bem menor e nao liga nem faz a aura crescer, para a
	# diferenca ler de longe.
	if indicador_ult:
		if not ligada:
			ligar()
		_crescimento_atraso = maxf(0.0, _carga_duracao - 0.14)
		if _crescimento_atraso <= 0.0:
			_crescer_aura(escala)
		else:
			_crescimento_forca_pendente = escala
	if _brilho_palma != null and _palmas.has(mao):
		_brilho_palma.reparent(_palmas[mao], false)
		_brilho_palma.position = Vector3.ZERO
	if _brilho_palma != null:
		_brilho_palma.visible = true
		_brilho_palma.scale = Vector3.ONE * 0.4 * escala


## Pulso de crescimento: sobe rapido no disparo, segura no auge
## enquanto o cone avanca e volta suave ao nivel da ult, sem apagar.
func _crescer_aura(forca: float) -> void:
	_crescimento_forca = clampf(forca, 0.6, 2.2)
	_crescimento_t = 0.0


func _origem_palma() -> Vector3:
	if _palmas.has(_carga_mao):
		return (_palmas[_carga_mao] as Node3D).global_position
	if _palma != null:
		return _palma.global_position
	return global_position + Vector3(0, 1.2, 0)


func _material_cone(caminho: String, alfa: float, repete_u: float, avanco: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cone_onda.gdshader")
	if textura(caminho) != null:
		mat.set_shader_parameter("mascara", textura(caminho))
	if textura("res://assets/aura/ruido_erosao.png") != null:
		mat.set_shader_parameter("ruido", textura("res://assets/aura/ruido_erosao.png"))
	mat.set_shader_parameter("cor_borda", _cor("cor_base", Color(0.0, 0.35, 0.95)))
	mat.set_shader_parameter("cor_meio", _cor("cor_meio", Color(0.05, 0.8, 1.0)))
	mat.set_shader_parameter("cor_nucleo", _cor("cor_ponta", Color(1.0, 0.72, 0.08)))
	mat.set_shader_parameter("intensidade", _num("cone_intensidade", _num("onda_intensidade", 1.35)))
	mat.set_shader_parameter("alfa_base", alfa)
	mat.set_shader_parameter("limiar_mascara", _num("efeito_limiar", 0.30))
	mat.set_shader_parameter("dureza_borda", _num("efeito_dureza_borda", 0.045))
	mat.set_shader_parameter("opacidade", _num("efeito_opacidade", 0.97))
	mat.set_shader_parameter("repete_u", repete_u)
	mat.set_shader_parameter("avanco", avanco)
	mat.render_priority = 12
	return mat


## Malha de setor do cone, em espaco local com frente em +Z e apex
## na origem. UV.x de uma borda a outra, UV.y do apex a ponta.
## Com altura maior que zero vira cortina vertical em arco, a frente
## curva da onda. Raio unitario, a escala vem do no pai.
func _malha_setor(r0: float, r1: float, meia_abertura: float, altura: float = 0.0, a0_frac: float = -1.0, a1_frac: float = 1.0) -> ArrayMesh:
	var passos := 28
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normais := PackedVector3Array()
	for i in range(passos):
		var f0 := lerpf(a0_frac, a1_frac, float(i) / float(passos))
		var f1 := lerpf(a0_frac, a1_frac, float(i + 1) / float(passos))
		var a0 := f0 * meia_abertura
		var a1 := f1 * meia_abertura
		var cantos: Array
		if altura > 0.0:
			cantos = [
				[Vector3(sin(a0) * r1, 0.0, cos(a0) * r1), Vector2((f0 + 1.0) * 0.5, 0.0)],
				[Vector3(sin(a1) * r1, 0.0, cos(a1) * r1), Vector2((f1 + 1.0) * 0.5, 0.0)],
				[Vector3(sin(a1) * r1, altura, cos(a1) * r1), Vector2((f1 + 1.0) * 0.5, 1.0)],
				[Vector3(sin(a0) * r1, altura, cos(a0) * r1), Vector2((f0 + 1.0) * 0.5, 1.0)],
			]
		else:
			cantos = [
				[Vector3(sin(a0) * r0, 0.0, cos(a0) * r0), Vector2((f0 + 1.0) * 0.5, r0)],
				[Vector3(sin(a1) * r0, 0.0, cos(a1) * r0), Vector2((f1 + 1.0) * 0.5, r0)],
				[Vector3(sin(a1) * r1, 0.0, cos(a1) * r1), Vector2((f1 + 1.0) * 0.5, r1)],
				[Vector3(sin(a0) * r1, 0.0, cos(a0) * r1), Vector2((f0 + 1.0) * 0.5, r1)],
			]
		for idx in [0, 1, 2, 0, 2, 3]:
			verts.append(cantos[idx][0])
			uvs.append(cantos[idx][1])
			normais.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normais
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha


func _peca_cone(pai: Node3D, nome: String, malha: Mesh, mat: ShaderMaterial, y: float) -> MeshInstance3D:
	var peca := MeshInstance3D.new()
	peca.name = nome
	peca.mesh = malha
	peca.material_override = mat
	peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	peca.position.y = y
	pai.add_child(peca)
	return peca


func _soltar_onda() -> void:
	var origem := _origem_palma()
	var meia := deg_to_rad(_num("cone_angulo_graus", 95.0)) * 0.5
	var alcance := _num("cone_alcance", 2.6) * _carga_escala
	var velocidade := maxf(0.5, _num("cone_velocidade", 3.7))
	var duracao := _num("cone_duracao", alcance / velocidade)
	var cone := Node3D.new()
	cone.name = "ConeOndaMao"
	cone.top_level = true
	add_child(cone)
	cone.global_position = origem
	cone.global_rotation = Vector3(0, _carga_yaw, 0)
	var materiais: Array = []
	# Preenchimento do cone, textura de onda deslizando para a ponta.
	var mat_fill := _material_cone("res://assets/aura/onda_cone_frente_daiken.png", 0.55, 1.0, 0.85)
	materiais.append(mat_fill)
	_peca_cone(cone, "ConePreenchimento", _malha_setor(0.04, 1.0, meia), mat_fill, 0.0)
	# Sombra suave do cone no chao, so para volume, sem competir.
	var mat_chao := _material_cone("res://assets/aura/onda_cone_frente_daiken.png", 0.35, 1.0, 0.85)
	materiais.append(mat_chao)
	var sombra := _peca_cone(cone, "ConeChao", _malha_setor(0.04, 1.0, meia), mat_chao, 0.0)
	sombra.global_position.y = 0.05
	# Bordas do cone, filetes da textura de rastro.
	for lado in [-1.0, 1.0]:
		var mat_borda := _material_cone("res://assets/aura/onda_cone_borda_daiken.png", 0.95, 1.0, 0.4)
		materiais.append(mat_borda)
		var f0: float = 0.90 * lado
		var f1: float = 1.0 * lado
		_peca_cone(cone, "ConeBorda", _malha_setor(0.05, 1.0, meia, 0.0, minf(f0, f1), maxf(f0, f1)), mat_borda, 0.03)
	# Frentes em arco avancando dentro do cone, banda no plano e
	# cortina vertical curva na frente principal.
	var frentes: Array = []
	for i in range(3):
		var mat_frente := _material_cone("res://assets/aura/onda_cone_frente_daiken.png", 0.92 - 0.08 * float(i), 2.0, 0.25)
		materiais.append(mat_frente)
		var banda := _peca_cone(cone, "ConeFrenteArco", _malha_setor(0.80, 1.0, meia), mat_frente, 0.02 + 0.02 * float(i))
		var cortina: MeshInstance3D = null
		frentes.append({"banda": banda, "cortina": cortina, "atraso": 0.13 * float(i)})
	cone.scale = Vector3(0.25, 1.0, 0.25)
	_ondas.append({"no": cone, "t": 0.0, "dur": duracao, "alcance": alcance,
		"materiais": materiais, "frentes": frentes, "sombra": sombra,
		"origem_y": origem.y})
	


func _aplicar_pulso(v: float) -> void:
	_pulso = v


func _process(dt: float) -> void:
	_tempo += dt
	_atualizar_animacoes_novas(dt)
	_atualizar_orbitas(dt)
	if ligada and _pulso < 1.0:
		_aplicar_pulso(minf(1.0, _pulso + dt * 4.0))
	if _crescimento_atraso > 0.0:
		_crescimento_atraso -= dt
		if _crescimento_atraso <= 0.0:
			_crescer_aura(_crescimento_forca_pendente)
	_atualizar_crescimento(dt)
	if _carga_t >= 0.0:
		_carga_t -= dt
		if _brilho_palma != null:
			var k := 1.0 - clampf(_carga_t / maxf(0.01, _carga_duracao), 0.0, 1.0)
			_brilho_palma.scale = Vector3.ONE * lerpf(0.4, 1.15, k) * _carga_escala
			(_brilho_palma.material_override as ShaderMaterial).set_shader_parameter("progresso", k * 0.35)
		if _carga_t < 0.0:
			if _brilho_palma != null:
				_brilho_palma.visible = false
			_soltar_onda()
	for onda in _ondas.duplicate():
		onda["t"] = float(onda["t"]) + dt
		var t: float = onda["t"]
		var cone := onda["no"] as Node3D
		var progresso := clampf(t / maxf(0.05, float(onda["dur"])), 0.0, 1.0)
		# Cone abrindo e avancando: comprimento cresce rapido e a
		# abertura acompanha, a ponta dissipa so no fim.
		var avanco := 1.0 - pow(1.0 - progresso, 2.2)
		var comprimento := lerpf(0.25, float(onda["alcance"]), avanco)
		cone.scale = Vector3(comprimento, 1.0, comprimento)
		var abertura := lerpf(0.30, 1.0, clampf(progresso * 2.6, 0.0, 1.0))
		for mat in onda["materiais"]:
			(mat as ShaderMaterial).set_shader_parameter("progresso", progresso)
			(mat as ShaderMaterial).set_shader_parameter("abertura", abertura)
		# Frentes em arco avancando dentro do cone, em sequencia.
		for frente in onda["frentes"]:
			var pf := clampf((progresso - float(frente["atraso"])) / maxf(0.05, 1.0 - float(frente["atraso"])), 0.0, 1.0)
			var raio := lerpf(0.18, 1.0, 1.0 - pow(1.0 - pf, 1.8))
			var banda := frente["banda"] as MeshInstance3D
			banda.scale = Vector3(raio, 1.0, raio)
			banda.visible = pf > 0.0
			var cortina = frente["cortina"]
			if cortina != null:
				(cortina as MeshInstance3D).scale = Vector3(raio, 1.0, raio)
				(cortina as MeshInstance3D).visible = pf > 0.0
		# Sombra do cone fica no chao, acompanhando o comprimento.
		var sombra := onda["sombra"] as MeshInstance3D
		sombra.global_position.y = 0.05
		if progresso >= 1.0:
			_ondas.erase(onda)
			cone.queue_free()
	if _cone_t > 0.0 and _cone != null:
		_cone_t -= dt
		var k := 1.0 - clampf(_cone_t / 0.55, 0.0, 1.0)
		_cone.scale = Vector3.ONE * lerpf(0.25, 1.0, k)
		var mat := _cone.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = 0.55 * (1.0 - k)
		if _cone_t <= 0.0:
			_cone.visible = false


## Envelope do crescimento: sobe no disparo, segura enquanto o
## cone avanca e volta suave ao nivel da ult. A aura nunca apaga
## nem dissipa neste pulso, ela aumenta e intensifica.
func _atualizar_crescimento(dt: float) -> void:
	var alvo := 0.0
	if _crescimento_t >= 0.0:
		_crescimento_t += dt
		var dur := maxf(0.4, _num("crescimento_duracao", 1.5))
		var t := _crescimento_t
		if t < 0.22:
			alvo = t / 0.22
		elif t < dur * 0.55:
			alvo = 1.0
		elif t < dur:
			alvo = 1.0 - (t - dur * 0.55) / (dur * 0.45)
		else:
			_crescimento_t = -1.0
			alvo = 0.0
			if _desligar_pendente:
				desligar(true)
	_crescimento = move_toward(_crescimento, alvo, dt * 5.0)
	_aplicar_crescimento()


func _aplicar_crescimento() -> void:
	var k := _crescimento * _crescimento_forca * _num("crescimento_aura", 1.0)
	var esp_base := espessura_slider if espessura_slider > 0.0 else _num("espessura", 0.03)
	var int_base := intensidade_slider if intensidade_slider > 0.0 else _num("intensidade", 6.0)
	if _mat_brilho != null:
		# Contorno engrossando e brilhando mais no disparo.
		_mat_brilho.grow_amount = esp_base * (1.0 + 0.95 * k)
		_mat_brilho.emission_energy_multiplier = int_base * (1.0 + 0.45 * k)
	if _mat_contraste != null:
		_mat_contraste.grow_amount = _num("espessura_contraste", 0.05) * (1.0 + 0.85 * k)
	if _marca != null:
		# Marca de chao expandindo e acendendo junto.
		var s := (1.0 + sin(_tempo * 3.2) * 0.02) * (1.0 + 0.22 * k)
		_marca.scale = Vector3(s, 1.0, s)
	if _mat_marca != null:
		_mat_marca.set_shader_parameter("intensidade", _num("marca_intensidade", 1.15) * maxf(0.35, 1.0 - 0.45 * k))
	if _chamas != null:
		# Chamas subindo mais alto e mais largas.
		_chamas.scale = Vector3(1.0 + 0.15 * k, 1.0 + 0.38 * k, 1.0 + 0.15 * k)
		_chamas.position.y = _num("chamas_altura", 1.7) * 0.5 * (1.0 + 0.38 * k)
	if _mat_chamas != null:
		_mat_chamas.set_shader_parameter("intensidade", _num("marca_intensidade", 1.15) * (1.0 + 0.55 * k))
		_mat_chamas.set_shader_parameter("alfa", clampf(_num("chamas_alfa", 0.85) * (1.0 + 0.4 * k), 0.0, 1.0))


func aplicar_ajustes(espessura: float, intensidade: float) -> void:
	espessura_slider = espessura
	intensidade_slider = intensidade
	_aplicar_crescimento()

## Anexos nos ossos para os efeitos do mortal e do giro seguirem o
## corpo de verdade, maos, pes e quadril do modelo atual.
func _montar_anexos(esqueleto: Skeleton3D) -> void:
	if esqueleto == null:
		return
	for par in [["palma_r", "Palma.R"], ["palma_l", "Palma.L"],
			["pe_r", "Pe.R"], ["pe_l", "Pe.L"], ["quadril", "Quadril"]]:
		if esqueleto.find_bone(par[1]) < 0:
			continue
		var anexo := BoneAttachment3D.new()
		anexo.name = "EfeitoAnimacao_" + par[0]
		anexo.bone_name = par[1]
		esqueleto.add_child(anexo)
		_anexos[par[0]] = anexo
	print("EFEITOS_ANIMACAO anexos=", _anexos.keys())


func _material_efeito(caminho: String, alfa: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/efeitos_animacao.gdshader")
	if textura(caminho) != null:
		mat.set_shader_parameter("mascara", textura(caminho))
	if textura("res://assets/aura/ruido_erosao.png") != null:
		mat.set_shader_parameter("ruido", textura("res://assets/aura/ruido_erosao.png"))
	mat.set_shader_parameter("cor_borda", _cor("cor_base", Color(0.0, 0.35, 0.95)))
	mat.set_shader_parameter("cor_meio", _cor("cor_meio", Color(0.05, 0.8, 1.0)))
	mat.set_shader_parameter("cor_nucleo", _cor("cor_ponta", Color(1.0, 0.72, 0.08)))
	mat.set_shader_parameter("intensidade", _num("efeitos_intensidade", 1.3))
	mat.set_shader_parameter("alfa_base", alfa)
	mat.set_shader_parameter("limiar_mascara", _num("efeito_limiar", 0.30))
	mat.set_shader_parameter("dureza_borda", _num("efeito_dureza_borda", 0.045))
	mat.set_shader_parameter("opacidade", _num("efeito_opacidade", 0.97))
	mat.render_priority = 12
	return mat


## Rastro em fita seguindo um osso. A forma e a textura de onda, a
## fita so carrega a pintura atras do corpo e some por erosao.
func _criar_rastro(chave: String, largura: float, duracao: float, textura: String, alfa: float) -> Dictionary:
	var mi := MeshInstance3D.new()
	mi.name = "Rastro_" + chave
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _material_efeito(textura, alfa)
	mat.set_shader_parameter("usa_cor_vertice", 1.0)
	mat.set_shader_parameter("repete_uv", Vector2(2.0, 1.0))
	mi.material_override = mat
	add_child(mi)
	var rastro := {"chave": chave, "no": mi, "mat": mat, "pontos": [],
		"largura": largura, "duracao": duracao, "ativo": true}
	_rastros.append(rastro)
	return rastro


func _atualizar_rastro(rastro: Dictionary, dt: float) -> void:
	var pontos: Array = rastro["pontos"]
	var anexo = _anexos.get(rastro["chave"])
	if rastro["ativo"] and anexo != null:
		var pos: Vector3 = (anexo as Node3D).global_position
		if pontos.is_empty() or pos.distance_to(pontos[pontos.size() - 1]["pos"]) > 0.035:
			pontos.append({"pos": pos, "idade": 0.0})
	for ponto in pontos:
		ponto["idade"] = float(ponto["idade"]) + dt
	while not pontos.is_empty() and float(pontos[0]["idade"]) > float(rastro["duracao"]):
		pontos.pop_front()
	var mi := rastro["no"] as MeshInstance3D
	if pontos.size() < 2:
		mi.visible = false
		return
	mi.visible = true
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var normais := PackedVector3Array()
	var largura: float = rastro["largura"]
	var duracao: float = rastro["duracao"]
	for i in range(pontos.size() - 1):
		var p0: Vector3 = pontos[i]["pos"]
		var p1: Vector3 = pontos[i + 1]["pos"]
		var dir := (p1 - p0)
		if dir.length() < 0.001:
			continue
		dir = dir.normalized()
		# Largura deitada de lado em relacao ao movimento, le a 60 graus
		# sem virar parede tampando o personagem.
		var lado := dir.cross(Vector3.UP)
		if lado.length() < 0.2:
			lado = dir.cross(Vector3.RIGHT)
		lado = lado.normalized()
		var a0 := 1.0 - clampf(float(pontos[i]["idade"]) / duracao, 0.0, 1.0)
		var a1 := 1.0 - clampf(float(pontos[i + 1]["idade"]) / duracao, 0.0, 1.0)
		var cantos := [
			[p0 - lado * largura * a0, Vector2(float(i) * 0.35, 0.0), a0],
			[p0 + lado * largura * a0, Vector2(float(i) * 0.35, 1.0), a0],
			[p1 + lado * largura * a1, Vector2(float(i + 1) * 0.35, 1.0), a1],
			[p1 - lado * largura * a1, Vector2(float(i + 1) * 0.35, 0.0), a1],
		]
		for idx in [0, 1, 2, 0, 2, 3]:
			verts.append(cantos[idx][0])
			uvs.append(cantos[idx][1])
			cores.append(Color(1.0 - float(cantos[idx][2]), 0, 0, pow(float(cantos[idx][2]), 1.4)))
			normais.append(Vector3.UP)
	if verts.is_empty():
		mi.visible = false
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_NORMAL] = normais
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = malha
	mi.global_transform = Transform3D.IDENTITY


## Pulso circular no chao, impacto da aterrissagem e fim do giro.
func _soltar_pulso_chao(centro: Vector3, tamanho: float, duracao: float, textura: String, alfa: float, atraso: float = 0.0, altura: float = 0.045, giro_vel: float = 0.9) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "PulsoChao"
	mi.top_level = true
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	mi.mesh = quad
	var mat := _material_efeito(textura, alfa)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(centro.x, altura, centro.z)
	mi.visible = atraso <= 0.0
	_pulsos.append({"no": mi, "mat": mat, "t": -atraso, "dur": duracao,
		"tamanho": tamanho, "tipo": "chao", "giro_vel": giro_vel})


## Faixa escura de contraste, azul marinho quase preto por baixo do
## brilho, leitura de anime estilizado aprovada pelo Christopher.
func _material_faixa_escura(caminho: String, alfa: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/faixa_escura.gdshader")
	if textura(caminho) != null:
		mat.set_shader_parameter("mascara", textura(caminho))
	if textura("res://assets/aura/ruido_erosao.png") != null:
		mat.set_shader_parameter("ruido", textura("res://assets/aura/ruido_erosao.png"))
	mat.set_shader_parameter("alfa_base", alfa)
	mat.set_shader_parameter("limiar_mascara", _num("efeito_limiar", 0.30))
	mat.set_shader_parameter("dureza_borda", _num("efeito_dureza_borda", 0.045))
	mat.set_shader_parameter("opacidade", _num("efeito_opacidade", 0.97))
	mat.render_priority = 11
	return mat


## Pulso escuro no chao por baixo do pulso brilhante, contraste forte.
func _soltar_pulso_escuro(centro: Vector3, tamanho: float, duracao: float, atraso: float = 0.0, altura: float = 0.035, giro_vel: float = -0.7) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "PulsoEscuroChao"
	mi.top_level = true
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	mi.mesh = quad
	var mat := _material_faixa_escura("res://assets/aura/pulso_chao_daiken.png", 0.88)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(centro.x, altura, centro.z)
	mi.visible = atraso <= 0.0
	_pulsos.append({"no": mi, "mat": mat, "t": -atraso, "dur": duracao,
		"tamanho": tamanho, "tipo": "chao", "giro_vel": giro_vel})


## Clarao de impacto na aterrissagem, textura de impacto dele.
func _soltar_clarao(centro: Vector3, tamanho: float, duracao: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "ImpactoAterrissagem"
	mi.top_level = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mi.mesh = quad
	var mat := _material_efeito("res://assets/aura/impacto_aterrissagem_daiken.png", 0.85)
	mat.set_shader_parameter("janela_raio_max", 0.98)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(centro.x, 0.42, centro.z)
	_pulsos.append({"no": mi, "mat": mat, "t": 0.0, "dur": duracao,
		"tamanho": tamanho, "tipo": "clarao"})


## Shift, mortal baixo: rastro de onda no arco do corpo, filetes
## atras de maos e pes, impacto circular na aterrissagem e escudo
## de onda acendendo no fim do mortal. Sino so nos nomes.
func disparar_mortal(direcao_yaw: float = 0.0) -> void:
	_mortal_t = 0.0
	_mortal_yaw = direcao_yaw
	_mortal_impacto_feito = false
	var dur_rastro := _num("mortal_rastro_duracao", 0.42)
	_criar_rastro("quadril", _num("mortal_rastro_largura", 0.30), dur_rastro,
		"res://assets/aura/rastro_onda_daiken.png", 0.85)
	for chave in ["palma_r", "palma_l", "pe_r", "pe_l"]:
		_criar_rastro(chave, _num("mortal_filete_largura", 0.085), dur_rastro * 0.85,
			"res://assets/aura/filete_energia_daiken.png", 0.95)
	if ligada:
		_crescer_aura(0.7)
	print("MORTAL_EFEITO inicio yaw=", direcao_yaw)


## E, giro abaixado de bracos abertos: anel de onda girando na
## altura das maos, rastros circulares das palmas varrendo em volta
## e pulso de onda no chao no fim, parando o ar e empurrando.
func disparar_giro() -> void:
	_giro_t = 0.0
	_giro_pulso_feito = false
	var dur_rastro := _num("giro_rastro_duracao", 0.40)
	for chave in ["palma_r", "palma_l"]:
		_criar_rastro(chave, _num("giro_rastro_largura", 0.13), dur_rastro,
			"res://assets/aura/rastro_onda_daiken.png", 0.70)
	if _anel_giro != null and is_instance_valid(_anel_giro):
		_anel_giro.queue_free()
	_anel_giro = MeshInstance3D.new()
	_anel_giro.name = "AnelGiro"
	_anel_giro.top_level = true
	var cilindro := CylinderMesh.new()
	var raio := _num("giro_anel_raio", 1.02)
	cilindro.top_radius = raio
	cilindro.bottom_radius = raio * 1.06
	cilindro.height = _num("giro_anel_altura", 0.52)
	cilindro.radial_segments = 48
	cilindro.rings = 1
	cilindro.cap_top = false
	cilindro.cap_bottom = false
	_anel_giro.mesh = cilindro
	var mat := _material_efeito("res://assets/aura/anel_giro_daiken.png", 0.88)
	mat.set_shader_parameter("repete_uv", Vector2(4.0, 1.0))
	mat.set_shader_parameter("rolagem_uv", Vector2(_num("giro_anel_velocidade", 1.6), 0.0))
	mat.set_shader_parameter("fade_vertical", 0.32)
	_anel_giro.material_override = mat
	_anel_giro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_anel_giro)
	_montar_vortice_giro(raio)
	_soltar_orbitas(_centro_corpo(), 0.80, raio * 0.95)
	if ligada:
		_crescer_aura(0.7)
	print("GIRO_EFEITO inicio")


## Vortice do giro na leitura aprovada: faixa escura azul marinho
## girando por baixo, pinceladas ciano afiadas por cima no anel,
## centro claro no chao e anel externo de poeira cinza dissipando.
## Estilo e leitura copiados da referencia, nenhum asset copiado.
func _montar_vortice_giro(raio: float) -> void:
	for extra in _giro_extras:
		if is_instance_valid(extra["no"]):
			(extra["no"] as Node).queue_free()
	_giro_extras.clear()
	# Faixa escura em volta do corpo, atras das pinceladas ciano.
	var faixa := MeshInstance3D.new()
	faixa.name = "FaixaEscuraGiro"
	faixa.top_level = true
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = raio * 0.94
	cilindro.bottom_radius = raio * 1.0
	cilindro.height = _num("giro_anel_altura", 0.52) * 0.78
	cilindro.radial_segments = 48
	cilindro.rings = 1
	cilindro.cap_top = false
	cilindro.cap_bottom = false
	faixa.mesh = cilindro
	var mat_faixa := _material_faixa_escura("res://assets/aura/anel_giro_daiken.png", 0.92)
	mat_faixa.set_shader_parameter("repete_uv", Vector2(4.0, 1.0))
	mat_faixa.set_shader_parameter("rolagem_uv",
		Vector2(_num("giro_anel_velocidade", 2.4) * 0.92, 0.0))
	mat_faixa.set_shader_parameter("fade_vertical", 0.30)
	faixa.material_override = mat_faixa
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(faixa)
	_giro_extras.append({"no": faixa, "mat": mat_faixa, "tipo": "faixa", "y": _num("giro_anel_altura_corpo", 0.82)})
	# Vortice baixo rente ao chao, pilha de discos achatados como no
	# tutorial de tornado de energia: camadas de textura de onda
	# empilhadas, cada uma girando em velocidade propria, faixa
	# escura entre camadas claras e nucleo quente no meio.
	for camada in [["VorticeEscuroChao", true, 0.92, 2.75, 0.028, -3.2],
			["VorticeClaroChao", false, 0.95, 2.50, 0.042, 4.4],
			["VorticeEscuroMeio", true, 0.85, 2.05, 0.085, -6.0],
			["VorticeClaroMeio", false, 0.92, 1.70, 0.135, 7.6],
			["VorticeNucleo", false, 0.98, 1.15, 0.195, -9.5]]:
		var disco := MeshInstance3D.new()
		disco.name = camada[0]
		disco.top_level = true
		var quad := PlaneMesh.new()
		quad.size = Vector2.ONE
		disco.mesh = quad
		var mat_disco: ShaderMaterial
		if camada[1]:
			mat_disco = _material_faixa_escura("res://assets/aura/pulso_chao_daiken.png", camada[2])
		else:
			mat_disco = _material_efeito("res://assets/aura/pulso_chao_daiken.png", camada[2])
		disco.material_override = mat_disco
		disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disco)
		_giro_extras.append({"no": disco, "mat": mat_disco, "tipo": "disco",
			"y": camada[4], "tamanho": camada[3], "giro_vel": camada[5]})
	# Anel externo de poeira cinza, distorcao dissipando por erosao.
	var poeira := MeshInstance3D.new()
	poeira.name = "PoeiraGiro"
	poeira.top_level = true
	var quad_poeira := PlaneMesh.new()
	quad_poeira.size = Vector2.ONE
	poeira.mesh = quad_poeira
	var mat_poeira := _material_efeito("res://assets/aura/ruido_erosao.png", 0.34)
	mat_poeira.set_shader_parameter("cor_borda", Color(0.32, 0.34, 0.40))
	mat_poeira.set_shader_parameter("cor_meio", Color(0.55, 0.58, 0.64))
	mat_poeira.set_shader_parameter("cor_nucleo", Color(0.75, 0.78, 0.84))
	mat_poeira.set_shader_parameter("intensidade", 0.85)
	mat_poeira.set_shader_parameter("repete_uv", Vector2(2.0, 2.0))
	mat_poeira.set_shader_parameter("rolagem_uv", Vector2(0.35, 0.0))
	mat_poeira.set_shader_parameter("janela_raio_min", 0.52)
	mat_poeira.set_shader_parameter("janela_raio_max", 0.99)
	poeira.material_override = mat_poeira
	poeira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(poeira)
	_giro_extras.append({"no": poeira, "mat": mat_poeira, "tipo": "disco",
		"y": 0.055, "tamanho": 3.3})


## Pilha de discos achatados do impacto, tecnica do tutorial de
## tornado de energia traduzida para o Godot: camadas de textura de
## onda empilhadas rente ao chao, cada uma girando em velocidade
## propria, erosao de alfa animada, escala ao longo da vida, faixa
## escura de contraste entre camadas claras e nucleo quente no meio.
func _pilha_discos_impacto(centro: Vector3) -> void:
	var tamanho := _num("mortal_impacto_tamanho", 2.7)
	var duracao := _num("mortal_impacto_duracao", 0.55)
	# [escuro, escala, atraso, altura, velocidade de giro, alfa]
	var camadas := [
		[true, 1.14, 0.00, 0.030, -2.6, 0.90],
		[false, 1.00, 0.02, 0.045, 3.4, 0.85],
		[true, 0.80, 0.06, 0.085, -4.6, 0.82],
		[false, 0.64, 0.09, 0.130, 6.0, 0.90],
		[false, 0.42, 0.12, 0.185, -7.5, 0.95],
	]
	for camada in camadas:
		if camada[0]:
			_soltar_pulso_escuro(centro, tamanho * float(camada[1]),
				duracao, float(camada[2]), float(camada[3]), float(camada[4]))
		else:
			_soltar_pulso_chao(centro, tamanho * float(camada[1]),
				duracao, "res://assets/aura/pulso_chao_daiken.png",
				float(camada[5]), float(camada[2]), float(camada[3]),
				float(camada[4]))


## Fragmentos escuros e faiscas orbitando o vortice, pecinhas
## texturizadas girando em volta do centro e subindo um pouco.
func _soltar_orbitas(centro: Vector3, duracao: float, raio_base: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218
	for i in range(26):
		var escuro := i % 3 == 0
		var mi := MeshInstance3D.new()
		mi.name = "FragmentoOrbita" if escuro else "FaiscaOrbita"
		mi.top_level = true
		var quad := QuadMesh.new()
		var tam := rng.randf_range(0.10, 0.22) if escuro else rng.randf_range(0.07, 0.15)
		quad.size = Vector2(tam, tam * 1.7)
		mi.mesh = quad
		var mat: ShaderMaterial
		if escuro:
			mat = _material_faixa_escura("res://assets/aura/filete_energia_daiken.png", 0.92)
		else:
			mat = _material_efeito("res://assets/aura/filete_energia_daiken.png", 0.95)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_orbitas.append({"no": mi, "mat": mat, "centro": centro, "t": 0.0,
			"dur": duracao * rng.randf_range(0.8, 1.15),
			"angulo": rng.randf_range(0.0, TAU),
			"raio": raio_base * rng.randf_range(0.55, 1.15),
			"altura": rng.randf_range(0.06, 0.55),
			"velocidade": rng.randf_range(5.5, 9.5) * (1.0 if i % 2 == 0 else 0.8)})


func _atualizar_orbitas(dt: float) -> void:
	for orbita in _orbitas.duplicate():
		orbita["t"] = float(orbita["t"]) + dt
		var progresso := clampf(float(orbita["t"]) / maxf(0.05, float(orbita["dur"])), 0.0, 1.0)
		orbita["angulo"] = float(orbita["angulo"]) + dt * float(orbita["velocidade"])
		var raio := float(orbita["raio"]) * lerpf(0.55, 1.25, progresso)
		var centro: Vector3 = orbita["centro"]
		var no := orbita["no"] as MeshInstance3D
		no.global_position = Vector3(
			centro.x + cos(float(orbita["angulo"])) * raio,
			float(orbita["altura"]) + progresso * 0.35,
			centro.z + sin(float(orbita["angulo"])) * raio)
		no.global_rotation = Vector3(deg_to_rad(-60.0), -float(orbita["angulo"]), 0)
		(orbita["mat"] as ShaderMaterial).set_shader_parameter("progresso", progresso)
		if progresso >= 1.0:
			_orbitas.erase(orbita)
			no.queue_free()


func _centro_corpo() -> Vector3:
	var anexo = _anexos.get("quadril")
	if anexo != null:
		var p: Vector3 = (anexo as Node3D).global_position
		return Vector3(p.x, 0.0, p.z)
	return Vector3(global_position.x, 0.0, global_position.z)


func _atualizar_animacoes_novas(dt: float) -> void:
	# Mortal: impacto e escudo no pouso, perto do fim do clipe.
	if _mortal_t >= 0.0:
		_mortal_t += dt
		var pouso := _num("mortal_pouso_tempo", 0.34)
		if not _mortal_impacto_feito and _mortal_t >= pouso:
			_mortal_impacto_feito = true
			var centro := _centro_corpo()
			_pilha_discos_impacto(centro)
			_soltar_clarao(centro, 1.5, 0.32)
			_soltar_orbitas(centro, 0.65, 1.05)
			_acender_escudo()
			for rastro in _rastros:
				rastro["ativo"] = false
			print("MORTAL_EFEITO pouso centro=", centro)
		if _mortal_t >= 0.85:
			_mortal_t = -1.0
	# Giro: anel acompanhando o corpo e pulso no fim da volta.
	if _giro_t >= 0.0:
		_giro_t += dt
		if _anel_giro != null and is_instance_valid(_anel_giro):
			var centro := _centro_corpo()
			_anel_giro.global_position = Vector3(centro.x,
				_num("giro_anel_altura_corpo", 0.82), centro.z)
			_anel_giro.rotation.y -= dt * _num("giro_anel_giro", 9.0)
			var mat := _anel_giro.material_override as ShaderMaterial
			var dur := _num("giro_duracao", 0.50)
			mat.set_shader_parameter("progresso",
				clampf(_giro_t / (dur + 0.25), 0.0, 1.0))
			var escala := lerpf(0.55, 1.0, clampf(_giro_t / 0.16, 0.0, 1.0))
			_anel_giro.scale = Vector3(escala, 1.0, escala)
			for extra in _giro_extras:
				var no_extra := extra["no"] as MeshInstance3D
				no_extra.global_position = Vector3(centro.x, float(extra["y"]), centro.z)
				no_extra.rotation.y += dt * float(extra.get("giro_vel", -_num("giro_anel_giro", 9.0)))
				(extra["mat"] as ShaderMaterial).set_shader_parameter("progresso",
					clampf(_giro_t / (dur + 0.25), 0.0, 1.0))
				if extra["tipo"] == "disco":
					var sd := float(extra["tamanho"]) * escala
					no_extra.scale = Vector3(sd, 1.0, sd)
				else:
					no_extra.scale = Vector3(escala, 1.0, escala)
		var fim := _num("giro_pulso_tempo", 0.42)
		if not _giro_pulso_feito and _giro_t >= fim:
			_giro_pulso_feito = true
			_soltar_pulso_escuro(_centro_corpo(), _num("giro_pulso_tamanho", 3.1) * 1.12,
				_num("giro_pulso_duracao", 0.60))
			_soltar_pulso_chao(_centro_corpo(), _num("giro_pulso_tamanho", 3.1),
				_num("giro_pulso_duracao", 0.60),
				"res://assets/aura/pulso_chao_daiken.png", 0.9)
			for rastro in _rastros:
				rastro["ativo"] = false
			print("GIRO_EFEITO pulso fim")
		if _giro_t >= 0.95:
			_giro_t = -1.0
			if _anel_giro != null and is_instance_valid(_anel_giro):
				_anel_giro.queue_free()
				_anel_giro = null
			for extra in _giro_extras:
				if is_instance_valid(extra["no"]):
					(extra["no"] as Node).queue_free()
			_giro_extras.clear()
	# Rastros seguindo os ossos e sumindo por idade.
	for rastro in _rastros.duplicate():
		_atualizar_rastro(rastro, dt)
		if not rastro["ativo"] and (rastro["pontos"] as Array).is_empty():
			(rastro["no"] as Node).queue_free()
			_rastros.erase(rastro)
	# Pulsos de chao e clarao expandindo e dissipando.
	for pulso in _pulsos.duplicate():
		pulso["t"] = float(pulso["t"]) + dt
		var no := pulso["no"] as MeshInstance3D
		if float(pulso["t"]) < 0.0:
			no.visible = false
			continue
		no.visible = true
		var progresso := clampf(float(pulso["t"]) / maxf(0.05, float(pulso["dur"])), 0.0, 1.0)
		var tamanho: float = pulso["tamanho"]
		var abertura := 1.0 - pow(1.0 - progresso, 2.0)
		if pulso["tipo"] == "chao":
			var s := lerpf(tamanho * 0.25, tamanho, abertura)
			no.scale = Vector3(s, 1.0, s)
			no.rotation.y += dt * float(pulso.get("giro_vel", 0.9))
		else:
			var s := lerpf(tamanho * 0.4, tamanho, abertura)
			no.scale = Vector3(s, s, s)
			no.global_rotation = Vector3(deg_to_rad(-60.0), 0, 0)
		(pulso["mat"] as ShaderMaterial).set_shader_parameter("progresso", progresso)
		if progresso >= 1.0:
			_pulsos.erase(pulso)
			no.queue_free()
	# Escudo de onda do fim do mortal, borda brilhando sem tampar.
	if _escudo != null and is_instance_valid(_escudo):
		var centro := _centro_corpo()
		_escudo.global_position = Vector3(centro.x, 1.02, centro.z)


## Escudo de onda do Shift acendendo no fim do mortal, esfera
## texturizada com borda pela vista, some por erosao.
func _acender_escudo() -> void:
	if _escudo != null and is_instance_valid(_escudo):
		_escudo.queue_free()
	_escudo = MeshInstance3D.new()
	_escudo.name = "EscudoOnda"
	_escudo.top_level = true
	var esfera := SphereMesh.new()
	esfera.radius = _num("mortal_escudo_raio", 0.95)
	esfera.height = esfera.radius * 2.0
	esfera.radial_segments = 40
	esfera.rings = 20
	_escudo.mesh = esfera
	var mat := _material_efeito("res://assets/aura/escudo_onda_daiken.png", 0.60)
	mat.set_shader_parameter("intensidade", _num("efeitos_intensidade", 1.3) * 0.85)
	mat.set_shader_parameter("repete_uv", Vector2(2.0, 1.0))
	mat.set_shader_parameter("rolagem_uv", Vector2(0.12, 0.0))
	mat.set_shader_parameter("borda_vista", 1.0)
	_escudo.material_override = mat
	_escudo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_escudo)
	var centro := _centro_corpo()
	_escudo.global_position = Vector3(centro.x, 1.02, centro.z)
	_escudo.scale = Vector3.ONE * 0.55
	var dur := _num("mortal_escudo_duracao", 0.95)
	var tween := create_tween()
	tween.tween_property(_escudo, "scale", Vector3.ONE, 0.22)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(
		func(v: float): mat.set_shader_parameter("progresso", v),
		0.0, 1.0, dur)
	tween.tween_callback(func():
		if is_instance_valid(_escudo):
			_escudo.queue_free()
			_escudo = null)
	print("MORTAL_EFEITO escudo aceso")
