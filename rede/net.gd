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
const SKINS := preload("res://nucleo/skins_heroi.gd")   # skin por herói, para todos verem a de cada um
const PORT := 7777
const MAX_PEERS := 9   # capacidade máxima da sala (10) menos o anfitrião
const SNAP_DT := 1.0 / 30.0
var partida_id := ""
const VERSION := "aoa-lan-36"   # Pocao de Midas: midas_t no snapshot. A 35 trouxe Agilidade e Inabalável no snapshot. A 34 trouxe Sirius: energia, forma e feixe no lutador (sirius_*), c_press aceita "qs" e "qc". A 33 trouxe o Tekton: obeliscos, linhas acesas e pirâmide no lutador (tekton_*), tiro que dobra. A 32 trouxe a Solenne: canos, frasco e ult em chg_t, luz_cura e luz_fraco no lutador, fragmentos nos projéteis. A 31 trouxe o Duelo Real em outro plano de verdade: sem o cenário do mapa, anel maior e "plano" nas paredes. A 30 trouxe o Anthares: lâmina, marcha e Duelo Real no lutador (anthares_*, duelo_*). A 29 trouxe o Gravion: lâminas e marca no lutador (gravion_*), esfera e onda nos projéteis. A 28 trouxe ALT + skill: c_press aceita "q*", "e*" e "r*". A 27 trouxe a Aurelia liberada para todos (Égide e ult em chg_t). A 26 trouxe o símbolo da Marca da Morte pela skin de quem marcou (ves_marca_skin no snapshot). A 25 trouxe as passivas de Valeron e Lyra com Mori e guild_tag.
# aoa-lan-23: Elo do Mori liga vários aliados (sai mori_elo do snapshot, entra ml_n em chg_t) e a Vigília segura todo mundo no piso de vida; aoa-lan-22: Mori jogável (mori_elo e slow_forca no snapshot, Vigília, jardim e lanterna em chg_t); aoa-lan-21: lugar sorteado da zona no snapshot (zona_destino); aoa-lan-20: Disputa das Runas (modo runas na sala, runas no snapshot); aoa-lan-19: ferida e ferida_t no snapshot (carta Ferro em Brasa); aoa-lan-18: skin de cada jogador visível para todos (skins em my_info e c_visual, skin no roster, skin_eq no snapshot); aoa-lan-17: Atlas jogavel (atlas_placas e atlas_parado_t no snapshot, pilares nas walls); aoa-lan-16: sala de formato livre por cor e status no personagem (status_total e status_flash no snapshot); aoa-lan-14: Marca da Morte da Vesper sobre a cabeça (ves_marcado_t no snapshot); aoa-lan-13: Aion duas formas de verdade e Passo Anterior com relógio no chão (aion_marcador_x/y/ativo no snapshot, forma já ia desde a 12); aoa-lan-12: Aion duas formas (aion_forma no snapshot); aoa-lan-11: Aion jogável (campos aion_areia e aion_marcado_t e áreas temporais no snapshot; histórico e marca só no anfitrião); aoa-lan-10: roda de emotes com arte por herói (c_emote validado, balão no snapshot); aoa-lan-9: pacote beta tester na Coleção (moldura e adorno de nome em my_info, c_visual, sala, seleção, roster e boletim, validados por lista de ids conhecidos; bots sem pacote); aoa-lan-8: seleção de heróis da sala com herói único por time decidido no anfitrião (h_selecao, c_sel_olhar, c_sel_confirmar, h_sel_aviso) e carregamento versus com progresso real de cada jogador (c_carga, h_carga); aoa-lan-7: resultado final autoritativo por partida (gid, boletim), Coleção (icone, emote, c_visual, tecla T) e ouro validado no anfitrião (h_end val, id_partida); aoa-lan-6: cartas escolhidas na tela de cada jogador (h_cartas, c_carta, c_rerolar, h_rivais); aoa-lan-5: chat por canal
# campos do lutador que não vão pela rede (referências e coisas que só o anfitrião usa)
const SKIP := ["ai_tg", "dmg_by", "push_list", "atlas_rebocado", "dhits", "dojo_sim", "dgolpes", "dinicio", "dqueda_t", "dultima_queda_t", "dnova", "ai_t", "ai_sd", "ai_st", "ai_fire", "ai_nx", "ai_ny", "ai_nt", "ai_tg_t", "ai_nivel", "ai_pausa", "ai_path", "ai_path_t", "ai_path_alvo", "ai_linha_ok", "ai_linha_t", "ai_linha_alvo", "ai_tiro_ok", "ai_tiro_t", "ai_visto", "ai_passeio", "ai_passeio_t", "ai_chk_t", "ai_runa", "ai_ult_pos", "ai_preso", "ai_fuga", "ai_fuga_t", "ai_lado", "ai_recua", "ai_desv_t", "ai_esquiva", "ai_esquiva_t", "ai_retirada_t", "ai_ult_t", "ai_perfil", "ai_dec", "ai_dec_t", "buf", "em_si", "tiro_carregado_buf", "tiro_carregado_carga", "fire_antes", "peer", "okx", "oky", "cd", "cd_prev", "emote_cd", "ai_desvio", "ai_desvio_t", "atlas_peca"]
const CD_KEYS := ["b", "q", "e", "s", "r", "p", "f"]   # recargas vão junto com os números
# faixas que só fazem sentido para quem jogou (o anfitrião) e não são repetidas nos outros PCs
const HOST_ONLY_BANNERS := ["DE VOLTA!", "IMPECÁVEL!", "NO LIMITE!", "VOCÊ CAIU", "K.O.!"]
const BOT_NAMES := ["Bram", "Kael", "Mira", "Orin", "Vex", "Tess", "Dorn", "Lio"]
# tudo que chega de um convidado passa pela validação (o cliente nunca é autoridade)
const VAL := preload("res://rede/validacao.gd")
const CHAT := preload("res://rede/chat.gd")
const DESCOBERTA := preload("res://rede/descoberta.gd")   # lista de salas na LAN/Radmin (UDP 7778/7779)   # chat com abas: roteamento, antispam e filtro no anfitrião
const NOME_MAX := 20
const ASCENSAO_LUTADORES := 6   # Ascensão em rede: jogadores da sala + bots até 6
const CENA_3D := "res://arena3d/jogo_base.tscn"
# SELEÇÃO DE HERÓIS (modos em equipe 1x1 e 3x3 na sala): a regra fica em rede/selecao_herois.gd.
const SELECAO := preload("res://rede/selecao_herois.gd")
const SALA := preload("res://rede/sala_personalizada.gd")   # regra pura da sala personalizada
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
var lobby_mode := "ascensao"   # legado derivado da sala (descoberta e telas antigas)
var sala_cfg := {}             # nome, tem_senha, modo, capacidade, mapa, draft, codigo (sem a senha)
var sala_vagas: Array = []     # vaga -> {tipo: vazia/humano/bot, peer, dif, nome_bot, cor} mesma cor, mesma equipe
var _sala_senha := ""          # só no anfitrião; nunca vai para os convidados
var _senha_entrar := ""        # convidado: senha digitada para entrar
var _sala_rate := {}           # anfitrião: limite de pedidos na sala por peer
var _herois_sala := {}         # vaga -> herói decidido depois do iniciar (seleção ou sorteio)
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
var _emote_rate := {}         # anfitrião: peer -> tempo do último emote (antispam da roda do T)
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
const EscolhaSkins := preload("res://rede/selecao_skins.gd")
var fase_skins: EscolhaSkins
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
func host(nome_sala := "", senha := "") -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PEERS)
	if err != OK:
		return "Não deu para abrir a sala na porta %d (já tem outro jogo usando?)." % PORT
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	role = "host"
	sala_cfg = SALA.padrao(str(my_info().get("n", "")))
	if VAL.limpar_texto(nome_sala, 32) != "":
		sala_cfg["nome"] = VAL.limpar_texto(nome_sala, 32)
	_sala_senha = VAL.limpar_senha(senha)
	sala_cfg["tem_senha"] = _sala_senha != ""
	sala_vagas = SALA.vagas_novas(int(sala_cfg["capacidade"]))
	sala_vagas[0]["tipo"] = "humano"
	sala_vagas[0]["peer"] = 1
	_sincronizar_lobby_mode()
	players = {1: my_info()}
	players[1]["team"] = 0
	players[1]["vaga"] = 0
	players[1]["pronto"] = false
	order = [1]
	chat_log = []
	chat_msgs = []
	chat_host = CHAT.new()
	partidas_na_sala = 0
	descoberta.parar_busca()
	var aviso: String = descoberta.abrir_anuncio()
	add_chat("", "Sala aberta. Convide pelo código %s, pela lista de salas ou pelo IP." % str(sala_cfg["codigo"]))
	if aviso != "":
		add_chat("", aviso)
	return ""


func join(ip: String, senha := "") -> String:
	leave()
	_senha_entrar = VAL.limpar_senha(senha)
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
	sala_cfg = {}
	sala_vagas = []
	_sala_senha = ""
	_sala_rate = {}
	_herois_sala = {}
	inputs = {}
	_press_rate = {}
	_emote_rate = {}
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
	return {"n": g.acc_name if g.acc_name != "" else "Jogador", "cls": g.my_cls, "title": g.acc_title, "lv": lv, "team": 0, "v": VERSION, "pocao": g.my_pocao, "guild": g.acc_guild,
		"icone": str(vis.get("icone", "")), "emote": str(vis.get("emote", "")),
		"moldura": str(vis.get("moldura", "")), "adorno": str(vis.get("adorno", "")),
		"skins": SKINS.equipadas(g.prof) if g.prof is Dictionary else {}}


# Coleção: só passa id que existe (imagem de perfil, emote, moldura ou adorno do pacote beta, skins);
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
	return {"icone": ic, "emote": em, "moldura": mo, "adorno": ad, "skins": VAL.limpar_skins(info.get("skins", {}))}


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
	players[id]["skins"] = v["skins"]
	players[id]["title"] = VAL.limpar_texto(info.get("title", ""), 40)
	players[id]["guild"] = VAL.limpar_tag(info.get("guild", ""))
	send_lobby()


## Chamado pela aba Coleção depois de equipar: atualiza a sala (anfitrião ou convidado).
func avisar_visual() -> void:
	if role == "host" and players.has(1):
		var v := visual_valido(my_info())
		players[1]["icone"] = v["icone"]
		players[1]["emote"] = v["emote"]
		players[1]["moldura"] = v["moldura"]
		players[1]["adorno"] = v["adorno"]
		players[1]["skins"] = v["skins"]
		players[1]["title"] = g.acc_title
		players[1]["guild"] = g.acc_guild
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
	var info := my_info()
	info["senha"] = _senha_entrar
	c_hello.rpc_id(1, info)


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
		var vaga := SALA.vaga_do_peer(sala_vagas, id)
		if vaga >= 0:
			sala_vagas[vaga] = SALA.vaga_vazia(SALA.cor_da_vaga(sala_vagas, vaga))
		players.erase(id)
		order.erase(id)
		_reset_prontos()
		inputs.erase(id)
		_seq_in.erase(id)
		_ack.erase(id)
	_press_rate.erase(id)
	_emote_rate.erase(id)
	_chat_rate.erase(id)
	if chat_host != null:
		chat_host.esquecer(id)
	carga.erase(id)
	if selecao != null and (not selecao.fechada or fase_skins != null):
		_sel_saiu(id, nome)
	if in_match:
		for m in g.P:
			if m.peer == id:
				m.peer = 0
				if bool(sala_cfg.get("sem_bots", false)):
					m.bot = false   # sem bots: quem saiu fica parado, não vira bot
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
	if _sala_senha != "" and VAL.limpar_senha(info.get("senha", "")) != _sala_senha:
		h_reject.rpc_id(id, "Senha da sala incorreta.")
		return
	var vaga_livre := SALA.primeira_livre(sala_vagas)
	if vaga_livre < 0:
		h_reject.rpc_id(id, "Sala cheia. Não há vaga livre para jogador.")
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
	var vis := visual_valido(info)
	sala_vagas[vaga_livre]["tipo"] = "humano"
	sala_vagas[vaga_livre]["peer"] = id
	players[id] = {"n": n, "cls": cls, "title": VAL.limpar_texto(info.get("title", ""), 40), "lv": lv,
		"team": SALA.cor_da_vaga(sala_vagas, vaga_livre), "vaga": vaga_livre, "pronto": false, "pocao": pc,
		"guild": VAL.limpar_tag(info.get("guild", "")),
		"icone": vis["icone"], "emote": vis["emote"], "moldura": vis["moldura"], "adorno": vis["adorno"], "skins": vis["skins"]}
	order.append(id)
	_reset_prontos()   # entrou gente nova: todo mundo confirma de novo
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
	players = d.get("players", {})
	order = d.get("order", [])
	lobby_mode = str(d.get("mode", lobby_mode))
	sala_cfg = d.get("sala_cfg", {})
	sala_vagas = d.get("sala_vagas", [])


func send_lobby() -> void:
	if role == "host":
		h_lobby.rpc({"players": players, "order": order, "mode": lobby_mode,
			"sala_cfg": sala_cfg, "sala_vagas": sala_vagas})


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


# Na sala ninguém escolhe herói: seleção só depois que o dono inicia.
# Aqui só a poção do loadout pode mudar.
func set_me(k: String, v) -> void:
	if k != "pocao" or not VAL.escolha_valida(k, v, []):
		return
	if role == "host":
		players[1][k] = v
		send_lobby()
	elif role == "client":
		c_set.rpc_id(1, k, v)


@rpc("any_peer", "call_remote", "reliable")
func c_set(k: String, v) -> void:
	if role != "host" or in_match:
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id) and k == "pocao" and VAL.escolha_valida(k, v, []):
		players[id][k] = v
		send_lobby()


func _sincronizar_lobby_mode() -> void:
	# descoberta e telas antigas: o formato pelas cores ocupadas, ex.: 3x3x3
	var formato := SALA.formato_texto(sala_vagas)
	lobby_mode = formato if formato != "sem jogadores" else str(sala_cfg.get("modo", "ascensao"))


# O time de cada humano é a cor da vaga dele. Chamar depois de mexer em vagas ou cores.
func _sincronizar_times() -> void:
	for i in range(sala_vagas.size()):
		if str(sala_vagas[i].get("tipo", "")) == "humano":
			var peer := int(sala_vagas[i]["peer"])
			if players.has(peer):
				players[peer]["vaga"] = i
				players[peer]["team"] = SALA.cor_da_vaga(sala_vagas, i)


func _reset_prontos() -> void:
	for id in players:
		players[id]["pronto"] = false


func _sala_mudou() -> void:
	_reset_prontos()
	_sincronizar_lobby_mode()
	send_lobby()


# Dono muda nome, modo, capacidade, mapa e draft. Capacidade menor só se couber todo mundo.
func host_set_cfg(bruta: Dictionary) -> String:
	if role != "host" or in_match:
		return "Só o dono muda a sala."
	var mapas: Array = g.list_maps() if g != null and g.has_method("list_maps") else []
	if str(bruta.get("modo", "")) == "runas" and str(sala_cfg.get("modo", "")) != "runas":
		# dois times de cinco: abre as vagas e arruma as cores; quem quiser menos gente ajusta depois
		bruta = bruta.duplicate()
		bruta["capacidade"] = 2 * int(g.RUNAS.n("jogadores_por_time", 5))
		bruta["cores"] = "times"
	var nova := SALA.limpar_cfg(bruta, mapas, sala_cfg)
	if int(nova["capacidade"]) != int(sala_cfg.get("capacidade", 2)):
		var vagas := SALA.redimensionar_capacidade(sala_vagas, int(nova["capacidade"]))
		if vagas.is_empty():
			return "Não cabe todo mundo em %d vagas. Tire alguém ou um bot antes." % int(nova["capacidade"])
		sala_vagas = vagas
	sala_cfg = nova
	if bruta.has("cores") and str(bruta["cores"]) in ["times", "unicas"]:
		sala_vagas = SALA.aplicar_cores(sala_vagas, str(bruta["cores"]))
	_sincronizar_times()
	if bool(sala_cfg.get("sem_bots", false)):
		for i in range(sala_vagas.size()):
			if str(sala_vagas[i].get("tipo", "")) == "bot":
				sala_vagas[i] = SALA.vaga_vazia(SALA.cor_da_vaga(sala_vagas, i))
	_sala_mudou()
	return ""


# Compatibilidade com telas e ferramentas antigas.
func host_set_mode(m: String) -> void:
	match m:
		"1x1", "caos1v1":
			host_set_cfg({"modo": "caos", "capacidade": 2, "cores": "times"})
		"3x3":
			host_set_cfg({"modo": "caos", "capacidade": 6, "cores": "times"})
		"ascensao":
			host_set_cfg({"modo": "ascensao"})
		"ascensao1v1":
			host_set_cfg({"modo": "ascensao", "capacidade": 2, "cores": "times", "sem_bots": true})


func host_set_team(id: int, team: int) -> void:
	# formato livre: trocar de equipe é pintar a própria vaga com a cor da equipe
	if role != "host" or not players.has(id):
		return
	var vaga := SALA.vaga_do_peer(sala_vagas, id)
	if vaga >= 0:
		host_pintar_vaga(vaga, team)


# Pinta uma vaga com uma cor de equipe. O dono pinta qualquer vaga (a dele, a de
# bot e a vazia, para o próximo bot ou jogador já entrar naquela equipe).
func host_pintar_vaga(vaga: int, cor: int) -> String:
	if role != "host" or in_match or vaga < 0 or vaga >= sala_vagas.size():
		return "Não dá para trocar a cor agora."
	var limpa := SALA.cor_limpa(cor)
	if limpa < 0:
		return "Cor de equipe inválida."
	sala_vagas[vaga]["cor"] = limpa
	_sincronizar_times()
	_sala_mudou()
	return ""


# Convidado pede a cor da própria vaga, o dono valida e aplica.
func sala_pintar_minha_vaga(cor: int) -> void:
	if role == "host":
		var vaga := SALA.vaga_do_peer(sala_vagas, 1)
		if vaga >= 0:
			var err := host_pintar_vaga(vaga, cor)
			if err != "":
				say_status(err)
	elif role == "client":
		c_sala_acao.rpc_id(1, "cor", [SALA.vaga_do_peer(sala_vagas, multiplayer.get_unique_id()), cor])


# Move um humano para uma vaga livre. Vale para o dono mover qualquer um e para o
# convidado pedir a própria troca (c_sala_acao confere quem pediu).
func host_mover(peer: int, vaga: int) -> String:
	if role != "host" or in_match or not players.has(peer):
		return "Não dá para trocar de vaga agora."
	if vaga < 0 or vaga >= sala_vagas.size() or str(sala_vagas[vaga].get("tipo", "")) != "vazia":
		return "Essa vaga não está livre."
	var antiga := SALA.vaga_do_peer(sala_vagas, peer)
	if antiga < 0 or antiga == vaga:
		return ""
	var cor_antiga := SALA.cor_da_vaga(sala_vagas, antiga)
	sala_vagas[antiga] = SALA.vaga_vazia(cor_antiga)
	sala_vagas[vaga]["tipo"] = "humano"
	sala_vagas[vaga]["peer"] = peer
	_sincronizar_times()
	_sala_mudou()
	return ""


func host_bot_na_vaga(vaga: int) -> String:
	if bool(sala_cfg.get("sem_bots", false)):
		return "Sem bots nesta sala. Desligue o 1v1 sem bots para pôr bot."
	if role != "host" or in_match or vaga < 0 or vaga >= sala_vagas.size():
		return "Não dá para pôr bot agora."
	if str(sala_vagas[vaga].get("tipo", "")) != "vazia":
		return "Essa vaga não está livre."
	var usados: Array = sala_vagas.map(func(v): return str(v.get("nome_bot", "")))
	var nome := "Bot"
	for n in BOT_NAMES:
		if not n in usados:
			nome = n
			break
	sala_vagas[vaga]["tipo"] = "bot"   # bot entra na cor que o dono pintou na vaga
	sala_vagas[vaga]["peer"] = 0
	sala_vagas[vaga]["dif"] = 1
	sala_vagas[vaga]["nome_bot"] = nome
	_sala_mudou()
	return ""


func host_bot_dificuldade(vaga: int, dif: int) -> void:
	if role != "host" or vaga < 0 or vaga >= sala_vagas.size():
		return
	if str(sala_vagas[vaga].get("tipo", "")) == "bot" and dif in [0, 1, 2]:
		sala_vagas[vaga]["dif"] = dif
		_sala_mudou()


func host_tirar_bot(vaga: int) -> void:
	if role != "host" or vaga < 0 or vaga >= sala_vagas.size():
		return
	if str(sala_vagas[vaga].get("tipo", "")) == "bot":
		sala_vagas[vaga] = SALA.vaga_vazia(SALA.cor_da_vaga(sala_vagas, vaga))
		_sala_mudou()


func host_expulsar(peer: int) -> void:
	if role != "host" or peer <= 1 or not players.has(peer) or in_match:
		return
	var nome := str(players[peer].get("n", "Jogador"))
	h_reject.rpc_id(peer, "O dono da sala removeu você.")
	add_chat("", "%s foi removido da sala." % nome)
	_desconectar_depois(peer)


func _desconectar_depois(peer: int) -> void:
	await get_tree().create_timer(0.25).timeout
	if role == "host" and multiplayer.has_multiplayer_peer() and peer in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(peer)


# Este PC deu pronto ou tirou o pronto. O dono também precisa dar pronto.
func sala_pronto(pronto: bool) -> void:
	if role == "host" and players.has(1):
		players[1]["pronto"] = pronto
		send_lobby()
	elif role == "client":
		c_sala_acao.rpc_id(1, "pronto", pronto)


func sala_trocar_vaga(vaga: int) -> void:
	if role == "host":
		var err := host_mover(1, vaga)
		if err != "":
			say_status(err)
	elif role == "client":
		c_sala_acao.rpc_id(1, "vaga", vaga)


@rpc("any_peer", "call_remote", "reliable")
func c_sala_acao(acao, dados) -> void:
	if role != "host" or in_match:
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	var limite := int(SALA.dados().get("acoes_por_segundo", 8))
	if not VAL.pode_apertar(_sala_rate, id, _agora(), limite):
		return
	var pedido := VAL.limpar_acao_sala(acao, dados)
	if pedido.is_empty():
		return
	if pedido["acao"] == "pronto":
		players[id]["pronto"] = bool(pedido["pronto"])
		send_lobby()
	elif pedido["acao"] == "cor":
		# convidado só pinta a própria vaga, e só com troca livre ligada
		if not bool(sala_cfg.get("troca_livre", true)):
			add_chat("", "Mudança de equipe livre desligada. Peça para o dono trocar sua cor.", "sistema", [id])
			return
		if int(pedido["vaga"]) != SALA.vaga_do_peer(sala_vagas, id):
			return
		host_pintar_vaga(int(pedido["vaga"]), int(pedido["cor"]))
	elif pedido["acao"] == "vaga":
		if not bool(sala_cfg.get("troca_livre", true)):
			add_chat("", "Mudança de time livre desligada. Peça para o dono mover você.", "sistema", [id])
			return
		var err := host_mover(id, int(pedido["vaga"]))
		if err != "":
			add_chat("", err, "sistema", [id])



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
	return SALA.motivo_nao_iniciar(sala_cfg, sala_vagas, players, order)


func faltam_pronto() -> Array:
	return SALA.faltam_pronto(players, order)


# Draft desligado: sorteia heróis únicos dentro de cada cor, repetido entre
# cores é liberado (no todos contra todos, cada um tem a própria cor).
func _sortear_herois_sala() -> void:
	_herois_sala = {}
	var usados: Array = []
	var por_cor := {}
	for vaga in range(sala_vagas.size()):
		if str(sala_vagas[vaga].get("tipo", "")) == "vazia":
			continue
		var cor := SALA.cor_da_vaga(sala_vagas, vaga)
		var cor_usados: Array = por_cor.get(cor, [])
		var cls: String = g._pick_bot_hero(usados, cor_usados)
		_herois_sala[vaga] = cls
		cor_usados.append(cls)
		por_cor[cor] = cor_usados
		usados.append(cls)


func start() -> String:
	var why := can_start()
	if why != "":
		return why
	# Fluxo da sala personalizada: sala, todos prontos, dono inicia, seleção de herói
	# com herói único (se o draft estiver ligado), versus e partida.
	if bool(sala_cfg.get("draft", true)) and not _sel_pronta and not g.render3d:
		_iniciar_selecao()
		return ""
	var ascensao := str(sala_cfg.get("modo", "")) == "ascensao"
	if not g.render3d:  # só modo 3D: qualquer sala entra na cena 3D
		if not bool(sala_cfg.get("draft", true)):
			_sortear_herois_sala()
		_sel_pronta = true
		for id in order:
			if id != 1:
				h_ir3d.rpc_id(id)
		_trocar_para_3d()
		return ""
	if not bool(sala_cfg.get("draft", true)):
		_sortear_herois_sala()   # aleatório de verdade: sorteia de novo a cada início e revanche
	_sel_pronta = false
	var tamanho := int(sala_cfg.get("tamanho", 1))
	var flip := int(players[1]["team"]) == 1   # anfitrião joga no time 0 da simulação
	# cor de cada time na ordem da simulação (convidado recebe em sala_cfg no h_start)
	var cores_sala := SALA.limpar_cores(sala_cfg.get("cores_time", ["azul", "vermelho"]))
	sala_cfg["cores_sim"] = [cores_sala[1], cores_sala[0]] if flip else cores_sala
	roster = []
	# anfitrião primeiro (P[0] neste PC), depois as vagas na ordem da sala
	var ordem_vagas: Array = []
	var vaga_dono := SALA.vaga_do_peer(sala_vagas, 1)
	if vaga_dono >= 0:
		ordem_vagas.append(vaga_dono)
	for vaga in range(sala_vagas.size()):
		if vaga != vaga_dono and str(sala_vagas[vaga].get("tipo", "")) != "vazia":
			ordem_vagas.append(vaga)
	# runas: a simulação só conhece os times 0 e 1, qualquer que seja a cor escolhida na sala
	var runas := str(sala_cfg.get("modo", "")) == "runas"
	var lados: Array = SALA.equipes(sala_vagas).keys()
	lados.sort()
	var membros_por_cor := {}
	for vaga in ordem_vagas:
		var v: Dictionary = sala_vagas[vaga]
		var tm := SALA.cor_da_vaga(sala_vagas, vaga)   # o time do lutador é a cor da vaga
		if runas:
			tm = lados.find(tm)
		var slot := int(membros_por_cor.get(tm, 0))   # posição dentro da equipe, para o spawn por cor
		membros_por_cor[tm] = slot + 1
		var cls := str(_herois_sala.get(vaga, ""))
		if not cls in g.ORDER:
			cls = g.ORDER[0]
		if str(v["tipo"]) == "humano":
			var peer := int(v["peer"])
			var jog: Dictionary = players[peer]
			jog["cls"] = cls
			roster.append({"peer": peer, "n": jog["n"], "guild": str(jog.get("guild", "")), "title": jog["title"], "cls": cls, "team": tm,
				"slot": slot, "vaga": vaga, "dif": 1,
				"pocao": jog.get("pocao", "cura"), "icone": jog.get("icone", ""), "emote": jog.get("emote", ""),
				"moldura": jog.get("moldura", ""), "adorno": jog.get("adorno", ""),
				"skin": str(jog.get("skin_partida", (jog.get("skins", {}) as Dictionary).get(cls, "")))})
			jog.erase("skin_partida")   # a skin do herói que ele vai jogar
		else:
			var dif := clampi(int(v.get("dif", 1)), 0, 2)
			roster.append({"peer": 0, "n": str(v.get("nome_bot", "Bot")), "title": "BOT " + g.DIFF_NAMES[dif].to_upper(),
				"cls": cls, "team": tm, "slot": slot, "vaga": vaga, "dif": dif,
				"pocao": VAL.POCOES.bot(), "icone": "", "emote": "", "moldura": "", "adorno": "", "skin": ""})
	# Formato livre por cor na simulação de cartas/zona: ffa_duplas aqui quer
	# dizer placar, meta e vitória por equipe (cor), mesmo com equipe de um só.
	g.mode = "runas" if runas else "ffa"
	g.modo3d = true
	g.ffa_n = roster.size()
	g.ffa_duplas = not runas
	g.equipes_partida = [0, 1] if runas else lados
	g.match_vs = "jogadores"
	g.my_cls = str(roster[0]["cls"])
	var minha_cor := int(roster[0]["team"])
	g.ally_cls = roster.filter(func(e): return e["team"] == minha_cor and e["peer"] != 1).map(func(e): return e["cls"])
	g.foe_cls = roster.filter(func(e): return e["team"] != minha_cor).map(func(e): return e["cls"])
	g.enemy_cls = g.foe_cls[0]
	var mapa_escolhido := str(sala_cfg.get("mapa", ""))
	var map: String = mapa_escolhido if mapa_escolhido != "" and mapa_escolhido in g.list_maps() else g.map_for_mode("ffa")
	g.force_map = map
	in_match = true
	rid = 0
	inputs = {}
	_seq_in = {}
	_ack = {}
	_oth_last = {}
	g.lan_open = false
	var gid := "lan_%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]
	partida_id = gid
	g.TEL.lan_group(g, gid)
	g.begin()
	g.force_map = ""
	for i in range(roster.size()):
		var e: Dictionary = roster[i]
		if e["peer"] > 1:
			h_start.rpc_id(e["peer"], {"mode": g.mode, "map": map, "roster": roster, "idx": i, "gid": gid,
				"tip": g.vs_tip, "lore": g.vs_lore, "lore_by": g.vs_lore_by,
				"ffa_duplas": g.ffa_duplas, "sala_cfg": sala_cfg})
	g.fx.rec = []
	g.sfx.rec = []
	return ""


# chamado por main.start_round: monta os lutadores das vagas ocupadas (vaga vazia não entra)
func build_fighters() -> Array:
	var old: Array = g.P
	var out: Array = []
	for e in roster:
		var m = g.make_team_fighter(e["cls"], e["team"], e["slot"])
		m.pname = e["n"]
		m.guild_tag = str(e.get("guild", ""))
		m.pocao_tipo = str(e.get("pocao", "cura"))
		m.title = e["title"]
		m.icone = str(e.get("icone", ""))
		m.emote_eq = str(e.get("emote", ""))
		m.moldura_eq = str(e.get("moldura", ""))
		m.adorno_eq = str(e.get("adorno", ""))
		m.skin_eq = str(e.get("skin", ""))
		m.peer = 0 if e["peer"] <= 1 else int(e["peer"])
		m.bot = e["peer"] == 0
		m.ai_nivel = clampi(int(e.get("dif", 1)), 0, 2) if m.bot else -1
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
	_reset_prontos()
	_herois_sala = {}
	send_lobby()
	g.fx.rec = null
	g.sfx.rec = null
	for i in range(g.P.size()):
		var m = g.P[i]
		if m.peer > 1:
			var t: int = m.team
			var won := true
			var sc: Array
			if g.mode == "ffa":
				# meta de pontos por cor: o anfitrião decide, empate não é vitória de ninguém
				var venc: int = g.vencedor_pontos_final()
				won = (venc == t) if not left else true
				var rival := 0
				for cor in range(g.pontos_time.size()):
					if cor != t:
						rival = maxi(rival, g.pontos_do_time(cor))
				sc = [g.pontos_do_time(t), rival]
			else:
				sc = [g.pontos_do_time(t), g.pontos_do_time(1 - t)]
				won = left or g.vencedor_pontos_final() == t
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
	if not limpa.is_empty() and VAL.seq_nova(seq, int(_seq_in.get(id, -1))):
		inputs[id] = limpa
		_seq_in[id] = seq


@rpc("any_peer", "call_remote", "reliable")
func c_press(k: String) -> void:
	var limpa := VAL.limpar_tecla(k)
	if role != "host" or not in_match or limpa.is_empty():
		return
	k = limpa[0]
	var id := multiplayer.get_remote_sender_id()
	if not VAL.pode_apertar(_press_rate, id, Time.get_ticks_msec() / 1000.0):
		return
	for m in g.P:
		if m.peer == id and k == "t":
			g.tocar_emote(m)   # emote: só visual, vale até caído
		elif m.peer == id and m.hp > 0.0:
			g.queue_press(m, k, limpa[1])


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
	# com um Duelo Real aberto, cada efeito e som diz de quem é: a tela de quem está dentro só mostra os do plano dela
	var duelo: bool = g.P.any(func(m): return m.duelo_com != null)
	var fxe: Array = []
	if g.fx.rec != null:
		for e in g.fx.rec:
			if e[0] == "banner" and str(e[1][0]) in HOST_ONLY_BANNERS:
				continue
			fxe.append([e[0], enc(e[1], idx), enc(e[2], idx)] if duelo else [e[0], enc(e[1], idx)])
	var sons: Array = []
	for e in (g.sfx.rec if g.sfx.rec != null else []):
		sons.append([e[0], e[1], e[2], enc(e[3], idx)] if duelo else e.slice(0, 3))
	return {"runas": enc(g.runas, idx), "bau": enc(g.bau, idx), "bau_fim": g.bau_fim, "st": g.state, "rid": rid, "P": ps, "ack": ack, "proj": enc(g.proj, idx), "areas": enc(g.areas, idx), "walls": enc(g.walls, idx),
		"traps": enc(g.traps, idx), "txt": enc(g.txt, idx), "feed": enc(g.feed, idx), "buffs": enc(g.buffs, idx),
		"g": [g.score, g.rodada, g.rodada_t, g.round_end_t, g.match_t, g.zone_k, g.zone_from, g.zone_to, g.zone_anim, g.msg_t, g.res_text, g.gtime, g.team_kills, g.overtime, g.pontos_time, g.meta_pontos_partida, g.pontos_vencedor, g.pontos_encerrada, g.pontos_matchpoint, g.zona_destino],
		"fx": fxe, "sfx": sons}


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
var aguardando_mapa := false
var _inicio_pendente := {}

func mapa_pronto() -> void:
	aguardando_mapa = false
	if not _inicio_pendente.is_empty() and role == "client":
		h_start(_inicio_pendente)
	_inicio_pendente = {}


@rpc("authority", "call_remote", "reliable")
func h_start(d: Dictionary) -> void:
	# O anfitrião tem um tempo limite para esperar os convidados.
	if aguardando_mapa:
		_inicio_pendente = d
		return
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
	g.modo3d = true
	if g.mode == "ffa":
		g.ffa_n = roster.size()
		g.ffa_duplas = bool(d.get("ffa_duplas", false))
		g.equipes_partida = []
		for e in roster:
			if not int(e["team"]) in g.equipes_partida:
				g.equipes_partida.append(int(e["team"]))
		g.equipes_partida.sort()
	sala_cfg = d.get("sala_cfg", sala_cfg)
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
	g.pontos_time = []
	g.pontos_time.resize(SALA.total_cores())
	g.pontos_time.fill(0)
	g.runas = {}
	g.pontos_vencedor = -1
	g.pontos_encerrada = false
	g.pontos_matchpoint = []
	g.matchpoint_avisados = []
	g.matchpoint_rodada_avisada = []
	g.quase_avisado = false
	g.definir_meta_pontos(sala_cfg.get("meta_pontos", SALA.meta_padrao()))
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
		m.guild_tag = str(e.get("guild", ""))
		m.pocao_tipo = str(e.get("pocao", "cura"))
		m.title = e["title"]
		m.icone = str(e.get("icone", ""))
		m.emote_eq = str(e.get("emote", ""))
		m.moldura_eq = str(e.get("moldura", ""))
		m.adorno_eq = str(e.get("adorno", ""))
		m.skin_eq = str(e.get("skin", ""))
		m.bot = int(e.get("peer", 0)) == 0
		m.ai_nivel = clampi(int(e.get("dif", 1)), 0, 2) if m.bot else -1
		_host_order.append(m)
	var P: Array = [_host_order[my_idx]]
	for i in range(_host_order.size()):
		if i != my_idx:
			P.append(_host_order[i])
	g.desvincular_elenco()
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
	# Previsão do projétil: snapshot chega atrasado; avança pela metade do RTT
	# (teto em data/projeteis.json) e nunca volta atrás do que já estava na tela.
	var proj_novos: Array = dec(d["proj"])
	var avanco := clampf(float(maxi(0, latencia_ms())) * 0.0005, 0.0, float(g.projeteis_cfg().get("rede_previsao_maxima_s", 0.12)))
	var antigos := {}
	for p_ant in g.proj:
		if p_ant is Dictionary and p_ant.has("id"):
			antigos[int(p_ant["id"])] = p_ant
	for p_novo in proj_novos:
		if not p_novo is Dictionary:
			continue
		p_novo["x"] = float(p_novo.get("x", 0.0)) + float(p_novo.get("vx", 0.0)) * avanco
		p_novo["y"] = float(p_novo.get("y", 0.0)) + float(p_novo.get("vy", 0.0)) * avanco
		p_novo["dist"] = float(p_novo.get("dist", 0.0)) + Vector2(float(p_novo.get("vx", 0.0)), float(p_novo.get("vy", 0.0))).length() * avanco
		var p_ant = antigos.get(int(p_novo.get("id", -1)))
		if p_ant != null:
			var vel := Vector2(float(p_novo.get("vx", 0.0)), float(p_novo.get("vy", 0.0)))
			if vel.length() > 1.0:
				var atraso := (Vector2(float(p_ant["x"]), float(p_ant["y"])) - Vector2(float(p_novo["x"]), float(p_novo["y"]))).dot(vel.normalized())
				if atraso > 0.0 and atraso < 90.0:
					p_novo["x"] = float(p_novo["x"]) + vel.normalized().x * atraso
					p_novo["y"] = float(p_novo["y"]) + vel.normalized().y * atraso
	g.proj = proj_novos
	g.areas = dec(d["areas"])
	g.runas = dec(d.get("runas", {}))
	g.bau = dec(d.get("bau", {}))
	g.bau_fim = dec(d.get("bau_fim", {}))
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
		g.receber_zona(g.rodada_t, g.zone_k, int(gv[19]))
	g.msg_t = gv[9]
	g.res_text = gv[10]
	g.gtime = float(gv[11])   # o relógio é o do anfitrião: lâminas, obeliscos e lâmina acesa guardam horas dele
	g.team_kills = gv[12]
	g.overtime = gv[13]
	if gv.size() > 17:
		g.pontos_time = gv[14]
		g.meta_pontos_partida = int(gv[15])
		g.pontos_vencedor = int(gv[16])
		g.pontos_encerrada = bool(gv[17])
		if gv.size() > 18:
			g.pontos_matchpoint = gv[18]
	var st: String = d["st"]
	if st != g.state and st in ["vs", "play", "over"]:
		if st == "play" and g.state == "vs":
			new_round = true
		g.state = st
	if new_round and st == "play":
		g.novo_fx()
		if g.mode == "runas":
			g.HUD_RUNAS.comecar(g)
		g.snap_cam()
		g.in_buf.clear()
	for e in d["fx"]:
		g.vez_de(dec(e[2]) if e.size() > 2 else g.visao_quem())   # sem dono anotado: aparece
		g.fx.callv(e[0], dec(e[1]))
	for e in d["sfx"]:
		g.vez_de(dec(e[3]) if e.size() > 3 else null)
		g.sfx.play(e[0], e[1], e[2])
	g.vez_de(null)
	_got_snap = true
	snaps_rx += 1


# a cada quadro no convidado (no lugar da simulação): manda os comandos e anda com o que veio
func client_update(delta: float) -> void:
	if not is_client_match() or g.P.is_empty():
		return
	g.gtime += delta   # anda sozinho entre um retrato e outro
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
		_hist.pop_front()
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
		var vel_p := Vector2(float(p.get("vx", 0.0)), float(p.get("vy", 0.0)))
		var falta := maxf(0.0, float(p.get("rng", 99999.0)) - float(p.get("dist", 0.0)))
		var anda := minf(vel_p.length() * delta, falta)
		if vel_p.length() > 0.01 and anda > 0.0:
			p["x"] = float(p["x"]) + vel_p.normalized().x * anda
			p["y"] = float(p["y"]) + vel_p.normalized().y * anda
			p["dist"] = float(p.get("dist", 0.0)) + anda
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
	if m.midas_t <= 0.0 and (m.lock <= 0.0 or m.blk):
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
	# Os comandos entram em ordem de sequência. Confirmações antigas não alteram a fila.
	var usados := 0
	while usados < _hist.size() and int(_hist[usados][0]) <= ack:
		usados += 1
	if usados == _hist.size():
		_hist.clear()
	elif usados > 0:
		_hist = _hist.slice(usados)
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


func send_press(k: String, em_si := false) -> void:
	if is_client_match():
		c_press.rpc_id(1, k + "*" if em_si else k)


# ---------------------------------------------------------------- clique na runa (Disputa das Runas)
func send_runa(i: int) -> void:
	if is_client_match():
		c_runa.rpc_id(1, i)


# o convidado só diz em qual runa clicou; alcance, dono e canalização são conferidos em nucleo/modo_runas.gd
@rpc("any_peer", "call_remote", "reliable")
func c_runa(i) -> void:
	if role != "host" or not in_match or g.mode != "runas":
		return
	var peer := multiplayer.get_remote_sender_id()
	var limpa: int = VAL.limpar_runa(i, g.runas.get("lista", []).size())
	if limpa < 0 or not VAL.pode_apertar(_press_rate, peer, Time.get_ticks_msec() / 1000.0):
		return
	for m in g.P:
		if m.peer == peer:
			g.RUNAS.pedir(g, m, limpa)


# ---------------------------------------------------------------- emotes (roda do T, só visual)
func send_emote(id: String) -> void:
	if is_client_match():
		c_emote.rpc_id(1, id)


@rpc("any_peer", "call_remote", "reliable")
func c_emote(id) -> void:
	if role != "host" or not in_match:
		return
	var peer := multiplayer.get_remote_sender_id()
	if not players.has(peer):
		return
	var limpo := VAL.limpar_emote(id)
	if limpo == "" or not VAL.pode_emotar(_emote_rate, peer, Time.get_ticks_msec() / 1000.0, g.EMOTES.num("antispam", 1.5)):
		return
	for m in g.P:
		if m.peer == peer:
			g.tocar_emote(m, limpo)   # grava no lutador; o snapshot leva o balão para todos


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
		var lugar := int(d.get("val", {}).get("rank", 0))
		g.res_text = ("Sua equipe venceu! " if won else "Sua equipe ficou em %dº. " % lugar) + "%d pontos da sua cor, %d da melhor rival. Revanche: o anfitrião aperta REVANCHE na sala." % [sc[0], sc[1]]
	elif g.mode == "runas":
		g.res_text = ("Seu time venceu a disputa! " if won else ("Empate. " if sc[0] == sc[1] else "Seu time perdeu a disputa. ")) + "%d x %d pontos   |   Você: %d/%d/%d" % [sc[0], sc[1], g.P[0].kills, g.P[0].deaths, g.P[0].assists]
	elif g.mode == "3x3":
		g.res_text = ("Vitória do seu time! " if won else "Derrota. ") + "%d x %d pontos   |   Você: %d/%d/%d" % [sc[0], sc[1], g.P[0].kills, g.P[0].deaths, g.P[0].assists]
	else:
		g.res_text = ("Você venceu a partida! " if won else "Você perdeu a partida. ") + "%d x %d" % [sc[0], sc[1]]
	if g.mode != "ffa":
		g.pontos_time = [int(sc[0]), int(sc[1])] if g.P[0].team == 0 else [int(sc[1]), int(sc[0])]
	# no formato por cor o placar por cor já veio no snapshot, não reconstruir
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
		"last_ip": last_ip, "partidas_na_sala": partidas_na_sala, "sala_cfg": sala_cfg,
		"sala_vagas": sala_vagas, "sala_senha": _sala_senha, "sel_pronta": _sel_pronta,
		"herois_sala": _herois_sala}


func restaurar(d: Dictionary) -> void:
	role = str(d.get("role", ""))
	players = d.get("players", {})
	order = d.get("order", [])
	lobby_mode = str(d.get("lobby_mode", "1x1"))
	last_ip = str(d.get("last_ip", ""))
	partidas_na_sala = int(d.get("partidas_na_sala", 0))
	sala_cfg = d.get("sala_cfg", {})
	sala_vagas = d.get("sala_vagas", [])
	_sala_senha = str(d.get("sala_senha", ""))
	_sel_pronta = bool(d.get("sel_pronta", false))
	_herois_sala = {}
	for k in d.get("herois_sala", {}):
		_herois_sala[int(k)] = str(d["herois_sala"][k])
	chat_log = []
	chat_msgs = []
	chat_host = CHAT.new()
	in_match = false
	if role == "host" and descoberta != null:
		descoberta.abrir_anuncio()


func _trocar_para_3d() -> void:
	var runas := str(sala_cfg.get("modo", "")) == "runas"
	Engine.set_meta("arena3d_rede", estado_sala())
	Engine.set_meta("arena3d_partida", {"acc_name": g.acc_name, "f_name": g.f_name, "acc_title": g.acc_title, "acc_guild": g.acc_guild,
		"favs": g.favs, "is_adm": g.is_adm, "my_cls": g.my_cls, "diff": g.diff,
		"ffa_n": maxi(2, SALA.contar(sala_vagas, "humano") + SALA.contar(sala_vagas, "bot")),
		"ffa_duplas": not runas, "my_pocao": g.my_pocao, "rede": true, "mode": "runas" if runas else "ffa"})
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
	var rolls: int = g.rerolls_por_round()   # renova todo round, para cada jogador
	cartas_pend[m.peer] = {"m": m, "opts": opts, "t": 0.0, "rolls": rolls, "rolls_max": rolls}
	if players.has(m.peer):
		h_cartas.rpc_id(m.peer, {"ids": opts.map(func(c): return str(c.get("id", ""))), "rolls": rolls, "rolls_max": rolls, "rivais": _rivais_ids(), "rerolagem": false})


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
	rerolar_remoto(multiplayer.get_remote_sender_id())


# SERVIDOR MANDA: o anfitrião guarda quantos rerolls cada jogador ainda tem
# neste round e só sorteia de novo se sobrar. Pedido além do limite não muda
# as cartas e devolve o contador certo para a tela do convidado se corrigir.
func rerolar_remoto(id: int) -> bool:
	if role != "host" or not cartas_pend.has(id):
		return false
	var p: Dictionary = cartas_pend[id]
	if int(p["rolls"]) <= 0:
		if players.has(id):
			h_cartas.rpc_id(id, {"ids": (p["opts"] as Array).map(func(c): return str(c.get("id", ""))), "rolls": 0, "rolls_max": int(p.get("rolls_max", g.rerolls_por_round())), "rivais": _rivais_ids(), "rerolagem": true, "correcao": true})
		return false
	p["rolls"] = int(p["rolls"]) - 1
	p["opts"] = g.roll_cards(p["m"], (p["opts"] as Array).size())
	if players.has(id):
		h_cartas.rpc_id(id, {"ids": (p["opts"] as Array).map(func(c): return str(c.get("id", ""))), "rolls": p["rolls"], "rolls_max": int(p.get("rolls_max", g.rerolls_por_round())), "rivais": _rivais_ids(), "rerolagem": true})
	return true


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
	g.card_rolls_max = int(d.get("rolls_max", g.card_rolls))
	if bool(d.get("correcao", false)):
		return   # o anfitrião só corrigiu o contador; as cartas não mudaram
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
	# Seleção só depois do iniciar: ninguém traz herói escolhido da sala (cls começa vazio).
	var lista: Array = []
	for vaga in range(sala_vagas.size()):
		var v: Dictionary = sala_vagas[vaga]
		var team := SALA.cor_da_vaga(sala_vagas, vaga)   # herói único por cor, repetido entre cores vale
		if str(v.get("tipo", "")) == "humano":
			var peer := int(v["peer"])
			var jog: Dictionary = players[peer]
			lista.append({"id": peer, "n": jog["n"], "guild": str(jog.get("guild", "")), "team": team, "icone": jog.get("icone", ""),
				"moldura": jog.get("moldura", ""), "adorno": jog.get("adorno", ""), "lv": jog.get("lv", 1),
				"cls": "", "bot": false, "vaga": vaga})
		elif str(v.get("tipo", "")) == "bot":
			lista.append({"id": -(vaga + 1), "n": str(v.get("nome_bot", "Bot")), "team": team, "icone": "",
				"moldura": "", "adorno": "", "lv": 1, "cls": "", "bot": true, "vaga": vaga})
	fase_skins = null
	selecao = SELECAO.new()
	selecao.iniciar(lista, g.ORDER, float(_sel_regras().get("tempo_s", 30.0)))
	_bot_herois = {}
	_herois_sala = {}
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
		if fase_skins != null:
			est["skin_tempo"] = fase_skins.tempo
			est["skin_pronta"] = fase_skins.prontos.has(id)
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
	if fase_skins != null:
		if fase_skins.passo(delta):
			_fechar_selecao()
		elif _sel_envio_t >= 1.0:
			_enviar_selecao()
	elif selecao.passo(delta):
		fase_skins = EscolhaSkins.new(selecao.jogadores)
		_enviar_selecao()
	elif _sel_envio_t >= 1.0:
		_enviar_selecao()   # uma vez por segundo, para o relógio de todos ficar junto


func _fechar_selecao() -> void:
	_enviar_selecao()
	var esc: Dictionary = selecao.escolhas()
	_bot_herois = {}
	for e in selecao.jogadores:
		var j: Dictionary = selecao.jogadores[e]
		_herois_sala[int(j.get("vaga", -1))] = str(j["cls"])
		if j["bot"]:
			if not _bot_herois.has(int(j["team"])):
				_bot_herois[int(j["team"])] = []
			_bot_herois[int(j["team"])].append(str(j["cls"]))
		elif players.has(e):
			players[e]["cls"] = str(esc[e])
			if fase_skins != null and fase_skins.escolhas.has(e):
				players[e]["skin_partida"] = fase_skins.escolhas[e]
			if e == 1:
				g.my_cls = str(esc[e])
	fase_skins = null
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
	# Saiu no meio da seleção: volta para a sala, pronto zerado, dono inicia de novo.
	_reset_prontos()
	_sel_cancelar("%s saiu durante a seleção. Confira as vagas e inicie de novo." % (nome if nome != "" else "Um jogador"))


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
	fase_skins = null
	for peer in players:
		players[peer].erase("skin_partida")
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


## Após o draft o mesmo canal confiável transporta prévias e a confirmação.
func sel_skin(skin: String, confirmar: bool) -> void:
	if role == "host" and fase_skins != null:
		fase_skins.receber(1, skin, confirmar)
	elif role == "client":
		c_sel_confirmar.rpc_id(1, {"skin": skin, "pronto": confirmar})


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
		var id := multiplayer.get_remote_sender_id()
		if fase_skins != null:
			if cls is Dictionary and VAL.pode_apertar(_sel_rate, id, _agora(), 30):
				fase_skins.receber(id, cls.get("skin"), cls.get("pronto"))
			return
		_sel_pedido(id, "confirmar", cls)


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
