extends RefCounted
# Brom Colosso, aura da ult e fluidez do Daiken, 18/12/2026.
static func rodar(_sim) -> Array:
	var falhas: Array = []
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/aura_corpo_ult.json"))
	if not d is Dictionary:
		return ["aura_corpo_ult.json invalido"]
	for chave in ["brom_colosso", "daiken_amplificado"]:
		var c: Dictionary = d.get(chave, {})
		if absf(float(c.get("espessura", 0.0)) - 0.03) > 0.0001:
			falhas.append(chave + " espessura fora de 0,03")
		if absf(float(c.get("espessura_contraste", 0.0)) - 0.05) > 0.0001:
			falhas.append(chave + " contraste fora de 0,05")
		if absf(float(c.get("intensidade", 0.0)) - 6.0) > 0.0001:
			falhas.append(chave + " intensidade fora de 6,0")
	for caminho in ["res://assets/brom/3d/brom_colosso.glb.b64.txt", "res://assets/aura/silhueta_brom_colosso.glb.b64.txt", "res://assets/aura/silhueta_daiken.glb.b64.txt", "res://assets/aura/marca_chao_brom.png.b64.txt", "res://assets/aura/marca_chao_daiken.png.b64.txt", "res://assets/aura/onda_cone_frente_daiken.png.b64.txt"]:
		if not FileAccess.file_exists(caminho):
			falhas.append("faltando " + caminho)
		elif Marshalls.base64_to_raw(FileAccess.get_file_as_string(caminho).strip_edges()).is_empty():
			falhas.append("base64 vazio " + caminho)
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var s: Dictionary = bal.get("daiken", {}).get("skills", {}).get("s", {})
	if absf(float(s.get("duracao", 0.0)) - 0.4) > 0.0001:
		falhas.append("mortal do Daiken fora de 0,40 s")
	if absf(float(s.get("duracao", 0.0)) * float(s.get("velocidade", 0.0)) - 172.8) > 0.1:
		falhas.append("mortal mudou a distancia do dash")
	var daiken: Dictionary = d.get("daiken_amplificado", {})
	var ponta: Array = daiken.get("cor_ponta", [])
	if ponta.size() < 3 or float(ponta[2]) < 0.9 or float(ponta[0]) > 0.6:
		falhas.append("aura externa do Daiken nao esta azul")
	for chave2 in ["brom_colosso", "daiken_amplificado"]:
		var c2: Dictionary = d.get(chave2, {})
		for k in c2.keys():
			if str(k).begins_with("chamas_"):
				falhas.append(chave2 + " ainda tem cilindro de chamas")
	var aura_gd := FileAccess.get_file_as_string("res://arena3d/aura_corpo_ult.gd")
	if aura_gd.contains("ChamasSubindo") or aura_gd.contains("chamas_altura"):
		falhas.append("aura ainda monta cilindro subindo pelo corpo")
	var brom_r: Dictionary = bal.get("brom", {}).get("skills", {}).get("r", {})
	if absf(float(brom_r.get("duracao", 0.0)) - 8.0) > 0.0001:
		falhas.append("Colosso fora da duracao de 8,0 s")
	var visual := FileAccess.get_file_as_string("res://arena3d/heroi_visual_3d.gd")
	if not visual.contains('cls = ""') or not visual.contains('cfg.get("modelo"'):
		falhas.append("Colosso nao forca retorno ao Brom normal")
	return falhas
