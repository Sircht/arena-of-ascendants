extends SceneTree
# Mede a altura real de cada herói 3D em idle: topo da malha, osso da cabeça
# e âncora atual da placa. Uso:
# godot --headless --path . -s res://ferramentas/medir_altura_placa.gd

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const CLASSES := ["arc", "dk", "war", "brom", "mag", "ves", "aion", "atlas", "daiken", "vorana", "mori"]


func _topo_malha(hv) -> float:
	var topo := 0.0
	for mi in hv.malhas:
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		var caixa: AABB = m3.global_transform * m3.mesh.get_aabb()
		topo = maxf(topo, caixa.position.y + caixa.size.y)
	return topo


func _medir(cls: String, rotulo: String) -> void:
	var hv = HV.new()
	root.add_child(hv)
	if not hv.configurar(cls):
		print(rotulo, " SEM MODELO")
		hv.queue_free()
		return
	if cls == "brom" and rotulo.ends_with("colosso"):
		hv._trocar_colosso(true)
	if cls == "aion" and rotulo.ends_with("ponteiro"):
		hv._aion_forma = 1
		hv.modelo.scale = Vector3.ONE * 1.10 * hv._escala_base
	if cls == "aion" and rotulo.ends_with("tecelao"):
		hv.modelo.scale = Vector3.ONE * 0.96 * hv._escala_base
	# idle assentado: avança o clipe um pouco e mede em três instantes
	var topos: Array[float] = []
	var cabecas: Array[float] = []
	var ancoras: Array[float] = []
	for t in [0.0, 0.5, 1.0]:
		if hv.ap != null and hv.ap.has_animation(hv._nome_clipe("idle")):
			hv.ap.play(hv._nome_clipe("idle"), 0.0)
			hv.ap.seek(t, true)
		if hv.esqueleto != null:
			hv.esqueleto.force_update_all_bone_transforms()
		topos.append(_topo_malha(hv))
		var pose: Vector3 = hv.centro_pose_global()
		cabecas.append(pose.y)
		ancoras.append(pose.y + 0.32)
	print("%s altura_m=%.3f escala_base=%.3f topo_malha=%.3f/%.3f/%.3f cabeca=%.3f/%.3f/%.3f ancora_atual=%.3f" % [
		rotulo, float(hv.cfg.get("altura_m", 0.0)), hv._escala_base,
		topos[0], topos[1], topos[2], cabecas[0], cabecas[1], cabecas[2], ancoras[1]])
	hv.queue_free()


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	await process_frame
	await process_frame
	for cls in CLASSES:
		_medir(cls, cls)
		await process_frame
	_medir("brom", "brom_colosso")
	await process_frame
	_medir("aion", "aion_tecelao")
	await process_frame
	_medir("aion", "aion_ponteiro")
	quit(0)
