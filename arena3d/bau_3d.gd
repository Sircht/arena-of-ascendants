extends Node3D
# ARCA DE CARTAS EM 3D (o baú da partida, arena3d/jogo_base.gd). Só desenho: lê sim.bau (x, y, cai, abre, quem,
# qual) e sim.bau_fim (o que saiu). A regra é de nucleo/cartas.gd, e o que vem dentro, de nucleo/bau_loot.gd.
#   modelo ....... assets/arena3d/bau/bau_cartas.glb (ferramentas/blender/bau_cartas.py)
#   aparência .... data/bau_3d.json; passo a passo em arena3d/COMO-TROCAR-BAU.md
# A luz conta a história em dois tempos, sem escrever nada na tela:
#   fechada ...... os sinais entalhados ficam acesos de leve na cor da QUALIDADE da arca (só uma pista)
#   aberta ....... a carta sobe e tudo acende na cor da RARIDADE do que veio
#
#   Bau3D
#     Chao ....... sombra, anel no raio real de abrir, arco de progresso e luz derramada
#     Feixe ...... fio de luz para achar a arca de longe
#     Corpo ...... cai do céu, quica, treme abrindo
#       Madeira, Tampa (pivô na dobradiça de trás), Leito, Carta
#     Halo, Faiscas, Rotulo

const DADOS := "res://data/bau_3d.json"
const MODELO := "res://assets/arena3d/bau/bau_cartas.glb"
const PROPS := preload("res://arena3d/props_biomas.gd")
const PPM := 24.0
const PRIMEIRA := "comum"

var cfg := {}
var mundo: Callable          # (x, y) da simulação -> Vector3 no chão
var raio_m := 34.0 / PPM
var tempo_abrir := 2.5
var _corpo: Node3D
var _tampa: Node3D
var _leito: MeshInstance3D
var _carta: MeshInstance3D
var _feixe: MeshInstance3D
var _halo: MeshInstance3D
var _faiscas: GPUParticles3D
var _rotulo: Label3D
var _mats: Array[ShaderMaterial] = []   # madeira, tampa, leito, carta
var _mat_chao: ShaderMaterial
var _mat_feixe: ShaderMaterial
var _mat_halo: ShaderMaterial
var _mat_faisca: StandardMaterial3D
var _t := 0.0
var _estava := false
var _visto = null            # último sim.bau_fim já mostrado
var _grau := 0.0             # abertura da tampa agora
var _grau_ini := 0.0         # abertura quando a arca cedeu
var _pouso := 9.0            # segundos desde que bateu no chão
var _estouro := -1.0         # >= 0: arca aberta, mostrando o que veio
var _rar := PRIMEIRA


static func ler_cfg() -> Dictionary:
	var f := FileAccess.open(DADOS, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func num(chave: String, reserva: float) -> float:
	return float(cfg.get(chave, reserva))


## Luz de uma raridade (data/bau_3d.json, "raridades"). Raridade desconhecida usa a comum.
func luz_de(rar: String) -> Dictionary:
	var r: Dictionary = cfg.get("raridades", {})
	var l = r.get(rar, r.get(PRIMEIRA, {}))
	return l if l is Dictionary else {}


func cor_de(rar: String) -> Color:
	return Color(str(luz_de(rar).get("cor", "#ffe0a3")))


func preparar(funcao_mundo: Callable, raio_px: float, segundos_abrir: float, pinceladas: Texture2DArray = null) -> void:
	cfg = ler_cfg()
	mundo = funcao_mundo
	raio_m = raio_px / PPM
	tempo_abrir = maxf(segundos_abrir, 0.1)
	_montar(pinceladas if pinceladas != null else PROPS.fatiar_pinceladas())
	visible = false


# ------------------------------------------------------------------ montagem
func _shader(arquivo: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/" + arquivo)
	return m


func _no(pai: Node3D, nome: String, malha: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _montar(pinceladas: Texture2DArray) -> void:
	var malhas := {}
	var cena := (load(MODELO) as PackedScene).instantiate()
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		malhas[str(mi.name)] = (mi as MeshInstance3D).mesh
	cena.free()
	var d: Array = cfg.get("dobradica_m", [0.0, 0.8, -0.52])
	var dobradica := Vector3(d[0], d[1], d[2])
	for boca in [dobradica.y, 0.0, 0.0, 0.0]:
		var m := _shader("bau_pintado.gdshader")
		m.set_shader_parameter("pinceladas", pinceladas)
		m.set_shader_parameter("boca_y", boca)
		_mats.append(m)
	_mats[2].set_shader_parameter("leito", 1.0)

	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * raio_m * 2.4
	_mat_chao = _shader("bau_chao.gdshader")
	_no(self, "Chao", plano, _mat_chao, Vector3(0, 0.04, 0))
	var fio := QuadMesh.new()
	_mat_feixe = _shader("bau_luz.gdshader")
	_mat_feixe.set_shader_parameter("modo", 1)
	var alto := num("feixe_altura_m", 5.0)
	_feixe = _no(self, "Feixe", fio, _mat_feixe, Vector3(0, 0.7 + alto * 0.5, 0))
	_feixe.scale = Vector3(0.9, alto, 1.0)
	_feixe.extra_cull_margin = 4.0

	_corpo = Node3D.new()
	_corpo.name = "Corpo"
	add_child(_corpo)
	_no(_corpo, "Madeira", malhas["corpo"], _mats[0])
	_tampa = Node3D.new()
	_tampa.name = "Tampa"
	_tampa.position = dobradica
	_corpo.add_child(_tampa)
	_no(_tampa, "TampaMalha", malhas["tampa"], _mats[1])
	# a sombra é desenhada com a malha leve, como nas pedras e árvores
	_no(_corpo, "Sombra", malhas["corpo_lod1"], _mats[0]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_no(_tampa, "SombraTampa", malhas["tampa_lod1"], _mats[1]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_leito = _no(_corpo, "Leito", malhas["leito"], _mats[2], Vector3(0, dobradica.y * 0.62, 0))
	_carta = _no(_corpo, "Carta", malhas["carta"], _mats[3])

	_mat_halo = _shader("bau_luz.gdshader")
	_halo = _no(self, "Halo", QuadMesh.new(), _mat_halo, Vector3(0, 1.0, 0))
	_halo.extra_cull_margin = 4.0
	_montar_faiscas()

	_rotulo = Label3D.new()
	_rotulo.name = "Rotulo"
	_rotulo.font_size = 48
	_rotulo.pixel_size = 0.0052
	_rotulo.modulate = Color(1, 0.9, 0.66)
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.05, 0.03, 0.1)
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	add_child(_rotulo)


func _montar_faiscas() -> void:
	_faiscas = GPUParticles3D.new()
	_faiscas.name = "Faiscas"
	_faiscas.amount = 26
	_faiscas.lifetime = 1.3
	_faiscas.emitting = false
	_faiscas.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 6, 6))
	_faiscas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 24.0
	pm.scale_min = 0.45
	pm.scale_max = 1.0
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.55, 0.05, 0.32)
	var some := Curve.new()
	some.add_point(Vector2(0, 0.2))
	some.add_point(Vector2(0.2, 1))
	some.add_point(Vector2(1, 0))
	var tc := CurveTexture.new()
	tc.curve = some
	pm.scale_curve = tc
	_faiscas.process_material = pm
	var bola := Gradient.new()
	bola.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = bola
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_mat_faisca = StandardMaterial3D.new()
	_mat_faisca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_faisca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_faisca.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_faisca.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mat_faisca.billboard_keep_scale = true
	_mat_faisca.albedo_texture = tex
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.17
	q.material = _mat_faisca
	_faiscas.draw_pass_1 = q
	add_child(_faiscas)


# ------------------------------------------------------------------ quadro a quadro
func esconder() -> void:
	visible = false
	_estava = false
	_estouro = -1.0
	_faiscas.emitting = false


## Chamado todo quadro pela partida 3D. Só lê o estado na simulação.
func atualizar(sim, dt: float) -> void:
	_t += dt
	var b: Dictionary = sim.bau if sim != null else {}
	if not b.is_empty():
		_fechada(sim, b, dt)
		return
	var fim: Dictionary = sim.bau_fim if sim != null else {}
	if _estava:
		_estava = false
		if not fim.is_empty() and fim.get("n") != _visto:
			_abriu(fim)
	if _estouro < 0.0:
		if visible:
			esconder()
		return
	_aberta(dt)


# caindo, esperando no chão ou com alguém abrindo
func _fechada(sim, b: Dictionary, dt: float) -> void:
	if not _estava:
		_pouso = 9.0
		_faiscas.emitting = false
		_opaco(1.0)
	_estava = true
	_estouro = -1.0
	visible = true
	_visto = sim.bau_fim.get("n")
	var cai := clampf(float(b.get("cai", 1.0)), 0.0, 1.0)
	var abre := clampf(float(b.get("abre", 0.0)) / tempo_abrir, 0.0, 1.0)
	position = mundo.call(float(b["x"]), float(b["y"]))
	_pouso = 0.0 if cai < 1.0 else _pouso + dt
	# cai girando de leve, amassa no pouso e assenta: pesada, sem boiar
	var altura := num("queda_altura_m", 7.0) * pow(1.0 - cai, 2.0)
	var baque := exp(-_pouso * 7.0) * cos(_pouso * 24.0) * 0.13 if cai >= 1.0 else 0.0
	var treme := sin(_t * 46.0) * 0.018 * abre * abre
	_corpo.position = Vector3(treme, altura, 0)
	_corpo.rotation_degrees = Vector3(0, num("giro_graus", -16.0) + (1.0 - cai) * 70.0, sin(_t * 37.0) * 1.1 * abre * abre)
	_corpo.scale = Vector3(1.0 + baque * 0.5, 1.0 - baque, 1.0 + baque * 0.5) * num("escala", 1.0)
	# a tampa força três vezes antes de ceder
	var folga := absf(sin(abre * PI * 3.0)) * 0.35 + 0.65
	_grau = num("tampa_abre_graus", 24.0) * abre * folga
	_tampa.rotation_degrees.x = -_grau
	var c := cor_de(str(b.get("qual", PRIMEIRA)))
	var respira := 0.88 + 0.12 * sin(_t * 2.2)
	_acender(c, lerpf(num("brilho_fechado", 0.55) * respira, num("brilho_abrindo", 1.35), abre), abre * 0.8)
	_leito.visible = abre > 0.02
	_carta.visible = false
	_halo.visible = abre > 0.02
	_halo.position.y = 1.0
	_halo.scale = Vector3.ONE * 3.0
	_luz(c, 0.20 * abre, 0.0)
	_feixe.visible = cai > 0.2
	_mat_feixe.set_shader_parameter("cor", c.lerp(Color(1, 0.92, 0.75), 0.6))
	_mat_feixe.set_shader_parameter("forca", num("feixe_forca", 0.13) * cai * respira * (1.0 - 0.6 * abre))
	_mat_chao.set_shader_parameter("sombra", 0.45 * cai)
	_mat_chao.set_shader_parameter("forca_anel", num("anel_forca", 0.5) * cai)
	_mat_chao.set_shader_parameter("progresso", abre)
	_mat_chao.set_shader_parameter("cor_luz", c)
	_mat_chao.set_shader_parameter("forca_luz", 0.16 * abre)
	var quem = b.get("quem")
	if abre > 0.0 and quem != null and is_instance_valid(quem) and sim.has_method("team_col"):
		_mat_chao.set_shader_parameter("cor_arco", sim.team_col(quem))
	_rotulo.visible = cai >= 1.0
	_rotulo.text = str(cfg.get("rotulo_abrindo", "ABRINDO...")) if abre > 0.0 else str(cfg.get("rotulo", "BAÚ DE CARTAS"))
	_rotulo.position.y = num("rotulo_altura_m", 2.2)


# a regra abriu: guarda a raridade do que veio e solta as partículas dela
func _abriu(fim: Dictionary) -> void:
	_visto = fim.get("n")
	_rar = str(fim.get("rar", PRIMEIRA))
	_estouro = 0.0
	_grau_ini = _grau
	var l := luz_de(_rar)
	var sobe := float(l.get("sobe", 0.9))
	var gira := float(l.get("gira", 0.0))
	var pm := _faiscas.process_material as ParticleProcessMaterial
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 24.0 if sobe > 0.0 else 75.0
	pm.initial_velocity_min = absf(sobe) * 0.6
	pm.initial_velocity_max = absf(sobe) * 1.2
	pm.gravity = Vector3(0, -0.25 if sobe > 0.0 else -2.2, 0)
	pm.tangential_accel_min = gira
	pm.tangential_accel_max = gira * 1.6
	pm.radial_accel_min = -gira * 0.8
	pm.radial_accel_max = -gira * 0.8
	_mat_faisca.albedo_color = Color(cor_de(_rar), 0.85)
	_faiscas.position.y = 0.85 * num("escala", 1.0)
	_faiscas.amount_ratio = clampf(float(l.get("particulas", 0.3)), 0.05, 1.0)
	_faiscas.restart()
	_faiscas.emitting = true


func _aberta(dt: float) -> void:
	_estouro += dt
	var l := luz_de(_rar)
	var dura := maxf(0.8, float(l.get("dura_s", 2.4)))
	if _estouro >= dura:
		esconder()
		return
	visible = true
	var c := cor_de(_rar)
	var some := smoothstep(dura - 0.5, dura, _estouro)
	var pulo := exp(-_estouro * 6.0) * sin(_estouro * 20.0) * 0.10
	_corpo.position = Vector3.ZERO
	_corpo.rotation_degrees = Vector3(0, num("giro_graus", -16.0), 0)
	_corpo.scale = Vector3(1.0 - pulo * 0.5, 1.0 + pulo, 1.0 - pulo * 0.5) * num("escala", 1.0)
	# a tampa voa, passa um pouco do ponto e assenta
	var volta := 1.0 - exp(-_estouro * 9.0) * cos(_estouro * 11.0)
	_grau = lerpf(_grau_ini, num("tampa_abre_total_graus", 108.0), volta)
	_tampa.rotation_degrees.x = -_grau
	var pulsa := 1.0 + float(l.get("pulsa", 0.0)) * (0.6 * sin(_t * 9.0) + 0.4 * sin(_t * 23.0))
	var clarao := exp(-_estouro * 4.5)
	_acender(c, num("brilho_aberto", 2.0) * pulsa * (1.0 - 0.7 * some), 1.0 - some)
	_opaco(1.0 - some)
	_leito.visible = true
	_halo.visible = true
	_halo.position.y = 1.15
	_halo.scale = Vector3.ONE * (4.2 + 1.0 * clarao)
	_luz(c, float(l.get("halo", 0.4)) * pulsa * (1.0 + 0.7 * clarao) * (1.0 - some), float(l.get("raios", 0.0)))
	_mat_chao.set_shader_parameter("forca_anel", 0.0)
	_mat_chao.set_shader_parameter("progresso", 0.0)
	_mat_chao.set_shader_parameter("sombra", 0.45 * (1.0 - some))
	_mat_chao.set_shader_parameter("cor_luz", c)
	_mat_chao.set_shader_parameter("forca_luz", 0.34 * pulsa * (1.0 - some))
	_feixe.visible = false
	_rotulo.visible = false
	if _estouro > dura - 1.1:
		_faiscas.emitting = false
	# a carta sobe rodando, para de frente para a câmera e some para cima
	var k := smoothstep(0.08, 0.75, _estouro)
	var vai := smoothstep(dura - 0.65, dura - 0.15, _estouro)
	_carta.visible = k > 0.0 and vai < 1.0
	_carta.position = Vector3(0, 0.55 + num("carta_sobe_m", 1.25) * ease_out(k) + 0.04 * sin(_t * 3.0) + vai * 0.7, 0.1)
	_carta.rotation_degrees = Vector3(-38.0 * k, (1.0 - ease_out(k)) * 540.0 - num("giro_graus", -16.0), 0)
	_carta.scale = Vector3(1.0 - vai, 1.0 + vai * 0.6, 1.0 - vai) * (0.35 + 0.65 * k) + Vector3.ONE * 0.001


func _acender(c: Color, forca: float, dentro: float) -> void:
	for m in _mats:
		m.set_shader_parameter("cor_brilho", c)
		m.set_shader_parameter("forca_brilho", forca)
	_mats[2].set_shader_parameter("forca_brilho", forca * 0.8)   # o leito é grande: aceso igual, viraria um clarão
	_mats[0].set_shader_parameter("luz_de_dentro", dentro)
	_mats[1].set_shader_parameter("luz_de_dentro", dentro)


func _luz(c: Color, forca: float, raios: float) -> void:
	_mat_halo.set_shader_parameter("cor", c)
	_mat_halo.set_shader_parameter("forca", forca)
	_mat_halo.set_shader_parameter("raios", raios)
	_mat_halo.set_shader_parameter("giro", _t * 0.5)


func _opaco(k: float) -> void:
	for i in range(3):
		_mats[i].set_shader_parameter("opaco", k)


static func ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
