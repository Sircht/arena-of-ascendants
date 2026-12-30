extends RefCounted
# Testes da validação do que chega pela rede (rede/validacao.gd): entradas, spam de teclas, escolhas e texto.
# Devolve a lista de problemas (vazia = tudo certo).

const ARQ := "res://rede/validacao.gd"


static func rodar() -> Array:
	var problemas: Array = []
	if not ResourceLoader.exists(ARQ):
		print("   rede: rede/validacao.gd não existe")
		return ["Rede: rede/validacao.gd não existe"]
	var V = load(ARQ)
	if V == null or not V.can_instantiate():
		print("   rede: rede/validacao.gd não carregou")
		return ["Rede: rede/validacao.gd não carregou (erro de script?)"]
	var testes := 0
	var falha := func(s: String): problemas.append("Rede: " + s)

	testes += 1
	if not V.skin_partida_valida("war", "", true) or not V.skin_partida_valida("war", "alpha", false):
		falha.call("Original ou Alpha do Valeron recusada")
	testes += 1
	if V.skin_partida_valida("war", "beta", true) or V.skin_partida_valida("war", [], true) or V.skin_partida_valida("war", "", 1):
		falha.call("skin de outro herói ou tipos inválidos passaram")

	# entradas inválidas viram []
	testes += 1
	if V.limpar_entrada([NAN, 0.0, 0.0, 0.0, false, false]) != []:
		falha.call("entrada com NaN passou")
	testes += 1
	if V.limpar_entrada([0.0, 0.0, INF, 0.0, false, false]) != [] or V.limpar_entrada([0.0, -INF, 0.0, 0.0, false, false]) != []:
		falha.call("entrada com INF passou")
	testes += 1
	if V.limpar_entrada([0.0, 0.0, 0.0, 0.0, false]) != [] or V.limpar_entrada([0.0, 0.0, 0.0, 0.0, false, false, 1]) != [] or V.limpar_entrada([]) != []:
		falha.call("entrada com tamanho errado passou")
	# valores fora do limite são cortados
	testes += 1
	var e: Array = V.limpar_entrada([5.0, -3.0, 99999.0, -99999.0, true, false])
	if e.size() != 6:
		falha.call("entrada válida (com valores grandes) foi recusada: %s" % str(e))
	elif not (is_equal_approx(float(e[0]), 1.0) and is_equal_approx(float(e[1]), -1.0) and is_equal_approx(float(e[2]), 20000.0) and is_equal_approx(float(e[3]), -20000.0)):
		falha.call("entrada não foi cortada nos limites: %s" % str(e))
	testes += 1
	e = V.limpar_entrada([0.5, -0.25, 300.0, 200.0, false, true])
	if e.size() != 6 or not is_equal_approx(float(e[0]), 0.5) or not is_equal_approx(float(e[2]), 300.0):
		falha.call("entrada normal foi alterada: %s" % str(e))

	# número do comando (previsão de movimento)
	testes += 1
	if V.limpar_seq(-1) != -1 or V.limpar_seq(1.5) != -1 or V.limpar_seq("7") != -1 or V.limpar_seq(null) != -1:
		falha.call("número de comando inválido passou")
	if V.limpar_seq(0) != 0 or V.limpar_seq(12345) != 12345:
		falha.call("número de comando válido foi recusado")
	if not V.seq_nova(8, 7) or V.seq_nova(7, 7) or V.seq_nova(6, 7):
		falha.call("pacote velho pode sobrescrever o soltar do tiro carregado")

	# spam: 30 apertos em 1 s, só 12 passam; depois de 1 s volta a passar
	testes += 1
	var estado := {}
	var passou := 0
	for i in range(30):
		if V.pode_apertar(estado, 7, 10.0 + i * (0.9 / 30.0)):
			passou += 1
	if passou != 12:
		falha.call("spam: passaram %d de 30 apertos em 1 s (esperado 12)" % passou)
	testes += 1
	if not V.pode_apertar(estado, 7, 12.5):
		falha.call("spam: depois de 1 s o aperto continuou bloqueado")
	testes += 1
	if not V.pode_apertar(estado, 8, 10.5):
		falha.call("spam: um PC bloqueou o outro")

	# escolhas do lobby
	var classes := ["war", "mag", "arc"]
	testes += 1
	if V.escolha_valida("cls", "hacker", classes):
		falha.call("classe inválida aceita")
	if not V.escolha_valida("cls", "war", classes):
		falha.call("classe válida recusada")
	testes += 1
	if V.escolha_valida("team", 10, classes) or V.escolha_valida("team", -1, classes):
		falha.call("cor de equipe 10 / -1 aceita")
	if not V.escolha_valida("team", 0, classes) or not V.escolha_valida("team", 9, classes):
		falha.call("cor de equipe 0/9 recusada")

	# texto do chat
	testes += 1
	var t: String = V.limpar_texto("oi\ntudo\r bem")
	if t.contains("\n") or t.contains("\r"):
		falha.call("texto ficou com quebra de linha: %s" % t.c_escape())
	testes += 1
	t = V.limpar_texto("a".repeat(500))
	if t.length() > 200:
		falha.call("texto de 500 letras não foi cortado (%d)" % t.length())
	t = V.limpar_texto("b".repeat(500), 50)
	if t.length() > 50:
		falha.call("limpar_texto ignorou max_len (%d)" % t.length())

	# pings: tipo desconhecido, NaN e spam são barrados
	testes += 1
	if V.limpar_ping("hack", 0.0, 0.0) != [] or V.limpar_ping("alvo", NAN, 0.0) != [] or V.limpar_ping("alvo", 0.0, INF) != [] or V.limpar_ping("alvo", "x", 0.0) != []:
		falha.call("ping inválido passou")
	testes += 1
	var pg: Array = V.limpar_ping("perigo", 99999.0, 120.0)
	if pg.size() != 3 or not is_equal_approx(float(pg[1]), 20000.0) or not is_equal_approx(float(pg[2]), 120.0):
		falha.call("ping válido foi recusado ou não foi cortado: %s" % str(pg))
	testes += 1
	var est_ping := {}
	var ok_ping := 0
	for i in range(10):
		if V.pode_pingar(est_ping, 7, 1.0 + i * 0.05):
			ok_ping += 1
	if ok_ping != V.PING_MAX:
		falha.call("limite de pings deixou passar %d (esperado %d)" % [ok_ping, V.PING_MAX])
	if not V.pode_pingar(est_ping, 7, 1.0 + V.PING_JANELA + 0.6):
		falha.call("ping não voltou a funcionar depois da janela")

	print("   rede: %d testes, ok = %s" % [testes, str(problemas.is_empty())])
	return problemas
