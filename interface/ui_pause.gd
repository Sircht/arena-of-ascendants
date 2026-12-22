extends RefCounted
# Menu do ESC (partida, lobby e login): continuar, configurações, sair da partida e fechar o jogo.
# Fechar o jogo sempre pede confirmação clara; cancelar ou ESC na confirmação volta para este menu.
# O jogo fica parado enquanto o menu está aberto. As configurações ficam salvas neste PC (accounts.cfg, seção meta).

const UI := preload("res://interface/ui.gd")
const UIT := preload("res://interface/ui_teclas.gd")   # página "teclas e controle"
const CTRL := preload("res://nucleo/controles.gd")
const NAVHUB := preload("res://nucleo/navegacao_hub.gd")   # sair da conta sempre confirma
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.05, 0.06, 0.1, 0.96)
const LINE := Color(0.42, 0.34, 0.25)
const PAUSA := Rect2(300, 70, 360, 466)
const CONFIG := Rect2(270, 25, 420, 550)
const CANAIS := {"volume": ["Master"], "musica": ["Musica"], "passos": ["Passos"],
    "efeitos": ["Efeitos", "Interface", "Ambiente", "Vozes"], "narracao": []}
# abas das configurações: cada controle aparece uma vez só, na aba dele
const SLIDERS := ["volume", "musica", "efeitos", "narracao", "tremor", "dojo_velocidade", "passos"]
const ABAS := [["controles", "Controles"], ["som", "Som"], ["video", "Vídeo"], ["jogo", "Jogo"], ["acessibilidade", "Acessibilidade"], ["conta", "Conta"]]
const LINHAS := {
	"controles": [["teclas", "Teclas e controle", "botao"]],
	"som": [["volume", "Volume geral", "slider"], ["musica", "Música", "slider"], ["efeitos", "Efeitos", "slider"], ["passos", "Passos", "slider"], ["narracao", "Voz do Helmy", "slider"], ["som_hover", "Som ao passar o mouse", "liga"]],
	"video": [["qualidade", "Qualidade", "botao"], ["tela_cheia", "Tela cheia", "liga"], ["zoom", "Zoom da câmera", "botao"], ["mostrar_fps", "Mostrar FPS", "liga"]],
	"jogo": [["idioma", "Idioma", "idioma"], ["compartilhar", "Enviar dados anônimos", "liga"]],
	"acessibilidade": [["tremor", "Tremida da tela", "slider"], ["numeros_dano", "Números de dano", "liga"]],
	"conta": [["conta_nome", "Nome", "texto"], ["conta_email", "E-mail vinculado", "texto"], ["sair_conta", "Sair da conta", "botao"]],
	"dojo": [["dojo_heroi", "Trocar herói (H)", "botao"], ["dojo_boneco", "Boneco no mouse", "botao"], ["dojo_tirar", "Tirar boneco", "botao"], ["dojo_zerar", "Zerar dano", "botao"], ["dojo_inimigo", "Inimigo", "botao"], ["dojo_tier", "Tier do bot", "botao"], ["dojo_velocidade", "Velocidade do inimigo", "slider"], ["dojo_vida", "Vida infinita", "liga"], ["dojo_ult", "Ult cheia", "liga"], ["dojo_cd", "Sem recarga", "liga"], ["dojo_buff", "Spawnar buff", "botao"], ["dojo_posicao", "Resetar posição", "botao"], ["dojo_reset", "Resetar skills", "botao"], ["dojo_dojo2", "Dojo 2 dev", "liga"]],
}
static var aba := "controles"


static func linhas_atuais(g) -> Array:
	var out: Array = []
	for l in LINHAS[aba]:
		if l[0] == "dojo_dojo2" and not (g.is_adm and g.mode == "treino"):
			continue   # Dojo 2 invisivel para jogador comum
		out.append(l)
	return out


static func abas(g) -> Array:
	var out := ABAS.duplicate()
	if g.mode == "treino" and g.state == "play":
		out.append(["dojo", "Dojo"])   # aba só existe dentro do Dojo
	return out

# sliders padrão de volume/música/efeitos da mixagem: data/audio.json
const DEFAULTS := {"volume": 0.85, "musica": 0.7, "efeitos": 0.9, "passos": 0.8, "narracao": 0.9, "mouse_no_wasd": 0.0, "qualidade": "media", "tela_cheia": false, "numeros_dano": true, "tremor": 1.0, "mostrar_fps": false, "compartilhar": false, "som_hover": true, "dojo_velocidade": 0.5}


# ---------------------------------------------------------------- configurações
static func load_settings(g) -> void:
	var s: Dictionary = DEFAULTS.duplicate()
	if g.accounts != null:
		var saved = g.accounts.cf.get_value("meta", "config", {})
		if typeof(saved) == TYPE_DICTIONARY:
			s.merge(saved, true)
	# idioma: na primeira vez segue o idioma do Windows (português ou inglês)
	if not s.has("idioma"):
		s["idioma"] = "pt" # portugues e o padrao; ingles so se o jogador trocar
	if not s.has("mouse_no_wasd_padrao_zero_aplicado"):
		s["mouse_no_wasd_padrao_zero_aplicado"] = true
	var migrou: bool = CTRL.migrar(s)   # poção F vira tecla 1, só padrão antigo salvo
	g.settings = s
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
		_aplicar_volume(g, chave)
	if not g.headless:
		var q: Array = {"baixa": [0.7, Viewport.MSAA_DISABLED], "media": [0.85, Viewport.MSAA_2X], "alta": [1.0, Viewport.MSAA_4X]}.get(str(g.settings.get("qualidade", "media")), [0.85, Viewport.MSAA_2X])
		g.get_viewport().scaling_3d_scale = float(q[0])
		g.get_viewport().msaa_3d = int(q[1])
		var fs: bool = g.settings.get("tela_cheia", false)
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (not fs and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)


static func _aplicar_volume(g, chave: String) -> void:
	var valor := clampf(float(g.settings.get(chave, DEFAULTS[chave])), 0.0, 1.0)
	if chave == "narracao" and g.get("narracao") != null:
		g.narracao.definir_volume(valor)
	for nome in CANAIS[chave]:
		var bus := AudioServer.get_bus_index(nome)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(valor, 0.0001)))
		AudioServer.set_bus_mute(bus, valor == 0.0)


# a lista de configurações também aparece direto na aba CONFIG do hub (ui_hub.gd), noutro lugar:
# desloc move o painel inteiro (0 = menu do ESC); embutido tira título e VOLTAR
static var desloc := Vector2.ZERO
static var embutido := false


static func painel_config() -> Rect2:
	return Rect2(CONFIG.position + desloc, CONFIG.size)


static func linha(i: int) -> Rect2:
	var c := painel_config()
	var passo := 30.0 if aba == "dojo" else 46.0
	return Rect2(c.position.x + 210, c.position.y + 150 + i * passo, 176, 26)


static func aba_rect(i: int, total := 6) -> Rect2:
	var c := painel_config()
	if total > 6:
		return Rect2(c.position.x + 14 + (i % 4) * 99, c.position.y + 58 + (i / 4) * 32, 93, 26)
	return Rect2(c.position.x + 14 + (i % 3) * 132, c.position.y + 58 + (i / 3) * 32, 126, 26)


static func trilho(chave: String) -> Rect2:
	var i := 0
	for l in LINHAS[aba]:
		if l[0] == chave:
			break
		i += 1
	if i >= LINHAS[aba].size():
		return Rect2()
	var r := linha(i)
	return Rect2(r.position.x + 5, r.get_center().y - 2, r.size.x - 54, 4)


static func arrastar(g, x: float) -> void:
	var r := trilho(g.slider_ativo)
	g.settings[g.slider_ativo] = roundf(clampf((x - r.position.x) / r.size.x, 0, 1) * 100) / 100
	if CANAIS.has(g.slider_ativo):
		_aplicar_volume(g, g.slider_ativo)
	g.queue_redraw()


static func soltar(g) -> void:
	if g.slider_ativo != "":
		g.slider_ativo = ""
		save_settings(g)


# ---------------------------------------------------------------- abrir / fechar
static func open(g) -> void:
	g.pause_open = true
	g.pause_page = "main"
	if aba == "dojo" and not (g.mode == "treino" and g.state == "play"):
		aba = "controles"
	if g.P.size() > 0:
		g.P[0].aim = ""
	g.sfx.play("click")


static func close(g) -> void:
	g.slider_ativo = ""
	g.pause_open = false
	save_settings(g)


static func back(g) -> void:
	soltar(g)
	if g.pause_page == "confirm_logout":
		g.pause_page = "config"   # cancelar sair volta para as configurações
	elif g.pause_page == "teclas":
		g.pause_page = "config"
	elif g.pause_page == "main":
		close(g)
	else:
		# configurações e confirmações: ESC volta ao menu, nunca fecha direto
		g.pause_page = "main"
	g.sfx.play("click", -6.0)


# ---------------------------------------------------------------- botões
# itens do menu conforme a tela: fora da partida não há "sair da partida"
static func itens_main(g) -> Array:
	var itens := [["resume", "CONTINUAR"], ["config", "CONFIGURAÇÕES"]]
	if g.state in ["play", "over"]:
		itens.append(["leave", "VOLTAR AO EDITOR" if g.test_map != "" else "SAIR DA PARTIDA"])
	itens.append(["quit", "FECHAR JOGO"])
	return itens


# painel do tamanho do conteúdo, sem sobra vazia (configurações mantém o painel próprio)
static func painel(g, pagina: String) -> Rect2:
	if pagina == "config":
		return painel_config()
	var altura := 84.0 + itens_main(g).size() * 56.0 + 26.0 if pagina == "main" else 262.0
	return Rect2(PAUSA.position.x, 300.0 - altura * 0.5, PAUSA.size.x, altura)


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
			var lista_abas := abas(g)
			for i in lista_abas.size():
				out.append([aba_rect(i, lista_abas.size()), "aba_" + lista_abas[i][0], lista_abas[i][1]])
			var linhas: Array = linhas_atuais(g)
			for i in linhas.size():
				var l: Array = linhas[i]
				if l[2] == "idioma":
					var r := linha(i)
					out.append([Rect2(r.position, Vector2(90, 26)), "pt", "Português"])
					out.append([Rect2(r.position + Vector2(94, 0), Vector2(82, 26)), "en", "English"])
				elif l[2] in ["liga", "botao"]:
					out.append([linha(i), l[0], "ALTERAR" if l[0] == "teclas" else ""])
			if not embutido:
				out.append([Rect2(x, painel.end.y - 56, w, 38), "back", "VOLTAR"])
		"confirm_leave", "confirm_quit", "confirm_logout":
			# cancelar primeiro e em destaque: sair nunca é o clique fácil
			var sim := "FECHAR JOGO" if pagina == "confirm_quit" else ("SAIR DA CONTA" if pagina == "confirm_logout" else "SAIR DA PARTIDA")
			out.append([Rect2(x, y + 110, w * 0.5 - 6, 42), "back", "CANCELAR"])
			out.append([Rect2(x + w * 0.5 + 6, y + 110, w * 0.5 - 6, 42), "yes", sim])
	return out


static func click(g, mp: Vector2) -> void:
	if g.pause_page == "teclas":
		UIT.click(g, mp)
		return
	if g.pause_page == "config":
		for chave in SLIDERS:
			if trilho(chave).grow_individual(7, 11, 7, 11).has_point(mp):
				g.slider_ativo = chave
				arrastar(g, mp.x)
				return
	for b in buttons(g):
		if b[0].has_point(mp):
			press(g, b[1])
			return


static func press(g, id: String) -> void:
	g.sfx.play("click", -4.0)
	if id.begins_with("aba_"):
		aba = id.trim_prefix("aba_")
		g.queue_redraw()
		return
	match id:
		"qualidade":
			var ordem := ["baixa", "media", "alta"]
			g.settings["qualidade"] = ordem[(ordem.find(str(g.settings.get("qualidade", "media"))) + 1) % 3]
			apply(g)
			save_settings(g)
		"sair_conta":
			# Nunca sai direto: nas configurações embutidas do hub abre o modal
			# do hub; no overlay de configurações abre a confirmação da pausa.
			if str(g.acc_name) != "":
				if g.state == "hub" and not g.pause_open:
					g.navegacao_hub.sincronizar(g.hub_tab, g.logout_confirm)
					if g.navegacao_hub.pedir_sair_da_conta() == NAVHUB.ACAO_CONFIRMAR_SAIDA:
						g.logout_confirm = true
				else:
					g.pause_open = true
					g.pause_page = "confirm_logout"
		"resume":
			close(g)
		"config":
			g.pause_page = "config"
		"teclas":
			g.pause_page = "teclas"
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
			if g.pause_page == "confirm_logout":
				close(g)
				g.logout()
			elif g.pause_page == "confirm_quit":
				save_settings(g)
				if g.mode != "treino" and g.state == "play":
					g.finish_match(false, true)
				g.get_tree().quit()
			else:
				close(g)
				g.leave_match()
		"back":
			# cancelar sair da conta volta para as configurações; o resto cai
			# no menu do ESC, como antes
			g.pause_page = "config" if g.pause_page == "confirm_logout" else "main"
		"pt", "en":
			g.settings["idioma"] = id
			UI.IDIOMA.definir(id)
			g.update_pass_hint()
			save_settings(g)
			g.queue_redraw()
		"tela_cheia", "numeros_dano", "mostrar_fps":
			g.settings[id] = not g.settings.get(id, false)
			apply(g)
		"som_hover":
			g.settings[id] = not g.settings.get(id, true)
			save_settings(g)
		"compartilhar":
			g.settings[id] = not g.settings.get(id, false)
			g.TEL.set_enabled(g, g.settings[id])
			save_settings(g)
		"dojo_heroi", "dojo_boneco", "dojo_tirar", "dojo_zerar", "dojo_andar", "dojo_vida", "dojo_cd", "dojo_reset", "dojo_inimigo", "dojo_tier", "dojo_ult", "dojo_buff", "dojo_posicao", "dojo_dojo2":
			g.dojo_acao(id.trim_prefix("dojo_"))
			if id in ["dojo_heroi", "dojo_reset"]:
				close(g)
		"zoom":
			var steps := [0.6, 0.7, 0.8, 0.9, 1.0, 1.15, 1.3]
			var i := 0
			for k in range(steps.size()):
				if g.view_zoom_target >= steps[k] - 0.01:
					i = k
			g.view_zoom_target = clampf(steps[(i + 1) % steps.size()], g.ZOOM_MIN, g.ZOOM_MAX)
			g.save_zoom()


static func key(g, code: int) -> void:
	if g.pause_page == "teclas":
		UIT.key(g, code)
		return
	match code:
		KEY_ESCAPE:
			back(g)


# ---------------------------------------------------------------- desenho
# ---------------------------------------------------------------- aba CONFIG do hub (sem menu intermediário)
# desenha a mesma lista de configurações com o painel no ponto `origem` (canto de cima à esquerda)
static func draw_embutido(g, origem: Vector2, mp: Vector2) -> void:
	desloc = origem - CONFIG.position
	embutido = true
	_corpo_config(g, mp)
	_botoes(g, mp, "config")
	desloc = Vector2.ZERO
	embutido = false


static func click_embutido(g, origem: Vector2, mp: Vector2) -> bool:
	desloc = origem - CONFIG.position
	embutido = true
	var usou := false
	for chave in SLIDERS:
		if trilho(chave).grow_individual(7, 11, 7, 11).has_point(mp):
			g.slider_ativo = chave
			g.set_meta("slider_desloc", desloc)
			arrastar(g, mp.x)
			usou = true
			break
	if not usou:
		for b in buttons(g, "config"):
			if b[0].has_point(mp):
				if b[1] == "teclas":
					g.open_settings()
				press(g, b[1])
				usou = true
				break
	desloc = Vector2.ZERO
	embutido = false
	return usou


# arrastar o slider da aba CONFIG (o painel está deslocado)
static func arrastar_embutido(g, x: float) -> void:
	desloc = g.get_meta("slider_desloc", Vector2.ZERO)
	arrastar(g, x)
	desloc = Vector2.ZERO


static func draw(g) -> void:
	var painel := painel(g, g.pause_page)
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	if g.pause_page == "teclas":
		UIT.draw(g)
		return
	var mp: Vector2 = g.get_global_mouse_position()
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.01, 0.01, 0.04, 0.62))
	UI.panel_bg(g, painel)
	UI.deco_frame(g, painel)
	var top := Vector2(painel.get_center().x, painel.position.y)
	UI.gem(g, top, 8.0, GOLD)
	UI.gem(g, top, 4.0, Color(0.8, 0.15, 0.1))
	var title: String = {"main": "PAUSA", "config": "CONFIGURAÇÕES", "confirm_leave": "SAIR DA PARTIDA?", "confirm_quit": "FECHAR O JOGO?", "confirm_logout": "SAIR DA CONTA?"}.get(g.pause_page, "")
	UI.text(g, title, Vector2(painel.position.x, painel.position.y + 46), 26, GOLD, HORIZONTAL_ALIGNMENT_CENTER, painel.size.x, true)
	var x := painel.position.x + 40
	if g.pause_page == "main":
		var sub: String = {"1x1": "1 x 1", "3x3": "3 x 3", "ffa": "Todos contra todos", "treino": "Sala de treino"}.get(g.mode, g.mode) if g.state in ["play", "over"] else ("Lobby" if g.state == "hub" else "Arena of Ascendants")
		UI.text(g, sub + ("  ·  o jogo está parado" if g.state in ["play", "over"] else ""), Vector2(painel.position.x, painel.position.y + 66), 11, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER, painel.size.x)
	elif g.pause_page == "config":
		_corpo_config(g, mp)
	else:
		var msg := "A partida conta como derrota (abandono)." if g.pause_page == "confirm_leave" else ("Você volta para a tela de login." if g.pause_page == "confirm_logout" else "O jogo vai fechar de verdade.")
		if g.pause_page == "confirm_quit" and g.state in ["play", "over"] and g.mode != "treino":
			msg += "\nSe estiver numa partida, ela conta como derrota."
		g.draw_multiline_string(ThemeDB.fallback_font, Vector2(x, painel.position.y + 120), UI.IDIOMA.t(msg), HORIZONTAL_ALIGNMENT_CENTER, painel.size.x - 80, 14, -1, Color(0.9, 0.9, 0.95))
	_botoes(g, mp, g.pause_page)
	if g.pause_page == "main":
		UI.text(g, "ESC continua", Vector2(painel.position.x, painel.end.y - 12), 9, Color(0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_CENTER, painel.size.x)


static func _corpo_config(g, mp: Vector2) -> void:
	var x := painel_config().position.x + 34
	var linhas: Array = linhas_atuais(g)
	for i in linhas.size():
		var l: Array = linhas[i]
		var r := linha(i)
		UI.text(g, l[1], Vector2(x, r.position.y + 18), 13, Color.WHITE)
		if l[2] == "texto":
			var valor := str(g.acc_name) if l[0] == "conta_nome" else ""
			if l[0] == "conta_email" and g.accounts != null and str(g.acc_name) != "":
				valor = str(g.accounts.email_of(g.acc_name))
			if valor == "":
				valor = "Sem conta" if l[0] == "conta_nome" else "Nenhum"
			UI.text(g, valor, Vector2(r.position.x, r.position.y + 18), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, r.size.x)
	for l in linhas:
		if l[2] != "slider":
			continue
		var r := trilho(l[0])
		var val := clampf(float(g.settings.get(l[0], DEFAULTS[l[0]])), 0.0, 1.0)
		var ponta := Vector2(r.position.x + r.size.x * val, r.get_center().y)
		var ativo: bool = g.slider_ativo == l[0] or r.grow(7).has_point(mp)
		g.draw_rect(r, Color(0.24, 0.24, 0.29))
		g.draw_rect(Rect2(r.position, Vector2(r.size.x * val, r.size.y)), GOLD)
		UI.gem(g, ponta, 8 if ativo else 6, GOLD)
		UI.gem(g, ponta, 3, Color.WHITE if ativo else INK)
		UI.text(g, "%d%%" % roundi(val * 100), Vector2(r.end.x + 7, ponta.y + 5), 14, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 42, true)
	var nota: String = ""
	if nota != "":
		UI.text(g, nota, Vector2(painel_config().position.x, painel_config().end.y - 68), 9, Color(0.65, 0.68, 0.8), HORIZONTAL_ALIGNMENT_CENTER, painel_config().size.x)


static func _botoes(g, mp: Vector2, pagina: String) -> void:
	for b in buttons(g, pagina):
		var r: Rect2 = b[0]
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		var label: String = b[2]
		var on := false
		if str(b[1]).begins_with("aba_"):
			on = aba == str(b[1]).trim_prefix("aba_")
		match b[1]:
			"pt", "en":
				on = UI.IDIOMA.atual == b[1]
			"tela_cheia", "numeros_dano", "mostrar_fps":
				on = g.settings.get(b[1], false)
				label = "LIGADO" if on else "DESLIGADO"
			"compartilhar":
				on = g.settings.get(b[1], false)
			"som_hover":
				on = g.settings.get(b[1], true)
				label = "LIGADO" if on else "DESLIGADO"
			"qualidade":
				label = str({"baixa": "BAIXA", "media": "MÉDIA", "alta": "ALTA"}.get(str(g.settings.get("qualidade", "media")), "MÉDIA"))
				on = true
			"sair_conta":
				label = "SAIR"
			"dojo_andar", "dojo_vida", "dojo_cd", "dojo_ult", "dojo_dojo2":
				on = g.tr_walk if b[1] == "dojo_andar" else (g.tr_god if b[1] == "dojo_vida" else (g.tr_nocd if b[1] == "dojo_cd" else (g.dojo_ult_cheia if b[1] == "dojo_ult" else g.dojo2_ativo)))
				label = "SIM" if on else "NÃO"
			"dojo_inimigo":
				label = g.dojo_inimigo_modo.to_upper()
				on = true
			"dojo_tier":
				label = g.dojo_tier.to_upper()
				on = true
			"dojo_heroi", "dojo_boneco", "dojo_tirar", "dojo_zerar", "dojo_reset", "dojo_buff", "dojo_posicao":
				label = "ABRIR" if b[1] == "dojo_heroi" else "FAZER"
			"zoom":
				label = "%.2fx" % g.view_zoom_target
				on = true
		var main_btn: bool = b[1] in ["resume"] or (b[1] == "back" and pagina in ["confirm_leave", "confirm_quit", "confirm_logout"])
		var fs := 15 if r.size.y >= 38 else 11
		if r.size.y >= 30:
			UI.ornate_button(g, r, label, fs, hov, true, main_btn)
		else:
			# botões pequenos das configurações: mesmo estilo, sem enfeites nas pontas
			g.draw_rect(r, Color(0.36, 0.2, 0.06, 0.9) if on else Color(0.07, 0.05, 0.05, 0.85))
			g.draw_rect(r, Color(1.0, 0.86, 0.5) if hov else (GOLD if on else LINE), false, 1.0)
			UI.text_serif(g, label, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.36), fs, Color(1.0, 0.95, 0.82), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 1)
