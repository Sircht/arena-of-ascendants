extends RefCounted
# Ascensão 1v1 sem bots: exatamente 2 humanos, herói único, sala anuncia max 2.
# A Ascensão normal continua completando vagas com bots (regra em rede/net.gd).


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var net = load("res://rede/net.gd").new()
	net.lobby_mode = "ascensao1v1"
	net.players = {1: {"n": "A", "cls": "war", "team": 0}}
	net.order = [1]
	if net.can_start() == "":
		problemas.append("Ascensão 1v1: começou sozinho, sem esperar oponente humano")
	net.players[2] = {"n": "B", "cls": "war", "team": 1}
	net.order = [1, 2]
	if net.can_start() == "":
		problemas.append("Ascensão 1v1: aceitou o mesmo herói dos dois lados")
	net.players[2]["cls"] = "arc"
	if net.can_start() != "":
		problemas.append("Ascensão 1v1: 2 humanos com heróis diferentes não podem começar: " + net.can_start())
	if int(net.cfg_modo("ascensao1v1").get("jogadores_max", 0)) != 2:
		problemas.append("Ascensão 1v1: data/modos_rede.json sem jogadores_max 2")
	if int(net.cfg_modo("ascensao1v1").get("bots_ate", -1)) != 0:
		problemas.append("Ascensão 1v1: data/modos_rede.json devia ter bots_ate 0")
	if int(net.cfg_modo("ascensao").get("bots_ate", 0)) != 6:
		problemas.append("Ascensão normal perdeu o completar com bots até 6")
	var lan = load("res://interface/ui_lan.gd")
	if not "ascensao1v1" in lan.MODOS:
		problemas.append("Ascensão 1v1: botão do modo fora da tela da sala")
	net.free()
	print("   ascensão 1v1 sem bots: ok = %s" % str(problemas.is_empty()))
	return problemas
