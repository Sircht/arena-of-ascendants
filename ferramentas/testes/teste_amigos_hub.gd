extends RefCounted
# Teste da lógica de amigos e sussurro do hub, sem rede.
# Rodar pela suíte: ferramentas/testar.gd chama executar() e soma os problemas.

const AM := preload("res://nucleo/amigos_hub.gd")


static func executar() -> Array:
	var problemas: Array = []
	var e := AM.estado_vazio("Saint")

	# adicionar pelo nome único, sem diferenciar maiúsculas
	var r := AM.enviar_pedido(e, "LyraFan")
	if not r.ok or e.enviados != ["LyraFan"]:
		problemas.append("amigos: pedido enviado não registrou")
	if AM.enviar_pedido(e, "lyrafan").ok:
		problemas.append("amigos: pedido duplicado passou")
	if AM.enviar_pedido(e, "saint").ok:
		problemas.append("amigos: adicionar a si mesmo passou")
	if AM.enviar_pedido(e, "nome com espaco").ok:
		problemas.append("amigos: nome fora do formato passou")

	# pedido recebido, aceitar e recusar
	AM.registrar_recebido(e, "BromMain")
	if not AM.aceitar(e, "brommain").ok or not e.amigos.has("BromMain"):
		problemas.append("amigos: aceitar pedido falhou")
	AM.registrar_recebido(e, "VesperX")
	if not AM.recusar(e, "VesperX").ok or not e.recebidos.is_empty():
		problemas.append("amigos: recusar pedido falhou")

	# presença online, em partida e offline pelo último sinal
	var agora := 100000
	AM.registrar_presenca(e, "BromMain", false, agora)
	if AM.presenca_de(e, "BromMain", agora + 10) != "online":
		problemas.append("amigos: presença online falhou")
	AM.registrar_presenca(e, "BromMain", true, agora)
	if AM.presenca_de(e, "BromMain", agora + 10) != "em_partida":
		problemas.append("amigos: presença em partida falhou")
	if AM.presenca_de(e, "BromMain", agora + 10000) != "offline":
		problemas.append("amigos: presença offline falhou")

	# convite só com sala aberta e amigo fora de partida
	if AM.pode_convidar(e, "BromMain", false).ok:
		problemas.append("amigos: convite sem sala passou")
	AM.registrar_presenca(e, "BromMain", false, int(Time.get_unix_time_from_system()))
	if not AM.pode_convidar(e, "BromMain", true).ok:
		problemas.append("amigos: convite com sala falhou")

	# sussurro /w no hub, histórico e último alvo para o /r
	var s := AM.registrar_sussurro(e, "Saint", "BromMain", "bora sala?")
	if not s.ok or e.ultimo_sussurro != "BromMain":
		problemas.append("amigos: sussurro do hub falhou")
	AM.registrar_sussurro(e, "BromMain", "Saint", "bora")
	if e.sussurros["BromMain"].size() != 2:
		problemas.append("amigos: histórico de sussurro falhou")

	# bloquear tira amizade e barra sussurro, desbloquear libera
	if not AM.bloquear(e, "BromMain").ok or e.amigos.has("BromMain"):
		problemas.append("amigos: bloquear não tirou a amizade")
	if AM.registrar_sussurro(e, "BromMain", "Saint", "oi").ok:
		problemas.append("amigos: sussurro de bloqueado passou")
	if not AM.desbloquear(e, "BromMain").ok:
		problemas.append("amigos: desbloquear falhou")

	# remover amigo
	AM.registrar_recebido(e, "NyxarPro")
	AM.aceitar(e, "NyxarPro")
	if not AM.remover(e, "NyxarPro").ok or e.amigos.has("NyxarPro"):
		problemas.append("amigos: remover falhou")
	return problemas
