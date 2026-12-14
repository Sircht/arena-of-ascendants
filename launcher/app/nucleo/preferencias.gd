# Escolhas do jogador no launcher (pasta, edição, o que fazer ao abrir o jogo...).
# Ficam em %APPDATA%/ArenaLauncher/preferencias.cfg (user:// do Godot).
extends RefCounted

const ARQUIVO := "user://preferencias.cfg"

## Valores padrão de cada preferência. Para criar uma nova, ponha aqui.
const PADRAO := {
	"pasta_instalacao": "",        # vazio = pasta do launcher
	"edicao": "",                  # vazio = a que estiver instalada
	"ao_jogar": "minimizar",       # manter | minimizar | fechar
	"atualizar_sozinho": true,     # baixa a build nova assim que o launcher abre
}

var _cfg := ConfigFile.new()


func _init() -> void:
	_cfg.load(ARQUIVO)


func ler(chave: String):
	return _cfg.get_value("launcher", chave, PADRAO.get(chave))


func gravar(chave: String, valor) -> void:
	_cfg.set_value("launcher", chave, valor)
	_cfg.save(ARQUIVO)
