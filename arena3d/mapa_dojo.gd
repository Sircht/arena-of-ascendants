extends "res://arena3d/mapa_base.gd"

# MAPA DO DOJO — mapa único e novo do treino (decisão de Christopher em 16/12/2026),
# no lugar da base limpa da Arena dos Anéis. Plataforma de madeira clara flutuando,
# tatame no meio, centro marcado, bordas baixas legíveis com colisão, biombo e
# estandartes ao fundo (norte), postes de canto com lanterna e postes de treino.
# Sem parede de mapa de partida, sem pilar, baú, meteoro, zona, carta ou evento.
#
# Números em data/dojo.json, bloco mapa. Texturas pintadas em arquivo, editáveis
# trocando o PNG: assets/arena3d/dojo_tatame.png, dojo_madeira.png, dojo_centro.png,
# dojo_biombo.png e dojo_estandarte.png. Sem o arquivo, a peça fica na cor de reserva.
# Cada peça é uma função separada: para mudar uma, mexa só nela.

var cfg: Dictionary = {}
var _mats_dojo := {}


func _init() -> void:
	cfg = _ler_mapa_dojo()
	larg = float(cfg.get("largura_m", 40.0))
	prof = float(cfg.get("profundidade_m", 28.0))
	# só as bordas baixas colidem, e a colisão é exatamente o retângulo desenhado
	solidos = _bordas_solidos()
	props = []
	pontos_loot = []
	pontos_spawn = [[-6.7, 0.0]]
	moitas = []
	altos = []   # nada aqui bloqueia visão: borda e biombo ficam abaixo de ALTURA_VISAO


static func _ler_mapa_dojo() -> Dictionary:
	if not FileAccess.file_exists("res://data/dojo.json"):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
	if d is Dictionary:
		var m = d.get("mapa", {})
		return m if m is Dictionary else {}
	return {}


# bordas baixas nos quatro lados do tatame: [x, z, largura, profundidade, altura, tipo]
func _bordas_solidos() -> Array:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	var tp := float(cfg.get("tatame_profundidade_m", 20.0))
	var alt := float(cfg.get("borda_altura_m", 0.55))
	var esp := float(cfg.get("borda_espessura_m", 0.45))
	var x := tl * 0.5 + esp * 0.5
	var z := tp * 0.5 + esp * 0.5
	return [
		[0.0, -z, tl + esp * 2.0, esp, alt, "borda_dojo"],
		[0.0, z, tl + esp * 2.0, esp, alt, "borda_dojo"],
		[-x, 0.0, esp, tp, alt, "borda_dojo"],
		[x, 0.0, esp, tp, alt, "borda_dojo"],
	]


func construir_async() -> void:
	construir()
	await get_tree().process_frame


func construir() -> void:
	_ambiente()   # céu, sol e nuvens da casa, herdados de mapa_base.gd
	_plataforma()
	_tatame()
	_centro()
	_bordas()
	_postes_canto()
	_biombo_norte()
	_estandartes()
	_postes_treino()
	_petalas()
	_fundo_epico()


# ------------------------------------------------------------------ peças
# plataforma de madeira clara com saia de rocha por baixo: o Dojo flutua igual a arena
func _plataforma() -> void:
	var alt := float(cfg.get("plataforma_altura_m", 1.0))
	_caixa_dojo(Vector3(larg, alt, prof), Vector3(0, -alt * 0.5, 0), "madeira", Vector2(6, 4))
	# friso dourado fino na quina da plataforma, leitura de borda a 60 graus
	_caixa_cor(Vector3(larg + 0.24, 0.14, prof + 0.24), Vector3(0, -0.1, 0),
		Color(0.72, 0.52, 0.22), 0.45, 0.4)
	var rocha := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = larg * 0.42
	cone.bottom_radius = 4.0
	cone.height = 13.0
	cone.radial_segments = 20
	rocha.mesh = cone
	rocha.material_override = _mat("rocha")
	rocha.position = Vector3(0, -alt - 6.2, 0)
	rocha.scale = Vector3(1.0, 1.0, prof / larg)
	rocha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rocha)


func _tatame() -> void:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	var tp := float(cfg.get("tatame_profundidade_m", 20.0))
	_plano_dojo(Vector2(tl, tp), Vector3(0, 0.03, 0), "tatame", false)


# centro marcado: anel dourado e estrela de quatro pontas pintados em PNG transparente
func _centro() -> void:
	var r := float(cfg.get("centro_raio_m", 3.5))
	_plano_dojo(Vector2(r * 2.0, r * 2.0), Vector3(0, 0.06, 0), "centro", true)


func _bordas() -> void:
	for s in solidos:
		var x := float(s[0])
		var z := float(s[1])
		var l := float(s[2])
		var p := float(s[3])
		var alt := float(s[4])
		_caixa_dojo(Vector3(l, alt, p), Vector3(x, alt * 0.5, z), "madeira", Vector2(4, 1))
		# tampo dourado: a borda lê de longe sem virar parede
		_caixa_cor(Vector3(l + 0.08, 0.09, p + 0.08), Vector3(x, alt + 0.045, z),
			Color(0.78, 0.56, 0.24), 0.5, 0.38)


func _postes_canto() -> void:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	var tp := float(cfg.get("tatame_profundidade_m", 20.0))
	var alt := float(cfg.get("poste_canto_altura_m", 1.15))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pos := Vector3(sx * (tl * 0.5 + 0.7), 0, sz * (tp * 0.5 + 0.7))
			_caixa_dojo(Vector3(0.34, alt, 0.34), pos + Vector3(0, alt * 0.5, 0),
				"madeira", Vector2(1, 1))
			_esfera(0.24, pos + Vector3(0, alt + 0.26, 0), "lampada")


# biombo de papel ao fundo (norte): identidade do Dojo sem esconder o treino
func _biombo_norte() -> void:
	var alt := float(cfg.get("biombo_altura_m", 2.0))
	var z := -prof * 0.5 + 1.1
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(larg * 0.72, alt)
	mi.mesh = quad
	mi.material_override = _mat_dojo("biombo", Vector2(3, 1), false)
	mi.position = Vector3(0, alt * 0.5, z)
	add_child(mi)
	# travessa de madeira em cima e embaixo do biombo
	_caixa_dojo(Vector3(larg * 0.74, 0.16, 0.18), Vector3(0, alt + 0.08, z), "madeira", Vector2(6, 1))
	_caixa_dojo(Vector3(larg * 0.74, 0.16, 0.18), Vector3(0, 0.08, z), "madeira", Vector2(6, 1))


func _estandartes() -> void:
	var z := -prof * 0.5 + 1.35
	for sx in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.7, 3.1)
		mi.mesh = quad
		mi.material_override = _mat_dojo("estandarte", Vector2.ONE, true)
		mi.position = Vector3(sx * larg * 0.3, 1.95, z)
		add_child(mi)
		_caixa_dojo(Vector3(2.0, 0.12, 0.12), Vector3(sx * larg * 0.3, 3.56, z),
			"madeira", Vector2(2, 1))


# postes de treino de palha no lado leste, fora do tatame: cenário, sem colisão
func _postes_treino() -> void:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	for i in range(3):
		var pos := Vector3(tl * 0.5 + 2.2, 0, -5.0 + i * 5.0)
		_caixa_dojo(Vector3(0.3, 1.5, 0.3), pos + Vector3(0, 0.75, 0), "madeira", Vector2(1, 1))
		var alvo := MeshInstance3D.new()
		var anel := TorusMesh.new()
		anel.inner_radius = 0.34
		anel.outer_radius = 0.52
		anel.rings = 20
		anel.ring_segments = 10
		alvo.mesh = anel
		alvo.material_override = _mat_cor(Color(0.82, 0.68, 0.4), 0.0, 0.95)
		alvo.position = pos + Vector3(0, 1.35, 0)
		alvo.rotation_degrees = Vector3(0, 90, 0)
		add_child(alvo)


func _petalas() -> void:
	var poeira := GPUParticles3D.new()
	poeira.amount = 70
	poeira.lifetime = 8.0
	poeira.preprocess = 8.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(larg * 0.45, 0.4, prof * 0.45)
	pm.direction = Vector3(0.25, -1, 0.1)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.color = Color(1.0, 0.78, 0.84, 0.8)
	poeira.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.09)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(1.0, 0.8, 0.86, 0.85)
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = qm
	poeira.draw_pass_1 = quad
	poeira.position = Vector3(0, 5.5, 0)
	poeira.visibility_aabb = AABB(Vector3(-larg * 0.6, -6, -prof * 0.6),
		Vector3(larg * 1.2, 14, prof * 1.2))
	add_child(poeira)


# ------------------------------------------------------------------ materiais próprios
func _mat_dojo(nome: String, repete: Vector2, transparente: bool) -> StandardMaterial3D:
	var chave := nome + "|" + str(repete) + "|" + str(transparente)
	if _mats_dojo.has(chave):
		return _mats_dojo[chave]
	var m := StandardMaterial3D.new()
	var caminho := str(cfg.get("texturas", {}).get(nome, ""))
	if caminho != "" and ResourceLoader.exists(caminho):
		m.albedo_texture = load(caminho)
	else:
		m.albedo_color = _cor_reserva(nome)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_scale = Vector3(repete.x, repete.y, 1)
	m.roughness = 0.92
	if transparente:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.next_pass = _zona_superficie()
	_mats_dojo[chave] = m
	return m


func _cor_reserva(nome: String) -> Color:
	match nome:
		"tatame":
			return Color(0.72, 0.68, 0.45)
		"madeira":
			return Color(0.76, 0.58, 0.36)
		"centro":
			return Color(0.85, 0.64, 0.28)
		"biombo":
			return Color(0.93, 0.88, 0.76)
		"estandarte":
			return Color(0.12, 0.24, 0.62)
	return Color(1, 1, 1)


func _mat_cor(cor: Color, metalico: float, rugosidade: float) -> StandardMaterial3D:
	var chave := "cor|" + str(cor)
	if _mats_dojo.has(chave):
		return _mats_dojo[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metalico
	m.roughness = rugosidade
	m.next_pass = _zona_superficie()
	_mats_dojo[chave] = m
	return m


func _caixa_dojo(tam: Vector3, pos: Vector3, nome: String, repete: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat_dojo(nome, repete, false)
	mi.position = pos
	add_child(mi)


func _caixa_cor(tam: Vector3, pos: Vector3, cor: Color, metalico: float, rugosidade: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat_cor(cor, metalico, rugosidade)
	mi.position = pos
	add_child(mi)


func _plano_dojo(tam: Vector2, pos: Vector3, nome: String, transparente: bool) -> void:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = tam
	mi.mesh = plano
	mi.material_override = _mat_dojo(nome, Vector2.ONE, transparente)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _fundo_epico() -> void:
	# ilhas flutuantes e nevoa violeta ao redor do Dojo (so cenario, sem colisao)
	var mat_rocha := StandardMaterial3D.new()
	mat_rocha.albedo_color = Color(0.23, 0.16, 0.34)
	var mat_topo := StandardMaterial3D.new()
	mat_topo.albedo_color = Color(0.35, 0.24, 0.52)
	var mat_nevoa := StandardMaterial3D.new()
	mat_nevoa.albedo_color = Color(0.55, 0.35, 0.85, 0.28)
	mat_nevoa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_nevoa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(14):
		var ang := TAU * float(i) / 14.0 + 0.23 * float(i % 3)
		var dist := 46.0 + 9.0 * float(i % 4)
		var pos := Vector3(cos(ang) * dist, -4.0 + 3.0 * float(i % 5), sin(ang) * dist)
		var ilha := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 3.2 + float(i % 3)
		cone.bottom_radius = 0.25
		cone.height = 5.0 + float(i % 4)
		ilha.mesh = cone
		ilha.material_override = mat_rocha
		ilha.position = pos
		add_child(ilha)
		var topo := MeshInstance3D.new()
		var disco := CylinderMesh.new()
		disco.top_radius = cone.top_radius
		disco.bottom_radius = cone.top_radius
		disco.height = 0.5
		topo.mesh = disco
		topo.material_override = mat_topo
		topo.position = pos + Vector3(0, cone.height * 0.5, 0)
		add_child(topo)
	for i in range(8):
		var ang2 := TAU * float(i) / 8.0
		var nevoa := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 10.0 + 3.0 * float(i % 3)
		esfera.height = esfera.radius * 0.55
		nevoa.mesh = esfera
		nevoa.material_override = mat_nevoa
		nevoa.position = Vector3(cos(ang2) * 52.0, -7.0, sin(ang2) * 52.0)
		add_child(nevoa)
