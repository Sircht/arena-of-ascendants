# Textos do launcher em português e inglês. Todos ficam em config/textos.json:
#   { "pt": { "chave": "texto" }, "en": { "chave": "text" } }
# Uso: Textos.t("baixando", [tag])  ->  "Baixando build-70..."  (os %s são trocados na ordem)
# Para traduzir: mude o texto no JSON. Para um idioma novo: copie o bloco "pt" com outra sigla.
extends RefCounted

const ARQUIVO := "res://config/textos.json"
const PADRAO := "pt"

static var idioma := ""
static var _dados := {}


## Idioma inicial: o salvo nas preferências; se não houver, o do Windows (pt ou en).
static func preparar(escolhido := "") -> void:
	_carregar()
	if escolhido != "" and _dados.has(escolhido):
		idioma = escolhido
	else:
		var so := OS.get_locale_language()
		idioma = so if _dados.has(so) else ("en" if _dados.has("en") and so != "pt" else PADRAO)


static func idiomas() -> Array:
	_carregar()
	return _dados.keys().filter(func(k): return not str(k).begins_with("_"))


static func t(chave: String, args: Array = []) -> String:
	_carregar()
	if idioma == "":
		idioma = PADRAO
	var bloco: Dictionary = _dados.get(idioma, {})
	var txt = bloco.get(chave, _dados.get(PADRAO, {}).get(chave, chave))
	return str(txt) % args if args.size() > 0 else str(txt)


## Texto de um idioma específico (ex.: o nome de cada idioma no seletor).
static func t_em(sigla: String, chave: String) -> String:
	_carregar()
	return str(_dados.get(sigla, {}).get(chave, chave))


## Um valor de JSON que pode ser texto simples ou {"pt": "...", "en": "..."} (notícias, menu).
static func escolher(valor) -> String:
	if valor is Dictionary:
		if idioma == "":
			idioma = PADRAO
		return str(valor.get(idioma, valor.get(PADRAO, valor.values()[0] if valor.size() > 0 else "")))
	return str(valor) if valor != null else ""


## Campo de uma notícia no idioma atual: usa "titulo_en" se existir, senão "titulo".
## (o texto em português fica na chave sem sufixo, que launchers antigos também leem)
static func campo(d: Dictionary, nome: String) -> String:
	if idioma == "":
		idioma = PADRAO
	return escolher(d.get(nome + "_" + idioma, d.get(nome, "")))


## Texto de um item do launcher.json: uma chave do textos.json ("menu_inicio"), {"pt","en"} ou texto puro.
static func rotulo(valor) -> String:
	_carregar()
	if valor is String and _dados.get(PADRAO, {}).has(valor):
		return t(valor)
	return escolher(valor)


static func _carregar() -> void:
	if not _dados.is_empty():
		return
	if FileAccess.file_exists(ARQUIVO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
		if d is Dictionary:
			_dados = d
