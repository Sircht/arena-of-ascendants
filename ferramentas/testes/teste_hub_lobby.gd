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
	# engrenagem discreta, separada do perfil e de sair da conta, e o clique
	# nela só abre configurações: não troca aba, não sai da conta, não fecha
	var engrenagem: Rect2 = sim.gear_rect()
	if engrenagem.size != Vector2(24, 24):
		problemas.append("Hub lobby: engrenagem não é 24x24: %s" % str(engrenagem))
	if engrenagem.intersects(UIHUB.logout_rect()) or engrenagem.intersects(UIHUB.perfil_rect()):
		problemas.append("Hub lobby: engrenagem colada no perfil ou em sair da conta")
	var pausa_antes: bool = sim.pause_open
	var pagina_antes: String = sim.pause_page
	var conta_antes: String = sim.acc_name
	sim.state = "hub"
	sim.hub_tab = "herois"
	sim.pause_open = false
	sim.logout_confirm = false
	sim.hadm_open = false
	sim.lan_open = false
	sim.chat_open = false
	sim.UIPA.aba = "controles"
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	clique.position = engrenagem.get_center()
	sim._input(clique)
	if not sim.pause_open or sim.pause_page != "config" or sim.hub_tab != "herois" or sim.state != "hub" or sim.logout_confirm or sim.acc_name != conta_antes:
		problemas.append("Hub lobby: clique na engrenagem não abriu só configurações")
	var ids_config: Array = []
	for b in sim.UIPA.buttons(sim):
		ids_config.append(b[1])
	if "teclas" not in ids_config or "back" not in ids_config:
		problemas.append("Hub lobby: configurações abriram sem a aba Controles válida")
	# Enter com configurações abertas é inerte, não confirma nem fecha
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	sim._input(enter)
	if not sim.pause_open or sim.pause_page != "config" or sim.acc_name != conta_antes:
		problemas.append("Hub lobby: Enter mexeu nas configurações abertas")
	sim.pause_open = false
	# Enter no hub é inerte
	sim._input(enter)
	if sim.pause_open or sim.hub_tab != "herois" or sim.logout_confirm:
		problemas.append("Hub lobby: Enter acionou o hub")
	# sair da conta só abre a confirmação modal; Enter e clique fora não
	# confirmam nem fecham, cancelar volta sem sair
	var clique_sair := InputEventMouseButton.new()
	clique_sair.button_index = MOUSE_BUTTON_LEFT
	clique_sair.pressed = true
	clique_sair.position = UIHUB.logout_rect().get_center()
	sim._input(clique_sair)
	if not sim.logout_confirm or sim.acc_name != conta_antes or sim.state != "hub":
		problemas.append("Hub lobby: sair da conta não abriu só a confirmação")
	sim._input(enter)
	var clique_fora := InputEventMouseButton.new()
	clique_fora.button_index = MOUSE_BUTTON_LEFT
	clique_fora.pressed = true
	clique_fora.position = Vector2(480, 100)
	sim._input(clique_fora)
	if not sim.logout_confirm or sim.acc_name != conta_antes:
		problemas.append("Hub lobby: Enter ou clique fora mexeu na confirmação de saída")
	var clique_cancelar := InputEventMouseButton.new()
	clique_cancelar.button_index = MOUSE_BUTTON_LEFT
	clique_cancelar.pressed = true
	clique_cancelar.position = Vector2(550, 328)
	sim._input(clique_cancelar)
	if sim.logout_confirm or sim.acc_name != conta_antes or sim.state != "hub":
		problemas.append("Hub lobby: cancelar sair da conta saiu ou não fechou o modal")
	sim.pause_open = pausa_antes
	sim.pause_page = pagina_antes
	sim.mode = modo_antes
	sim.match_vs = vs_antes
	sim.ffa_n = n_antes
	sim.ffa_duplas = duplas_antes
	sim.state = estado
	sim.hub_tab = aba
	return problemas
