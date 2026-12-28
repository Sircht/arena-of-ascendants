extends Node3D
# O RASTRO QUE QUEIMA: Marcha do Rei do Anthares e, com outras cores, os dashes que deixam trilha
# (arena3d/chao_vivo_3d.gd). Uma faixa contínua de chão rachado em brasa e labaredas de tamanhos
# sorteados por cima dela, em duas chamadas de desenho. Só desenho: quem queima é herois/skills_anthares.gd.
# Os pontos nascem de onde o corpo aparece nesta tela, então vale igual para quem hospeda e para o convidado.

const CHAO := preload("res://shaders/anthares_rastro.gdshader")
const CHAMA := preload("res://shaders/anthares_labareda.gdshader")
const PASSO := 0.35          # metros entre dois pontos da faixa
const SALTO := 3.0           # mais longe que isso foi teleporte: a faixa se parte
const POR_PONTO := 2         # labaredas em cada ponto
const MAX_PONTOS := 90
const RAIO_VISUAL := 1.22    # a beira roída come um pouco da faixa
const SOBE := 0.05           # altura sobre o chão, para não brigar com ele

static var _cartao: QuadMesh
static var _mat_chao: ShaderMaterial
static var _mat_chama: ShaderMaterial

var _pontos: Array = []      # {p, t, novo, quem}
var _faixa: MeshInstance3D
var _malha := ArrayMesh.new()
var _chamas: MultiMesh
var _no_chamas: MultiMeshInstance3D
var baixa := 1.0             # altura das labaredas (1 = as do Anthares)
var _sorte := RandomNumberGenerator.new()


func _init() -> void:
	if _cartao == null:
		_cartao = QuadMesh.new()
		_cartao.center_offset = Vector3(0, 0.5, 0)
		_mat_chao = ShaderMaterial.new()
		_mat_chao.shader = CHAO
		_mat_chama = ShaderMaterial.new()
		_mat_chama.shader = CHAMA
		_mat_chama.render_priority = 1
	_faixa = MeshInstance3D.new()
	_faixa.mesh = _malha
	_faixa.material_override = _mat_chao
	_faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_faixa)
	_chamas = MultiMesh.new()
	_chamas.transform_format = MultiMesh.TRANSFORM_3D
	_chamas.use_custom_data = true
	_chamas.use_colors = true
	_chamas.mesh = _cartao
	_chamas.instance_count = MAX_PONTOS * POR_PONTO
	_chamas.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = _chamas
	no.material_override = _mat_chama
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 20, 400))
	add_child(no)
	_no_chamas = no
	visible = false


static var _tintas := {}     # cor -> [material do chão, material das labaredas]

## Troca o vermelho do Anthares pela cor do dono. Um par de materiais por cor, guardado para sempre.
func pintar(cor: Color, nucleo: Color) -> void:
	var chave := cor.to_html() + nucleo.to_html()
	if not _tintas.has(chave):
		var chao := _mat_chao.duplicate() as ShaderMaterial
		chao.set_shader_parameter("cinza", Color(0.30, 0.20, 0.24).lerp(cor, 0.12) * 0.9)
		chao.set_shader_parameter("brasa", cor)
		chao.set_shader_parameter("nucleo", nucleo)
		var chama := _mat_chama.duplicate() as ShaderMaterial
		var funda := cor.srgb_to_linear()
		chama.set_shader_parameter("borda", (Color(funda.r * funda.r, funda.g * funda.g, funda.b * funda.b) * 0.72).linear_to_srgb())
		chama.set_shader_parameter("meio", cor)
		chama.set_shader_parameter("nucleo", nucleo)
		_tintas[chave] = [chao, chama]
	_faixa.material_override = _tintas[chave][0]
	_no_chamas.material_override = _tintas[chave][1]


func limpar() -> void:
	_pontos.clear()
	visible = false


## `marchando`: ele deixa fogo agora e aparece nesta tela. `raio` em metros, `dura` em segundos.
func atualizar(marchando: bool, aqui: Vector3, agora: float, raio: float, dura: float) -> void:
	if not _pontos.is_empty() and agora < float(_pontos[-1]["t"]):
		_pontos.clear()      # partida nova
	while not _pontos.is_empty() and agora - float(_pontos[0]["t"]) >= dura:
		_pontos.pop_front()
	if marchando:
		_marcar(aqui, agora)
	visible = not _pontos.is_empty()
	if visible:
		_desenhar(agora, raio * RAIO_VISUAL, dura)


func _marcar(aqui: Vector3, agora: float) -> void:
	var novo := true
	if not _pontos.is_empty():
		var d: float = aqui.distance_to(_pontos[-1]["p"])
		if d < PASSO:
			return
		novo = d > SALTO
	var chamas := []
	for i in POR_PONTO:
		var lado := _sorte.randf_range(-0.78, 0.78)
		# as do meio são as altas; perto da beira só labareda baixa
		var alto := lerpf(1.25, 0.55, absf(lado)) * _sorte.randf_range(0.65, 1.2) * baixa
		chamas.append({"lado": lado, "alto": alto, "larg": alto * _sorte.randf_range(0.8, 1.1), "vai": _sorte.randf_range(-0.2, 0.2), "sorte": _sorte.randf(), "vida": _sorte.randf_range(0.72, 1.0)})
	_pontos.append({"p": aqui, "t": agora, "novo": novo, "chamas": chamas})
	if _pontos.size() > MAX_PONTOS:
		_pontos.pop_front()


func _desenhar(agora: float, raio: float, dura: float) -> void:
	var total := _pontos.size()
	var vert := PackedVector3Array()
	var uv := PackedVector2Array()
	var cor := PackedColorArray()
	var ind := PackedInt32Array()
	var usadas := 0
	# distância até a ponta mais perto do trecho, para arredondar começo e fim
	var ate := PackedFloat32Array()
	ate.resize(total)
	var soma := 0.0
	for i in total:
		soma = 0.0 if i == 0 or _pontos[i]["novo"] else soma + _pontos[i]["p"].distance_to(_pontos[i - 1]["p"])
		ate[i] = soma
	soma = 0.0
	for i in range(total - 1, -1, -1):
		soma = 0.0 if i == total - 1 or _pontos[i + 1]["novo"] else soma + _pontos[i]["p"].distance_to(_pontos[i + 1]["p"])
		ate[i] = minf(ate[i], soma)
	for i in total:
		var q: Dictionary = _pontos[i]
		var antes: Vector3 = q["p"] if i == 0 or q["novo"] else _pontos[i - 1]["p"]
		var depois: Vector3 = q["p"] if i == total - 1 or _pontos[i + 1]["novo"] else _pontos[i + 1]["p"]
		var dir := depois - antes
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.01 else Vector3.RIGHT
		var lado := Vector3(-dir.z, 0, dir.x)
		var idade := clampf((agora - float(q["t"])) / dura, 0.0, 1.0)
		var ponta := clampf(ate[i] / raio, 0.0, 1.0)
		var larga := raio * (0.35 + 0.65 * sqrt(ponta))
		var pe: Vector3 = q["p"] + Vector3.UP * SOBE
		for s in [-1.0, 0.0, 1.0]:
			vert.append(pe + lado * larga * s)
			uv.append(Vector2(s, 0))
			cor.append(Color(idade, 0.25 + 0.75 * ponta, 0))
		if i > 0 and not q["novo"]:
			var b := i * 3
			for k in [-3, -2, 0, 0, -2, 1, -2, -1, 1, 1, -1, 2]:
				ind.append(b + k)
		for c in q["chamas"]:
			var viva: float = (agora - float(q["t"])) / (dura * float(c["vida"]))
			if viva >= 1.0:
				continue
			var forca := smoothstep(0.0, 0.07, viva) * (1.0 - smoothstep(0.55, 1.0, viva))
			var tam := 0.45 + 0.55 * forca
			var base := Basis.from_scale(Vector3(float(c["larg"]) * tam, float(c["alto"]) * tam, 1.0))
			_chamas.set_instance_transform(usadas, Transform3D(base, pe + lado * raio * float(c["lado"]) + dir * float(c["vai"])))
			_chamas.set_instance_custom_data(usadas, Color(float(c["sorte"]), forca, 0))
			_chamas.set_instance_color(usadas, Color.WHITE)
			usadas += 1
	_chamas.visible_instance_count = usadas
	_malha.clear_surfaces()
	if ind.is_empty():
		return
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = vert
	dados[Mesh.ARRAY_TEX_UV] = uv
	dados[Mesh.ARRAY_COLOR] = cor
	dados[Mesh.ARRAY_INDEX] = ind
	_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
