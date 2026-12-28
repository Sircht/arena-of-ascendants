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
	# atlas das skills: 30 skills mapeadas, texturas existem e cabem em 1024
	if sim.fx.ATLAS.size() != 30:
		problemas.append("Atlas das skills: mapa devia ter 30 skills")
	for chave in sim.fx.ATLAS:
		var caminho_atlas := "res://assets/vfx/atlas_skills/%s.png" % sim.fx.ATLAS[chave][0]
		if not ResourceLoader.exists(caminho_atlas):
			problemas.append("Atlas das skills: falta " + caminho_atlas)
	# atlas nasce no centro/destino da skill: frente do projetil e meio do dash
	var ativos_antes: Array = sim.fx._atlas_ativos.duplicate()
	sim.fx._atlas_ativos.clear()
	sim.fx.vfx3d_fila.clear()
	var dono_a := RefCounted.new()
	var dono_b := RefCounted.new()
	if not sim.fx.atlas_frente("arc_q", 100.0, 200.0, 0.0, dono_a):
		problemas.append("Atlas das skills: atlas_frente devia disparar")
	elif sim.fx.vfx3d_fila.size() != 1 or absf(float(sim.fx.vfx3d_fila[0]["x"]) - 244.0) > 0.01 or absf(float(sim.fx.vfx3d_fila[0]["y"]) - 200.0) > 0.01:
		problemas.append("Atlas das skills: projetil devia nascer meio lado a frente do heroi")
	# repetir a mesma skill do mesmo dono nao empilha outra copia enquanto vive
	if sim.fx.atlas_frente("arc_q", 100.0, 200.0, 0.0, dono_a) or sim.fx.vfx3d_fila.size() != 1:
		problemas.append("Atlas das skills: repeticao do mesmo dono devia ser deduplicada")
	if not sim.fx.atlas_frente("arc_q", 100.0, 200.0, 0.0, dono_b) or sim.fx.vfx3d_fila.size() != 2:
		problemas.append("Atlas das skills: outro dono devia poder disparar o mesmo atlas")
	if not sim.fx.atlas_entre("mag_s", 0.0, 40.0, 132.0, 40.0, 0.0, dono_a):
		problemas.append("Atlas das skills: atlas_entre devia disparar")
	elif absf(float(sim.fx.vfx3d_fila[-1]["x"]) - 66.0) > 0.01 or absf(float(sim.fx.vfx3d_fila[-1]["y"]) - 40.0) > 0.01:
		problemas.append("Atlas das skills: dash devia nascer no meio origem-destino")
	sim.fx.update(10.0)  # expira os ativos; a mesma skill volta a disparar
	if not sim.fx.atlas_frente("arc_q", 100.0, 200.0, 0.0, dono_a):
		problemas.append("Atlas das skills: depois da vida do atlas devia disparar de novo")
	sim.fx._atlas_ativos = ativos_antes
	# skills de area/alvo nao podem voltar a nascer no heroi
	var fontes_destino := {
		"res://herois/skills_war.gd": ["\"src\": \"r\", \"k\": \"c\", \"x\": t.x, \"y\": t.y", "\"efx\": \"war/r\""],  # receita em camadas nasce no centro da área; âncora conferida em teste_valeron_modelo
		"res://herois/skills_arc.gd": ["atlas_skill(\"arc_e\", t.x, t.y"],
		"res://herois/skills_mag.gd": ["\"mag/e\", m, {\"x\": wx, \"y\": wy", "\"src\": \"r\", \"k\": \"c\", \"x\": t.x, \"y\": t.y", "\"efx\": \"mag/r\""],
		"res://herois/skills_dk.gd": ["atlas_skill(\"dk_e\", t.x, t.y", "atlas_skill(\"dk_e\", m.mark_x, m.mark_y"],
		"res://herois/skills_ves.gd": ["ves_marcado_t", "atlas_skill(\"ves_r\", alvo.x, alvo.y"],  # ves_e virou símbolo sobre a cabeça, sem atlas no chão
		"res://herois/skills_brom.gd": ["atlas_skill(\"brom_q\", m.x + cos(m.f) * S.get(\"deslocamento\""],
	}
	for caminho_fonte in fontes_destino:
		var fonte := FileAccess.get_file_as_string(caminho_fonte)
		for trecho in fontes_destino[caminho_fonte]:
			if not fonte.contains(trecho):
				problemas.append("Atlas das skills: destino perdido em %s (%s)" % [caminho_fonte, trecho])
	for nome_flip in ["flipbook_energia", "flipbook_onda", "flipbook_explosao", "flipbook_fumaca", "flipbook_cupula"]:
		if not ResourceLoader.exists("res://assets/vfx/niagara_p0/%s.png" % nome_flip):
			problemas.append("Niagara P0: falta " + nome_flip)
	if not ResourceLoader.exists("res://assets/ui/hud/engrenagem_flow.png"):
		problemas.append("HUD Flow: falta engrenagem_flow.png")
	if not ResourceLoader.exists("res://shaders/vfx_mascara_idade.gdshader"):
		problemas.append("VFX piloto: falta shader de máscara e idade")
	# quadradão branco de 14/12: flipbook niagara_p0 é fundo preto opaco, alfa 1 em
	# tudo. A máscara do shader tem que ser alfa vezes brilho, nunca o maior dos dois.
	var fonte_shader := FileAccess.get_file_as_string("res://shaders/vfx_mascara_idade.gdshader")
	if fonte_shader.contains("max(tex.a, lum)"):
		problemas.append("VFX piloto: shader voltou ao max(alfa, brilho), quadradão branco")
	# slash de espada (trail de 2 pontos): pedido por heroi, shader e numeros modulares
	sim.fx.vfx3d_fila.clear()
	for nome_heroi in ["aion:0", "aion:1", "valeron:0", "vesper:1", "vesper_giro:0", "brom:0"]:
		sim.fx.vfx3d("slash_espada", 100.0, 120.0, 0.5, 72.0, Color.WHITE, 0.0, false, nome_heroi)
	if sim.fx.vfx3d_fila.size() != 6:
		problemas.append("Slash espada: fila devia ter 6 pedidos")
	if not ResourceLoader.exists("res://shaders/slash_espada.gdshader"):
		problemas.append("Slash espada: falta shader")
	var cfg_slash = JSON.parse_string(FileAccess.get_file_as_string("res://data/slash_espada.json"))
	if cfg_slash == null or not (cfg_slash.get("herois", {}) as Dictionary).has("aion"):
		problemas.append("Slash espada: data/slash_espada.json sem herois")
	# limpeza VFX: basico melee sem atlas/anim/arco duplicando a fita, projetil sem arte parada
	var proibidos := {
		"res://herois/skills_war.gd": ["atlas_skill(\"war_b\"", "slash_branco"],
		"res://herois/skills_brom.gd": ["atlas_skill(\"brom_b\"", "slash_branco"],
		"res://herois/skills_ves.gd": ["atlas_skill(\"ves_b\"", "atlas_skill(\"ves_q\"", "slash_branco"],
		"res://herois/skills_mag.gd": ["rajada_gelo"],
		"res://herois/skills_arc.gd": ["atlas_skill(\"arc_r\""],   # aro de luz: o chão da chuva é de arena3d/chao_vivo_3d.gd
		"res://herois/skills_dk.gd": ["atlas_skill(\"dk_r\"", "atlas_entre(\"dk_s\"", "atlas_entre(\"dk_q\"", "anim(\"correntes\"", "sprite(\"chain\""],
	}
	for caminho in proibidos:
		var fonte := FileAccess.get_file_as_string(caminho)
		for trecho in proibidos[caminho]:
			if fonte.contains(trecho):
				problemas.append("Limpeza VFX: duplicado voltou em " + caminho + ": " + trecho)
	sim.fx.vfx3d_fila = fila_antes
	return problemas
