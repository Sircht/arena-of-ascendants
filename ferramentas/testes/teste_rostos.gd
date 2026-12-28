extends RefCounted
# Todo herói da lista tem o rosto pequeno usado no placar, nos abates, nos aliados e no Dojo.
# Faltou? python3 ferramentas/gerar_rostos.py
const HEROIS := preload("res://herois/herois.gd")
const UI := preload("res://interface/ui.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	for cls in HEROIS.LISTA:
		var tex: Texture2D = UI.rosto(cls)
		if tex == null:
			problemas.append("Rostos: %s sem %s" % [cls, UI.caminho_rosto(cls)])
		elif tex.get_width() != tex.get_height() or tex.get_width() > 256:
			problemas.append("Rostos: %s tem que ser quadrado e de no máximo 256 px" % cls)
	return problemas
