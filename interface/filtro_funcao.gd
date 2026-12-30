extends RefCounted
# FILTRO POR FUNÇÃO da seleção de herói: um botão com símbolo por função (Lutador, Tanque...).
# A mesma peça serve a tela contra bots (interface/ui_select.gd) e a da sala (interface/tela_selecao.gd).
# O nome da função aparece à direita da fileira: a do mouse, ou a que está ligada.
# Trocar símbolo: data/simbolos.json -> papeis (SVG branco em assets/ui/classes, tingido aqui). Função "" = todas.

const ARQ := "res://data/simbolos.json"
const CIANO := Color(0.3, 0.89, 1.0)
const OURO := Color(0.94, 0.7, 0.29)
const CLARO := Color(0.98, 0.93, 0.8)
const SUAVE := Color(0.72, 0.82, 0.95)

static var _tex: Dictionary = {}


static func simbolo(funcao: String) -> Texture2D:
	if _tex.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		var papeis: Dictionary = d.get("papeis", {}) if d is Dictionary else {}
		for p in papeis:
			_tex[p] = load(str(papeis[p]))
	return _tex.get("todos" if funcao == "" else funcao)


## Classes do herói: "papeis" quando tem mais de uma (Mori é Suporte e Tanque),
## senão o "papel" único de sempre. Save, rede e balanceamento não leem isto.
static func papeis_de(bd: Dictionary) -> Array:
	var lista = bd.get("papeis", [])
	if lista is Array and not lista.is_empty():
		return lista.map(func(p): return str(p))
	var papel := str(bd.get("papel", ""))
	return [papel] if papel != "" else []


static func tem_papel(bd: Dictionary, filtro: String) -> bool:
	return filtro == "" or filtro in papeis_de(bd)


## Rótulo das classes para a tela: "SUPORTE / TANQUE". trad = mapa papel -> texto
## do idioma (data/textos_selecao.json, funcoes); sem trad, caixa alta direto.
static func rotulo(bd: Dictionary, trad: Dictionary = {}) -> String:
	var partes: Array = []
	for p in papeis_de(bd):
		partes.append(str(trad.get(p, str(p).to_upper())))
	return " / ".join(partes)


## Funções dos heróis da lista, sem repetir, na ordem em que aparecem.
static func funcoes(bal: Dictionary, herois: Array) -> Array:
	var out: Array = []
	for cls in herois:
		for papel in papeis_de(bal.get(cls, {})):
			if not papel in out:
				out.append(papel)
	return out


## tela = quem desenha (o jogo ou a tela da sala); r = botão em pixels de quem desenha.
static func desenhar_botao(tela, funcao: String, r: Rect2, ligado: bool, em_cima: bool, traco: float) -> void:
	tela.draw_rect(r, Color(OURO,0.16) if ligado else Color(0.08,0.15,0.23,0.78) if em_cima else Color(0.02,0.06,0.11,0.6))
	tela.draw_line(Vector2(r.position.x,r.end.y),r.end, OURO if ligado or em_cima else Color(OURO,0.26),traco)
	var tex := simbolo(funcao)
	if tex == null:
		return
	var lado := r.size.y * 0.68
	tela.draw_texture_rect(tex, Rect2(r.get_center() - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false,
		CLARO if ligado or em_cima else SUAVE)
