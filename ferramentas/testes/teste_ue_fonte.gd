extends RefCounted
# Lote ue_fonte (assets/vfx/ue_fonte/): as 28 texturas têm de entrar em algum efeito do jogo.
# Dispara as 30 skills do atlas e os efeitos genéricos em arena3d/vfx_piloto_3d.gd e confere
# a contagem `uso_ue`. Devolve a lista de problemas.

const VFX := preload("res://arena3d/vfx_piloto_3d.gd")
const FX := preload("res://mundo/fx.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var v = VFX.new()
	sim.add_child(v)
	for k in FX.ATLAS:
		v.atlas(str(FX.ATLAS[k][0]), Vector3.ZERO, 0.0, 6.0, 1.0)
	v.slash_valeron(Vector3.ZERO, 0.0, true)
	v.shockwave_brom(Vector3.ZERO, 3.0)
	v.rugido_brom(Vector3.ZERO, 3.0)
	v.avalanche_brom(Vector3.ZERO, 0.0)
	v.explosao(Vector3.ZERO, Color.ORANGE, 2.5)
	var faltam: Array = []
	for arq in DirAccess.get_files_at("res://assets/vfx/ue_fonte/"):
		if arq.ends_with(".png") and not v.uso_ue.has(arq.get_basename()):
			faltam.append(arq.get_basename())
	print("   ue_fonte: %d texturas usadas pelos efeitos" % v.uso_ue.size())
	if not faltam.is_empty():
		problemas.append("ue_fonte: texturas sem efeito no jogo: %s" % str(faltam))
	if v.uso_ue.size() < 28:
		problemas.append("ue_fonte: só %d de 28 texturas entraram" % v.uso_ue.size())
	v.free()
	return problemas
