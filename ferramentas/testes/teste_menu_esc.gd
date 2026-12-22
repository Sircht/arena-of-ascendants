extends RefCounted
# Menu do ESC: fechar jogo sempre confirma, cancelar volta ao menu, fora da partida sem sair da partida.

const UIPA := preload("res://interface/ui_pause.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var estado: String = sim.state
	var modo: String = sim.mode
	sim.state = "play"
	sim.mode = "1x1"
	sim.pause_open = true
	sim.pause_page = "main"
	var rotulos: Array = []
	for b in UIPA.buttons(sim):
		rotulos.append(b[2])
	for esperado in ["CONTINUAR", "CONFIGURAÇÕES", "SAIR DA PARTIDA", "FECHAR JOGO"]:
		if esperado not in rotulos:
			problemas.append("Menu ESC: falta %s na partida" % esperado)
	UIPA.press(sim, "quit")
	if sim.pause_page != "confirm_quit" or not sim.pause_open:
		problemas.append("Menu ESC: fechar jogo não pediu confirmação")
	var botoes: Array = UIPA.buttons(sim)
	if botoes[0][1] != "back" or botoes[0][2] != "CANCELAR":
		problemas.append("Menu ESC: cancelar não é o primeiro botão da confirmação")
	UIPA.press(sim, "back")
	if sim.pause_page != "main" or not sim.pause_open:
		problemas.append("Menu ESC: cancelar não voltou ao menu")
	UIPA.press(sim, "quit")
	UIPA.key(sim, KEY_ESCAPE)
	if sim.pause_page != "main" or not sim.pause_open:
		problemas.append("Menu ESC: ESC na confirmação não voltou ao menu")
	sim.state = "hub"
	rotulos.clear()
	for b in UIPA.buttons(sim, "main"):
		rotulos.append(b[2])
	if "SAIR DA PARTIDA" in rotulos or "FECHAR JOGO" not in rotulos:
		problemas.append("Menu ESC: lobby devia ter fechar jogo e não sair da partida")
	sim.state = estado
	sim.mode = modo
	sim.pause_open = false
	sim.pause_page = "main"
	return problemas
