extends RefCounted
# O QUE A TELA DE LOADING MOSTRA: mapa, modo, meta e jogadores, lidos dos dados da partida.
# Só junta informação; quem desenha é interface/tela_versus.gd.
# Existe desde o primeiro quadro, antes de o mapa e a simulação carregarem, por isso lê o pacote que o
# menu manda para a cena 3D (main.gd begin / rede/net.gd _trocar_para_3d) e não o jogo já montado.

const MAPA := "res://data/mapas3d/arena_definitiva.json"
const MODOS := "res://data/modos_menu.json"
const MAPA_RUNAS := "res://data/mapas3d/ilhas_runas.json"
const RUNAS := "res://data/runas.json"
const PONTOS := "res://data/pontos_partida.json"

static var _cache := {}


static func _json(p: String) -> Dictionary:
	if not _cache.has(p):
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		_cache[p] = d if d is Dictionary else {}
	return _cache[p]


## Nome do mapa sem a medida entre parênteses. O Dojo tem mapa próprio, com nome em textos_versus.json.
static func nome_mapa(modo: String) -> String:
	if modo == "treino":
		return ""
	if modo == "runas":
		return str(_json(MAPA_RUNAS).get("nome", ""))
	return str(_json(MAPA).get("nome", "")).get_slice("(", 0).strip_edges()


## Rótulo do modo igual ao do botão Jogar (data/modos_menu.json). Vazio: a tela usa "modo_<modo>" dos textos.
static func rotulo_modo(modo: String) -> String:
	return str((_json(MODOS).get("rotulos", {}) as Dictionary).get(modo, ""))


## Pontos para vencer. 0 = modo sem meta (Dojo).
static func meta(modo: String, sala_cfg := {}) -> int:
	if modo == "treino":
		return 0
	if modo == "runas":
		return int(_json(RUNAS).get("pontos_iniciais", 150))   # pontos com que cada time começa
	return int(sala_cfg.get("meta_pontos", _json(PONTOS).get("meta_padrao", 0)))


## Partida que ainda está carregando. `cfg` = meta "arena3d_partida"; `sala` = meta "arena3d_rede".
static func da_partida(cfg: Dictionary, sala := {}) -> Dictionary:
	var modo := str(cfg.get("mode", "ffa"))
	var out := {"modo": modo, "mapa": nome_mapa(modo), "meta": meta(modo, sala.get("sala_cfg", {})), "jogadores": []}
	var lista: Array = out["jogadores"]
	if not sala.is_empty():
		_da_sala(lista, sala, cfg)
		return out
	var vis: Dictionary = cfg.get("visual", {})
	lista.append({"n": str(cfg.get("acc_name", "")), "titulo": str(cfg.get("acc_title", "")), "guild": str(cfg.get("acc_guild", "")), "cls": str(cfg.get("my_cls", "")), "skin": str(cfg.get("skin", "")),
		"icone": str(vis.get("icone", "")), "moldura": str(vis.get("moldura", "")), "adorno": str(vis.get("adorno", "")),
		"lado": 0, "voce": true, "bot": false, "peer": 1})
	if modo == "treino":
		return out
	# mesma ordem de main.gd start_round: os nomes dos bots saem do fim da lista
	var nomes: Array = (cfg.get("bot_names", []) as Array).duplicate()
	var foes: Array = cfg.get("foe_cls", [])
	if modo == "runas":
		for cls in cfg.get("ally_cls", []):
			lista.append(_bot(str(nomes.pop_back()) if not nomes.is_empty() else "", str(cls), 0))
	for i in foes.size():
		var duo := bool(cfg.get("ffa_duplas", false)) and (i + 1) / 2 == 0
		lista.append(_bot(str(nomes.pop_back()) if not nomes.is_empty() else "", str(foes[i]), 0 if duo else 1))
	return out


static func _bot(nome: String, cls: String, lado: int) -> Dictionary:
	return {"n": nome, "titulo": "", "guild": "", "cls": cls, "skin": "", "icone": "", "moldura": "", "adorno": "", "lado": lado, "voce": false, "bot": true, "peer": 0}


# sala em rede antes de o anfitrião começar: só quem está mesmo na sala (os bots entram com o roster)
static func _da_sala(lista: Array, sala: Dictionary, cfg: Dictionary) -> void:
	var jogadores: Dictionary = sala.get("players", {})
	var ordem: Array = sala.get("order", jogadores.keys())
	var eu := {}
	for id in ordem:
		if jogadores.has(id) and str(jogadores[id].get("n", "")) == str(cfg.get("acc_name", "")):
			eu = jogadores[id]
	for id in ordem:
		if not jogadores.has(id):
			continue
		var j: Dictionary = jogadores[id]
		var sou := j == eu
		var item := _da_vaga(j, int(id), sou, 0 if sou or int(j.get("team", 0)) == int(eu.get("team", -1)) else 1)
		if sou and str(cfg.get("my_cls", "")) != "":
			item["cls"] = str(cfg["my_cls"])
		# na sala, cada jogador manda as skins de todos os heróis: vale a do herói escolhido
		item["skin"] = str(j.get("skin_partida", (j.get("skins", {}) as Dictionary).get(item["cls"], "")))
		lista.append(item)


static func _da_vaga(e: Dictionary, peer: int, voce: bool, lado: int) -> Dictionary:
	# título é só de jogador de verdade: na vaga de bot o campo guarda a dificuldade
	return {"n": str(e.get("n", "")), "titulo": str(e.get("title", "")) if peer != 0 else "", "guild": str(e.get("guild", "")), "cls": str(e.get("cls", "")), "skin": str(e.get("skin", "")),
		"icone": str(e.get("icone", "")), "moldura": str(e.get("moldura", "")), "adorno": str(e.get("adorno", "")),
		"lado": lado, "voce": voce, "bot": peer == 0, "peer": peer}


## Partida já montada (anfitrião começou a sala, ou simulação dos testes): lê do jogo `g`.
static func do_jogo(g) -> Dictionary:
	var modo := str(g.mode)
	var rede: bool = g.net.in_match and not g.net.roster.is_empty()
	var out := {"modo": modo, "mapa": nome_mapa(modo), "meta": meta(modo, g.net.sala_cfg if rede else {}), "jogadores": []}
	if rede:
		var eu_i: int = 0 if g.net.role == "host" else int(g.net.my_idx)
		var meu_time := int(g.net.roster[eu_i]["team"]) if eu_i >= 0 and eu_i < g.net.roster.size() else 0
		for i in g.net.roster.size():
			var e: Dictionary = g.net.roster[i]
			out["jogadores"].append(_da_vaga(e, int(e["peer"]), i == eu_i, 0 if int(e["team"]) == meu_time else 1))
		return out
	var COL = load("res://nucleo/colecao.gd")
	var perfil: Dictionary = g.prof if g.prof is Dictionary else {}
	out["jogadores"] = da_partida({"acc_name": g.acc_name, "acc_title": g.acc_title, "acc_guild": g.acc_guild, "my_cls": g.my_cls, "mode": modo, "foe_cls": g.foe_cls, "ally_cls": g.ally_cls,
		"ffa_duplas": g.ffa_duplas, "visual": COL.visual(perfil), "bot_names": g.nomes_bots,
		"skin": g.skin_solo if g.get("skin_solo") != null and g.skin_solo != "@equipada" else load("res://nucleo/skins_heroi.gd").equipada(g.my_cls, perfil)})["jogadores"]
	if modo == "runas":
		return out   # da_partida já pôs os aliados
	var amigos: Array = []
	for i in g.ally_cls.size():
		var p: Dictionary = g.party[i] if i < g.party.size() and g.party[i] is Dictionary else {}
		var a := _bot(str(p.get("n", "")), g.ally_cls[i], 0)
		amigos.append(a)
	out["jogadores"] = out["jogadores"].slice(0, 1) + amigos + out["jogadores"].slice(1)
	return out
