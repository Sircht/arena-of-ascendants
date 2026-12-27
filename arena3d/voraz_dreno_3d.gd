extends Node3D
# DRENO DO VORAZ: a área no chão (cone do Q ou círculo da ult) e os fios de luz. Só desenho: a regra é de
# herois/skills_voraz.gd e o estado vem de m.chg_t. O fio vermelho corre do inimigo para ele; o verde, dele
# para o aliado que a ult cura. Os nós são guardados e reaproveitados.

const SV := preload("res://herois/skills_voraz.gd")
const FIO := preload("res://shaders/runa_fio.gdshader")
const AREA := preload("res://shaders/voraz_dreno.gdshader")
const SANGUE := Color(1.0, 0.22, 0.36)
const VERDE := Color(0.45, 1.0, 0.6)

var _areas: Array = []    # uma por Voraz na partida
var _fios: Array = []     # {no, mat, usado}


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
		if m.cls != "voraz":
			continue
		if n >= _areas.size():
			_areas.append(_nova_area())
		var c: Dictionary = _areas[n]
		n += 1
		var ult: bool = SV.na_ult(m)
		var dreno: bool = SV.drenando(m)
		var aceso: bool = (ult or dreno) and ve.call(m)
		c["a"] = move_toward(c["a"], 1.0 if aceso else 0.0, dt * 7.0)
		var no: Node3D = c["no"]
		no.visible = c["a"] > 0.01
		if not no.visible:
			continue
		var mat: ShaderMaterial = c["mat"]
		mat.set_shader_parameter("forca", c["a"])
		var pe: Vector3 = mundo.call(m.x, m.y)
		no.position = pe + Vector3(0, 0.07, 0)
		if not aceso:
			continue
		var S: Dictionary = sim.sk(m, "r" if ult else "q")
		var raio: float = float(S.get("raio", 180.0)) * sim.CARTAS.mult_alcance_mira(sim, m, "r" if ult else "q")
		var ponta: Vector3 = mundo.call(m.x + cos(m.f) * raio, m.y + sin(m.f) * raio) - pe
		no.scale = Vector3(ponta.length(), 1.0, ponta.length())
		no.rotation.y = atan2(-ponta.z, ponta.x)
		mat.set_shader_parameter("meio_arco", PI if ult else deg_to_rad(float(S.get("arco", 60.0))) * 0.5)
		mat.set_shader_parameter("cheio", 1.0 if ult else clampf(SV.tempo(m, "vz_q") / maxf(0.1, float(S.get("duracao", 3.0))), 0.0, 1.0))
		var peito := pe + Vector3(0, 1.15, 0)
		var alvos: Array = SV.em_volta(sim, m) if ult else []
		if dreno:
			for o in SV.no_cone(sim, m):
				if not alvos.has(o):
					alvos.append(o)
		for o in alvos:
			if ve.call(o):
				f = _ligar(f, mundo.call(o.x, o.y) + Vector3(0, 1.0, 0), peito, SANGUE)
		if ult and not alvos.is_empty():
			for o in SV.aliados_na_ult(sim, m):
				if ve.call(o):
					f = _ligar(f, peito, mundo.call(o.x, o.y) + Vector3(0, 1.0, 0), VERDE)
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
