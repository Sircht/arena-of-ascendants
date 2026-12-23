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
	# outro PC: carta já resgatada repõe ouro e item, uma vez só
	var velho := {"gold": 10}
	var lida := [{"id": "m2", "resgatado_em": "2026-12-22T12:00:00", "recompensas": {"moedas": 50, "skins": ["skin_atlas_beta"]}}]
	if not Correio.repor_resgatados(velho, lida) or Correio.repor_resgatados(velho, lida) or int(velho["gold"]) != 60 or not "skin_atlas_beta" in velho.get("colecao", []):
		p.append("correio nao repos o premio ja resgatado")
	return p
