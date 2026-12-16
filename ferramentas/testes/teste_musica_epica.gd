extends RefCounted
# Música de login/hub: tema do Suno em arquivo modular, com loop, arquivo e
# volume por contexto em data/musica_login.json. Login e hub usam o mesmo
# arquivo, então a troca de tela não reinicia a música.

static func rodar(_sim) -> Array:
	var problems: Array = []
	var f := FileAccess.open("res://data/musica_login.json", FileAccess.READ)
	if f == null:
		problems.append("data/musica_login.json faltando")
		return problems
	var cfg = JSON.parse_string(f.get_as_text())
	if not (cfg is Dictionary and cfg.get("arquivo_por_faixa") is Dictionary
			and cfg.get("volume_db_por_faixa") is Dictionary):
		problems.append("data/musica_login.json sem arquivo/volume por faixa")
		return problems
	for nome in ["tema_principal", "tema_calmo"]:
		if not cfg["arquivo_por_faixa"].has(nome):
			problems.append("Faixa sem arquivo em musica_login.json: " + nome)
		if not cfg["volume_db_por_faixa"].has(nome):
			problems.append("Faixa sem volume em musica_login.json: " + nome)
	var arquivo := str(cfg["arquivo_por_faixa"].get("tema_principal", ""))
	var path := "res://assets/musica/%s.ogg" % arquivo
	if arquivo == "" or not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		problems.append("Música de login faltando: " + path)
	else:
		var stream = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
		if stream == null or stream.get_length() < 60.0:
			problems.append("Música de login curta ou ilegível: " + arquivo)
	if problems.is_empty():
		print("MUSICA LOGIN OK")
	return problems
