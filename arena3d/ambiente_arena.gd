extends Node
# AMBIÊNCIA DA ARENA 3D: color grade quente/celestial, vinheta, fog de profundidade, luz do sol,
# sombras de contato falsas, água/lava/gelo animados e poeira no ar.
# Quem cria: arena3d/jogo_base.gd (depois do mapa e da câmera). Funciona com qualquer mapa;
# água, lava, gelo e sombras de contato só existem no mapa modular (mapa_modular.gd).
#
# Leitura em primeiro lugar: o pós-processo fica ABAIXO da HUD (camada -1), a vinheta só toca nos
# cantos, a fog só engrossa abaixo do chão jogável (abismo e anel externo) e os brilhos são somados
# ao chão, nunca por cima de herói, parede ou VFX.
#
# F10 (na partida) abre/fecha o painel com um slider por efeito e o slider de zoom da câmera. O que mudar fica salvo em
# user://ambiente_arena.cfg. Valores padrão: data/ambiente_arena.json.
# Prints de antes/depois: -- --sem-ambiente desliga tudo (não salva nada).

const ARQ := "user://ambiente_arena.cfg"
const PADRAO := "res://data/ambiente_arena.json"
const POS := preload("res://shaders/ambiente_pos.gdshader")
const GRAFICOS := preload("res://nucleo/graficos.gd")   # o que o jogador escolheu nas configurações

# [propriedade, rótulo, mínimo, máximo, passo]
const SLIDERS := [
	["color_grade", "Color grade (quente/celestial)", 0.0, 1.0, 0.05],
	["calor", "Calor do grade", 0.0, 1.0, 0.05],
	["saturacao", "Saturação", 0.7, 1.4, 0.02],
	["vinheta", "Vinheta", 0.0, 1.0, 0.05],
	["fog_profundidade", "Fog de profundidade", 0.0, 1.0, 0.05],
	["fog_visao", "Fog de visão: força do véu (1 = padrão do visao.json)", 0.4, 1.6, 0.05],
	["sol", "Luz do sol", 0.4, 1.8, 0.05],
	["sombras_sol", "Sombras do sol (0 desliga, 1 baixa, 2 alta)", 0, 2, 1],
	["sombras_contato", "Sombras de contato", 0.0, 1.0, 0.05],
	["agua_brilho", "Brilho da água", 0.0, 1.5, 0.05],
	["lava_pulso", "Lava pulsante", 0.0, 1.5, 0.05],
	["gelo_cintila", "Gelo cintilante", 0.0, 1.5, 0.05],
	["poeira", "Poeira no ar (partículas)", 0, 400, 20],
	["bloom_zona", "Bloom e glow da borda da zona", 0.0, 2.0, 0.05],
	["zoom_largura_m", "Zoom: largura da vista em metros (maior = mais longe)", 18, 44, 1],
	["inclinacao_graus", "Inclinação da câmera (graus; 90 = vista de topo)", 45, 80, 1],
]

var ligado := true
var valores := {}
var _padroes := {}
var mapa
var cam: Camera3D
var _pos_rect: ColorRect
var _pos_mat: ShaderMaterial
var _env: Environment
var _sol: DirectionalLight3D
var _sol_cor0 := Color(1, 1, 1)
var _sol_energia0 := 1.0
var _fog0 := 0.0
var _poeira: CPUParticles3D
var _fog_mat: ShaderMaterial
var _fog_base := Vector3(0.38, 0.42, 0.18)   # escurecer, tirar_cor, tinta_forca de data/visao.json
var _painel: PanelContainer
var _graficos_vistos := -1
var _ui := {}


func montar(o_mapa, a_camera: Camera3D) -> void:
	mapa = o_mapa
	cam = a_camera
	var dados: Dictionary = {}
	if FileAccess.file_exists(PADRAO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PADRAO))
		if d is Dictionary:
			dados = d
	ligado = bool(dados.get("ligado", true))
	for s in SLIDERS:
		valores[s[0]] = float(dados.get(s[0], s[2]))
	# o zoom não é ambiência: o padrão vem da câmera (data/camera.json)
	var cam_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/camera.json")) \
		if FileAccess.file_exists("res://data/camera.json") else {}
	valores["zoom_largura_m"] = float(cam_cfg.get("largura_m", 30.0)) if cam_cfg is Dictionary else 30.0
	valores["inclinacao_graus"] = float(cam_cfg.get("inclinacao_graus", 60.0)) if cam_cfg is Dictionary else 60.0
	_padroes = valores.duplicate()
	_padroes["ligado"] = ligado
	_carregar()
	_achar_luz_e_ambiente(mapa)
	_criar_pos()
	_criar_poeira()
	_criar_painel()
	aplicar()


func _achar_luz_e_ambiente(no: Node) -> void:
	for f in no.get_children():
		if f is WorldEnvironment and _env == null:
			_env = (f as WorldEnvironment).environment
		elif f is DirectionalLight3D and _sol == null:
			_sol = f
	if _env != null:
		_fog0 = _env.fog_density
	if _sol != null:
		_sol_cor0 = _sol.light_color
		_sol_energia0 = _sol.light_energy


func _criar_pos() -> void:
	var camada := CanvasLayer.new()
	camada.layer = -1   # abaixo da HUD (camada 0 e acima): só o mundo 3D passa pelo grade
	add_child(camada)
	_pos_rect = ColorRect.new()
	_pos_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pos_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pos_mat = ShaderMaterial.new()
	_pos_mat.shader = POS
	_pos_rect.material = _pos_mat
	camada.add_child(_pos_rect)


func _criar_poeira() -> void:
	_poeira = CPUParticles3D.new()
	_poeira.name = "PoeiraAmbiente"
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	# ponto redondo e macio (gradiente radial), não um quadrado
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	m.albedo_texture = gt
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	q.material = m
	_poeira.mesh = q
	_poeira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_poeira.emission_box_extents = Vector3(22, 3, 16)   # segue a câmera: só onde se vê
	_poeira.lifetime = 9.0
	_poeira.preprocess = 9.0
	_poeira.direction = Vector3(0.3, 1, -0.2)
	_poeira.spread = 60.0
	_poeira.gravity = Vector3(0, 0.02, 0)
	_poeira.initial_velocity_min = 0.08
	_poeira.initial_velocity_max = 0.3
	_poeira.scale_amount_min = 0.6
	_poeira.scale_amount_max = 1.6
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.7, 0.0))
	g.set_color(1, Color(1.0, 0.9, 0.7, 0.0))
	g.add_point(0.25, Color(1.0, 0.92, 0.72, 0.35))
	g.add_point(0.75, Color(0.9, 0.88, 1.0, 0.28))
	_poeira.color_ramp = g
	add_child(_poeira)


func _process(_dt: float) -> void:
	if _graficos_vistos != GRAFICOS.mudancas:
		_graficos_vistos = GRAFICOS.mudancas
		aplicar()
	if _poeira != null and cam != null:
		# a caixa da poeira acompanha o ponto que a câmera olha (chão, 1,5 m de altura)
		var alvo := cam.global_position
		var frente := -cam.global_transform.basis.z
		if absf(frente.y) > 0.05:
			var t := -cam.global_position.y / frente.y
			alvo = cam.global_position + frente * t
		_poeira.global_position = Vector3(alvo.x, 1.8, alvo.z)


# largura da vista da câmera de partida (slider de zoom); vale mesmo com a ambiência desligada
func largura_vista() -> float:
	return float(valores.get("zoom_largura_m", 0.0))


# inclinação da câmera de partida (slider); vale mesmo com a ambiência desligada
func inclinacao_vista() -> float:
	return float(valores.get("inclinacao_graus", 0.0))


# arena3d/jogo_base.gd entrega o material da fog de visão e os números base
# de data/visao.json; o slider do F10 só escala a força do véu ao vivo.
func ligar_fog(mat: ShaderMaterial, escurecer: float, tirar_cor: float, tinta_forca: float) -> void:
	_fog_mat = mat
	_fog_base = Vector3(escurecer, tirar_cor, tinta_forca)
	aplicar()


func v(nome: String) -> float:
	return float(valores.get(nome, 0.0)) if ligado else 0.0


func aplicar() -> void:
	if _pos_mat != null:
		_pos_rect.visible = ligado and GRAFICOS.em_uso("brilho") and (v("color_grade") > 0.0 or v("vinheta") > 0.0)
		_pos_mat.set_shader_parameter("grade", v("color_grade"))
		_pos_mat.set_shader_parameter("calor", v("calor"))
		_pos_mat.set_shader_parameter("saturacao", float(valores["saturacao"]) if ligado else 1.0)
		_pos_mat.set_shader_parameter("vinheta", v("vinheta"))
	if _env != null:
		# Bloom da borda da zona: limiar alto, só emissão HDR (anel, faixa do
		# relevo, faíscas e skills brilhantes) espalha. Slider no F10.
		var bloom := v("bloom_zona")
		_env.glow_enabled = ligado and GRAFICOS.em_uso("brilho") and bloom > 0.01
		_env.glow_intensity = 0.55 * bloom
		_env.glow_strength = 1.15 * bloom
		_env.glow_bloom = 0.12 * bloom
		_env.glow_hdr_threshold = 0.85
		_env.glow_hdr_scale = 1.6
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		var f := v("fog_profundidade")
		_env.fog_enabled = true
		_env.fog_light_color = Color(0.3, 0.27, 0.36) if ligado else Color(0.84, 0.78, 0.7)
		# fog de distância leve + fog de altura: engrossa só abaixo do chão jogável
		_env.fog_density = _fog0 * (1.0 + f * 1.5) if ligado else _fog0
		_env.fog_height = -0.6
		_env.fog_height_density = f * 0.35
	if _sol != null:
		var s := float(valores["sol"]) if ligado else _sol_energia0
		_sol.light_energy = s if ligado else _sol_energia0
		_sol.light_color = _sol_cor0.lerp(Color(1.0, 0.9, 0.74), v("calor") * 0.6)
		var q := mini(int(valores["sombras_sol"]) if ligado else 2, ["sem", "simples", "completas"].find(GRAFICOS.em_uso("sombras")))
		_sol.shadow_enabled = q > 0
		_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if mapa != null and "materiais_vivos" in mapa:
		var vivos: Dictionary = mapa.materiais_vivos
		for k in vivos:
			var nome: String = {"agua_kit": "agua_brilho", "lava_kit": "lava_pulso", "gelo_kit": "gelo_cintila"}[k]
			(vivos[k] as ShaderMaterial).set_shader_parameter("intensidade", v(nome))
		if "piso_pintado" in mapa and mapa.piso_pintado != null:
			mapa.piso_pintado.set_shader_parameter("pulso", v("lava_pulso"))
			mapa.piso_pintado.set_shader_parameter("cintila", v("gelo_cintila"))
			# a sombra de contato é pintada no chão (mapa_pintura.png): o slider regula a força dela
			mapa.piso_pintado.set_shader_parameter("sombra_forca", clampf(v("sombras_contato") * 2.5, 0.0, 1.0))
	if _poeira != null:
		var n := int(v("poeira")) if GRAFICOS.em_uso("particulas") else 0
		_poeira.emitting = n > 0
		_poeira.visible = n > 0
		if n > 0 and _poeira.amount != n:
			_poeira.amount = n
	if _fog_mat != null:
		var forca_fog := float(valores.get("fog_visao", 1.0))
		_fog_mat.set_shader_parameter("escurecer", clampf(_fog_base.x * forca_fog, 0.0, 0.9))
		_fog_mat.set_shader_parameter("tirar_cor", clampf(_fog_base.y * forca_fog, 0.0, 1.0))
		_fog_mat.set_shader_parameter("tinta_forca", clampf(_fog_base.z * forca_fog, 0.0, 0.8))
	# o fade das peças altas depende da inclinação: acompanha o slider
	if mapa != null and "_tan_camera" in mapa and valores.has("inclinacao_graus"):
		mapa._tan_camera = tan(deg_to_rad(float(valores["inclinacao_graus"])))
	_sincronizar_painel()


# ---------------------------------------------------------------- painel F10
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F10:
		_painel.visible = not _painel.visible
		get_viewport().set_input_as_handled()


func _criar_painel() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 21
	add_child(camada)
	_painel = PanelContainer.new()
	_painel.position = Vector2(20, 70)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.09, 0.92)
	sb.border_color = Color("c9a25a")
	sb.set_border_width_all(2)
	sb.set_content_margin_all(10)
	_painel.add_theme_stylebox_override("panel", sb)
	_painel.visible = false
	camada.add_child(_painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	_painel.add_child(col)
	var t := Label.new()
	t.text = "Arena: ambiência, zoom e câmera (F10 fecha)"
	t.add_theme_color_override("font_color", Color("e8c77a"))
	col.add_child(t)
	var c := CheckBox.new()
	c.text = "Ambiência ligada"
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(on):
		ligado = on
		aplicar()
		_salvar())
	col.add_child(c)
	_ui["ligado"] = c
	for s in SLIDERS:
		_slider(col, s[0], s[1], float(s[2]), float(s[3]), float(s[4]))
	var r := Button.new()
	r.text = "Voltar ao padrão"
	r.focus_mode = Control.FOCUS_NONE
	r.pressed.connect(func():
		ligado = bool(_padroes["ligado"])
		for s in SLIDERS:
			valores[s[0]] = _padroes[s[0]]
		aplicar()
		_salvar())
	col.add_child(r)


func _slider(pai: Control, prop: String, txt: String, mn: float, mx: float, passo: float) -> void:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 12)
	pai.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.custom_minimum_size = Vector2(260, 14)
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(val):
		valores[prop] = val
		aplicar()
		_salvar())
	pai.add_child(s)
	_ui[prop] = [s, l, txt, passo]


func _sincronizar_painel() -> void:
	if _ui.is_empty():
		return
	(_ui["ligado"] as CheckBox).set_pressed_no_signal(ligado)
	for s in SLIDERS:
		var w: Array = _ui[s[0]]
		(w[0] as HSlider).set_value_no_signal(float(valores[s[0]]))
		var passo: float = w[3]
		var val := float(valores[s[0]])
		(w[1] as Label).text = "%s: %s" % [w[2], str(int(val)) if passo >= 1.0 else str(snappedf(val, passo))]


func _carregar() -> void:
	if OS.get_cmdline_user_args().has("--sem-ambiente"):
		ligado = false
		return
	var cf := ConfigFile.new()
	if cf.load(ARQ) != OK:
		return
	ligado = bool(cf.get_value("ambiente", "ligado", ligado))
	for s in SLIDERS:
		if cf.has_section_key("ambiente", s[0]):
			valores[s[0]] = float(cf.get_value("ambiente", s[0]))


func _salvar() -> void:
	if OS.get_cmdline_user_args().has("--sem-ambiente"):
		return
	var cf := ConfigFile.new()
	cf.set_value("ambiente", "ligado", ligado)
	for s in SLIDERS:
		cf.set_value("ambiente", s[0], valores[s[0]])
	cf.save(ARQ)
