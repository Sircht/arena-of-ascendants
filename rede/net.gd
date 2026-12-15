extends Node
# PARTIDAS EM REDE (LAN, Hamachi, Radmin VPN, ZeroTier...): um PC HOSPEDA a sala e os outros ENTRAM pelo IP.
#
# Como funciona:
# - O anfitrião roda a partida de verdade (a mesma simulação do jogo contra bots).
# - Cada convidado manda só os comandos (WASD, mira, clique, Q/E/R/SHIFT) e recebe o estado da luta
#   cerca de 30 vezes por segundo (lutadores, projéteis, áreas, placar), junto com os efeitos e sons.
# - Vagas sem jogador viram bots. Quem cair no meio da partida vira bot também.
# Porta UDP 7777 (o Windows pode pedir para liberar no firewall na primeira vez: aceite em "redes privadas").
# Modos em rede: 1x1, 3x3 e CAOS 1v1 (Modo Caos com cartas, zona e rounds, só os dois jogadores, sem bots). Ao terminar, cada PC grava a partida (XP, ouro, materiais) na própria conta.

const COL := preload("res://nucleo/colecao.gd")
const PORT := 7777
const MAX_PEERS := 5
const SNAP_DT := 1.0 / 30.0
var partida_id := ""
const VERSION := "aoa-lan-9"   # aoa-lan-9: pacote beta tester na Coleção (moldura e adorno de nome em my_info, c_visual, sala, seleção, roster e boletim, validados por lista de ids conhecidos; bots sem pacote); aoa-lan-8: seleção de heróis da sala com herói único por time decidido no anfitrião (h_selecao, c_sel_olhar, c_sel_confirmar, h_sel_aviso) e carregamento versus com progresso real de cada jogador (c_carga, h_carga); aoa-lan-7: resultado final autoritativo por partida (gid, boletim), Coleção (icone, emote, c_visual, tecla T) e ouro validado no anfitrião (h_end val, id_partida); aoa-lan-6: cartas escolhidas na tela de cada jogador (h_cartas, c_carta, c_rerolar, h_rivais); aoa-lan-5: chat por canal
# campos do lutador que não vão pela rede (referências e coisas que só o anfitrião usa)
const SKIP := ["ai_tg", "dmg_by", "push_list", "dhits", "ai_t", "ai_sd", "ai_st", "ai_fire", "ai_nx", "ai_ny", "ai_nt", "ai_tg_t", "ai_nivel", "ai_pausa", "ai_path", "ai_path_t", "ai_path_alvo", "ai_linha_ok", "ai_linha_t", "ai_linha_alvo", "ai_tiro_ok", "ai_tiro_t", "ai_visto", "ai_passeio", "ai_passeio_t", "ai_chk_t", "ai_ult_pos", "ai_preso", "ai_fuga", "ai_fuga_t", "ai_lado", "ai_recua", "ai_desv_t", "ai_ult_t", "buf", "peer", "okx", "oky", "cd", "cd_prev"]
const CD_KEYS := ["b", "q", "e", "s", "r", "p"]   # recargas vão junto com os números
# faixas que só fazem sentido para quem jogou (o anfitrião) e não são repetidas nos outros PCs
const HOST_ONLY_BANNERS := ["DE VOLTA!", "IMPECÁVEL!", "NO LIMITE!", "VOCÊ CAIU", "K.O.!"]
const BOT_NAMES := ["Bram", "Kael", "Mira", "Orin", "Vex", "Tess", "Dorn", "Lio"]
# tudo que chega de um convidado passa pela validação (o cliente nunca é autoridade)
const VAL := preload("res://rede/validacao.gd")
const CHAT := preload("res://rede/chat.gd")
const DESCOBERTA := preload("res://rede/descoberta.gd")   # lista de salas na LAN/Radmin (UDP 7778/7779)   # chat com abas: roteamento, antispam e filtro no anfitrião
const NOME_MAX := 20
const ASCENSAO_LUTADORES := 6   # Ascensão em rede: jogadores da sala + bots até 6
const MODOS_SALA := ["1x1", "3x3", "caos1v1", "ascensao", "ascensao1v1"]
const MODOS_ASCENSAO := ["ascensao", "ascensao1v1"]   # os dois rodam na cena 3D; só o primeiro completa com bots


static func cfg_modo(modo: String) -> Dictionary:
	var f := FileAccess.open("res://data/modos_rede.json", FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		return d.get("modos", {}).get(modo, {})
	return {}
const CENA_3D := "res://arena3d/jogo_base.tscn"
# SELEÇÃO DE HERÓIS (modos em equipe 1x1 e 3x3 na sala): a regra fica em rede/selecao_herois.gd.
const SELECAO := preload("res://rede/selecao_herois.gd")
const SEL_LAYOUT := "res://data/selecao_layout.json"   # "regras": tempo da seleção, etc.
const SEL_MODOS := ["1x1", "3x3"]
# PREVISÃO DE MOVIMENTO (convidado): o seu herói anda na hora, sem esperar o anfitrião responder.
# Quando chega o estado do anfitrião, o convidado parte da posição oficial e refaz os comandos que o
# anfitrião ainda não tinha usado. Se a conta não bater (empurrão, puxão, parede), a diferença some aos poucos.
const PREV_SUAVE := 15.0      # quão rápido some a diferença (maior = corrige mais seco)
const PREV_SALTO := 140.0     # diferença maior que isso (px): pula direto (renasceu, teleporte)
const PREV_HIST := 90         # quantos comandos guardar no máximo (~1,5 s a 60 fps)
const CHAT_MAX := 200         # teto bruto de rede; o limite de verdade é data/chat.json (limite_caracteres)

var g                         # main.gd
var role := ""                # "" (fora da rede), "host" ou "client"
var players := {}             # peer -> {n, cls, title, lv, team}
var order: Array = []         # peers na ordem em que entraram (anfitrião = 1 primeiro)
var lobby_mode := "1x1"
var chat_log: Array = []      # [quem, texto] (compatível com a sala LAN: últimas linhas)
var chat_msgs: Array = []     # mensagens com canal {"id","c","a","tm","x","t"} que ESTE jogador pode ver
var chat_host = null          # anfitrião: rede/chat.gd (decide quem recebe cada mensagem)
var status := ""
var status_t := 0.0
var in_match := false
var roster: Array = []        # {peer, n, title, cls, team, slot}
var my_idx := 0               # convidado: posição do meu lutador na lista do anfitrião
var inputs := {}              # anfitrião: peer -> [mx, my, ax, ay, fire, eh]
var snap_t := 0.0
var rid := 0                  # número do round (convidado refaz a câmera/efeitos quando muda)
var last_ip := ""
var descoberta                # rede/descoberta.gd (anuncia a sala / procura salas)
var partidas_na_sala := 0     # anfitrião: partidas já jogadas nesta sala (o botão vira REVANCHE)
var _fields: Array = []
var _num: Array = []          # campos numéricos do lutador (vão juntos num pacote de floats)
var _num_t: Array = []        # tipo de cada um (TYPE_FLOAT / TYPE_INT / TYPE_BOOL)
var _oth: Array = []          # o resto (textos, listas, dicionários): só vai quando muda
var _oth_last := {}           # anfitrião: último "resto" enviado de cada lutador
var _snap_n := 0
var _host_order: Array = []   # convidado: lutadores na ordem do anfitrião
var _targets := {}            # convidado: posição de destino de cada lutador (suaviza o movimento)
var _got_snap := false
var snaps_rx := 0             # quantos estados chegaram (teste)
var snap_size := 0            # tamanho do último estado enviado (bytes, comprimido)
var force_input: Array = []   # teste automático: comandos fixos no lugar do teclado
var _press_rate := {}         # anfitrião: peer -> tempos das últimas teclas (limite por segundo)
var _chat_rate := {}          # anfitrião: peer -> tempos das últimas mensagens de chat
var _ping_rate := {}          # anfitrião: peer -> tempos dos últimos pings
var previsao := true          # convidado: liga a previsão de movimento do próprio herói
var _seq_in := {}             # anfitrião: peer -> número do último comando que chegou
var _ack := {}                # anfitrião: peer -> número do comando usado no último passo da simulação
var _seq := 0                 # convidado: número do último comando enviado
var _hist: Array = []         # convidado: comandos ainda não confirmados [n, mx, my, ax, ay, dt]
var _prevendo := false        # convidado: o meu herói está sendo previsto agora
var _pred := Vector2.ZERO     # convidado: posição prevista do meu herói
var _err := Vector2.ZERO      # convidado: diferença que ainda está sumindo (desenho = _pred + _err)
# seleção de heróis da sala (o anfitrião decide; o convidado só mostra)
var selecao = null            # anfitrião: rede/selecao_herois.gd (null = sem seleção agora)
var sel_estado := {}          # o que ESTE PC mostra (só o próprio time): jogadores, tempo, bloqueados
var sel_relogio := 0.0        # segundos desde o último estado (o relógio da tela anda sozinho)
var sel_aviso := ""           # código do último aviso (ex.: "repetido"); a tela traduz
var sel_aviso_t := 0.0
var _sel_pronta := false      # anfitrião: a seleção acabou e o start() pode montar a partida
var _sel_envio_t := 0.0
var _sel_rate := {}           # anfitrião: peer -> tempos dos últimos pedidos da seleção
var _bot_herois := {}         # anfitrião: time -> heróis escolhidos para os bots daquele time
# carregamento versus: progresso REAL de cada jogador (etapas concluídas / total), por peer
var carga := {}               # peer -> fração 0..1 (o anfitrião junta e manda para todos)
var _carga_env := -1.0        # convidado: última fração enviada
var _carga_rate := {}


func _ready() -> void:
	descoberta = DESCOBERTA.new()
	descoberta.name = "Descoberta"
	descoberta.net = self
	add_child(descoberta)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)


func active() -> bool:
	return role != ""


func playing() -> bool:
	return role != "" and in_match


func is_client_match() -> bool:
	return role == "client" and in_match


func say_status(s: String) -> void:
	status = s
	status_t = 5.0


# ---------------------------------------------------------------- abrir / entrar / sair
func host() -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PEERS)
	if err != OK:
		return "Não deu para abrir a sala na porta %d (já tem outro jogo usando?)." % PORT
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = "host"
	players = {1: my_info()}
	players[1]["team"] = 0
	order = [1]
	chat_log = []
	chat_msgs = []
	chat_host = CHAT.new()
	partidas_na_sala = 0
	descoberta.parar_busca()
	var aviso: String = descoberta.abrir_anuncio()
	add_chat("", "Sala aberta. Ela aparece na lista de quem clicar em ENTRAR; o IP também serve.")
	if aviso != "":
		add_chat("", aviso)
	return ""


func join(ip: String) -> String:
	leave()
	if descoberta != null:
		descoberta.parar_busca()
	ip = ip.strip_edges()
	if ip == "":
		return "Digite o IP do anfitrião."
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
	if err != OK:
		return "IP inválido."
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = "client"
	last_ip = ip
	players = {}
	order = []
	chat_log = []
	chat_msgs = []
	chat_host = CHAT.new()
	say_status("Conectando em %s..." % ip)
	return ""


func leave() -> void:
	if multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	role = ""
	in_match = false
	if descoberta != null:
		descoberta.fechar_anuncio()
	g.TEL.lan_group(g, "")
	players = {}
	order = []
	inputs = {}
	_press_rate = {}
	_chat_rate = {}
	_host_order = []
	_targets = {}
	_seq_in = {}
	_ack = {}
	_sel_limpar()
	carga = {}
	_limpar_previsao()
	if g != null:
		g.fx.rec = null
		g.sfx.rec = null


func my_info() -> Dictionary:
	var lv := 1
	if g.accounts != null and g.acc_name != "":
		lv = int(g.accounts.level_of(int(g.prof.get("xp", 0)))[0])
	var vis: Dictionary = COL.visual(g.prof) if g.prof is Dictionary else {}
	return {"n": g.acc_name if g.acc_name != "" else "Jogador", "cls": g.my_cls, "title": g.acc_title, "lv": lv, "team": 0, "v": VERSION, "pocao": g.my_pocao, "guild": str(g.get("acc_guild")) if g.get("acc_guild") != null else "",
		"icone": str(vis.get("icone", "")), "emote": str(vis.get("emote", "")),
		"moldura": str(vis.get("moldura", "")), "adorno": str(vis.get("adorno", ""))}


# Coleção: só passa id que existe (imagem de perfil, emote, moldura ou adorno do pacote beta);
# o resto vira "" (nada inventado pela rede)
static func visual_valido(info: Dictionary) -> Dictionary:
	var ic := str(info.get("icone", "")).substr(0, 48)
	if ic != "" and COL.item(ic).is_empty():
		ic = ""
	var em := str(info.get("emote", "")).substr(0, 24)
	if em != "" and COL.texto_emote(em) == "":
		em = ""
	var mo := str(info.get("moldura", "")).substr(0, 48)
	if mo != "" and not COL.id_valido("moldura", mo):
		mo = ""
	var ad := str(info.get("adorno", "")).substr(0, 48)
	if ad != "" and not COL.id_valido("adorno", ad):
		ad = ""
	return {"icone": ic, "emote": em, "moldura": mo, "adorno": ad}


# Coleção: o convidado trocou imagem, emote ou título com a sala aberta
@rpc("any_peer", "call_remote", "reliable")
func c_visual(info: Dictionary) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	var v := visual_valido(info)
	players[id]["icone"] = v["icone"]
	players[id]["emote"] = v["emote"]
	players[id]["moldura"] = v["moldura"]
	players[id]["adorno"] = v["adorno"]
	players[id]["title"] = VAL.limpar_texto(info.get("title", ""), 40)
	send_lobby()


## Chamado pela aba Coleção depois de equipar: atualiza a sala (anfitrião ou convidado).
func avisar_visual() -> void:
	if role == "host" and players.has(1):
		var v := visual_valido(my_info())
		players[1]["icone"] = v["icone"]
		players[1]["emote"] = v["emote"]
		players[1]["moldura"] = v["moldura"]
		players[1]["adorno"] = v["adorno"]
		players[1]["title"] = g.acc_title
		send_lobby()
	elif role == "client":
		c_visual.rpc_id(1, my_info())


# IPs desta máquina que os amigos podem usar
static func my_ips() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		var s := str(a)
		if s.contains(":") or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		var kind := "rede local"
		if s.begins_with("25."):
			kind = "Hamachi"
		elif s.begins_with("26."):
			kind = "Radmin VPN"
		elif s.begins_with("100."):
			kind = "Tailscale/VPN"
		out.append([s, kind])
	out.sort_custom(func(a, b): return a[1] != "rede local" and b[1] == "rede local")
	return out


# ---------------------------------------------------------------- sinais
func _on_peer_connected(id: int) -> void:
	if role == "client" and id == 1:
		return


func _on_connected() -> void:
	say_status("Conectado! Entrando na sala...")
	c_hello.rpc_id(1, my_info())


func _on_failed() -> void:
	say_status("Não conectou. Confira o IP, se o anfitrião abriu a sala e o firewall dele.")
	role = ""
	multiplayer.multiplayer_peer = null


func _on_server_gone() -> void:
	var was := in_match
	leave()
	say_status("O anfitrião fechou a sala.")
	if g.state == "selecao":
		_sel_limpar()
		g.state = "hub"
	if was and g.state in ["vs", "play", "over"]:
		g.res_text = "A conexão com o anfitrião caiu."
		g.go_hub()
	g.lan_open = true


func _on_peer_disconnected(id: int) -> void:
	if role != "host":
		return
	var nome := str(players.get(id,{}).get("n",""))
	if players.has(id):
		players.erase(id)
		order.erase(id)
		inputs.erase(id)
		_seq_in.erase(id)
		_ack.erase(id)
	_press_rate.erase(id)
	_chat_rate.erase(id)
	if chat_host != null:
		chat_host.esquecer(id)
	carga.erase(id)
	if selecao != null and not selecao.fechada:
		_sel_saiu(id, nome)
	if in_match:
		for m in g.P:
			if m.peer == id:
				m.peer = 0
				if lobby_mode == "ascensao1v1":
					m.bot = false   # sem bots neste modo: quem saiu fica parado, não vira bot
					m.title = "saiu"
				else:
					m.bot = true
					m.title = "saiu · BOT"
		for e in roster:
			if e["peer"] == id:
				e["peer"] = 0
	# O ENet pode notificar mais de uma saída no mesmo poll. Só reenviar
	# depois que a lista de conexões tiver sido atualizada por inteiro.
	_avisar_saida.call_deferred(nome, multiplayer.multiplayer_peer)


func _avisar_saida(nome:String, sala:MultiplayerPeer) -> void:
	if role != "host" or sala != multiplayer.multiplayer_peer:
		return
	if nome != "":
		add_chat("", "%s saiu da sala." % nome)
	send_lobby()


# ---------------------------------------------------------------- sala (lobby)
@rpc("any_peer", "call_remote", "reliable")
func c_hello(info: Dictionary) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if str(info.get("v", "")) != VERSION:
		h_reject.rpc_id(id, "Versão diferente do jogo. Os dois PCs precisam da mesma versão.")
		return
	if in_match:
		h_reject.rpc_id(id, "A partida já começou. Espere acabar e entre de novo.")
		return
	if players.has(id):
		send_lobby()   # voltou da partida 3D (Ascensão): só reenvia a sala
		return
	var max_jog := int(cfg_modo(lobby_mode).get("jogadores_max", 6))
	if players.size() >= max_jog:
		h_reject.rpc_id(id, "Sala cheia (%d jogadores)." % max_jog)
		return
	var n := VAL.limpar_texto(info.get("n", "Jogador"), NOME_MAX)
	if n == "":
		n = "Jogador"
	for k in players:
		if str(players[k]["n"]).to_lower() == n.to_lower():
			n = n.substr(0, NOME_MAX - 3) + "#" + str(id % 100)
	var cls = info.get("cls", "war")
	if not VAL.escolha_valida("cls", cls, g.ORDER):
		cls = g.ORDER[0]
	var pc = info.get("pocao", "cura")
	if not VAL.escolha_valida("pocao", pc, []):
		pc = "cura"
	var lv_in = info.get("lv", 1)
	var lv := clampi(int(lv_in), 1, 999) if typeof(lv_in) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(lv_in)) else 1
	var t0 := order.filter(func(p): return int(players[p]["team"]) == 0).size()
	var vis := visual_valido(info)
	players[id] = {"n": n, "cls": cls, "title": VAL.limpar_texto(info.get("title", ""), 40), "lv": lv, "team": 1 if t0 > order.size() - t0 else 0, "pocao": pc, "guild": VAL.limpar_texto(info.get("guild", ""), 24),
		"icone": vis["icone"], "emote": vis["emote"], "moldura": vis["moldura"], "adorno": vis["adorno"]}
	order.append(id)
	add_chat("", "%s entrou na sala." % n)
	g.sfx.play("lockin", -6.0)
	send_lobby()
	if chat_host != null:
		h_chat_hist.rpc_id(id, chat_host.historico_para(id, int(players[id]["team"]), str(players[id].get("guild", ""))))


@rpc("authority", "call_remote", "reliable")
func h_reject(why: String) -> void:
	say_status(why)
	leave()


@rpc("authority", "call_remote", "reliable")
func h_lobby(d: Dictionary) -> void:
	players = d["players"]
	order = d["order"]
	lobby_mode = d["mode"]


func send_lobby() -> void:
	if role == "host":
		h_lobby.rpc({"players": players, "order": order, "mode": lobby_mode})


# aviso do jogo (entrou, saiu, abate). Só o anfitrião gera; vai para todos ou para "para".
func add_chat(_who: String, s: String, canal := "sistema", para: Array = []) -> void:
	if chat_host == null:
		chat_host = CHAT.new()
	if role == "host":
		_rotear(chat_host.sistema(canal, s, _jogadores_chat(), _agora(), para))
	elif role == "":
		chat_local_jogador(canal, s, "", "", -1)


func _agora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _jogadores_chat() -> Dictionary:
	var j := {}
	for id in players:
		j[id] = {"n": players[id].get("n", "?"), "team": int(players[id].get("team", -1)), "guild": str(players[id].get("guild", ""))}
	return j


# entrega cada mensagem só para quem pode ver (equipe não vaza, sussurro só para os dois)
func _rotear(r: Dictionary) -> void:
	if not r.get("ok", false):
		return
	for id in r["para"]:
		if int(id) == 1:
			_chat_local(r["msg"])
		elif multiplayer.has_multiplayer_peer() and int(id) in multiplayer.get_peers():
			h_chat.rpc_id(int(id), r["msg"])


@rpc("authority", "call_remote", "reliable")
func h_chat(msg: Dictionary) -> void:
	_chat_local(msg)


@rpc("authority", "call_remote", "reliable")
func h_chat_hist(lista: Array) -> void:
	chat_msgs = []
	chat_log = []
	for m in lista:
		if m is Dictionary:
			_chat_local(m)


## Mensagem local fora de rede (solo, bots e testes da interface).
func chat_local_jogador(canal: String, texto: String, alvo: String, autor: String, time: int) -> void:
	var maior := 0
	for m in chat_msgs:
		maior = maxi(maior, int(m.get("id", 0)))
	var msg := {"id": maior + 1, "c": canal, "a": autor, "tm": time, "x": texto, "t": _agora()}
	if canal == "sussurro":
		msg["alvo"] = alvo
	_chat_local(msg)


func _chat_local(msg: Dictionary) -> void:
	chat_msgs.append(msg)
	chat_msgs = chat_msgs.slice(-200)
	chat_log.append([str(msg.get("a", "")), str(msg.get("x", ""))])
	chat_log = chat_log.slice(-40)


# convidado ou anfitrião mudam o próprio herói/time
func _heroi_repetido(id: int, cls: String) -> bool:
	# Ascensão 1v1: herói único, decidido no anfitrião
	if lobby_mode != "ascensao1v1":
		return false
	for outro in players:
		if outro != id and str(players[outro].get("cls", "")) == cls:
			return true
	return false


func set_me(k: String, v) -> void:
	if role == "host":
		if k == "cls" and _heroi_repetido(1, str(v)):
			say_status("Ascensão 1v1: esse herói já é do oponente.")
			return
		players[1][k] = v
		send_lobby()
	elif role == "client":
		c_set.rpc_id(1, k, v)


@rpc("any_peer", "call_remote", "reliable")
func c_set(k: String, v) -> void:
	if role != "host" or in_match:
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id) and VAL.escolha_valida(k, v, g.ORDER):
		if k == "cls" and _heroi_repetido(id, str(v)):
			return
		players[id][k] = v
		send_lobby()


func host_set_team(id: int, team: int) -> void:
	if role == "host" and players.has(id):
		players[id]["team"] = team
		send_lobby()


func host_set_mode(m: String) -> void:
	if role == "host" and m in MODOS_SALA:
		lobby_mode = m
		send_lobby()


# canal: "geral", "equipe", "guild" ou "sussurro" (alvo = nome). Sistema e combate só o anfitrião gera.
func send_chat(s: String, canal := "geral", alvo := "") -> void:
	s = VAL.limpar_texto(s, CHAT_MAX)
	if s == "":
		return
	if role == "host":
		_chat_from(1, canal, s, alvo)
	elif role == "client":
		c_chat.rpc_id(1, canal, s, alvo)


@rpc("any_peer", "call_remote", "reliable")
func c_chat(canal, s, alvo) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	# trava bruta de rede (antes de qualquer trabalho); o antispam fino fica em rede/chat.gd
	if not players.has(id) or not VAL.pode_apertar(_chat_rate, id, _agora(), 3):
		return
	_chat_from(id, canal, s, alvo)


func _chat_from(id: int, canal, s, alvo) -> void:
	if chat_host == null:
		chat_host = CHAT.new()
	var r: Dictionary = chat_host.receber(id, canal, s, alvo, _jogadores_chat(), _agora())
	if not r.get("ok", false):
		if str(r.get("erro", "")) != "":
			add_chat("", str(r["erro"]), "sistema", [id])   # aviso só para quem mandou
		return
	_rotear(r)
	if in_match and r["msg"]["c"] == "geral":
		# balão em cima do lutador vai no snapshot para todos: só para o canal geral
		for m in g.P:
			if (id == 1 and m == g.P[0]) or (id != 1 and m.peer == id):
				g.say(m, r["msg"]["x"])


# ---------------------------------------------------------------- começar a partida (anfitrião)
func can_start() -> String:
	var t := [0, 0]
	for id in order:
		t[int(players[id]["team"])] += 1
	if order.size() < 2:
		return "Espere alguém entrar na sala."
	if lobby_mode == "1x1":
		if order.size() != 2 or t[0] != 1 or t[1] != 1:
			return "1x1: precisa de exatamente 2 jogadores, um em cada time."
	elif lobby_mode == "caos1v1":
		if order.size() != 2:
			return "Caos 1v1: precisa de exatamente 2 jogadores (você e o amigo)."
	elif lobby_mode == "ascensao1v1":
		if order.size() != 2:
			return "Ascensão 1v1 sem bots: esperando oponente humano (2 jogadores)."
		if str(players[order[0]]["cls"]) == str(players[order[1]]["cls"]):
			return "Ascensão 1v1: cada um com um herói diferente."
	elif lobby_mode == "ascensao":
		pass   # Ascensão: todos contra todos no mapa 3D; vagas até 6 viram bots
	else:
		if t[0] > 3 or t[1] > 3:
			return "3x3: no máximo 3 por time."
	return ""


func start() -> String:
	var why := can_start()
	if why != "":
		return why
	# ASCENSÃO: a partida é na cena 3D (arena3d/jogo_base.tscn). Todos trocam de cena com o
	# estado da sala; lá, quando todos carregaram, o anfitrião chama start() de novo.
	# 1x1 e 3x3: antes da partida, todos escolhem o herói na tela de seleção (sem repetir no time)
	if lobby_mode in SEL_MODOS and not g.render3d and not _sel_pronta:
		_iniciar_selecao()
		return ""
	_sel_pronta = false
	if lobby_mode in MODOS_ASCENSAO and not g.render3d:
		for id in order:
			if id != 1:
				h_ir3d.rpc_id(id)
		_trocar_para_3d()
		return ""
	roster = []
	var slots := [0, 0]
	# o anfitrião joga sempre no time 0 (a simulação conta o placar a partir dele): se ele escolheu o outro lado, inverte todos
	var flip := int(players[1]["team"]) == 1
	var caos1v1 := lobby_mode == "caos1v1"
	var ascensao := lobby_mode in MODOS_ASCENSAO
	if caos1v1 or ascensao:
		flip = false   # Caos 1v1 / Ascensão: cada um é o seu lado, sem times para escolher
	# o anfitrião é sempre o primeiro (P[0] neste PC)
	for id in order:
		var p: Dictionary = players[id]
		var tm := int(p["team"])
		if flip:
			tm = 1 - tm
		if caos1v1:
			tm = 0 if id == 1 else 1
		if ascensao:
			# todos contra todos: cada lutador é o seu time (mesma regra do Modo Caos contra bots)
			var i := roster.size()
			roster.append({"peer": id, "n": p["n"], "title": p["title"], "cls": p["cls"], "team": i, "slot": i, "pocao": p.get("pocao", "cura"), "icone": p.get("icone", ""), "emote": p.get("emote", ""), "moldura": p.get("moldura", ""), "adorno": p.get("adorno", "")})
			continue
		roster.append({"peer": id, "n": p["n"], "title": p["title"], "cls": p["cls"], "team": tm, "slot": slots[tm], "pocao": p.get("pocao", "cura"), "icone": p.get("icone", ""), "emote": p.get("emote", ""), "moldura": p.get("moldura", ""), "adorno": p.get("adorno", "")})
		slots[tm] += 1
	if lobby_mode == "ascensao":
		# só a Ascensão completa vagas com bots; a Ascensão 1v1 fica só com os dois humanos
		var nomes: Array = BOT_NAMES.duplicate()
		nomes.shuffle()
		while roster.size() < ASCENSAO_LUTADORES:
			var i := roster.size()
			roster.append({"peer": 0, "n": nomes.pop_back(), "title": "BOT", "cls": g.ORDER[randi() % g.ORDER.size()], "team": i, "slot": i, "pocao": ["cura", "escudo"][randi() % 2], "icone": "", "emote": "", "moldura": "", "adorno": ""})
	if lobby_mode == "3x3":
		var names: Array = BOT_NAMES.duplicate()
		names.shuffle()
		for tm in range(2):
			# o time no roster pode estar invertido (anfitrião sempre no 0); os bots seguem o time da sala
			var tm_sala := 1 - tm if flip else tm
			while slots[tm] < 3:
				var usados: Array = roster.filter(func(e): return e["team"] == tm).map(func(e): return e["cls"])
				roster.append({"peer": 0, "n": names.pop_back(), "title": "BOT", "cls": _heroi_bot(tm_sala, usados), "team": tm, "slot": slots[tm], "pocao": ["cura", "escudo"][randi() % 2], "icone": "", "emote": "", "moldura": "", "adorno": ""})
				slots[tm] += 1
	var host_team := 0
	g.mode = lobby_mode
	g.modo3d = ascensao
	if caos1v1 or ascensao:
		# Modo Caos (cartas, zona, rounds rápidos e placar de pontos): Caos 1v1 só com os dois
		# jogadores; Ascensão no mapa 3D com vagas completadas por bots
		g.mode = "ffa"
		g.ffa_n = roster.size()
		g.ffa_duplas = false
	g.match_vs = "jogadores"
	g.my_cls = players[1]["cls"]
	g.ally_cls = roster.filter(func(e): return e["team"] == host_team and e["peer"] != 1).map(func(e): return e["cls"])
	g.foe_cls = roster.filter(func(e): return e["team"] != host_team).map(func(e): return e["cls"])
	g.enemy_cls = g.foe_cls[0]
	var map: String = g.map_for_mode("1x1" if caos1v1 or ascensao else g.mode)   # 1v1: arena menor (Ascensão: o mapa é o 3D)
	g.force_map = map
	in_match = true
	rid = 0
	inputs = {}
	_seq_in = {}
	_ack = {}
	_oth_last = {}
	g.lan_open = false
	# um id da partida, igual para todos da sala (o Glitchless junta as sessões de uma mesma partida)
	var gid := "lan_%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]
	partida_id = gid
	g.TEL.lan_group(g, gid)
	g.begin()
	g.force_map = ""
	for i in range(roster.size()):
		var e: Dictionary = roster[i]
		if e["peer"] > 1:
			h_start.rpc_id(e["peer"], {"mode": g.mode, "map": map, "roster": roster, "idx": i, "gid": gid, "tip": g.vs_tip, "lore": g.vs_lore, "lore_by": g.vs_lore_by})
	g.fx.rec = []
	g.sfx.rec = []
	return ""


# chamado por main.start_round: monta os lutadores com quem está na sala (vagas vazias = bots)
func build_fighters() -> Array:
	var old: Array = g.P
	var out: Array = []
	for e in roster:
		var m = g.make_team_fighter(e["cls"], e["team"], e["slot"])
		m.pname = e["n"]
		m.pocao_tipo = str(e.get("pocao", "cura"))
		m.title = e["title"]
		m.icone = str(e.get("icone", ""))
		m.emote_eq = str(e.get("emote", ""))
		m.moldura_eq = str(e.get("moldura", ""))
		m.adorno_eq = str(e.get("adorno", ""))
		m.peer = 0 if e["peer"] <= 1 else int(e["peer"])
		m.bot = e["peer"] == 0
		out.append(m)
	# 1x1: abates e dano continuam de um round para o outro
	if old.size() == out.size() and g.score[0] + g.score[1] > 0:
		for i in range(out.size()):
			for k in ["kills", "deaths", "assists", "dmg_done", "dmg_src"]:
				out[i].set(k, old[i].get(k))
	rid += 1
	return out


# o anfitrião terminou a partida: cada convidado grava a dele
func host_finish(left: bool) -> void:
	if not in_match:
		return
	in_match = false
	g.fx.rec = null
	g.sfx.rec = null
	for i in range(g.P.size()):
		var m = g.P[i]
		if m.peer > 1:
			var t: int = m.team
			var won := true
			var sc: Array
			if g.mode == "ffa":
				# Caos 1v1: vence quem fez mais pontos (desempate: rounds e abates, a mesma regra do Caos)
				won = g.ffa_rank(m) == 1 if not left else true
				var outro = g.P[0]
				sc = [int(m.pts), int(outro.pts)]
			else:
				sc = [g.score[t], g.score[1 - t]]
				won = left or sc[0] > sc[1]
			# ouro do convidado: o anfitrião manda os números e a id da partida (pagamento único)
			var val := {"k": int(m.kills), "a": int(m.assists), "dmg": int(m.dmg_done), "win": won,
				"rank": g.ffa_rank(m) if g.mode == "ffa" else 0, "dur": int(g.gtime - g.match_t0)}
			h_end.rpc_id(m.peer, {"won": won, "score": sc, "left": left,
				"gid": partida_id, "resultado": {} if left else g.boletim.final,
				"id_partida": "%s:%d" % [g.id_partida, m.peer], "val": val})
	g.lan_open = true
	partidas_na_sala += 1
	send_lobby()


# ---------------------------------------------------------------- partida: anfitrião
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func c_input(a: Array, n) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	var limpa := VAL.limpar_entrada(a)
	var seq := VAL.limpar_seq(n)
	if not limpa.is_empty() and seq >= 0:
		inputs[id] = limpa
		_seq_in[id] = seq


@rpc("any_peer", "call_remote", "reliable")
func c_press(k: String) -> void:
	if role != "host" or not in_match or not k in ["q", "e", "r", "s", "p", "t"]:
		return
	var id := multiplayer.get_remote_sender_id()
	if not VAL.pode_apertar(_press_rate, id, Time.get_ticks_msec() / 1000.0):
		return
	for m in g.P:
		if m.peer == id and k == "t":
			g.tocar_emote(m)   # emote: só visual, vale até caído
		elif m.peer == id and m.hp > 0.0:
			g.queue_press(m, k)


# antes de cada passo da simulação: comandos dos convidados nos lutadores deles
func apply_inputs() -> void:
	for m in g.P:
		if m.peer == 0:
			continue
		var a: Array = inputs.get(m.peer, [])
		# este passo usa o comando N: o estado que sair daqui já tem ele (o convidado refaz só os depois dele)
		_ack[m.peer] = int(_seq_in.get(m.peer, 0))
		if a.is_empty() or m.hp <= 0.0:
			m.mx = 0.0
			m.my = 0.0
			m.fire = false
			continue
		m.mx = clampf(float(a[0]), -1.0, 1.0)
		m.my = clampf(float(a[1]), -1.0, 1.0)
		m.ax = float(a[2])
		m.ay = float(a[3])
		m.fire = bool(a[4])
		m.eh = bool(a[5])


func host_update(delta: float) -> void:
	sel_relogio += delta
	sel_aviso_t = maxf(0.0, sel_aviso_t - delta)
	if role == "host" and selecao != null:
		selecao_passo(delta)
	if role != "host" or not in_match:
		return
	if not g.state in ["vs", "play", "over"]:
		return
	snap_t += delta
	# estado grande (3x3 com muita coisa na tela): 20 por segundo em vez de 30, para não picotar na VPN
	if snap_t < (SNAP_DT if snap_size < 1300 else 0.05):
		return
	snap_t = 0.0
	var raw := var_to_bytes(snapshot())
	var bytes := raw.compress(FileAccess.COMPRESSION_ZSTD)
	snap_size = bytes.size()
	if g.fx.rec == null:
		g.fx.rec = []
	g.fx.rec.clear()
	g.sfx.rec = []
	for e in roster:
		if e["peer"] > 1:
			h_snap.rpc_id(e["peer"], bytes, raw.size())


func fields() -> Array:
	if _fields.is_empty():
		var f = g.Fighter.new()
		for p in f.get_property_list():
			if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and not str(p["name"]) in SKIP:
				var n := str(p["name"])
				_fields.append(n)
				var t := typeof(f.get(n))
				if t in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL]:
					_num.append(n)
					_num_t.append(t)
				else:
					_oth.append(n)
	return _fields


func snapshot() -> Dictionary:
	var idx := {}
	for i in range(g.P.size()):
		idx[g.P[i]] = i
		idx["@" + str(g.P[i].pname)] = i
	fields()
	_snap_n += 1
	var ps: Array = []
	for i in range(g.P.size()):
		var m = g.P[i]
		var nums := PackedFloat32Array()
		nums.resize(_num.size() + CD_KEYS.size())
		for j in range(_num.size()):
			var v = m.get(_num[j])
			nums[j] = float(v) if typeof(v) != TYPE_FLOAT or is_finite(v) else 0.0
		for j in range(CD_KEYS.size()):
			nums[_num.size() + j] = float(m.cd.get(CD_KEYS[j], 0.0))
		var oth: Array = []
		for k in _oth:
			oth.append(enc(m.get(k), idx))
		# o resto só vai quando muda (e de meio em meio segundo, caso um pacote se perca)
		var hsh := hash(oth)
		if _oth_last.get(i, -1) == hsh and _snap_n % 15 != 0:
			ps.append([nums])
		else:
			_oth_last[i] = hsh
			ps.append([nums, oth])
	# último comando usado de cada lutador (0 = bot ou o anfitrião): o convidado confere a previsão por ele
	var ack := PackedInt32Array()
	for m in g.P:
		ack.append(int(_ack.get(m.peer, 0)) if m.peer > 1 else 0)
	var fxe: Array = []
	if g.fx.rec != null:
		for e in g.fx.rec:
			if e[0] == "banner" and str(e[1][0]) in HOST_ONLY_BANNERS:
				continue
			fxe.append([e[0], enc(e[1], idx)])
	return {"st": g.state, "rid": rid, "P": ps, "ack": ack, "proj": enc(g.proj, idx), "areas": enc(g.areas, idx), "walls": enc(g.walls, idx),
		"traps": enc(g.traps, idx), "txt": enc(g.txt, idx), "feed": enc(g.feed, idx), "buffs": enc(g.buffs, idx),
		"g": [g.score, g.rodada, g.rodada_t, g.round_end_t, g.match_t, g.zone_k, g.zone_from, g.zone_to, g.zone_anim, g.msg_t, g.res_text, g.gtime, g.team_kills, g.overtime],
		"fx": fxe, "sfx": g.sfx.rec if g.sfx.rec != null else []}


# lutadores viram {"__f": posição}; o resto que não dá para mandar (texturas, funções) vira null
func enc(v, idx: Dictionary):
	match typeof(v):
		TYPE_OBJECT:
			if v == null:
				return null
			if idx.has(v):
				return {"__f": idx[v]}
			# lutador de um round anterior (o 1x1 recria os lutadores a cada round): acha pelo nome
			if v is RefCounted and "pname" in v and idx.has("@" + str(v.pname)):
				return {"__f": idx["@" + str(v.pname)]}
			return null
		TYPE_ARRAY:
			var out: Array = []
			for x in v:
				out.append(enc(x, idx))
			return out
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				if typeof(k) == TYPE_OBJECT:
					continue
				out[k] = enc(v[k], idx)
			return out
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return null
	return v


func dec(v):
	match typeof(v):
		TYPE_ARRAY:
			var out: Array = []
			for x in v:
				out.append(dec(x))
			return out
		TYPE_DICTIONARY:
			if v.size() == 1 and v.has("__f"):
				var i := int(v["__f"])
				return _host_order[i] if i >= 0 and i < _host_order.size() else null
			var out := {}
			for k in v:
				out[k] = dec(v[k])
			return out
	return v


# ---------------------------------------------------------------- partida: convidado
@rpc("authority", "call_remote", "reliable")
func h_start(d: Dictionary) -> void:
	roster = d["roster"]
	my_idx = int(d["idx"])
	in_match = true
	_got_snap = false
	rid = -1
	g.lan_open = false
	partida_id = str(d.get("gid", ""))
	g.boletim.ativo = false
	g.boletim.final = {}
	g.TEL.lan_group(g, partida_id)
	g.mode = d["mode"]
	g.modo3d = g.render3d
	if g.mode == "ffa":
		g.ffa_n = roster.size()
		g.ffa_duplas = false
	g.match_vs = "jogadores"
	if not g.render3d:
		g.load_arena(d["map"])
	var me: Dictionary = roster[my_idx]
	g.my_cls = me["cls"]
	var foes: Array = roster.filter(func(e): return e["team"] != me["team"])
	g.enemy_cls = foes[0]["cls"] if not foes.is_empty() else g.my_cls
	g.foe_cls = foes.map(func(e): return e["cls"])
	g.ally_cls = roster.filter(func(e): return e["team"] == me["team"] and e != me).map(func(e): return e["cls"])
	g.vs_tip = d.get("tip", "")
	g.vs_lore = d.get("lore", "")
	g.vs_lore_by = d.get("lore_by", "")
	g.score = [0, 0]
	g.best_combo = 0
	g.match_t0 = g.gtime
	g.mstats = {}
	g.adm_used = false
	_make_fighters()
	_limpar_previsao()
	_sel_limpar()
	carga = {}
	_carga_env = -1.0
	g.state = "vs"
	g.iniciar_versus()
	g.sfx.play("ultcast")


func _make_fighters() -> void:
	_host_order = []
	for e in roster:
		var m = g.make_team_fighter(e["cls"], e["team"], e["slot"])
		m.pname = e["n"]
		m.pocao_tipo = str(e.get("pocao", "cura"))
		m.title = e["title"]
		m.icone = str(e.get("icone", ""))
		m.emote_eq = str(e.get("emote", ""))
		m.moldura_eq = str(e.get("moldura", ""))
		m.adorno_eq = str(e.get("adorno", ""))
		_host_order.append(m)
	var P: Array = [_host_order[my_idx]]
	for i in range(_host_order.size()):
		if i != my_idx:
			P.append(_host_order[i])
	g.P = P
	_targets = {}


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func h_snap(bytes: PackedByteArray, raw: int) -> void:
	if role != "client" or not in_match:
		return
	var d = bytes_to_var(bytes.decompress(raw, FileAccess.COMPRESSION_ZSTD))
	if not d is Dictionary:
		return
	var ps: Array = d["P"]
	if ps.size() != _host_order.size():
		return
	var new_round: bool = int(d["rid"]) != rid
	rid = int(d["rid"])
	var keep_aim: String = g.P[0].aim
	var my_ox: float = _host_order[my_idx].x
	var my_oy: float = _host_order[my_idx].y
	fields()
	var xi := _num.find("x")
	var yi := _num.find("y")
	for i in range(ps.size()):
		var m = _host_order[i]
		var row: Array = ps[i]
		var ox: float = m.x
		var oy: float = m.y
		var nums: PackedFloat32Array = row[0]
		for j in range(mini(nums.size(), _num.size())):
			match _num_t[j]:
				TYPE_INT:
					m.set(_num[j], int(round(nums[j])))
				TYPE_BOOL:
					m.set(_num[j], nums[j] > 0.5)
				_:
					m.set(_num[j], nums[j])
		if nums.size() >= _num.size() + CD_KEYS.size():
			for j in range(CD_KEYS.size()):
				m.cd[CD_KEYS[j]] = nums[_num.size() + j]
		if row.size() > 1:
			var oth: Array = row[1]
			for j in range(mini(oth.size(), _oth.size())):
				m.set(_oth[j], dec(oth[j]))
		var tx: float = nums[xi]
		var ty: float = nums[yi]
		_targets[m] = Vector2(tx, ty)
		if i == my_idx:
			continue   # o meu herói é acertado depois, com a previsão
		# suaviza: começa de onde estava e anda até o destino (pula se for longe: renasceu, teleporte)
		if _got_snap and not new_round and Vector2(ox, oy).distance_to(Vector2(tx, ty)) < 140.0:
			m.x = ox
			m.y = oy
	g.P[0].aim = keep_aim
	var acks = d.get("ack", PackedInt32Array())
	var ack: int = int(acks[my_idx]) if my_idx < acks.size() else 0
	_reconciliar(_host_order[my_idx], ack, Vector2(my_ox, my_oy), new_round or not _got_snap)
	g.proj = dec(d["proj"])
	g.areas = dec(d["areas"])
	g.walls = dec(d["walls"])
	g.traps = dec(d["traps"])
	g.txt = dec(d["txt"])
	g.feed = dec(d["feed"])
	if d.has("buffs"):
		g.buffs = dec(d["buffs"])
	var gv: Array = d["g"]
	g.score = gv[0]
	g.rodada = gv[1]
	g.rodada_t = gv[2]
	g.round_end_t = gv[3]
	g.match_t = gv[4]
	g.zone_k = gv[5]
	g.zone_from = gv[6]
	g.zone_to = gv[7]
	g.zone_anim = gv[8]
	if g.mode in ["ffa", "3x3"]:
		g.receber_zona(g.rodada_t, g.zone_k)
	g.msg_t = gv[9]
	g.res_text = gv[10]
	g.team_kills = gv[12]
	g.overtime = gv[13]
	var st: String = d["st"]
	if st != g.state and st in ["vs", "play", "over"]:
		if st == "play" and g.state == "vs":
			new_round = true
		g.state = st
	if new_round and st == "play":
		g.fx = g.FX.new()
		g.snap_cam()
		g.in_buf.clear()
	for e in d["fx"]:
		g.fx.callv(e[0], dec(e[1]))
	for e in d["sfx"]:
		g.sfx.play(e[0], e[1], e[2])
	_got_snap = true
	snaps_rx += 1


# a cada quadro no convidado (no lugar da simulação): manda os comandos e anda com o que veio
func client_update(delta: float) -> void:
	if not is_client_match() or g.P.is_empty():
		return
	var m = g.P[0]
	var mx := 0.0
	var my := 0.0
	var fire := false
	var eh := false
	# teclado, mouse e controle (as teclas escolhidas em Configurações > Teclas e controle)
	var ctl: Dictionary = g.local_controls()
	if not g.chat_open and not g.pause_open:
		mx = ctl["mx"]
		my = ctl["my"]
		fire = ctl["fire"]
		eh = ctl["eh"]
	var mp: Vector2 = ctl["aim"]
	m.ax = mp.x
	m.ay = mp.y
	_seq += 1
	if not force_input.is_empty():
		c_input.rpc_id(1, force_input, _seq)
		mx = float(force_input[0])
		my = float(force_input[1])
	else:
		c_input.rpc_id(1, [mx, my, mp.x, mp.y, fire, eh], _seq)
	# guarda o comando até o anfitrião confirmar (o mesmo tempo de passo que a simulação usaria: g.DT)
	_hist.append([_seq, mx, my, mp.x, mp.y, g.DT])
	if _hist.size() > PREV_HIST:
		_hist = _hist.slice(-PREV_HIST)
	if _prevendo and pode_prever(m):
		# anda já, sem esperar o anfitrião
		m.x = _pred.x
		m.y = _pred.y
		passo_previsto(m, mx, my, mp.x, mp.y, g.DT)
		_pred = Vector2(m.x, m.y)
		_err *= exp(-PREV_SUAVE * delta)
		m.x = _pred.x + _err.x
		m.y = _pred.y + _err.y
	else:
		_prevendo = false
	var k := minf(1.0, delta * 18.0)
	for f in g.P:
		if f == m and _prevendo:
			continue
		if _targets.has(f):
			var t: Vector2 = _targets[f]
			f.x = lerpf(f.x, t.x, k)
			f.y = lerpf(f.y, t.y, k)
	for p in g.proj:
		p["x"] = float(p["x"]) + float(p.get("vx", 0.0)) * delta
		p["y"] = float(p["y"]) + float(p.get("vy", 0.0)) * delta
	for f in g.P:
		f.anim += delta


# ---------------------------------------------------------------- previsão de movimento (convidado)
func _limpar_previsao() -> void:
	_seq = 0
	_hist = []
	_prevendo = false
	_pred = Vector2.ZERO
	_err = Vector2.ZERO


# dá para prever o meu herói agora? Só andando: dash, atordoado, congelado, morto ou fora do round
# ficam com o anfitrião (o convidado só mostra o que chegou, suavizado como os outros lutadores).
func pode_prever(m) -> bool:
	return previsao and g.state == "play" and m.hp > 0.0 and m.dash <= 0.0 and m.stun <= 0.0 and m.frz <= 0.0


# um passo de movimento do meu herói, igual ao da simulação (main.andar + empurrão + cenário + chão)
func passo_previsto(m, mx: float, my: float, ax: float, ay: float, dt: float) -> void:
	m.mx = mx
	m.my = my
	m.ax = ax
	m.ay = ay
	var ox: float = m.x
	var oy: float = m.y
	m.x += m.kx * dt
	m.y += m.ky * dt
	var kk := pow(0.0005, dt)
	m.kx *= kk
	m.ky *= kk
	if m.lock <= 0.0 or m.blk:
		m.f = atan2(m.ay - m.y, m.ax - m.x)
	g.andar(m, dt)
	g.colidir_cenario(m)
	g.clamp_arena(m)
	if dt > 0.0:
		m.vx = (m.x - ox) / dt
		m.vy = (m.y - oy) / dt


# chegou o estado do anfitrião: parte da posição oficial (já em m.x/m.y) e refaz os comandos que ele
# ainda não tinha usado. A diferença para o que estava na tela vira _err e some aos poucos.
func _reconciliar(m, ack: int, na_tela: Vector2, pular: bool) -> void:
	_hist = _hist.filter(func(e): return int(e[0]) > ack)
	if not pode_prever(m):
		# sem previsão: igual aos outros lutadores (fica onde estava e anda até o destino)
		_prevendo = false
		if not pular and na_tela.distance_to(Vector2(m.x, m.y)) < PREV_SALTO:
			m.x = na_tela.x
			m.y = na_tela.y
		return
	for e in _hist:
		passo_previsto(m, e[1], e[2], e[3], e[4], e[5])
	_pred = Vector2(m.x, m.y)
	# renasceu, round novo ou teleporte: pula direto. Senão continua desenhando onde estava e a diferença some aos poucos.
	_err = Vector2.ZERO if pular or na_tela.distance_to(_pred) >= PREV_SALTO else na_tela - _pred
	_prevendo = true
	m.x = _pred.x + _err.x
	m.y = _pred.y + _err.y


func send_press(k: String) -> void:
	if is_client_match():
		c_press.rpc_id(1, k)


# ---------------------------------------------------------------- pings (só aviso visual, não mexe na partida)
func send_ping(tipo: String, x: float, y: float) -> void:
	if is_client_match():
		c_ping.rpc_id(1, tipo, x, y)


@rpc("any_peer", "call_remote", "reliable")
func c_ping(tipo, x, y) -> void:
	if role != "host" or not in_match:
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	var p := VAL.limpar_ping(tipo, x, y)
	if p.is_empty() or not VAL.pode_pingar(_ping_rate, id, Time.get_ticks_msec() / 1000.0):
		return
	host_ping(id, p[0], p[1], p[2])


# anfitrião: repassa o ping só para o time de quem pingou (peer 1 = o próprio anfitrião, que já desenhou o dele)
func host_ping(de: int, tipo: String, x: float, y: float) -> void:
	if role != "host":
		return
	var time := -1
	var quem := ""
	for e in roster:
		if e["peer"] == de:
			time = int(e["team"])
			quem = str(e["n"])
	if time < 0:
		return
	for e in roster:
		if e["peer"] > 1 and e["peer"] != de and int(e["team"]) == time:
			h_ping.rpc_id(e["peer"], tipo, x, y, quem)
	if de != 1 and not g.P.is_empty() and g.P[0].team == time:
		g.PINGS.criar(g, tipo, x, y, quem)


@rpc("authority", "call_remote", "reliable")
func h_ping(tipo, x, y, quem) -> void:
	if role != "client" or not in_match:
		return
	var p := VAL.limpar_ping(tipo, x, y)
	if not p.is_empty():
		g.PINGS.criar(g, p[0], p[1], p[2], VAL.limpar_texto(quem, NOME_MAX))


# latência até o anfitrião (ms). Anfitrião: a maior entre os convidados. -1 = fora da rede.
func latencia_ms() -> int:
	if not playing():
		return -1
	var mp := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if mp == null:
		return -1
	if role == "client":
		var pp := mp.get_peer(1)
		return int(pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if pp != null else -1
	var pior := -1
	for e in roster:
		if e["peer"] > 1:
			var pp := mp.get_peer(int(e["peer"]))
			if pp != null:
				pior = maxi(pior, int(pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
	return pior


@rpc("authority", "call_remote", "reliable")
func h_end(d: Dictionary) -> void:
	if role != "client" or not in_match or d.get("gid","") != partida_id:
		return
	var fim: Dictionary = d.get("resultado", {})
	if not d.get("left", false):
		if my_idx < 0 or my_idx >= fim.get("lista", []).size() or g.P.is_empty():
			return
		g.boletim.final = fim
		# O último snapshot de movimento é descartável e pode não ter chegado.
		var r: Dictionary = fim.lista[my_idx]
		g.P[0].kills = r.k
		g.P[0].deaths = r.d
		g.P[0].assists = r.a
		g.P[0].dmg_done = r.dano
	in_match = false
	var won: bool = d["won"]
	var sc: Array = d["score"]
	g.id_partida = str(d.get("id_partida", g.id_partida))
	g.ouro_val = d.get("val", {})
	if d.get("left", false):
		g.res_text = "O anfitrião saiu da partida. Vitória sua!"
	elif g.mode == "ffa":
		g.res_text = ("Você venceu o Caos 1v1! " if won else "Você perdeu o Caos 1v1. ") + "%d x %d pontos. Revanche: o anfitrião aperta REVANCHE na sala." % [sc[0], sc[1]]
	elif g.mode == "3x3":
		g.res_text = ("Vitória do seu time! " if won else "Derrota. ") + "%d x %d rounds   |   Você: %d/%d/%d" % [sc[0], sc[1], g.P[0].kills, g.P[0].deaths, g.P[0].assists]
	else:
		g.res_text = ("Você venceu a partida! " if won else "Você perdeu a partida. ") + "%d x %d" % [sc[0], sc[1]]
	g.score = sc
	g.finish_match(won)
	g.mostrar_resultado(my_idx)
	g.lan_open = true


# ---------------------------------------------------------------- Ascensão em rede (cena 3D)
# anfitrião -> convidados: "vamos para a partida 3D"
@rpc("authority", "call_remote", "reliable")
func h_ir3d() -> void:
	if role == "client":
		_trocar_para_3d()


# estado da sala que atravessa a troca de cena (a conexão ENet continua aberta)
func estado_sala() -> Dictionary:
	return {"role": role, "players": players, "order": order, "lobby_mode": lobby_mode,
		"last_ip": last_ip, "partidas_na_sala": partidas_na_sala}


func restaurar(d: Dictionary) -> void:
	role = str(d.get("role", ""))
	players = d.get("players", {})
	order = d.get("order", [])
	lobby_mode = str(d.get("lobby_mode", "1x1"))
	last_ip = str(d.get("last_ip", ""))
	partidas_na_sala = int(d.get("partidas_na_sala", 0))
	chat_log = []
	chat_msgs = []
	chat_host = CHAT.new()
	in_match = false
	if role == "host" and descoberta != null:
		descoberta.abrir_anuncio()


func _trocar_para_3d() -> void:
	Engine.set_meta("arena3d_rede", estado_sala())
	Engine.set_meta("arena3d_partida", {"acc_name": g.acc_name, "f_name": g.f_name, "acc_title": g.acc_title,
		"favs": g.favs, "is_adm": g.is_adm, "my_cls": g.my_cls, "diff": g.diff, "ffa_n": ASCENSAO_LUTADORES,
		"ffa_duplas": false, "my_pocao": g.my_pocao, "rede": true})
	in_match = false
	g.get_tree().change_scene_to_file(CENA_3D)


# convidado -> anfitrião: terminei de carregar a cena 3D
var prontos_3d := {}
@rpc("any_peer", "call_remote", "reliable")
func c_pronto3d() -> void:
	if role == "host":
		prontos_3d[multiplayer.get_remote_sender_id()] = true


func todos_prontos_3d() -> bool:
	for id in order:
		if id != 1 and not prontos_3d.has(id):
			return false
	return true


# ---------------------------------------------------------------- cartas entre rounds (sala em rede)
# O anfitrião sorteia as opções de cada jogador de outro PC e manda só para ele
# (h_cartas). O convidado escolhe na tela dele (c_carta) e o anfitrião aplica.
# Enquanto alguém ainda escolhe, o jogo fica parado. Cada escolha vai para a
# lista de rivais de todos (h_rivais), e a carta vai no estado do lutador.
const CARTAS_N := preload("res://nucleo/cartas.gd")
var cartas_pend := {}          # anfitrião: peer -> {m, opts, t, rolls}


func oferecer_cartas(m, opts: Array) -> void:
	if role != "host" or m == null or opts.is_empty():
		return
	var rolls := int(g.ccfg("rolar_de_novo", 2))
	cartas_pend[m.peer] = {"m": m, "opts": opts, "t": 0.0, "rolls": rolls}
	h_cartas.rpc_id(m.peer, {"ids": opts.map(func(c): return str(c.get("id", ""))), "rolls": rolls, "rivais": _rivais_ids(), "rerolagem": false})


func cartas_pendentes() -> bool:
	return role == "host" and not cartas_pend.is_empty()


# anfitrião: quem não escolheu a tempo (ou caiu) leva a escolha automática
func cartas_passo(delta: float) -> void:
	if role != "host":
		return
	var limite := float(g.ccfg("segundos_para_escolher", 15.0)) + 3.0
	for peer in cartas_pend.keys():
		var p: Dictionary = cartas_pend[peer]
		p["t"] = float(p["t"]) + delta
		if float(p["t"]) >= limite or not players.has(peer):
			var opts: Array = p["opts"]
			_aplicar_carta_remota(peer, opts.find(CARTAS_N.escolha_do_bot(g, p["m"], opts)))


func _aplicar_carta_remota(peer: int, i: int) -> void:
	if not cartas_pend.has(peer):
		return
	var p: Dictionary = cartas_pend[peer]
	var opts: Array = p["opts"]
	cartas_pend.erase(peer)
	if i < 0 or i >= opts.size():
		i = 0
	g.apply_card(p["m"], opts[i])
	CARTAS_N.bonus_de_round(g, p["m"])
	g.card_rivais.append({"m": p["m"], "c": opts[i]})
	enviar_rivais()


func _rivais_ids() -> Array:
	var r: Array = []
	for e in g.card_rivais:
		if e.get("m") != null:
			r.append({"n": str(e["m"].pname), "c": str(e["c"].get("id", ""))})
	# a carta que o anfitrião já escolheu também aparece para os outros
	if g.card_pick >= 0 and g.card_pick < g.card_opts.size() and not g.P.is_empty():
		r.append({"n": str(g.P[0].pname), "c": str(g.card_opts[g.card_pick].get("id", ""))})
	return r


func enviar_rivais() -> void:
	if role != "host" or not in_match:
		return
	h_rivais.rpc(_rivais_ids())


@rpc("any_peer", "call_remote", "reliable")
func c_carta(i) -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if not cartas_pend.has(id) or typeof(i) != TYPE_INT:
		return
	_aplicar_carta_remota(id, int(i))


@rpc("any_peer", "call_remote", "reliable")
func c_rerolar() -> void:
	if role != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if not cartas_pend.has(id):
		return
	var p: Dictionary = cartas_pend[id]
	if int(p["rolls"]) <= 0:
		return
	p["rolls"] = int(p["rolls"]) - 1
	p["opts"] = g.roll_cards(p["m"], (p["opts"] as Array).size())
	h_cartas.rpc_id(id, {"ids": (p["opts"] as Array).map(func(c): return str(c.get("id", ""))), "rolls": p["rolls"], "rivais": _rivais_ids(), "rerolagem": true})


@rpc("authority", "call_remote", "reliable")
func h_cartas(d: Dictionary) -> void:
	if role != "client":
		return
	var opts: Array = []
	for id in d.get("ids", []):
		var c = g.card_by_id(str(id))
		if c != null and not (c as Dictionary).is_empty():
			opts.append(c)
	if opts.is_empty():
		return
	g.card_opts = opts
	g.card_open = true
	g.card_rolls = int(d.get("rolls", 0))
	g.card_anim = 0.0
	if not bool(d.get("rerolagem", false)):
		g.card_t = 0.0
		g.card_pick = -1
		g.card_focus = -1
		g.sfx.play("riser")
	else:
		g.sfx.play("carta_rerola")
	h_rivais(d.get("rivais", []))


@rpc("authority", "call_remote", "reliable")
func h_rivais(lista) -> void:
	if role != "client" or typeof(lista) != TYPE_ARRAY:
		return
	var r: Array = []
	for e in lista:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var c = g.card_by_id(str(e.get("c", "")))
		if c == null or (c as Dictionary).is_empty():
			continue
		for m in g.P:
			if str(m.pname) == str(e.get("n", "")) and m != g.P[0]:
				r.append({"m": m, "c": c})
				break
	g.card_rivais = r


# ---------------------------------------------------------------- seleção de heróis da sala (1x1 e 3x3)
# SERVIDOR MANDA: o anfitrião guarda a seleção (rede/selecao_herois.gd) e decide cada pedido.
# O convidado manda só "quero olhar" (c_sel_olhar) e "quero confirmar" (c_sel_confirmar).
# Cada jogador recebe só o estado do PRÓPRIO time (h_selecao); quem tentou um herói já
# confirmado por aliado recebe o aviso só para ele (h_sel_aviso "repetido").
func _sel_regras() -> Dictionary:
	var L := {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(SEL_LAYOUT)) == OK and j.data is Dictionary:
		L = j.data
	var r = L.get("regras", {})
	return r if r is Dictionary else {}


func _iniciar_selecao() -> void:
	var lista: Array = []
	var t := [0, 0]
	for id in order:
		var p: Dictionary = players[id]
		t[int(p["team"])] += 1
		lista.append({"id": id, "n": p["n"], "team": int(p["team"]), "icone": p.get("icone", ""), "moldura": p.get("moldura", ""), "adorno": p.get("adorno", ""), "lv": p.get("lv", 1), "cls": p["cls"], "bot": false})
	if lobby_mode == "3x3":
		# vagas vazias viram bots: aparecem na coluna do time e escolhem por último, sem repetir
		var nomes: Array = BOT_NAMES.duplicate()
		for tm in range(2):
			for i in range(3 - t[tm]):
				lista.append({"id": -(tm * 10 + i + 1), "n": nomes[(tm * 3 + i) % nomes.size()], "team": tm, "icone": "", "moldura": "", "adorno": "", "lv": 1, "cls": "", "bot": true})
	selecao = SELECAO.new()
	selecao.iniciar(lista, g.ORDER, float(_sel_regras().get("tempo_s", 30.0)))
	_bot_herois = {}
	_sel_rate = {}
	g.lan_open = false
	g.state = "selecao"
	g.sfx.play("select")
	_enviar_selecao()


func _enviar_selecao() -> void:
	if selecao == null:
		return
	_sel_envio_t = 0.0
	for id in order:
		var team := int(players[id]["team"])
		var est: Dictionary = selecao.publico(team)
		if id == 1:
			_sel_receber(est)
		elif multiplayer.has_multiplayer_peer() and id in multiplayer.get_peers():
			h_selecao.rpc_id(id, est)


func _sel_receber(est: Dictionary) -> void:
	if not sel_estado.is_empty() and int(est.get("v", 0)) < int(sel_estado.get("v", 0)) and not est.get("fechada", false):
		return   # estado velho chegou atrasado
	sel_estado = est
	sel_relogio = 0.0


## Anfitrião: passo do relógio; quando acaba, guarda as escolhas e começa a partida.
func selecao_passo(delta: float) -> void:
	if selecao == null or g.state != "selecao":
		return
	_sel_envio_t += delta
	var fim: bool = selecao.passo(delta)
	if fim:
		_fechar_selecao()
	elif _sel_envio_t >= 1.0:
		_enviar_selecao()   # uma vez por segundo, para o relógio de todos ficar junto


func _fechar_selecao() -> void:
	_enviar_selecao()
	var esc: Dictionary = selecao.escolhas()
	_bot_herois = {0: [], 1: []}
	for e in selecao.jogadores:
		var j: Dictionary = selecao.jogadores[e]
		if j["bot"]:
			_bot_herois[int(j["team"])].append(str(j["cls"]))
		elif players.has(e):
			players[e]["cls"] = str(esc[e])
			if e == 1:
				g.my_cls = str(esc[e])
	selecao = null
	_sel_pronta = true
	var err := start()
	if err != "":
		_sel_pronta = false
		_sel_cancelar(err)


## Herói de um bot do time `tm_sala` (time da sala): o que a seleção escolheu para ele ou um que o time não tem.
func _heroi_bot(tm_sala: int, usados: Array) -> String:
	var lista: Array = _bot_herois.get(tm_sala, [])
	while not lista.is_empty():
		var c := str(lista.pop_front())
		if c in g.ORDER and not c in usados:
			return c
	var livres: Array = g.ORDER.filter(func(h): return not h in usados)
	if livres.is_empty():
		return g.ORDER[randi() % g.ORDER.size()]
	return livres[randi() % livres.size()]


func _sel_saiu(id: int, nome: String) -> void:
	if selecao.jogadores.has(id):
		selecao.jogadores[id]["bot"] = lobby_mode == "3x3"
		selecao.jogadores[id]["n"] = (nome if nome != "" else "Jogador") + " (saiu)"
		if lobby_mode != "3x3":
			selecao.jogadores.erase(id)
			selecao.ordem.erase(id)
		selecao.versao += 1
	if can_start() != "":
		_sel_cancelar(can_start())
	else:
		_enviar_selecao()


func _sel_cancelar(motivo: String) -> void:
	_sel_limpar()
	for id in order:
		if id != 1 and multiplayer.has_multiplayer_peer() and id in multiplayer.get_peers():
			h_sel_cancelar.rpc_id(id, motivo)
	g.state = "hub"
	g.lan_open = true
	say_status(motivo)
	send_lobby()


func _sel_limpar() -> void:
	selecao = null
	sel_estado = {}
	sel_aviso = ""
	_sel_pronta = false


## Este PC pediu para olhar um herói (clique simples na grade).
func sel_olhar(cls: String) -> void:
	if role == "host":
		_sel_pedido(1, "olhar", cls)
	elif role == "client":
		c_sel_olhar.rpc_id(1, cls)


## Este PC pediu para confirmar (botão CONFIRMAR, ENTER ou clique duplo).
func sel_confirmar(cls: String) -> void:
	if role == "host":
		_sel_pedido(1, "confirmar", cls)
	elif role == "client":
		c_sel_confirmar.rpc_id(1, cls)


@rpc("any_peer", "call_remote", "reliable")
func c_sel_olhar(cls) -> void:
	if role == "host":
		_sel_pedido(multiplayer.get_remote_sender_id(), "olhar", cls)


@rpc("any_peer", "call_remote", "reliable")
func c_sel_confirmar(cls) -> void:
	if role == "host":
		_sel_pedido(multiplayer.get_remote_sender_id(), "confirmar", cls)


## O anfitrião decide o pedido. Os pedidos são tratados um de cada vez, na ordem de chegada:
## se dois aliados confirmam o mesmo herói "juntos", o primeiro leva e o segundo recebe "repetido".
func _sel_pedido(id: int, tipo: String, cls) -> void:
	if selecao == null or not players.has(id):
		return
	if not VAL.escolha_valida("cls", cls, g.ORDER):
		_sel_avisar(id, "heroi_invalido")
		return
	if id != 1 and not VAL.pode_apertar(_sel_rate, id, _agora(), 10):
		return
	var erro: String = selecao.olhar(id, cls) if tipo == "olhar" else selecao.confirmar(id, cls)
	if erro != "":
		_sel_avisar(id, erro)
		return
	if tipo == "confirmar":
		g.sfx.play("lockin", -8.0)
	_enviar_selecao()


func _sel_avisar(id: int, codigo: String) -> void:
	if id == 1:
		_sel_aviso_local(codigo)
	elif multiplayer.has_multiplayer_peer() and id in multiplayer.get_peers():
		h_sel_aviso.rpc_id(id, codigo)


func _sel_aviso_local(codigo: String) -> void:
	sel_aviso = codigo
	sel_aviso_t = 3.5
	g.sfx.play("click", -2.0, 0.7)


@rpc("authority", "call_remote", "reliable")
func h_selecao(d: Dictionary) -> void:
	if role != "client":
		return
	if g.state != "selecao":
		g.lan_open = false
		g.state = "selecao"
		g.sfx.play("select")
	_sel_receber(d)


@rpc("authority", "call_remote", "reliable")
func h_sel_aviso(codigo) -> void:
	if role == "client" and typeof(codigo) == TYPE_STRING:
		_sel_aviso_local(VAL.limpar_texto(codigo, 24))


@rpc("authority", "call_remote", "reliable")
func h_sel_cancelar(motivo) -> void:
	if role != "client":
		return
	_sel_limpar()
	g.state = "hub"
	g.lan_open = true
	say_status(VAL.limpar_texto(motivo, 120))


# ---------------------------------------------------------------- carregamento versus (progresso real)
# Cada PC conta as etapas que ele mesmo terminou (nucleo/carregamento_partida.gd) e manda a fração
# para o anfitrião (c_carga). O anfitrião junta todas e manda para todos (h_carga). Bots
# carregam no PC do anfitrião, então seguem a barra do anfitrião. Nada aqui é inventado.
func informar_carga(frac: float) -> void:
	frac = clampf(frac, 0.0, 1.0)
	if role == "host" and in_match:
		if absf(float(carga.get(1, -1.0)) - frac) > 0.001:
			carga[1] = frac
			_enviar_carga()
	elif role == "client" and in_match:
		if absf(_carga_env - frac) >= 0.02 or (frac >= 1.0 and _carga_env < 1.0):
			_carga_env = frac
			c_carga.rpc_id(1, frac)


@rpc("any_peer", "call_remote", "reliable")
func c_carga(frac) -> void:
	if role != "host" or not in_match:
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id) or not typeof(frac) in [TYPE_FLOAT, TYPE_INT]:
		return
	if not is_finite(float(frac)) or not VAL.pode_apertar(_carga_rate, id, _agora(), 30):
		return
	# só sobe: o convidado não consegue "descarregar" nem passar de 100%
	carga[id] = maxf(float(carga.get(id, 0.0)), clampf(float(frac), 0.0, 1.0))
	_enviar_carga()


func _enviar_carga() -> void:
	for e in roster:
		if e["peer"] > 1 and multiplayer.has_multiplayer_peer() and int(e["peer"]) in multiplayer.get_peers():
			h_carga.rpc_id(e["peer"], carga)


@rpc("authority", "call_remote", "reliable")
func h_carga(d) -> void:
	if role != "client" or not d is Dictionary:
		return
	var limpo := {}
	for id in d:
		if typeof(id) == TYPE_INT and typeof(d[id]) in [TYPE_FLOAT, TYPE_INT]:
			limpo[id] = clampf(float(d[id]), 0.0, 1.0)
	carga = limpo


## Fração de carregamento do lutador da vaga `e` do roster (para o cartão dele no versus).
func carga_de(e: Dictionary) -> float:
	var peer := int(e.get("peer", 0))
	if peer <= 1:
		return float(carga.get(1, 0.0))   # anfitrião e bots (rodam no PC do anfitrião)
	return float(carga.get(peer, 0.0))


## Anfitrião: todos os jogadores de verdade terminaram de carregar?
func todos_carregados() -> bool:
	for e in roster:
		if int(e["peer"]) >= 1 and carga_de(e) < 1.0:
			if int(e["peer"]) > 1 and not (int(e["peer"]) in multiplayer.get_peers()):
				continue   # caiu: não segura a partida
			return false
	return true
