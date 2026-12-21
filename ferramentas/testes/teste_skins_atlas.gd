extends RefCounted

## Regressao: skins exclusivas Atlas Alpha/Beta, resgate e inventario.
static func rodar(_sim) -> Array:
	var erros: Array = []
	var skins = load("res://nucleo/skins_atlas.gd")
	var colecao = load("res://nucleo/colecao.gd")
	for id in ["alpha", "beta"]:
		var s: Dictionary = skins.skin(id)
		if s.is_empty(): erros.append("skin Atlas ausente: " + id)
		if not FileAccess.file_exists(skins.splash(id)): erros.append("splash skin ausente: " + id)
	var p: Dictionary = {"colecao": [], "equip": {}, "ouro": 0, "codigos_resgatados": []}
	var r: Dictionary = colecao.resgatar_codigo(p, "ATLAS-ALPHA-ASCENSAO", "", [])
	if not bool(r.get("ok", false)): erros.append("resgate Atlas Alpha falhou")
	if not colecao.possui(p, "skin_atlas_alpha"): erros.append("inventario sem Atlas Alpha apos resgate")
	for alvo in ["skin_atlas_alpha", "skin_atlas_beta"]:
		if alvo == "skin_atlas_beta":
			colecao.conceder_pacote_beta(p)
			if not colecao.possui(p, alvo): erros.append("pacote beta sem Atlas Beta")
		var item: Dictionary = {}
		for it in colecao.itens(p, "skins", "Teste", {}, ""):
			if str(it.get("id", "")) == alvo: item = it
		colecao.equipar(p, "skins", item, "")
		var esperado := "alpha" if alvo.ends_with("alpha") else "beta"
		if skins.equipada(p) != esperado: erros.append(alvo + " nao equipou")
	if colecao.itens(p, "skins", "Teste", {}, "").size() != 2: erros.append("categoria skins deveria ter 2 itens")
	# Regressao 21/12/2026: meta da skin tem que nascer no pilar, senao o pool
	# recria o pilar todo frame e a indentacao errada derruba o preload do teste.
	var fonte := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	var inicio := fonte.find("func _criar_pilar_atlas")
	var trecho := fonte.substr(inicio, 6000) if inicio >= 0 else ""
	if not trecho.contains("no.set_meta(\"skin\", skin)"):
		erros.append("pilar Atlas sem meta de skin na funcao criadora")
	return erros
