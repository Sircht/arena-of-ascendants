extends RefCounted
# CLASSES DE ALTURA (data/mapas3d/kit_modular.json, bloco alturas):
# baixa bloqueia movimento, tiro passa por cima, não bloqueia visão;
# média bloqueia movimento e tiro; marco (4 a 8x o herói de 1,8 m) bloqueia
# movimento, tiro e visão e orienta; borda do cenário mais alta que a peça;
# corredor com um lado alto e o outro aberto; fade tapa o jogador atrás da
# estrutura (anel de vida/perigo é desenho 2D por cima, não some com o fade).

const MAPA := preload("res://arena3d/mapa_modular.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Altura mapa: " + s)
	var m = MAPA.new()
	sim.add_child(m)
	var kit: Dictionary = m.kit
	var alturas: Dictionary = kit.get("alturas", {})
	if alturas.is_empty():
		falha.call("kit sem bloco alturas")
		sim.remove_child(m)
		m.free()
		return problemas
	var heroi := float(alturas.get("heroi_m", 1.8))
	# cada peça com colisão tem classe coerente com a altura
	for nome in kit["pecas"]:
		var p: Dictionary = kit["pecas"][nome]
		if (p.get("colisao", []) as Array).is_empty():
			continue
		var classe := str(p.get("classe_altura", ""))
		var alt := float(p.get("altura", 0.0))
		if classe != m.classe_altura(alt):
			falha.call("%s classe %s mas altura %s é %s" % [nome, classe, alt, m.classe_altura(alt)])
		if classe == "marco" and (alt < heroi * 4.0 or alt > heroi * 8.0):
			falha.call("%s marco fora de 4 a 8x o herói: %s m" % [nome, alt])
		if classe == "baixa" and alt > float(alturas["baixa"]["altura_max_m"]):
			falha.call("%s baixa alta demais: %s m" % [nome, alt])
	# existe pelo menos um marco de cada lado (orientação norte e sul)
	var marcos := 0
	for inst in m.instancias:
		if str(kit["pecas"][inst["id"]].get("classe_altura", "")) == "marco":
			marcos += 1
	if marcos < 3:
		falha.call("poucos marcos no layout: %d" % marcos)
	# tiro: cobertura baixa fora, média e marco dentro, canal continua
	var corpo: Array = m.retangulos_obstaculo(24.0, Vector2.ZERO)
	var tiro: Array = m.retangulos_tiro(24.0, Vector2.ZERO)
	if tiro.size() >= corpo.size():
		falha.call("tiro devia ignorar a cobertura baixa (%d tiro, %d corpo)" % [tiro.size(), corpo.size()])
	# muro baixo do centro (0, -8.5): corpo para, tiro passa, visão passa
	var baixo := Vector2(0, -11.5) * 24.0
	var para_corpo := false
	var para_tiro := false
	for r in corpo:
		if (r as Rect2).has_point(baixo):
			para_corpo = true
	for r in tiro:
		if (r as Rect2).has_point(baixo):
			para_tiro = true
	if not para_corpo:
		falha.call("muro baixo não para o corpo")
	if para_tiro:
		falha.call("tiro devia passar por cima do muro baixo")
	if not m.linha_visao_livre(Vector2(3, -12.5), Vector2(3, -10.5)):
		falha.call("visão devia passar por cima do muro baixo")
	# muro médio/alto do anel (8.5, 0): tiro e visão param
	var medio := Vector2(11.5, -3) * 24.0
	var tiro_medio := false
	for r in tiro:
		if (r as Rect2).has_point(medio):
			tiro_medio = true
	if not tiro_medio:
		falha.call("muro médio não para o tiro")
	if m.linha_visao_livre(Vector2(9, 0), Vector2(14, 0)):
		falha.call("visão devia parar no muro médio/alto")
	# corredor: casario sul, casas marco ao sul da ronda e lado norte aberto
	var casa_sul := false
	for inst in m.instancias:
		if inst["id"] == "casa_grande" and float(inst["z"]) > 17.0:
			casa_sul = true
	if not casa_sul:
		falha.call("corredor do casario sem lado alto ao sul")
	if not m.linha_visao_livre(Vector2(29, 19.5), Vector2(29, 23.5)):
		falha.call("lado aberto do corredor do casario devia enxergar")
	# borda: cenário fora da ilha mais alto que a mesma peça dentro
	for nome in ["muro_alto_4", "torre_mirante", "casa_grande"]:
		if float(kit["pecas"][nome].get("escala_altura_borda", 1.0)) <= 1.0:
			falha.call("%s sem borda mais alta" % nome)
	# fade: jogador atrás (ao norte) da casa marco é tapado; longe ao norte, não
	m.construir()
	var achou_fade := false
	for f in m.fade_kit():
		var r: Rect2 = f["rect"]
		if r.get_center().distance_to(Vector2(38.5, 27)) < 1.0:
			achou_fade = true
			if not m.tapa(f, Vector2(38.5, 21.5)):
				falha.call("casa marco não tapa o jogador atrás dela (fade não liga)")
			if m.tapa(f, Vector2(38.5, -14)):
				falha.call("casa marco tapa jogador longe demais")
	if not achou_fade:
		falha.call("casa marco sem fade registrado")
	# recorte: janela aberta no herói, construção fora dela continua sólida
	var cfg_fade: Dictionary = kit.get("fade_parede", {})
	if float(cfg_fade.get("opacidade_dentro", 1.0)) > 0.3:
		falha.call("perto do herói a parede devia ficar translúcida")
	if float(cfg_fade.get("raio_z_m", 0.0)) - float(cfg_fade.get("raio_x_m", 0.0)) < 1.5:
		falha.call("gradiente de distância devia ser largo e suave, sem janela dura")
	if float(cfg_fade.get("altura_corte_m", 0.0)) < 0.8 or float(cfg_fade.get("altura_corte_m", 0.0)) > 1.6:
		falha.call("altura do corte devia preservar a parede baixa")
	for i in range(90):
		m.atualizar_fade(Vector2(38.5, 21.5), 1.0 / 30.0)
	var forca_casa := 0.0
	for f in m.fade_kit():
		if (f["rect"] as Rect2).get_center().distance_to(Vector2(38.5, 27)) < 1.0:
			forca_casa = float(f.get("forca", 0.0))
	if forca_casa < 0.95:
		falha.call("recorte da casa devia abrir atrás dela, forca %s" % forca_casa)
	for i in range(90):
		m.atualizar_fade(Vector2(28, 30), 1.0 / 30.0)
	for f in m.fade_kit():
		if (f["rect"] as Rect2).get_center().distance_to(Vector2(38.5, 27)) < 1.0 and float(f.get("forca", 0.0)) > 0.05:
			falha.call("recorte devia fechar com o herói na frente da casa")
	sim.remove_child(m)
	m.free()
	return problemas
