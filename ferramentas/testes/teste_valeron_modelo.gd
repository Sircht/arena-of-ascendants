extends RefCounted
# VALERON (modelo de ferramentas/valeron/gerar.py). Confere no GLB importado o que o olho cobra:
#  1) todo clipe pedido em data/herois_3d.json existe;
#  2) a espada nunca muda de lugar nem gira em relação à mão, em nenhum quadro de nenhum clipe;
#  3) nos golpes de duas mãos a mão esquerda fica no cabo do preparo até depois do impacto;
#  4) o osso do pé não afunda no chão e a capa não passa para a frente do peito;
#  5) o impacto do Quebra-Terra nasce no destino do salto, nunca preso no herói;
#  6) o "impacto" de cada golpe cai dentro do clipe.
# Sem GLB importado, pula.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const PASSO := 1.0 / 30.0
const FOLGA_GRIP := 0.002          # metros
const DUAS_MAOS := {"attack3": Vector2(0.0, 0.5), "q_sismico": Vector2(0.15, 0.9), "ult_quebra": Vector2(0.1, 1.1)}


static func rodar(sim) -> Array:
	var problemas: Array = []
	for camada in sim.fx.EFEITOS.receita("war/r").get("impacto", []):
		if not camada["tipo"] in ["som", "tremor"] and str(camada.get("ancora", "dono")) != "ponto":
			problemas.append("Valeron: camada do impacto do R presa no herói (%s)" % camada["tipo"])
	if not HV.tem_modelo("war"):
		return problemas
	var hv = HV.new()
	sim.add_child(hv)
	if hv.configurar("war"):
		problemas.append_array(_conferir(hv))
	for mi in hv.malhas:
		(mi as MeshInstance3D).material_overlay = null
	sim.remove_child(hv)
	hv.free()
	return problemas


static func _conferir(hv) -> Array:
	var problemas: Array = []
	var sk: Skeleton3D = hv._achar_esqueleto(hv.modelo)
	var o := {}
	for nome in ["hand.R", "hand.L", "espada", "foot.R", "foot.L", "chest", "capa_c_3"]:
		# o Godot troca o ponto do nome do osso por "_" ao importar
		o[nome] = maxi(sk.find_bone(nome), sk.find_bone(nome.replace(".", "_")))
		if o[nome] < 0:
			return ["Valeron: falta o osso " + nome]
	var clipes: Array = hv.cfg.get("clipes", {}).values()
	var impactos: Dictionary = hv.cfg.get("impacto", {})
	for g in hv.cfg.get("golpes", {}).values():
		clipes.append(g["clipe"])
		if not impactos.has(g["clipe"]) or float(impactos[g["clipe"]]) != float(g["impacto"]):
			problemas.append("Valeron: impacto de %s diferente entre golpes e impacto" % g["clipe"])
	var presa := Transform3D()
	var tem_ref := false
	for c in clipes:
		if not hv.ap.has_animation(c):
			problemas.append("Valeron: clipe %s não existe no GLB" % c)
			continue
		var dur: float = hv.ap.get_animation(c).length
		if impactos.has(c) and float(impactos[c]) >= dur * 0.8:
			problemas.append("Valeron: impacto de %s fora do clipe" % c)
		var faixa: Vector2 = DUAS_MAOS.get(c, Vector2(-1, -1))
		hv.ap.play(c, 0.0)
		var t := 0.0
		var ruim := ""
		while t <= dur:
			hv.ap.seek(t, true)
			var mao: Transform3D = sk.get_bone_global_pose(o["hand.R"])
			var esp: Transform3D = sk.get_bone_global_pose(o["espada"])
			var rel := mao.affine_inverse() * esp
			if not tem_ref:
				presa = rel
				tem_ref = true
			if rel.origin.distance_to(presa.origin) > FOLGA_GRIP or rel.basis.z.angle_to(presa.basis.z) > 0.01:
				ruim = "a espada mexeu na mão"
			if t >= faixa.x and t <= faixa.y:
				# centro do punho esquerdo (mesmo lugar do direito, espelhado) até o eixo do cabo
				var pl: Transform3D = sk.get_bone_global_pose(o["hand.L"])
				var punho := pl * Vector3(-presa.origin.x, presa.origin.y, presa.origin.z)
				var d := punho - esp.origin
				if (d - esp.basis.z * d.dot(esp.basis.z)).length() > 0.03:
					ruim = "a mão esquerda soltou do cabo"
			for pe in ["foot.R", "foot.L"]:
				if sk.get_bone_global_pose(o[pe]).origin.y < 0.03:
					ruim = "o pé entrou no chão"
			if c != "die":
				var peito: Transform3D = sk.get_bone_global_pose(o["chest"])
				var frente := Vector3(peito.basis.z.x, 0, peito.basis.z.z).normalized()
				if (sk.get_bone_global_pose(o["capa_c_3"]).origin - peito.origin).dot(frente) > 0.15:
					ruim = "a capa passou para a frente do peito"
			if ruim != "":
				problemas.append("Valeron: %s em %s, %.2f s" % [ruim, c, t])
				break
			t += PASSO
	return problemas
