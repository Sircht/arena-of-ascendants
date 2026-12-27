extends RefCounted
# Camadas da interface (interface/camada_hud.gd e camada_placar.gd): tudo que o desenho delas lê do jogo precisa
# existir na camada. Segue as chamadas a partir das duas funções de desenho e confere cada "g.alguma_coisa".

const CAMADA := preload("res://interface/camada_hud.gd")
const PLACAR := preload("res://interface/camada_placar.gd")
const FONTES := {"UI": "res://interface/ui.gd", "MINIMAPA": "res://interface/minimapa.gd", "HUD_RUNAS": "res://interface/hud_runas.gd",
	"STATUS": "res://interface/status_personagem.gd", "uic": "res://interface/ui_cards.gd",
	"BOARD": "res://interface/ui_board.gd", "BARRA_VIDA": "res://interface/barra_vida.gd", "CORES": "res://interface/cores_leitura.gd"}
# explicações do mouse: com o mouse na barra o desenho sai pelo jogo (main.gd, _painel_na_camada)
const SO_COM_MOUSE := ["skill_tip", "forma_tip", "pocao_tip", "status_tip", "renascer_tip"]


static func rodar(principal) -> Array:
	var problemas: Array = []
	_tudo_existe(CAMADA, [["UI", "hud"], ["MINIMAPA", "desenhar"]], 20, problemas)
	_tudo_existe(PLACAR, [["HUD_RUNAS", "desenhar"], ["BOARD", "top_ffa"]], 12, problemas)
	_quando_vale(principal, problemas)
	_so_quando_muda(principal, problemas)
	return problemas


static func _tudo_existe(roteiro: GDScript, fila: Array, minimo: int, problemas: Array) -> void:
	var arquivo := roteiro.resource_path
	var funcoes := {}
	for nome in FONTES:
		funcoes[nome] = _separar(FileAccess.get_file_as_string(FONTES[nome]))
	var camada = roteiro.new()
	var campos := {}
	for c in camada.get_property_list():
		campos[c["name"]] = true
	for s in [roteiro, roteiro.get_base_script()]:
		if s != null:
			campos.merge((s as Script).get_script_constant_map())
	var usa := RegEx.create_from_string("\\bg\\.([A-Za-z_]\\w*)(\\(?)")
	var chama := RegEx.create_from_string("(?:\\b([A-Za-z_]\\w*)\\.)?\\b([A-Za-z_]\\w*)\\(")
	var vistas := {}
	while not fila.is_empty():
		var par: Array = fila.pop_back()
		var corpo: String = funcoes[par[0]].get(par[1], "")
		var chave := "%s.%s" % par
		if corpo == "" or vistas.has(chave) or par[1] in SO_COM_MOUSE:
			continue
		vistas[chave] = true
		for r in usa.search_all(corpo):
			var nome := r.get_string(1)
			var tem: bool = camada.has_method(nome) if r.get_string(2) == "(" else campos.has(nome)
			if not tem:
				problemas.append("Painel da luta: %s usa g.%s, que falta em %s" % [chave, nome, arquivo])
		for r in chama.search_all(corpo):
			var de := r.get_string(1)
			fila.append([de if FONTES.has(de) else par[0], r.get_string(2)])
	camada.free()
	if vistas.size() < minimo:
		problemas.append("Painel da luta: a conferência de %s só achou %d funções de desenho" % [arquivo, vistas.size()])


static func _separar(texto: String) -> Dictionary:
	var saida := {}
	var nome := ""
	for linha in texto.replace("\r", "").split("\n"):
		if linha.begins_with("static func "):
			nome = linha.trim_prefix("static func ").get_slice("(", 0)
			saida[nome] = ""
		elif nome != "" and not linha.strip_edges().begins_with("#"):
			saida[nome] += linha + "\n"
	return saida


# menu, cartas, placar e espectador voltam para o desenho de sempre
static func _quando_vale(principal, problemas: Array) -> void:
	var g = load("res://main.gd").new()
	g.headless = true
	principal.get_tree().root.add_child(g)
	g.set_process(false)
	g.render3d = true
	g.state = "play"
	if not g._painel_na_camada():
		problemas.append("Painel da luta: devia sair na camada com a luta correndo")
	for campo in ["pause_open", "card_open", "pick_open", "admin_console_aberto", "force_board"]:
		g.set(campo, true)
		if g._painel_na_camada():
			problemas.append("Painel da luta: com %s ligado a camada ficaria por cima" % campo)
		g.set(campo, false)
	g.free()


# placar do topo: parado não pede desenho novo; cada coisa que aparece nele pede
static func _so_quando_muda(principal, problemas: Array) -> void:
	var g = load("res://main.gd").new()
	g.headless = true
	principal.get_tree().root.add_child(g)
	g.set_process(false)
	g.render3d = true
	g.state = "play"
	for i in range(6):
		g.P.append(g.make_team_fighter(["war", "arc", "mag"][i % 3], i % 2, i))
	g.pontos_time = [150, 150]
	var camada = PLACAR.new()
	camada.jogo = g
	g.mode = "runas"
	g.runas = {"ciclo_t": 80.5, "bases": [], "lista": [{"dono": -1, "quem": null, "t": 0.0}, {"dono": 0, "quem": null, "t": 0.0}, {"dono": 1, "quem": null, "t": 0.0}]}
	PLACAR.HUD_RUNAS._zerar()
	var aliado = g.P[2]
	_muda(camada, "runas", problemas, {
		"relógio": func(): g.runas["ciclo_t"] = 79.5,
		"dono da runa": func(): g.runas["lista"][0]["dono"] = 1,
		"captura": func(): g.runas["lista"][1]["quem"] = g.P[1],
		"captura andando": func(): g.runas["lista"][1]["t"] = 1.0,
		"vida do aliado": func(): aliado.hp = aliado.maxhp * 0.5,
		"aliado caído": func(): aliado.hp = 0.0; aliado.respawn = 6.0,
		"você caído": func(): g.P[0].hp = 0.0; g.P[0].respawn = 9.0,
		"pontos": func(): g.pontos_time[1] = 144})
	g.mode = "ffa"
	g.pontos_time = [0, 0]
	for m in g.P:
		m.hp = m.maxhp
		m.ghost_hp = m.maxhp
	_muda(camada, "Ascensão", problemas, {
		"relógio": func(): g.rodada_t += 1.0,
		"rodada": func(): g.rodada += 1,
		"vida": func(): g.P[3].hp *= 0.6,
		"escudo": func(): g.P[4].escudo = 50.0,
		"abate": func(): g.P[1].kills += 1,
		"pontos": func(): g.pontos_time[0] = 200,
		"evento": func(): g.evento = {"nome": "Teste"},
		"coroa": func(): g.crown = g.P[1]})
	camada.free()
	g.free()


static func _muda(camada, modo: String, problemas: Array, casos: Dictionary) -> void:
	for caso in casos:
		var antes: Array = camada.chave()
		if camada.chave() != antes:
			problemas.append("Placar (%s): antes de '%s' pede desenho novo mesmo parado" % [modo, caso])
		casos[caso].call()
		if camada.chave() == antes:
			problemas.append("Placar (%s): '%s' mudou e o desenho não seria refeito" % [modo, caso])
