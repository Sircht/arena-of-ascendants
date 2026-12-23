extends RefCounted
## Prova da telemetria de balance por herói (nucleo/telemetria_balance.gd):
## dano, morte, skill, carta e tempo vivo viram UM evento agregado por
## lutador no fim da partida — sem nome/id e sem envio por golpe.
## Também trava a fiação: os ganchos no main e o envio em telemetria.gd
## precisam existir, senão o módulo vira código morto.

const BALANCE = preload("res://nucleo/telemetria_balance.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var bal = BALANCE.new()
	bal.iniciar()
	bal.registrar_skill(0, "q")
	bal.registrar_skill(0, "q")
	bal.registrar_skill(0, "r")
	bal.registrar_skill(1, "w")
	bal.registrar_carta(0, "lamina")
	bal.registrar_carta(0, "lamina")
	bal.registrar_carta(1, "escudo")
	bal.registrar_dano(0, "q", 120.0)
	bal.registrar_dano(0, "ataque", 80.0)
	bal.registrar_dano(0, "q", -50.0)  # dano inválido não entra
	bal.registrar_dano(-1, "q", 999.0)  # sem lutador não entra
	bal.registrar_skill(0, "")  # chave vazia não entra
	var linhas := [
		{"id": 0, "cls": "valeron", "nome": "NaoPodeVazar", "bot": false, "k": 3, "d": 2, "a": 1,
			"dano": 200.0, "recebido": 150.0, "cura": 10.0, "abs": 5.0, "morto": 60.0,
			"lv": 7, "lugar": 1, "primeiro": true},
		{"id": 1, "cls": "brom", "nome": "Bot", "bot": true, "k": 1, "d": 4, "a": 0,
			"dano": 90.0, "recebido": 300.0, "cura": 0.0, "abs": 0.0, "morto": 9999.0,
			"lv": 5, "lugar": 2, "primeiro": false},
		{"id": 2, "cls": "", "bot": false},  # sem herói não vira evento
	]
	var eventos: Array = bal.montar(linhas, {"modo": "ffa", "mapa": "arena", "duracao_s": 300.0})
	if eventos.size() != 2:
		problemas.append("balance: esperava 2 eventos, veio %d" % eventos.size())
		return problemas
	var e0: Dictionary = eventos[0]
	var e1: Dictionary = eventos[1]
	if e0.get("heroi") != "valeron" or e0.get("bot") != false:
		problemas.append("balance: herói/bot do evento 0 errados: %s" % str(e0))
	if float(e0.get("tempo_vivo_s", -1.0)) != 240.0 or float(e0.get("tempo_morto_s", -1.0)) != 60.0:
		problemas.append("balance: tempo vivo/morto errados: %s" % str(e0))
	if float(e0.get("dano_causado", -1.0)) != 200.0 or float(e0.get("dano_recebido", -1.0)) != 150.0:
		problemas.append("balance: dano causado/recebido errados: %s" % str(e0))
	if int(e0.get("mortes", -1)) != 2 or int(e0.get("abates", -1)) != 3:
		problemas.append("balance: mortes/abates errados: %s" % str(e0))
	if float(e0.get("dano_por_min_vivo", -1.0)) != 50.0:
		problemas.append("balance: dano/min vivo errado: %s" % str(e0.get("dano_por_min_vivo")))
	var skills: Dictionary = e0.get("skills", {})
	if int(skills.get("q", 0)) != 2 or int(skills.get("r", 0)) != 1 or int(e0.get("skills_total", 0)) != 3:
		problemas.append("balance: usos de skill errados: %s" % str(skills))
	var cartas: Dictionary = e0.get("cartas", {})
	if int(cartas.get("lamina", 0)) != 2 or int(e0.get("cartas_total", 0)) != 2:
		problemas.append("balance: cartas erradas: %s" % str(cartas))
	var fontes: Dictionary = e0.get("dano_por_fonte", {})
	if float(fontes.get("q", -1.0)) != 120.0 or float(fontes.get("ataque", -1.0)) != 80.0:
		problemas.append("balance: dano por fonte errado: %s" % str(fontes))
	if e0.get("vitoria") != true or e1.get("vitoria") != false:
		problemas.append("balance: vitória errada")
	# tempo morto maior que a partida é limitado (tempo vivo nunca negativo)
	if float(e1.get("tempo_vivo_s", -1.0)) != 0.0 or float(e1.get("dano_por_min_vivo", -1.0)) != 0.0:
		problemas.append("balance: tempo vivo deveria travar em 0: %s" % str(e1))
	# privacidade: nenhum campo de identidade pode ir no evento
	for e in eventos:
		for proibido in ["nome", "id", "acc_name", "conta"]:
			if (e as Dictionary).has(proibido):
				problemas.append("balance: campo proibido '%s' no evento" % proibido)
		if str(e).contains("NaoPodeVazar"):
			problemas.append("balance: nome do jogador vazou no evento")
	# iniciar() zera os contadores da partida anterior
	bal.iniciar()
	var limpos: Array = bal.montar(linhas, {"modo": "ffa", "mapa": "arena", "duracao_s": 300.0})
	if int((limpos[0] as Dictionary).get("skills_total", -1)) != 0:
		problemas.append("balance: iniciar() não zerou as skills")
	# fiação: sem estes ganchos o módulo não recebe nada em partida real
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	for gancho in ["telemetria_balance.gd", "tel_balance.iniciar()", "registrar_skill",
			"registrar_carta", "registrar_dano", "TEL.balance("]:
		if not main_src.contains(gancho):
			problemas.append("balance: main.gd sem o gancho '%s'" % gancho)
	var tel_src := FileAccess.get_file_as_string("res://nucleo/telemetria.gd")
	if not tel_src.contains("balance_heroi"):
		problemas.append("balance: telemetria.gd não envia o evento balance_heroi")
	return problemas
