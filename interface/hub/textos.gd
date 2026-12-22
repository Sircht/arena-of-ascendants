extends RefCounted
# TEXTOS DO HUB: tudo que o hub escreve vem de data/hub_textos.json, em português.
# O inglês sai de data/idioma_en.json na hora de desenhar (interface/idioma.gd).
# Uso: TX.t("jogar.botao") ou TX.t("missoes.novas_em", [9, 24]).

const ARQ := "res://data/hub_textos.json"
static var _dados := {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		_dados = d if d is Dictionary else {}
	return _dados


static func t(chave: String, valores: Array = []) -> String:
	var no: Variant = dados()
	for parte in chave.split("."):
		if not (no is Dictionary) or not no.has(parte):
			return chave   # chave errada aparece na tela (e o teste do hub acusa)
		no = no[parte]
	return str(no) % valores if not valores.is_empty() else str(no)


static func lista(chave: String) -> Dictionary:
	var no: Variant = dados()
	for parte in chave.split("."):
		no = no.get(parte, {}) if no is Dictionary else {}
	return no if no is Dictionary else {}
