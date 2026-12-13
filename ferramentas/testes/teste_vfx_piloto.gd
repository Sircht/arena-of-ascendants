extends RefCounted
# Piloto VFX Unreal licenciado: fila, atraso e assets incorporados.


static func rodar(sim) -> Array:
	var problemas: Array = []
	var fila_antes: Array = sim.fx.vfx3d_fila.duplicate()
	sim.fx.vfx3d_fila.clear()
	sim.fx.vfx3d("slash_valeron", 100.0, 120.0, 0.5, 78.0, Color.ORANGE, 0.04, true)
	sim.fx.vfx3d("shockwave_brom", 200.0, 220.0, 0.0, 135.0, Color.ORANGE, 0.35, true)
	sim.fx.vfx3d("explosao", 300.0, 320.0, 0.0, 120.0, Color.PURPLE, 0.5, true)
	for tipo in ["martelada_brom", "rugido_brom", "colosso_brom", "avalanche_brom"]:
		sim.fx.vfx3d(tipo, 240.0, 260.0, 0.25, 150.0, Color.ORANGE, 0.45, true)
	if sim.fx.vfx3d_fila.size() != 7:
		problemas.append("VFX piloto: fila devia ter 7 pedidos")
	sim.fx.update(0.1)
	if float(sim.fx.vfx3d_fila[0]["atraso"]) > 0.0:
		problemas.append("VFX piloto: atraso do slash não andou")
	for nome in ["valeron_slash", "valeron_trilha", "brom_shockwave", "brom_rachadura", "explosao_flipbook", "brilho_mascara"]:
		var caminho := "res://assets/vfx/unreal_licenciado/%s.png" % nome
		if not ResourceLoader.exists(caminho):
			problemas.append("VFX piloto: falta " + caminho)
			continue
		var tex: Texture2D = load(caminho)
		if tex == null or tex.get_width() > 1024 or tex.get_height() > 1024:
			problemas.append("VFX piloto: textura fora do limite 1024 em " + nome)
	# atlas Codex: 30 skills mapeadas, texturas existem e cabem em 1024
	if sim.fx.ATLAS.size() != 30:
		problemas.append("Atlas Codex: mapa devia ter 30 skills")
	for chave in sim.fx.ATLAS:
		var caminho_atlas := "res://assets/vfx/atlas_codex/%s.png" % sim.fx.ATLAS[chave][0]
		if not ResourceLoader.exists(caminho_atlas):
			problemas.append("Atlas Codex: falta " + caminho_atlas)
	for nome_flip in ["flipbook_energia", "flipbook_onda", "flipbook_explosao", "flipbook_fumaca", "flipbook_cupula"]:
		if not ResourceLoader.exists("res://assets/vfx/niagara_p0/%s.png" % nome_flip):
			problemas.append("Niagara P0: falta " + nome_flip)
	if not ResourceLoader.exists("res://assets/ui/hud/engrenagem_flow.png"):
		problemas.append("HUD Flow: falta engrenagem_flow.png")
	if not ResourceLoader.exists("res://shaders/vfx_mascara_idade.gdshader"):
		problemas.append("VFX piloto: falta shader de máscara e idade")
	sim.fx.vfx3d_fila = fila_antes
	return problemas
