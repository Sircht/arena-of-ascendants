extends RefCounted
# Ícones de skill pintados aprovados: todo herói, forma e tecla aponta para
# PNG existente em data/icones_skill_pintados.json, com versão _pb de
# cooldown, e as duas formas do Aion têm conjuntos diferentes.

static func rodar(_sim) -> Array:
	var problemas: Array = []
	var reg = JSON.parse_string(FileAccess.get_file_as_string("res://data/icones_skill_pintados.json"))
	if not reg is Dictionary:
		return ["Ícones pintados: falta data/icones_skill_pintados.json válido"]
	var herois: Dictionary = reg.get("herois", {})
	for cls in ["arc", "dk", "war", "brom", "mag", "ves", "atlas", "daiken", "vorana", "mori", "aurelia", "gravion", "anthares", "solenne", "tekton", "sirius"]:
		var icones: Dictionary = herois.get(cls, {}).get("icones", {})
		for tecla in ["p", "b", "q", "e", "s", "r"]:
			var caminho := str(icones.get(tecla, ""))
			if not caminho.ends_with(".png") or not FileAccess.file_exists(caminho):
				problemas.append("Ícones pintados: %s tecla %s sem PNG existente (%s)" % [cls, tecla, caminho])
			elif not FileAccess.file_exists(caminho.trim_suffix(".png") + "_pb.png"):
				problemas.append("Ícones pintados: %s tecla %s sem versão _pb de cooldown" % [cls, tecla])
	var aion: Dictionary = herois.get("aion", {})
	for forma in ["tecelao", "ponteiro"]:
		for tecla in ["p", "b", "q", "e", "s", "r"]:
			var caminho := str(aion.get(forma, {}).get(tecla, ""))
			if not caminho.ends_with(".png") or not FileAccess.file_exists(caminho):
				problemas.append("Ícones pintados: Aion %s tecla %s sem PNG existente" % [forma, tecla])
	for tecla in ["b", "q", "e", "s", "r", "p"]:
		if str(aion.get("tecelao", {}).get(tecla, "")) == str(aion.get("ponteiro", {}).get(tecla, "")):
			problemas.append("Ícones pintados: formas do Aion precisam de conjuntos diferentes na tecla %s" % tecla)
	var fonte := FileAccess.get_file_as_string("res://interface/ui.gd")
	if not fonte.contains("icones_skill_pintados.json") or not fonte.contains("caminho_icone_pintado"):
		problemas.append("Ícones pintados: HUD precisa consumir o mapa pintado modular")
	# no jogo exportado o PNG cru não existe: file_exists daria falso e o HUD cairia no ícone de reserva
	if fonte.contains("FileAccess.file_exists(pintado)"):
		problemas.append("Ícones pintados: o HUD precisa procurar o PNG com ResourceLoader.exists")
	return problemas
