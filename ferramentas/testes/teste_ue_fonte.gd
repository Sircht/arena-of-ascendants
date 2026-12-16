extends RefCounted
# Lote ue_fonte (assets/vfx/ue_fonte/): 22 texturas ativas têm de entrar em algum
# efeito do jogo. Dispara as 30 skills do atlas e os efeitos genéricos em
# arena3d/vfx_piloto_3d.gd e confere a contagem `uso_ue`.
# Limpeza de VFX de 16/12/2026: as 6 abaixo eram camada extra duplicando a forma
# principal (fita do slash, onda do Brom, anel do Rugido, rastro da Avalanche e
# flipbook da explosão) e foram aposentadas de propósito, um efeito só por golpe.
# Os arquivos ficam no lote para reuso futuro, mas o teste trava nos dois sentidos:
# ativa sem efeito falha, e aposentada voltando a entrar também falha.
# Devolve a lista de problemas.

const VFX := preload("res://arena3d/vfx_piloto_3d.gd")
const FX := preload("res://mundo/fx.gd")
const APOSENTADAS := ["FB_VFX_Corte_Arco", "FB_VFX_Fumaca_Puff",
	"FB_VFX_Impacto_Estouro", "FB_VFX_Onda_Choque_Chao",
	"T_VFX_Faixa_Rastro", "T_VFX_Mascara_Anel"]
const ATIVAS_ESPERADAS := 22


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
		if arq.ends_with(".png") and not arq.get_basename() in APOSENTADAS \
				and not v.uso_ue.has(arq.get_basename()):
			faltam.append(arq.get_basename())
	var voltaram: Array = []
	for nome in APOSENTADAS:
		if v.uso_ue.has(nome):
			voltaram.append(nome)
	print("   ue_fonte: %d texturas usadas pelos efeitos" % v.uso_ue.size())
	if not faltam.is_empty():
		problemas.append("ue_fonte: texturas ativas sem efeito no jogo: %s" % str(faltam))
	if not voltaram.is_empty():
		problemas.append("ue_fonte: texturas aposentadas duplicando forma voltaram: %s" % str(voltaram))
	if v.uso_ue.size() < ATIVAS_ESPERADAS:
		problemas.append("ue_fonte: só %d de %d texturas ativas entraram" % [v.uso_ue.size(), ATIVAS_ESPERADAS])
	v.free()
	return problemas
