extends SceneTree
# TESTE COM DUAS CÓPIAS DO JOGO (anfitrião + amigo), como no Radmin VPN, mas no mesmo PC.
#
#   XDG_DATA_HOME=/tmp/lanA godot --headless --path . -s res://ferramentas/teste_lan_duas_instancias.gd -- --papel anfitriao
#   XDG_DATA_HOME=/tmp/lanB godot --headless --path . -s res://ferramentas/teste_lan_duas_instancias.gd -- --papel amigo
#
# Anfitrião: CRIAR SALA, modo CAOS 1v1, espera o amigo, começa; joga uns segundos, termina a
#   partida, e começa a REVANCHE na mesma sala.
# Amigo: abre JOGAR EM REDE, espera a sala aparecer na lista (descoberta), CLICA nela, entra,
#   joga as duas partidas. Cada passo sai numa linha "PASSO ..."; no fim "RESULTADO ok/falhou".

const SEG_PARTIDA := 8.0
var papel := "anfitriao"
var g
var fase := "inicio"
var t := 0.0
var t_fase := 0.0
var passos: Array = []
var falhas: Array = []
var partidas := 0
var snaps_1 := 0
var zona_min := 1.0
var round_fim := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--papel")
	if i >= 0 and i + 1 < a.size():
		papel = a[i + 1]
	g = load("res://main.tscn").instantiate()
	root.add_child(g)


func passo(s: String) -> void:
	passos.append(s)
	print("PASSO [%s] %.1fs %s" % [papel, t, s])


func falha(s: String) -> void:
	falhas.append(s)
	print("FALHA [%s] %s" % [papel, s])


func muda(f: String) -> void:
	fase = f
	t_fase = 0.0


func _process(delta: float) -> bool:
	t += delta
	t_fase += delta
	if t > 330.0:
		falha("tempo esgotado na fase " + fase)
		return fim()
	if papel == "anfitriao":
		return anfitriao()
	return amigo()


func entrar_hub(nome: String) -> void:
	g.acc_name = nome
	g.f_name = nome
	g.go_hub()
	g.lan_open = true


func anfitriao() -> bool:
	var net = g.net
	match fase:
		"inicio":
			if t_fase < 1.0:
				return false
			entrar_hub("Christopher")
			g.UILAN.click(g, g.UILAN.host_btn().get_center())
			if net.role != "host":
				falha("CRIAR SALA não abriu a sala: " + net.status)
				return fim()
			passo("sala criada na porta UDP %d; anunciando na porta %d: %s" % [net.PORT, net.descoberta.PORTA, str(net.descoberta.anunciando())])
			g.UILAN.click(g, g.UILAN.mode_rect(2).get_center())
			passo("modo escolhido pelo botão: %s" % net.lobby_mode)
			if net.lobby_mode != "caos1v1":
				falha("o botão CAOS 1v1 não trocou o modo")
			muda("espera_amigo")
		"espera_amigo":
			if net.order.size() >= 2:
				passo("amigo entrou na sala: %s" % str(net.players[net.order[1]]["n"]))
				muda("espera_comecar")
		"espera_comecar":
			if t_fase < 1.5:
				return false
			g.UILAN.click(g, g.UILAN.start_btn().get_center())
			if not net.in_match:
				falha("COMEÇAR não iniciou: " + net.status)
				return fim()
			# partida 1: ninguém luta (a zona fecha até acabar o round); partida 2: os dois lutam
			g.auto_play = partidas == 1
			zona_min = 1.0
			round_fim = false
			var bots: int = net.roster.filter(func(e): return int(e["peer"]) == 0).size()
			passo("partida %d começou: modo %s, %d lutadores, bots %d, mapa %s" % [partidas + 1, g.mode, g.P.size(), bots, g.map_name])
			if g.P.size() != 2 or bots != 0:
				falha("Caos 1v1 deveria ter 2 lutadores e nenhum bot")
			muda("jogando")
		"jogando":
			zona_min = minf(zona_min, float(g.zone_k))
			if g.round_end_t >= 0.0 and not round_fim:
				round_fim = true
				var pts0: Array = g.P.map(func(m): return int(m.pts))
				passo("partida %d: round acabou (relógio do round %.0f s); zona chegou a %.2f do raio; pontos %s; motivo %s" % [partidas + 1, float(g.rodada_t), zona_min, str(pts0), "tempo/zona" if partidas == 0 else "abate"])
			if t_fase >= 130.0 or (round_fim and g.round_end_t < 0.0):
				var pts: Array = g.P.map(func(m): return [str(m.get("nm") if m.get("nm") != null else m.cls), int(m.pts)])
				passo("partida %d: placar final (pontos) %s" % [partidas + 1, str(pts)])
				partidas += 1
				g.finish_match(true)
				passo("partida %d terminou; de volta à sala: %s, partidas na sala %d, botão '%s'" % [partidas, str(g.lan_open), net.partidas_na_sala, "REVANCHE" if net.partidas_na_sala > 0 else "COMEÇAR"])
				if not g.lan_open or net.order.size() != 2:
					falha("depois da partida a sala não ficou aberta com os 2 jogadores")
				if not round_fim:
					falha("nenhum round terminou na partida %d" % partidas)
				if partidas == 1 and zona_min > 0.9:
					falha("a zona não fechou na partida 1 (menor raio %.2f)" % zona_min)
				if partidas >= 2:
					muda("fim")
				else:
					muda("espera_comecar")
		"fim":
			if t_fase > 3.0:
				return fim()
	return false


func amigo() -> bool:
	var net = g.net
	match fase:
		"inicio":
			if t_fase < 1.0:
				return false
			entrar_hub("Amigo")
			passo("abriu JOGAR EM REDE; procurando salas (destinos %s)" % str(net.descoberta.destinos() + ["127.0.0.1"]))
			muda("procura")
		"procura":
			var lista: Array = net.descoberta.lista()
			if lista.is_empty():
				if t_fase > 40.0:
					falha("nenhuma sala apareceu na lista em 40 s")
					return fim()
				return false
			var s: Dictionary = lista[0]
			passo("sala na lista: %s | mapa %s | modo %s | %d/%d | ping %d ms | ip %s" % [s["n"], s["mapa"], g.UILAN.nome_modo(s["modo"]), s["jog"], s["max"], s["ping"], s["ip"]])
			if str(s["modo"]) != "caos1v1":
				return false   # o anfitrião ainda está trocando o modo: espera o próximo anúncio
			g.UILAN.click(g, g.UILAN.sala_rect(0).get_center())
			passo("clicou na sala; conectando em %s" % net.last_ip)
			muda("conecta")
		"conecta":
			if net.role == "client" and net.players.size() >= 2:
				passo("entrou na sala; jogadores: %s" % str(net.order.map(func(id): return net.players[id]["n"])))
				muda("espera_partida")
			elif t_fase > 15.0:
				falha("não conectou: " + net.status)
				return fim()
		"espera_partida":
			if net.in_match:
				partidas += 1
				passo("partida %d começou no amigo: modo %s, %d lutadores" % [partidas, g.mode, g.P.size()])
				snaps_1 = net.snaps_rx
				# partida 1 parado (teste da zona); partida 2 anda e ataca
				net.force_input = [0.0, 0.0, 0.0, 0.0, false, false] if partidas == 1 else [1.0, 0.3, 300.0, 200.0, true, false]
				muda("jogando")
			elif t_fase > 60.0:
				falha("a partida não começou")
				return fim()
		"jogando":
			if not net.in_match:
				passo("partida %d acabou no amigo: estados recebidos %d; de volta à sala: %s" % [partidas, net.snaps_rx - snaps_1, str(g.lan_open)])
				if net.snaps_rx - snaps_1 < 60:
					falha("poucos estados chegaram na partida %d" % partidas)
				net.force_input = []
				if partidas >= 2:
					muda("fim")
				else:
					muda("espera_partida")
		"fim":
			if t_fase > 1.0:
				return fim()
	return false


func fim() -> bool:
	print("RESULTADO [%s] %s (%d passos, %d falhas)" % [papel, "ok" if falhas.is_empty() else "falhou", passos.size(), falhas.size()])
	if g != null and g.net != null:
		g.net.leave()
	quit(0 if falhas.is_empty() else 1)
	return true
