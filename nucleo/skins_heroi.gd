extends RefCounted
## Skins por herói, um arquivo de dados para cada um. Onde mudar: data/skins_<heroi>.json
## (nome, modelo, asas, halo, splash). Herói novo com skin: some uma linha em ARQUIVOS.
## O Atlas continua com o arquivo dele, nucleo/skins_atlas.gd: aqui só se repassa.

const ARQUIVOS := {"war": "res://data/skins_valeron.json"}
const Atlas := preload("res://nucleo/skins_atlas.gd")

static var _cfg: Dictionary = {}      # herói -> conteúdo do JSON


static func dados(cls: String, id: String) -> Dictionary:
	if cls == "atlas":
		return Atlas.skin(id)
	if not ARQUIVOS.has(cls) or id == "":
		return {}
	if not _cfg.has(cls):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVOS[cls]))
		_cfg[cls] = d if d is Dictionary else {}
	return (_cfg[cls].get("skins", {}) as Dictionary).get(id, {})


## Onde o item equipado fica em prof["equip"]. Cada herói tem a sua vaga: equipar uma skin do
## Valeron não tira a do Atlas. O Atlas usa a vaga antiga, para não mexer em conta salva.
static func vaga(cls: String) -> String:
	return "skin" if cls in ["atlas", ""] else "skin_" + cls


## Skin equipada para este herói ("alpha", "beta" ou vazio).
static func equipada(cls: String, prof: Dictionary) -> String:
	if cls == "atlas":
		return Atlas.equipada(prof)
	if not ARQUIVOS.has(cls):
		return ""
	var item := str((prof.get("equip", {}) as Dictionary).get(vaga(cls), ""))
	dados(cls, "alpha")
	for id in (_cfg[cls].get("skins", {}) as Dictionary):
		if item != "" and str(_cfg[cls]["skins"][id].get("item", "")) == item:
			return id
	return ""


## Skin de um lutador na partida. Cada PC só conhece o próprio inventário, então fora do Atlas
## a skin vale para o herói do jogador deste PC; os outros aparecem com o visual normal.
static func na_luta(g, m) -> String:
	if m == null or bool(m.bot) or not (g.prof is Dictionary):
		return ""
	if str(m.cls) != "atlas" and (g.P.is_empty() or m != g.P[0]):
		return ""
	return equipada(str(m.cls), g.prof)
