extends RefCounted
# Trava: skill e basico sem decal de confirmacao, so checagem de range.
# Roda na suite inteira. Falha se o decal voltar escondido em merge.

static func rodar(_sim) -> Array:
	var problemas: Array = []
	var main_txt := FileAccess.get_file_as_string("res://main.gd")
	if not main_txt.contains("decal_confirmacao_ligado"):
		problemas.append("Decal range: main.gd sem a trava decal_confirmacao_ligado em draw_area")
	if not main_txt.contains("sem decal de confirmacao"):
		problemas.append("Decal range: main.gd sem o retorno de skill propria sem decal de confirmacao")
	if not main_txt.contains("básico efetivado sem decal"):
		problemas.append("Decal range: regra de 16/12 do basico sem decal sumiu de draw_area")
	if not main_txt.contains("segurar o básico mostra o range"):
		problemas.append("Decal range: checagem de range segurando o basico sumiu de draw_aim")
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/indicadores_range.json"))
	if typeof(cfg) != TYPE_DICTIONARY:
		problemas.append("Decal range: data/indicadores_range.json invalido")
	else:
		if bool(cfg.get("decal_confirmacao_ligado", true)):
			problemas.append("Decal range: decal_confirmacao_ligado precisa nascer false")
		if bool(cfg.get("decal_confirmacao_basico_ligado", true)):
			problemas.append("Decal range: decal_confirmacao_basico_ligado precisa nascer false")
		if bool(cfg.get("decal_confirmacao_skill_ligado", true)):
			problemas.append("Decal range: decal_confirmacao_skill_ligado precisa nascer false")
		if not bool(cfg.get("checagem_range_ligada", false)):
			problemas.append("Decal range: checagem_range_ligada precisa nascer true")
		if not bool(cfg.get("aviso_perigo_inimigo_ligado", false)):
			problemas.append("Decal range: aviso de perigo inimigo precisa continuar ligado")
		if not bool(cfg.get("zona_persistente_ligada", false)):
			problemas.append("Decal range: zona persistente precisa continuar ligada")
	if problemas.is_empty():
		print("   decal range: sem decal de confirmacao, so checagem de range, 0 problema(s)")
	return problemas
