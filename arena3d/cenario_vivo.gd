extends Node3D
# ITENS 1, 2, 3 e 6 (15/12/2026): iluminação de preenchimento, falésias com
# blending de bioma, personalidade de cada quadrante, geografia visual menos
# simétrica. Astrolábio, pilares do centro e trecos rosa removidos a pedido
# de Christopher em 15/12/2026: poluíam a leitura do combate.
# Só desenho: nada aqui entra em sólidos, instâncias, fog ou rede. Números em
# data/mapa_visual.json, bloco "itens_12367". Quem cria: mapa_modular.gd.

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


# Item 3: o ar de cada quadrante. Os marcos e props são do kit (arena3d/props_biomas.gd).
func _personalidade_biomas(_mapa) -> void:
	var c := _n("marco_canto_m", 24.0)
	_particulas(Vector3(c, 3.2, -c), Color(0.9, 0.97, 1.0, 0.8), 60, 0.25)      # NE gelo: neve fina
	_particulas(Vector3(c, 1.6, c), Color(1.0, 0.55, 0.25, 0.85), 70, 0.7)      # SE lava: brasas subindo
	_particulas(Vector3(-c, 2.4, -c), Color(1.0, 0.9, 0.55, 0.75), 45, 0.3)     # NO jardim: pólen
	_particulas(Vector3(-c, 1.6, c), Color(0.95, 0.82, 0.58, 0.55), 55, 0.9)    # SO deserto: areia no vento
	_particulas(Vector3(0, 1.2, 0), Color(0.65, 0.9, 1.0, 0.8), 80, 1.1)        # centro: energia celestial


func _particulas(pos: Vector3, cor: Color, qtd: int, subida: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = qtd
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9.0, 0.8, 9.0) if pos.length() > 5.0 else Vector3(3.2, 0.6, 3.2)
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
