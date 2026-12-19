extends RefCounted
# Dojo 2 local dev: regra pura, sem cena. So ADM dentro do Dojo ve prototipo.
# Nada daqui entra na selecao oficial, sala personalizada ou Ascensao.
const CAMINHO := "res://data/dojo2.json"
static var _cfg := {}

static func cfg() -> Dictionary:
	if _cfg.is_empty() and FileAccess.file_exists(CAMINHO):
		var lido = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if lido is Dictionary:
			_cfg = lido
	return _cfg

static func pode_acessar(eh_adm: bool, modo: String) -> bool:
	var c := cfg()
	return eh_adm and bool(c.get("exige_adm", true)) and modo == str(c.get("somente_modo", "treino"))

static func prototipos_visiveis(eh_adm: bool, modo: String) -> Array:
	return cfg().get("prototipos", []) if pode_acessar(eh_adm, modo) else []

static func proximo(lista: Array, atual: String) -> String:
	if lista.is_empty():
		return atual
	return str(lista[(lista.find(atual) + 1) % lista.size()])
