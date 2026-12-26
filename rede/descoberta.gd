extends Node
# LISTA DE SALAS NA REDE (estilo "Jogos na LAN"): funciona na mesma casa e no Radmin VPN / Hamachi.
#
# Anfitrião: escuta na porta UDP 7778. Quando chega a pergunta "aoa?" responde, só para quem
#   perguntou, com os dados da sala (nome, mapa, modo, jogadores, versão). Também se anuncia
#   sozinho a cada 2 s por broadcast, para a sala aparecer mesmo sem ninguém clicar em ATUALIZAR.
# Quem procura: manda a pergunta por broadcast para cada rede desta máquina (192.168.x.255,
#   26.255.255.255 do Radmin, 25.255.255.255 do Hamachi, 255.255.255.255) e para 127.0.0.1
#   (duas cópias do jogo no mesmo PC). Ping = tempo entre a pergunta e a resposta.
# Se o broadcast não passar (firewall/rede), a entrada manual por IP continua funcionando, e
#   ATUALIZAR também pergunta direto ao IP digitado.

const PORTA := 7778
const PERGUNTA := "aoa?"
const RESPOSTA := "aoa!"
const ANUNCIO_DT := 2.0
const VALIDADE := 7.0          # sala some da lista se ficar este tempo sem responder

var net                         # rede/net.gd
var _escuta: PacketPeerUDP = null   # anfitrião: porta 7778
var _busca: PacketPeerUDP = null    # quem procura: porta qualquer
var _anuncio_t := 0.0
var _auto_t := 0.0
var salas := {}                 # id -> {id, ip, n, mapa, modo, jog, max, v, partida, ping, visto}
var procurando := false
var ultima_busca_ms := 0
var envios := 0                 # teste: quantas perguntas saíram


func _process(delta: float) -> void:
	if _escuta != null:
		_responder()
		_anuncio_t -= delta
		if _anuncio_t <= 0.0:
			_anuncio_t = ANUNCIO_DT
			_anunciar()
	if _busca != null:
		_ler_respostas()
	# validade: tira salas que pararam de responder
	var agora := Time.get_ticks_msec()
	for id in salas.keys():
		if agora - int(salas[id]["visto"]) > int(VALIDADE * 1000.0):
			salas.erase(id)


# ---------------------------------------------------------------- anfitrião
func abrir_anuncio() -> String:
	fechar_anuncio()
	_escuta = PacketPeerUDP.new()
	_escuta.set_broadcast_enabled(true)
	var err := _escuta.bind(PORTA, "*")
	if err != OK:
		_escuta = null
		return "A sala abriu, mas não aparece na lista (porta %d ocupada). Os amigos podem entrar pelo IP." % PORTA
	_anuncio_t = 0.0
	return ""


func fechar_anuncio() -> void:
	if _escuta != null:
		_escuta.close()
	_escuta = null


func anunciando() -> bool:
	return _escuta != null


func info_sala() -> Dictionary:
	var cfg: Dictionary = net.sala_cfg
	var capacidade := int(cfg.get("capacidade", 2))
	var vagas: Array = net.sala_vagas
	var livres := 0
	for v in vagas:
		if str(v.get("tipo", "")) == "vazia":
			livres += 1
	var mapa := "Arena dos Anéis" if str(cfg.get("modo", "")) == "ascensao" else str(cfg.get("mapa", ""))
	if str(cfg.get("modo", "")) == "runas":
		mapa = "Ilhas Partidas"
	if mapa == "" and net.g != null and net.g.has_method("map_for_mode"):
		mapa = str(net.g.map_for_mode("ffa"))
	return {"id": _id_sala(), "n": str(cfg.get("nome", "Sala personalizada")), "mapa": mapa,
		"modo": str(net.lobby_mode), "jog": net.players.size(), "max": net.players.size() + livres,
		"v": net.VERSION, "partida": bool(net.in_match), "codigo": str(cfg.get("codigo", "")),
		"tem_senha": bool(cfg.get("tem_senha", false)), "capacidade": capacidade,
		"draft": bool(cfg.get("draft", true)), "publica": bool(cfg.get("publica", true))}


var _id := ""
func _id_sala() -> String:
	if _id == "":
		_id = "%d-%d" % [OS.get_process_id(), randi() % 1000000]
	return _id


func _responder() -> void:
	if not bool(net.sala_cfg.get("publica", true)):
		# sala privada: não aparece na lista, entrada só por IP direto
		while _escuta.get_available_packet_count() > 0:
			_escuta.get_packet()
		return
	while _escuta.get_available_packet_count() > 0:
		var pk := _escuta.get_packet()
		var ip := _escuta.get_packet_ip()
		var porta := _escuta.get_packet_port()
		if _escuta.get_packet_error() != OK or pk.size() > 256:
			continue
		var txt := pk.get_string_from_utf8()
		if not txt.begins_with(PERGUNTA):
			continue
		var d := info_sala()
		d["t"] = txt.substr(PERGUNTA.length()).strip_edges()   # devolve o tempo da pergunta (ping)
		_escuta.set_dest_address(ip, porta)
		_escuta.put_packet((RESPOSTA + JSON.stringify(d)).to_utf8_buffer())


# anúncio espontâneo: vai para a porta de quem procura (7779) em broadcast
const PORTA_LISTA := 7779
func _anunciar() -> void:
	if not bool(net.sala_cfg.get("publica", true)):
		return
	var pacote := (RESPOSTA + JSON.stringify(info_sala())).to_utf8_buffer()
	var alvos := destinos()
	alvos.append("127.0.0.1")
	for alvo in alvos:
		if _escuta.set_dest_address(alvo, PORTA_LISTA) == OK:
			_escuta.put_packet(pacote)


# ---------------------------------------------------------------- quem procura
# chamado a cada quadro pelo painel (ui_lan.gd) enquanto a tela de entrar está aberta
func manter_busca(delta: float) -> void:
	if not procurando:
		comecar_busca()
	_auto_t -= delta
	if _auto_t <= 0.0:
		atualizar()


func comecar_busca() -> void:
	parar_busca()
	_busca = PacketPeerUDP.new()
	_busca.set_broadcast_enabled(true)
	# porta fixa 7779 para ouvir os anúncios; se estiver ocupada (outra cópia do jogo no mesmo
	# PC), usa uma porta qualquer: aí só aparecem as respostas do ATUALIZAR
	if _busca.bind(PORTA_LISTA, "*") != OK:
		_busca = PacketPeerUDP.new()
		_busca.set_broadcast_enabled(true)
		if _busca.bind(0, "*") != OK:
			_busca = null
			return
	procurando = true


func parar_busca() -> void:
	if _busca != null:
		_busca.close()
	_busca = null
	procurando = false


# manda a pergunta para todas as redes (e para o IP digitado, se houver)
func atualizar(ip_extra := "") -> void:
	if _busca == null:
		comecar_busca()
		if _busca == null:
			return
	_auto_t = 3.0
	ultima_busca_ms = Time.get_ticks_msec()
	var pacote := (PERGUNTA + str(ultima_busca_ms)).to_utf8_buffer()
	var alvos := destinos()
	alvos.append("127.0.0.1")
	ip_extra = ip_extra.strip_edges()
	if ip_extra != "" and ip_extra.is_valid_ip_address() and not ip_extra in alvos:
		alvos.append(ip_extra)
	for alvo in alvos:
		if _busca.set_dest_address(alvo, PORTA) == OK and _busca.put_packet(pacote) == OK:
			envios += 1


func _ler_respostas() -> void:
	var agora := Time.get_ticks_msec()
	while _busca.get_available_packet_count() > 0:
		var pk := _busca.get_packet()
		var ip := _busca.get_packet_ip()
		if _busca.get_packet_error() != OK or pk.size() > 1024:
			continue
		var txt := pk.get_string_from_utf8()
		if not txt.begins_with(RESPOSTA):
			continue
		var d = JSON.parse_string(txt.substr(RESPOSTA.length()))
		if not d is Dictionary or not d.has("id"):
			continue
		if anunciando() and str(d["id"]) == _id_sala():
			continue   # a minha própria sala
		var id := str(d["id"])
		var ping := -1
		if d.has("t") and str(d["t"]).is_valid_int():
			ping = maxi(1, agora - int(str(d["t"])))
		var velha: Dictionary = salas.get(id, {})
		# o mesmo anfitrião pode responder por mais de um caminho (127.0.0.1, rede local, Radmin):
		# fica o IP que respondeu mais rápido; o anúncio (sem ping) não troca um IP já medido
		var ip_ok := ip
		if not velha.is_empty() and ping < 0:
			ip_ok = str(velha["ip"])
			ping = int(velha["ping"])
		elif not velha.is_empty() and int(velha["ping"]) > 0 and int(velha["ping"]) <= ping:
			ip_ok = str(velha["ip"])
			ping = int(velha["ping"])
		salas[id] = {"id": id, "ip": ip_ok, "n": str(d.get("n", "?")).left(32), "mapa": str(d.get("mapa", "")).left(24),
			"modo": str(d.get("modo", "")).left(12), "jog": int(d.get("jog", 0)), "max": int(d.get("max", 0)),
			"v": str(d.get("v", "")), "partida": bool(d.get("partida", false)), "ping": ping, "visto": agora,
			"codigo": str(d.get("codigo", "")).left(10), "tem_senha": bool(d.get("tem_senha", false)),
			"capacidade": clampi(int(d.get("capacidade", 2)), 2, 10), "draft": bool(d.get("draft", true))}


func lista() -> Array:
	var out: Array = salas.values()
	out.sort_custom(func(a, b): return str(a["n"]) < str(b["n"]))
	return out


# endereços de broadcast das redes desta máquina (o Windows só manda 255.255.255.255 pela placa
# principal, então cada rede recebe o seu: o Radmin é 26.0.0.0/8, o Hamachi 25.0.0.0/8)
static func destinos() -> Array:
	var out: Array = ["255.255.255.255"]
	for a in IP.get_local_addresses():
		var s := str(a)
		if s.contains(":") or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		var p := s.split(".")
		if p.size() != 4:
			continue
		var b := ""
		if p[0] in ["25", "26"]:
			b = "%s.255.255.255" % p[0]
		else:
			b = "%s.%s.%s.255" % [p[0], p[1], p[2]]
		if not b in out:
			out.append(b)
	return out
