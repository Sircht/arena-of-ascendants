extends RefCounted
# Sala personalizada: vagas, bots, pronto de todos (sem forçar), redimensionar e validação.


static func rodar(g) -> Array:
	var SALA = load("res://rede/sala_personalizada.gd")
	var VAL = load("res://rede/validacao.gd")
	var problemas: Array = []

	var cfg: Dictionary = SALA.padrao("Christopher")
	if cfg["modo"] != "ascensao" or int(cfg["tamanho"]) != 1 or not bool(cfg["draft"]):
		problemas.append("padrão da sala deveria ser Ascensão 1v1 com draft ligado")
	if str(cfg["codigo"]).length() != 6:
		problemas.append("código de convite deveria ter 6 caracteres")
	var limpa: Dictionary = SALA.limpar_cfg({"modo": "xpto", "tamanho": 9, "mapa": "narnia", "draft": false}, ["arena"], cfg)
	if limpa["modo"] != "ascensao" or int(limpa["tamanho"]) != 1 or limpa["mapa"] != "":
		problemas.append("configuração inválida deveria cair no padrão seguro: %s" % str(limpa))

	# 1v1 sem bots: dois humanos, pronto dos dois (dono incluso) libera, sem forçar
	var vagas: Array = SALA.vagas_novas(1)
	vagas[0] = {"tipo": "humano", "peer": 1}
	vagas[1] = {"tipo": "humano", "peer": 42}
	var jogs := {1: {"n": "Christopher", "pronto": false}, 42: {"n": "Amigo", "pronto": true}}
	var motivo: String = SALA.motivo_nao_iniciar(cfg, vagas, jogs, [1, 42])
	if not motivo.contains("Christopher"):
		problemas.append("iniciar sem o dono pronto deveria travar nomeando o dono: " + motivo)
	jogs[1]["pronto"] = true
	jogs[42]["pronto"] = false
	motivo = SALA.motivo_nao_iniciar(cfg, vagas, jogs, [1, 42])
	if not motivo.contains("Amigo"):
		problemas.append("iniciar sem o amigo pronto deveria travar nomeando o amigo: " + motivo)
	jogs[42]["pronto"] = true
	if SALA.motivo_nao_iniciar(cfg, vagas, jogs, [1, 42]) != "":
		problemas.append("1v1 sem bots com os dois prontos deveria poder iniciar")
	if SALA.contar(vagas, "bot") != 0:
		problemas.append("1v1 sem bots não deveria ganhar bot escondido")

	# time vazio trava mesmo com todos prontos
	vagas[1] = {"tipo": "vazia"}
	motivo = SALA.motivo_nao_iniciar(cfg, vagas, jogs, [1])
	if not motivo.contains("vermelho"):
		problemas.append("time vermelho vazio deveria travar o início: " + motivo)
	# bot configurado completa o lado e não precisa dar pronto
	vagas[1] = {"tipo": "bot", "dif": 2, "nome_bot": "Bot Teste"}
	if SALA.motivo_nao_iniciar(cfg, vagas, jogs, [1]) != "":
		problemas.append("dono pronto contra bot configurado deveria poder iniciar")

	# redimensionar preserva quem cabe e recusa quando não cabe todo mundo
	var vagas3: Array = SALA.vagas_novas(3)
	vagas3[0] = {"tipo": "humano", "peer": 1}
	vagas3[5] = {"tipo": "humano", "peer": 42}
	var vagas1: Array = SALA.redimensionar(vagas3, 3, 1)
	if vagas1.size() != 2 or SALA.vaga_do_peer(vagas1, 1) < 0 or SALA.vaga_do_peer(vagas1, 42) < 0:
		problemas.append("reduzir para 1v1 deveria manter os dois humanos: %s" % str(vagas1))
	vagas3[1] = {"tipo": "humano", "peer": 43}
	if not SALA.redimensionar(vagas3, 3, 1).is_empty():
		problemas.append("reduzir sem caber todo mundo deveria recusar")

	# validação da ação do convidado e senha
	if VAL.limpar_acao_sala("pronto", true).get("pronto") != true or not VAL.limpar_acao_sala("pronto", "sim").is_empty():
		problemas.append("ação pronto só aceita booleano")
	if int(VAL.limpar_acao_sala("vaga", 3).get("vaga", -1)) != 3 or not VAL.limpar_acao_sala("vaga", 99).is_empty():
		problemas.append("ação vaga só aceita vaga de 0 a 5")
	if not VAL.limpar_acao_sala("expulsar", 1).is_empty() or not VAL.limpar_acao_sala("cfg", {}).is_empty():
		problemas.append("convidado não pode expulsar nem mudar a configuração")
	if str(VAL.limpar_senha("abc123")).length() != 6 or str(VAL.limpar_senha("x".repeat(99))).length() > 24:
		problemas.append("senha deveria ser limpa com limite de tamanho")

	# herói não se escolhe na sala: a tela não tem seta de herói e o fluxo é seleção depois
	var tela := FileAccess.get_file_as_string("res://interface/ui_lan.gd")
	if tela.contains("my_cls =") or tela.contains("host_set_hero"):
		problemas.append("a sala não pode deixar escolher herói dentro dela")
	var rede := FileAccess.get_file_as_string("res://rede/net.gd")
	if not rede.contains("motivo_nao_iniciar") or rede.contains("while roster.size() < ASCENSAO_LUTADORES"):
		problemas.append("iniciar deveria exigir pronto de todos e não completar com bot escondido")
	# preset 1v1 SEM BOTS: espera humano, bot na vaga trava, dois humanos prontos libera
	var cfg_sb: Dictionary = SALA.limpar_cfg({"modo": "ascensao", "tamanho": 1, "sem_bots": true}, [], cfg)
	if not bool(cfg_sb.get("sem_bots", false)):
		problemas.append("sem_bots deveria passar pela limpeza da configuração")
	var vagas_sb: Array = SALA.vagas_novas(1)
	vagas_sb[0] = {"tipo": "humano", "peer": 1}
	motivo = SALA.motivo_nao_iniciar(cfg_sb, vagas_sb, jogs, [1])
	if not motivo.contains("esperando oponente humano"):
		problemas.append("1v1 sem bots sozinho deveria esperar oponente humano: " + motivo)
	vagas_sb[1] = {"tipo": "bot", "dif": 1, "nome_bot": "Bot Teste"}
	motivo = SALA.motivo_nao_iniciar(cfg_sb, vagas_sb, jogs, [1])
	if not motivo.contains("Sem bots"):
		problemas.append("1v1 sem bots com bot na vaga deveria travar: " + motivo)
	vagas_sb[1] = {"tipo": "humano", "peer": 42}
	if SALA.motivo_nao_iniciar(cfg_sb, vagas_sb, jogs, [1, 42]) != "":
		problemas.append("1v1 sem bots com dois humanos prontos deveria poder iniciar")
	if not tela.contains("SEM BOTS"):
		problemas.append("toggle SEM BOTS fora da tela da sala")
	# sala nova: pública, troca livre, exibir personagens e preset passam pela limpeza
	var cfg_nova: Dictionary = SALA.limpar_cfg({"publica": false, "troca_livre": false,
		"exibir_personagens": false, "preset": "competitivo"}, [], cfg)
	if bool(cfg_nova.get("publica", true)) or bool(cfg_nova.get("troca_livre", true)) or bool(cfg_nova.get("exibir_personagens", true)):
		problemas.append("toggles novos da sala deveriam passar pela limpeza: %s" % str(cfg_nova))
	if str(cfg_nova.get("preset", "")) != "competitivo":
		problemas.append("preset válido deveria passar pela limpeza")
	if str(SALA.limpar_cfg({"preset": "xpto"}, [], cfg).get("preset", "padrao")) != "padrao":
		problemas.append("preset inválido deveria cair no padrão")
	var mud: Dictionary = SALA.mudancas_preset("duelo")
	if int(mud.get("tamanho", 0)) != 1 or not bool(mud.get("sem_bots", false)):
		problemas.append("preset duelo deveria ser 1v1 sem bots: %s" % str(mud))
	if not SALA.mudancas_preset("xpto").is_empty():
		problemas.append("preset desconhecido não deveria mudar nada")
	if SALA.resumo(cfg_nova).size() < 6:
		problemas.append("resumo das configurações deveria ter as linhas do painel")
	for trecho in ["CÓDIGO DA SALA", "CONVIDAR AMIGO", "TAMANHO MÁXIMO DO LOBBY",
			"MUDANÇA DE TIME LIVRE", "EXIBIR PERSONAGENS", "PERSONAGENS ALEATÓRIOS", "PRESET: "]:
		if not tela.contains(trecho):
			problemas.append("sala nova sem o trecho: " + trecho)
	return problemas
