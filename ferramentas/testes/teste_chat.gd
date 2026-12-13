extends RefCounted
# Testes do chat com abas (rede/chat.gd), sem rede e sem tela.
# Confere: equipe não vaza para o outro time, sussurro só chega em 2 pessoas, convidado não fala
# como sistema/combate, antispam (balde, repetida, silêncio que dobra), filtro com disfarce,
# grito e kkkk, histórico de quem entra sem segredo dos outros. Devolve a lista de problemas.

const CHAT := preload("res://rede/chat.gd")
const UICHAT := preload("res://interface/ui_chat.gd")


static func rodar(sim = null) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Chat: " + s)
	var J := {1: {"n": "Host", "team": 0}, 2: {"n": "Ana", "team": 0}, 3: {"n": "Bia", "team": 1}, 4: {"n": "Caio", "team": 1}}
	var c = CHAT.new()
	var t := 0.0
	# canais e roteamento
	var r: Dictionary = c.receber(2, "geral", "oi", "", J, t)
	if not r.ok or r.para.size() != 4:
		falha.call("geral não foi para os 4")
	t += 3.0
	r = c.receber(2, "equipe", "vai pela esquerda", "", J, t)
	if not r.ok or 3 in r.para or 4 in r.para or not (1 in r.para):
		falha.call("equipe vazou para o outro time: %s" % [r.get("para")])
	t += 3.0
	r = c.receber(3, "sussurro", "psiu", "ana", J, t)
	if not r.ok or r.para.size() != 2 or not (2 in r.para and 3 in r.para):
		falha.call("sussurro não foi só para Bia e Ana")
	if r.ok and r.msg.has("para"):
		falha.call("mensagem pública carrega a lista de destinatários")
	t += 3.0
	r = c.receber(3, "sussurro", "psiu", "Ninguem", J, t)
	if r.ok or r.erro == "":
		falha.call("sussurro para nome inexistente não avisou o remetente")
	for canal in ["sistema", "combate", "admin", 7, null]:
		t += 3.0
		if c.receber(2, canal, "fingindo", "", J, t).ok:
			falha.call("convidado falou no canal %s" % [canal])
	if c.receber(99, "geral", "estranho", "", J, t).ok:
		falha.call("peer desconhecido falou")
	# limite e caracteres de controle
	t += 3.0
	r = c.receber(4, "geral", "a b".repeat(80) + "\n" + char(1) + "x", "", J, t)
	if r.ok and (r.msg.x.length() > int(c.num("limite_caracteres", 100)) or "\n" in r.msg.x):
		falha.call("passou do limite ou com quebra de linha")
	# antispam: balde de 5
	var c2 = CHAT.new()
	var ok := 0
	for i in 8:
		if c2.receber(2, "geral", "msg %d" % i, "", J, 100.0 + i * 0.1).ok:
			ok += 1
	if ok != 5:
		falha.call("balde deixou %d mensagens seguidas (esperado 5)" % ok)
	# 3 infrações = silêncio de 30 s, depois volta e o próximo dobra
	if c2.receber(2, "geral", "de novo", "", J, 101.0).ok:
		falha.call("silêncio automático não entrou")
	if c2.receber(2, "geral", "ainda calado", "", J, 125.0).ok:
		falha.call("silêncio acabou antes de 30 s")
	if not c2.receber(2, "geral", "voltei", "", J, 140.0).ok:
		falha.call("silêncio não acabou depois de 30 s")
	if float(c2._silencio_s.get(2, 0.0)) != 60.0:
		falha.call("próximo silêncio não dobrou para 60 s")
	# repetida
	var c3 = CHAT.new()
	c3.receber(2, "geral", "GG", "", J, 0.0)
	if c3.receber(2, "geral", "g g", "", J, 3.0).ok and c3.receber(2, "geral", "gg!!", "", J, 6.0).ok:
		pass
	if c3.receber(2, "geral", "gg", "", J, 9.0).ok:
		falha.call("mensagem repetida (normalizada) passou")
	if not c3.receber(2, "geral", "gg", "", J, 30.0).ok:
		falha.call("repetida continuou bloqueada depois da janela")
	# filtro, grito e repetição
	var f := CHAT.new()
	for s in ["p0rr4 de lag", "que M3RD@", "m e r d a", "Caralhooo", "f.u.c.k"]:
		var o: String = f.filtrar(s)
		if CHAT._tem_raiz(CHAT.normalizar(o.replace("*", "")), [CHAT.normalizar("porra"), "merda", "caralho", "fuck"]):
			falha.call("filtro deixou passar \"%s\" -> \"%s\"" % [s, o])
	for s in ["boa partida", "computador", "vou pegar o baú", "Saint mandou bem"]:
		if f.filtrar(s) != s:
			falha.call("filtro estragou texto limpo \"%s\" -> \"%s\"" % [s, f.filtrar(s)])
	if f.arrumar("kkkkkkkkkkk") != "kkkk":
		falha.call("repetição de letras não foi cortada")
	if f.arrumar("VOCES SAO MUITO RUINS") != "voces sao muito ruins":
		falha.call("grito não virou minúscula")
	if f.arrumar("GG WP") != "GG WP":
		falha.call("sigla curta virou minúscula")
	# histórico de quem entra: nada de equipe adversária nem sussurro alheio
	var h: Array = c.historico_para(4, 1)
	for m in h:
		if (m.c == "equipe" and int(m.tm) != 1) or (m.c == "sussurro"):
			falha.call("histórico entregou para Caio: %s" % [m])
	var h2: Array = c.historico_para(2, 0)
	var viu_sussurro := false
	for m in h2:
		if m.c == "sussurro":
			viu_sussurro = true
	if not viu_sussurro:
		falha.call("Ana não recebeu no histórico o sussurro que era para ela")
	# sistema e combate só pelo anfitrião
	var s2: Dictionary = c.sistema("combate", "Bia abateu Ana", J, t)
	if not s2.ok or s2.msg.c != "combate" or s2.para.size() != 4:
		falha.call("evento de combate não foi para todos")
	# aviso privado (silenciado, jogador não encontrado) não vaza no histórico de quem entra
	# depois nem empurra mensagens de verdade para fora (QC 2026-12-13, CH-2)
	var n_antes: int = c.historico.size()
	for i in range(30):
		c.sistema("sistema", "Você está silenciado por 30 s.", J, t, [3])
	if c.historico.size() != n_antes:
		falha.call("aviso privado entrou no histórico do anfitrião")
	for m in c.historico_para(4, 1):
		if str(m.x).begins_with("Você está silenciado"):
			falha.call("aviso privado de outro jogador vazou no histórico de quem entra")
	var aviso: Dictionary = c.sistema("sistema", "Dani entrou na sala.", J, t)
	var viu_aviso := false
	for m in c.historico_para(4, 1):
		if m.x == "Dani entrou na sala.":
			viu_aviso = true
		if m.has("todos") or m.has("para"):
			falha.call("histórico público mostra campos internos")
	if not aviso.ok or not viu_aviso:
		falha.call("aviso para todos sumiu do histórico de quem entra")	# guild: só mesma guild recebe, sem guild avisa, histórico não vaza
	var JG := {1: {"n": "Host", "team": 0, "guild": "Ascendentes"}, 2: {"n": "Ana", "team": 1, "guild": "ascendentes"},
		3: {"n": "Bia", "team": 0, "guild": "Outra"}, 4: {"n": "Caio", "team": 1, "guild": ""}}
	var cg = CHAT.new()
	r = cg.receber(1, "guild", "reunião hoje", "", JG, 0.0)
	if not r.ok or r.para.size() != 2 or not (2 in r.para) or 3 in r.para or 4 in r.para:
		falha.call("guild vazou ou não chegou na mesma guild: %s" % [r.get("para")])
	if cg.receber(4, "guild", "oi", "", JG, 3.0).ok:
		falha.call("quem não tem guild falou no canal guild")
	var hg: Array = cg.historico_para(3, 0, "Outra")
	for m in hg:
		if m.c == "guild":
			falha.call("histórico entregou guild alheia")
	if cg.historico_para(2, 1, "Ascendentes").size() != 1:
		falha.call("membro não viu histórico da própria guild")
	# interface: /p equipe, /g guild, /w sussurro, aliases sem conflito
	var a: Dictionary = UICHAT.analisar("/p vai pela esquerda", "geral")
	if not a.ok or a.canal != "equipe" or a.texto != "vai pela esquerda":
		falha.call("comando /p não virou equipe")
	a = UICHAT.analisar("/g reunião hoje", "geral")
	if not a.ok or a.canal != "guild" or a.texto != "reunião hoje":
		falha.call("comando /g não virou guild")
	for alias in ["/party oi", "/equipe oi", "/e oi"]:
		if UICHAT.analisar(alias, "geral").canal != "equipe":
			falha.call("alias de equipe quebrou: %s" % alias)
	for alias in ["/guild oi", "/guilda oi"]:
		if UICHAT.analisar(alias, "geral").canal != "guild":
			falha.call("alias de guild quebrou: %s" % alias)
	for alias in ["/geral oi", "/all oi"]:
		if UICHAT.analisar(alias, "equipe").canal != "geral":
			falha.call("alias de geral quebrou: %s" % alias)
	if UICHAT.analisar("/p", "geral").ok or UICHAT.analisar("/g", "geral").ok:
		falha.call("comando sem mensagem passou")
	a = UICHAT.analisar("/w Ana psiu aqui", "geral")
	if not a.ok or a.canal != "sussurro" or a.alvo != "Ana" or a.texto != "psiu aqui":
		falha.call("comando /w não separou alvo e texto")
	a = UICHAT.analisar("oi time", "equipe")
	if not a.ok or a.canal != "equipe":
		falha.call("texto sem comando não usou a aba atual")
	if UICHAT.analisar("/w Ana", "geral").ok or UICHAT.analisar("/x oi", "geral").ok:
		falha.call("comando inválido passou na interface")
	if UICHAT.CANAIS != ["geral", "equipe", "guild", "sussurro", "sistema", "combate"]:
		falha.call("abas fora da ordem combinada")
	if not UICHAT.linha({"c": "combate", "a": "", "x": "Ana abateu Bia."}).begins_with("[Combate]"):
		falha.call("linha de combate sem prefixo")
	# configurações estilo Albion: valores inválidos voltam ao seguro e persistem em settings
	var falso = RefCounted.new()
	falso.set_meta("x", 1)
	var cfg := UICHAT.cfg(null)
	if cfg.chat_tamanho != "normal" or cfg.chat_canais.size() != 6:
		falha.call("config padrão do chat quebrada")
	if cfg.chat_fonte_pct != 100 or cfg.chat_opacidade != 0.9 or cfg.chat_linhas != 7:
		falha.call("sliders do chat fora do padrão")
	var cfg_slider := UICHAT.cfg({"settings": {"chat_fonte_pct": 999, "chat_opacidade": 0.03, "chat_linhas": 99}})
	if cfg_slider.chat_fonte_pct != 140 or cfg_slider.chat_opacidade != 0.4 or cfg_slider.chat_linhas != 12:
		falha.call("sliders do chat não limitaram valores")
	if UICHAT.linha({"c": "equipe", "a": "Ana", "x": "vai", "t": 65}, true, true) != "[1:05] [Equipe] Ana: vai":
		falha.call("horário e prefixo configuráveis não entraram na linha")
	if UICHAT.linha({"c": "equipe", "a": "Ana", "x": "vai"}, false, false) != "Ana: vai":
		falha.call("desligar prefixo não limpou a linha")
	# janela ajustável: limites, esquerda/direita ancoradas e conta do arrasto
	var cfg_r := UICHAT.cfg({"settings": {"chat_largura": 9999, "chat_altura": 10}})
	if cfg_r.chat_largura != 620 or cfg_r.chat_altura != 120:
		falha.call("resize não limitou largura/altura")
	var painel_e := UICHAT.painel_partida({"settings": {"chat_largura": 560, "chat_altura": 280, "chat_posicao": "esquerda"}})
	if painel_e.position.x != 12.0 or painel_e.size != Vector2(560, 280) or painel_e.end.y != 546.0:
		falha.call("painel esquerda redimensionado errado: %s" % painel_e)
	var painel_d := UICHAT.painel_partida({"settings": {"chat_largura": 560, "chat_altura": 280, "chat_posicao": "direita"}})
	if painel_d.end.x != 948.0 or painel_d.size != Vector2(560, 280):
		falha.call("painel direita redimensionado errado: %s" % painel_d)
	if UICHAT.novo_tamanho(painel_e, Vector2(2000, -500), true, "canto") != Vector2(620, 320):
		falha.call("arrasto canto esquerda não limitou no máximo")
	if UICHAT.novo_tamanho(painel_d, Vector2(900, 540), false, "canto") != Vector2(300, 120):
		falha.call("arrasto canto direita não limitou no mínimo")
	if UICHAT.zona_resize({"settings": {"chat_posicao": "esquerda"}}, painel_e, Vector2(painel_e.end.x, painel_e.position.y)) != "canto":
		falha.call("canto de dentro não virou zona de resize")
	if UICHAT.zona_resize({"settings": {"chat_posicao": "direita"}}, painel_d, Vector2(painel_d.position.x, painel_d.position.y + 60)) != "lado":
		falha.call("borda de dentro direita não virou zona de resize")
	# fechado some 100%: sem fade parcial, sem hover, só Enter abre e Esc fecha
	if UICHAT.visivel({"chat_open": false, "chat_config_open": false}):
		falha.call("chat fechado continuou visível")
	if not UICHAT.visivel({"chat_open": true, "chat_config_open": false}):
		falha.call("chat aberto pelo Enter não ficou visível")
	if UICHAT.fator_fade(0, 0.9, 0.0, false) != 0.0 or UICHAT.fator_fade(30, 0.9, 999.0, false) != 0.0:
		falha.call("chat fechado não sumiu 100%")
	if UICHAT.fator_fade(0, 0.0, 999.0, true) != 1.0:
		falha.call("chat aberto não voltou 100%")
	if UICHAT.clique({"chat_open": false, "chat_config_open": false, "settings": {}}, painel_e, painel_e.get_center()):
		falha.call("chat fechado consumiu clique invisível")
	if UICHAT.roda({"chat_open": false, "chat_config_open": false, "chat_scroll": 0}, painel_e, painel_e.get_center(), 1):
		falha.call("chat fechado consumiu roda invisível")
	for canal in ["geral", "equipe", "guild", "sussurro"]:
		if not UICHAT.deve_avisar(canal):
			falha.call("mensagem de jogador não avisaria fechado: " + canal)
	for canal in ["sistema", "combate"]:
		if UICHAT.deve_avisar(canal):
			falha.call("canal automático poluiria fechado: " + canal)
	if UICHAT.aviso_alpha(4.0) != 1.0 or UICHAT.aviso_alpha(0.3) != 0.5 or UICHAT.aviso_alpha(0.0) != 0.0:
		falha.call("aviso discreto fora da curva")
	if sim != null and sim.get("net") != null:
		var guarda_chat := [sim.chat_open, sim.chat_config_open, sim.chat_tab, sim.chat_ultimo_id,
			sim.chat_nao_lidas.duplicate(), sim.chat_historico_visto, sim.chat_aviso_msg.duplicate(),
			sim.chat_aviso_ate, sim.net.chat_msgs.duplicate(true), sim.f_name]
		sim.chat_open = false
		sim.chat_config_open = false
		sim.chat_tab = "geral"
		sim.chat_nao_lidas = {}
		sim.chat_historico_visto = false
		sim.chat_aviso_msg = {}
		sim.chat_aviso_ate = 0.0
		sim.f_name = "Saint"
		sim.net.chat_msgs = [{"id": 10, "c": "equipe", "a": "Mira", "x": "histórico antigo"}]
		UICHAT.atualizar_nao_lidas(sim)
		if not sim.chat_aviso_msg.is_empty() or not sim.chat_nao_lidas.is_empty():
			falha.call("histórico antigo virou aviso ou não lida")
		sim.net.chat_msgs.append({"id": 11, "c": "equipe", "a": "Mira", "x": "cobre a ponte"})
		UICHAT.atualizar_nao_lidas(sim)
		if str(sim.chat_aviso_msg.get("x", "")) != "cobre a ponte" or int(sim.chat_nao_lidas.get("equipe", 0)) != 1:
			falha.call("mensagem nova fechada não virou aviso discreto e não lida")
		sim.net.chat_msgs.append({"id": 12, "c": "combate", "a": "", "x": "Mira abateu Caio"})
		UICHAT.atualizar_nao_lidas(sim)
		if str(sim.chat_aviso_msg.get("x", "")) != "cobre a ponte":
			falha.call("combate substituiu aviso de jogador")
		sim.chat_open = guarda_chat[0]
		sim.chat_config_open = guarda_chat[1]
		sim.chat_tab = guarda_chat[2]
		sim.chat_ultimo_id = guarda_chat[3]
		sim.chat_nao_lidas = guarda_chat[4]
		sim.chat_historico_visto = guarda_chat[5]
		sim.chat_aviso_msg = guarda_chat[6]
		sim.chat_aviso_ate = guarda_chat[7]
		sim.net.chat_msgs = guarda_chat[8]
		sim.f_name = guarda_chat[9]
	# quininha não fica embaixo da engrenagem em nenhum dos lados
	if UICHAT.engrenagem_rect(painel_e, true).end.x > painel_e.end.x - 24.0:
		falha.call("engrenagem cobriu a quininha da esquerda")
	if UICHAT.engrenagem_rect(painel_d, false).position.x < painel_d.position.x + 24.0:
		falha.call("engrenagem cobriu a quininha da direita")
	if sim != null and sim.get("net") != null:
		_testar_rede(sim.net, falha)
	print("   chat: canais, antispam, filtro e histórico, ok = %s" % problemas.is_empty())
	return problemas


# rede/net.gd como anfitrião, sem conexão: o anfitrião (time 0) não pode receber equipe do time 1,
# e a sala (h_lobby) não carrega mais o histórico inteiro do chat.
static func _testar_rede(net, falha: Callable) -> void:
	var guarda := [net.role, net.players, net.chat_msgs, net.chat_log, net.chat_host, net.in_match]
	net.role = "host"
	net.in_match = false
	net.players = {1: {"n": "Host", "team": 0}, 3: {"n": "Bia", "team": 1}}
	net.chat_msgs = []
	net.chat_log = []
	net.chat_host = CHAT.new()
	net._chat_from(3, "equipe", "segredo do time 1", "")
	net._chat_from(3, "geral", "oi geral", "")
	net._chat_from(3, "sistema", "falso aviso", "")
	var textos: Array = net.chat_msgs.map(func(m): return m["x"])
	if "segredo do time 1" in textos:
		falha.call("anfitrião do time 0 recebeu equipe do time 1")
	if not "oi geral" in textos:
		falha.call("geral não chegou no anfitrião")
	if "falso aviso" in textos:
		falha.call("convidado conseguiu mandar como sistema pela rede")
	var fonte := FileAccess.get_file_as_string("res://rede/net.gd")
	if fonte.contains('"chat": chat_log'):
		falha.call("h_lobby ainda manda o histórico inteiro do chat para todos")
	net.role = guarda[0]
	net.players = guarda[1]
	net.chat_msgs = guarda[2]
	net.chat_log = guarda[3]
	net.chat_host = guarda[4]
	net.in_match = guarda[5]
