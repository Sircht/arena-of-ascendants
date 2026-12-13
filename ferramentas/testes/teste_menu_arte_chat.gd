extends RefCounted
# Arte do Chat no menu: ícones próprios de Valeron, Thalion e Brom (15),
# moldura das missões, barra de XP e fundo do menu. Lyra, Nyxar e Vesper
# ainda usam arte das cartas até as folhas deles chegarem.

static func rodar(_sim = null) -> Array:
	var problemas: Array = []
	for cls in ["war", "mag", "brom"]:
		for k in ["b", "q", "e", "r", "s"]:
			var path := "res://assets/ui/skills/%s_%s.png" % [cls, k]
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img == null or img.is_empty():
				problemas.append("Menu arte: ícone não carregou: " + path)
			elif img.get_width() != 256 or img.get_height() != 256:
				problemas.append("Menu arte: ícone fora de 256x256: %s %s" % [path, img.get_size()])
	for path in ["res://assets/ui/moldura_quests.png", "res://assets/ui/barra_xp.png", "res://assets/ui/fundo_menu_arena.png"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.is_empty():
			problemas.append("Menu arte: não carregou: " + path)
	print("   menu arte Chat: 15 icones, moldura, barra e fundo, ok = %s" % problemas.is_empty())
	return problemas
