extends RefCounted
# Símbolos SVG de uma cor só no HUD e no tooltip: atributo nomeado aponta para
# arquivo SVG existente e branco tingível, e o Ponteiro do Aion tem conjunto
# próprio diferente do Tecelão em forma, não só em cor.

static func rodar(_sim) -> Array:
	var problemas: Array = []
	var reg = JSON.parse_string(FileAccess.get_file_as_string("res://data/simbolos.json"))
	if not reg is Dictionary:
		return ["Símbolos SVG: falta data/simbolos.json válido"]
	var atributos: Dictionary = reg.get("atributos", {})
	for nome in ["fisico", "magico", "verdadeiro", "defesa", "vida", "velocidade"]:
		var caminho := str(atributos.get(nome, {}).get("arquivo", ""))
		if not caminho.ends_with(".svg") or not FileAccess.file_exists(caminho):
			problemas.append("Símbolos SVG: atributo %s sem SVG existente (%s)" % [nome, caminho])
		elif FileAccess.get_file_as_string(caminho).contains('fill="black"'):
			problemas.append("Símbolos SVG: %s precisa ser branco tingível" % nome)
	var ui = load("res://interface/ui.gd")
	var cfg: Dictionary = ui.simbolos_cfg().get("icones", {})
	for nome in ["fisico", "magico", "verdadeiro", "defesa", "vida", "velocidade"]:
		if str(cfg.get(nome, {}).get("arquivo", "")) != str(atributos.get(nome, {}).get("arquivo", "")):
			problemas.append("Símbolos SVG: tooltip e registro divergem em %s" % nome)
	var ponteiro: Dictionary = reg.get("aion_ponteiro", {})
	for tecla in ["b", "q", "e", "s", "r", "p", "f", "forma"]:
		var caminho := str(ponteiro.get(tecla, ""))
		if not caminho.ends_with(".svg") or not FileAccess.file_exists(caminho):
			problemas.append("Símbolos SVG: Ponteiro sem ícone próprio na tecla %s" % tecla)
	var mapa: Dictionary = ui.heroi_icones("aion").get("arte_ponteiro_svg", {})
	for tecla in ["b", "q", "e", "s", "r", "p", "f"]:
		if str(mapa.get(tecla, "")) != str(ponteiro.get(tecla, "")):
			problemas.append("Símbolos SVG: HUD e registro divergem no Ponteiro tecla %s" % tecla)
	if ui.simbolo_skill("aion", 6, 0) == ui.simbolo_skill("aion", 6, 1):
		problemas.append("Símbolos SVG: forma do Aion precisa trocar de desenho, não só de cor")
	var fonte := FileAccess.get_file_as_string("res://interface/ui.gd")
	if not fonte.contains("arte_ponteiro_svg") or not fonte.contains('ends_with(".svg")'):
		problemas.append("Símbolos SVG: HUD precisa consumir o mapa SVG modular")
	return problemas
