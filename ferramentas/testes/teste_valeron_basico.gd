extends SceneTree
# Regressao: basico do Valeron anda enquanto bate, sem empurrao e sem mini dash, combo e dano intactos.
func _init() -> void:
	var falhas: Array = []
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var b = bal.get("war", {}).get("skills", {}).get("b", {}) if bal is Dictionary else {}
	if float(b.get("empurrao", -1.0)) != 0.0 or float(b.get("empurrao_final", -1.0)) != 0.0:
		falhas.append("basico do Valeron voltou a empurrar")
	if float(b.get("dano", 0.0)) != 70.0 or float(b.get("dano_final", 0.0)) != 110.0:
		falhas.append("dano do combo do Valeron mudou")
	if float(b.get("velocidade_atirando", 0.0)) < 0.3:
		falhas.append("Valeron voltou a travar no lugar ao bater")
	var fonte := FileAccess.get_file_as_string("res://herois/skills_war.gd")
	for trecho in ['"kb": 0.0', "m.lmv = S.get(\"velocidade_atirando\"", "atk5"]:
		if not trecho in fonte:
			falhas.append("skills_war sem " + trecho)
	if falhas.is_empty():
		print("TESTE VALERON BASICO OK")
	else:
		for f in falhas:
			push_error(f)
	quit(0 if falhas.is_empty() else 1)
