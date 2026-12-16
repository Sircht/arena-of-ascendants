extends RefCounted
# Icones minimalistas das folhas do ChatGPT em assets/ui/skills/: moldura na
# cor predominante de cada heroi, cooldown preto e branco (_pb), Aion com os
# dois kits (aion/aionm), passiva (_p) e C de trocar de forma (aion_f).

static func rodar(_sim) -> Array:
	var problemas: Array = []
	var ui = load("res://interface/ui.gd")
	var cfg: Dictionary = ui.icones_cfg()
	if cfg.is_empty():
		return ["Icones HUD: falta data/icones_hud.json"]
	if float(cfg.get("flash_duracao", 0.0)) <= 0.0 or float(cfg.get("pop_escala", 0.0)) <= 0.0:
		problemas.append("Icones HUD: flash e pop precisam ser maiores que zero")
	for chave in ["cooldown_fundo", "cooldown_moldura", "cooldown_simbolo"]:
		var cor: Color = Color.html(str(cfg.get(chave, "#000000")))
		if absf(cor.r - cor.g) > 0.01 or absf(cor.g - cor.b) > 0.01:
			problemas.append("Icones HUD: %s precisa ser preto, branco ou cinza" % chave)
	var cores := {}
	for cls in ["war", "arc", "mag", "dk", "brom", "ves", "aion"]:
		var heroi: Dictionary = ui.heroi_icones(cls)
		if heroi.is_empty():
			problemas.append("Icones HUD: falta heroi %s" % cls)
			continue
		var cor: Color = ui.cor_predominante(cls)
		var assinatura := "%d_%d_%d" % [int(cor.r * 20.0), int(cor.g * 20.0), int(cor.b * 20.0)]
		if cores.has(assinatura):
			problemas.append("Icones HUD: cor predominante repetida em %s e %s" % [cores[assinatura], cls])
		cores[assinatura] = cls
		for idx in range(5):
			if ui.simbolo_skill(cls, idx) == "":
				problemas.append("Icones HUD: falta simbolo de %s tecla %d" % [cls, idx])
		if cls == "aion":
			for idx in range(5):
				if ui.simbolo_skill(cls, idx, 1) == "":
					problemas.append("Icones HUD: falta simbolo melee do Aion tecla %d" % idx)
	# PNGs das folhas: 6 por heroi (basico Q E Shift ult passiva) + _pb de
	# cooldown; Aion tem as duas formas e o icone do C
	for prefixo in ["arc", "dk", "war", "brom", "mag", "ves", "aion", "aionm"]:
		for tecla in ["b", "q", "e", "s", "r", "p"]:
			for sufixo in ["", "_pb"]:
				var caminho := "res://assets/ui/skills/%s_%s%s.png" % [prefixo, tecla, sufixo]
				if not FileAccess.file_exists(caminho):
					problemas.append("Icones HUD: falta arquivo " + caminho)
	for caminho in ["res://assets/ui/skills/aion_f.png", "res://assets/ui/skills/aion_f_pb.png",
			"res://assets/ui/skills/aionm_f.png", "res://assets/ui/skills/aionm_f_pb.png"]:
		if not FileAccess.file_exists(caminho):
			problemas.append("Icones HUD: falta arquivo " + caminho)
	if ui.KEYS.size() < 7 or ui.KEYS[6] != "C" or ui.KEY_ACTS[6] != "forma":
		problemas.append("Icones HUD: C de trocar de forma fora do HUD")
	var binds: Dictionary = ui.binds_cfg()
	if binds.is_empty() or float(binds.get("largura_espaco", 0.0)) <= float(binds.get("largura_tecla", 0.0)):
		problemas.append("Binds HUD: barra de espaco precisa ser mais larga que keycap")
	var fonte_ui := FileAccess.get_file_as_string("res://interface/ui.gd")
	if not fonte_ui.contains("desenhar_bind(g, idx") or fonte_ui.contains("tecla solta embaixo"):
		problemas.append("Binds HUD: simbolo precisa ficar abaixo da skill, sem texto solto")
	if not fonte_ui.contains("KEY_SHIFT") or not fonte_ui.contains("seta :=") or float(binds.get("largura_shift", 0.0)) <= float(binds.get("largura_espaco", 0.0)):
		problemas.append("Binds HUD: Shift precisa contorno largo com setinha e SHIFT dentro")
	if not fonte_ui.contains("CTRL.atual(g.settings") or not fonte_ui.contains("CTRL.curto(g.settings"):
		problemas.append("Binds HUD: rotulo precisa vir da bind atual, trocar bind troca desenho")
	return problemas
