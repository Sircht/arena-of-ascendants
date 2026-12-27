extends RefCounted
# Lobby do hub: abas do topo na ordem pedida, troca sem sair do hub e
# paineis da esquerda, direita e jogador sem sobrepor o heroi do centro.

const UIHUB := preload("res://interface/ui_hub.gd")
const CAB := UIHUB.CABECALHO
const JOGAR := UIHUB.JOGAR
const NAV := preload("res://nucleo/navegacao_hub.gd")
const UIPA := preload("res://interface/ui_pause.gd")
const ASC_BOTS := preload("res://nucleo/ascensao_bots.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var abas: Array = NAV.ABAS_VISIVEIS.duplicate()
	if abas != ["jogar", "herois", "missoes", "colecao", "loja"]:
		problemas.append("Hub lobby: abas do topo fora da ordem Jogar, Personagens, Missoes, Colecao, Loja")
	var nomes: Array = []
	for a in abas:
		nomes.append(UIHUB.TX.t("abas." + a))
	if nomes != ["JOGAR", "PERSONAGENS", "MISSÕES", "COLEÇÃO", "LOJA"]:
		problemas.append("Hub lobby: nomes das abas errados: %s" % str(nomes))
	for i in range(abas.size()):
		if CAB.tab_rect(i).end.x > 690.0:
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
	problemas.append_array(testar_chat_sala(sim))
	# painel de jogar e rodape nao cobrem o heroi
	var centro := Rect2(270, 150, 240, 340)
	for r in [JOGAR.painel_rect(), JOGAR.rodape_rect(0), JOGAR.rodape_rect(1), JOGAR.rodape_rect(3), JOGAR.rodape_rect(4)]:
		if r.intersects(centro):
			problemas.append("Hub lobby: painel %s cobre o heroi" % str(r))
	# o passe fica no rodape, fora do painel de jogar
	if JOGAR.rodape_rect(1).intersects(JOGAR.painel_rect()):
		problemas.append("Hub lobby: passe misturado com o painel de jogar")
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
	var hub_src := FileAccess.get_file_as_string("res://interface/hub/aba_jogar.gd")
	if hub_src.contains("size_rect") or hub_src.contains("FFA_SIZES") or hub_src.contains("FFA_DUPLAS_SIZES"):
		problemas.append("Ascensao bots: hub ainda tem escolha de quantidade de inimigos")
	if JOGAR.formato_rect(0).intersects(JOGAR.formato_rect(1)):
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
	var ouro_antes := UIHUB.OURO.aberto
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
	UIHUB.OURO.aberto = false
	var gr := CAB.gear_rect()
	var lr := CAB.logout_rect()
	if sim.gear_rect() != gr:
		falhas.append("Hub conta: retângulo da engrenagem divergente")
	if gr.size != Vector2(28, 28) or gr.intersects(lr) or lr.position.x - gr.end.x < 16.0 or gr.intersects(CAB.perfil_rect()):
		falhas.append("Hub conta: engrenagem não é 28x28 separada do perfil e de sair")
	# Centro, bordas e cantos internos (Rect2 exclui a borda final).
	for x in [gr.position.x + 0.5, gr.get_center().x, gr.end.x - 0.5]:
		for y in [gr.position.y + 0.5, gr.get_center().y, gr.end.y - 0.5]:
			sim.pause_open = false
			sim.pause_page = "main"
			if not clique(sim, Vector2(x, y)) or not sim.pause_open or sim.pause_page != "config" or sim.state != "hub" or sim.hub_tab != "jogar" or sim.acc_name != "TesteHub" or sim.logout_confirm:
				falhas.append("Hub conta: engrenagem não abriu só configurações em %s" % Vector2(x, y))
	# O overlay deve ter a lista de configurações e bloquear o Sair que está atrás.
	if sim.pause_open and sim.pause_page == "config":
		var ids: Array = []
		for b in UIPA.buttons(sim):
			ids.append(b[1])
		UIPA.CFG.aba = "controles"
		for l in UIPA.linhas(sim):
			ids.append(l["id"])
		if "teclas" not in ids or "back" not in ids:
			falhas.append("Hub conta: lista de configurações incompleta")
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
	for chave in antes:
		sim.set(chave, antes[chave])
	UIHUB.OURO.aberto = ouro_antes
	print("   hub engrenagem/saída: ok = ", falhas.is_empty())
	return falhas


## Chat da sala online: o Enter tem de abrir o campo e enviar a mensagem.
## Entre dois jogos de verdade: ferramentas/teste_lan_chat.gd.
static func testar_chat_sala(sim) -> Array:
	var falhas: Array = []
	var net = sim.net
	var antes := {}
	for chave in ["state", "hub_tab", "lan_open", "pause_open", "logout_confirm", "chat_open", "transform"]:
		antes[chave] = sim.get(chave)
	var rede_antes := [net.role, net.players, net.order, net.chat_host, net.chat_log, net.chat_msgs]
	sim.state = "hub"
	sim.hub_tab = "jogar"
	sim.lan_open = true
	sim.pause_open = false
	sim.logout_confirm = false
	sim.chat_open = false
	sim.transform = Transform2D.IDENTITY
	net.role = "host"
	net.players = {1: {"n": "Dono", "team": 0, "guild": ""}}
	net.order = [1]
	net.chat_host = null
	net.chat_log = []
	net.chat_msgs = []
	sim.UILAN.sync_inputs(sim)
	var campo: LineEdit = sim.UILAN.le(sim, "lan_chat")
	campo.release_focus()
	teclar_enter(sim)
	if not campo.has_focus() or not campo.is_editing():
		falhas.append("Chat da sala: Enter não abriu o campo para digitar")
	for texto in ["oi sala", "segunda mensagem"]:
		campo.text = texto
		teclar_enter(sim)
		if not net.chat_log.has(["Dono", texto]):
			falhas.append("Chat da sala: Enter não enviou '%s'" % texto)
		if campo.text != "" or not campo.is_editing():
			falhas.append("Chat da sala: o campo não ficou pronto para a próxima mensagem")
	campo.release_focus()
	campo.visible = false
	net.role = rede_antes[0]
	net.players = rede_antes[1]
	net.order = rede_antes[2]
	net.chat_host = rede_antes[3]
	net.chat_log = rede_antes[4]
	net.chat_msgs = rede_antes[5]
	for chave in antes:
		sim.set(chave, antes[chave])
	print("   chat da sala: ok = ", falhas.is_empty())
	return falhas


static func teclar_enter(sim) -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = apertada
		sim.get_viewport().push_input(e)
