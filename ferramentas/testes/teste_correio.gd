extends RefCounted

static func rodar(_sim) -> Array:
	var p: Array = []
	var sql := FileAccess.get_file_as_string("res://supabase/correio.sql")
	for trecho in ["enable row level security", "auth.uid() = dono", "resgatar_correio", "unique (dono, chave_unica)", "expira_em"]:
		if trecho not in sql:
			p.append("correio sql sem " + trecho)
	# prêmio cai onde o jogo lê: ouro em "gold" e itens em "colecao", uma vez só
	var prof := {"gold": 10}
	var r1: Dictionary = Correio.aplicar_recompensas(prof, "m1", {"moedas": 50, "skins": ["skin_atlas_alpha"]})
	var r2: Dictionary = Correio.aplicar_recompensas(prof, "m1", {"moedas": 50})
	if not r1.get("ok", false) or int(prof.get("gold", 0)) != 60 or not "skin_atlas_alpha" in prof.get("colecao", []):
		p.append("correio recompensa nao aplicou")
	if r2.get("ok", true) or int(prof.get("gold", 0)) != 60:
		p.append("correio duplicou resgate")
	return p
