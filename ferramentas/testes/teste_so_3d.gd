extends RefCounted
# Só modo 3D (decisão do Christopher em 15/12/2026): jogador não vê nem entra
# no 2D. Hub e seleção só oferecem 1x1, 3x3 e Ascensão, todos na cena 3D, e
# nenhum caminho de interface desliga o modo3d. Devolve lista de problemas.


static func rodar(sim) -> Array:
	var problemas: Array = []
	if not sim.modo3d:
		problemas.append("Só 3D: modo3d deveria nascer ligado")
	var hub := FileAccess.get_file_as_string("res://interface/ui_hub.gd")
	var sel := FileAccess.get_file_as_string("res://interface/ui_select.gd")
	var rede := FileAccess.get_file_as_string("res://rede/net.gd")
	for nome in ["hub", "seleção", "rede"]:
		var texto: String = {"hub": hub, "seleção": sel, "rede": rede}[nome]
		if "modo3d = false" in texto:
			problemas.append("Só 3D: %s ainda desliga o modo3d" % nome)
	if '"CAOS"' in hub or '"CAOS"' in sel:
		problemas.append("Só 3D: botão CAOS 2D ainda aparece, Caos é a Ascensão")
	if "go_training" in hub or "UIE.open" in hub:
		problemas.append("Só 3D: treino ou editor 2D ainda acessível pelo hub")
	if not 'if not render3d and not headless:' in FileAccess.get_file_as_string("res://main.gd"):
		problemas.append("Só 3D: begin() não roteia toda partida para a cena 3D")
	return problemas
