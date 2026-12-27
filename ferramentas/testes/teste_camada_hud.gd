extends RefCounted
# Painel fixo da luta (interface/camada_hud.gd): tudo que a barra de skills e o minimapa leem do jogo precisa
# existir na camada. Segue as chamadas a partir das duas funções de desenho e confere cada "g.alguma_coisa".

const CAMADA := preload("res://interface/camada_hud.gd")
const FONTES := {"UI": "res://interface/ui.gd", "MINIMAPA": "res://interface/minimapa.gd", "HUD_RUNAS": "res://interface/hud_runas.gd",
	"STATUS": "res://interface/status_personagem.gd", "uic": "res://interface/ui_cards.gd"}
# explicações do mouse: com o mouse na barra o desenho sai pelo jogo (main.gd, _painel_na_camada)
const SO_COM_MOUSE := ["skill_tip", "forma_tip", "pocao_tip", "status_tip", "renascer_tip"]


static func rodar(principal) -> Array:
	var problemas: Array = []
	var funcoes := {}
	for nome in FONTES:
		funcoes[nome] = _separar(FileAccess.get_file_as_string(FONTES[nome]))
	var camada = CAMADA.new()
	var campos := {}
	for c in camada.get_property_list():
		campos[c["name"]] = true
	campos.merge((camada.get_script() as Script).get_script_constant_map())
	var usa := RegEx.create_from_string("\\bg\\.([A-Za-z_]\\w*)(\\(?)")
	var chama := RegEx.create_from_string("(?:\\b([A-Za-z_]\\w*)\\.)?\\b([A-Za-z_]\\w*)\\(")
	var fila := [["UI", "hud"], ["MINIMAPA", "desenhar"]]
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
				problemas.append("Painel da luta: %s usa g.%s, que falta em interface/camada_hud.gd" % [chave, nome])
		for r in chama.search_all(corpo):
			var de := r.get_string(1)
			fila.append([de if FONTES.has(de) else par[0], r.get_string(2)])
	camada.free()
	if vistas.size() < 20:
		problemas.append("Painel da luta: a conferência só achou %d funções de desenho" % vistas.size())
	_quando_vale(principal, problemas)
	return problemas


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
