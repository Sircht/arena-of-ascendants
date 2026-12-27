extends RefCounted
# Menu do ESC (partida, lobby e login): continuar, configurações, sair da partida e fechar o jogo.
# No Dojo o ESC abre direto a aba do Dojo (página "dojo"), e só ela.
# Fechar o jogo sempre pede confirmação clara; cancelar ou ESC na confirmação volta para este menu.
# O jogo fica parado enquanto o menu está aberto. As configurações ficam salvas neste PC (accounts.cfg, seção meta).
# A lista de configurações (o que tem, padrões, limites, desenho) é a de interface/ui_config.gd.

const UI := preload("res://interface/ui.gd")
const UIT := preload("res://interface/ui_teclas.gd")   # página "teclas e controle"
const CFG := preload("res://interface/ui_config.gd")
const GRAFICOS := preload("res://nucleo/graficos.gd")
const CTRL := preload("res://nucleo/controles.gd")
const C := preload("res://interface/hub/componentes.gd")   # mesmas peças das abas do hub
const E := preload("res://interface/hub/estilo.gd")
const TX := preload("res://interface/hub/textos.gd")
const LARGURA := {"config": 654.0, "dojo": 440.0, "minimapa": 400.0}   # as outras páginas usam LARGURA_MENU
const LARGURA_MENU := 360.0
const LARGURA_LISTA := 594.0   # faixa de abas + linhas, dentro do painel de configurações
# canais de som que cada volume controla (mixagem em data/audio.json)
const CANAIS := {"volume": ["Master"], "musica": ["Musica"], "passos": ["Passos"],
	"efeitos": ["Efeitos", "Interface", "Ambiente", "Vozes"], "narracao": []}


# ---------------------------------------------------------------- configurações
static func load_settings(g) -> void:
	var s: Dictionary = CFG.padroes().duplicate()
	s.erase("zoom")   # o zoom tem lugar próprio no arquivo (main.gd save_zoom)
	if g.accounts != null:
		var saved = g.accounts.cf.get_value("meta", "config", {})
		if typeof(saved) == TYPE_DICTIONARY:
			s.merge(saved, true)
	# idioma: na primeira vez segue o idioma do Windows (português ou inglês)
	if not s.has("idioma"):
		s["idioma"] = "pt" # portugues e o padrao; ingles so se o jogador trocar
	var migrou: bool = CTRL.migrar(s)   # poção F vira tecla 1, só padrão antigo salvo
	g.settings = s
	if "my_pocao" in g:
		g.my_pocao = load("res://interface/seletor_pocao.gd").guardada(s)   # a poção da última partida
	save_settings(g)
	CTRL.aplicar(s)   # teclas e controle escolhidos (nucleo/controles.gd)
	apply(g)


static func save_settings(g) -> void:
	if g.accounts == null or (g.headless and g.accounts.path == g.ACC.FILE):
		return
	g.accounts.cf.set_value("meta", "config", g.settings)
	if g.accounts.cf.save(g.accounts.path) != OK:
		push_warning("Falha ao salvar configurações")


static func apply(g) -> void:
	UI.IDIOMA.definir(str(g.settings.get("idioma", "pt")))   # interface/idioma.gd
	g.SFX.ensure_buses()
	for chave in CANAIS:
		aplicar_volume(g, chave)
	GRAFICOS.usar(g.settings)
	if not g.headless:
		g.get_viewport().scaling_3d_scale = clampf(float(GRAFICOS.em_uso("resolucao_3d")), 0.5, 1.0)
		g.get_viewport().msaa_3d = {"x2": Viewport.MSAA_2X, "x4": Viewport.MSAA_4X}.get(GRAFICOS.em_uso("serrilhado"), Viewport.MSAA_DISABLED)
		Engine.max_fps = int(str(g.settings.get("limite_fps", "livre")).trim_prefix("f"))   # "livre" vira 0, sem limite
		var sincronia := DisplayServer.VSYNC_ENABLED if g.settings.get("vsync", true) else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != sincronia:
			DisplayServer.window_set_vsync_mode(sincronia)
		var fs: bool = g.settings.get("tela_cheia", false)
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (not fs and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)


static func aplicar_volume(g, chave: String) -> void:
	var valor := clampf(float(g.settings.get(chave, CFG.padroes()[chave])), 0.0, 1.0)
	if chave == "narracao" and g.get("narracao") != null:
		g.narracao.definir_volume(valor)
	for nome in CANAIS[chave]:
		var bus := AudioServer.get_bus_index(nome)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(valor, 0.0001)))
		AudioServer.set_bus_mute(bus, valor == 0.0)


# ---------------------------------------------------------------- abrir / fechar
static func no_dojo(g) -> bool:
	return g.mode == "treino" and g.state == "play"


static func open(g) -> void:
	g.pause_open = true
	g.pause_page = "dojo" if no_dojo(g) else "main"
	if g.P.size() > 0:
		g.P[0].aim = ""
	g.sfx.play("click")


static func close(g) -> void:
	CFG.soltar(g)
	g.pause_open = false
	save_settings(g)


static func back(g) -> void:
	CFG.soltar(g)
	if g.pause_page in ["teclas", "minimapa"]:
		sair_das_teclas(g)
	elif g.pause_page in ["main", "dojo"]:
		close(g)
	else:
		# configurações e confirmações: ESC volta ao menu, nunca fecha direto
		g.pause_page = "main"
	g.sfx.play("click", -6.0)


## Teclas e controle e o ajuste do minimapa abrem pela lista do menu ou pela aba do hub: voltam para onde estavam.
static func sair_das_teclas(g) -> void:
	if g.state == "hub" and g.hub_tab == "config":
		close(g)
	else:
		g.pause_page = "config"


# ---------------------------------------------------------------- onde fica cada coisa
# itens do menu conforme a tela: fora da partida não há "sair da partida"
static func itens_main(g) -> Array:
	var itens := [["resume", "CONTINUAR"], ["config", "CONFIGURAÇÕES"]]
	if g.state in ["play", "over"]:
		itens.append(["leave", "VOLTAR AO EDITOR" if g.test_map != "" else "SAIR DA PARTIDA"])
	itens.append(["quit", "FECHAR JOGO"])
	return itens


# painel do tamanho do conteúdo, sem sobra vazia, sempre no meio da tela
static func painel(g, pagina: String) -> Rect2:
	var altura := 262.0
	match pagina:
		"main": altura = 84.0 + itens_main(g).size() * 56.0 + 26.0
		"config": altura = 66.0 + CFG.altura(g.admin_tem_cargo()) + 74.0
		"minimapa": altura = 112.0 + CFG.dados()["minimapa"].size() * CFG.LINHA + 74.0
		"dojo": altura = 76.0 + CFG.dados()["dojo"].size() * CFG.LINHA + 82.0
	var larg: float = LARGURA.get(pagina, LARGURA_MENU)
	return Rect2(480.0 - larg * 0.5, 300.0 - altura * 0.5, larg, altura)


## Linhas da lista na página aberta (a geral ou a do Dojo).
static func linhas(g) -> Array:
	var p := painel(g, g.pause_page)
	if g.pause_page == "dojo":
		return CFG.linhas_de("dojo", Rect2(p.position.x + 32.0, p.position.y + 76.0, p.size.x - 64.0, 0.0))
	if g.pause_page == "minimapa":
		return CFG.linhas_de("minimapa", Rect2(p.position.x + 32.0, p.position.y + 106.0, p.size.x - 64.0, 0.0))
	return CFG.linhas(origem_lista(g), LARGURA_LISTA, g.admin_tem_cargo()) if g.pause_page == "config" else []


static func origem_lista(g) -> Vector2:
	return painel(g, "config").position + Vector2(30.0, 66.0)


static func buttons(g, pagina := "") -> Array:
	if pagina == "":
		pagina = g.pause_page
	var painel := painel(g, pagina)
	var out: Array = []
	var x := painel.position.x + 40
	var w := painel.size.x - 80
	var y := painel.position.y + 80
	match pagina:
		"main":
			for b in itens_main(g):
				out.append([Rect2(x, y, w, 44), b[0], b[1]])
				y += 56
		"config":
			out.append([Rect2(painel.get_center().x - 100.0, painel.end.y - 56.0, 200.0, 38.0), "back", TX.t("config.voltar")])
		"minimapa":
			var metade := w * 0.5 - 6.0
			out.append([Rect2(x, painel.end.y - 58.0, metade, 38.0), "mapa_restaurar", TX.t("config.minimapa.restaurar")])
			out.append([Rect2(x + metade + 12.0, painel.end.y - 58.0, metade, 38.0), "mapa_voltar", TX.t("config.voltar")])
		"dojo":
			var meio := w * 0.5 - 6.0
			out.append([Rect2(x, painel.end.y - 60.0, meio, 40.0), "leave", TX.t("config.dojo.sair")])
			out.append([Rect2(x + meio + 12.0, painel.end.y - 60.0, meio, 40.0), "resume", TX.t("config.dojo.voltar")])
		"confirm_leave", "confirm_quit":
			# cancelar primeiro e em destaque: sair nunca é o clique fácil
			var sim := "FECHAR JOGO" if pagina == "confirm_quit" else "SAIR DA PARTIDA"
			out.append([Rect2(x, y + 110, w * 0.5 - 6, 42), "back", "CANCELAR"])
			out.append([Rect2(x + w * 0.5 + 6, y + 110, w * 0.5 - 6, 42), "yes", sim])
	return out


# ---------------------------------------------------------------- clique e tecla
static func click(g, mp: Vector2) -> void:
	if g.pause_page == "teclas":
		UIT.click(g, mp)
		return
	if g.pause_page == "minimapa":
		var pega: String = g.MINIMAPA.pegar(g, mp)   # ele fica por cima do painel
		if pega != "":
			g.slider_ativo = pega
			return
	if g.pause_page == "config" and CFG.click_abas(g, origem_lista(g), mp):
		return
	var id := CFG.click(g, linhas(g), mp)
	if id in ["teclas", "minimapa", "dojo_heroi", "dojo_simulador", "admin_console"]:
		press(g, id)
	if id != "":
		return
	for b in buttons(g):
		if b[0].has_point(mp):
			press(g, b[1])
			return


static func press(g, id: String) -> void:
	g.sfx.play("click", -4.0)
	match id:
		"resume":
			close(g)
		"mapa_restaurar":
			g.MINIMAPA.restaurar(g)
			save_settings(g)
		"mapa_voltar":
			back(g)
		"config", "teclas", "minimapa":
			g.pause_open = true
			g.pause_page = id
		"admin_console":
			close(g)
			if g.admin_pode_abrir():
				g.admin_abrir_console()
			else:
				g.logout_confirm = true   # só no lobby: sair para entrar com a conta online
		"dojo_heroi":
			close(g)
			g.dojo_acao("heroi")
		"dojo_simulador":
			close(g)
			g.dojo_acao("simulador")
		"leave":
			# sala de treino e teste do editor saem direto; partida de verdade pergunta (conta como derrota)
			if g.mode == "treino":
				close(g)
				g.leave_match()
			else:
				g.pause_page = "confirm_leave"
		"quit":
			g.pause_page = "confirm_quit"
		"yes":
			if g.pause_page == "confirm_quit":
				save_settings(g)
				if g.mode != "treino" and g.state == "play":
					g.finish_match(false, true)
				g.get_tree().quit()
			else:
				close(g)
				g.leave_match()
		"back":
			g.pause_page = "main"


static func key(g, code: int) -> void:
	if g.pause_page == "teclas":
		UIT.key(g, code)
	elif code == KEY_ESCAPE:
		back(g)
	elif code == KEY_H and g.pause_page == "dojo":
		press(g, "dojo_heroi")


# ---------------------------------------------------------------- desenho
static func draw(g) -> void:
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	if g.pause_page == "teclas":
		UIT.draw(g)
		return
	var painel := painel(g, g.pause_page)
	var mp: Vector2 = g.get_global_mouse_position()
	C.cortina(g)
	C.painel(g, painel, true)
	var title: String = {"main": "PAUSA", "config": TX.t("config.titulo"), "dojo": TX.t("config.dojo.titulo"), "minimapa": TX.t("config.minimapa.titulo"), "confirm_leave": "SAIR DA PARTIDA?", "confirm_quit": "FECHAR O JOGO?"}.get(g.pause_page, "")
	C.nobre(g, title, Vector2(painel.position.x, painel.position.y + 42), 24, E.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER, painel.size.x)
	match g.pause_page:
		"main":
			var sub: String = {"1x1": "1 x 1", "3x3": "3 x 3", "ffa": "Todos contra todos", "runas": "Disputa das Runas", "treino": "Sala de treino"}.get(g.mode, g.mode) if g.state in ["play", "over"] else ("Lobby" if g.state == "hub" else "Arena of Ascendants")
			UI.text(g, sub + ("  ·  o jogo está parado" if g.state in ["play", "over"] else ""), Vector2(painel.position.x, painel.position.y + 66), E.T_LEGENDA + 1, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, painel.size.x)
			UI.text(g, "ESC continua", Vector2(painel.position.x, painel.end.y - 12), E.T_LEGENDA, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, painel.size.x)
		"config", "dojo", "minimapa":
			if g.pause_page == "config":
				CFG.draw_abas(g, origem_lista(g), LARGURA_LISTA, mp)
			else:
				CFG.draw(g, linhas(g), mp)
			if g.pause_page == "minimapa":
				C.paragrafo(g, TX.t("config.minimapa.dica"), painel.position + Vector2(32.0, 68.0), painel.size.x - 64.0, E.T_CORPO, E.APAGADO, 0, 1.35, HORIZONTAL_ALIGNMENT_CENTER)
			if g.pause_page == "dojo":
				C.texto(g, TX.t("config.dojo.dica"), Vector2(painel.position.x, painel.position.y + 61), E.T_CORPO, E.APAGADO, HORIZONTAL_ALIGNMENT_CENTER, painel.size.x)
		_:
			var msg := "A partida conta como derrota (abandono)." if g.pause_page == "confirm_leave" else "O jogo vai fechar de verdade."
			if g.pause_page == "confirm_quit" and g.state in ["play", "over"] and g.mode != "treino":
				msg += "\nSe estiver numa partida, ela conta como derrota."
			C.paragrafo(g, msg, Vector2(painel.position.x + 40, painel.position.y + 104), painel.size.x - 80, E.T_DESTAQUE, E.TEXTO, 0, 1.4, HORIZONTAL_ALIGNMENT_CENTER)
	for b in buttons(g):
		var principal: bool = b[1] == "resume" or (b[1] == "back" and g.pause_page != "config")
		C.botao(g, b[0], b[2], mp, "principal" if principal else "comum", true, E.T_DESTAQUE)
	if g.pause_page == "minimapa":
		g.MINIMAPA.desenhar_ajuste(g, mp)
