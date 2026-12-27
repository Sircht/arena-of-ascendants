extends SceneTree
# Em cada cópia: godot --headless -s res://ferramentas/teste_lan_passivas.gd -- host rejeitar
# Depois execute cliente rejeitar na outra. Para duas novas use host sync e cliente sync.
# O lobby e o transporte são reais. Montamos o estado da partida sem abrir a cena 3D.

const CAMPOS := ["war_impeto", "war_golpe_seq", "war_impeto_golpe", "lyra_cargas",
	"lyra_conjuro", "lyra_conjuro_carga", "lyra_conjuros_carga", "lyra_conjuro_bonus", "lyra_bonus_t"]
const MOTIVO := "Versão diferente do jogo. Os dois PCs precisam da mesma versão."
const HEROIS := ["war", "arc", "mori"]
const ETAPAS := 3

# Confirma cada estado pelo canal confiável do teste. O snapshot usa o RPC real do jogo.
class Controle extends Node:
	var confirmado := 0
	var fim := false

	@rpc("authority", "call_remote", "reliable")
	func encerrar() -> void:
		fim = true

	@rpc("any_peer", "call_remote", "reliable")
	func confirmar(etapa: int) -> void:
		if etapa == confirmado + 1:
			confirmado = etapa

var controle := Controle.new()
var etapa := 0
var entrou := false
var pronto := false
const TECLAS := ["b", "q", "e", "s", "r", "p", "f"]
const RECARGAS := [0.25, 1.5, 2.75, 3.25, 4.5, 5.75, 6.25]
var g
var net
var host := false
var rejeitar := false
var saiu := false
var inicio := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	host = args.has("host")
	rejeitar = args.has("rejeitar")
	g = load("res://main.gd").new()
	g.acc_name = "Host" if host else "Cliente"
	g.sfx = g.SFX.new()
	g.sfx.enabled = false
	g.fx = g.FX.new()
	net = g.NET.new()
	net.name = "Net"
	net.g = g
	g.net = net
	controle.name = "Controle"
	root.add_child(controle)

	inicio = Time.get_ticks_msec()
	iniciar.call_deferred()

func iniciar() -> void:
	controle.multiplayer.peer_disconnected.connect(desconectou)
	root.add_child(net)
	var erro: String = net.host("Passivas") if host else net.join("127.0.0.1")
	net.fields()
	pronto = true
	print(g.acc_name, " ", net.VERSION, " num=", net._num.size(), " outros=", net._oth.size())
	if erro != "":
		finalizar(false, erro)

func desconectou(id: int) -> void:
	# Observador registrado antes do Net, que remove o jogador ao desconectar.
	entrou = entrou or net.players.has(id) or net.order.has(id)
	saiu = true

func _process(delta: float) -> bool:
	if not pronto:
		return false
	if Time.get_ticks_msec() - inicio > 20000:
		finalizar(false, "timeout " + net.status)
	elif rejeitar:
		entrou = entrou or net.order.size() > 1 or net.players.size() > 1
		if entrou or net.in_match or net._snap_n or net.snaps_rx:
			finalizar(false, "versões incompatíveis aceitas")
		elif host and saiu:
			finalizar(true, "peer desconectado sem entrar na sala")
		elif not host and net.status == MOTIVO:
			finalizar(true, net.status)
	elif not net.in_match and net.order.size() == 2:
		entrou = true
		for cls in HEROIS:
			var m = g.Fighter.new()
			m.cls = cls
			net._host_order.append(m)
		g.P = net._host_order.duplicate()
		net.roster = [{"peer": 1}, {"peer": net.order[1]}, {"peer": 0}]
		if not host:
			net.my_idx = 1
			g.P.push_front(g.P.pop_at(1))
		g.state = "play"
		net.in_match = true
	elif host and net.in_match:
		if controle.confirmado == ETAPAS:
			if saiu:
				finalizar(net._snap_n >= ETAPAS, "cliente confirmou os três estados")
			elif not controle.fim:
				controle.fim = true
				controle.encerrar.rpc_id(net.order[1])
		elif saiu:
			finalizar(false, "cliente saiu cedo")
		else:
			if etapa == controle.confirmado:
				etapa += 1
				if not conferir_estado():
					finalizar(false, "estado inválido no host")
					return false
			net.host_update(delta)
	elif not host and net.snaps_rx > 0 and g.rodada > etapa:
		etapa += 1
		if g.rodada != etapa or not conferir_estado():
			finalizar(false, "divergência no estado " + str(etapa))
		else:
			controle.confirmar.rpc_id(1, etapa)
	elif not host and controle.fim:
		finalizar(etapa == ETAPAS and net.snaps_rx >= ETAPAS, "fim da sincronização")
	return false

func conferir_estado() -> bool:
	var valido := true
	for i in HEROIS.size():
		var m = net._host_order[i]
		var valores := [etapa, 10 + etapa, 9 + etapa, etapa, 30 + etapa, 29 + etapa,
			[27 + etapa, 29 + etapa], 28 + etapa, 4.25 + etapa]
		var mori := {"ml": 5.5 - etapa, "ml_n": [1, 3, 0][etapa - 1], "mg": etapa * 0.25,
			"mj": 4.5 - etapa, "mv": 6.25 - etapa, "ml_v": 100 - etapa, "mchama_ate": 23.5 + etapa}
		var esperado := {"cls": HEROIS[i], "guild_tag": "G%d" % i, "slow_forca": (etapa + i) * 0.125}
		if i == 2:
			esperado["chg_t"] = mori
		for j in CAMPOS.size():
			if (i == 0 and j < 3) or (i == 1 and j >= 3):
				esperado[CAMPOS[j]] = valores[j]
		var recebido := {}
		for k in esperado:
			if host:
				m.set(k, esperado[k])
			recebido[k] = m.get(k)
		var cds := {}
		for j in TECLAS.size():
			cds[TECLAS[j]] = RECARGAS[j] + i * 10 + etapa
		if host:
			m.cd = cds
			g.rodada = etapa
		print("estado=", etapa, " ", recebido, " cd=", m.cd)
		valido = valido and recebido == esperado and m.cd == cds
	return valido

func finalizar(ok: bool, motivo: String) -> void:
	print("OK " if ok else "FALHA ", motivo, " ingresso=", entrou, " snapshots tx=", net._snap_n, " rx=", net.snaps_rx)
	net.leave()
	quit(0 if ok else 1)

func _finalize() -> void:
	g.sfx.free()
	g.free()
