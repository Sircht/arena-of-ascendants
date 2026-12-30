extends Node3D
# VULTO DO SHIFT da skin Coveiro Espectral do Boreas: o corpo dele em alma fica onde ele estava e se desfaz.
# Só desenho. Um vulto por Boreas com a skin, criado uma vez e reaproveitado: copia a pose dos ossos no instante
# do Shift e não anima mais, então fora do Shift não custa nada.

const ALMA := preload("res://shaders/alma.gdshader")
const DURA_S := 0.65

var _de := {}   # lutador -> {esq, mat, t, dash, onde}


func atualizar(sim, skin_de: Callable, modelo_de: Callable, dt: float) -> void:
	for m in _de.keys():
		if not sim.P.has(m):   # partida nova: o lutador antigo se foi
			_de[m]["esq"].queue_free()
			_de.erase(m)
	for m in sim.P:
		if m.cls != "mag" or skin_de.call(m) != "espectral":
			continue
		var modelo = modelo_de.call(m)
		if not _de.has(m):
			if modelo == null or modelo.esqueleto == null:
				continue
			_de[m] = _criar(modelo.esqueleto)
		var v: Dictionary = _de[m]
		var saiu: bool = m.dash > 0.0 and float(v["dash"]) <= 0.0
		v["dash"] = m.dash
		if modelo != null and modelo.esqueleto != null:
			if saiu and v["onde"] != null:
				_marcar(v, modelo.esqueleto)
			v["onde"] = modelo.esqueleto.global_transform
		else:
			v["onde"] = null   # escondido na névoa: não deixa vulto para trás
		_passo(v, dt)


func _passo(v: Dictionary, dt: float) -> void:
	if not v["esq"].visible:
		return
	v["t"] += dt
	var k := clampf(float(v["t"]) / DURA_S, 0.0, 1.0)
	v["esq"].visible = k < 1.0
	v["mat"].set_shader_parameter("opacidade", 0.75 * (1.0 - k * k))


func _marcar(v: Dictionary, de: Skeleton3D) -> void:
	var esq: Skeleton3D = v["esq"]
	esq.global_transform = v["onde"]
	for i in range(de.get_bone_count()):
		esq.set_bone_pose(i, de.get_bone_pose(i))
	esq.visible = true
	v["t"] = 0.0


func _criar(de: Skeleton3D) -> Dictionary:
	var esq := Skeleton3D.new()
	for i in range(de.get_bone_count()):
		esq.add_bone(de.get_bone_name(i))
	for i in range(de.get_bone_count()):
		esq.set_bone_parent(i, de.get_bone_parent(i))
		esq.set_bone_rest(i, de.get_bone_rest(i))
	var mat := ShaderMaterial.new()
	mat.shader = ALMA
	for filho in de.get_children():
		if not (filho is MeshInstance3D) or (filho as MeshInstance3D).skin == null:
			continue
		var copia := MeshInstance3D.new()
		copia.mesh = filho.mesh
		copia.skin = filho.skin
		copia.material_override = mat
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		esq.add_child(copia)
		copia.skeleton = NodePath("..")
	esq.visible = false
	add_child(esq)
	return {"esq": esq, "mat": mat, "t": 0.0, "dash": 0.0, "onde": null}
