extends RefCounted
# Arte do Chat no menu: ícones próprios dos 6 heróis (30),
# moldura das missões, barra de XP e fundo do menu.

static func rodar(_sim = null) -> Array:
	var problemas: Array = []
	for cls in ["war", "arc", "mag", "dk", "brom", "ves"]:
		for k in ["b", "q", "e", "r", "s"]:
			var path := "res://assets/ui/skills/%s_%s.png" % [cls, k]
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img == null or img.is_empty():
				problemas.append("Menu arte: ícone não carregou: " + path)
			elif img.get_width() != 256 or img.get_height() != 256:
				problemas.append("Menu arte: ícone fora de 256x256: %s %s" % [path, img.get_size()])
	for path in ["res://assets/ui/moldura_quests.png", "res://assets/ui/barra_xp.png", "res://assets/interface/hub/fundo-hub.png"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.is_empty():
			problemas.append("Menu arte: não carregou: " + path)
	print("   menu arte Chat: 30 icones, moldura, barra e fundo, ok = %s" % problemas.is_empty())
	return problemas
