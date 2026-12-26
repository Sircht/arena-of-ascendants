extends RefCounted
# Ícones de skill em SVG monocromático: todo herói, forma e tecla aponta para
# arquivo existente branco tingível em data/icones_skill_svg.json, e as duas
# formas do Aion têm conjuntos diferentes.

static func rodar(_sim) -> Array:
	var problemas: Array = []
	var reg = JSON.parse_string(FileAccess.get_file_as_string("res://data/icones_skill_svg.json"))
	if not reg is Dictionary:
		return ["Ícones skill SVG: falta data/icones_skill_svg.json válido"]
	var herois: Dictionary = reg.get("herois", {})
	for cls in ["arc", "dk", "war", "brom", "mag", "ves", "atlas", "daiken", "vorana", "mori"]:
		var icones: Dictionary = herois.get(cls, {}).get("icones", {})
		for tecla in ["p", "b", "q", "e", "s", "r"]:
			var caminho := str(icones.get(tecla, ""))
			if not caminho.ends_with(".svg") or not FileAccess.file_exists(caminho):
				problemas.append("Ícones skill SVG: %s tecla %s sem SVG existente (%s)" % [cls, tecla, caminho])
			elif not FileAccess.get_file_as_string(caminho).contains('fill="#ffffff"'):
				problemas.append("Ícones skill SVG: %s tecla %s precisa ser branco tingível" % [cls, tecla])
	var aion: Dictionary = herois.get("aion", {})
	for forma in ["tecelao", "ponteiro"]:
		for tecla in ["f", "p", "b", "q", "e", "s", "r", "c"]:
			var caminho := str(aion.get(forma, {}).get(tecla, ""))
			if not caminho.ends_with(".svg") or not FileAccess.file_exists(caminho):
				problemas.append("Ícones skill SVG: Aion %s tecla %s sem SVG existente" % [forma, tecla])
	for tecla in ["b", "q", "e", "s", "r"]:
		if str(aion.get("tecelao", {}).get(tecla, "")) == str(aion.get("ponteiro", {}).get(tecla, "")):
			problemas.append("Ícones skill SVG: formas do Aion precisam de conjuntos diferentes na tecla %s" % tecla)
	# o HUD lê o SVG cru: sem "keep" no .import o jogo exportado sai sem o desenho das skills
	for cls in herois:
		var pasta := "res://assets/ui/icones_skill/%s/" % {"arc": "lyra", "dk": "nocthar", "war": "valeron", "mag": "boreas", "ves": "vesper"}.get(cls, cls)
		for arq in DirAccess.get_files_at(pasta):
			if arq.ends_with(".svg") and not FileAccess.get_file_as_string(pasta + arq + ".import").contains('importer="keep"'):
				problemas.append("Ícones skill SVG: %s%s.import precisa ser importer=\"keep\"" % [pasta, arq])
	var fonte := FileAccess.get_file_as_string("res://interface/ui.gd")
	if not fonte.contains("icones_skill_svg.json") or not fonte.contains("caminho_icone_skill"):
		problemas.append("Ícones skill SVG: HUD precisa consumir o mapa SVG modular")
	return problemas
