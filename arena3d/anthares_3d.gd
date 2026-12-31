extends Node3D
# ANTHARES fora do corpo dele: a onda do Q, o anel de fogo do duelo e a arena dele.
# Só desenho: a regra é de herois/skills_anthares.gd. Quem olha de fora vê o anel fraco e os dois como vultos
# (heroi_visual_3d.gd); quem está dentro vê a arena (anthares_arena_3d.gd). Os nós são guardados e reaproveitados. Medidas em metros.

const SA := preload("res://herois/skills_anthares.gd")
const FOGO := preload("res://shaders/anthares_fogo.gdshader")
const Arena := preload("res://arena3d/anthares_arena_3d.gd")
const Rastro := preload("res://arena3d/anthares_rastro_3d.gd")
const PPM := 24.0
const ALTO_ANEL := 1.2

static var _malha_anel: ArrayMesh
static var _malha_onda: ArrayMesh

var _aneis: Array = []      # {no, mat, a}
var _ondas: Array = []      # {no, mat}
var _arena: Arena
var _rastros := {}          # lutador -> Rastro


## Parede em arco de raio 1 e altura 1, aberta em cima e embaixo. UV.x corre pelo arco.
static func _parede(graus: float, lados: int, abre: float, alturas := [1.0, 0.0]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in lados + 1:
		var u := float(i) / lados
		var a := deg_to_rad(graus) * (u - 0.5)
		for alto in alturas:
			st.set_uv(Vector2(u, 1.0 - alto))
			var r: float = 1.0 + abre * alto
			st.add_vertex(Vector3(cos(a) * r, alto, sin(a) * r))
	for i in lados:
		var passo := alturas.size()
		for j in passo - 1:
			for k in [0, 1, passo, 1, passo + 1, passo]:
				st.add_index(i * passo + j + k)
	return st.commit()


func _init() -> void:
	if _malha_anel == null:
		_malha_anel = _parede(360.0, 72, -0.10)   # inclinada para dentro: a câmera vem de cima e não veria a parte da frente
		_malha_onda = _parede(150.0, 48, -0.44, [1.0, 0.16, 0.0])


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


## Uma vez por quadro. `ve` diz se o corpo do lutador aparece nesta tela.
func atualizar(sim, cam: Camera3D, mundo: Callable, ve: Callable, dt: float) -> void:
	var eu = sim.visao_quem()
	var n := 0
	for m in sim.P:
		if m.duelo_com == null or not m.duelo_rei or not ve.call(m) or eu == m or eu == m.duelo_com:
			continue            # quem está dentro vê a arena, não o anel
		if n >= _aneis.size():
			_aneis.append(_no(_malha_anel, 64.0, 0.0))
		var c: Dictionary = _aneis[n]
		n += 1
		var idade: float = sim.gtime - m.duelo_desde
		var no: Node3D = c["no"]
		no.visible = true
		no.position = mundo.call(m.duelo_x, m.duelo_y)
		var r: float = SA.raio_anel(sim, m) / PPM * clampf(idade / 0.22, 0.05, 1.0)
		no.scale = Vector3(r, ALTO_ANEL, r)
		(c["mat"] as ShaderMaterial).set_shader_parameter("forca", 0.4)
	for i in range(n, _aneis.size()):
		(_aneis[i]["no"] as Node3D).visible = false
	_passo_arena(sim, cam, mundo, dt)
	_passo_ondas(sim, mundo)
	_passo_rastros(sim, mundo, ve)


## O duelo de quem está na tela: centro em px da simulação, anel em metros e idade. Vazio = não está em duelo.
static func duelo_na_tela(sim) -> Dictionary:
	var eu = sim.visao_quem()
	if eu == null or eu.duelo_com == null or eu.hp <= 0.0:
		return {}
	return {"x": eu.duelo_x, "y": eu.duelo_y, "anel": SA.raio_anel(sim, eu) / PPM, "idade": sim.gtime - eu.duelo_desde}


func _passo_arena(sim, cam: Camera3D, mundo: Callable, dt: float) -> void:
	var d := duelo_na_tela(sim)
	if _arena == null:
		if d.is_empty():
			return
		_arena = Arena.new()
		add_child(_arena)
	if d.is_empty():
		_arena.atualizar(false, Vector3.ZERO, 0.0, 0.0, cam, dt)
	else:
		_arena.atualizar(true, mundo.call(d["x"], d["y"]), d["anel"], d["idade"], cam, dt)


func _passo_ondas(sim, mundo: Callable) -> void:
	var n := 0
	var meu: int = sim.visao_time()
	for p in sim.na_tela(sim.proj):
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


# O fogo no chão da Marcha do Rei. Quem está na arena do duelo não vê o rastro que ficou no mapa, e o contrário também.
func _passo_rastros(sim, mundo: Callable, ve: Callable) -> void:
	for m in _rastros.keys():
		if not m in sim.P:
			(_rastros[m] as Node).queue_free()
			_rastros.erase(m)
	var eu = sim.visao_quem()
	for m in sim.P:
		if m.cls != "anthares":
			continue
		var marcha: bool = m.hp > 0.0 and SA.marchando(sim, m) and ve.call(m)
		if not _rastros.has(m):
			if not marcha:
				continue
			_rastros[m] = Rastro.new()
			add_child(_rastros[m])
		var r: Rastro = _rastros[m]
		var plano: int = sim.plano_de(m)
		if int(r.get_meta("plano", plano)) != plano:
			r.limpar()
		r.set_meta("plano", plano)
		var S: Dictionary = sim.BAL["anthares"]["skills"]["s"]
		r.atualizar(marcha, mundo.call(m.x, m.y), sim.gtime, float(S.get("brasa_raio", 24.0)) / PPM, float(S.get("brasa_duracao", 2.0)))
		if eu != null and sim.plano_de(eu) != plano:
			r.visible = false
