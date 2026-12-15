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
var modo := "caos1v1"   # -- --modo ascensao: partida 3D (troca de cena nos dois PCs)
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
var cartas_feitas := false   # partida 1: no começo do round 2 cada um escolhe a carta na sua tela
var amigo_escolheu := false
var t_cartas := 0.0
var t_dbg := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--papel")
	if i >= 0 and i + 1 < a.size():
		papel = a[i + 1]
	var im := a.find("--modo")
	if im >= 0 and im + 1 < a.size():
		modo = a[im + 1]
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g   # como no jogo: trocar de cena libera a cena principal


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
	if t > 400.0:
		falha("tempo esgotado na fase " + fase)
		return fim()
	if modo == "ascensao":
		return anfitriao_3d() if papel == "anfitriao" else amigo_3d()
	if papel == "anfitriao":
		return anfitriao()
	return amigo()


func entrar_hub(nome: String) -> void:
	g.acc_name = nome
	g.f_name = nome
	g.go_hub()
	if papel == "anfitriao":
		# Coleção: o anfitrião equipa imagem, emote e título; o amigo tem de os ver
		# (depois de go_hub, que relê o perfil)
		g.prof["equip"] = {"icone": "ico_heroi_mag", "emote": "emote_gg"}
		g.acc_title = "Ascendido"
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
			g.UILAN.click(g, g.UILAN.mode_rect(1).get_center())
			g.UILAN.click(g, g.UILAN.draft_rect().get_center())   # sem draft: sorteio depois do iniciar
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
			if not bool(net.players[1].get("pronto", false)):
				g.UILAN.click(g, g.UILAN.ready_btn().get_center())
				return false
			if net.can_start() != "":
				return false   # espera o amigo dar pronto (sem forçar)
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
			t_dbg += 1
			if t_dbg % 600 == 0 and OS.has_environment("LAN_DBG"):
				print("estado t=%.0f: state %s rodada_t %.0f zona %.2f round_end_t %.1f vidas %s cartas_abertas %s pendentes %s" % [t_fase, g.state, g.rodada_t, g.zone_k, g.round_end_t, str(g.P.map(func(m): return int(m.hp))), str(g.card_open), str(net.cartas_pendentes())])
			if g.round_end_t >= 0.0 and not round_fim:
				round_fim = true
				var pts0: Array = g.P.map(func(m): return int(m.pts))
				passo("partida %d: round acabou (relógio do round %.0f s); zona chegou a %.2f do raio; pontos %s; motivo %s" % [partidas + 1, float(g.rodada_t), zona_min, str(pts0), "tempo/zona" if partidas == 0 else "abate"])
			if partidas == 0 and not cartas_feitas and (g.card_open or net.cartas_pendentes()):
				cartas_feitas = true
				passo("round %d: tela de cartas do anfitrião aberta %s; esperando a escolha do amigo: %s" % [g.rodada, str(g.card_open), str(net.cartas_pendentes())])
				if not net.cartas_pendentes():
					falha("o anfitrião não mandou as cartas para o amigo escolher")
				muda("cartas")
				return false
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
		"cartas":
			if g.card_open and g.card_pick < 0 and t_fase > 1.0:
				g.choose_card(0)
				passo("anfitrião escolheu a carta %s" % str(g.card_opts[0].get("nome", "")))
			if t_fase > 30.0:
				falha("a escolha de cartas não terminou em 30 s")
				return fim()
			if not g.card_open and not net.cartas_pendentes() and t_fase > 4.0:
				var amigo_m = g.P[1]
				passo("cartas no anfitrião: eu %s | amigo %s | lista de rivais %s" % [str(g.P[0].cards), str(amigo_m.cards), str(g.card_rivais.map(func(e): return [e["m"].pname, e["c"]["id"]]))])
				if amigo_m.cards.is_empty():
					falha("a carta escolhida pelo amigo não chegou ao anfitrião")
				if not g.card_rivais.any(func(e): return e["m"] == amigo_m):
					falha("a carta do amigo não aparece na lista do anfitrião")
				muda("jogando")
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
			if not net.in_match and net.players.has(g.multiplayer.get_unique_id()) and not bool(net.players[g.multiplayer.get_unique_id()].get("pronto", false)):
				g.UILAN.click(g, g.UILAN.ready_btn().get_center())
				passo("amigo deu pronto")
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
			if g.card_open and not amigo_escolheu:
				if g.card_t > 1.5 and g.card_pick < 0:
					amigo_escolheu = true
					passo("tela de cartas abriu no amigo: opções %s, rerolagens %d" % [str(g.card_opts.map(func(c): return c["id"])), g.card_rolls])
					_print_cartas("cartas_tela_do_amigo")
					g.choose_card(1)
					passo("amigo escolheu %s" % str(g.card_opts[1]["id"]))
					t_cartas = 0.0
			if amigo_escolheu and t_cartas >= 0.0:
				t_cartas += 1.0 / 60.0
				if t_cartas > 1.5:
					t_cartas = -1.0
					passo("cartas no amigo: eu %s | anfitrião %s | lista de rivais %s" % [str(g.P[0].cards), str(g.P[1].cards), str(g.card_rivais.map(func(e): return [e["m"].pname, e["c"]["id"]]))])
					if g.P[0].cards.is_empty():
						falha("a carta do amigo não voltou no estado do lutador")
					if g.P[1].cards.is_empty():
						falha("o amigo não vê as cartas do anfitrião")
					if not g.card_rivais.any(func(e): return e["m"] == g.P[1]):
						falha("a carta do anfitrião não aparece na lista de rivais do amigo")
					_print_cartas("cartas_rivais_no_amigo")
			if not net.in_match:
				if partidas == 1 and not amigo_escolheu:
					falha("a tela de cartas não abriu no amigo")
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


# ---------------------------------------------------------------- ASCENSÃO (cena 3D)
func cena3d():
	var c = current_scene
	return c if c != null and c.name == "JogoBase" else null


func principal():
	var c = current_scene
	return c if c != null and c.has_method("go_hub") and c.get("net") != null else null


func anfitriao_3d() -> bool:
	match fase:
		"inicio":
			if t_fase < 1.0:
				return false
			entrar_hub("Christopher")
			g.UILAN.click(g, g.UILAN.host_btn().get_center())
			g.UILAN.click(g, g.UILAN.draft_rect().get_center())   # Ascensão já é o padrão; sem draft neste teste
			passo("sala criada; modo escolhido pelo botão: %s" % g.net.lobby_mode)
			if g.net.lobby_mode != "ascensao":
				falha("o botão ASCENSÃO não trocou o modo")
				return fim()
			muda("espera_amigo")
		"espera_amigo":
			if g.net.order.size() >= 2:
				passo("amigo entrou na sala: %s" % str(g.net.players[g.net.order[1]]["n"]))
				muda("comecar")
		"comecar":
			if t_fase < 1.5:
				return false
			if not bool(g.net.players[1].get("pronto", false)):
				g.UILAN.click(g, g.UILAN.ready_btn().get_center())
				return false
			if g.net.can_start() != "":
				return false
			g.UILAN.click(g, g.UILAN.start_btn().get_center())
			passo("clicou em INICIAR: os dois trocam para a cena 3D")
			muda("carrega")
		"carrega":
			var c = cena3d()
			if c != null and c.sim != null and c.sim.net.in_match:
				var bots: int = c.sim.net.roster.filter(func(e): return int(e["peer"]) == 0).size()
				passo("partida 3D começou depois de %.1f s: modo %s, %d lutadores (%d bots), jogadores %s" % [t_fase, c.sim.mode, c.sim.P.size(), bots, str(c.sim.net.roster.filter(func(e): return int(e["peer"]) > 0).map(func(e): return e["n"]))])
				c.sim.auto_play = true
				muda("jogando")
			elif t_fase > 120.0:
				falha("a partida 3D não começou")
				return fim()
		"jogando":
			var c = cena3d()
			if c == null:
				falha("a cena 3D sumiu no meio da partida")
				return fim()
			if t_fase >= 12.0:
				passo("partida 3D: estado %s, zona %.2f, enviando estados ao amigo (último pacote %d bytes)" % [c.sim.state, float(c.sim.zone_k), c.sim.net.snap_size])
				c.sim.finish_match(true)
				c.sim.go_hub()
				passo("anfitrião terminou a partida e volta para a sala")
				muda("volta")
		"volta":
			var m = principal()
			if m != null and m.net.role == "host" and m.lan_open and m.net.order.size() >= 2 and t_fase > 2.0:
				passo("de volta à sala: %d jogadores %s, modo %s, partidas na sala %d (botão REVANCHE)" % [m.net.order.size(), str(m.net.order.map(func(id): return m.net.players[id]["n"])), m.net.lobby_mode, m.net.partidas_na_sala])
				muda("fim")
			elif t_fase > 60.0:
				falha("não voltou para a sala com os 2 jogadores")
				return fim()
		"fim":
			if t_fase > 4.0:
				return fim()
	return false


func amigo_3d() -> bool:
	match fase:
		"inicio":
			if t_fase < 1.0:
				return false
			entrar_hub("Amigo")
			muda("procura")
		"procura":
			var lista: Array = g.net.descoberta.lista()
			if lista.is_empty() or str(lista[0]["modo"]) != "ascensao":
				if t_fase > 40.0:
					falha("a sala de Ascensão não apareceu na lista")
					return fim()
				return false
			var s: Dictionary = lista[0]
			passo("sala na lista: %s | mapa %s | modo %s | %d/%d | ping %d ms" % [s["n"], s["mapa"], g.UILAN.nome_modo(s["modo"]), s["jog"], s["max"], s["ping"]])
			g.UILAN.click(g, g.UILAN.sala_rect(0).get_center())
			muda("espera_3d")
		"espera_3d":
			if g.net.role == "client" and g.net.players.has(g.multiplayer.get_unique_id()) and not bool(g.net.players[g.multiplayer.get_unique_id()].get("pronto", false)):
				g.UILAN.click(g, g.UILAN.ready_btn().get_center())
				passo("amigo deu pronto")
			var c = cena3d()
			if c != null and c.sim != null and c.sim.net.in_match:
				passo("amigo na partida 3D: modo %s, %d lutadores, eu sou %s" % [c.sim.mode, c.sim.P.size(), c.sim.P[0].pname])
				for o in c.sim.P:
					if str(o.pname) == "Christopher":
						passo("Coleção do anfitrião vista pelo amigo na partida: ícone '%s', emote '%s', título '%s'" % [str(o.icone), str(o.emote_eq), str(o.get("title"))])
						if str(o.icone) != "ico_heroi_mag" or str(o.emote_eq) != "emote_gg":
							falha("o amigo não recebeu o ícone/emote equipados do anfitrião")
				snaps_1 = c.sim.net.snaps_rx
				c.sim.net.force_input = [1.0, 0.3, 300.0, 200.0, true, false]
				muda("jogando")
			elif t_fase > 150.0:
				falha("o amigo não entrou na partida 3D")
				return fim()
		"jogando":
			var c = cena3d()
			if c != null and c.sim != null:
				snaps_1 = maxi(snaps_1, 0)
				if c.sim.net.snaps_rx > 0:
					set_meta("snaps", c.sim.net.snaps_rx - snaps_1)
				# print da tela do amigo no meio da partida (a pasta vem de --print)
				var ip := OS.get_cmdline_user_args().find("--print")
				if ip >= 0 and t_fase > 7.0 and not has_meta("printou"):
					set_meta("printou", true)
					root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[ip + 1])
					passo("print da tela do amigo salvo")
			var m = principal()
			if m != null:
				passo("amigo voltou para a sala depois da partida: estados recebidos %d" % int(get_meta("snaps", 0)))
				if int(get_meta("snaps", 0)) < 60:
					falha("poucos estados chegaram na partida 3D")
				muda("sala")
			elif t_fase > 120.0:
				falha("o amigo não voltou da partida 3D")
				return fim()
		"sala":
			var m = principal()
			if m != null and m.net.players.size() >= 2 and m.lan_open:
				passo("amigo de volta na sala: jogadores %s, modo %s" % [str(m.net.order.map(func(id): return m.net.players[id]["n"])), m.net.lobby_mode])
				var h: Dictionary = m.net.players[m.net.order[0]]
				passo("Coleção do anfitrião na sala do amigo: ícone '%s', emote '%s', título '%s'" % [str(h.get("icone", "")), str(h.get("emote", "")), str(h.get("title", ""))])
				if str(h.get("icone", "")) != "ico_heroi_mag" or str(h.get("title", "")) != "Ascendido":
					falha("a sala do amigo não mostra o ícone/título do anfitrião")
				muda("fim")
			elif t_fase > 60.0:
				falha("o amigo não recebeu a sala de volta")
				return fim()
		"fim":
			if t_fase > 2.0:
				return fim()
	return false


func _print_cartas(nome: String) -> void:
	var ip := OS.get_cmdline_user_args().find("--print")
	if ip < 0:
		return
	var pasta := str(OS.get_cmdline_user_args()[ip + 1]).get_base_dir()
	root.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


func fim() -> bool:
	print("RESULTADO [%s] %s (%d passos, %d falhas)" % [papel, "ok" if falhas.is_empty() else "falhou", passos.size(), falhas.size()])
	var m = principal()
	if m != null:
		m.net.leave()
	quit(0 if falhas.is_empty() else 1)
	return true
