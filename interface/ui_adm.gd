extends RefCounted
# Painel de ADM (F1 dentro da partida ou da sala de treino, só para contas em data/adm.json).
# Trapaças para testar, câmera de inspeção (zoom destravado e modo fantasma, só
# observador, sem personagem nenhum) e um editor de balanceamento ao vivo: mexe
# nos números do balance.json com - / + e o efeito é na hora. "Salvar" grava o arquivo.
# Números do observador em data/adm.json, bloco observador. Regra no main.gd.

const UI := preload("res://interface/ui.gd")
const PANEL := Rect2(620, 12, 332, 576)
const GOLD := Color(0.94, 0.7, 0.29)
const ROWS := 4   # linhas do editor de balanceamento, a seção de câmera mora acima


static func toggles() -> Array:
	return [["god", "Vida infinita"], ["nocd", "Sem recarga"], ["ult", "Ult sempre cheia"], ["freeze", "Bots parados"]]


# seção de câmera e observador: a regra mora no main.gd (adm_obs_acao)
static func obs_toggles() -> Array:
	return [["zoom_livre", "Zoom destravado"], ["fantasma", "Modo fantasma"],
		["obs_sem_fog", "Sem fog no observador"], ["obs_hud", "Esconder HUD"]]


static func obs_ligado(g, id: String) -> bool:
	match id:
		"zoom_livre": return g.adm_zoom_livre
		"fantasma": return g.adm_fantasma
		"obs_sem_fog": return g.adm_obs_sem_fog
		"obs_hud": return g.adm_obs_esconder_hud
	return false


# sliders da câmera: [id, rótulo, mínimo, máximo, valor atual, sufixo]
static func obs_sliders(g) -> Array:
	return [
		["obs_vel", "Velocidade do voo", g.adm_obs_num("velocidade_min_pct", 25.0),
			g.adm_obs_num("velocidade_max_pct", 300.0), g.adm_obs_vel_pct, "%"],
		["obs_inc", "Inclinação da câmera", g.adm_obs_num("inclinacao_min_graus", 25.0),
			g.adm_obs_num("inclinacao_max_graus", 85.0), g.adm_obs_inclinacao, " graus"],
	]


static func buttons() -> Array:
	return [["voltar_heroi", "Voltar ao herói"], ["zoom_atual", "Zoom atual"], ["reset_cd", "Resetar recargas"], ["heal", "Curar todos"], ["dummy", "Gerar boneco"], ["clear_dummy", "Tirar bonecos"],
		["kill", "Derrotar inimigos"], ["reload", "Recarregar JSON"]]


# lista de widgets: [Rect2, tipo, id]
static func parts() -> Array:
	return ["heroi", "b", "q", "e", "r", "s", "geral"]


static func part_name(g, p: String) -> String:
	if p == "heroi":
		return "Herói"
	if p == "geral":
		return "Geral"
	return "%s: %s" % [p.to_upper(), g.BAL.get(g.adm_hero, {}).get("skills", {}).get(p, {}).get("nome", p)]


# dicionário que está sendo editado agora
static func target(g) -> Dictionary:
	var p: String = parts()[g.adm_part]
	if p == "geral":
		return g.BAL.get("geral", {})
	var h: Dictionary = g.BAL.get(g.adm_hero, {})
	if p == "heroi":
		return h
	return h.get("skills", {}).get(p, {})


# campos numéricos: "chave" ou "tiro/chave" (tiro = projétil da skill)
static func field_list(g) -> Array:
	var d := target(g)
	var out: Array = []
	# CARGAS sempre em primeiro nas skills Q, E, Shift e R (mesmo se o balance.json ainda não tiver a chave)
	var p: String = parts()[g.adm_part]
	if p in ["q", "e", "s", "r"]:
		out.append("cargas")
	for k in d:
		if str(k).begins_with("_") or str(k) == "cargas":
			continue
		if d[k] is float or d[k] is int:
			out.append(str(k))
		elif k == "tiro" and d[k] is Dictionary:
			for k2 in d[k]:
				if d[k][k2] is float or d[k][k2] is int:
					out.append("tiro/" + str(k2))
	return out


static func get_field(g, f: String) -> float:
	var d := target(g)
	if f.begins_with("tiro/"):
		return float(d.get("tiro", {}).get(f.substr(5), 0.0))
	return float(d.get(f, 1.0 if f == "cargas" else 0.0))


static func set_field(g, f: String, v: float) -> void:
	var d := target(g)
	if f.begins_with("tiro/"):
		d["tiro"][f.substr(5)] = v
	else:
		d[f] = v


# campos que o jogo lê como número inteiro: andar de 0,1 em 0,1 não mudava nada (1,7 ainda vale 1)
const INT_FIELDS := ["cargas", "perfura", "quica", "salta", "quantidade", "rounds_para_vencer_1x1", "rounds_para_vencer_3x3", "rodadas"]


static func is_int_field(f: String) -> bool:
	return f.get_file() in INT_FIELDS or f.trim_prefix("tiro/") in INT_FIELDS


static func step_of(v: float) -> float:
	var a := absf(v)
	if a >= 100.0:
		return 10.0
	if a >= 20.0:
		return 2.0
	if a >= 5.0:
		return 1.0
	if a >= 1.0:
		return 0.1
	return 0.05


