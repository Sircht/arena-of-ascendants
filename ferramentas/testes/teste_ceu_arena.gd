extends RefCounted
# Ceu abaixo da arena: arte modular existe, numeros em data/ceu_arena.json
# e o plano fica abaixo do chao jogavel, sem tocar em gameplay.

static func rodar(_sim) -> Array:
	var problems := []
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/ceu_arena.json"))
	if not d is Dictionary:
		return ["ceu_arena.json nao leu"]
	var arquivo := str(d.get("arquivo", ""))
	if not ResourceLoader.exists(arquivo):
		problems.append("arte do ceu nao existe: " + arquivo)
	if float(d.get("altura_m", 0.0)) >= -1.0:
		problems.append("ceu tem que ficar abaixo do chao jogavel")
	if float(d.get("tamanho_m", 0.0)) < 300.0:
		problems.append("plano do ceu pequeno demais para cobrir o horizonte")
	if not ResourceLoader.exists("res://shaders/ceu_abaixo.gdshader"):
		problems.append("shader do ceu nao existe")
	if problems.is_empty():
		print("ceu: arte modular, plano abaixo e shader conferidos")
	return problems
