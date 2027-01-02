extends RefCounted
## Skins por herói, um arquivo de dados para cada um. Onde mudar: data/skins_<heroi>.json
## (nome, modelo, asas, halo, splash). Herói novo com skin: some uma linha em ARQUIVOS.
## O Atlas continua com o arquivo dele, nucleo/skins_atlas.gd: aqui só se repassa.

const ARQUIVOS := {"war": "res://data/skins_valeron.json", "ves": "res://data/skins_vesper.json", "aurelia": "res://data/skins_aurelia.json",
	"solenne": "res://data/skins_solenne.json", "sirius": "res://data/skins_sirius.json",
	"mag": "res://data/skins_boreas.json", "brom": "res://data/skins_brom.json",
	"tekton": "res://data/skins_tekton.json", "mori": "res://data/skins_mori.json",
	"vorana": "res://data/skins_vorana.json"}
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


## O que vale para o herói sem skin (só quem tem pele modular, nucleo/pele_heroi.gd); vazio nos outros.
static func normal(cls: String) -> Dictionary:
	if not ARQUIVOS.has(cls):
		return {}
	dados(cls, "alpha")   # carrega o arquivo
	return _cfg[cls].get("normal", {})


## Ids das skins que existem para este herói, na ordem do arquivo de dados.
static func ids(cls: String) -> Array:
	if cls == "atlas":
		return (Atlas.cfg().get("skins", {}) as Dictionary).keys()
	if not ARQUIVOS.has(cls):
		return []
	dados(cls, "alpha")   # carrega o arquivo
	return (_cfg[cls].get("skins", {}) as Dictionary).keys()


## Onde o item equipado fica em prof["equip"]. Cada herói tem a sua vaga: equipar uma skin do
## Valeron não tira a do Atlas. O Atlas usa a vaga antiga, para não mexer em conta salva.
static func vaga(cls: String) -> String:
	return "skin" if cls in ["atlas", ""] else "skin_" + cls


## Skin equipada para este herói ("alpha", "beta", "arlequim"... ou vazio).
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


## Skins que este jogador tem equipadas, por herói: {"atlas": "beta", "war": "alpha"}.
## É o que vai para a sala em rede (rede/net.gd), antes de saber qual herói ele vai jogar.
static func equipadas(prof: Dictionary) -> Dictionary:
	var out := {}
	for cls in ["atlas"] + ARQUIVOS.keys():
		var id := equipada(cls, prof)
		if id != "":
			out[cls] = id
	return out


## Skin de um lutador na partida. Em rede vale a que o dono dele equipou (skin_eq, preenchida
## por rede/net.gd e igual em todos os PCs). Fora da rede só o jogador deste PC tem skin.
static func na_luta(g, m) -> String:
	if m == null:
		return ""
	if str(m.skin_eq) != "":
		return str(m.skin_eq)   # continua a mesma se o jogador cair e virar bot
	if bool(m.bot) or not (g.prof is Dictionary) or (g.net != null and g.net.in_match):
		return ""
	if g.P.is_empty() or m != g.P[0]:
		return ""
	if g.get("skin_solo") != null and g.skin_solo != "@equipada" and str(m.cls) == g.my_cls:
		return g.skin_solo
	return equipada(str(m.cls), g.prof)
