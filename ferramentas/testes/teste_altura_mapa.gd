extends RefCounted
# CLASSES DE ALTURA (data/mapas3d/kit_modular.json, bloco alturas):
# baixa bloqueia movimento, tiro passa por cima, não bloqueia visão;
# média bloqueia movimento e tiro; marco (4 a 8x o herói de 1,8 m) bloqueia
# movimento, tiro e visão e orienta; borda do cenário mais alta que a peça;
# corredor com um lado alto e o outro aberto; fade tapa o jogador atrás da
# estrutura (anel de vida/perigo é desenho 2D por cima, não some com o fade).
# RELEVO: platô com beirada (para o corpo, o tiro passa), rampa que sobe aos poucos, e quem está
# embaixo não enxerga quem está no alto longe da beirada.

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
	# orientação: cada quadrante e o centro têm peças altas para se localizar
	for lado in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var altas := 0
		for inst in m.instancias:
			if float(inst["alt"]) >= heroi * 1.5 and inst["x"] * lado.x > 15.0 and inst["z"] * lado.y > 15.0:
				altas += 1
		if altas < 5:
			falha.call("quadrante %s com só %d peças altas" % [lado, altas])
	# tiro: cobertura baixa fora, média e marco dentro, canal continua
	var corpo: Array = m.retangulos_obstaculo(24.0, Vector2.ZERO)
	var tiro: Array = m.retangulos_tiro(24.0, Vector2.ZERO)
	if tiro.size() >= corpo.size():
		falha.call("tiro devia ignorar a cobertura baixa (%d tiro, %d corpo)" % [tiro.size(), corpo.size()])
	# muro baixo do centro (0, -9.5): corpo para, tiro passa, visão passa
	var baixo := Vector2(0, -9.5) * 24.0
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
	if not m.linha_visao_livre(Vector2(0, -12), Vector2(0, -7)):
		falha.call("visão devia passar por cima do muro baixo")
	# muro médio/alto do anel (9.5, -2): tiro e visão param
	var medio := Vector2(9.5, -2) * 24.0
	var tiro_medio := false
	for r in tiro:
		if (r as Rect2).has_point(medio):
			tiro_medio = true
	if not tiro_medio:
		falha.call("muro médio não para o tiro")
	if m.linha_visao_livre(Vector2(6, -2), Vector2(13, -2)):
		falha.call("visão devia parar no muro médio/alto")
	_conferir_relevo(m, falha)
	# fade: jogador atrás (ao norte) da pedra grande é tapado; longe ao norte, não
	m.construir()
	var pedra := {}
	for f in m.fade_kit():
		if m.instancias[int(f["peca"])]["id"] == "rocha_g" and (f["rect"] as Rect2).get_center().distance_to(Vector2(13.5, 17)) < 1.0:
			pedra = f
	if pedra.is_empty():
		falha.call("pedra grande (13,5; 17) sem fade registrado")
		sim.remove_child(m)
		m.free()
		return problemas
	var atras: Vector2 = (pedra["rect"] as Rect2).get_center() + Vector2(0, -2.5)
	if not m.tapa(pedra, atras):
		falha.call("pedra grande não tapa o jogador atrás dela (fade não liga)")
	if m.tapa(pedra, atras + Vector2(0, -20)):
		falha.call("pedra grande tapa jogador longe demais")
	# recorte: janela aberta no herói, construção fora dela continua sólida
	var cfg_fade: Dictionary = kit.get("fade_parede", {})
	if float(cfg_fade.get("opacidade_dentro", 1.0)) > 0.3:
		falha.call("perto do herói a parede devia ficar translúcida")
	if float(cfg_fade.get("raio_z_m", 0.0)) - float(cfg_fade.get("raio_x_m", 0.0)) < 1.5:
		falha.call("gradiente de distância devia ser largo e suave, sem janela dura")
	if float(cfg_fade.get("altura_corte_m", 0.0)) < 0.8 or float(cfg_fade.get("altura_corte_m", 0.0)) > 1.6:
		falha.call("altura do corte devia preservar a parede baixa")
	for i in range(90):
		m.atualizar_fade(atras, 1.0 / 30.0)
	if float(pedra.get("forca", 0.0)) < 0.95:
		falha.call("recorte da pedra devia abrir atrás dela, forca %s" % pedra.get("forca", 0.0))
	for i in range(90):
		m.atualizar_fade(atras + Vector2(0, 12), 1.0 / 30.0)
	if float(pedra.get("forca", 0.0)) > 0.05:
		falha.call("recorte devia fechar com o herói na frente da pedra")
	sim.remove_child(m)
	m.free()
	return problemas


# platôs, rampas e beiradas do layout atual
static func _conferir_relevo(m, falha: Callable) -> void:
	var alto: float = m.relevo.plato_m
	var platos := {"jardim": Vector2(-31, -28), "gelo": Vector2(31, -28), "deserto": Vector2(-31, 29), "lava": Vector2(31, 29), "mirante": Vector2(2, -39)}
	for nome in platos:
		if absf(m.altura(platos[nome].x, platos[nome].y) - alto) > 0.01:
			falha.call("platô %s sem altura (%.2f m)" % [nome, m.altura(platos[nome].x, platos[nome].y)])
	if m.altura(0, 0) != 0.0 or m.altura(-43.5, 0) != 0.0:
		falha.call("centro e nascimento dos times deviam ficar no nível do chão")
	# rampa nunca pula mais que o passo do herói; todo pulo maior tem beirada que para o corpo
	var beiradas: Array = m.relevo.beiradas()
	var z: float = -m.prof * 0.5 + 1.0
	while z < m.prof * 0.5 - 1.0:
		var x: float = -m.larg * 0.5 + 1.0
		while x < m.larg * 0.5 - 1.0:
			for d in [Vector2(0.5, 0), Vector2(0, 0.5)]:
				if absf(m.altura(x, z) - m.altura(x + d.x, z + d.y)) > 0.45:
					var meio: Vector2 = Vector2(x, z) + d * 0.5
					if not beiradas.any(func(r: Rect2) -> bool: return r.grow(0.55).has_point(meio)):
						falha.call("degrau sem beirada em %s" % meio)
						return
			x += 0.5
		z += 0.5
	# visão: de baixo não se vê quem está no meio do platô; de cima se vê, e na beirada os dois se veem
	var r_beira: Rect2
	for r: Rect2 in beiradas:
		if r.size.x > 2.5 and r.get_center().y > 15.0 and m.altura(r.get_center().x, r.end.y + 0.6) > alto - 0.01:
			r_beira = r
			break
	if r_beira.size == Vector2.ZERO:
		falha.call("sem beirada norte de platô no sul para conferir a visão")
		return
	var x0 := r_beira.get_center().x
	var baixo := Vector2(x0, r_beira.position.y - 2.0)
	var fundo := Vector2(x0, r_beira.end.y + m.relevo.visao_beirada_m + 1.5)
	var na_beira := Vector2(x0, r_beira.end.y + 0.6)
	if m.relevo.visao_livre(baixo, fundo):
		falha.call("de baixo enxerga quem está escondido no alto (%s -> %s)" % [baixo, fundo])
	if not m.relevo.visao_livre(fundo, baixo):
		falha.call("do alto não enxerga quem está embaixo (%s -> %s)" % [fundo, baixo])
	if not m.relevo.visao_livre(baixo, na_beira):
		falha.call("na beirada do platô devia dar para ser visto de baixo")
