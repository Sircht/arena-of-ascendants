extends RefCounted
# Lobby do hub: abas do topo na ordem pedida, troca sem sair do hub e
# paineis da esquerda, direita e jogador sem sobrepor o heroi do centro.

const UIHUB := preload("res://interface/ui_hub.gd")
const ASC_BOTS := preload("res://nucleo/ascensao_bots.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var abas: Array = UIHUB.tabs()
	if abas != ["jogar", "herois", "missoes", "colecao", "loja"]:
		problemas.append("Hub lobby: abas do topo fora da ordem Jogar, Personagens, Missoes, Colecao, Loja")
	var nomes: Array = []
	for a in abas:
		nomes.append(UIHUB.TAB_NAMES[UIHUB.TABS.find(a)])
	if nomes != ["JOGAR", "PERSONAGENS", "MISSÕES", "COLEÇÃO", "LOJA"]:
		problemas.append("Hub lobby: nomes das abas errados: %s" % str(nomes))
	for i in range(abas.size()):
		if UIHUB.tab_rect(i).end.x > 690.0:
			problemas.append("Hub lobby: aba %s invade o cartao da conta" % abas[i])
	# troca de aba mantem o hub e o heroi de contexto
	var estado: String = sim.state
	var aba: String = sim.hub_tab
	sim.state = "hub"
	for a in abas + ["perfil"]:
		UIHUB.set_tab(sim, a)
		if sim.hub_tab != a or sim.state != "hub":
			problemas.append("Hub lobby: trocar para %s saiu do hub" % a)
	UIHUB.set_tab(sim, "jogar")
	# paineis nao cobrem o centro do heroi (x 330 a 630, y 140 a 500)
	var centro := Rect2(340, 150, 280, 340)
	for r in [UIHUB.recompensa_rect(), UIHUB.passe_rect(), UIHUB.amigos_rect(), UIHUB.card_rect(0)]:
		if r.intersects(centro):
			problemas.append("Hub lobby: painel %s cobre o heroi do centro" % str(r))
	if UIHUB.jogador_rect().position.y < 500.0:
		problemas.append("Hub lobby: cartao do jogador nao esta embaixo no centro")
	if UIHUB.lobby().get("novidade", {}).get("chamada", "") == "":
		problemas.append("Hub lobby: data/hub_lobby.json sem novidade")
	# Ascensão normal contra bots: sem escolha de quantidade, solo e duplas fixos.
	var modo_antes: String = sim.mode
	var vs_antes: String = sim.match_vs
	var n_antes: int = sim.ffa_n
	var duplas_antes: bool = sim.ffa_duplas
	sim.mode = "ffa"
	sim.match_vs = "bots"
	sim.ffa_duplas = false
	sim.ffa_n = 10
	ASC_BOTS.aplicar(sim)
	if sim.ffa_n != ASC_BOTS.jogadores(false):
		problemas.append("Ascensao bots: solo deveria travar na quantidade fixa do JSON")
	sim.ffa_duplas = true
	sim.ffa_n = 4
	ASC_BOTS.aplicar(sim)
	if sim.ffa_n != ASC_BOTS.jogadores(true) or sim.ffa_n % 2 != 0:
		problemas.append("Ascensao bots: duplas deveria travar na quantidade fixa par do JSON")
	# sala criada ou partida contra jogadores continua livre
	sim.match_vs = "jogadores"
	sim.ffa_n = 10
	ASC_BOTS.aplicar(sim)
	if sim.ffa_n != 10:
		problemas.append("Ascensao bots: sala criada nao pode ser travada pela quantidade do hub")
	var hub_src := FileAccess.get_file_as_string("res://interface/ui_hub.gd")
	if hub_src.contains("size_rect") or hub_src.contains("FFA_SIZES") or hub_src.contains("FFA_DUPLAS_SIZES"):
		problemas.append("Ascensao bots: hub ainda tem escolha de quantidade de inimigos")
	if UIHUB.formato_rect(0).intersects(UIHUB.formato_rect(1)):
		problemas.append("Ascensao bots: botoes SOLO e DUPLAS sobrepostos")
	sim.mode = modo_antes
	sim.match_vs = vs_antes
	sim.ffa_n = n_antes
	sim.ffa_duplas = duplas_antes
	sim.state = estado
	sim.hub_tab = aba
	return problemas
