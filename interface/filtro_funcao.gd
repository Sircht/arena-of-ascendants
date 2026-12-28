extends RefCounted
# FILTRO POR FUNÇÃO da seleção de herói: um botão com símbolo por função (Lutador, Tanque...).
# A mesma peça serve a tela contra bots (interface/ui_select.gd) e a da sala (interface/tela_selecao.gd).
# O nome da função aparece à direita da fileira: a do mouse, ou a que está ligada.
# Trocar símbolo: data/simbolos.json -> papeis (SVG branco, tingido aqui). Função "" = todas.

const ARQ := "res://data/simbolos.json"
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")

static var _tex: Dictionary = {}


static func simbolo(funcao: String) -> Texture2D:
	if _tex.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		var papeis: Dictionary = d.get("papeis", {}) if d is Dictionary else {}
		for p in papeis:
			_tex[p] = load(str(papeis[p]))
	return _tex.get("todos" if funcao == "" else funcao)


## Funções dos heróis da lista, sem repetir, na ordem em que aparecem.
static func funcoes(bal: Dictionary, herois: Array) -> Array:
	var out: Array = []
	for cls in herois:
		var papel := str(bal.get(cls, {}).get("papel", ""))
		if papel != "" and not papel in out:
			out.append(papel)
	return out


## tela = quem desenha (o jogo ou a tela da sala); r = botão em pixels de quem desenha.
static func desenhar_botao(tela, funcao: String, r: Rect2, ligado: bool, em_cima: bool, traco: float) -> void:
	if ligado:
		C.placa(tela, r, E.OURO.lightened(0.10), E.OURO_FUNDO, E.OURO_CLARO, r.size.y * 0.18, traco)
	else:
		C.placa(tela, r, E.CAMPO_HOVER if em_cima else E.CAMPO, E.CAMPO_HOVER if em_cima else E.CAMPO, E.OURO_CLARO if em_cima else E.LINHA, r.size.y * 0.18, traco)
	var tex := simbolo(funcao)
	if tex == null:
		return
	var lado := r.size.y * 0.68
	tela.draw_texture_rect(tex, Rect2(r.get_center() - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false,
		E.TINTA if ligado else (E.OURO_CLARO if em_cima else E.TEXTO))
