extends Node3D
# ANTHARES fora do corpo dele: a onda do Q, o anel de fogo do duelo e a sala com a estrela vermelha.
# Só desenho: a regra é de herois/skills_anthares.gd. Quem olha de fora vê o anel fraco e os dois como vultos
# (heroi_visual_3d.gd); quem está dentro vê a sala. Os nós são guardados e reaproveitados. Medidas em metros.

const SA := preload("res://herois/skills_anthares.gd")
const FOGO := preload("res://shaders/anthares_fogo.gdshader")
const SALA := preload("res://shaders/anthares_sala.gdshader")
const PPM := 24.0
const ALTO_ANEL := 2.1

static var _malha_anel: ArrayMesh
static var _malha_onda: ArrayMesh

var _aneis: Array = []      # {no, mat, a}
var _ondas: Array = []      # {no, mat}
var _sala: ColorRect
var _sala_mat: ShaderMaterial
var _sala_k := 0.0
var _ultimo := {}           # centro e raio do duelo que acabou, para a sala sumir no lugar


## Parede em arco de raio 1 e altura 1, aberta em cima e embaixo. UV.x corre pelo arco.
static func _parede(graus: float, lados: int, abre: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in lados + 1:
		var u := float(i) / lados
		var a := deg_to_rad(graus) * (u - 0.5)
		for alto in [1.0, 0.0]:
			st.set_uv(Vector2(u, 1.0 - alto))
			var r: float = 1.0 + abre * alto
			st.add_vertex(Vector3(cos(a) * r, alto, sin(a) * r))
	for i in lados:
		for k in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + k)
	return st.commit()


func _init() -> void:
	if _malha_anel == null:
		_malha_anel = _parede(360.0, 72, -0.10)   # inclinada para dentro: a câmera vem de cima e não veria a parte da frente
		_malha_onda = _parede(150.0, 20, -0.25)


func _no(malha: Mesh, voltas: float, pontas: float) -> Dictionary:
	var no := MeshInstance3D.new()
	no.mesh = malha
	var mat := ShaderMaterial.new()
	mat.shader = FOGO
	mat.set_shader_parameter("voltas", voltas)
	mat.set_shader_parameter("pontas", pontas)
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return {"no": no, "mat": mat, "a": 0.0}


func _montar_sala() -> void:
	var camada := CanvasLayer.new()
	camada.layer = -1            # por cima do 3D e por baixo de vidas, números e interface
	add_child(camada)
	_sala = ColorRect.new()
	_sala.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sala_mat = ShaderMaterial.new()
	_sala_mat.shader = SALA
	_sala.material = _sala_mat
	camada.add_child(_sala)


## Uma vez por quadro. `ve` diz se o corpo do lutador aparece nesta tela.
func atualizar(sim, cam: Camera3D, mundo: Callable, ve: Callable, dt: float) -> void:
	var eu = sim.visao_quem()
	var n := 0
	for m in sim.P:
		if m.duelo_com == null or not m.duelo_rei or not ve.call(m):
			continue
		if n >= _aneis.size():
			_aneis.append(_no(_malha_anel, 64.0, 0.0))
		var c: Dictionary = _aneis[n]
		n += 1
		var dentro: bool = eu == m or eu == m.duelo_com
		var idade: float = sim.gtime - m.duelo_desde
		var no: Node3D = c["no"]
		no.visible = true
		no.position = mundo.call(m.duelo_x, m.duelo_y)
		var r: float = SA.raio_anel(sim, m) / PPM * clampf(idade / 0.22, 0.05, 1.0)
		no.scale = Vector3(r, ALTO_ANEL * (1.0 if dentro else 0.55), r)
		(c["mat"] as ShaderMaterial).set_shader_parameter("forca", 1.0 if dentro else 0.4)
	for i in range(n, _aneis.size()):
		(_aneis[i]["no"] as Node3D).visible = false
	_passo_sala(sim, eu, cam, mundo, dt)
	_passo_ondas(sim, mundo)


func _passo_sala(sim, eu, cam: Camera3D, mundo: Callable, dt: float) -> void:
	var dentro: bool = eu != null and eu.duelo_com != null and eu.hp > 0.0
	if dentro and _sala == null:
		_montar_sala()
	if _sala == null:
		return
	_sala_k = move_toward(_sala_k, 1.0 if dentro else 0.0, dt / (0.28 if dentro else 0.35))
	_sala.visible = _sala_k > 0.005
	if not _sala.visible:
		return
	if dentro:
		_ultimo = {"x": eu.duelo_x, "y": eu.duelo_y, "r": SA.raio_anel(sim, eu),
			"fim": clampf((sim.gtime - eu.duelo_desde) / maxf(0.1, eu.duelo_ate - eu.duelo_desde), 0.0, 1.0)}
	var tela: Vector2 = _sala.get_viewport_rect().size
	var o: Vector3 = mundo.call(_ultimo["x"], _ultimo["y"])
	var r: float = float(_ultimo["r"]) / PPM * (1.0 if dentro else 1.0 + (1.0 - _sala_k) * 4.0)   # no fim a sala se abre para fora
	var c := cam.unproject_position(o)
	_sala_mat.set_shader_parameter("tela", tela)
	_sala_mat.set_shader_parameter("centro", c)
	_sala_mat.set_shader_parameter("raio", Vector2(absf(cam.unproject_position(o + Vector3(r, 0, 0)).x - c.x), absf(cam.unproject_position(o + Vector3(0, 0, r)).y - c.y)))
	_sala_mat.set_shader_parameter("corpo", absf(cam.unproject_position(o + Vector3(0, 2.7, 0)).y - c.y))
	_sala_mat.set_shader_parameter("forca", _sala_k)
	_sala_mat.set_shader_parameter("fim", _ultimo["fim"])


func _passo_ondas(sim, mundo: Callable) -> void:
	var n := 0
	var meu: int = sim.visao_time()
	for p in sim.proj:
		if not p is Dictionary or p.get("o") == null or p["o"].cls != "anthares" or str(p["src"]) != "q":
			continue
		if p["o"].team != meu and not sim.ponto_visto_por(meu, p["x"], p["y"]):
			continue
		if n >= _ondas.size():
			_ondas.append(_no(_malha_onda, 9.0, 1.0))
		var no: Node3D = _ondas[n]["no"]
		n += 1
		no.visible = true
		var larga: float = float(p["r"]) / PPM * 1.25
		var dir := Vector3(p["vx"], 0, p["vy"]).normalized()
		var andou := clampf(float(p.get("dist", 0.0)) / 40.0, 0.35, 1.0)
		var aqui: Vector3 = mundo.call(p["x"], p["y"])
		no.position = aqui - dir * larga * 0.7
		no.rotation = Vector3(0, -atan2(dir.z, dir.x), 0)
		no.scale = Vector3(larga, 1.9 * andou, larga)
	for i in range(n, _ondas.size()):
		(_ondas[i]["no"] as Node3D).visible = false
