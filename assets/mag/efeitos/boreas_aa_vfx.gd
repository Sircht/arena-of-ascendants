extends Node3D
## Port 3D da última prévia Boreas-Ataque-Basico-Impacto.
## A receita fornece o raio real. A simulação fornece o instante do impacto.
## Este nó não altera dano, cast, colisão, som ou estado do combate.

const ALMA := preload("res://assets/mag/efeitos/boreas_aa_malha.gd")
const CORPO := preload("res://shaders/boreas_aa_corpo.gdshader")
const CHAO := preload("res://shaders/boreas_aa_chao.gdshader")
const RASTRO := preload("res://shaders/boreas_aa_rastro.gdshader")
const PART := preload("res://shaders/boreas_aa_particula.gdshader")
const DURACAO_IMPACTO := 0.48
const PREVIA_CONJURACAO := 0.38
const PONTOS_IMPACTO := [
	[5.995108, 1.444725, 0.212985, 2.905880],
	[5.334877, 0.984761, 0.405705, 2.524250],
	[2.128969, 1.283987, 0.516242, 2.963850],
	[2.122613, 1.072218, 0.447091, 3.158652],
	[5.829974, 0.664331, 0.532511, 1.767827],
	[1.743849, 1.242004, 0.539698, 1.794790],
	[5.822535, 0.983257, 0.568733, 3.024920],
	[1.431996, 0.780039, 0.589172, 1.748973],
	[4.961160, 1.693724, 0.190767, 2.463290],
	[2.211203, 1.380092, 0.589954, 2.047580],
	[2.059991, 0.875314, 0.575513, 2.800282],
	[5.414062, 1.212884, 0.594189, 1.720874],
	[5.543904, 1.007978, 0.357163, 2.914795],
	[4.569156, 0.657957, 0.276361, 3.067579],
	[0.660050, 1.394818, 0.295041, 2.168567],
	[5.228052, 1.489136, 0.172818, 3.013040],
	[0.212835, 1.285140, 0.425718, 1.664191],
]

@export var impacto := false
var _inimigo := false
var _corpo: Node3D
var _mat_corpo: ShaderMaterial
var _mat_chao: ShaderMaterial
var _rastro: MeshInstance3D
var _mat_rastro: ShaderMaterial
var _particulas: MultiMesh
var _particulas_no: MultiMeshInstance3D
var _spires: MultiMesh
var _spires_no: MultiMeshInstance3D
static var _plano: PlaneMesh
static var _quad: QuadMesh
static var _cone: CylinderMesh

func inimigo(valor: bool) -> void:
	_inimigo = valor
	if _mat_chao != null:
		_aplicar_cor()

func _ready() -> void:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.4,2.4)
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
		_cone = CylinderMesh.new()
		_cone.top_radius = 0.0
		_cone.bottom_radius = 1.0
		_cone.height = 1.0
		_cone.radial_segments = 5
		_cone.rings = 1
	_mat_chao = _material(CHAO)
	_mat_chao.set_shader_parameter("impacto", impacto)
	var plano := _instancia(_plano, _mat_chao)
	plano.position.y = .035
	add_child(plano)
	_mat_corpo = _material(CORPO)
	_mat_corpo.render_priority = 1
	_corpo = Node3D.new()
	add_child(_corpo)
	var no := _instancia(ALMA.malha(), _mat_corpo)
	no.position.y = -.76 # pivô da cabeça, idêntico à prévia
	_corpo.add_child(no)
	no.extra_cull_margin = .22
	_particulas_no = _multimesh(_quad, _material(PART), 17 if impacto else 9)
	_particulas = _particulas_no.multimesh
	if impacto:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		_spires_no = _multimesh(_cone, m, 9)
		_spires = _spires_no.multimesh
	else:
		_mat_rastro = _material(RASTRO)
		_rastro = _instancia(_quad, _mat_rastro)
		add_child(_rastro)
	_aplicar_cor()
	andar(0.0, DURACAO_IMPACTO if impacto else PREVIA_CONJURACAO, 0.0)

func _aplicar_cor() -> void:
	_mat_chao.set_shader_parameter("inimigo", _inimigo)
	_mat_corpo.set_shader_parameter("beira", Color(1.0,.30,.26) if _inimigo else Color("c7ffed"))

func andar(t: float, vida: float, _ativa: float) -> void:
	if _corpo == null:
		return
	var k := clampf(t / maxf(.03,vida),0.0,1.0)
	if impacto:
		_impactar(k * DURACAO_IMPACTO)
	else:
		# A prévia tinha 0.10 s de antecipação, porém a conjuração real
		# dura .38 s e cai com o Ritmo Glacial; toda a curva é normalizada.
		_cair(k, t)

func _cair(k: float, tempo: float) -> void:
	var t := k * .48
	k = clampf((t - .10) / PREVIA_CONJURACAO, 0.0, 1.0)
	var h := 2.65 * (1.0 - pow(k,3.2)) + .18
	var x := -.47*pow(1.0-k,2.0)+.09*sin(k*TAU)*(1.0-k)
	var op := .94*smoothstep(0.0,.09,t)
	_mat_chao.set_shader_parameter("tempo",t)
	_mat_chao.set_shader_parameter("k",k)
	_pose(Vector3(x,h,0), 1.52, 1.0+.65*pow(k,1.8), PI-.32*(1.0-k), tempo, op)
	_rastro.position = Vector3(x,h+1.06,0)
	_rastro.scale = Vector3(.62,1.65+.25*k,1.0)
	_mat_rastro.set_shader_parameter("tempo",tempo)
	_mat_rastro.set_shader_parameter("forca",op*(.55+.45*k))
	for j in range(9):
		var kk := k-float(j)*.042
		if kk < 0.0:
			_ocultar(_particulas,j)
			continue
		var hh := 2.65*(1.0-pow(kk,3.2))+.18
		var xx := -.47*pow(1.0-kk,2.0)+.09*sin(kk*TAU)*(1.0-kk)
		var p := Vector3(xx+sin(float(j)*2.4+tempo*18.0)*.052,hh+.35+float(j)*.045,0.0)
		var tamanho := .045+.006*float(j)
		_particulas.set_instance_transform(j,Transform3D(Basis().scaled(Vector3.ONE*tamanho*2.0),p))
		_particulas.set_instance_color(j,Color(.20,.75,.63,op*(1.0-float(j)/10.0)*.58))

func _impactar(d: float) -> void:
	_mat_chao.set_shader_parameter("tempo",d)
	_corpo.visible = d < .10
	_particulas_no.visible = d < DURACAO_IMPACTO - .0001
	_spires_no.visible = d < .33
	if not _particulas_no.visible:
		return
	if _corpo.visible:
		_pose(Vector3(0,.12+maxf(0.0,.10-d),0),1.52+.40*smoothstep(0.0,.045,d),
			maxf(.12,1.5*(1.0-d/.10)),PI,d,.94*(1.0-smoothstep(.008,.10,d)))
	for j in range(9):
		var ang := TAU*float(j)/9.0 + .18*sin(float(j)*8.5)
		var life := .24+.09*float(j%3)/2.0
		if d >= life or d <= 0.0:
			_ocultar(_spires,j)
			continue
		var q := d/life
		var travel := (1.0-exp(-q*4.0))*.86
		var dir := Vector3(cos(ang),0,sin(ang))
		var origem := dir*travel*.55+Vector3.UP*.025
		var altura := (.26+.10*float(j%4))*pow(maxf(0.0,sin(PI*q)),.8)
		var ponta := dir*travel+Vector3.UP*altura
		var delta := ponta-origem
		var comprimento := maxf(delta.length(),.001)
		var eixo_y := delta/comprimento
		var eixo_x := eixo_y.cross(Vector3.FORWARD)
		if eixo_x.length_squared() < .0001:
			eixo_x = eixo_y.cross(Vector3.RIGHT)
		eixo_x = eixo_x.normalized()
		var eixo_z := eixo_x.cross(eixo_y).normalized()
		var largura := .029*(1.0-.60*q)
		var basis := Basis(eixo_x,eixo_y,eixo_z).scaled_local(Vector3(largura,comprimento,largura))
		_spires.set_instance_transform(j,Transform3D(basis,(origem+ponta)*.5))
		var a := (1.0-smoothstep(.30,1.0,q))*smoothstep(0.0,.08,q)
		_spires.set_instance_color(j,Color(.38,1.0,.77,a))
	for j in range(PONTOS_IMPACTO.size()):
		var p: Array = PONTOS_IMPACTO[j]
		var q := minf(.94,(1.0-exp(-d*9.0))*float(p[1])*.61)
		var h := maxf(.03,float(p[2])*sin(PI*clampf(d/.48,0.0,1.0)))
		var pos := Vector3(cos(float(p[0]))*q,h,sin(float(p[0]))*q)
		var rad := float(p[3])*.018
		var a := (1.0-smoothstep(.05,.48,d))*.96
		_particulas.set_instance_transform(j,Transform3D(Basis().scaled(Vector3.ONE*rad*2.0),pos))
		_particulas.set_instance_color(j,Color(.22,.9,.67,a))

func _pose(pos: Vector3, esc: float, stretch: float, rot: float, tempo: float, op: float) -> void:
	_corpo.transform = Transform3D((Basis(Vector3.RIGHT,-.48)*Basis(Vector3.BACK,rot)).scaled_local(Vector3(esc,esc*stretch,esc)),pos)
	_mat_corpo.set_shader_parameter("tempo",tempo)
	_mat_corpo.set_shader_parameter("opacidade",op)

static func _material(s: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	return m

static func _instancia(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = mesh
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return no

func _multimesh(mesh: Mesh, mat: Material, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	mm.custom_aabb = AABB(Vector3(-1.4,-.1,-1.4),Vector3(2.8,5.2,2.8))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	for j in range(n):
		_ocultar(mm,j)
	return no

static func _ocultar(mm: MultiMesh, j: int) -> void:
	mm.set_instance_transform(j,Transform3D(Basis().scaled(Vector3.ONE*.0001),Vector3.ZERO))
	mm.set_instance_color(j,Color(0,0,0,0))
