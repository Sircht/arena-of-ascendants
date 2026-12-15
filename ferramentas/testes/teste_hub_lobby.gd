extends RefCounted
# Lobby do hub: abas do topo na ordem pedida, troca sem sair do hub e
# paineis da esquerda, direita e jogador sem sobrepor o heroi do centro.

const UIHUB := preload("res://interface/ui_hub.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var abas: Array = UIHUB.tabs()
	if abas != ["jogar", "herois", "rankings", "colecao", "loja"]:
		problemas.append("Hub lobby: abas do topo fora da ordem Jogar, Personagens, Rankings, Vestuario, Loja")
	var nomes: Array = []
	for a in abas:
		nomes.append(UIHUB.TAB_NAMES[UIHUB.TABS.find(a)])
	if nomes != ["JOGAR", "PERSONAGENS", "RANKINGS", "VESTIÁRIO", "LOJA"]:
		problemas.append("Hub lobby: nomes das abas errados: %s" % str(nomes))
	for i in range(abas.size()):
		if UIHUB.tab_rect(i).end.x > 690.0:
			problemas.append("Hub lobby: aba %s invade o cartao da conta" % abas[i])
	# troca de aba mantem o hub e o heroi de contexto
	var estado: String = sim.state
	var aba: String = sim.hub_tab
	sim.state = "hub"
	for a in abas + ["missoes", "perfil"]:
		UIHUB.set_tab(sim, a)
		if sim.hub_tab != a or sim.state != "hub":
			problemas.append("Hub lobby: trocar para %s saiu do hub" % a)
	UIHUB.set_tab(sim, "jogar")
	# paineis nao cobrem o centro do heroi (x 330 a 630, y 140 a 500)
	var centro := Rect2(340, 150, 280, 340)
	for r in [UIHUB.recompensa_rect(), UIHUB.novidades_rect(), UIHUB.vencedores_rect(), UIHUB.card_rect(0)]:
		if r.intersects(centro):
			problemas.append("Hub lobby: painel %s cobre o heroi do centro" % str(r))
	if UIHUB.jogador_rect().position.y < 500.0:
		problemas.append("Hub lobby: cartao do jogador nao esta embaixo no centro")
	if UIHUB.lobby().get("novidade", {}).get("chamada", "") == "":
		problemas.append("Hub lobby: data/hub_lobby.json sem novidade")
	sim.state = estado
	sim.hub_tab = aba
	return problemas
