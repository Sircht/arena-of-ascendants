extends RefCounted
## Teste isolado Atlas: timing/peso/mapeamento em dados, sem tocar zona aprovada.
static func rodar(_sim) -> Array:
	var erros: Array = []
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas_animacao.json"))
	if not (d is Dictionary): return ["atlas_animacao.json invalido"]
	if d.get("direcoes_graus", []).size() != 8: erros.append("Atlas precisa de 8 direcoes")
	if int(d.get("print_graus", 0)) != 60: erros.append("print Atlas deveria ser 60 graus")
	for chave in ["idle", "virada", "ataque"]:
		if not d.has(chave): erros.append("Atlas sem " + chave)
	if float(d.get("ataque", {}).get("antecipacao_segundos", 0)) <= float(d.get("virada", {}).get("segundos", 0)) * 0.5:
		erros.append("ataque Atlas sem peso de antecipacao")
	return erros
