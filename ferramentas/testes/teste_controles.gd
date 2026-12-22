extends RefCounted
# Testes das teclas trocáveis (nucleo/controles.gd) e dos pings (nucleo/pings.gd).
# Devolve a lista de problemas (vazia = tudo certo).

const CTRL := preload("res://nucleo/controles.gd")
const PINGS := preload("res://nucleo/pings.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Controles: " + s)
	var testes := 0
	var st := {}
	CTRL.aplicar(st)
	testes += 1
	for a in CTRL.ACOES:
		if not InputMap.has_action(CTRL.A(a[0])):
			falha.call("ação %s não entrou no InputMap" % a[0])
	testes += 1
	if CTRL.atual(st, "q", "teclas") != ["k", KEY_Q]:
		falha.call("padrão do Q não é a tecla Q")
	testes += 1
	for par in [["dash", JOY_BUTTON_RIGHT_STICK], ["forma", JOY_BUTTON_Y], ["ping", JOY_BUTTON_LEFT_STICK], ["ping_ajuda", JOY_BUTTON_DPAD_UP], ["ping_perigo", JOY_BUTTON_DPAD_LEFT], ["ping_caminho", JOY_BUTTON_DPAD_RIGHT], ["ping_sumiu", JOY_BUTTON_DPAD_DOWN]]:
		if CTRL.atual(st, par[0], "controle") != ["b", par[1]]:
			falha.call("layout ideal do controle: %s fora do botão esperado" % par[0])
	testes += 1
	var st_antigo := {"controle": {"dash": ["b", JOY_BUTTON_A], "forma": ["b", JOY_BUTTON_LEFT_STICK], "ping": ["b", JOY_BUTTON_DPAD_UP], "ping_ajuda": ["b", JOY_BUTTON_Y]}}
	CTRL.migrar(st_antigo)
	for par in [["dash", JOY_BUTTON_RIGHT_STICK], ["forma", JOY_BUTTON_Y], ["ping", JOY_BUTTON_LEFT_STICK], ["ping_ajuda", JOY_BUTTON_DPAD_UP]]:
		if CTRL.atual(st_antigo, par[0], "controle") != ["b", par[1]]:
			falha.call("migração do layout antigo: %s não foi para o botão novo" % par[0])
	testes += 1
	var st_proprio := {"controle": {"dash": ["b", JOY_BUTTON_X]}}
	CTRL.migrar(st_proprio)
	if CTRL.atual(st_proprio, "dash", "controle") != ["b", JOY_BUTTON_X]:
		falha.call("migração mexeu num remapeamento próprio do jogador")
	# dash padrão no ESPAÇO, SHIFT continua como alternativa e o HUD lê ESPAÇO
	testes += 1
	var teclas_dash: Array = []
	for ev in InputMap.action_get_events(CTRL.A("dash")):
		if ev is InputEventKey:
			teclas_dash.append(ev.keycode)
	if CTRL.atual(st, "dash", "teclas") != ["k", KEY_SPACE] or not KEY_SPACE in teclas_dash or not KEY_SHIFT in teclas_dash:
		falha.call("dash padrão não é ESPAÇO com SHIFT alternativo: %s" % str(teclas_dash))
	testes += 1
	if CTRL.curto(st, "dash") != "ESPAÇO" or CTRL.nome(["k", KEY_SPACE]) != "ESPAÇO":
		falha.call("nome do dash no HUD não é ESPAÇO")
	# quem já tinha salvo o dash no SHIFT continua no SHIFT, sem espaço forçado
	testes += 1
	var salvo := {"teclas": {"dash": ["k", KEY_SHIFT]}}
	CTRL.aplicar(salvo)
	teclas_dash.clear()
	for ev in InputMap.action_get_events(CTRL.A("dash")):
		if ev is InputEventKey:
			teclas_dash.append(ev.keycode)
	if teclas_dash != [KEY_SHIFT] or CTRL.curto(salvo, "dash") != "SHIFT":
		falha.call("dash salvo no SHIFT não foi mantido: %s" % str(teclas_dash))
	# trocar o dash para outra tecla tira o SHIFT alternativo (troca clara)
	testes += 1
	CTRL.trocar(st, "dash", "teclas", ["k", KEY_X])
	teclas_dash.clear()
	for ev in InputMap.action_get_events(CTRL.A("dash")):
		if ev is InputEventKey:
			teclas_dash.append(ev.keycode)
	if teclas_dash != [KEY_X]:
		falha.call("dash trocado para X manteve tecla extra: %s" % str(teclas_dash))
	CTRL.restaurar(st)
	# trocar Q para a tecla do E: as duas trocam
	testes += 1
	CTRL.trocar(st, "q", "teclas", ["k", KEY_E])
	if CTRL.atual(st, "q", "teclas") != ["k", KEY_E] or CTRL.atual(st, "e", "teclas") != ["k", KEY_Q]:
		falha.call("troca de teclas não trocou Q e E: %s" % str(st))
	testes += 1
	if not CTRL.reservada(["k", KEY_ESCAPE]) or not CTRL.reservada(["k", KEY_F1]) or CTRL.reservada(["k", KEY_G]):
		falha.call("lista de teclas reservadas errada")
	testes += 1
	if CTRL.nome(["b", JOY_BUTTON_A]) != "A" or CTRL.nome(["a", JOY_AXIS_TRIGGER_RIGHT, 1]) != "RT":
		falha.call("nome dos botões do controle errado")
	# padrão de 15/12/2026: poção na tecla 1, sem tecla repetida entre ações
	testes += 1
	var sem_tecla := {}
	if CTRL.atual(sem_tecla, "pocao", "teclas") != ["k", KEY_1]:
		falha.call("padrão novo errado: poção %s" % str(CTRL.atual(sem_tecla, "pocao", "teclas")))
	if CTRL.nome(["k", KEY_1]) != "1" or CTRL.curto(sem_tecla, "pocao") != "1":
		falha.call("HUD deveria mostrar 1 na poção: %s" % CTRL.curto(sem_tecla, "pocao"))
	var vistas := {}
	for a in CTRL.ACOES:
		var b: Array = CTRL.atual(sem_tecla, a[0], "teclas")
		if b.size() >= 2:
			var chave := str(b)
			if vistas.has(chave):
				falha.call("tecla padrão repetida %s em %s e %s" % [chave, vistas[chave], a[0]])
			vistas[chave] = a[0]
	# migração: config antiga salva com F vira tecla 1
	testes += 1
	var antiga := {"teclas": {"pocao": ["k", KEY_F]}}
	if not CTRL.migrar(antiga) or CTRL.atual(antiga, "pocao", "teclas") != ["k", KEY_1]:
		falha.call("migração da config antiga falhou: %s" % str(antiga))
	# depois de migrar, voltar para F de propósito fica
	antiga["teclas"]["pocao"] = ["k", KEY_F]
	if CTRL.migrar(antiga) or CTRL.atual(antiga, "pocao", "teclas") != ["k", KEY_F]:
		falha.call("migração rodou duas vezes e desfez a escolha do jogador")
	# tecla escolhida pelo jogador não migra, e conflito troca em vez de duplicar
	testes += 1
	var custom := {"teclas": {"pocao": ["k", KEY_H]}}
	CTRL.migrar(custom)
	if CTRL.atual(custom, "pocao", "teclas") != ["k", KEY_H]:
		falha.call("migração mexeu na poção customizada: %s" % str(custom))
	var conflito := {"teclas": {"pocao": ["k", KEY_F], "ping": ["k", KEY_1]}}
	CTRL.migrar(conflito)
	if CTRL.atual(conflito, "pocao", "teclas") != ["k", KEY_1] or CTRL.atual(conflito, "ping", "teclas") != ["k", KEY_F]:
		falha.call("migração com tecla 1 ocupada deveria trocar poção e ping: %s" % str(conflito))
	CTRL.restaurar(st)
	testes += 1
	if CTRL.atual(st, "q", "teclas") != ["k", KEY_Q]:
		falha.call("PADRÃO não voltou o Q")
	CTRL.aplicar(sim.settings)
	# pings: criar põe na tela e some depois do tempo
	testes += 1
	sim.pings.clear()
	PINGS.criar(sim, "perigo", 100.0, 100.0, "Teste")
	PINGS.criar(sim, "hack", 100.0, 100.0, "Teste")
	if sim.pings.size() != 1:
		falha.call("ping não entrou (ou tipo inválido entrou): %d" % sim.pings.size())
	PINGS.atualizar(sim, PINGS.VIDA + 0.1)
	if not sim.pings.is_empty():
		falha.call("ping não sumiu depois de %.1fs" % PINGS.VIDA)
	print("   controles: %d testes, ok = %s" % [testes, str(problemas.is_empty())])
	return problemas
