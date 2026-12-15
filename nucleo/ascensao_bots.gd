extends RefCounted
# Ascensão normal contra bots: quantidade fixa do hub, sem escolha de inimigos.
# Números em data/ascensao_bots.json. Sala criada ou personalizada não passa por
# aqui, porque nela quantidade e formato continuam livres.

const ARQ := "res://data/ascensao_bots.json"
static var _cfg := {}


static func dados() -> Dictionary:
	if _cfg.is_empty() and FileAccess.file_exists(ARQ):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
		if d is Dictionary:
			_cfg = d
	return _cfg


static func jogadores(duplas: bool) -> int:
	var padrao := 8 if duplas else 6
	var n := int(dados().get("duplas_jogadores" if duplas else "solo_jogadores", padrao))
	if duplas:
		# duplas sempre em número par, no mínimo duas duplas
		return maxi(4, n + n % 2)
	return maxi(2, n)


# Trava só a partida normal contra bots. Rede e sala criada ficam livres.
static func aplicar(g) -> void:
	if g.mode != "ffa" or g.match_vs != "bots":
		return
	g.ffa_n = jogadores(bool(g.ffa_duplas))
	g.foe_cls = []
