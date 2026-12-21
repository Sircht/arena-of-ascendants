extends RefCounted
# Animações do KayKit nos heróis (arena3d/kaykit_retarget.gd + data/herois_3d.json "kaykit").
# Confere, para os 6 heróis: os clipes kaykit/die e kaykit/hurt entram no AnimationPlayer;
# a morte deita o boneco (o quadril desce pelo menos 35% da altura dele); o tranco de dano
# volta perto da pose de pé; e o boneco caído escolhe o clipe die. Devolve a lista de problemas.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const CLS := ["war", "brom", "dk", "ves", "arc", "mag"]
# A Lyra ("arc") tem morte e tranco feitos para ela dentro do lyra.glb desde 21/12/2026: passa pelas
# MESMAS conferências, só que com os clipes die e hurt dela no lugar dos kaykit/.
const PROPRIOS := ["arc"]


static func _quadril_y(v, nome: String, t: float) -> float:
	v.ap.play(nome, 0.0, 1.0)
	v.ap.seek(t, true)
	v.ap.advance(0.0)
	var sk: Skeleton3D = v.esqueleto
	var i := sk.find_bone("hips")
	return sk.get_bone_global_pose(i).origin.y


static func rodar(sim) -> Array:
	var problemas: Array = []
	for c in CLS:
		var falha := func(s: String): problemas.append("KayKit %s: %s" % [c, s])
		var v := HV.new()
		sim.add_child(v)   # o AnimationPlayer só aplica pose dentro da árvore
		if not v.configurar(c):
			falha.call("modelo não carregou")
			v.free()
			continue
		var die := "die" if c in PROPRIOS else "kaykit/die"
		var hurt := "hurt" if c in PROPRIOS else "kaykit/hurt"
		for n in [die, hurt]:
			if not v.ap.has_animation(n):
				falha.call("sem o clipe %s" % n)
		if not v.ap.has_animation(die) or v.esqueleto == null:
			v.free()
			continue
		var pe := v.esqueleto.get_bone_global_rest(v.esqueleto.find_bone("hips")).origin.y
		var fim := v.ap.get_animation(die).length
		var caido := _quadril_y(v, die, fim)
		var em_pe := _quadril_y(v, hurt, 0.0)
		print("   kaykit %s: quadril de pé %.2f, no fim da morte %.2f, início do tranco %.2f" % [c, pe, caido, em_pe])
		if caido > pe * 0.65:
			falha.call("a morte não deitou o boneco (quadril %.2f de %.2f)" % [caido, pe])
		if absf(em_pe - pe) > pe * 0.2:
			falha.call("o tranco de dano começa longe da pose de pé (%.2f de %.2f)" % [em_pe, pe])
		if v._nome_clipe("die") != die:
			falha.call("caído não aponta para %s" % die)
		v.free()
	HV.limpar_cache()
	return problemas
