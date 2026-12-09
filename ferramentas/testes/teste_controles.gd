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
