extends RefCounted
# Cores de leitura (data/cores_leitura.json), ordem de Christopher em
# 15/12/2026, supersede a anterior: nome de jogador dentro da partida sempre
# branco, o seu, do aliado e do inimigo. A relacao le so na barra de vida, no
# anel nos pes e na seta: verde voce, azul aliado, vermelho inimigo.
# Circulo e seta abaixo do proprio jogador usam a cor do time (main.gd).
# Sem forma ao lado da barra de vida, ordem de Christopher em 15/12/2026.

const CAMINHO := "res://data/cores_leitura.json"
static var _cfg := {}
static var _cores := {}   # relação -> Color já lida do JSON


static func cfg() -> Dictionary:
	if _cfg.is_empty() and FileAccess.file_exists(CAMINHO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		_cfg = d if d is Dictionary else {}
	return _cfg


# Relacao com quem a tela assiste: proprio, aliado ou inimigo.
static func relacao(g, m, is_player := false) -> String:
	if is_player or (g != null and g.has_method("visao_quem") and m == g.visao_quem()):
		return "proprio"
	if g != null and g.has_method("is_ally") and g.is_ally(m):
		return "aliado"
	return "inimigo"


static func cor_relacao(rel: String) -> Color:
	if not _cores.has(rel):   # pedida dezenas de vezes por quadro: o texto da cor é lido uma vez só
		var reserva := {"proprio": "2ee66b", "aliado": "2f7bff", "inimigo": "ff2f45"}
		_cores[rel] = Color.html(str(cfg().get(rel, {}).get("cor", reserva.get(rel, "ffffff"))))
	return _cores[rel]


# Nome sempre branco na partida, sem cor de relacao nem de time.
static func cor_nome() -> Color:
	return Color.html(str(cfg().get("nome", "ffffff")))


static func cor(g, m, is_player := false) -> Color:
	return cor_relacao(relacao(g, m, is_player))


