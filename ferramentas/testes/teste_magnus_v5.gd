extends RefCounted
# Magnus V5 (PR 426) ligado nos eventos reais: shockwave, martelada grande,
# rugido, colosso e avalanche criam nos V5 no piloto, com limite simultaneo.

const VFX := preload("res://arena3d/vfx_piloto_3d.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var v = VFX.new()
	sim.add_child(v)
	v.shockwave_brom(Vector3.ZERO, 5.625)
	v.martelada_brom(Vector3(2, 0, 0), 0.0, true)
	v.rugido_brom(Vector3.ZERO, 6.667)
	v.colosso_brom(Vector3.ZERO, 6.25)
	v.avalanche_brom(Vector3.ZERO, 0.0)
	if v._magnus_v5.is_empty():
		problemas.append("magnus_v5: nenhum no V5 criado pelos eventos reais")
	if v._magnus_v5.size() > v.MAGNUS_V5_MAX:
		problemas.append("magnus_v5: limite simultaneo estourado: %d" % v._magnus_v5.size())
	for i in 12:
		v.shockwave_brom(Vector3(i, 0, i), 4.0)
	if v._magnus_v5.size() > v.MAGNUS_V5_MAX:
		problemas.append("magnus_v5: impactos simultaneos sem limite: %d" % v._magnus_v5.size())
	v._process(0.1)
	v.trocar_plano()
	if not v._magnus_v5.is_empty():
		problemas.append("magnus_v5: trocar_plano nao limpou os nos V5")
	print("   magnus_v5: eventos reais criam V5 com limite %d" % v.MAGNUS_V5_MAX)
	v.free()
	return problemas
