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

const SUPA := preload("res://nucleo/supabase_cliente.gd")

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


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--papel")
	if i >= 0 and i + 1 < a.size():
		papel = a[i + 1]
	var im := a.find("--modo")
	if im >= 0 and im + 1 < a.size():
		modo = a[im + 1]
	node_added.connect(_conta_local)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g   # como no jogo: trocar de cena libera a cena principal


# O teste entra sem login. Com o online ligado, a volta da partida 3D exige conta
# confirmada e para na tela de login. Cada cena recria o cliente, então desligamos
# o online em todos, só na memória deste teste e antes de o main conferir a volta.
func _conta_local(no: Node) -> void:
	if no is SUPA:
		no.config["ligado"] = false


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
	var cena = cena3d()
	if cena != null and cena.is_node_ready() and not cena.has_meta("rede_verificada"):
		cena.set_meta("rede_verificada", true)
		var receptor = cena.get_node_or_null("Sim/Net")
		if receptor == null or receptor.role != ("host" if papel == "anfitriao" else "client"):
			falha("Sim/Net indisponível no primeiro quadro da cena 3D")
			return fim()
		passo("Sim/Net disponível no primeiro quadro")
	t += delta
	t_fase += delta
	if t > 400.0:
		falha("tempo esgotado na fase " + fase)
		return fim()
	return anfitriao_3d() if papel == "anfitriao" else amigo_3d()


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
			var alvo := "ascensao" if modo == "ascensao" else "caos"
			if g.net.role != "host":
				falha(g.net.status)
				return fim()
			if not g.UILAN.config_aberta:
				g.UILAN.click(g, g.UILAN.config_btn().get_center())
			g.UILAN.click(g, g.UILAN.mode_rect(0 if alvo == "ascensao" else 1).get_center())
			if g.net.sala_cfg.get("draft", true):
				g.UILAN.click(g, g.UILAN.toggle_rect(2).get_center())
			g.UILAN.click(g, g.UILAN.config_btn().get_center())
			if g.net.sala_cfg.get("modo") != alvo or g.net.sala_cfg.get("draft", true):
				falha("Configuração da sala incorreta")
				return fim()
			passo("Sala criada em " + alvo)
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
				if modo == "caos1v1" and (bots != 0 or c.sim.P.size() != 2):
					falha("Caos deveria ter dois jogadores sem bots")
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
				partidas += 1
				if m.net.partidas_na_sala != partidas:
					falha("Contador de partidas incorreto")
				if m.state == "pos":
					m.go_hub()
				g = m
				muda("fim" if partidas == 2 else "comecar")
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
			if lista.is_empty():
				if t_fase > 40.0:
					falha("a sala não apareceu na lista")
					return fim()
				return false
			var s: Dictionary = lista[0]
			passo("sala na lista: %s | mapa %s | modo %s | %d/%d | ping %d ms" % [s["n"], s["mapa"], g.UILAN.nome_modo(s["modo"]), s["jog"], s["max"], s["ping"]])
			g.UILAN.click(g, g.UILAN.sala_rect(0).get_center())
			muda("espera_3d")
		"espera_3d":
			if is_instance_valid(g) and g.net.role == "client" and g.net.players.has(g.multiplayer.get_unique_id()) and not bool(g.net.players[g.multiplayer.get_unique_id()].get("pronto", false)):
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
				set_meta("snaps", 0)
				snaps_1 = c.sim.net.snaps_rx
				c.sim.net.force_input = [1.0, 0.3, 300.0, 200.0, true, false]
				muda("jogando")
			elif t_fase > 150.0:
				falha("o amigo não entrou na partida 3D")
				return fim()
		"jogando":
			var c = cena3d()
			if c != null and c.sim != null:
				if c.sim.state == "fim":
					c.sim.fim_continuar()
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
				partidas += 1
				if m.state == "pos":
					m.go_hub()
				g = m
				muda("fim" if partidas == 2 else "espera_3d")
			elif t_fase > 60.0:
				falha("o amigo não recebeu a sala de volta")
				return fim()
		"fim":
			if t_fase > 2.0:
				return fim()
	return false


func fim() -> bool:
	print("RESULTADO [%s] %s (%d passos, %d falhas)" % [papel, "ok" if falhas.is_empty() else "falhou", passos.size(), falhas.size()])
	var m = principal()
	if m != null:
		m.net.leave()
	quit(0 if falhas.is_empty() else 1)
	return true
