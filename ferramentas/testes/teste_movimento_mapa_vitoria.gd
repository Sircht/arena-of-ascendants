extends RefCounted
## Regressao: oito direcoes, taxas por heroi, mapa 104, camera 60, fanfarra vitoria.
static func rodar(_sim) -> Array:
	var erros: Array = []
	var mov = load("res://nucleo/movimento.gd")
	for i in 8:
		var v: Vector2 = mov.oito_direcoes(Vector2.from_angle(i * PI / 4.0 + 0.2))
		if absf(v.length() - 1.0) > 0.01: erros.append("oito direcoes normaliza")
	if mov.valor("daiken", "aceleracao_s") >= mov.valor("atlas", "aceleracao_s"): erros.append("Daiken deveria ser mais fluida que Atlas")
	if mov.valor("atlas", "dash_impacto") <= mov.valor("daiken", "dash_impacto"): erros.append("Atlas deveria ter impacto de golem")
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if float(bal.get("mapa_lado_m", bal.get("geral", {}).get("mapa_lado_m", 0))) != 104.0: erros.append("mapa deveria ser 104 metros")
	var cam = JSON.parse_string(FileAccess.get_file_as_string("res://data/camera.json"))
	if not str(cam).contains("60"): erros.append("camera 60 nao encontrada")
	if not FileAccess.file_exists("res://assets/musica/vitoria.wav"): erros.append("fanfarra vitoria.wav ausente")
	return erros
