extends RefCounted
# Testes do modo diagnóstico do boneco 3D (arena3d/esqueleto_debug_3d.gd):
# acha o esqueleto e as malhas, os 4 modos ciclam na ordem, CLAY troca o material,
# SÓ OSSOS esconde as malhas, MODELO devolve tudo como era, e o desenho sai com linhas.
# Também confere que o modo diagnóstico NÃO mexe na pose do esqueleto (só desenha).
# Devolve a lista de problemas (vazia = tudo certo).

const DEBUG := preload("res://arena3d/esqueleto_debug_3d.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Esqueleto debug: " + s)

	# boneco mínimo: quadril -> coxa -> canela, e uma malha
	var raiz := Node3D.new()
	var sk := Skeleton3D.new()
	raiz.add_child(sk)
	for b in [["quadril", -1, Vector3(0, 1.0, 0)], ["coxa", 0, Vector3(0.1, 0, 0)], ["canela", 1, Vector3(0, -0.45, 0)]]:
		var i := sk.add_bone(b[0])
		sk.set_bone_parent(i, b[1])
		sk.set_bone_rest(i, Transform3D(Basis(), b[2]))
		sk.set_bone_pose(i, Transform3D(Basis(), b[2]))
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	sk.add_child(mi)
	if sim is Node and (sim as Node).is_inside_tree():
		(sim as Node).add_child(raiz)

	var dbg = DEBUG.new()
	raiz.add_child(dbg)
	if not dbg.ligar(raiz):
		falha.call("não achou o Skeleton3D")
	if dbg.malhas.size() != 1:
		falha.call("devia achar 1 malha, achou %d" % dbg.malhas.size())
	var pose_antes := sk.get_bone_global_pose(2)

	var ordem := []
	for i in 4:
		ordem.append(dbg.proximo_modo())
		match dbg.modo:
			DEBUG.CLAY:
				if mi.material_override == null or not mi.visible:
					falha.call("modo clay devia mostrar a malha com material de argila")
			DEBUG.SO_OSSOS:
				if mi.visible:
					falha.call("modo só ossos devia esconder a malha")
			DEBUG.MODELO:
				if not mi.visible or mi.material_override != null:
					falha.call("modo modelo devia devolver a malha como era")
	if ordem != [DEBUG.ESQUELETO, DEBUG.CLAY, DEBUG.SO_OSSOS, DEBUG.MODELO]:
		falha.call("ordem dos modos errada: %s" % str(ordem))

	if raiz.is_inside_tree():
		dbg.definir_modo(DEBUG.ESQUELETO)
		dbg.desenhar()
		var im: ImmediateMesh = dbg._im
		if im.get_surface_count() != 1 or (im.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() < 4:
			falha.call("desenho dos ossos saiu vazio")
	if not sk.get_bone_global_pose(2).is_equal_approx(pose_antes):
		falha.call("modo diagnóstico mexeu na pose (devia só desenhar)")

	raiz.free()
	return problemas
