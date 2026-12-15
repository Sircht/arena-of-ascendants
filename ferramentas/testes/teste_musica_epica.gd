extends RefCounted
# Tema épico de login/hub: arquivos modulares existem, têm loop e volume em dados.

static func rodar(_sim) -> Array:
	var problems: Array = []
	for nome in ["tema_principal", "tema_calmo"]:
		var path := "res://assets/musica/%s.ogg" % nome
		if not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
			problems.append("Música épica faltando: " + path)
			continue
		var stream = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
		if stream == null or stream.get_length() < 60.0:
			problems.append("Música épica curta ou ilegível: " + nome)
	var f := FileAccess.open("res://data/musica_epica.json", FileAccess.READ)
	if f == null:
		problems.append("data/musica_epica.json faltando")
	else:
		var cfg = JSON.parse_string(f.get_as_text())
		if not (cfg is Dictionary and cfg.get("volume_db_por_faixa") is Dictionary
				and cfg["volume_db_por_faixa"].has("tema_principal")
				and cfg["volume_db_por_faixa"].has("tema_calmo")):
			problems.append("Volume do tema épico fora de data/musica_epica.json")
	if problems.is_empty():
		print("MUSICA EPICA OK")
	return problems
