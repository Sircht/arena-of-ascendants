extends RefCounted
# Lobby do hub: abas do topo na ordem pedida, troca sem sair do hub e
# paineis da esquerda, direita e jogador sem sobrepor o heroi do centro.

const UIHUB := preload("res://interface/ui_hub.gd")
const UIPA := preload("res://interface/ui_pause.gd")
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
	problemas.append_array(testar_conta(sim))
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

# Clique pelo viewport: a coordenada do evento independe do cursor anterior.
static func clique(sim, p: Vector2) -> bool:
	var tratado := false
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = sim.get_global_transform_with_canvas() * p
		e.global_position = e.position
		e.pressed = apertado
		sim.get_viewport().push_input(e, true)
		if apertado:
			tratado = sim.get_viewport().is_input_handled()
	return tratado


static func testar_conta(sim) -> Array:
	var falhas: Array = []
	var antes := {}
	for chave in ["state", "hub_tab", "acc_name", "pause_open", "pause_page", "logout_confirm", "slider_ativo", "hadm_open", "lan_open", "chat_open", "is_adm", "transform"]:
		antes[chave] = sim.get(chave)
	var aba_antes := UIPA.aba
	var ouro_antes := UIHUB.UICOL.painel_ouro
	sim.state = "hub"
	sim.hub_tab = "jogar"
	sim.acc_name = "TesteHub"
	sim.pause_open = false
	sim.pause_page = "main"
	sim.logout_confirm = false
	sim.slider_ativo = ""
	sim.hadm_open = false
	sim.lan_open = false
	sim.chat_open = false
	sim.is_adm = false
	sim.transform = Transform2D.IDENTITY
	UIHUB.UICOL.painel_ouro = false
	UIPA.aba = "controles"
	var gr := UIHUB.gear_rect()
	var lr := UIHUB.logout_rect()
	if sim.gear_rect() != gr:
		falhas.append("Hub conta: retângulo da engrenagem divergente")
	if gr.size != Vector2(28, 28) or gr.intersects(lr) or lr.position.x - gr.end.x < 16.0 or gr.intersects(UIHUB.perfil_rect()):
		falhas.append("Hub conta: engrenagem não é 28x28 separada do perfil e de sair")
	# Centro, bordas e cantos internos (Rect2 exclui a borda final).
	for x in [gr.position.x + 0.5, gr.get_center().x, gr.end.x - 0.5]:
		for y in [gr.position.y + 0.5, gr.get_center().y, gr.end.y - 0.5]:
			sim.pause_open = false
			sim.pause_page = "main"
			if not clique(sim, Vector2(x, y)) or not sim.pause_open or sim.pause_page != "config" or sim.state != "hub" or sim.hub_tab != "jogar" or sim.acc_name != "TesteHub" or sim.logout_confirm:
				falhas.append("Hub conta: engrenagem não abriu só configurações em %s" % Vector2(x, y))
	# O overlay deve ter conteúdo válido na aba Controles e bloquear o Sair que está atrás.
	if sim.pause_open and sim.pause_page == "config":
		var ids: Array = []
		for b in UIPA.buttons(sim):
			ids.append(b[1])
		if "teclas" not in ids or "back" not in ids:
			falhas.append("Hub conta: aba inicial de configurações incompleta")
		if not clique(sim, lr.get_center()) or sim.pause_page != "config" or sim.acc_name != "TesteHub" or sim.logout_confirm:
			falhas.append("Hub conta: clique atravessou overlay de configurações")
	# Enter com configurações abertas e no hub é inerte
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	sim._input(enter)
	if not sim.pause_open or sim.pause_page != "config" or sim.acc_name != "TesteHub":
		falhas.append("Hub conta: Enter mexeu nas configurações abertas")
	sim.pause_open = false
	sim.pause_page = "main"
	sim._input(enter)
	if sim.pause_open or sim.hub_tab != "jogar" or sim.logout_confirm:
		falhas.append("Hub conta: Enter acionou o hub")
	if not clique(sim, lr.get_center()) or not sim.logout_confirm or sim.acc_name != "TesteHub":
		falhas.append("Hub conta: Sair não pediu confirmação")
	else:
		clique(sim, gr.get_center())
		if not sim.logout_confirm or sim.pause_open or sim.acc_name != "TesteHub":
			falhas.append("Hub conta: engrenagem atravessou confirmação de saída")
		sim._input(enter)
		clique(sim, Vector2(480, 100))
		if not sim.logout_confirm or sim.acc_name != "TesteHub":
			falhas.append("Hub conta: Enter ou clique fora mexeu no modal de saída")
		clique(sim, Rect2(490, 310, 120, 36).get_center())  # Cancelar do modal existente
		if sim.logout_confirm or sim.pause_open or sim.state != "hub" or sim.acc_name != "TesteHub":
			falhas.append("Hub conta: Cancelar não manteve o hub")
	# Sair na aba Conta pede confirmação, não desloga direto; cancelar
	# volta para as configurações mantendo hub e conta.
	clique(sim, gr.get_center())
	UIPA.aba = "conta"
	for b in UIPA.buttons(sim, "config"):
		if b[1] == "sair_conta":
			clique(sim, (b[0] as Rect2).get_center())
			break
	if sim.pause_page != "confirm_logout" or not sim.pause_open or sim.acc_name != "TesteHub":
		falhas.append("Hub conta: Sair das configurações não pediu confirmação")
	else:
		for b in UIPA.buttons(sim):
			if b[1] == "back":
				clique(sim, (b[0] as Rect2).get_center())
				break
		if sim.pause_page != "config" or not sim.pause_open or sim.state != "hub" or sim.acc_name != "TesteHub":
			falhas.append("Hub conta: cancelar saída das configurações não voltou às configurações")
	for chave in antes:
		sim.set(chave, antes[chave])
	UIHUB.UICOL.painel_ouro = ouro_antes
	UIPA.aba = aba_antes
	print("   hub engrenagem/saída: ok = ", falhas.is_empty())
	return falhas
