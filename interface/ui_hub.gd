extends RefCounted
# Hub (lobby) depois do login: JOGAR (contra bots / contra jogadores / última partida) e PERFIL
# (nível, estatísticas, heróis mais jogados e histórico de partidas).
# Os dados vêm de accounts.gd (get_profile / get_history), gravados ao fim de cada partida.

const UI := preload("res://interface/ui.gd")
const UIPA := preload("res://interface/ui_pause.gd")   # lista de configurações embutida na aba CONFIG
const UIS := preload("res://interface/ui_select.gd")
const SPL := preload("res://interface/splash.gd")
const PRG := preload("res://nucleo/progress.gd")
const UIHE := preload("res://interface/ui_heroes.gd")
const UICITY := preload("res://interface/ui_city.gd")
const AMIGOS := preload("res://nucleo/amigos.gd")
const ASC_BOTS := preload("res://nucleo/ascensao_bots.gd")   # Ascensão normal: quantidade fixa, sem escolha no hub
const NAV := preload("res://nucleo/navegacao_hub.gd")   # abas, engrenagem, Enter e sair da conta
# a cidade é opcional: o hub abre em JOGAR e a aba CIDADE (tecla 5) leva ao lobby de Pedraluz
const TABS := NAV.DESTINOS
const TAB_NAMES := ["JOGAR", "PERSONAGENS", "MISSÕES", "COLEÇÃO", "LOJA", "CONFIG", "PERFIL", "CONQUISTAS", "CIDADE"]
# Layout e textos do lobby em data/hub_lobby.json (trocar cor, texto e novidade sem código)
const ARQ_LOBBY := "res://data/hub_lobby.json"
static var _lobby := {}
static func lobby() -> Dictionary:
	if _lobby.is_empty() and FileAccess.file_exists(ARQ_LOBBY):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ_LOBBY))
		if d is Dictionary:
			_lobby = d
	return _lobby
static func cor_lobby(chave: String, padrao: Color) -> Color:
	var v := str(lobby().get("cores", {}).get(chave, ""))
	return Color.html(v) if v.length() >= 6 else padrao
const UICOL := preload("res://interface/ui_colecao.gd")   # COLEÇÃO, LOJA rotativa e painel de ouro
# CIDADE DESLIGADA por enquanto (pedido do Christopher): a aba some e a tecla 5 não abre.
# O código da cidade continua todo aqui; para voltar, troque para true.
const CIDADE_LIGADA := false
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.03, 0.035, 0.06)
const WIN := Color(0.35, 0.85, 0.5)
const LOSS := Color(0.95, 0.38, 0.35)


# ---------------------------------------------------------------- áreas clicáveis
# abas que aparecem no hub (sem a cidade quando ela está desligada)
static func tabs() -> Array:
	# sem CONFIG no topo (pedido do Christopher): a engrenagem do canto abre as
	# configurações. A tela config continua existindo, só sai da fileira de abas.
	# topo: Jogar, Personagens, Missões, Vestiário, Loja.
	# Sem rankings nem vencedores: não há servidor para isso fazer sentido.
	return NAV.ABAS_VISIVEIS.duplicate()

static func tab_rect(i: int) -> Rect2:
	return Rect2(172.0 + i * 104.0, 16.0, 100.0, 36.0)

static func recompensa_rect() -> Rect2:
	return Rect2(24, 116, 210, 92)

static func passe_rect() -> Rect2:
	return Rect2(24, 224, 210, 76)

static func amigos_rect() -> Rect2:
	return Rect2(684, 482, 252, 54)

static func jogador_rect() -> Rect2:
	return Rect2(350, 530, 260, 50)

# engrenagem discreta do hub: fonte única da geometria, separada do
# perfil (acima) e de sair da conta (à direita, folga de 18 px)
static func gear_rect() -> Rect2:
	return Rect2(820, 58, 28, 28)

static func logout_rect() -> Rect2:
	return Rect2(866, 60, 80, 24)

# cartão do perfil: termina antes da linha da engrenagem e de sair da conta
static func perfil_rect() -> Rect2:
	return Rect2(700, 10, 246, 48)

static func card_rect(i: int) -> Rect2:
	return [Rect2(684, 150, 252, 212), Rect2(684, 378, 252, 88), Rect2(684, 378, 252, 88), Rect2(684, 378, 252, 88)][i]

static func arena_rect() -> Rect2:
	return Rect2(846, 166, 76, 34)

static func mode_rect(i: int) -> Rect2:
	# 1x1, 3x3 e ASCENSÃO (todos contra todos no mapa base 3D)
	return Rect2(700.0 + i * 62.0, 216.0, 58.0, 28.0)

# Ascensão normal: só SOLO ou DUPLAS. Quantidade fixa em data/ascensao_bots.json,
# sem botões de número de inimigos. Sala criada mantém quantidade e formato livres.
static func formato_rect(i: int) -> Rect2:
	return Rect2(700.0 + i * 112.0, 252.0, 108.0, 24.0)

static func diff_rect(i: int) -> Rect2:
	return Rect2(700.0 + i * 74.0, 284.0, 70.0, 26.0)

static func play_rect() -> Rect2:
	return Rect2(700, 316, 220, 40)

static func pvp_rect(i: int) -> Rect2:
	return Rect2(700.0 + i * 112.0, 416.0, 108.0, 30.0)

static func rematch_rect() -> Rect2:
	return Rect2(700, 562, 220, 0)

static func train_rect() -> Rect2:
	return Rect2(836, 314, 84, 34)


# Dojo voltou: botão visível no JOGAR, arena limpa de treinar sem partida.
static func dojo_rect() -> Rect2:
	return Rect2(24, 316, 210, 58)

static func editor_rect() -> Rect2:
	return Rect2(744, 314, 84, 34)

# lista de títulos na aba CONQUISTAS (clique para usar)
static func title_rect(i: int) -> Rect2:
	return Rect2(36.0 + (i % 2) * 196.0, 150.0 + int(i / 2) * 34.0, 188.0, 28.0)

const TITLE_ROWS := 6


# ---------------------------------------------------------------- ações
static func go_select(g, mode: String = "") -> void:
	if mode != "":
		g.mode = mode
	g.match_vs = "bots"
	ASC_BOTS.aplicar(g)
	UIS.reset(g)
	g.sel_anim = 0.0
	g.res_text = ""
	g.state = "menu"
	g.sfx.play("select")


static func toast(g, s: String) -> void:
	g.hub_msg = s
	g.hub_msg_t = 2.5
	g.sfx.play("block", -6.0)


static func click(g, mp: Vector2) -> void:
	g.navegacao_hub.sincronizar(g.hub_tab, g.logout_confirm)
	if g.get("logout_confirm"):
		var alvo := "confirmar" if Rect2(350, 310, 120, 36).has_point(mp) else ("cancelar" if Rect2(490, 310, 120, 36).has_point(mp) else "fora")
		var acao: String = g.navegacao_hub.ao_clicar_confirmacao(alvo)
		g.logout_confirm = g.navegacao_hub.confirmacao_saida_aberta()
		if acao == NAV.ACAO_SAIR_DA_CONTA:
			g.logout()
		return
	if UICOL.click_painel_ouro(g, mp):
		return
	for i in range(tabs().size()):
		if tab_rect(i).has_point(mp):
			set_tab(g, tabs()[i])
			g.sfx.play("click")
	if logout_rect().has_point(mp):
		if g.navegacao_hub.pedir_sair_da_conta() == NAV.ACAO_CONFIRMAR_SAIDA:
			g.logout_confirm = true
		return
	if perfil_rect().has_point(mp):
		set_tab(g, "perfil")
		g.sfx.play("click")
		return
	if g.hub_tab == "cidade":
		UICITY.click(g, mp)
		return
	if g.hub_tab == "conquistas":
		click_titles(g, mp)
		return
	if g.hub_tab == "herois":
		UIHE.click(g, mp)
		return
	if g.hub_tab == "loja":
		if not UICOL.click_loja(g, mp):
			UICITY.shop_click(g, mp)
		return
	if g.hub_tab == "colecao":
		UICOL.click_colecao(g, mp)
		return
	if g.hub_tab == "missoes":
		if Rect2(620, 500, 220, 44).has_point(mp):
			set_tab(g, "conquistas")
			g.sfx.play("click")
		return
	if g.hub_tab == "config":
		if UICOL.resgate_botao("config").has_point(mp):
			UICOL.resgatar(g)
			return
		if UIPA.click_embutido(g, cfg_origem(), mp):
			return
		if cfg_ver_perfil().has_point(mp):
			set_tab(g, "perfil")
			g.sfx.play("click")
		elif cfg_ver_conquistas().has_point(mp):
			set_tab(g, "conquistas")
			g.sfx.play("click")
		elif cfg_sair().has_point(mp):
			if g.navegacao_hub.pedir_sair_da_conta() == NAV.ACAO_CONFIRMAR_SAIDA:
				g.logout_confirm = true
		return
	if g.hub_tab != "jogar":
		return
	if recompensa_rect().has_point(mp) or passe_rect().has_point(mp):
		set_tab(g, "missoes")
		g.sfx.play("click")
		return
	if jogador_rect().has_point(mp):
		set_tab(g, "perfil")
		g.sfx.play("click")
		return
	if amigos_rect().has_point(mp):
		set_tab(g, "missoes")
		g.sfx.play("click")
		return
	for i in range(3):
		if mode_rect(i).has_point(mp):
			g.modo3d = true
			g.mode = ["1x1", "3x3", "ffa"][i]
			g.match_vs = "bots"
			ASC_BOTS.aplicar(g)
			g.sfx.play("click")
	if g.mode == "ffa":
		for i in range(2):
			if formato_rect(i).has_point(mp):
				g.ffa_duplas = i == 1
				g.match_vs = "bots"
				ASC_BOTS.aplicar(g)
				g.sfx.play("click")
	for i in range(3):
		if diff_rect(i).has_point(mp):
			g.diff = i
			g.sfx.play("click")
	if play_rect().has_point(mp):
		go_select(g)
	for i in range(2):
		if pvp_rect(i).has_point(mp):
			g.modo3d = true
			if g.pvp_available:
				g.UILAN.open(g, i == 0)
			else:
				toast(g, "Partidas contra jogadores chegam em breve")
	if rematch_rect().has_point(mp) and not g.hist.is_empty():
		rematch(g)
	if dojo_rect().has_point(mp):
		g.go_training()
		return


# revanche: mesmo herói, modo e dificuldade, direto para a luta (sem passar pela seleção)
static func rematch(g) -> void:
	if g.hist.is_empty():
		return
	var h: Dictionary = g.hist[0]
	var md: String = h.get("mode", g.mode)
	if not md in ["1x1", "3x3", "ffa"] or h.get("vs", "bots") != "bots":
		go_select(g, md if md in ["1x1", "3x3", "ffa"] else "")
		return
	g.diff = int(h.get("diff", g.diff))
	g.my_cls = h.get("hero", g.my_cls)
	g.modo3d = true
	g.mode = md
	g.match_vs = "bots"
	ASC_BOTS.aplicar(g)
	g.res_text = ""
	g.foe_cls = []
	g.pick_teams()
	g.sfx.play("lockin")
	g.begin()


static func set_tab(g, tab: String) -> void:
	g.navegacao_hub.sincronizar(g.hub_tab, g.logout_confirm)
	if not g.navegacao_hub.selecionar_destino(tab):
		return
	if tab == "herois" and g.hub_tab != "herois":
		UIHE.open(g)
	g.hub_tab = tab
	g.hub_anim = 0.0


static func key(g, code: int) -> void:
	# Enter nunca navega no hub. main.gd também barra antes daqui para a
	# confirmação modal não deixar tecla atravessar.
	if code in [KEY_ENTER, KEY_KP_ENTER]:
		return
	if g.hub_tab == "cidade" and UICITY.key(g, code):
		return
	if g.hub_tab == "herois" and code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S]:
		UIHE.key(g, code)
		return
	match code:
		KEY_1:
			set_tab(g, "jogar")
		KEY_2:
			set_tab(g, "herois")
		KEY_3:
			set_tab(g, "missoes")
		KEY_4:
			set_tab(g, "colecao")
		KEY_5:
			set_tab(g, "loja")
		KEY_6:
			set_tab(g, "missoes")
		KEY_M:
			g.modo3d = true
			g.mode = "3x3" if g.mode == "1x1" else ("ffa" if g.mode == "3x3" else "1x1")
			ASC_BOTS.aplicar(g)
			g.sfx.play("click")
		KEY_R:
			if g.hub_tab == "jogar" and not g.hist.is_empty():
				rematch(g)
		KEY_D:
			if g.hub_tab == "jogar":
				g.go_training()


# ---------------------------------------------------------------- dados
static func fav_hero(g) -> String:
	var best := ""
	var bg := -1
	for h in g.prof.get("heroes", {}):
		if g.ORDER.has(h) and int(g.prof["heroes"][h]["g"]) > bg:
			bg = int(g.prof["heroes"][h]["g"])
			best = h
	return best if best != "" else g.my_cls


static func pct(a: float, b: float) -> String:
	return "%d%%" % int(round(100.0 * a / b)) if b > 0.0 else "-"


# os n heróis mais jogados pela conta (empate: mais maestria, depois a ordem normal)
static func top_heroes(g, n: int) -> Array:
	var hs: Dictionary = g.prof.get("heroes", {})
	var list: Array = g.ORDER.duplicate()
	list.sort_custom(func(a, b):
		var ga := int(hs.get(a, {}).get("g", 0))
		var gb := int(hs.get(b, {}).get("g", 0))
		if ga != gb:
			return ga > gb
		var ma := int(hs.get(a, {}).get("mxp", 0))
		var mb := int(hs.get(b, {}).get("mxp", 0))
		if ma != mb:
			return ma > mb
		return g.ORDER.find(a) < g.ORDER.find(b))
	return list.slice(0, n)


static func portrait(g, cls: String, r: Rect2, dim: bool = false) -> void:
	UI.portrait(g, cls, r, dim)


static func para(g, r: Rect2, fill: Color, line: Color, sl: float = 14.0) -> void:
	var pts := PackedVector2Array([r.position + Vector2(sl, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(sl, 0), Vector2(r.position.x, r.end.y)])
	var top := fill.lightened(0.06)
	var bot := fill.darkened(0.35)
	g.draw_polygon(pts, PackedColorArray([top, top, bot, bot]))
	# trilho dourado em cima + borda da cor do card
	g.draw_polyline(pts + PackedVector2Array([pts[0]]), line.lerp(GOLD, 0.35), 2.0)
	if r.size.y > 50.0:
		g.draw_line(pts[0] + Vector2(6, 5), pts[1] + Vector2(-10, 5), Color(GOLD, 0.25), 1.0)
		UI.gem(g, pts[0], 5.0, GOLD)
		UI.gem(g, pts[1], 5.0, GOLD)
		UI.gem(g, pts[0], 2.5, line)
		UI.gem(g, pts[1], 2.5, line)


# escolha da arena: miniatura do cenário, nome e setas (clique dos lados para trocar)
static func draw_arena_pick(g, mp: Vector2) -> void:
	var r := arena_rect()
	var it: Dictionary = g.arena_current()
	var hov := r.has_point(mp)
	UI.hov(g, r, hov)   # som de hover
	g.draw_rect(r, Color(0.04, 0.04, 0.06))
	var tex: Texture2D = g.arena_thumb(str(it.get("fundo", "")))
	if tex != null:
		var ts := tex.get_size()
		var src_h := ts.x * r.size.y / r.size.x
		var src := Rect2(0, (ts.y - src_h) * 0.5, ts.x, src_h) if it.get("fundo", "") != "" else Rect2(ts.x * 0.25, ts.y * 0.3, ts.x * 0.5, ts.x * 0.5 * r.size.y / r.size.x)
		g.draw_texture_rect_region(tex, r.grow(-2.0), src, Color(0.75, 0.75, 0.75) if hov else Color(0.55, 0.55, 0.55))
	if str(it.get("id", "")) == "aleatoria":
		UI.text(g, "?", Vector2(r.position.x, r.position.y + 36), 30, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	g.draw_rect(Rect2(r.position.x, r.end.y - 20, r.size.x, 20), Color(0, 0, 0, 0.65))
	g.draw_rect(r, GOLD if hov else Color(0.6, 0.45, 0.25), false, 1.5)
	UI.text(g, "ARENA", Vector2(r.position.x, r.position.y - 3), 9, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	UI.text(g, "PEDRALUZ", Vector2(r.position.x + 12, r.end.y - 6), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 28, true)
	var ac := GOLD if hov else Color(0.85, 0.8, 0.7)
	for side in [-1.0, 1.0]:
		var c := Vector2(r.get_center().x + side * (r.size.x * 0.5 - 8.0), r.end.y - 10.0)
		g.draw_colored_polygon(PackedVector2Array([c + Vector2(4 * side, 0), c + Vector2(-3 * side, -5), c + Vector2(-3 * side, 5)]), ac)


static func pill(g, r: Rect2, label: String, on: bool, mp: Vector2, size: int = 13) -> void:
	var hov := r.has_point(mp)
	UI.hov(g, r, hov)   # som de hover
	if on:
		UI.panel_bg(g, r, Color(0.98, 0.76, 0.34), Color(0.74, 0.4, 0.12))
	else:
		g.draw_rect(r, Color(0.13, 0.11, 0.12) if hov else Color(0.06, 0.06, 0.08))
	g.draw_rect(r, Color(1, 0.92, 0.65) if on else (GOLD if hov else Color(0.4, 0.33, 0.25)), false, 1.5)
	UI.text(g, label, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + size * 0.36), size, Color(0.18, 0.07, 0.02) if on else Color(0.9, 0.87, 0.82), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, on)


static func big_button(g, r: Rect2, label: String, mp: Vector2, enabled: bool = true, size: int = 20) -> void:
	UI.ornate_button(g, r, label, size, r.has_point(mp) and enabled, enabled, label == "JOGAR")


# ---------------------------------------------------------------- desenho
static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	var fav := fav_hero(g)
	var city: bool = g.hub_tab == "cidade"
	if city:
		UICITY.draw(g, mp)
	else:
		UIS.bg(g, UI.CLS_COL.get(fav, GOLD))
		# fundo de cor forte próprio: azul royal em diagonal, lasca carmesim e fio dourado
		var royal := cor_lobby("azul_royal", Color(0.02, 0.10, 0.42, 0.34))
		var carm := cor_lobby("carmesim", Color(0.62, 0.05, 0.12, 0.30))
		g.draw_colored_polygon(PackedVector2Array([Vector2(0, 84), Vector2(560, 84), Vector2(300, 600), Vector2(0, 600)]), royal)
		g.draw_colored_polygon(PackedVector2Array([Vector2(960, 84), Vector2(960, 600), Vector2(760, 600), Vector2(880, 84)]), carm)
		g.draw_line(Vector2(560, 84), Vector2(300, 600), Color(GOLD, 0.35), 2.0)
		UIS.logo(g)
	for i in range(tabs().size()):
		var r := tab_rect(i)
		var on: bool = g.hub_tab == tabs()[i]
		var hov := r.has_point(mp)
		# aba é texto no topo, ativa sublinhada na cor, troca de tela sem sair do hub
		UI.text(g, TAB_NAMES[TABS.find(tabs()[i])], Vector2(r.position.x, r.position.y + 24), 13,
			GOLD if on else (Color.WHITE if hov else Color(0.88, 0.86, 0.92, 0.78)),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
		if on:
			var uw := minf(r.size.x - 18.0, 34.0 + TAB_NAMES[TABS.find(tabs()[i])].length() * 6.0)
			g.draw_rect(Rect2(r.get_center().x - uw * 0.5, r.end.y - 4, uw, 4), cor_lobby("sublinhado", GOLD))
		elif hov:
			g.draw_rect(Rect2(r.position.x + 14, r.end.y - 4, r.size.x - 28, 2), Color(1, 1, 1, 0.35))
	account_chip(g, fav, mp)
	if city:
		pass
	elif g.hub_tab == "jogar":
		draw_play(g, fav, mp)
	elif g.hub_tab == "herois":
		UIHE.draw(g, mp)
	elif g.hub_tab == "missoes":
		draw_missions_tab(g, mp)
	elif g.hub_tab == "loja":
		UICOL.draw_loja(g, mp)
	elif g.hub_tab == "colecao":
		UICOL.draw_colecao(g, mp)
	elif g.hub_tab == "config":
		draw_config(g, mp)
	elif g.hub_tab == "perfil":
		draw_profile(g, mp)
	else:
		draw_achievements(g, mp)
	UICOL.draw_painel_ouro(g, mp)
	if g.hub_msg_t > 0.0:
		var a := minf(1.0, g.hub_msg_t * 2.0)
		g.draw_rect(Rect2(280, 560, 400, 30), Color(0, 0, 0, 0.8 * a))
		UI.text(g, g.hub_msg, Vector2(280, 580), 13, Color(1, 0.9, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER, 400.0)
	if g.lvl_up_t > 0.0:
		var k := SPL.back_out((3.0 - g.lvl_up_t) / 0.4)
		var a := minf(1.0, g.lvl_up_t)
		g.draw_rect(Rect2(0, 230, 960, 110), Color(0, 0, 0, 0.6 * a))
		UI.text(g, "NÍVEL %d!" % g.lvl_up, Vector2(0, 300), maxi(1, int(64 * k)), Color(GOLD.r, GOLD.g, GOLD.b, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
		UI.text(g, "Você subiu de nível", Vector2(0, 328), 14, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	elif g.unlock_t > 0.0 and not g.unlocks.is_empty():
		var a := minf(1.0, g.unlock_t * 2.0)
		var h: float = 40.0 + g.unlocks.size() * 26.0
		g.draw_rect(Rect2(0, 250, 960, h), Color(0, 0, 0, 0.7 * a))
		UI.text(g, "CONQUISTA!", Vector2(0, 280), 26, Color(GOLD.r, GOLD.g, GOLD.b, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
		for i in range(g.unlocks.size()):
			UI.text(g, g.unlocks[i], Vector2(0, 306 + i * 24), 15, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
		if g.unlock_t <= 0.05:
			g.unlocks.clear()


static func account_chip(g, fav: String, mp: Vector2) -> void:
	var lv: Array = g.accounts.level_of(int(g.prof.get("xp", 0))) if g.accounts != null else [1, 0, 200]
	var eq: Dictionary = g.prof.get("equip", {})
	UI.avatar_moldura(g, str(eq.get("icone", "")), fav, Rect2(706, 14, 44, 44), str(eq.get("moldura", "")))
	g.draw_rect(Rect2(690, 44, 26, 16), GOLD)
	UI.text(g, str(lv[0]), Vector2(690, 57), 12, INK, HORIZONTAL_ALIGNMENT_CENTER, 26.0)
	# nome e título na mesma linha, alinhados à esquerda. XP limpo embaixo.
	if str(eq.get("adorno", "")) != "":
		UI.adorno_atras(g, str(eq["adorno"]), Rect2(752, 8, 194, 26))
	var nome_x := 758.0
	UI.text(g, g.acc_name, Vector2(nome_x, 30), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 188.0, true)
	if g.acc_title != "":
		var nome_w := ThemeDB.fallback_font.get_string_size(g.acc_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		UI.text(g, "<%s>" % g.acc_title, Vector2(nome_x + nome_w + 8.0, 30), 10, Color(0.95, 0.85, 0.5), HORIZONTAL_ALIGNMENT_LEFT, maxf(10.0, 188.0 - nome_w - 8.0))
	var xb := Rect2(758, 40, 150, 7)
	var frac := clampf(float(lv[1]) / float(maxi(1, int(lv[2]))), 0.0, 1.0)
	g.draw_rect(xb, Color(0.13, 0.14, 0.22, 0.9))
	if frac > 0.01:
		g.draw_rect(Rect2(xb.position, Vector2(xb.size.x * frac, xb.size.y)), GOLD)
	g.draw_rect(xb, Color(GOLD, 0.35), false, 1.0)
	UI.text(g, "%d / %d XP" % [lv[1], lv[2]], Vector2(758, 58), 9, Color(0.75, 0.78, 0.9))
	if g.is_adm:
		UI.text(g, "ADM · F1", Vector2(706, 73), 8, Color(0.85, 0.55, 0.55, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 44.0)
	var gr := gear_rect()
	UI.gear(g, gr, gr.has_point(mp))
	var lr := logout_rect()
	g.draw_rect(lr, Color(0.2, 0.12, 0.1) if lr.has_point(mp) else Color(0.08, 0.07, 0.08))
	g.draw_rect(lr, Color(0.4, 0.33, 0.25), false, 1.0)
	UI.text(g, "Sair da conta", Vector2(lr.position.x, lr.position.y + 14), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, lr.size.x)


# ---- missões do dia (coluna da esquerda do JOGAR)
static func draw_missions(g, r: Rect2) -> void:
	var d: Dictionary = g.prof.get("daily", {})
	var list: Array = d.get("list", [])
	UI.panel_bg(g, r)
	var moldura: Texture2D = g.ui_tex("res://assets/ui/moldura_quests.png")
	if moldura != null:
		g.draw_texture_rect(moldura, r.grow(4.0), false)
	else:
		UI.deco_frame(g, r)
	UI.text_serif(g, "MISSÕES DO DIA", Vector2(r.position.x, r.position.y + 34), 14, GOLD, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 2)
	var now := Time.get_datetime_dict_from_system()
	var left := (23 - int(now["hour"])) * 60 + (59 - int(now["minute"]))
	UI.text(g, "novas em %dh%02d" % [left / 60, left % 60], Vector2(r.position.x, r.position.y + 54), 10, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var y := r.position.y + 66.0
	if list.is_empty():
		# sem missões ainda: mostra o que vem aí (3 vagas) em vez de painel vazio
		for k in range(3):
			var vaga := Rect2(r.position.x + 10, y + k * 40.0, r.size.x - 20, 34)
			g.draw_rect(vaga, Color(0.05, 0.04, 0.05, 0.75))
			g.draw_rect(vaga, Color(0.4, 0.33, 0.24, 0.6), false, 1.0)
			UI.gem(g, Vector2(vaga.position.x + 16, vaga.get_center().y), 6.0, Color(0.35, 0.3, 0.26))
			UI.text(g, "Missão do dia %d" % (k + 1), Vector2(vaga.position.x + 30, vaga.position.y + 15), 11, Color(0.72, 0.7, 0.78))
			UI.text(g, "+XP", Vector2(vaga.end.x - 44, vaga.position.y + 15), 10, Color(0.95, 0.85, 0.55, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 36.0)
			var trava := Rect2(vaga.position.x + 30, vaga.position.y + 21, vaga.size.x - 44, 5)
			g.draw_rect(trava, Color(0.12, 0.1, 0.09))
		UI.text(g, "Entre numa partida para liberar", Vector2(r.position.x, y + 3 * 40.0 + 16.0), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		return
	var done_n := 0
	for m in list:
		var done: bool = m.get("done", false)
		if done:
			done_n += 1
		var row := Rect2(r.position.x + 10, y, r.size.x - 20, 62)
		g.draw_rect(row, Color(0.2, 0.14, 0.05, 0.8) if done else Color(0.05, 0.04, 0.05, 0.75))
		g.draw_rect(row, GOLD if done else Color(0.4, 0.33, 0.24), false, 1.0)
		# selo: gema acesa quando completa
		UI.gem(g, Vector2(row.position.x + 14, row.position.y + 18), 7.0, GOLD if done else Color(0.3, 0.27, 0.24))
		if done:
			UI.gem(g, Vector2(row.position.x + 14, row.position.y + 18), 3.5, Color(1, 0.95, 0.7))
		var hero_name := str(g.BAL.get(str(m.get("heroi", "")), {}).get("heroi", ""))
		var desc := UI.IDIOMA.t(str(m.get("desc", ""))).replace("{heroi}", hero_name)
		g.draw_multiline_string(ThemeDB.fallback_font, Vector2(row.position.x + 28, row.position.y + 16), desc, HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 34, 11, 2, Color(1, 0.95, 0.85) if done else Color.WHITE)
		var meta := int(m.get("meta", 1))
		var prog := mini(meta, int(m.get("prog", 0)))
		var bar := Rect2(row.position.x + 28, row.position.y + 38, row.size.x - 92, 7)
		g.draw_rect(bar, Color(0.12, 0.1, 0.09))
		g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(prog) / float(maxi(1, meta)), bar.size.y)), Color(0.95, 0.62, 0.22) if not done else GOLD)
		UI.text(g, "%d/%d" % [prog, meta], Vector2(bar.position.x, bar.position.y + 19), 9, Color(0.75, 0.78, 0.9))
		if done:
			UI.simbolo(g, "check", Vector2(row.end.x - 52, row.position.y + 46), 13.0)
		UI.text(g, "FEITA" if done else "+%d XP" % int(m.get("xp", 0)), Vector2(row.end.x - 60, row.position.y + 50), 10, GOLD if done else Color(0.95, 0.85, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, 54.0, true)
		y += 70.0
	var bonus := int(g.PRG.missions_data().get("bonus_todas", 100))
	UI.text(g, ("Bônus do dia recebido!" if d.get("bonus", false) else "Complete as 3: +%d XP" % bonus), Vector2(r.position.x, r.end.y - 10), 10,
		GOLD if d.get("bonus", false) else Color(0.8, 0.82, 0.92), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


static func painel_lobby(g, r: Rect2, titulo: String) -> void:
	g.draw_rect(r, Color(0.01, 0.03, 0.12, 0.62))
	g.draw_rect(r, Color(GOLD, 0.45), false, 1.5)
	g.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), cor_lobby("carmesim", Color(0.72, 0.08, 0.16)))
	UI.text(g, titulo, Vector2(r.position.x + 12, r.position.y + 24), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, true)


static func draw_play(g, fav: String, mp: Vector2) -> void:
	# Lobby: recompensa e novidades na esquerda, herói grande no centro,
	# amigos e jogar na direita, jogador embaixo no centro.
	var t: float = g.hub_anim
	var col: Color = UI.CLS_COL.get(fav, GOLD)
	# ---- esquerda: recompensa do dia (missões) e novidades
	var rr := recompensa_rect()
	painel_lobby(g, rr, str(lobby().get("recompensa_titulo", "RECOMPENSA DO DIA")))
	var d: Dictionary = g.prof.get("daily", {})
	var list: Array = d.get("list", [])
	var feitas := 0
	for m in list:
		if m.get("done", false):
			feitas += 1
	var total := list.size() if list.size() > 0 else 3
	UI.text(g, "%d / %d" % [feitas, total], Vector2(rr.position.x + 12, rr.position.y + 46), 15, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 24, true)
	for k in range(total):
		var seg := Rect2(rr.position.x + 12 + k * ((rr.size.x - 24) / total), rr.position.y + 56, (rr.size.x - 24) / total - 4, 12)
		g.draw_rect(seg, GOLD if k < feitas else Color(0.10, 0.12, 0.24))
		g.draw_rect(seg, Color(GOLD, 0.5), false, 1.0)
	var now := Time.get_datetime_dict_from_system()
	var left := (23 - int(now["hour"])) * 60 + (59 - int(now["minute"]))
	UI.text(g, "novas missões em %dh%02d" % [left / 60, left % 60], Vector2(rr.position.x + 12, rr.position.y + 90), 10, Color(0.78, 0.80, 0.92))
	draw_passe_resumo(g, passe_rect())
	var dr := dojo_rect()
	painel_lobby(g, dr, "DOJO")
	UI.text(g, "Arena limpa de treinar", Vector2(dr.position.x + 12, dr.position.y + 42), 11, Color(0.88, 0.89, 0.96))
	big_button(g, Rect2(dr.end.x - 76, dr.position.y + 14, 64, 30), "TREINAR", mp, true, 10)
	# ---- centro: herói selecionado grande sobre o fundo forte
	var pop := SPL.back_out(t / 0.4)
	var bob := sin(Time.get_ticks_msec() / 450.0) * 3.0
	var hx := 465.0
	# sem caixa nem circulos atras: so luz suave do cenario e sombra de chao
	for k in range(5):
		var rr2 := 190.0 - k * 30.0
		g.draw_circle(Vector2(hx, 300), rr2, Color(col.r, col.g, col.b, 0.018))
	g.draw_set_transform(Vector2(hx, 496), 0.0, Vector2(1.0, 0.16))
	g.draw_circle(Vector2.ZERO, 118.0, Color(0, 0, 0, 0.34))
	g.draw_arc(Vector2.ZERO, 132.0, 0.0, TAU, 64, Color(GOLD, 0.55), 2.0)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if pop > 0.01 and g.ORDER.has(fav):
		if not SPL.draw_rework(g, fav, hx, 492.0 + bob, 348.0 * pop):
			g.draw_spr(fav, "idle", hx, 492.0 + bob, 332.0 * pop, false, Color.WHITE)
		var dados: Dictionary = g.BAL.get(fav, {})
		UI.text(g, str(dados.get("heroi", fav)).to_upper(), Vector2(hx - 140, 94), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 280.0, true)
		UI.text(g, str(dados.get("titulo", "")), Vector2(hx - 140, 114), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 280.0)
	# ---- direita: amigos da conta, sem inventar gente online
	var ar := amigos_rect()
	draw_amigos_resumo(g, ar)
	# ---- direita embaixo: jogar contra bots, modo, dificuldade e fila
	var c0 := card_rect(0)
	para(g, c0, Color(0.016, 0.06, 0.20, 0.96), Color(0.91, 0.75, 0.42))
	UI.text(g, "JOGAR", Vector2(c0.position.x + 26, c0.position.y + 34), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	draw_arena_pick(g, mp)
	pill(g, mode_rect(0), "1 x 1", g.mode == "1x1", mp, 12)
	pill(g, mode_rect(1), "3 x 3", g.mode == "3x3", mp, 12)
	pill(g, mode_rect(2), "ASCENSÃO", g.mode == "ffa", mp, 9)
	if g.mode == "ffa":
		pill(g, formato_rect(0), "SOLO", not g.ffa_duplas, mp, 10)
		pill(g, formato_rect(1), "DUPLAS", g.ffa_duplas, mp, 10)
	for i in range(3):
		pill(g, diff_rect(i), g.DIFF_NAMES[i], g.diff == i, mp, 11)
	big_button(g, play_rect(), "JOGAR CONTRA BOTS", mp, true, 17)
	var c1 := card_rect(1)
	para(g, c1, Color(0.016, 0.045, 0.14, 0.94), Color(0.91, 0.75, 0.42, 0.55))
	UI.text(g, "CONTRA JOGADORES", Vector2(700, 408), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	big_button(g, pvp_rect(0), "HOSPEDAR", mp, g.pvp_available, 11)
	big_button(g, pvp_rect(1), "ENTRAR", mp, g.pvp_available, 11)
	# ---- embaixo no centro: cartão do jogador (clique abre o perfil)
	var jr := jogador_rect()
	g.draw_rect(jr, Color(0.02, 0.08, 0.34, 0.72))
	g.draw_rect(jr, GOLD if jr.has_point(mp) else Color(GOLD, 0.55), false, 2.0)
	var eq: Dictionary = g.prof.get("equip", {})
	UI.avatar_moldura(g, str(eq.get("icone", "")), fav, Rect2(jr.position.x + 8, jr.position.y + 7, 36, 36), str(eq.get("moldura", "")))
	var lv: Array = g.accounts.level_of(int(g.prof.get("xp", 0))) if g.accounts != null else [1, 0, 200]
	UI.text(g, "NÍVEL %d" % lv[0], Vector2(jr.position.x + 54, jr.position.y + 20), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, g.acc_name, Vector2(jr.position.x + 54, jr.position.y + 40), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 220.0, true)
	if g.acc_title != "":
		UI.text(g, "<%s>" % g.acc_title, Vector2(jr.end.x - 130, jr.position.y + 24), 10, Color(0.95, 0.85, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, 118.0)
	# ---- canto: lobby e chat da sala quando houver
	if not g.lan_open:
		UI.text(g, "Chat da sala ao hospedar ou entrar", Vector2(24, 578), 10, Color(0.85, 0.86, 0.94, 0.85))


static func draw_passe_resumo(g, r: Rect2) -> void:
	painel_lobby(g, r, str(lobby().get("passe_titulo", "PASSE DA ASCENSÃO")))
	var lv: Array = g.accounts.level_of(int(g.prof.get("xp", 0))) if g.accounts != null else [1, 0, 200]
	UI.text(g, "Nível %d" % int(lv[0]), Vector2(r.position.x + 12, r.position.y + 48), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "%d / %d XP" % [int(lv[1]), int(lv[2])], Vector2(r.end.x - 92, r.position.y + 48), 10, Color(0.88, 0.89, 0.96), HORIZONTAL_ALIGNMENT_RIGHT, 80.0)
	var bar := Rect2(r.position.x + 12, r.position.y + 58, r.size.x - 24, 7)
	g.draw_rect(bar, Color(0.10, 0.12, 0.24, 0.85))
	g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(lv[1]) / float(maxi(1, int(lv[2]))), 0.0, 1.0), bar.size.y)), GOLD)


static func draw_amigos_resumo(g, r: Rect2) -> void:
	painel_lobby(g, r, str(lobby().get("amigos_titulo", "AMIGOS")))
	var total := AMIGOS.friends(g).size()
	var texto := "Nenhum amigo ainda" if total == 0 else ("%d amigo" % total if total == 1 else "%d amigos" % total)
	UI.text(g, texto, Vector2(r.position.x + 12, r.position.y + 44), 11, Color(0.88, 0.89, 0.96))
	UI.text(g, "ver  ›", Vector2(r.end.x - 52, r.position.y + 44), 10, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 40.0)


static func draw_amigos_panel(g, r: Rect2, maximo: int) -> void:
	painel_lobby(g, r, str(lobby().get("amigos_titulo", "AMIGOS")))
	var amigos: Dictionary = AMIGOS.friends(g)
	var nomes: Array = amigos.keys()
	nomes.sort()
	var y := r.position.y + 42.0
	if nomes.is_empty():
		UI.text(g, "Nenhum amigo nesta conta ainda.", Vector2(r.position.x + 12, y + 8), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24, true)
		UI.text(g, "Sem servidor online por enquanto.", Vector2(r.position.x + 12, y + 28), 10, Color(0.82, 0.84, 0.94))
		UI.text(g, "Hospede uma sala para jogar junto.", Vector2(r.position.x + 12, y + 46), 10, Color(0.82, 0.84, 0.94))
		return
	var mostrados := 0
	for nome in nomes:
		if mostrados >= maximo:
			break
		var info: Dictionary = amigos.get(nome, {})
		var eh_bot: bool = bool(info.get("bot", false))
		var st: Array = AMIGOS.status(g, str(nome))
		var online_real: bool = bool(st[0]) and not eh_bot
		var status_texto := "Visitante bot" if eh_bot else str(st[1])
		var row := Rect2(r.position.x + 10, y, r.size.x - 20, 30)
		g.draw_rect(row, Color(0.04, 0.08, 0.20, 0.78))
		g.draw_circle(Vector2(row.position.x + 14, row.get_center().y), 5.0, Color(0.35, 0.90, 0.50) if online_real else Color(0.45, 0.48, 0.58))
		UI.text(g, str(nome), Vector2(row.position.x + 28, row.position.y + 14), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 36, true)
		UI.text(g, status_texto, Vector2(row.position.x + 28, row.position.y + 26), 9, Color(0.82, 0.84, 0.94))
		y += 34.0
		mostrados += 1
	if nomes.size() > mostrados:
		UI.text(g, "e mais %d na sua lista" % (nomes.size() - mostrados), Vector2(r.position.x + 12, r.end.y - 10), 9, Color(0.82, 0.84, 0.94))


static func draw_passe_panel(g, r: Rect2) -> void:
	painel_lobby(g, r, str(lobby().get("passe_titulo", "PASSE DA ASCENSÃO")))
	var lv: Array = g.accounts.level_of(int(g.prof.get("xp", 0))) if g.accounts != null else [1, 0, 200]
	var nivel := int(lv[0])
	var xp := int(lv[1])
	var meta := maxi(1, int(lv[2]))
	UI.text(g, "Nível %d" % nivel, Vector2(r.position.x + 12, r.position.y + 58), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "%d / %d XP para o nível %d" % [xp, meta, nivel + 1], Vector2(r.position.x + 12, r.position.y + 80), 11, Color(0.88, 0.89, 0.96))
	var bar := Rect2(r.position.x + 12, r.position.y + 92, r.size.x - 24, 12)
	g.draw_rect(bar, Color(0.10, 0.12, 0.24))
	g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(xp) / float(meta), 0.0, 1.0), bar.size.y)), GOLD)
	g.draw_rect(bar, Color(GOLD, 0.55), false, 1.0)
	UI.text(g, "Missões do dia alimentam o passe.", Vector2(r.position.x + 12, r.position.y + 128), 10, Color(0.82, 0.84, 0.94))


static func draw_missions_tab(g, mp: Vector2) -> void:
	UI.text(g, "MISSÕES", Vector2(40, 112), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "Missões, passe e amigos da sua conta", Vector2(42, 134), 12, Color(0.8, 0.82, 0.92))
	draw_missions(g, Rect2(40, 150, 460, 330))
	draw_passe_panel(g, Rect2(524, 150, 396, 155))
	draw_amigos_panel(g, Rect2(524, 321, 396, 159), 3)
	big_button(g, Rect2(620, 500, 220, 44), "CONQUISTAS", mp, true, 15)


static func draw_loja(g, mp: Vector2) -> void:
	var r := Rect2(120, 92, 720, 470)
	UI.panel_bg(g, r)
	UI.deco_frame(g, r)
	UICITY.draw_shop(g, mp)


# ---------------------------------------------------------------- aba CONFIG (tudo direto, sem menu intermediário)
const CFG_L := Rect2(20, 92, 446, 500)        # som, idioma e tela (a lista do menu do ESC, embutida)
const CFG_PERFIL := Rect2(480, 92, 460, 238)
const CFG_CONQ := Rect2(480, 342, 460, 216)


static func cfg_origem() -> Vector2:
	return Vector2(CFG_L.position.x + 4.0, CFG_L.position.y - 22.0)


static func cfg_ver_perfil() -> Rect2:
	return Rect2(CFG_PERFIL.end.x - 150, CFG_PERFIL.end.y - 36, 136, 24)


static func cfg_ver_conquistas() -> Rect2:
	return Rect2(CFG_CONQ.end.x - 150, CFG_CONQ.end.y - 36, 136, 24)


static func cfg_sair() -> Rect2:
	return Rect2(CFG_CONQ.end.x - 110, 568, 110, 20)


static func draw_config(g, mp: Vector2) -> void:
	# ---- esquerda: som, idioma e tela
	UI.panel_bg(g, CFG_L)
	UI.deco_frame(g, CFG_L)
	UI.text(g, "SOM, IDIOMA E TELA", Vector2(36, 118), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UIPA.draw_embutido(g, cfg_origem(), mp)
	UI.text(g, "Rodinha do mouse também muda o zoom na partida", Vector2(CFG_L.position.x, CFG_L.end.y - 12), 9, Color(0.65, 0.68, 0.8), HORIZONTAL_ALIGNMENT_CENTER, CFG_L.size.x)
	# ---- direita, em cima: perfil
	var p: Dictionary = g.prof
	UI.panel_bg(g, CFG_PERFIL)
	UI.deco_frame(g, CFG_PERFIL)
	var x0 := CFG_PERFIL.position.x + 16.0
	var y0 := CFG_PERFIL.position.y
	UI.text(g, "PERFIL", Vector2(x0, y0 + 26), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var eq_cfg: Dictionary = p.get("equip", {})
	UI.avatar_moldura(g, str(eq_cfg.get("icone", "")), fav_hero(g), Rect2(x0, y0 + 40, 60, 60), str(eq_cfg.get("moldura", "")))
	var lv: Array = g.accounts.level_of(int(p.get("xp", 0))) if g.accounts != null else [1, 0, 1]
	if str(eq_cfg.get("adorno", "")) != "":
		UI.adorno_atras(g, str(eq_cfg["adorno"]), Rect2(x0 + 68, y0 + 38, 196, 34))
		UI.text(g, g.acc_name, Vector2(x0 + 92, y0 + 61), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 148.0, true)
	else:
		UI.text(g, g.acc_name, Vector2(x0 + 72, y0 + 60), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 250.0, true)
	UI.text(g, ("<%s>" % g.acc_title) if g.acc_title != "" else "Sem título", Vector2(x0 + 72, y0 + 78), 11, Color(0.95, 0.85, 0.5))
	UI.text(g, "NÍVEL %d" % lv[0], Vector2(x0 + 72, y0 + 96), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var xb := Rect2(x0 + 140, y0 + 88, 280, 8)
	g.draw_rect(xb, Color(0.13, 0.1, 0.09))
	g.draw_rect(Rect2(xb.position, Vector2(xb.size.x * float(lv[1]) / maxf(1.0, float(lv[2])), xb.size.y)), Color(0.95, 0.62, 0.22))
	UI.text(g, "%d / %d XP" % [lv[1], lv[2]], Vector2(xb.position.x, xb.end.y + 12), 9, Color(0.75, 0.78, 0.9))
	var games := float(p.get("games", 0))
	var k := float(p.get("kills", 0))
	var d := float(p.get("deaths", 0))
	var a := float(p.get("assists", 0))
	var stats := [
		["PARTIDAS", str(int(games))],
		["VITÓRIAS", "%d (%s)" % [int(p.get("wins", 0)), pct(p.get("wins", 0), games)]],
		["KDA", "%.2f" % ((k + a) / maxf(1.0, d))],
		["MELHOR SEQUÊNCIA", str(int(p.get("best_streak", 0)))]]
	for i in range(stats.size()):
		var sx := x0 + i * 107.0
		var sy := y0 + 118.0
		g.draw_rect(Rect2(sx, sy, 101, 40), Color(0.11, 0.09, 0.09))
		g.draw_rect(Rect2(sx, sy, 2, 40), Color(GOLD, 0.7))
		UI.text(g, stats[i][0], Vector2(sx + 7, sy + 13), 8, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 92.0)
		UI.text(g, stats[i][1], Vector2(sx + 7, sy + 33), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 92.0, true)
	# resgatar código: mesmo campo e mesma regra da Coleção (interface/ui_colecao.gd)
	UICOL.draw_resgate(g, mp, "config")
	pill(g, cfg_ver_perfil(), "PERFIL COMPLETO", false, mp, 10)
	# ---- direita, embaixo: conquistas
	UI.panel_bg(g, CFG_CONQ)
	UI.deco_frame(g, CFG_CONQ)
	var cx := CFG_CONQ.position.x + 16.0
	var cy := CFG_CONQ.position.y
	var ach: Array = PRG.achievements()
	var feitas := 0
	var perto: Array = []
	for c in ach:
		if is_done(g, c):
			feitas += 1
		else:
			var meta := maxf(1.0, float(c.get("meta", 1)))
			perto.append([PRG.stat(p, str(c.get("stat", ""))) / meta, c])
	perto.sort_custom(func(u, v): return float(u[0]) > float(v[0]))
	UI.text(g, "CONQUISTAS", Vector2(cx, cy + 26), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "%d de %d" % [feitas, ach.size()], Vector2(cx, cy + 26), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, CFG_CONQ.size.x - 32.0, true)
	var bar := Rect2(cx, cy + 36, CFG_CONQ.size.x - 32.0, 6)
	g.draw_rect(bar, Color(0.13, 0.1, 0.09))
	g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(feitas) / maxf(1.0, float(ach.size())), bar.size.y)), GOLD)
	UI.text(g, "MAIS PERTO DE COMPLETAR", Vector2(cx, cy + 62), 9, Color(0.7, 0.72, 0.85))
	for i in range(mini(3, perto.size())):
		var c: Dictionary = perto[i][1]
		var fr := clampf(float(perto[i][0]), 0.0, 1.0)
		var ry := cy + 70.0 + i * 34.0
		g.draw_rect(Rect2(cx, ry, CFG_CONQ.size.x - 32.0, 30), Color(0.08, 0.07, 0.08))
		UI.text(g, "<%s>" % c.get("titulo", ""), Vector2(cx + 8, ry + 13), 11, Color(0.85, 0.86, 0.92), HORIZONTAL_ALIGNMENT_LEFT, 260.0, true)
		UI.text(g, str(c.get("desc", "")), Vector2(cx + 8, ry + 25), 8, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 270.0)
		var pb := Rect2(cx + 290, ry + 12, 120, 5)
		g.draw_rect(pb, Color(0.16, 0.13, 0.12))
		g.draw_rect(Rect2(pb.position, Vector2(pb.size.x * fr, pb.size.y)), GOLD)
		UI.text(g, "%d%%" % roundi(fr * 100.0), Vector2(pb.position.x, pb.end.y + 11), 8, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, pb.size.x)
	pill(g, cfg_ver_conquistas(), "VER TODAS", false, mp, 10)
	# ---- sair da conta: discreto, texto pequeno no canto
	var sr := cfg_sair()
	var hov := sr.has_point(mp)
	UI.text(g, "Sair da conta", Vector2(sr.position.x, sr.position.y + 14), 11, Color(1.0, 0.6, 0.55) if hov else Color(0.6, 0.6, 0.68), HORIZONTAL_ALIGNMENT_RIGHT, sr.size.x)
	if hov:
		g.draw_line(Vector2(sr.end.x - 72, sr.end.y - 2), Vector2(sr.end.x, sr.end.y - 2), Color(1.0, 0.6, 0.55), 1.0)


static func draw_profile(g, mp: Vector2) -> void:
	var p: Dictionary = g.prof
	var games := float(p.get("games", 0))
	# ---- painel esquerdo: resumo
	var L := Rect2(20, 92, 392, 486)
	UI.panel_bg(g, L)
	UI.deco_frame(g, L)
	var fav := fav_hero(g)
	var eq_perfil: Dictionary = g.prof.get("equip", {})
	UI.avatar_moldura(g, str(eq_perfil.get("icone", "")), fav, Rect2(36, 108, 64, 64), str(eq_perfil.get("moldura", "")))
	var lv: Array = g.accounts.level_of(int(p.get("xp", 0)))
	if str(eq_perfil.get("adorno", "")) != "":
		UI.adorno_atras(g, str(eq_perfil["adorno"]), Rect2(108, 110, 210, 36))
		UI.text(g, g.acc_name, Vector2(134, 134), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 158.0, true)
	else:
		UI.text(g, g.acc_name, Vector2(112, 132), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 280.0, true)
	var num_pioneiro := UICOL.numero_pioneiro(g)
	var linha_titulo := ("<%s>" % g.acc_title) if g.acc_title != "" else "Sem título"
	if num_pioneiro > 0:
		linha_titulo += "  ·  Pioneiro nº %d" % num_pioneiro
	UI.text(g, linha_titulo, Vector2(112, 150), 11, Color(0.95, 0.85, 0.5))
	UI.text(g, "NÍVEL %d" % lv[0], Vector2(112, 168), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var xb := Rect2(180, 160, 214, 8)
	g.draw_rect(xb, Color(0.13, 0.1, 0.09))
	g.draw_rect(Rect2(xb.position, Vector2(xb.size.x * float(lv[1]) / float(lv[2]), xb.size.y)), Color(0.95, 0.62, 0.22))
	UI.text(g, "%d / %d XP" % [lv[1], lv[2]], Vector2(180, 180), 9, Color(0.75, 0.78, 0.9))
	var k := float(p.get("kills", 0))
	var d := float(p.get("deaths", 0))
	var a := float(p.get("assists", 0))
	var stats := [
		["PARTIDAS", str(int(games))],
		["VITÓRIAS", "%d (%s)" % [int(p.get("wins", 0)), pct(p.get("wins", 0), games)]],
		["K / D / A MÉDIO", "%.1f / %.1f / %.1f" % [k / maxf(1.0, games), d / maxf(1.0, games), a / maxf(1.0, games)]],
		["KDA", "%.2f" % ((k + a) / maxf(1.0, d))],
		["DANO MÉDIO", str(int(float(p.get("dmg", 0.0)) / maxf(1.0, games)))],
		["MAIOR COMBO", "x%d" % int(p.get("best_combo", 0))],
		["SEQUÊNCIA ATUAL", str(int(p.get("streak", 0)))],
		["MELHOR SEQUÊNCIA", str(int(p.get("best_streak", 0)))],
	]
	for i in range(stats.size()):
		var x := 36.0 + (i % 2) * 186.0
		var y := 196.0 + int(i / 2) * 44.0
		g.draw_rect(Rect2(x, y, 176, 38), Color(0.11, 0.09, 0.09))
		g.draw_rect(Rect2(x, y, 2, 38), Color(GOLD, 0.7))
		UI.text(g, stats[i][0], Vector2(x + 8, y + 13), 9, Color(0.7, 0.72, 0.85))
		UI.text(g, stats[i][1], Vector2(x + 8, y + 32), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 165.0, true)
	UI.text(g, "HERÓIS MAIS JOGADOS", Vector2(36, 390), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "partidas  vitória   KDA    maestria", Vector2(196, 390), 9, Color(0.7, 0.72, 0.85))
	var heroes: Dictionary = p.get("heroes", {})
	var y := 398.0
	for c in top_heroes(g, 5):
		var hd: Dictionary = heroes.get(c, {"g": 0, "w": 0, "k": 0, "d": 0, "a": 0})
		portrait(g, c, Rect2(38, y, 28, 28), int(hd["g"]) == 0)
		UI.text(g, g.CLS[c]["name"], Vector2(74, y + 20), 11, Color.WHITE if int(hd["g"]) > 0 else Color(0.55, 0.57, 0.65), HORIZONTAL_ALIGNMENT_LEFT, 120.0)
		UI.text(g, str(int(hd["g"])), Vector2(190, y + 20), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 36.0)
		UI.text(g, pct(hd["w"], hd["g"]), Vector2(232, y + 20), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 44.0)
		UI.text(g, "%.1f" % ((float(hd["k"]) + float(hd["a"])) / maxf(1.0, float(hd["d"]))) if int(hd["g"]) > 0 else "-", Vector2(278, y + 20), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
		var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
		UI.text(g, "%d %s" % [ml[0], ml[1]], Vector2(322, y + 20), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 80.0)
		y += 34.0
	# ---- painel direito: histórico
	var R := Rect2(426, 92, 514, 486)
	UI.panel_bg(g, R)
	UI.deco_frame(g, R)
	UI.text(g, "HISTÓRICO DE PARTIDAS", Vector2(442, 118), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "últimas %d  ·  role o mouse" % g.hist.size(), Vector2(700, 118), 10, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 226.0)
	if g.hist.is_empty():
		UI.text(g, "Nenhuma partida ainda.", Vector2(426, 300), 14, Color(0.75, 0.77, 0.87), HORIZONTAL_ALIGNMENT_CENTER, 514.0)
		return
	var ry := 130.0
	for i in range(g.hist_scroll, mini(g.hist.size(), g.hist_scroll + 6)):
		var h: Dictionary = g.hist[i]
		var win: bool = h.get("win", false)
		var left: bool = h.get("left", false)
		var rc := Color(0.6, 0.6, 0.65) if left else (WIN if win else LOSS)
		var row := Rect2(438, ry, 490, 68)
		g.draw_rect(row, Color(rc.r * 0.14, rc.g * 0.14, rc.b * 0.14, 0.95))
		g.draw_rect(Rect2(row.position, Vector2(5, row.size.y)), rc)
		portrait(g, h.get("hero", ""), Rect2(452, ry + 10, 48, 48))
		UI.text(g, "ABANDONO" if left else ("VITÓRIA" if win else "DERROTA"), Vector2(512, ry + 26), 16, rc, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		var diff_name: String = g.DIFF_NAMES[clampi(int(h.get("diff", 1)), 0, 2)]
		UI.text(g, "%s  ·  contra %s%s" % [h.get("mode", ""), h.get("vs", ""), (" (" + diff_name + ")") if h.get("vs", "") == "bots" else ""], Vector2(512, ry + 44), 10, Color(0.8, 0.82, 0.92))
		UI.text(g, str(h.get("date", "")).replace("T", " "), Vector2(512, ry + 59), 9, Color(0.6, 0.62, 0.72))
		UI.text(g, str(h.get("score", "")), Vector2(660, ry + 30), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 70.0, true)
		var dur := int(h.get("dur", 0))
		UI.text(g, "%d:%02d" % [dur / 60, dur % 60], Vector2(660, ry + 48), 10, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 70.0)
		UI.text(g, "%d / %d / %d" % [int(h.get("k", 0)), int(h.get("d", 0)), int(h.get("a", 0))], Vector2(736, ry + 30), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 90.0, true)
		UI.text(g, "%d dano" % int(h.get("dmg", 0)), Vector2(736, ry + 48), 10, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 90.0)
		UI.text(g, "+%d XP" % int(h.get("xp", 0)), Vector2(830, ry + 30), 13, Color(0.55, 0.7, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 90.0, true)
		if int(h.get("ouro", 0)) > 0:
			UI.text(g, "+%d ouro" % int(h.get("ouro", 0)), Vector2(830, ry + 58), 10, Color(1, 0.85, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 90.0, true)
		# companheiros e inimigos (quadradinhos na cor do herói)
		var allies: Array = h.get("allies", [])
		var foes: Array = h.get("foes", [])
		for j in range(allies.size()):
			g.draw_rect(Rect2(840 + j * 12, ry + 42, 10, 10), UI.CLS_COL.get(allies[j], Color.GRAY))
		UI.text(g, "x", Vector2(840 + allies.size() * 12, ry + 51), 9, Color(0.7, 0.72, 0.85))
		for j in range(foes.size()):
			g.draw_rect(Rect2(850 + allies.size() * 12 + j * 12, ry + 42, 10, 10), UI.CLS_COL.get(foes[j], Color.GRAY))
		ry += 74.0


# ---------------------------------------------------------------- aba CONQUISTAS: títulos e maestria
static func hero_names(g) -> Dictionary:
	var out := {}
	for c in g.ORDER:
		out[c] = str(g.BAL.get(c, {}).get("heroi", c))
	return out


const FILTERS := [["todas", "TODAS"], ["obtidas", "OBTIDAS"], ["faltam", "NÃO OBTIDAS"], ["favoritas", "FAVORITAS"]]
const ACH_ROWS := 7

static func hero_rect(i: int) -> Rect2:
	# i = 0: todos; 1..: heróis
	if i == 0:
		return Rect2(702, 156, 44, 24)
	return Rect2(750.0 + (i - 1) * 30.0, 156, 26, 24)


# sem acento e minúsculo, para a pesquisa achar "camp" em "Campeão"
static func norm(s: String) -> String:
	var from := "áàâãäéèêëíìîïóòôõöúùûüç"
	var to := "aaaaaeeeeiiiiooooouuuuc"
	var out := ""
	for ch in s.to_lower():
		var k := from.find(ch)
		out += to[k] if k >= 0 else ch
	return out


# a conquista é de um herói? (stat heroi:<herói>:... ou o nome do herói no texto)
static func ach_hero_of(g, a: Dictionary) -> String:
	var st := str(a.get("stat", ""))
	if st.begins_with("heroi:"):
		return st.split(":")[1]
	return ""

static func filter_rect(i: int) -> Rect2:
	return Rect2(480.0 + i * 112.0, 128.0, 106.0, 22.0)

static func ach_box(k: int) -> Rect2:
	return Rect2(480.0 + (k % 2) * 228.0, 186.0 + int(k / 2) * 49.0, 220.0, 44.0)

static func star_rect(k: int) -> Rect2:
	var b := ach_box(k)
	return Rect2(b.end.x - 22.0, b.position.y + 3.0, 18.0, 18.0)


static func is_done(g, a: Dictionary) -> bool:
	return PRG.has_ach(g.prof, a)


# conquistas que aparecem com o filtro atual (favoritas primeiro)
static func ach_list(g) -> Array:
	var favs: Array = g.favs
	var out: Array = []
	var q: String = norm(g.le_search.text.strip_edges()) if g.le_search != null else ""
	for a in PRG.achievements():
		var id := str(a.get("id", ""))
		if g.ach_hero != "" and ach_hero_of(g, a) != g.ach_hero:
			continue
		if q != "" and not norm(str(a.get("titulo", "")) + " " + str(a.get("desc", ""))).contains(q):
			continue
		var done := is_done(g, a)
		match g.ach_filter:
			"obtidas":
				if not done:
					continue
			"faltam":
				if done:
					continue
			"favoritas":
				if not favs.has(id):
					continue
		out.append(a)
	out.sort_custom(func(x, y): return favs.has(str(x.get("id", ""))) and not favs.has(str(y.get("id", ""))))
	return out


# títulos para usar: favoritos primeiro
static func title_list(g) -> Array:
	var all: Array = PRG.titles(g.prof, g.acc_name, hero_names(g))
	var fav_titles: Array = []
	for a in PRG.achievements():
		if g.favs.has(str(a.get("id", ""))):
			fav_titles.append(str(a.get("titulo", "")))
	var first: Array = all.filter(func(t): return fav_titles.has(t))
	var rest: Array = all.filter(func(t): return not fav_titles.has(t))
	return [""] + first + rest


# ADM: botão direito numa conquista libera / tira (sem mexer nas estatísticas)
static func adm_toggle_ach(g, mp: Vector2) -> bool:
	if not g.is_adm or g.hub_tab != "conquistas":
		return false
	var shown := ach_list(g)
	for k in range(ACH_ROWS * 2):
		var i: int = g.ach_scroll * 2 + k
		if i >= shown.size():
			break
		if ach_box(k).has_point(mp):
			var id := str(shown[i].get("id", ""))
			var lib: Array = g.accounts.get_unlocked(g.acc_name)
			if lib.has(id):
				lib.erase(id)
			else:
				lib.append(id)
			g.accounts.set_unlocked(g.acc_name, lib)
			g.refresh_profile()
			toast(g, ("Liberada: " if lib.has(id) else "Removida: ") + str(shown[i].get("titulo", "")))
			return true
	return false


static func click_titles(g, mp: Vector2) -> void:
	for i in range(g.ORDER.size() + 1):
		if hero_rect(i).has_point(mp):
			var h: String = "" if i == 0 else g.ORDER[i - 1]
			g.ach_hero = "" if g.ach_hero == h else h
			g.ach_scroll = 0
			g.sfx.play("click")
			return
	for i in range(FILTERS.size()):
		if filter_rect(i).has_point(mp):
			g.ach_filter = FILTERS[i][0]
			g.ach_scroll = 0
			g.sfx.play("click")
			return
	var shown := ach_list(g)
	for k in range(ACH_ROWS * 2):
		var i: int = g.ach_scroll * 2 + k
		if i >= shown.size():
			break
		if star_rect(k).grow(3.0).has_point(mp) or (ach_box(k).has_point(mp) and Input.is_key_pressed(KEY_CTRL)):
			var id := str(shown[i].get("id", ""))
			var favs: Array = g.favs.duplicate()
			if favs.has(id):
				favs.erase(id)
			else:
				favs.append(id)
			g.favs = favs
			g.accounts.set_favs(g.acc_name, favs)
			g.sfx.play("select" if favs.has(id) else "click")
			return
	var list: Array = title_list(g)
	for i in range(g.title_scroll * 2, mini(list.size(), g.title_scroll * 2 + TITLE_ROWS * 2)):
		if title_rect(i - g.title_scroll * 2).has_point(mp):
			g.acc_title = list[i]
			g.accounts.set_title(g.acc_name, list[i])
			g.sfx.play("lockin")
			toast(g, "Título: " + (list[i] if list[i] != "" else "nenhum"))
			return


static func star(g, c: Vector2, r: float, col: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	for k in range(10):
		var a := -PI * 0.5 + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	if filled:
		g.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	g.draw_polyline(pts, col, 1.5)


static func draw_achievements(g, mp: Vector2) -> void:
	var p: Dictionary = g.prof
	# ---- esquerda: títulos para usar + maestria dos heróis
	var L := Rect2(20, 92, 432, 486)
	UI.panel_bg(g, L)
	UI.deco_frame(g, L)
	UI.text(g, "SEUS TÍTULOS", Vector2(36, 118), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "clique para usar  ·  aparece em cima do seu personagem  ·  favoritos primeiro", Vector2(36, 136), 9, Color(0.7, 0.72, 0.85))
	var list: Array = title_list(g)
	g.title_scroll = clampi(g.title_scroll, 0, maxi(0, int((list.size() + 1) / 2) - TITLE_ROWS))
	for i in range(g.title_scroll * 2, mini(list.size(), g.title_scroll * 2 + TITLE_ROWS * 2)):
		var r := title_rect(i - g.title_scroll * 2)
		var on: bool = g.acc_title == list[i]
		pill(g, r, ("<%s>" % list[i]) if list[i] != "" else "Sem título", on, mp, 11)
	if list.size() > TITLE_ROWS * 2:
		UI.text(g, "role o mouse para ver mais", Vector2(36, 362), 9, Color(0.6, 0.62, 0.72))
	UI.text(g, "MAESTRIA", Vector2(36, 388), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var y := 398.0
	for c in top_heroes(g, 5):
		var hd: Dictionary = p.get("heroes", {}).get(c, {})
		var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
		portrait(g, c, Rect2(38, y, 30, 30), int(hd.get("g", 0)) == 0)
		UI.text(g, str(g.BAL.get(c, {}).get("heroi", c)), Vector2(80, y + 12), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 110.0, true)
		UI.text(g, "Nível %d · %s" % [ml[0], ml[1]], Vector2(80, y + 27), 10, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 130.0)
		var bar := Rect2(220, y + 9, 210, 8)
		g.draw_rect(bar, Color(0.13, 0.1, 0.09))
		var frac := 1.0 if int(ml[3]) == 0 else float(ml[2]) / float(ml[3])
		g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), UI.CLS_COL.get(c, GOLD))
		UI.text(g, "MÁXIMO" if int(ml[3]) == 0 else "%d / %d" % [ml[2], ml[3]], Vector2(220, y + 28), 9, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 210.0)
		y += 34.0
	# ---- direita: lista de conquistas com progresso
	var R := Rect2(466, 92, 474, 486)
	UI.panel_bg(g, R)
	UI.deco_frame(g, R)
	var ach: Array = PRG.achievements()
	var done := 0
	for a in ach:
		if is_done(g, a):
			done += 1
	UI.text(g, "CONQUISTAS", Vector2(482, 118), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "%d de %d" % [done, ach.size()], Vector2(700, 118), 11, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_RIGHT, 226.0)
	for i in range(FILTERS.size()):
		pill(g, filter_rect(i), FILTERS[i][1], g.ach_filter == FILTERS[i][0], mp, 10)
	# pesquisa (caixa de texto nativa por cima) e filtro por herói
	g.draw_rect(Rect2(480, 156, 214, 24), Color(0.06, 0.05, 0.06))
	pill(g, hero_rect(0), "TODOS", g.ach_hero == "", mp, 9)
	for i in range(g.ORDER.size()):
		var hr := hero_rect(i + 1)
		var on: bool = g.ach_hero == g.ORDER[i]
		portrait(g, g.ORDER[i], hr, not on and g.ach_hero != "")
		if on:
			g.draw_rect(hr.grow(1.5), GOLD, false, 2.0)
	var shown := ach_list(g)
	g.ach_scroll = clampi(g.ach_scroll, 0, maxi(0, int((shown.size() + 1) / 2) - ACH_ROWS))
	if shown.is_empty():
		var empty_msg: String = {"favoritas": "Nenhuma favorita ainda. Clique na estrela de uma conquista para favoritar.", "obtidas": "Nenhuma conquista obtida ainda.", "faltam": "Você já tem todas!"}.get(g.ach_filter, "")
		if (g.le_search != null and g.le_search.text.strip_edges() != "") or g.ach_hero != "":
			empty_msg = "Nenhuma conquista encontrada."
		UI.text(g, empty_msg, Vector2(480, 236), 11, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 446.0)
	if shown.size() > ACH_ROWS * 2:
		UI.text(g, "role o mouse aqui para ver todas (%d/%d)  ·  estrela favorita" % [mini(shown.size(), (g.ach_scroll + ACH_ROWS) * 2), shown.size()], Vector2(482, 572), 9, Color(0.6, 0.62, 0.75))
	for k in range(ACH_ROWS * 2):
		var i: int = g.ach_scroll * 2 + k
		if i >= shown.size():
			break
		var a: Dictionary = shown[i]
		var box := ach_box(k)
		var x := box.position.x
		var yy := box.position.y
		var v := PRG.stat(p, str(a.get("stat", "")))
		var meta := float(a.get("meta", 1))
		var ok := PRG.has_ach(p, a)
		var manual: bool = ok and v < meta
		g.draw_rect(box, Color(0.16, 0.13, 0.06, 0.95) if ok else Color(0.08, 0.07, 0.08))
		g.draw_rect(box, GOLD if ok else Color(0.33, 0.27, 0.22), false, 1.0)
		UI.text(g, "<%s>" % a.get("titulo", ""), Vector2(x + 8, yy + 15), 11, GOLD if ok else Color(0.75, 0.77, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 184.0, ok)
		UI.text(g, str(a.get("desc", "")), Vector2(x + 8, yy + 28), 9, Color(0.82, 0.84, 0.92), HORIZONTAL_ALIGNMENT_LEFT, 204.0)
		var bar := Rect2(x + 8, yy + 34, 150, 5)
		g.draw_rect(bar, Color(0.14, 0.15, 0.22))
		g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(v / meta, 0.0, 1.0), bar.size.y)), GOLD if ok else Color(0.95, 0.62, 0.22))
		UI.text(g, "ADM" if manual else "%d/%d" % [int(minf(v, meta)), int(meta)], Vector2(x + 162, yy + 40), 9, Color(1, 0.5, 0.45) if manual else Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_LEFT, 54.0)
		var sr := star_rect(k)
		var fav: bool = g.favs.has(str(a.get("id", "")))
		var sh := sr.grow(3.0).has_point(mp)
		star(g, sr.get_center(), 8.0 if not sh else 9.5, Color(1, 0.8, 0.25) if fav else (Color(1, 1, 1, 0.75) if sh else Color(1, 1, 1, 0.28)), fav)
