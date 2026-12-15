extends Node3D
# ITENS 1, 2, 3, 6 e 7 (15/12/2026): iluminação de preenchimento, falésias com
# blending de bioma, personalidade de cada quadrante, geografia visual menos
# simétrica e o astrolábio celestial fragmentado ao redor da arena.
# Só desenho: nada aqui entra em sólidos, instâncias, fog ou rede. Números em
# data/mapa_visual.json, bloco "itens_12367". Quem cria: mapa_modular.gd.

var astrolabio_aneis := 0
var pedras_suspensas := 0
var props_biomas := 0
var falesias_extras := 0
var _aneis: Array = []
var _tempo := 0.0
var _cfg: Dictionary = {}


func montar(mapa) -> void:
	var dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapa_visual.json"))
	if dados is Dictionary:
		_cfg = dados.get("itens_12367", {})
	if not bool(_cfg.get("ativo", true)):
		return
	_luz_preenchimento()
	_falesias_blending(mapa)
	_personalidade_biomas(mapa)
	_astrolabio(mapa)


func _n(chave: String, padrao: float) -> float:
	return float(_cfg.get(chave, padrao))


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


func _cone(raio: float, altura: float, pos: Vector3, cor: Color, emissao := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = raio
	cm.height = altura
	cm.radial_segments = 7
	mi.mesh = cm
	mi.material_override = _mat(cor, emissao)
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
	# NW jardim: árvore antiga, cogumelos e flores
	_caixa(Vector3(0.9, 3.6, 0.9), Vector3(-c + 2, 1.8, -c + 2), Color("6b4a33"), 12)
	for d in [[0, 5.2, 0, 3.4], [-1.8, 4.3, 0.6, 2.4], [1.9, 4.5, -0.5, 2.6]]:
		var copa := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = d[3]
		sm.height = d[3] * 1.5
		sm.radial_segments = 9
		sm.rings = 6
		copa.mesh = sm
		copa.material_override = _mat(Color("5d8f3e"))
		copa.position = Vector3(-c + 2 + d[0], d[1], -c + 2 + d[2])
		copa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(copa)
	for p in [[-c + 5.5, -c + 4.5], [-c + 4.2, -c + 6.2], [-c + 6.8, -c + 2.6]]:
		_caixa(Vector3(0.28, 0.7, 0.28), Vector3(p[0], 0.35, p[1]), Color("e8dcc4"))
		_cone(0.75, 0.55, Vector3(p[0], 0.95, p[1]), Color("c94f4f"))
	_particulas(Vector3(-c + 4, 2.4, -c + 4), Color(1.0, 0.9, 0.55, 0.75), 45, 0.3)
	# SW deserto: ruína de arenito e tecido ao vento
	_caixa(Vector3(3.2, 2.8, 0.8), Vector3(-c + 3, 1.4, c - 3), Color("cfa96e"), 24)
	_caixa(Vector3(0.8, 4.0, 0.8), Vector3(-c + 5.2, 2.0, c - 4.4), Color("bf985c"), 24)
	_caixa(Vector3(2.4, 0.12, 1.5), Vector3(-c + 4.4, 3.4, c - 3.6), Color("b84a5a"), 38)
	_particulas(Vector3(-c + 4, 1.6, c - 4), Color(0.95, 0.82, 0.58, 0.55), 55, 0.9)
	# centro: templo ancestral, 4 pilares baixos e energia celestial
	for a in range(4):
		var ang := TAU * a / 4.0 + 0.4
		var p := Vector3(cos(ang), 0, sin(ang)) * 7.4
		_caixa(Vector3(0.65, 2.6, 0.65), p + Vector3(0, 1.3, 0), Color("a99a7d"), rad_to_deg(ang))
		_caixa(Vector3(0.9, 0.3, 0.9), p + Vector3(0, 2.75, 0), Color("c9a25a"), rad_to_deg(ang), 0.35)
	_particulas(Vector3(0, 1.2, 0), Color(0.65, 0.9, 1.0, 0.8), 80, 1.1)
	props_biomas = 17


func _pinheiro_nevado(pos: Vector3) -> void:
	_caixa(Vector3(0.45, 1.6, 0.45), pos + Vector3(0, 0.8, 0), Color("5d4230"))
	_cone(1.9, 2.6, pos + Vector3(0, 2.6, 0), Color("3d6b5a"))
	_cone(1.45, 2.2, pos + Vector3(0, 4.1, 0), Color("4a7d68"))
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
	quad.size = Vector2(0.13, 0.13)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = cor
	quad.material = m
	p.mesh = quad
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


# Item 7: astrolábio fragmentado. Arcos dourados com falhas, pedras suspensas
# e runas ciano, girando devagar. Falha maior no sul para não tapar a câmera.
func _astrolabio(mapa) -> void:
	var raio_base := _n("astrolabio_raio_m", 49.0)
	var altura := _n("astrolabio_altura_m", 17.0)
	var ouro := Color("c9a25a")
	for anel in range(3):
		var raiz := Node3D.new()
		raiz.name = "AstrolabioAnel%d" % anel
		raiz.position = Vector3(0, altura + anel * 2.6, 0)
		raiz.rotation_degrees = Vector3(14 - anel * 9, anel * 37, 6 - anel * 5)
		add_child(raiz)
		_aneis.append([raiz, 0.012 + anel * 0.007])
		var raio := raio_base - anel * 4.5
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var rng := RandomNumberGenerator.new()
		rng.seed = 700 + anel
		var ang := 0.0
		while ang < TAU:
			var arco := rng.randf_range(0.5, 1.15)
			# falha no sul (ângulo perto de PI/2 no eixo z positivo)
			var meio := ang + arco * 0.5
			if absf(wrapf(meio - PI * 0.5, -PI, PI)) > 0.62:
				_arco(st, raio, ang, ang + arco, 0.17 - anel * 0.03, ouro.darkened(anel * 0.12))
				astrolabio_aneis += 1
			ang += arco + rng.randf_range(0.14, 0.4)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := _mat(ouro, 0.22, 0.65)
		m.vertex_color_use_as_albedo = true
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
		# pedras suspensas e runas presas ao anel
		for k in range(7):
			var a := TAU * k / 7.0 + anel * 0.5
			if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.55:
				continue
			var pedra := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rng.randf_range(0.55, 1.05)
			sm.height = sm.radius * rng.randf_range(1.5, 2.3)
			sm.radial_segments = 7
			sm.rings = 5
			pedra.mesh = sm
			pedra.material_override = _mat(Color("6e6252"))
			pedra.position = Vector3(cos(a) * raio, rng.randf_range(-1.6, 1.2), sin(a) * raio)
			pedra.rotation_degrees = Vector3(rng.randf_range(-24, 24), rng.randf_range(0, 180), 0)
			pedra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raiz.add_child(pedra)
			pedras_suspensas += 1
			var runa := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.55, 0.85)
			runa.mesh = q
			var rm := _mat(Color(0.45, 0.9, 1.0, 0.85), 1.5)
			rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			runa.material_override = rm
			runa.position = Vector3(cos(a + 0.22) * raio, 1.5, sin(a + 0.22) * raio)
			runa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raiz.add_child(runa)


func _arco(st: SurfaceTool, raio: float, a0: float, a1: float, esp: float, cor: Color) -> void:
	var passos := maxi(4, int((a1 - a0) * 22.0))
	var anterior: Array = []
	for i in range(passos + 1):
		var a := lerpf(a0, a1, float(i) / passos)
		var dir := Vector3(cos(a), 0, sin(a))
		var atual: Array = [dir * (raio - esp) - Vector3.UP * esp, dir * (raio - esp) + Vector3.UP * esp,
			dir * (raio + esp) + Vector3.UP * esp, dir * (raio + esp) - Vector3.UP * esp]
		if i > 0:
			for j in range(4):
				var j2 := (j + 1) % 4
				st.set_color(cor if j == 1 else cor.darkened(0.28))
				for v in [anterior[j], anterior[j2], atual[j], atual[j], anterior[j2], atual[j2]]:
					st.add_vertex(v)
		anterior = atual


func _process(dt: float) -> void:
	_tempo += dt
	for par in _aneis:
		(par[0] as Node3D).rotation.y += dt * float(par[1])
		(par[0] as Node3D).position.y += sin(_tempo * 0.35 + float(par[1]) * 90.0) * dt * 0.12
