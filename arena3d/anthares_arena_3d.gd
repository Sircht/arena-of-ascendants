extends Node3D
# Arena do DUELO REAL (Anthares), só na tela de quem está no duelo: chão de mármore com a estrela, lanças gigantes
# com estandartes, correntes em chamas e o céu do eclipse. Enquanto ela está aberta o mapa fica escondido
# (jogo_base.gd), então é uma cena no lugar da outra, não uma por cima da outra. Só desenho. Medidas em metros.

const CEU := preload("res://shaders/anthares_ceu.gdshader")
const CHAO := preload("res://shaders/anthares_arena.gdshader")
const LANCA := preload("res://shaders/anthares_lanca.gdshader")
const CORRENTE := preload("res://shaders/anthares_corrente.gdshader")
const PASSAGEM := preload("res://shaders/anthares_passagem.gdshader")
const PASTA := "res://assets/anthares/duelo/"
const LANCAS := 8
const GIRO := PI / 8.0        # nenhuma lança bem atrás (é o lugar do eclipse) nem bem na frente
const FRENTE := 0.62          # as da frente são menores para não tapar a luta
const RAIO_CHAO := 12.1
const MIOLO := 4.4            # daqui para dentro o chão nunca cai
const LARGURA_MIN := 30.0     # metros de chão na tela para caber o anel aberto
const INCLINACAO := 39.0      # graus; mais deitada que a câmera de partida, para o céu aparecer
const PASSAGEM_S := 0.5

var _chao_mat: ShaderMaterial
var _corrente_mat: ShaderMaterial
var _ceu_mat: ShaderMaterial
var _lancas: MultiMesh
var _passagem: ColorRect
var _passagem_mat: ShaderMaterial
var _passou := 1.0


func _init() -> void:
	visible = false
	_montar_ceu()
	_montar_chao()
	_montar_lancas()
	_montar_luz()
	var camada := CanvasLayer.new()
	camada.layer = -1            # por cima do 3D e por baixo de vidas, números e interface
	add_child(camada)
	_passagem = ColorRect.new()
	_passagem.set_anchors_preset(Control.PRESET_FULL_RECT)
	_passagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_passagem_mat = _material(PASSAGEM)
	_passagem.material = _passagem_mat
	_passagem.visible = false
	camada.add_child(_passagem)


static func _material(sh: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _malha(malha: Mesh, mat: Material, sombra := false) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.material_override = mat
	no.custom_aabb = AABB(Vector3(-20, -30, -20), Vector3(40, 40, 40))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return no


func _montar_ceu() -> void:
	_ceu_mat = _material(CEU)
	_ceu_mat.set_shader_parameter("ceu", load(PASTA + "eclipse.webp"))
	_malha(QuadMesh.new(), _ceu_mat)


## O chão em lajes: grade em volta do centro com os cantos fora do lugar. Cada laje sabe onde é o meio dela
## (CUSTOM0), e quem a derruba é o shader. As faces de lado dão a espessura.
func _montar_chao() -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 12
	var raios: Array[float] = [0.0, MIOLO]
	while raios[-1] < RAIO_CHAO - 0.1:
		raios.append(minf(RAIO_CHAO, raios[-1] + 0.77))
	var gomos := 36
	var cantos: Array = []
	for i in raios.size():
		var linha: Array = []
		for k in gomos:
			var mexe := 1.0 if i > 1 and i < raios.size() - 1 else 0.0
			var r := raios[i] + sorte.randf_range(-0.26, 0.26) * mexe
			var a := TAU * (k + sorte.randf_range(-0.30, 0.30) * mexe) / gomos
			linha.append(Vector2.from_angle(a) * r)
		cantos.append(linha)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	for i in raios.size() - 1:
		for k in gomos:
			var q := [cantos[i][k], cantos[i][(k + 1) % gomos], cantos[i + 1][(k + 1) % gomos], cantos[i + 1][k]]
			var meio: Vector2 = (q[0] + q[1] + q[2] + q[3]) * 0.25
			if i == 0:
				meio *= 0.1       # o miolo é uma peça só
			var custom := Color(meio.x, meio.y, 0.0 if i == 0 else sorte.randf())
			st.set_custom(0, custom)
			st.set_normal(Vector3.UP)
			st.set_uv2(Vector2.ZERO)
			for j in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(Vector3(q[j].x, 0.0, q[j].y))
			st.set_uv2(Vector2.ONE)
			for par in [[2, 3], [1, 2]]:        # borda de fora e um lado
				var a: Vector2 = q[par[0]]
				var b: Vector2 = q[par[1]]
				var fundo := 0.55 + 0.5 * sorte.randf()
				for v in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, -fundo, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, -fundo, b.y), Vector3(a.x, -fundo, a.y)]:
					st.add_vertex(v)
	_chao_mat = _material(CHAO)
	_chao_mat.set_shader_parameter("pintura", load(PASTA + "marmore.webp"))
	_chao_mat.set_shader_parameter("medida", RAIO_CHAO)
	_malha(st.commit(), _chao_mat)


func _montar_lancas() -> void:
	var cena: Node = (load(PASTA + "lanca.glb") as PackedScene).instantiate()
	var malha: Mesh = (cena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	cena.free()
	_lancas = _varias(malha, _material(LANCA), true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		for v in [0.0, 1.0]:
			st.set_uv(Vector2(i / 24.0, v))
			st.add_vertex(Vector3(i / 24.0, v, 0))
	for i in 24:
		for k in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	_corrente_mat = _material(CORRENTE)
	_corrente_mat.set_shader_parameter("vaos", float(LANCAS))
	_corrente_mat.set_shader_parameter("giro", GIRO)
	_corrente_mat.set_shader_parameter("frente", FRENTE)
	_varias(st.commit(), _corrente_mat, false)


func _varias(malha: Mesh, mat: Material, sombra: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true          # sem cor por lança, o OpenGL zera a cor do vértice
	mm.mesh = malha
	mm.instance_count = LANCAS
	for i in LANCAS:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(float(i) / LANCAS, 0, 0))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = mat
	no.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 10, 40))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return mm


## O sol do mapa some junto com ele. Aqui a luz com sombra vem do eclipse, por trás, e outra mais fraca
## vem da câmera para o rosto dos dois não ficar no escuro.
func _montar_luz() -> void:
	var eclipse := DirectionalLight3D.new()
	eclipse.light_color = Color(1.0, 0.36, 0.24)
	eclipse.light_energy = 1.5
	eclipse.shadow_enabled = true
	eclipse.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	eclipse.directional_shadow_max_distance = 80.0
	eclipse.rotation_degrees = Vector3(-52, 168, 0)
	add_child(eclipse)
	var rosto := DirectionalLight3D.new()
	rosto.light_color = Color(1.0, 0.86, 0.76)
	rosto.light_energy = 1.5
	rosto.rotation_degrees = Vector3(-40, 24, 0)
	add_child(rosto)


static func _tamanho(a: float) -> float:
	return lerpf(1.0, FRENTE, smoothstep(0.35, 0.95, sin(a)))


## Abre, mantém ou fecha. `anel` em metros; `idade` em segundos desde o começo do duelo.
func atualizar(aberta: bool, centro: Vector3, anel: float, idade: float, cam: Camera3D, dt: float) -> void:
	if aberta != visible:
		visible = aberta
		# na volta a passagem é mais curta e já começa aberta no meio: a luta de fora não espera
		_passou = 0.45 if not aberta else (0.0 if idade < 1.0 else 1.0)
	_passou = minf(1.0, _passou + dt / PASSAGEM_S)
	_passagem.visible = _passou < 1.0
	var tela := cam.get_viewport().get_visible_rect().size
	if _passagem.visible:
		_passagem_mat.set_shader_parameter("k", _passou)
		_passagem_mat.set_shader_parameter("proporcao", tela.x / tela.y)
	if not aberta:
		return
	position = centro
	_ceu_mat.set_shader_parameter("proporcao", tela.x / tela.y)
	_chao_mat.set_shader_parameter("anel", anel)
	_chao_mat.set_shader_parameter("beira", anel + 1.55)
	# as lanças caem do céu uma atrás da outra e depois acompanham o anel
	var raio := anel + 0.55
	var porte := lerpf(0.80, 1.18, clampf((anel - 4.5) / 6.5, 0.0, 1.0))
	for i in LANCAS:
		var a := GIRO + TAU * i / LANCAS
		var chega := clampf((idade - 0.10 - 0.035 * ((i * 3) % LANCAS)) / 0.22, 0.0, 1.0)
		var t := porte * _tamanho(a)
		# viradas para a câmera, com só um pouco da volta do anel: de lado a lâmina e o pano sumiriam
		var b := Basis(Vector3.UP, -cos(a) * 0.45).scaled(Vector3.ONE * t)
		_lancas.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * raio, (1.0 - chega * chega) * 14.0, sin(a) * raio)))
	_corrente_mat.set_shader_parameter("raio", raio)
	_corrente_mat.set_shader_parameter("alto", 3.2 * porte)
	_corrente_mat.set_shader_parameter("barriga", 1.5 * porte * lerpf(0.55, 1.0, clampf((anel - 4.5) / 6.5, 0.0, 1.0)))
	_corrente_mat.set_shader_parameter("some", clampf((idade - 0.55) / 0.25, 0.0, 1.0))


## Câmera do duelo: parada do começo ao fim, com o céu no alto da tela. `largura` é a da partida, para entrar e
## sair sem zoom; só abre mais se o jogador usa uma vista tão perto que as lanças ficariam de fora.
static func camera(centro: Vector3, largura: float, proporcao: float) -> Dictionary:
	return {"alvo": centro + Vector3(0, 0, -2.6), "inclinacao": INCLINACAO,
		"largura": maxf(largura, LARGURA_MIN * maxf(1.0, proporcao / 1.7778))}
