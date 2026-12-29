extends Node3D
# ULT DA AURELIA: o círculo de luz no chão e os fios. Só desenho: a regra é de herois/skills_aurelia.gd e o estado
# vem de m.chg_t. O fio dourado corre do inimigo para ela; o verde claro, dela para o aliado que a ult cura.
# As asas e a auréola são do próprio modelo (arena3d/heroi_visual_3d.gd). Os nós são guardados e reaproveitados.

const SA := preload("res://herois/skills_aurelia.gd")
const FIO := preload("res://shaders/runa_fio.gdshader")
const Skins := preload("res://nucleo/skins_heroi.gd")
const AREA := preload("res://shaders/aurelia_aura.gdshader")
const OURO := Color(1.0, 0.8, 0.3)
const CURA := Color(0.62, 1.0, 0.62)

var _areas: Array = []    # uma por Aurelia na partida
var _fios: Array = []     # {no, mat}


func _nova_area() -> Dictionary:
	var no := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 2.0
	no.mesh = plano
	var mat := ShaderMaterial.new()
	mat.shader = AREA
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return {"no": no, "mat": mat, "a": 0.0}


func _novo_fio() -> Dictionary:
	var fita := QuadMesh.new()           # a posição de verdade sai do shader
	fita.size = Vector2.ONE
	fita.subdivide_width = 12
	var no := MeshInstance3D.new()
	no.mesh = fita
	var mat := ShaderMaterial.new()
	mat.shader = FIO
	mat.set_shader_parameter("largura", 0.4)
	mat.set_shader_parameter("ativo", 0.85)
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 20, 80))
	add_child(no)
	return {"no": no, "mat": mat}


## Uma vez por quadro. `ve` diz se o corpo do lutador aparece nesta tela: o fio não entrega quem está escondido.
func atualizar(sim, mundo: Callable, ve: Callable, dt: float) -> void:
	var n := 0
	var f := 0
	for m in sim.P:
		if m.cls != "aurelia" or sim.fora_da_tela(m):
			continue
		if n >= _areas.size():
			_areas.append(_nova_area())
		var c: Dictionary = _areas[n]
		n += 1
		var aceso: bool = SA.na_ult(m) and ve.call(m)
		c["a"] = move_toward(c["a"], 1.0 if aceso else 0.0, dt * 5.0)
		var no: Node3D = c["no"]
		no.visible = c["a"] > 0.01
		if not no.visible:
			continue
		var mat: ShaderMaterial = c["mat"]
		mat.set_shader_parameter("forca", c["a"])
		var pele: Dictionary = Skins.dados("aurelia", Skins.na_luta(sim, m))
		mat.set_shader_parameter("cor", Color(str(pele.get("ult_cor", "ffbd3d"))))
		mat.set_shader_parameter("nucleo", Color(str(pele.get("ult_nucleo", "fff2bd"))))
		var pe: Vector3 = mundo.call(m.x, m.y)
		no.position = pe + Vector3(0, 0.07, 0)
		if not aceso:
			continue
		var raio: float = float(sim.sk(m, "r").get("raio", 180.0)) * sim.CARTAS.mult_alcance_mira(sim, m, "r")
		var r3: float = (mundo.call(m.x + raio, m.y) - pe).length()
		no.scale = Vector3(r3, 1.0, r3)
		var peito := pe + Vector3(0, 1.3, 0)
		var alvos: Array = SA.em_volta(sim, m)
		for o in alvos:
			if ve.call(o):
				f = _ligar(f, mundo.call(o.x, o.y) + Vector3(0, 1.0, 0), peito, Color(str(pele["ult_fio"])) if pele.has("ult_fio") else OURO)
		if not alvos.is_empty():
			for o in SA.aliados_na_ult(sim, m):
				if ve.call(o):
					f = _ligar(f, peito, mundo.call(o.x, o.y) + Vector3(0, 1.0, 0), CURA)
	for i in range(n, _areas.size()):
		(_areas[i]["no"] as Node3D).visible = false
	for i in range(f, _fios.size()):
		(_fios[i]["no"] as Node3D).visible = false


# acende o fio de número `i` entre dois pontos e devolve o próximo número livre
func _ligar(i: int, de: Vector3, ate: Vector3, cor: Color) -> int:
	if i >= _fios.size():
		_fios.append(_novo_fio())
	var mat: ShaderMaterial = _fios[i]["mat"]
	mat.set_shader_parameter("de", de)
	mat.set_shader_parameter("ate", ate)
	mat.set_shader_parameter("cor", cor)
	(_fios[i]["no"] as Node3D).visible = true
	return i + 1
