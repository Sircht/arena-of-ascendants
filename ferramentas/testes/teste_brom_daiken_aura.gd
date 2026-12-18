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
	return falhas
