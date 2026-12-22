extends RefCounted
# Facções na página de heróis: data/faccoes.json completo, emblema de cada facção
# existindo como PNG transparente e herói sem facção só Aion e Atlas.
static func rodar(_sim) -> Array:
	var problemas: Array = []
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/faccoes.json"))
	if not d is Dictionary:
		return ["Facções: data/faccoes.json não leu"]
	var faccoes: Dictionary = d.get("faccoes", {})
	var herois: Dictionary = d.get("herois", {})
	if faccoes.size() != 6:
		problemas.append("Facções: esperadas 6 facções, vieram %d" % faccoes.size())
	for fid in faccoes:
		var f: Dictionary = faccoes[fid]
		for campo in ["nome", "cidade", "lema", "emblema"]:
			if str(f.get(campo, "")) == "":
				problemas.append("Facções: %s sem %s" % [fid, campo])
		if not ResourceLoader.exists(str(f.get("emblema", ""))):
			problemas.append("Facções: emblema de %s não existe" % fid)
	for cls in ["war", "arc", "mag", "brom", "ves", "dk"]:
		if not faccoes.has(str(herois.get(cls, ""))):
			problemas.append("Facções: herói %s sem facção válida" % cls)
	for cls in ["aion", "atlas"]:
		if str(herois.get(cls, "x")) != "":
			problemas.append("Facções: %s não tem facção no Cânone" % cls)
	var ui := FileAccess.get_file_as_string("res://interface/hub/aba_personagens.gd")
	if not ui.contains("faccao_de") or not ui.contains("desenha_emblema"):
		problemas.append("Facções: página de heróis não desenha o emblema")
	return problemas
