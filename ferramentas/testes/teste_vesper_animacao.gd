extends RefCounted
# Vesper: cada skill tem clipe próprio, a adaga nunca sai do lugar na mão, o pé não afunda no chão,
# as pernas correm quando ela bate andando e os efeitos usam ossos que existem no modelo.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const VES := preload("res://herois/skills_ves.gd")
const EF := preload("res://nucleo/efeitos_skill.gd")
const DT := 1.0 / 60.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Vesper animação: " + s)
	var v = HV.new()
	sim.add_child(v)
	if not v.configurar("ves"):
		falha.call("GLB não carregou")
		v.free()
		return problemas
	for k in v.cfg["clipes"]:
		if not v.ap.has_animation(str(v.cfg["clipes"][k])):
			falha.call("falta o clipe %s" % v.cfg["clipes"][k])
	for k in v.cfg["golpes"]:
		var g: Dictionary = v.cfg["golpes"][k]
		if not v.ap.has_animation(str(g["clipe"])) or float(g["impacto"]) >= v.ap.get_animation(str(g["clipe"])).length:
			falha.call("golpe %s sem clipe ou com impacto fora dele" % k)
	# cada skill real, nas três direções da mira, cai num clipe só dela
	var m = sim.make_fighter("ves", sim.CENTER.x, false)
	for f in [PI * 0.5, -PI * 0.5, 0.0]:
		m.f = f
		var vistos := {}
		for par in [[VES.quadros(m, 0), "b"], [VES.quadros(m, 1), "b"], [VES.quadros(m, 2), "b"], [VES.quadros(m, 3), "q"], [VES.quadros(m, 0), "e"],
				[["ult_some"], "r"], [["ult_c1"], "r"], [["ult_c2"], "r"], [["ult_c3"], "r"], [["passo"], "s"]]:
			var n: String = v.clipe_do_golpe(par[0], par[1])
			if n == "" or vistos.has(n):
				falha.call("skill %s %s sem clipe próprio (%s)" % [par[1], par[0], n])
			vistos[n] = true
	# mão e adaga: posição do cabo na palma igual em todo quadro de todo clipe; pé acima do chão
	var esq: Skeleton3D = v.esqueleto
	var cabo := {}
	for n in v.ap.get_animation_list():
		if str(n).contains("/") or str(n) == "RESET":
			continue
		v.ap.play(n, 0.0)
		for i in range(10):
			v.ap.seek(v.ap.get_animation(n).length * i / 10.0, true)
			for lado in ["R", "L"]:
				var t: Transform3D = esq.get_bone_pose(esq.find_bone("adaga." + lado))
				if not cabo.has(lado):
					cabo[lado] = t
				elif (cabo[lado] as Transform3D).origin.distance_to(t.origin) > 0.004 or (cabo[lado] as Transform3D).basis.get_rotation_quaternion().angle_to(t.basis.get_rotation_quaternion()) > 0.03:
					falha.call("%s: adaga %s mexe na mão" % [n, lado])
				if esq.get_bone_global_pose(esq.find_bone("foot." + lado)).origin.y < 0.05:
					falha.call("%s: pé %s dentro do chão" % [n, lado])
	# batendo e andando de lado: as pernas têm de se mexer (senão ela desliza)
	v._tocar("idle", "idle", true, 1.0, 0.0)
	m.f = PI * 0.5
	m.vx = 110.0
	m.vy = 0.0
	var menor := INF
	var maior := -INF
	for volta in range(3):
		sim.set_sp(m, VES.quadros(m, 0), 0.4)
		for i in range(24):
			v.sincronizar(m, null, DT)
			m.seq_left = maxf(0.0, m.seq_left - DT)
			var d: float = esq.get_bone_global_pose(esq.find_bone("foot.R")).origin.distance_to(esq.get_bone_global_pose(esq.find_bone("foot.L")).origin)
			if volta > 0:
				menor = minf(menor, d)
				maior = maxf(maior, d)
	if maior - menor < 0.25:
		falha.call("bate andando com as pernas paradas (variação %.2f m)" % (maior - menor))
	# efeitos presos no corpo usam osso que existe
	for sk in EF.arquivo("ves").get("skills", {}):
		var r := EF.receita("ves/" + str(sk))
		for fase in EF.FASES:
			for c in r[fase]:
				if str(c.get("osso", "")) != "" and esq.find_bone(str(c["osso"])) < 0:
					falha.call("efeito %s usa osso que não existe: %s" % [sk, c["osso"]])
	v.free()
	return problemas
