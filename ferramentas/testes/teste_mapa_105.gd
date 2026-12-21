extends RefCounted

# Mapa 105 m: tamanho jogavel, quadrantes, props, spawn/zona/camera/dash.
static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(msg: String): problemas.append("mapa105: " + msg)
	var lay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas3d/arena_definitiva.json"))
	var kit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas3d/kit_modular.json"))
	var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var cam: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/camera.json"))
	if int(lay.get("tamanho_m", [0,0])[0]) != 105: falha.call("tamanho_m nao e 105x105")
	if int(lay.get("grade", [0, 0])[0]) != 52: falha.call("grade nao e 52")
	if absf(float(lay.get("celula_m", 0.0)) * 52.0 - 105.0) > 0.1: falha.call("celula x grade nao fecha 105")
	if int(bal["geral"]["mapa_lado_m"]) != 105: falha.call("balance mapa_lado_m != 105")
	var quad: Dictionary = lay.get("quadrantes", {})
	for q in ["jardim", "gelo", "deserto", "lava"]:
		if q not in quad.values(): falha.call("quadrante ausente: " + q)
	var nomes := {}
	for p in lay["pecas"]: nomes[str(p[0])] = true
	for n in ["arvore_jardim", "cristal_gelo", "cacto_deserto", "obelisco_lava", "marco_anel", "pedra_musgo", "pedra_gelo", "pedra_areia", "pedra_vulcanica"]:
		if not nomes.has(n): falha.call("prop ausente no mapa: " + n)
		if not kit["pecas"].has(n): falha.call("peca modular ausente no kit: " + n)
	for s in lay["spawns_ffa"] + lay["spawns_times"] + lay["loot"]:
		if absf(float(s[0])) > 52.5 or absf(float(s[1])) > 52.5: falha.call("spawn/loot fora dos 105 m")
	# Zona aprovada nao muda: fracao, fases e duracao iguais.
	var zona: Dictionary = bal["zona"]
	if absf(float(zona["raio_inicial_fracao_diagonal"]) - 0.85) > 0.001: falha.call("zona aprovada mudou de fracao")
	if float(zona["duracao_total"]) != 90.0: falha.call("zona aprovada mudou de duracao")
	if float(cam["inclinacao_graus"]) != 60.0: falha.call("camera nao esta a 60 graus")
	var vel: Dictionary = bal["geral"]["velocidades"]
	if float(vel["travessia_min_s"]) != 15.0 or float(vel["travessia_max_s"]) != 24.0: falha.call("travessia alvo mudou")
	return problemas
