extends RefCounted
# Sala personalizada: vagas, bots, pronto de todos (sem forçar), redimensionar e validação.


static func rodar(g) -> Array:
	var SALA = load("res://rede/sala_personalizada.gd")
	var VAL = load("res://rede/validacao.gd")
	var problemas: Array = []

	var cfg: Dictionary = SALA.padrao("Christopher")
	if cfg["modo"] != "ascensao" or int(cfg["capacidade"]) != 2 or not bool(cfg["draft"]):
		problemas.append("padrão da sala deveria ser Ascensão com capacidade 2 e draft ligado")
	if SALA.meta_padrao() != 1300 or int(cfg.get("meta_pontos", 0)) != SALA.meta_padrao():
		problemas.append("meta padrão da sala deveria vir da fonte única e permanecer em 1300")
	if SALA.dados().get("padrao", {}).has("meta_pontos"):
		problemas.append("data/sala_personalizada.json não deveria duplicar a meta padrão")
	var cfg_meta_override: Dictionary = SALA.limpar_cfg({"meta_pontos": 1500}, [], cfg)
	if int(cfg_meta_override.get("meta_pontos", 0)) != 1500:
		problemas.append("override explícito da sala deveria continuar vencendo")
	if int(SALA.limpar_cfg({}, [], cfg).get("meta_pontos", 0)) != SALA.meta_padrao():
		problemas.append("sala sem override deveria usar a meta da fonte única")
	if str(cfg["codigo"]).length() != 6:
		problemas.append("código de convite deveria ter 6 caracteres")
	var limpa: Dictionary = SALA.limpar_cfg({"modo": "xpto", "capacidade": 99, "mapa": "narnia", "draft": false}, ["arena"], cfg)
	if limpa["modo"] != "ascensao" or int(limpa["capacidade"]) != 10 or limpa["mapa"] != "":
		problemas.append("configuração inválida deveria cair no limite seguro: %s" % str(limpa))
	if int(SALA.limpar_cfg({"capacidade": 1}, [], cfg)["capacidade"]) != 2:
		problemas.append("capacidade abaixo do mínimo deveria subir para 2")

	# 1v1 sem bots: dois humanos, pronto dos dois (dono incluso) libera, sem forçar
	var vagas: Array = SALA.vagas_novas(2)
	vagas[0] = {"tipo": "humano", "peer": 1, "cor": 0}
	vagas[1] = {"tipo": "humano", "peer": 42, "cor": 1}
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

	# sozinho trava mesmo pronto
	vagas[1] = {"tipo": "vazia", "cor": 1}
	motivo = SALA.motivo_nao_iniciar(cfg, vagas, jogs, [1])
	if not motivo.contains("pelo menos 2"):
		problemas.append("sala com um só deveria travar o início: " + motivo)
	# bot configurado completa o lado e não precisa dar pronto
	vagas[1] = {"tipo": "bot", "dif": 2, "nome_bot": "Bot Teste", "cor": 1}
	if SALA.motivo_nao_iniciar(cfg, vagas, jogs, [1]) != "":
		problemas.append("dono pronto contra bot configurado deveria poder iniciar")

	# redimensionar preserva quem cabe e recusa quando não cabe todo mundo
	var vagas3: Array = SALA.vagas_novas(6)
	vagas3[0] = {"tipo": "humano", "peer": 1, "cor": 0}
	vagas3[5] = {"tipo": "humano", "peer": 42, "cor": 1}
	var vagas1: Array = SALA.redimensionar_capacidade(vagas3, 2)
	if vagas1.size() != 2 or SALA.vaga_do_peer(vagas1, 1) < 0 or SALA.vaga_do_peer(vagas1, 42) < 0:
		problemas.append("reduzir para 1v1 deveria manter os dois humanos: %s" % str(vagas1))
	vagas3[1] = {"tipo": "humano", "peer": 43, "cor": 0}
	if not SALA.redimensionar_capacidade(vagas3, 2).is_empty():
		problemas.append("reduzir sem caber todo mundo deveria recusar")

	# validação da ação do convidado e senha
	if VAL.limpar_acao_sala("pronto", true).get("pronto") != true or not VAL.limpar_acao_sala("pronto", "sim").is_empty():
		problemas.append("ação pronto só aceita booleano")
	if int(VAL.limpar_acao_sala("vaga", 9).get("vaga", -1)) != 9 or not VAL.limpar_acao_sala("vaga", 99).is_empty():
		problemas.append("ação vaga só aceita vaga de 0 a 9")
	var pedido_cor: Dictionary = VAL.limpar_acao_sala("cor", [2, 5])
	if int(pedido_cor.get("vaga", -1)) != 2 or int(pedido_cor.get("cor", -1)) != 5:
		problemas.append("ação cor deveria aceitar vaga e cor válidas: %s" % str(pedido_cor))
	if not VAL.limpar_acao_sala("cor", [0, 99]).is_empty() or not VAL.limpar_acao_sala("cor", "azul").is_empty():
		problemas.append("ação cor deveria recusar cor fora da paleta e formato errado")
	if not VAL.limpar_acao_sala("expulsar", 1).is_empty() or not VAL.limpar_acao_sala("cfg", {}).is_empty():
		problemas.append("convidado não pode expulsar nem mudar a configuração")
	if str(VAL.limpar_senha("abc123")).length() != 6 or str(VAL.limpar_senha("x".repeat(99))).length() > 24:
		problemas.append("senha deveria ser limpa com limite de tamanho")

	# herói não se escolhe na sala: a tela não tem seta de herói e o fluxo é seleção depois
	var tela := FileAccess.get_file_as_string("res://interface/ui_lan.gd")
	if tela.contains("my_cls =") or tela.contains("host_set_hero"):
		problemas.append("a sala não pode deixar escolher herói dentro dela")
	var rede := FileAccess.get_file_as_string("res://rede/net.gd")
	if not rede.contains('sala_cfg.get("meta_pontos", SALA.meta_padrao())'):
		problemas.append("fallback de meta da rede deveria ler a fonte única")
	if not rede.contains("motivo_nao_iniciar") or rede.contains("while roster.size() < ASCENSAO_LUTADORES"):
		problemas.append("iniciar deveria exigir pronto de todos e não completar com bot escondido")
	# preset 1v1 SEM BOTS: espera humano, bot na vaga trava, dois humanos prontos libera
	var cfg_sb: Dictionary = SALA.limpar_cfg({"modo": "ascensao", "capacidade": 2, "sem_bots": true}, [], cfg)
	if not bool(cfg_sb.get("sem_bots", false)):
		problemas.append("sem_bots deveria passar pela limpeza da configuração")
	var vagas_sb: Array = SALA.vagas_novas(2)
	vagas_sb[0] = {"tipo": "humano", "peer": 1, "cor": 0}
	motivo = SALA.motivo_nao_iniciar(cfg_sb, vagas_sb, jogs, [1])
	if not motivo.contains("pelo menos 2"):
		problemas.append("1v1 sem bots sozinho deveria esperar oponente: " + motivo)
	vagas_sb[1] = {"tipo": "bot", "dif": 1, "nome_bot": "Bot Teste", "cor": 1}
	motivo = SALA.motivo_nao_iniciar(cfg_sb, vagas_sb, jogs, [1])
	if not motivo.contains("Sem bots"):
		problemas.append("1v1 sem bots com bot na vaga deveria travar: " + motivo)
	vagas_sb[1] = {"tipo": "humano", "peer": 42, "cor": 1}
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
	if int(mud.get("capacidade", 0)) != 2 or not bool(mud.get("sem_bots", false)):
		problemas.append("preset duelo deveria ser 1v1 sem bots: %s" % str(mud))
	if not SALA.mudancas_preset("xpto").is_empty():
		problemas.append("preset desconhecido não deveria mudar nada")
	if SALA.resumo(cfg_nova).size() < 6:
		problemas.append("resumo das configurações deveria ter as linhas do painel")
	for trecho in ["CÓDIGO DA SALA", "CONVIDAR AMIGO", "CAPACIDADE DA SALA",
			"MUDANÇA DE EQUIPE LIVRE", "EXIBIR PERSONAGENS", "PERSONAGENS ALEATÓRIOS", "PRESET: ",
			"cor_no_ponto", "host_pintar_vaga", "sala_pintar_minha_vaga",
			"seta_cor_no_ponto", "seta_cor_rect"]:
		if not tela.contains(trecho):
			problemas.append("sala nova sem o trecho: " + trecho)

	# cores dos times e eventos: dono escolhe, servidor valida, inválido mantém
	var cfg_cor: Dictionary = SALA.limpar_cfg({"cores_time": ["roxo", "dourado"],
		"eventos": {"meteoro": false, "bau": "sim", "xpto": false}}, [], cfg)
	if cfg_cor.get("cores_time") != ["roxo", "dourado"]:
		problemas.append("cor de time válida deveria passar: %s" % str(cfg_cor.get("cores_time")))
	if SALA.evento_ligado(cfg_cor, "meteoro") or not SALA.evento_ligado(cfg_cor, "bau") or not SALA.evento_ligado(cfg_cor, "buffs"):
		problemas.append("evento desligado só com booleano, o resto fica ligado: %s" % str(cfg_cor.get("eventos")))
	var cfg_cor_ruim: Dictionary = SALA.limpar_cfg({"cores_time": ["roxo", "roxo"]}, [], cfg_cor)
	if cfg_cor_ruim.get("cores_time") != ["roxo", "dourado"]:
		problemas.append("dois times com a mesma cor deveria manter a anterior")
	if SALA.limpar_cfg({"cores_time": ["neon", "azul"]}, [], cfg_cor).get("cores_time") != ["roxo", "dourado"]:
		problemas.append("cor desconhecida deveria manter a anterior")
	if SALA.nome_cor_time(cfg_cor, 0) != "Roxo" or SALA.nome_cor_time(cfg_cor, 1) != "Dourado":
		problemas.append("nome da cor do time deveria sair do arquivo de dados")
	var vagas_cor: Array = SALA.vagas_novas(1)
	vagas_cor[0] = {"tipo": "humano", "peer": 1}
	if not SALA.motivo_nao_iniciar(cfg_cor, vagas_cor, jogs, [1]).contains("dourado"):
		problemas.append("time vazio deveria ser nomeado pela cor escolhida")
	if bool(SALA.mudancas_preset("competitivo").get("eventos", {}).get("meteoro", true)):
		problemas.append("preset competitivo deveria desligar os eventos")
	# hub e sala limpos: configuracoes em abinha fechada, cor por setinha com
	# nome do time sem bolinhas, card da pessoa sem arte de heroi
	for trecho in ["EVENTOS DA PARTIDA", "METEOROS", "BAÚ DE CARTAS", "BUFFS DO MAPA",
			"COR DE CADA EQUIPE", "config_aberta := false", "CONFIGURAÇÕES",
			"cor_time_seta_rect", "TIME %d", "rotulo_time", "card do jogador",
			"avatar_moldura"]:
		if not tela.contains(trecho):
			problemas.append("sala sem o trecho: " + trecho)
	if tela.contains("COR DOS TIMES"):
		problemas.append("titulo antigo COR DOS TIMES voltou, vale COR DE CADA EQUIPE")
	# botão aleatório tem que inverter o draft (bug de 15/12: clicava e nada mudava)
	if not tela.contains('{"draft": not bool(cfg.get("draft", true))}'):
		problemas.append("toggle PERSONAGENS ALEATÓRIOS deveria inverter o draft ao clicar")
	var cartas := FileAccess.get_file_as_string("res://nucleo/cartas.gd")
	if not cartas.contains('evento_ligado("meteoro")') or not cartas.contains('evento_ligado("bau")'):
		problemas.append("meteoro e baú deveriam respeitar o evento desligado na sala")
	# formato livre por cor: 3x3x3, mesma cor mesma equipe, qualquer combinação
	var cfg9: Dictionary = SALA.limpar_cfg({"modo": "caos", "capacidade": 9}, [], cfg)
	var vagas9: Array = SALA.vagas_novas(9)
	for i in range(9):
		vagas9[i] = {"tipo": "bot" if i > 0 else "humano", "peer": 1 if i == 0 else 0,
			"dif": 1, "nome_bot": "Bot %d" % i, "cor": i / 3}
	if SALA.formato_texto(vagas9) != "3x3x3":
		problemas.append("formato 3x3x3 deveria sair das cores: " + SALA.formato_texto(vagas9))
	var eq9: Dictionary = SALA.equipes(vagas9)
	if eq9.size() != 3 or eq9[0].size() != 3 or eq9[1].size() != 3 or eq9[2].size() != 3:
		problemas.append("mesma cor deveria ser mesma equipe em 3x3x3: %s" % str(eq9))
	if SALA.motivo_nao_iniciar(cfg9, vagas9, {1: {"n": "Christopher", "pronto": true}}, [1]) != "":
		problemas.append("3x3x3 com dono pronto deveria poder iniciar")
	# 2x1x3 e 2x2x2 pela mesma regra
	var vagas213: Array = SALA.vagas_novas(6)
	var cores213 := [0, 0, 1, 2, 2, 2]
	for i in range(6):
		vagas213[i] = {"tipo": "bot", "peer": 0, "dif": 1, "nome_bot": "Bot", "cor": cores213[i]}
	if SALA.formato_texto(vagas213) != "2x1x3":
		problemas.append("formato 2x1x3 deveria sair das cores: " + SALA.formato_texto(vagas213))
	# todo mundo na mesma cor trava, com a dica de clicar na cor
	for i in range(6):
		vagas213[i]["cor"] = 4
	motivo = SALA.motivo_nao_iniciar(SALA.limpar_cfg({"capacidade": 6}, [], cfg), vagas213,
		{1: {"n": "Christopher", "pronto": true}}, [1])
	if not motivo.contains("mesma cor"):
		problemas.append("todos na mesma cor deveria travar: " + motivo)
	# todos contra todos é cada um com cor única, preset aplica cores únicas
	var vagas_ffa: Array = SALA.aplicar_cores(SALA.vagas_novas(6), "unicas")
	for i in range(6):
		vagas_ffa[i]["tipo"] = "bot"
	if not SALA.todos_contra_todos(vagas_ffa) or SALA.formato_texto(vagas_ffa) != "1x1x1x1x1x1":
		problemas.append("cores únicas deveria ser todos contra todos: " + SALA.formato_texto(vagas_ffa))
	var preset_ffa: Dictionary = SALA.mudancas_preset("todos_contra_todos")
	if str(preset_ffa.get("cores", "")) != "unicas" or int(preset_ffa.get("capacidade", 0)) != 6:
		problemas.append("preset todos contra todos errado: %s" % str(preset_ffa))
	# cores diferentes de verdade na paleta
	var cores_vistas := {}
	for c in range(SALA.total_cores()):
		cores_vistas[SALA.cor_equipe(c).to_html()] = true
	if cores_vistas.size() != SALA.total_cores():
		problemas.append("paleta de cores de equipe tem cor repetida")
	# spawn por cor: equipes longe uma da outra, membros da mesma cor juntos
	var spawns := []
	for i in range(16):
		var ang := TAU * float(i) / 16.0
		spawns.append(Vector2(cos(ang), sin(ang)) * 700.0)
	var centro := Vector2.ZERO
	var base0: Vector2 = SALA.ponto_spawn_equipe(spawns, centro, 0, 3, 1, 3)
	var base1: Vector2 = SALA.ponto_spawn_equipe(spawns, centro, 1, 3, 1, 3)
	var base2: Vector2 = SALA.ponto_spawn_equipe(spawns, centro, 2, 3, 1, 3)
	if base0.distance_to(base1) < 600.0 or base1.distance_to(base2) < 600.0 or base0.distance_to(base2) < 600.0:
		problemas.append("spawn por cor deveria espalhar as 3 equipes: %s %s %s" % [base0, base1, base2])
	var membro0: Vector2 = SALA.ponto_spawn_equipe(spawns, centro, 0, 3, 0, 3)
	var membro2: Vector2 = SALA.ponto_spawn_equipe(spawns, centro, 0, 3, 2, 3)
	if membro0.distance_to(membro2) > 120.0:
		problemas.append("membros da mesma cor deveriam nascer juntos: %s %s" % [membro0, membro2])
	# rede: cor da vaga vira time do lutador e placar por cor
	if not rede.contains("host_pintar_vaga") or not rede.contains("equipes_partida"):
		problemas.append("rede deveria pintar vaga e montar equipes por cor")
	return problemas
