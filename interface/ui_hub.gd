extends RefCounted
# HUB: a porta de entrada das abas. Aqui só se decide qual aba desenha e recebe clique, tecla e
# rolagem. Cada aba tem o seu arquivo em interface/hub/:
#   estilo.gd (cor, letra e grade) · componentes.gd (peças) · dados.gd (o que vem do jogo)
#   cabecalho.gd · aba_*.gd · painel_correio.gd, painel_amigos.gd, painel_ouro.gd · avisos.gd
# Textos: data/hub_textos.json. Guia: docs/ABAS.md.

const UIS := preload("res://interface/ui_select.gd")
const UICITY := preload("res://interface/ui_city.gd")
const ASC_BOTS := preload("res://nucleo/ascensao_bots.gd")
const NAV := preload("res://nucleo/navegacao_hub.gd")   # destinos, engrenagem, Enter e sair da conta
const NUCLEO_CORREIO := preload("res://nucleo/correio.gd")
const NUCLEO_GOLD := preload("res://nucleo/loja_gold.gd")
const NUCLEO_GUILD := preload("res://nucleo/guild.gd")
const NUCLEO_CODIGOS := preload("res://nucleo/codigos.gd")
const E := preload("res://interface/hub/estilo.gd")
const C := preload("res://interface/hub/componentes.gd")
const TX := preload("res://interface/hub/textos.gd")
const D := preload("res://interface/hub/dados.gd")
const MINI := preload("res://interface/hub/miniaturas.gd")
const CAMPOS := preload("res://interface/hub/campos.gd")
const CABECALHO := preload("res://interface/hub/cabecalho.gd")
const AVISOS := preload("res://interface/hub/avisos.gd")
const JOGAR := preload("res://interface/hub/aba_jogar.gd")
const PERSONAGENS := preload("res://interface/hub/aba_personagens.gd")
const MISSOES := preload("res://interface/hub/aba_missoes.gd")
const COLECAO := preload("res://interface/hub/aba_colecao.gd")
const DETALHE := preload("res://interface/hub/colecao_detalhe.gd")
const LOJA := preload("res://interface/hub/aba_loja.gd")
const PAGAR := preload("res://interface/hub/painel_pagamento.gd")
const COMPRA_GOLD := preload("res://interface/hub/painel_compra_gold.gd")
const PERFIL := preload("res://interface/hub/aba_perfil.gd")
const CONQUISTAS := preload("res://interface/hub/aba_conquistas.gd")
const CONFIG := preload("res://interface/hub/aba_config.gd")
const CODIGO := preload("res://interface/hub/painel_codigo.gd")
const ABA_CODIGO := preload("res://interface/hub/aba_codigo.gd")
const CORREIO := preload("res://interface/hub/painel_correio.gd")
const AMIGOS := preload("res://interface/hub/painel_amigos.gd")
const GUILD := preload("res://interface/hub/painel_guild.gd")
const OURO := preload("res://interface/hub/painel_ouro.gd")

const ABAS := {"jogar": JOGAR, "herois": PERSONAGENS, "missoes": MISSOES, "colecao": COLECAO, "loja": LOJA,
	"perfil": PERFIL, "conquistas": CONQUISTAS, "codigo": ABA_CODIGO, "config": CONFIG}
# tecla -> aba do topo
const TECLAS := {KEY_1: "jogar", KEY_2: "herois", KEY_3: "missoes", KEY_4: "colecao", KEY_5: "loja"}


# ---------------------------------------------------------------- ações usadas pelas abas e pelo main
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


# revanche: mesmo herói, modo e dificuldade, direto para a luta (sem passar pela seleção)
static func rematch(g) -> void:
	if g.hist.is_empty():
		return
	var h: Dictionary = g.hist[0]
	var md: String = h.get("mode", g.mode)
	if not md in ["ffa", "runas"] or h.get("vs", "bots") != "bots":
		go_select(g, "ffa")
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


static func toast(g, s: String, bom := false) -> void:
	g.hub_msg = s
	g.hub_msg_t = 3.0
	g.sfx.play("lockin" if bom else "block", -5.0)


# troca de aba. Os dados da conta são relidos aqui; imagens já carregadas continuam na memória.
static func set_tab(g, tab: String) -> void:
	g.navegacao_hub.sincronizar(g.hub_tab, g.logout_confirm)
	if not g.navegacao_hub.selecionar_destino(tab):
		return
	if tab != g.hub_tab:
		CAMPOS.soltar(g)
		DETALHE.fechar()
		LOJA.GOLD.fechar_previa()
		D.atualizar(g)
	if tab == "herois" and g.hub_tab != "herois":
		PERSONAGENS.open(g)
	g.hub_tab = tab
	g.hub_anim = 0.0


# chamado ao entrar no hub (main.gd -> go_hub)
static func ao_entrar(g) -> void:
	CORREIO.aberto = false
	AMIGOS.aberto = false
	GUILD.aberto = false
	COMPRA_GOLD.fechar()
	PAGAR.fechar()
	DETALHE.fechar()
	PERFIL.ao_topo()
	CODIGO.retorno = {}
	recarregar_conta(g)


# cartas e prêmios da conta online: ao entrar no hub e quando a conta online reabre
static func recarregar_conta(g) -> void:
	NUCLEO_CORREIO.carregar(g)
	NUCLEO_GUILD.carregar(g)        # tag antes do nome e convites recebidos
	await NUCLEO_CODIGOS.repor(g)   # prêmio de código confirmado que não chegou neste PC
	await NUCLEO_GOLD.carregar(g)   # saldo de Gold e conjuntos comprados; depois do de cima, para não salvarem juntos


# janela aberta por cima da aba (a de cima primeiro), ou null
static func janela(g) -> Variant:
	if OURO.pronto(g):
		return OURO
	if CORREIO.aberto:
		return CORREIO
	if COMPRA_GOLD.aberto():
		return COMPRA_GOLD
	if PAGAR.aberto():
		return PAGAR
	if GUILD.aberto:
		return GUILD
	return AMIGOS if AMIGOS.aberto else null


# ---------------------------------------------------------------- desenho
static func draw(g) -> void:
	var mp: Vector2 = g.get_global_mouse_position()
	E.medir(g)
	MINI.passo()
	if g.hub_tab == "cidade":
		UICITY.draw(g, mp)
	else:
		_fundo(g)
	# com uma janela por cima, a aba de trás não acende com o mouse
	var j: Variant = janela(g)
	var atras := Vector2.INF if j != null or g.logout_confirm or g.lan_open or g.hadm_open or g.pause_open else mp
	CABECALHO.draw(g, atras)
	if ABAS.has(g.hub_tab):
		ABAS[g.hub_tab].draw(g, atras)
	if j != null:
		CAMPOS.cobrir()
		j.draw(g, mp)
	AVISOS.draw(g)


# fundo único de todas as abas: a arena esmaecida em azul, com luz no alto do centro
static func _fundo(g) -> void:
	var tela := Rect2(-g.scr_off, g.scr_size)
	g.draw_bg(0.62)
	g.draw_polygon(PackedVector2Array([tela.position, Vector2(tela.end.x, tela.position.y), tela.end, Vector2(tela.position.x, tela.end.y)]),
		PackedColorArray([Color(0.02, 0.07, 0.22, 0.72), Color(0.02, 0.07, 0.22, 0.72), Color(0.01, 0.02, 0.09, 0.90), Color(0.01, 0.02, 0.09, 0.90)]))


# ---------------------------------------------------------------- clique
static func click(g, mp: Vector2) -> void:
	g.navegacao_hub.sincronizar(g.hub_tab, g.logout_confirm)
	if g.logout_confirm:
		var alvo := "confirmar" if AVISOS.sair_rect().has_point(mp) else ("cancelar" if AVISOS.ficar_rect().has_point(mp) else "fora")
		var acao: String = g.navegacao_hub.ao_clicar_confirmacao(alvo)
		g.logout_confirm = g.navegacao_hub.confirmacao_saida_aberta()
		if acao == NAV.ACAO_SAIR_DA_CONTA:
			g.logout()
		return
	var j: Variant = janela(g)
	if j != null:
		j.click(g, mp)
		return
	for i in range(NAV.ABAS_VISIVEIS.size()):
		if CABECALHO.tab_rect(i).has_point(mp):
			set_tab(g, NAV.ABAS_VISIVEIS[i])
			g.sfx.play("click")
			return
	if CABECALHO.correio_rect().has_point(mp):
		CORREIO.abrir(g)
	elif CABECALHO.logout_rect().has_point(mp):
		if g.navegacao_hub.pedir_sair_da_conta() == NAV.ACAO_CONFIRMAR_SAIDA:
			g.logout_confirm = true
	elif CABECALHO.perfil_rect().has_point(mp):
		set_tab(g, "perfil")
		g.sfx.play("click")
	elif g.hub_tab == "cidade":
		UICITY.click(g, mp)
	elif ABAS.has(g.hub_tab):
		ABAS[g.hub_tab].click(g, mp)


static func wheel(g, d: int, mp: Vector2) -> void:
	var j: Variant = janela(g)
	if j != null:
		if j != OURO:
			j.wheel(g, d)
		return
	match g.hub_tab:
		"herois": PERSONAGENS.wheel(g, d, mp)
		"conquistas": CONQUISTAS.wheel(g, d, mp)
		"colecao": COLECAO.wheel(g, d)
		"loja": LOJA.wheel(g, d)
		"perfil": PERFIL.wheel(g, d)
		"cidade": UICITY.wheel(g, d)


# ---------------------------------------------------------------- teclado
# ESC fecha uma coisa de cada vez. Devolve true se fechou algo do hub.
static func voltar(g) -> bool:
	if CAMPOS.com_foco(g):
		CAMPOS.soltar(g)
	elif OURO.pronto(g):
		OURO.aberto = false
	elif CORREIO.aberto:
		CORREIO.fechar(g)
	elif COMPRA_GOLD.aberto():
		COMPRA_GOLD.fechar()
	elif PAGAR.aberto():
		PAGAR.fechar()
	elif AMIGOS.aberto:
		AMIGOS.fechar(g)
	elif GUILD.aberto:
		GUILD.fechar(g)
	elif DETALHE.aberto():
		DETALHE.fechar()
	elif g.hub_tab == "loja" and LOJA.GOLD.fechar_previa():
		pass
	elif g.hub_tab == "herois" and PERSONAGENS.voltar(g):
		pass
	else:
		return false
	return true


static func key(g, code: int) -> void:
	# Enter nunca navega no hub (main.gd também barra antes daqui)
	if code in [KEY_ENTER, KEY_KP_ENTER] or janela(g) != null:
		return
	if g.hub_tab == "cidade" and UICITY.key(g, code):
		return
	if DETALHE.aberto() and code in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		DETALHE.trocar(g, -1 if code in [KEY_LEFT, KEY_A] else 1)
	elif g.hub_tab == "herois" and code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S]:
		PERSONAGENS.key(g, code)
	elif TECLAS.has(code):
		set_tab(g, TECLAS[code])
	elif g.hub_tab == "jogar":
		JOGAR.key(g, code)
