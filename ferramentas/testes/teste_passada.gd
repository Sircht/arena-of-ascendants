extends RefCounted
# PASSADA x VELOCIDADE: o clipe run toca na razão (velocidade do herói / vel_ref). Se vel_ref
# não bate com a passada real do clipe, o pé escorrega no chão. Este teste mede a passada do
# GLB (pé mais baixo andando para trás, em px/s da simulação) e confere:
#  1) vel_ref do data/herois_3d.json a no máximo 10 por cento da medida (trocou o clipe? atualize);
#  2) imprime o escorregamento que sobra na velocidade de cruzeiro (limite do clipe em 1,6x).
# Sem GLB importado, pula o herói.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const DT := 1.0 / 120.0
const TOLERANCIA := 0.10
const VEL_CLIPE_MAX := 1.6   # mesmo limite de heroi_visual_3d.gd


static func medir_passada(hv) -> float:
	var sk: Skeleton3D = hv._achar_esqueleto(hv.modelo)
	if sk == null:
		return 0.0
	var pes: Array = []
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b).to_lower()
		if "foot" in n and not "toe" in n and not "end" in n:
			pes.append(b)
	var clip: String = hv._nome_clipe("run")
	if pes.is_empty() or not hv.ap.has_animation(clip):
		return 0.0
	hv.ap.play(clip)
	var dur: float = hv.ap.get_animation(clip).length
	var amostras: Array = []
	var ant := {}
	var t := 0.0
	while t <= dur * 2.0:
		hv.ap.seek(fmod(t, dur), true)
		var pos := {}
		for b in pes:
			pos[b] = sk.global_transform * sk.get_bone_global_pose(b).origin
		if not ant.is_empty() and t > dur * 0.5:
			var baixo = pes[0]
			for b in pes:
				if pos[b].y < pos[baixo].y:
					baixo = b
			var v: Vector3 = (pos[baixo] - ant[baixo]) / DT
			v.y = 0.0
			amostras.append(v.length())
		ant = pos
		t += DT
	if amostras.is_empty():
		return 0.0
	amostras.sort()
	return float(amostras[amostras.size() / 2]) * 24.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	# Aion entra nas duas formas: Tecelao run com vel_ref, Ponteiro
	# ponteiro_run com vel_ref_ponteiro, um clipe de locomocao por forma.
	var casos: Array = []
	for cls in ["war", "brom", "dk", "ves", "arc", "mag"]:
		casos.append({"cls": cls, "forma": 0, "rotulo": cls, "campo_ref": "vel_ref", "spd": 0.0})
	casos.append({"cls": "aion", "forma": 0, "rotulo": "aion tecelao", "campo_ref": "vel_ref", "spd": 138.0})
	casos.append({"cls": "aion", "forma": 1, "rotulo": "aion ponteiro", "campo_ref": "vel_ref_ponteiro", "spd": 154.56})
	for caso in casos:
		var cls := str(caso["cls"])
		if not HV.tem_modelo(cls):
			continue
		var hv = HV.new()
		sim.add_child(hv)
		if hv.configurar(cls):
			hv._aion_forma = int(caso["forma"])
			if cls == "aion":
				# escala real da forma em partida, igual sincronizar()
				var alvo := 1.10 if int(caso["forma"]) == 1 else 0.96
				hv.modelo.scale = Vector3.ONE * alvo * hv._escala_base
			var medida := medir_passada(hv)
			var ref := float(hv.cfg.get(str(caso["campo_ref"]), 0.0))
			var spd := float(caso["spd"])
			if spd <= 0.0:
				spd = float(sim.CLS.get(cls, {}).get("spd", 0.0))
			if medida > 0.0:
				if ref <= 0.0 or absf(ref - medida) > medida * TOLERANCIA:
					problemas.append("Passada: %s vel_ref %.0f, clipe mede %.0f px/s (atualize data/herois_3d.json)" % [str(caso["rotulo"]), ref, medida])
				var sobra := maxf(0.0, spd - medida * VEL_CLIPE_MAX)
				print("   passada %s: clipe %.0f px/s, herói %.0f px/s, clipe a %.2fx, pé escorrega %.0f px/s" % [str(caso["rotulo"]), medida, spd, minf(spd / medida, VEL_CLIPE_MAX), sobra])
			elif cls == "aion":
				problemas.append("Passada: %s nao mediu o clipe de locomocao" % str(caso["rotulo"]))
		for mi in hv.malhas:
			(mi as MeshInstance3D).material_overlay = null
		sim.remove_child(hv)
		hv.free()
	return problemas
