extends "res://interface/tela_modular.gd"
# TELA ESCOLHA SEU HERÓI da sala (1v1, 3v3 e Caos em rede):
# título e timer no topo, aliados à esquerda, grade de retratos com busca e filtro por função no
# centro, herói em destaque à direita (arte grande, nome, função, tags e habilidades), inimigos na
# ponta direita e CONFIRMAR grande embaixo. Fundo novo do hub (amanhecer celestial).
#
# ESTA TELA SÓ MOSTRA. Quem decide é o anfitrião (rede/net.gd + rede/selecao_herois.gd):
# - clique num retrato = pedido "olhar" (net.sel_olhar); clique de novo, ENTER ou CONFIRMAR = "confirmar".
# - herói confirmado por um aliado vem do anfitrião em "bloqueados": fica escuro com cadeado.
# - do time inimigo só chega nome, nível e se já confirmou, nunca o herói (seleção cega).
# - busca e filtro são só desta tela: escondem carta da grade, não mudam regra nenhuma.
#
# Peças: assets/interface/selecao/ · Layout: data/selecao_layout.json · Textos: data/textos_selecao.json
# Guia: assets/interface/selecao/COMO-TROCAR.md

const GUILD := preload("res://nucleo/guild.gd")
const ARQ_LAYOUT := "res://data/selecao_layout.json"
const ARQ_TEXTOS := "res://data/textos_selecao.json"
const UI := preload("res://interface/ui.gd")
const UIS := preload("res://interface/ui_select.gd")   # cortar_texto/linhas_texto do painel COMO JOGAR
const SPL := preload("res://interface/splash.gd")      # padronização da arte (artes_destaque)
const FF := preload("res://interface/filtro_funcao.gd")   # botões de símbolo do filtro
const SP := preload("res://interface/seletor_pocao.gd")   # placas de poção
const SALA := preload("res://rede/sala_personalizada.gd")
const FASE := preload("res://interface/fase_skin.gd")   # fase de skin depois de confirmar o herói
const SK_ORDEM := [["b", 0], ["q", 1], ["e", 2], ["s", 4], ["r", 3]]   # a tecla vem de UI.key_name (Configurações)

var olhando := ""          # herói que ESTE jogador está vendo no destaque (segue o anfitrião)
var anim := 0.0            # tempo desde a última troca de herói no destaque (entrada deslizando)
var t := 0.0
var busca := ""            # texto da busca na grade (só visual, desta tela)
var busca_ativa := false   # clicou na caixa de busca: o teclado digita nela
var filtro := ""           # função filtrada na grade ("" = todas)
var rolagem := 0           # primeira fileira visível da grade
var arrastando := false    # segurando a barra de rolagem da grade
var arrasto_y := 0.0       # onde o mouse pegou dentro da barra
var skill_vista := 3       # habilidade com a descrição aberta (começa na ultimate)
var skin_pronta := false   # já confirmou a skin nesta seleção (volta para a espera)
var _fase_aberta := false  # fase de skin já aberta nesta seleção (animação de entrada uma vez)
var _ultimo_segundo_skin := -1  # tick da contagem nos últimos 3 segundos


func _init(jogo = null) -> void:
	super(jogo, ARQ_LAYOUT, ARQ_TEXTOS)


# ---------------------------------------------------------------- dados que vêm da rede
func estado() -> Dictionary:
	return g.net.sel_estado if g != null else {}


func meu_id() -> int:
	return g.multiplayer.get_unique_id() if g != null and g.multiplayer.has_multiplayer_peer() else 1


func eu() -> Dictionary:
	for j in estado().get("jogadores", []):
		if int(j["id"]) == meu_id():
			return j
	return {}


func bloqueados() -> Array:
	# o meu herói confirmado não é "bloqueado" para mim, é o meu selo
	var bl: Array = estado().get("bloqueados", []).duplicate()
	if confirmei():
		bl.erase(str(eu().get("cls", "")))
	return bl


func confirmei() -> bool:
	return str(eu().get("estado", "")) == "confirmado"


## Fase de skin da sala: confirmou o herói e ainda não confirmou a skin.
## O tempo é o que resta da seleção, o anfitrião continua mandando no fechamento.
func na_fase_skin() -> bool:
	return confirmei() and not skin_pronta and not estado().get("fechada", false)


## Contexto da fase de skin nesta tela: splash cobre a tela inteira, a HUD de
## equipes e a preparação (poção) desenham entre o fundo e a frente e
## continuam clicáveis pelos alvos de sempre.
func fase_ctx() -> Dictionary:
	var cls := olhando if olhando != "" else str(eu().get("cls", ""))
	return {"canvas": self, "tela": Rect2(Vector2.ZERO, size), "origem": base, "k": k,
		"cls": cls, "heroi_nome": nome_heroi(cls),
		"ops": FASE.opcoes(g, cls), "atual": FASE.atual(g, cls),
		"resta": tempo_restante(),
		"total": maxf(1.0, float(estado().get("total", 30.0))),
		"mouse": get_global_mouse_position(), "alvos": alvos,
		"titulo": tx("escolha_skin"), "titulo_pos": Vector2(48.0, 74.0),
		"titulo_tam": 44.0, "subtitulo": nome_modo(),
		"subtitulo_pos": Vector2(80.0, 112.0), "subtitulo_tam": 20.0,
		"centro_x": 1000.0, "confirmar_x": 1040.0, "carrossel_largura": 1120.0,
		"rotulo_confirmar": tx("confirmar"), "rotulo_aguardando": tx("aguardando_skin"),
		"confirmado": skin_pronta}


func skin_rect(i: int, total: int) -> Rect2:
	return FASE.geometria(fase_ctx())["cartoes"].get(i, Rect2())


func skin_ok_rect() -> Rect2:
	return FASE.geometria(fase_ctx())["confirmar"]


## Confirmou a skin: volta para a tela de espera. Trava contra clique duplo,
## o fechamento da seleção continua sendo do anfitrião.
func _confirmar_skin() -> void:
	if skin_pronta or not FASE.travar_confirmacao():
		return
	skin_pronta = true
	g.sfx.play("lockin")


## Executa a ação que a fase devolveu, sem a fase decidir resultado nenhum.
func _executar_fase(ctx: Dictionary, acao: Dictionary) -> void:
	match str(acao.get("acao", "")):
		"escolher", "bloqueada":
			var ops: Array = ctx.get("ops", [])
			var i := int(acao.get("indice", -1))
			if i >= 0 and i < ops.size():
				FASE.escolher(g, str(ctx.get("cls", "")), ops[i])
		"confirmar":
			_confirmar_skin()
		"rolar":
			g.sfx.play("click", -8.0, 1.2)


## Grade da sala na mesma fonte única da seleção solo e do Dojo: g.ORDER, alfabética
## pelo nome visível. Herói em breve do layout que ainda não está no jogo entra na
## posição alfabética dele pelo nome em nomes_em_breve, sem lista duplicada para manter.
func grade() -> Array:
	var lista: Array = g.ORDER.duplicate() if g != null else []
	var em_breve: Dictionary = L.get("herois_grade", {}).get("nomes_em_breve", {})
	for cls in L.get("herois_grade", {}).get("ordem", []):
		if not cls in lista and em_breve.has(cls):
			lista.append(cls)
	lista.sort_custom(func(a, b): return _nome_grade(a, em_breve) < _nome_grade(b, em_breve))
	return lista


func _nome_grade(cls: String, em_breve: Dictionary) -> String:
	if g != null and g.BAL.has(cls):
		return str(g.BAL[cls].get("heroi", cls)).to_lower()
	return str(em_breve.get(cls, cls)).to_lower()


func jogavel(cls: String) -> bool:
	return g != null and cls in g.ORDER


func tempo_restante() -> float:
	var e := estado()
	if e.get("fechada", false):
		return 0.0
	return maxf(0.0, float(e.get("tempo", 0.0)) - g.net.sel_relogio)


# ---------------------------------------------------------------- busca e filtro da grade
## Funções que existem nos heróis da grade, na ordem em que aparecem (chips do filtro).
func funcoes() -> Array:
	return FF.funcoes(g.BAL, grade())


## Heróis que estão na grade agora: quem não passa na busca e no filtro sai, e o resto se junta no começo.
func na_grade() -> Array:
	return grade().filter(carta_visivel)


# ---------------------------------------------------------------- rolagem da grade
# Só "linhas_visiveis" fileiras aparecem (data/selecao_layout.json -> grade); o resto rola com a
# rodinha, a barra à direita ou a escolha de um herói. Assim a grade nunca entra no COMO JOGAR.
func linhas_visiveis() -> int:
	return maxi(1, int(peca("grade").get("linhas_visiveis", 2)))


func rolagem_max() -> int:
	var cols := maxi(1, int(peca("grade").get("colunas", 4)))
	return maxi(0, ceili(float(na_grade().size() + 1) / cols) - linhas_visiveis())


func rolar(d: int) -> void:
	var nova := clampi(rolagem + d, 0, rolagem_max())
	if nova != rolagem:
		rolagem = nova
		g.sfx.play("click", -8.0, 1.2)


## Rola o mínimo para o herói do destaque aparecer.
func mostrar_olhando() -> void:
	var i := na_grade().find(olhando)
	if i >= 0:
		var linha := i / maxi(1, int(peca("grade").get("colunas", 4)))
		rolagem = clampi(rolagem, linha - linhas_visiveis() + 1, linha)
	rolagem = clampi(rolagem, 0, rolagem_max())


## Busca ou filtro mudou: a grade volta para o começo.
func lista_mudou() -> void:
	rolagem = 0
	mostrar_olhando()


func carta_rect(i: int) -> Rect2:
	var d := peca("grade")
	var cols := maxi(1, int(d.get("colunas", 4)))
	var tam := Vector2(float(d.get("largura_carta", 164)), float(d.get("altura_carta", 196)))
	var passo := tam + Vector2(float(d.get("espaco_x", 12)), float(d.get("espaco_y", 14)))
	return Rect2(base + (Vector2(float(d.get("x", 356)), float(d.get("y", 296))) + passo * Vector2(i % cols, i / cols - rolagem)) * k, tam * k)


func carta_na_area(i: int) -> bool:
	var linha := i / maxi(1, int(peca("grade").get("colunas", 4)))
	return linha >= rolagem and linha < rolagem + linhas_visiveis()


func barra_rect() -> Rect2:
	var n := maxi(1, int(peca("grade").get("colunas", 4)))
	var topo := carta_rect(rolagem * n)
	var fim := carta_rect((rolagem + linhas_visiveis()) * n - 1).end
	return Rect2(fim.x + 5.0 * k, topo.position.y, 8.0 * k, fim.y - topo.position.y)


func polegar_rect() -> Rect2:
	var r := barra_rect()
	var mx := rolagem_max()
	var h := r.size.y * linhas_visiveis() / float(linhas_visiveis() + mx)
	return Rect2(r.position.x, r.position.y + ((r.size.y - h) * rolagem / mx if mx > 0 else 0.0), r.size.x, h)


func arrastar(y: float) -> void:
	var r := barra_rect()
	var viagem := r.size.y - polegar_rect().size.y
	if viagem > 0.0:
		rolagem = clampi(roundi((y - arrasto_y - r.position.y) / viagem * rolagem_max()), 0, rolagem_max())


func clicar_barra(p: Vector2) -> void:
	var pol := polegar_rect()
	if p.y < pol.position.y:
		rolar(-1)
	elif p.y > pol.end.y:
		rolar(1)
	else:
		arrastando = true
		arrasto_y = p.y - pol.position.y


## A carta aparece na grade com a busca e o filtro atuais? (nome, classe e função entram)
func carta_visivel(cls: String) -> bool:
	var bd: Dictionary = g.BAL.get(cls, {}) if g != null else {}
	if filtro != "" and str(bd.get("papel", "")) != filtro:
		return false
	if busca.strip_edges() == "":
		return true
	var alvo := (nome_heroi(cls) + " " + str(bd.get("nome", "")) + " " + str(bd.get("papel", ""))).to_lower()
	return busca.strip_edges().to_lower() in alvo


# ---------------------------------------------------------------- ações
func escolher(cls: String) -> void:
	if not jogavel(cls) or confirmei():
		return
	if cls in bloqueados():
		g.net._sel_aviso_local("repetido")   # aviso na hora; o anfitrião também recusaria
		return
	if cls == olhando and str(eu().get("cls", "")) == cls:
		confirmar()
		return
	olhando = cls
	anim = 0.0
	mostrar_olhando()
	g.sfx.play("select", -4.0, 1.0 + grade().find(cls) * 0.04)
	g.net.sel_olhar(cls)


## Carta "?" da grade: olha um herói livre qualquer (confirmar continua sendo decisão do jogador).
func escolher_aleatorio() -> void:
	var livres: Array = []
	for cls in na_grade():
		if jogavel(cls) and not cls in bloqueados() and cls != olhando:
			livres.append(cls)
	if not livres.is_empty():
		escolher(str(livres[randi() % livres.size()]))


func confirmar() -> void:
	if confirmei():
		return
	var cls := olhando if olhando != "" else str(eu().get("cls", ""))
	if not jogavel(cls):
		return
	g.net.sel_confirmar(cls)


func tecla(code: int) -> void:
	if na_fase_skin():
		if code == KEY_F:
			SP.trocar(g)   # preparação continua valendo na fase
			return
		var ctx := fase_ctx()
		_executar_fase(ctx, FASE.tecla(ctx, code))
		return
	var gr := na_grade()
	match code:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			confirmar()
		KEY_F:
			SP.trocar(g)
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D, KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			var d := 0
			if code in [KEY_LEFT, KEY_A]:
				d = -1
			elif code in [KEY_RIGHT, KEY_D]:
				d = 1
			elif code in [KEY_UP, KEY_W]:
				d = -int(peca("grade").get("colunas", 4))
			else:
				d = int(peca("grade").get("colunas", 4))
			if gr.size() <= absi(d):
				d = signi(d)   # uma fileira só: cima e baixo andam de carta em carta
			var i := gr.find(olhando)
			if i < 0 and d < 0:
				i = 0   # o herói do destaque está fora do filtro: para trás começa pela última carta
			for n in gr.size():
				i = posmod(i + d, gr.size())
				if gr[i] == olhando:
					return   # deu a volta: escolher o mesmo de novo confirmaria o herói
				if jogavel(gr[i]):
					escolher(gr[i])
					return
		_:
			var i := code - KEY_1
			if i >= 0 and i < gr.size():
				escolher(gr[i])


# ---------------------------------------------------------------- entrada
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	anim += delta
	if not confirmei():
		skin_pronta = false   # seleção nova: a fase de skin abre de novo
		_fase_aberta = false
	elif na_fase_skin() and not _fase_aberta:
		_fase_aberta = true
		_ultimo_segundo_skin = -1
		FASE.abrir()
	if na_fase_skin():
		var segundo := ceili(tempo_restante())
		if segundo != _ultimo_segundo_skin and segundo <= 3 and segundo > 0:
			g.sfx.play("click", -10.0, 1.5 if segundo <= 1 else 1.25)
		_ultimo_segundo_skin = segundo
	# primeiro estado: o destaque mostra o herói que eu já tinha na sala
	if olhando == "" or (confirmei() and olhando != str(eu().get("cls", ""))):
		var c := str(eu().get("cls", ""))
		if c != "":
			olhando = c
			anim = 0.0
			mostrar_olhando()
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var mm := ev as InputEventMouseMotion
	if mm != null and arrastando:
		arrastando = bool(mm.button_mask & MOUSE_BUTTON_MASK_LEFT)
		if arrastando:
			arrastar(mm.position.y)
	elif mm != null:
		var h := alvo_em(mm.position)
		if h != hover:
			hover = h
			if h.begins_with("skill:"):
				skill_vista = int(h.trim_prefix("skill:"))
			if h != "" and g != null and g.settings.get("som_hover", true):
				g.sfx.play("hover", -12.0)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
	var mb := ev as InputEventMouseButton
	if mb != null and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		arrastando = false
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if na_fase_skin():
			FASE.roda(fase_ctx(), 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1, mb.position)
			accept_event()
		elif carta_rect(rolagem * int(peca("grade").get("colunas", 4))).merge(barra_rect()).has_point(mb.position):
			rolar(1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			accept_event()
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var id := alvo_em(mb.position)
		busca_ativa = id == "busca"
		if id == "skin_ok":
			_confirmar_skin()
		elif id.begins_with("skin_seta:"):
			var ctx := fase_ctx()
			_executar_fase(ctx, FASE.clicar(ctx, mb.position))
		elif id.begins_with("skin:"):
			var ops := FASE.opcoes(g, olhando)
			var i := int(id.trim_prefix("skin:"))
			if i >= 0 and i < ops.size():
				FASE.escolher(g, olhando, ops[i])
		elif id == "confirmar":
			confirmar()
		elif id == "aleatorio":
			escolher_aleatorio()
		elif id == "barra":
			clicar_barra(mb.position)
		elif id.begins_with("heroi:"):
			escolher(id.trim_prefix("heroi:"))
		elif id.begins_with("filtro:"):
			var f := id.trim_prefix("filtro:")
			filtro = "" if f == filtro else f
			lista_mudou()
			g.sfx.play("click", -6.0)
		elif id.begins_with("pocao:"):
			SP.escolher(g, id.trim_prefix("pocao:"))   # vale até a seleção fechar, mesmo com o herói confirmado
		elif id.begins_with("skill:"):
			skill_vista = int(id.trim_prefix("skill:"))
			g.sfx.play("click", -6.0)
		accept_event()


## Controle na fase de skin: D-pad troca de skin, A confirma, B confirma e sai da fase.
func _unhandled_input(ev: InputEvent) -> void:
	var jb := ev as InputEventJoypadButton
	if jb == null or not jb.pressed or not is_visible_in_tree() or not na_fase_skin():
		return
	match jb.button_index:
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
			tecla(KEY_LEFT)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
			tecla(KEY_RIGHT)
		JOY_BUTTON_A:
			tecla(KEY_ENTER)
		JOY_BUTTON_B:
			tecla(KEY_ESCAPE)
		_:
			return
	get_viewport().set_input_as_handled()


func _unhandled_key_input(ev: InputEvent) -> void:
	var ke := ev as InputEventKey
	if ke == null or not ke.pressed or ke.echo or not is_visible_in_tree():
		return
	if busca_ativa:
		# digitando na busca: letra entra no texto, ENTER confirma o herói, ESC limpa e sai
		if ke.keycode == KEY_ESCAPE:
			busca = ""
			busca_ativa = false
		elif ke.keycode == KEY_BACKSPACE:
			busca = busca.substr(0, maxi(0, busca.length() - 1))
		elif ke.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			busca_ativa = false
			confirmar()
		elif ke.unicode >= 32 and busca.length() < 24:
			busca += char(ke.unicode)
		lista_mudou()
		get_viewport().set_input_as_handled()
		return
	tecla(ke.keycode)
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	recalcular()
	alvos.clear()
	if na_fase_skin():
		_desenhar_fase_skin()
		return
	var fd := peca("fundo")
	fundo_cobrir(textura(str(fd.get("arquivo", ""))) if visivel("fundo") else null, Color.from_string(str(fd.get("veu", "#040a24a6")), Color(0, 0, 0, 0.6)))
	_destaque()
	_equipe()
	_inimigos()
	_centro()
	_topo()
	_aviso()


## Painel escuro azul royal com borda dourada fina (busca, grade, informações, inimigos).
func painel(r: Rect2, borda := Color(0.91, 0.75, 0.42, 0.55)) -> void:
	draw_rect(r, Color(0.016, 0.045, 0.14, 0.88))
	draw_rect(r, borda, false, maxf(1.0, 1.6 * k))
	draw_rect(r.grow(-3.0 * k), Color(0.3, 0.89, 1.0, 0.14), false, maxf(1.0, k))


## Modo da sala e o formato pelas cores ocupadas, ex.: DISPUTA DAS RUNAS 5x5.
func nome_modo() -> String:
	if g.net.sala_cfg.is_empty():
		return tx("modo_" + str(g.net.lobby_mode))
	var modo := IDIOMA.t(SALA.rotulo_modo({"modo": g.net.sala_cfg.get("modo", "")}))
	var formato := SALA.formato_texto(g.net.sala_vagas) if not g.net.sala_vagas.is_empty() else ""
	return modo if formato in ["", "sem jogadores"] else modo + " " + formato


func _topo() -> void:
	peca_png("barra_topo")
	texto_peca("titulo_jogo", tx("titulo_jogo"))
	texto_peca("texto_modo", nome_modo())
	texto_peca("titulo_tela", tx("titulo_tela"))
	# timer grande no centro, piscando no fim, com a barra do tempo que resta
	var s := tempo_restante()
	var alerta := s <= float(L.get("tempo_alerta_s", 10)) and not confirmei()
	var c_tempo := cor("bloqueado") if alerta and fmod(t, 0.6) < 0.3 else cor("ouro")
	texto("%d" % ceili(s), ponto(peca("texto_tempo")), float(peca("texto_tempo").get("tamanho", 44)), c_tempo, "titulo", "centro")
	if visivel("barra_tempo"):
		var d := peca("barra_tempo")
		var r := Rect2(ponto(d), Vector2(float(d.get("largura", 520)), float(d.get("altura", 8))) * k)
		var total := maxf(1.0, float(estado().get("total", 30.0)))
		draw_rect(r, Color(0.02, 0.05, 0.16, 0.9))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(s / total, 0.0, 1.0), r.size.y)), cor("bloqueado") if alerta else cor("ciano"))
		draw_rect(r, Color(cor("ouro_forte"), 0.6), false, maxf(1.0, k))
	# CONFIRMAR grande embaixo da grade: some o brilho depois de confirmado
	if visivel("botao_confirmar"):
		var d := peca("botao_confirmar")
		var tb := textura(str(d.get("arquivo", "")))
		var r := rect_de(d, tb)
		var ativo := not confirmei() and jogavel(olhando) and not olhando in bloqueados()
		if ativo:
			alvos["confirmar"] = r
		var pulso := 1.0 + (0.05 * sin(t * 5.0) if ativo else 0.0)
		fatiado(tb, r, estado_botao("confirmar", ativo) * pulso)
		texto(tx("confirmado") if confirmei() else tx("confirmar"), r.get_center(), float(d.get("tamanho_texto", 44)), cor("texto_botao"), "negrito", "centro", false)


func _equipe() -> void:
	var d := peca("cartao_aliado")
	var lista: Array = estado().get("jogadores", [])
	# painel enxuto: altura pelo número de jogadores, sem caixa vazia gigante
	var pe := peca("painel_equipe")
	var alt := 76.0 + maxf(1.0, float(lista.size())) * float(d.get("espaco", 132))
	painel(Rect2(ponto(pe), Vector2(float(pe.get("largura", 304)), alt) * k))
	texto_peca("titulo_equipe", tx("sua_equipe"))
	var retratos: Dictionary = L.get("retratos", {})
	for i in lista.size():
		var j: Dictionary = lista[i]
		var mine := int(j["id"]) == meu_id()
		var desloc := Vector2(0, float(d.get("espaco", 132)) * i)
		var arq := str(d.get("arquivo_voce" if mine else "arquivo", ""))
		var r := peca_png("cartao_aliado", Color.WHITE, desloc, arq)
		var o := r.position / k - base / k   # canto do cartão no quadro 1920x1080
		var cls := str(j["cls"])
		var bot := bool(j["bot"])
		var conf: bool = j["estado"] == "confirmado"
		# foto de perfil (Coleção); sem foto, o retrato do herói que ele olha agora
		var fp := peca("foto_aliado")
		var cf := base + (o + Vector2(float(fp.get("x", 52)), float(fp.get("y", 59)))) * k
		var raio := float(fp.get("raio", 40)) * k
		# moldura equipada (pacote beta) substitui a decorativa do layout, com a foto redonda na abertura
		var moldura := str(j.get("moldura", ""))
		var rects_m := rects_moldura(moldura, cf, raio)
		var mod_foto := Color(1, 1, 1) if cls != "" or not bot else Color(0.5, 0.5, 0.6)
		if rects_m.is_empty():
			foto_perfil(str(j.get("icone", "")), cls, cf, raio, retratos, mod_foto)
		else:
			foto_moldura(str(j.get("icone", "")), cls, rects_m[1], retratos, mod_foto)
		if not moldura_circulo(moldura, cf, raio):
			var tm := textura(str(fp.get("moldura", "")))
			if tm != null:
				draw_texture_rect(tm, Rect2(cf - Vector2.ONE * raio * 1.18, Vector2.ONE * raio * 2.36), false)
		var nome := GUILD.nome(str(j.get("guild", "")), str(j["n"])) + ("  (" + tx("voce") + ")" if mine else "")
		var nd := peca("nome_aliado")
		var adorno := str(j.get("adorno", ""))
		if tex_item(adorno) == null:
			texto_peca("nome_aliado", nome, Color.WHITE, o)
		else:
			var nr := adorno_atras(adorno, Rect2(base + (o + Vector2(float(nd.get("x", 106)) - 8, 12)) * k, Vector2(170, 42) * k))
			texto(nome, Vector2(nr.position.x, nr.get_center().y), float(nd.get("tamanho", 24)), Color.WHITE, "negrito", "esquerda", true, nr.size.x / k)
		var heroi := nome_heroi(cls).to_upper() if cls != "" else (tx("bot_escolhe") if bot else tx("sem_heroi"))
		texto_peca("heroi_aliado", heroi, Color.WHITE, o)
		# selo: ESCOLHENDO (dourado), CONFIRMADO (verde) ou BOT
		var sd := peca("selo_aliado")
		var chave := "arquivo_bot" if bot and not conf else ("arquivo_confirmado" if conf else "arquivo_escolhendo")
		var ts := textura(str(sd.get(chave, "")))
		var rs := Rect2(base + (o + Vector2(float(sd.get("x", 106)), float(sd.get("y", 84)))) * k, Vector2(float(sd.get("largura", 150)), float(sd.get("altura", 30))) * k)
		var pulsa := 1.0 if conf or bot else 0.82 + 0.18 * sin(t * 5.0 + i)
		fatiado(ts, rs, Color(1, 1, 1, pulsa))
		var rot := tx("bot") if bot and not conf else (tx("confirmado") if conf else tx("escolhendo"))
		texto(rot, rs.get_center(), float(sd.get("tamanho_texto", 17)), cor("texto_selo_confirmado") if conf else cor("texto_selo"), "negrito", "centro", false)


## Coluna dos inimigos: nome e se já confirmou. O herói deles nunca chega nesta tela.
func _inimigos() -> void:
	if not visivel("painel_inimigos"):
		return
	var d := peca("cartao_inimigo")
	var resumo: Array = estado().get("inimigos_resumo", [])
	var total := int(estado().get("inimigos", resumo.size()))
	# painel enxuto: altura pelo número de inimigos
	var pi := peca("painel_inimigos")
	var alt_i := 76.0 + maxf(1.0, float(total)) * float(d.get("espaco", 132))
	painel(Rect2(ponto(pi), Vector2(float(pi.get("largura", 208)), alt_i) * k), Color(1.0, 0.45, 0.45, 0.45))
	texto_peca("titulo_inimigos", tx("inimigos"))
	for i in total:
		var j: Dictionary = resumo[i] if i < resumo.size() else {}
		var r := Rect2(ponto(d, Vector2(0, float(d.get("espaco", 132)) * i)), Vector2(float(d.get("largura", 176)), float(d.get("altura", 118))) * k)
		painel(r, Color(1.0, 0.45, 0.45, 0.4))
		var conf := str(j.get("estado", "")) == "confirmado"
		var c := r.position + Vector2(44, 46) * k
		draw_circle(c, 34.0 * k, Color(0.1, 0.04, 0.1, 0.95))
		draw_arc(c, 34.0 * k, 0.0, TAU, 40, cor("bloqueado") if conf else Color(cor("ouro_forte"), 0.6), maxf(1.0, 2.0 * k))
		texto("?", c, 40.0, cor("bloqueado") if conf else cor("texto_suave"), "titulo", "centro")
		var nome := GUILD.nome(str(j.get("guild", "")), str(j.get("n", tx("inimigo") + " " + str(i + 1))))
		if bool(j.get("bot", false)):
			nome = tx("bot")
		texto(nome, r.position + Vector2(88, 36) * k, 24.0, cor("texto_claro"), "negrito", "esquerda", true, 82.0)
		texto(tx("confirmado") if conf else tx("escolhendo"), r.position + Vector2(88, 66) * k, 19.0,
			cor("verde") if conf else cor("ouro"), "negrito", "esquerda", true, 82.0)
		if int(j.get("lv", 0)) > 0:
			texto("Nv. %d" % int(j["lv"]), r.position + Vector2(88, 92) * k, 18.0, cor("texto_suave"))


## Centro: busca, chips de função, grade de cartas 5 por 2 (9 heróis + aleatório) e informações.
func _centro() -> void:
	# busca
	if visivel("busca"):
		var d := peca("busca")
		var r := Rect2(ponto(d), Vector2(float(d.get("largura", 692)), float(d.get("altura", 54))) * k)
		alvos["busca"] = r
		painel(r, cor("ciano") if busca_ativa else Color(cor("ouro_forte"), 0.5))
		var rot := busca if busca != "" else tx("busca")
		var cursor := "|" if busca_ativa and fmod(t, 1.0) < 0.55 else ""
		texto(rot + cursor, r.position + Vector2(20, r.size.y * 0.5 / k) * k, float(d.get("tamanho", 26)),
			cor("texto_claro") if busca != "" else cor("texto_suave"), "texto")
		if busca != "":
			texto("X", r.end - Vector2(30, r.size.y * 0.5 / k) * k, 24.0, cor("texto_suave"), "negrito", "centro")
	# chips de função
	if visivel("filtros"):
		var d := peca("filtros")
		var trad: Dictionary = T.get(idioma(), {}).get("funcoes", {})
		var lado := Vector2(float(d.get("largura", 54)), float(d.get("altura", 44)))
		var x := float(d.get("x", 356))
		var y := float(d.get("y", 236))
		var nome := filtro
		for op in [""] + funcoes():
			var r := Rect2(base + Vector2(x, y) * k, lado * k)
			var id := "filtro:" + str(op)
			alvos[id] = r
			if hover == id:
				nome = op
			FF.desenhar_botao(self, op, r, filtro == op, hover == id, maxf(1.0, 1.6 * k))
			x += lado.x + float(d.get("espaco", 10))
		# o nome da função fica à direita da fileira de símbolos
		texto(tx("todos") if nome == "" else str(trad.get(nome, nome.to_upper())),
			base + Vector2(x + 8.0, y + lado.y * 0.5) * k, float(d.get("tamanho", 23)), cor("texto_claro"), "negrito")
	_grade()
	_info_centro()
	_pocoes()


func _grade() -> void:
	if not visivel("grade"):
		return
	var d := peca("grade")
	var retratos: Dictionary = L.get("retratos", {})
	var em_breve: Dictionary = L.get("herois_grade", {}).get("nomes_em_breve", {})
	var bl := bloqueados()
	var cw := float(d.get("largura_carta", 164))
	var ch := float(d.get("altura_carta", 196))
	var gr := na_grade()
	rolagem = clampi(rolagem, 0, rolagem_max())
	for i in (gr.size() + 1 if not gr.is_empty() else 0):
		if not carta_na_area(i):
			continue   # fileira fora da área: não desenha nem recebe clique
		var aleatorio := i == gr.size()
		var cls: String = "" if aleatorio else str(gr[i])
		var r := carta_rect(i)
		var ok := aleatorio or jogavel(cls)
		var travado := not aleatorio and cls in bl
		var sel := not aleatorio and cls == olhando and ok
		var hov := hover == ("aleatorio" if aleatorio else "heroi:" + cls)
		if ok and not confirmei():
			alvos["aleatorio" if aleatorio else "heroi:" + cls] = r
		if sel:
			for n in 4:
				draw_rect(r.grow((10.0 - n * 2.5) * k), Color(0.98, 0.8, 0.4, 0.05 + n * 0.03))
		painel(r, cor("ouro") if sel else (cor("ciano") if hov else Color(cor("ouro_forte"), 0.45)))
		var arte_r := Rect2(r.position + Vector2(4, 4) * k, Vector2(cw - 8, ch - 52) * k)
		if aleatorio:
			draw_rect(arte_r, Color(0.05, 0.1, 0.3))
			texto("?", arte_r.get_center(), 92.0, cor("ciano"), "titulo", "centro")
		elif ok:
			var mod := Color(0.32, 0.32, 0.38) if travado or (confirmei() and not sel) else Color(1.08, 1.08, 1.08) if hov else Color.WHITE
			retrato_ret(cls, arte_r, mod, retratos)
		else:
			draw_rect(arte_r, Color(0.05, 0.08, 0.18))
			texto("?", arte_r.get_center(), 84.0, Color(0.55, 0.6, 0.75, 0.8), "titulo", "centro")
		if travado:
			var tc := textura(str(d.get("cadeado", "")))
			if tc != null:
				var w := 44.0 * k
				var h := w * tc.get_height() / float(tc.get_width())
				draw_texture_rect(tc, Rect2(arte_r.get_center() - Vector2(w, h) * 0.5, Vector2(w, h)), false)
		var nome: String = tx("aleatorio") if aleatorio else (nome_heroi(cls).to_upper() if ok else str(em_breve.get(cls, cls)).to_upper())
		texto(nome, Vector2(r.get_center().x, r.end.y - 30.0 * k), float(d.get("tamanho_nome", 26)),
			cor("ouro") if sel else cor("texto_claro"), "negrito", "centro", true, cw - 12.0)
		var sub := ""
		if travado:
			sub = tx("bloqueado")
		elif not aleatorio and not ok:
			sub = tx("em_breve")
		elif not aleatorio:
			var papel := str(g.BAL.get(cls, {}).get("papel", ""))
			sub = str(T.get(idioma(), {}).get("funcoes", {}).get(papel, papel.to_upper()))
		if sub != "":
			texto(sub, Vector2(r.get_center().x, r.end.y - 9.0 * k), 17.0,
				cor("bloqueado") if travado else cor("texto_suave"), "negrito", "centro")
		if ok and not aleatorio:
			var nb := Rect2(r.position + Vector2(6, 6) * k, Vector2(26, 26) * k)
			draw_rect(nb, Color(0.02, 0.05, 0.16, 0.85))
			draw_rect(nb, Color(cor("ouro_forte"), 0.6), false, maxf(1.0, k))
			texto(str(i + 1), nb.get_center(), 19.0, cor("texto_claro"), "negrito", "centro")
	if rolagem_max() > 0:
		var br := barra_rect()
		alvos["barra"] = br.grow_individual(4.0 * k, 0, 8.0 * k, 0)
		draw_rect(br, Color(0.02, 0.05, 0.16, 0.85))
		draw_rect(br, Color(cor("ouro_forte"), 0.35), false, maxf(1.0, k))
		draw_rect(polegar_rect(), cor("ouro") if arrastando or hover == "barra" else cor("ouro_forte"))
	if gr.is_empty():
		var d2 := peca("grade")
		texto(tx("sem_resultado"), base + Vector2(float(d2.get("x", 356)) + 346, float(d2.get("y", 296)) + 200) * k,
			26.0, cor("texto_suave"), "negrito", "centro")


## Embaixo da grade: como jogar o herói do destaque e a descrição da habilidade vista.
## O texto empilha medido e corta com reticências (números em info_centro do layout):
## frase ou descrição longa, como as do Aion, nunca sobrepõe a linha de baixo.
func _info_centro() -> void:
	var cls := olhando
	if not visivel("info_centro") or not jogavel(cls):
		return
	var d := peca("info_centro")
	var r := Rect2(ponto(d), Vector2(float(d.get("largura", 692)), float(d.get("altura", 204))) * k)
	painel(r, Color(cor("ouro_forte"), 0.4))
	var bd: Dictionary = g.BAL.get(cls, {})
	var en := idioma() == "en"
	var margem := float(d.get("margem_x", 32)) * k
	var largura := r.size.x - margem * 2.0
	var x := r.position.x + margem
	var titulo_tam := float(d.get("titulo_tamanho", 24))
	var y := r.position.y + (12.0 + titulo_tam * 0.8) * k
	texto(tx("como_jogar"), Vector2(x, y), titulo_tam, cor("ouro"), "titulo")
	var fd := peca("frase_heroi")
	var f := fonte(str(fd.get("fonte", "texto")))
	var fs := maxi(6, int(float(fd.get("tamanho", 25)) * k))
	var frase := UIS.cortar_texto(f, IDIOMA.t(str(bd.get("frase", ""))) if en else str(bd.get("frase", "")),
		largura, fs, int(d.get("frase_max_linhas", 2)))
	y += f.get_height(fs) * 0.95
	if frase != "":
		draw_multiline_string(f, Vector2(x, y), frase, HORIZONTAL_ALIGNMENT_LEFT, largura, fs, -1,
			cor(str(fd.get("cor", "texto_claro"))))
		y += f.get_height(fs) * float(UIS.linhas_texto(f, frase, largura, fs) - 1)
	var it: Array = SK_ORDEM[clampi(skill_vista, 0, SK_ORDEM.size() - 1)]
	var sk: Dictionary = bd.get("skills", {}).get(it[0], {})
	var nome_sk := str(sk.get("nome", ""))
	var skill_tam := float(d.get("skill_tamanho", 24))
	y += float(d.get("espaco_antes_skill", 16)) * k + f.get_height(maxi(6, int(skill_tam * k))) * 0.85
	texto("%s · %s" % [UI.key_name(g, int(it[1])), (IDIOMA.t(nome_sk) if en else nome_sk).to_upper()],
		Vector2(x, y), skill_tam, cor("ciano"), "negrito")
	var dd := peca("descricao_habilidade")
	var f2 := fonte(str(dd.get("fonte", "texto")))
	var fs2 := maxi(6, int(float(dd.get("tamanho", 22)) * k))
	var desc := UIS.cortar_texto(f2, UIS.UI.CONTA.descricao(g, cls, str(it[0]), sk),
		largura, fs2, int(d.get("desc_max_linhas", 2)))
	y += f2.get_height(fs2) * 0.95
	if desc != "":
		draw_multiline_string(f2, Vector2(x, y), desc, HORIZONTAL_ALIGNMENT_LEFT, largura, fs2, -1,
			cor(str(dd.get("cor", "texto_suave"))))


## Poção da partida: duas placas ao lado do CONFIRMAR (interface/seletor_pocao.gd).
func _pocoes() -> void:
	if not visivel("pocao_sala"):
		return
	var d := peca("pocao_sala")
	var tam := Vector2(float(d.get("largura", 218)), float(d.get("altura", 88)))
	for i in SP.TIPOS.size():
		var tipo: String = SP.TIPOS[i]
		var r := Rect2(ponto(d, Vector2((tam.x + float(d.get("espaco", 12))) * i, 0)), tam * k)
		alvos["pocao:" + tipo] = r
		SP.desenhar_placa(self, g, tipo, r, hover == "pocao:" + tipo, fonte("titulo"), fonte("negrito"))
	texto(SP.dica(g), ponto(d, Vector2(0, tam.y + 14.0)), float(d.get("tamanho_dica", 17)), cor("texto_suave"), "negrito")


## Destaque à direita: splash atrás, arte grande, nome enorme, função e tags, habilidades.
func _destaque() -> void:
	var cls := olhando
	if not jogavel(cls):
		return
	var e := clampf(anim / 0.3, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - e, 3.0)
	var col: Color = UI.CLS_COL.get(cls, Color(0.9, 0.75, 0.4))
	# sem quadrado grande atras do boneco em destaque: solto, so luz e nome
	if visivel("arte_heroi"):
		var d := peca("arte_heroi")
		var art := SPL.arte_rework(g, cls)
		# padronização por herói (artes_destaque): escala, descida de quem flutua, brilho, contorno
		var pad := SPL.arte_padrao(cls)
		var h := float(d.get("altura_arte", 640)) * k * float(pad.get("escala", 1.0))
		# herói ancorado no chão, sem flutuar e sem cortar o pé
		var pe := ponto(d) + Vector2((1.0 - ease) * 80.0 * k, h * float(pad.get("desloca_y_fracao", 0.0)))
		for i in 5:
			draw_circle(pe - Vector2(0, h * 0.5), h * (0.42 - i * 0.06), Color(col.r, col.g, col.b, 0.035 + i * 0.012))
		draw_set_transform(pe + Vector2(0, -h * 0.02), 0.0, Vector2(1.0, 0.18))
		draw_circle(Vector2.ZERO, h * 0.28, Color(0, 0, 0, 0.45))
		draw_arc(Vector2.ZERO, h * 0.3, 0.0, TAU, 64, Color(cor("ouro_forte"), 0.7), maxf(1.0, 3.0 * k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if art != null:
			var w := h * art.get_width() / float(art.get_height())
			var rect := Rect2(pe.x - w * 0.5, pe.y - h, w, h)
			var contorno := float(pad.get("contorno", 0.0)) * ease
			if contorno > 0.01:
				var passo := maxf(1.5, h * 0.008)
				for desloc in [Vector2(-passo, 0), Vector2(passo, 0), Vector2(0, -passo), Vector2(0, passo)]:
					draw_texture_rect(art, Rect2(rect.position + desloc, rect.size), false,
						Color(0.01, 0.02, 0.06, contorno))
			var brilho := float(pad.get("brilho", 1.0))
			draw_texture_rect(art, rect, false, Color(brilho, brilho, brilho, ease))
	var bd: Dictionary = g.BAL.get(cls, {})
	var en := idioma() == "en"
	texto_peca("nome_heroi", nome_heroi(cls).to_upper(), Color(1, 1, 1, ease), Vector2((1.0 - ease) * 40.0, 0))
	peca_png("faixa_funcao", Color(1, 1, 1, ease))
	var papel := str(bd.get("papel", ""))
	var funcoes: Dictionary = T.get(idioma(), {}).get("funcoes", {})
	var classe := str(bd.get("nome", ""))
	var dif := int(bd.get("dificuldade", 1))
	var estrelas := ("difficulty %d/3" if en else "dificuldade %d/3") % dif
	var papel_txt := str(funcoes.get(papel, papel.to_upper()))
	var classe_txt := (IDIOMA.t(classe) if en else classe).to_upper()
	# faixa só com função e classe: com a dificuldade junto o texto vazava da faixa
	# (print do Aion em 15/12/2026). Dificuldade desce para a linha do título.
	texto_peca("texto_funcao", papel_txt if papel_txt == classe_txt
		else "%s  ·  %s" % [papel_txt, classe_txt])
	var titulo := str(bd.get("titulo", ""))
	texto_peca("titulo_heroi", "%s, %s  ·  %s" % [nome_heroi(cls), IDIOMA.t(titulo) if en else titulo, estrelas])
	peca_png("painel_habilidades")
	var hd := peca("habilidades")
	if visivel("habilidades"):
		var sks: Dictionary = bd.get("skills", {})
		var raio := float(hd.get("raio", 33)) * k
		for i in SK_ORDEM.size():
			var it: Array = SK_ORDEM[i]
			var c := ponto(hd) + Vector2(float(hd.get("espaco", 106)) * i * k + raio, raio)
			alvos["skill:%d" % i] = Rect2(c - Vector2.ONE * raio, Vector2.ONE * raio * 2.0)
			var vista := i == skill_vista
			draw_circle(c, raio * 0.92, Color(0.04, 0.1, 0.26))
			var arte: Texture2D = UI.arte_skill(g, cls, int(it[1]))
			if arte != null:
				draw_texture_rect(arte, Rect2(c - Vector2.ONE * raio * 0.72, Vector2.ONE * raio * 1.44), false,
					Color(1.1, 1.1, 1.1) if vista else Color(0.85, 0.85, 0.9))
			var tm := textura(str(hd.get("moldura_ultimate" if it[0] == "r" else "moldura", "")))
			if tm != null:
				draw_texture_rect(tm, Rect2(c - Vector2.ONE * raio * 1.12, Vector2.ONE * raio * 2.24), false,
					Color(1.15, 1.15, 1.15) if vista else Color.WHITE)
			var nome_sk := str(sks.get(it[0], {}).get("nome", ""))
			var tecla_txt: String = tx("ultimate") if it[0] == "r" else UI.key_name(g, int(it[1]))
			texto(tecla_txt, c + Vector2(0, -raio - 10.0 * k), float(hd.get("tamanho_tecla", 15)), cor("ouro_forte"), "negrito", "centro")
			# nome da habilidade em até duas linhas centradas: numa linha só os nomes
			# vizinhos encostavam e liam sobrepostos (print do Aion em 15/12/2026)
			var linhas := linhas_nome_skill((IDIOMA.t(nome_sk) if en else nome_sk).to_upper())
			var nome_y := c.y + (float(hd.get("desloca_nome_y", 48)) + float(2 - linhas.size()) * float(hd.get("altura_linha_nome", 17)) * 0.5) * k
			for li in linhas.size():
				texto(linhas[li], Vector2(c.x, nome_y + float(hd.get("altura_linha_nome", 17)) * li * k),
					float(hd.get("tamanho_nome", 16)), cor("ciano") if vista else cor("texto_claro"), "negrito", "centro", true,
					float(hd.get("largura_nome", 100)))


func _aviso() -> void:
	if g.net.sel_aviso == "" or g.net.sel_aviso_t <= 0.0 or not visivel("aviso"):
		return
	var a := minf(1.0, g.net.sel_aviso_t * 2.0)
	var r := peca_png("aviso", Color(1, 1, 1, a))
	var avisos: Dictionary = T.get(idioma(), {}).get("avisos", {})
	var msg := str(avisos.get(g.net.sel_aviso, g.net.sel_aviso))
	texto(msg, r.get_center(), float(peca("aviso").get("tamanho_texto", 28)), Color(cor("texto_aviso"), a), "negrito", "centro")


## Quebra o nome da habilidade em até duas linhas equilibradas (sem cortar palavra).
## Nome de uma palavra só fica numa linha e o texto() encolhe para caber na largura.
static func linhas_nome_skill(nome: String) -> Array:
	var palavras := nome.split(" ", false)
	if palavras.size() <= 1:
		return [nome]
	var melhor := 1
	var menor := 9999
	for i in range(1, palavras.size()):
		var a := " ".join(palavras.slice(0, i)).length()
		var b := " ".join(palavras.slice(i)).length()
		if absi(a - b) < menor:
			menor = absi(a - b)
			melhor = i
	return [" ".join(palavras.slice(0, melhor)), " ".join(palavras.slice(melhor))]


## Fase de skin da sala: splash tela cheia atrás, equipes, inimigos e poção
## por cima nos lugares de sempre, cartões de skin onde ficava a grade.
## Decorativo não registra alvo, então o clique da HUD continua da HUD.
func _desenhar_fase_skin() -> void:
	var ctx := fase_ctx()
	FASE.desenhar_fundo(ctx)
	_equipe()
	_inimigos()
	_pocoes()
	FASE.desenhar_frente(ctx)
	_aviso()
