extends RefCounted
# Mira de combate simples: ponto central, 4 arcos curtos nos cantos e
# estados por cor, tudo modular em data/cursor.json.

static func rodar(_sim) -> Array:
	var problemas: Array = []
	if not FileAccess.file_exists("res://data/cursor.json"):
		return ["Cursor mira: falta data/cursor.json"]
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cursor.json"))
	if float(cfg.get("tamanho_px", 0.0)) < 20.0 or float(cfg.get("tamanho_px", 0.0)) > 40.0:
		problemas.append("Cursor mira: tamanho_px fora de 20 a 40")
	if float(cfg.get("espessura_px", 0.0)) <= 0.0 or float(cfg.get("ponto_raio_px", 0.0)) <= 0.0:
		problemas.append("Cursor mira: espessura e ponto precisam ser maiores que zero")
	if float(cfg.get("arco_graus", 0.0)) < 20.0 or float(cfg.get("arco_graus", 0.0)) >= 90.0:
		problemas.append("Cursor mira: arco precisa ser curto e não fechar o círculo")
	var neutra := Color.html(str(cfg.get("cor_neutra", "")))
	if neutra.r < 0.9 or neutra.g < 0.9 or neutra.b < 0.9:
		problemas.append("Cursor mira: estado neutro precisa ser branco")
	var inimigo := Color.html(str(cfg.get("cor_inimigo", "")))
	var aliado := Color.html(str(cfg.get("cor_aliado", "")))
	var fora := Color.html(str(cfg.get("cor_fora_alcance", "")))
	if inimigo.r <= inimigo.g or inimigo.r <= inimigo.b:
		problemas.append("Cursor mira: inimigo precisa ler carmesim")
	if aliado.g <= aliado.r or aliado.g <= aliado.b:
		problemas.append("Cursor mira: aliado precisa ler verde")
	if absf(fora.r - fora.g) > 0.12 or absf(fora.g - fora.b) > 0.12:
		problemas.append("Cursor mira: fora de alcance precisa ler cinza")
	return problemas
