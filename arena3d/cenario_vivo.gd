extends Node3D
# ITENS 1, 2, 3 e 6 (15/12/2026): iluminação de preenchimento, falésias com
# blending de bioma, personalidade de cada quadrante, geografia visual menos
# simétrica. Astrolábio, pilares do centro e trecos rosa removidos a pedido
# de Christopher em 15/12/2026: poluíam a leitura do combate.
# Só desenho: nada aqui entra em sólidos, instâncias, fog ou rede. Números em
# data/mapa_visual.json, bloco "itens_12367". Quem cria: mapa_modular.gd.

var props_biomas := 0
var falesias_extras := 0
var _cfg: Dictionary = {}


func montar(mapa) -> void:
	var dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapa_visual.json"))
	if dados is Dictionary:
		_cfg = dados.get("itens_12367", {})
	if not bool(_cfg.get("ativo", true)):
		return
	_luz_preenchimento()
	# segunda camada removida em 15/12/2026: lâminas mal formadas penduradas na falésia
	_personalidade_biomas(mapa)


func _n(chave: String, padrao: float) -> float:
	return float(_cfg.get(chave, padrao))


# Vegetacao pintada: mesma textura e paleta da copa/moita do kit (data).
func _mat_vegetacao(textura: String, tinta: String, escala: float) -> StandardMaterial3D:
	var dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapa_visual.json"))
	var pal: Dictionary = dados.get("vegetacao_pintada", {}) if dados is Dictionary else {}
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/arena3d/%s.png" % textura)
	m.albedo_color = Color(str(pal.get(tinta, "ffffff")))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(escala, escala, escala)
	m.roughness = 0.95
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _mat(cor: Color, emissao := 0.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.92
	m.metallic = metal
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	return m


func _caixa(tam: Vector3, pos: Vector3, cor: Color, giro := 0.0, emissao := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat(cor, emissao)
	mi.position = pos
	mi.rotation_degrees.y = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _cone(raio: float, altura: float, pos: Vector3, cor: Color, emissao := 0.0, vegetacao := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = raio
	cm.height = altura
	cm.radial_segments = 7
	mi.mesh = cm
	mi.material_override = _mat_vegetacao("folhas_geada", "gelo_base", 0.18) if vegetacao else _mat(cor, emissao)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# Item 1: sol quente já vem do mapa_base; aqui entra o preenchimento frio do
# céu e o brilho quente do centro, sem sombra nova (custo zero de shadow map).
func _luz_preenchimento() -> void:
	var frio := DirectionalLight3D.new()
	frio.name = "PreenchimentoFrio"
	frio.light_color = Color(0.62, 0.74, 1.0)
	frio.light_energy = _n("preenchimento_frio", 0.32)
	frio.shadow_enabled = false
	frio.rotation_degrees = Vector3(-52, 128, 0)
	add_child(frio)
	var centro := OmniLight3D.new()
	centro.name = "BrilhoCentro"
	centro.light_color = Color(1.0, 0.78, 0.42)
	centro.light_energy = _n("brilho_centro", 0.55)
	centro.omni_range = 17.0
	centro.omni_attenuation = 1.4
	centro.shadow_enabled = false
	centro.position = Vector3(0, 4.5, 0)
	add_child(centro)


# Item 2 + 6: segunda camada de falésia atrás da borda, alturas assimétricas,
# cor blendando com o bioma do quadrante (grama no topo, neve, areia, lava na base).
func _falesias_blending(mapa) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12367
	var meia_l: float = mapa.larg * 0.5
	var meia_p: float = mapa.prof * 0.5
	var passo := _n("falesia_passo_m", 4.4)
	var x := -meia_l
	while x <= meia_l:
		for z in [-meia_p - 2.2, meia_p + 2.2]:
			_rocha_blend(st, rng, Vector3(x + rng.randf_range(-1.2, 1.2), 0, z), z < 0)
		x += passo * rng.randf_range(0.8, 1.35)
	var z2 := -meia_p
	while z2 <= meia_p:
		for xx in [-meia_l - 2.2, meia_l + 2.2]:
			_rocha_blend(st, rng, Vector3(xx, 0, z2 + rng.randf_range(-1.2, 1.2)), z2 < 0)
		z2 += passo * rng.randf_range(0.8, 1.35)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "FalesiasBlending"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _rocha_blend(st: SurfaceTool, rng: RandomNumberGenerator, pos: Vector3, norte: bool) -> void:
	var leste := pos.x > 0
	# sul baixo para a câmera não tapar o combate; norte alto e irregular (item 6)
	var altura := rng.randf_range(1.9, 3.9) if norte else rng.randf_range(0.6, 1.4)
	if leste and norte:
		altura *= 1.18
	var raio := rng.randf_range(1.4, 2.3)
	var pedra := Color("8a7f6d")  # pedra quente da prévia, não lilás
	var base := Color("3a3340")
	var topo := Color("6f9a4a") if not leste and norte else Color("dfeef5") if norte else Color("d9b078") if not leste else Color("4a3542")
	var pico := pos + Vector3(rng.randf_range(-0.5, 0.5), altura, rng.randf_range(-0.5, 0.5))
	var anterior: Array = []
	for i in range(8):
		var ang := TAU * i / 7.0
		var lado := Vector3(cos(ang), 0, sin(ang)) * raio * rng.randf_range(0.82, 1.12)
		var atual: Array = [pos + lado + Vector3.DOWN * 2.6,
			pos.lerp(pico, 0.55) + lado * 0.72, pico + lado * 0.16]
		if i > 0:
			var cores := [base, pedra, topo]
			for j in range(2):
				st.set_color(cores[j].lerp(cores[j + 1], 0.45))
				for v in [anterior[j], anterior[j + 1], atual[j], atual[j], anterior[j + 1], atual[j + 1]]:
					st.add_vertex(v)
			st.set_color(topo)
			for v in [pico, atual[2], anterior[2]]:
				st.add_vertex(v)
		anterior = atual
	falesias_extras += 1
	# fenda de lava acesa na base do quadrante SE, igual à ref da rocha
	if leste and not norte and rng.randf() < 0.75:
		_caixa(Vector3(0.16, altura * 0.8, 0.16), pos + Vector3(-raio * 0.55, altura * 0.3, 0),
			Color("ff6a26"), rng.randf_range(-24, 24), 1.6)


# Item 3: cada quadrante ganha um marco próprio, fora das rotas (cantos).
func _personalidade_biomas(mapa) -> void:
	var c := _n("marco_canto_m", 31.5)
	# NE gelo: pinheiros nevados e ruína congelada
	for p in [[c, -c], [c - 4.5, -c + 1.5], [c - 1.0, -c + 5.0]]:
		_pinheiro_nevado(Vector3(p[0], 0, p[1]))
	_caixa(Vector3(2.6, 3.4, 0.7), Vector3(c - 6.5, 1.7, -c + 3.5), Color("9db8c4"), 18)
	_caixa(Vector3(0.7, 2.2, 0.7), Vector3(c - 5.2, 1.1, -c + 3.5), Color("7e9dab"), 18)
	_particulas(Vector3(c - 3, 3.2, -c + 3), Color(0.9, 0.97, 1.0, 0.8), 60, 0.25)
	# SE lava: forja com chaminé, brasas subindo
	_caixa(Vector3(3.4, 2.2, 2.8), Vector3(c - 2, 1.1, c - 2), Color("4c3a3a"), -14)
	_caixa(Vector3(0.8, 3.6, 0.8), Vector3(c - 0.6, 2.6, c - 2.8), Color("5d4545"), -14)
	_caixa(Vector3(1.5, 1.1, 0.3), Vector3(c - 3.2, 0.75, c - 0.9), Color("ff7a2e"), -14, 1.8)
	_particulas(Vector3(c - 0.6, 4.6, c - 2.8), Color(1.0, 0.55, 0.25, 0.85), 70, 0.7)
	# NW jardim: árvore antiga, flores
	_caixa(Vector3(0.9, 3.6, 0.9), Vector3(-c + 2, 1.8, -c + 2), Color("6b4a33"), 12)
	for d in [[0, 5.2, 0, 3.4], [-1.8, 4.3, 0.6, 2.4], [1.9, 4.5, -0.5, 2.6]]:
		var copa := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = d[3]
		sm.height = d[3] * 1.5
		sm.radial_segments = 9
		sm.rings = 6
		copa.mesh = sm
		copa.material_override = _mat_vegetacao("copa_pintada", "copa_tinta", 0.14)
		copa.position = Vector3(-c + 2 + d[0], d[1], -c + 2 + d[2])
		copa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(copa)
	_particulas(Vector3(-c + 4, 2.4, -c + 4), Color(1.0, 0.9, 0.55, 0.75), 45, 0.3)
	# SW deserto: ruína de arenito e tecido ao vento
	_caixa(Vector3(3.2, 2.8, 0.8), Vector3(-c + 3, 1.4, c - 3), Color("cfa96e"), 24)
	_caixa(Vector3(0.8, 4.0, 0.8), Vector3(-c + 5.2, 2.0, c - 4.4), Color("bf985c"), 24)
	_particulas(Vector3(-c + 4, 1.6, c - 4), Color(0.95, 0.82, 0.58, 0.55), 55, 0.9)
	# centro limpo: sem pilares, só energia celestial discreta
	_particulas(Vector3(0, 1.2, 0), Color(0.65, 0.9, 1.0, 0.8), 80, 1.1)
	props_biomas = 17


func _pinheiro_nevado(pos: Vector3) -> void:
	_caixa(Vector3(0.45, 1.6, 0.45), pos + Vector3(0, 0.8, 0), Color("5d4230"))
	_cone(1.9, 2.6, pos + Vector3(0, 2.6, 0), Color("3d6b5a"), 0.0, true)
	_cone(1.45, 2.2, pos + Vector3(0, 4.1, 0), Color("4a7d68"), 0.0, true)
	_cone(0.95, 1.7, pos + Vector3(0, 5.5, 0), Color("e8f4f8"))


func _particulas(pos: Vector3, cor: Color, qtd: int, subida: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = qtd
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.2, 0.6, 3.2)
	p.direction = Vector3(0.25, 1, -0.1)
	p.spread = 26.0
	p.gravity = Vector3(0, subida * 0.22, 0)
	p.initial_velocity_min = subida * 0.5
	p.initial_velocity_max = subida
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = cor
	m.albedo_texture = _textura_poeira()
	quad.material = m
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0))
	rampa.add_point(0.25, Color(1, 1, 1, 1))
	rampa.add_point(0.7, Color(1, 1, 1, 0.7))
	rampa.set_color(3, Color(1, 1, 1, 0))
	p.color_ramp = rampa
	p.mesh = quad
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


var _poeira: Texture2D

# Poeira dourada e fagulha ciano redondas, com miolo claro e borda que some.
# Sem isto a partícula é um quadradinho branco chapado.
func _textura_poeira() -> Texture2D:
	if _poeira != null:
		return _poeira
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * (0.55 + 0.45 * a)))
	_poeira = ImageTexture.create_from_image(img)
	return _poeira
