# Configuração do launcher.
# Lê res://config/launcher.json (vai dentro do .exe) e, se existir, mistura com um
# launcher.json ao lado do "Arena Launcher.exe" (só as chaves que ele tiver).
# Onde mudar: config/launcher.json. Este arquivo só lê e entrega os valores.
extends RefCounted

const ARQUIVO_PADRAO := "res://config/launcher.json"
const ARQUIVO_BUILD := "res://config/build.json"


static func carregar() -> Dictionary:
	var cfg := ler_json(ARQUIVO_PADRAO)
	var extra := pasta_do_executavel().path_join("launcher.json")
	if FileAccess.file_exists(extra):
		cfg = misturar(cfg, ler_json(extra))
	return cfg


## Versão do próprio launcher. O workflow escreve config/build.json antes de exportar;
## rodando pelo editor não existe e vale "dev" (sem auto-atualização).
static func versao_launcher() -> String:
	var b := ler_json(ARQUIVO_BUILD)
	return str(b.get("launcher", "dev"))


static func ler_json(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var dados = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	return dados if dados is Dictionary else {}


## Junta dois dicionários: o de cima (b) ganha; dicionários dentro são juntados também.
static func misturar(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate(true)
	for k in b:
		if r.get(k) is Dictionary and b[k] is Dictionary:
			r[k] = misturar(r[k], b[k])
		else:
			r[k] = b[k]
	return r


## Pasta onde está o launcher. No editor usa uma pasta de teste em user://.
static func pasta_do_executavel() -> String:
	if OS.has_feature("editor") or not OS.has_feature("template"):
		return OS.get_user_data_dir().path_join("jogo_teste")
	return OS.get_executable_path().get_base_dir()


## Lê um valor por caminho com pontos: valor(cfg, "jogo.executavel", "x.exe")
static func valor(cfg: Dictionary, caminho: String, padrao = null):
	var atual = cfg
	for parte in caminho.split("."):
		if atual is Dictionary and atual.has(parte):
			atual = atual[parte]
		else:
			return padrao
	return atual


static func cor(cfg: Dictionary, nome: String, padrao := Color.WHITE) -> Color:
	var hex = valor(cfg, "visual.cores." + nome, "")
	if hex is String and Color.html_is_valid(hex):
		return Color.html(hex)
	return padrao


static func texto(cfg: Dictionary, chave: String, padrao := "") -> String:
	return str(valor(cfg, "textos." + chave, padrao))
