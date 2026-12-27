extends RefCounted
# OPÇÕES DE GRÁFICOS: o que cada nível liga, e onde o jogo pergunta. Os níveis prontos (Baixa, Média, Alta)
# e os números moram em data/configuracoes.json, bloco "graficos". Quem muda uma opção sozinha passa para "manual".
#
# Só muda desenho: nenhuma opção tira aviso de skill, mira ou qualquer coisa que se precise ver para lutar.
# Consultado por: ui_pause.gd (tela), ambiente_arena.gd (sombra, brilho e poeira), jogo_base.gd (partículas do
# mapa), vfx_camadas_3d.gd e fx.gd (efeitos da luta), heroi_visual_3d.gd (roupa).

const ARQ := "res://data/configuracoes.json"

static var _dados := {}
static var _em_uso := {}
static var mudancas := 0   # sobe a cada troca: a arena compara e reaplica


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		_dados = d["graficos"] if d is Dictionary else {}
	return _dados


static func nivel(settings: Dictionary) -> Dictionary:
	return dados()["niveis"].get(str(settings.get("qualidade", "")), {})


static func e_opcao(id: String) -> bool:
	return dados()["niveis"]["media"].has(id)


## Valor que está valendo: o do nível pronto ou, no manual, o escolhido pelo jogador.
static func valor(settings: Dictionary, id: String) -> Variant:
	var pronto := nivel(settings)
	return pronto[id] if pronto.has(id) else settings.get(id, dados()["niveis"]["media"][id])


## Mudar uma opção sozinha parte do que estava na tela, e o nível vira manual.
static func mudar(settings: Dictionary, id: String, novo: Variant) -> void:
	virar_manual(settings)
	settings[id] = novo


static func virar_manual(settings: Dictionary) -> void:
	for outro in dados()["niveis"]["media"]:
		settings[outro] = valor(settings, outro)
	settings["qualidade"] = "manual"


## Põe as opções em uso. Verdadeiro = alguma mudou.
static func usar(settings: Dictionary) -> bool:
	var novo := {}
	for id in dados()["niveis"]["media"]:
		novo[id] = valor(settings, id)
	if novo == _em_uso:
		return false
	_em_uso = novo
	mudancas += 1
	return true


static func em_uso(id: String) -> Variant:
	return _em_uso.get(id, dados()["niveis"]["media"][id])


## Quanto dos efeitos da luta aparece (1 = tudo). o_que: "camadas", "particulas" ou "luzes".
static func efeitos(o_que: String) -> float:
	return float(dados()["efeitos_luta"][em_uso("efeitos_luta")][o_que])
