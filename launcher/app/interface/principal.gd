# Tela do launcher (1280x720, sem moldura do Windows).
# Monta a tela, cuida dos estados (verificando, baixando, instalando, pronto, em jogo...)
# e liga os módulos de nucleo/. Textos, cores, menu e notícias vêm de config/*.json.
#
# Opções de linha de comando (para testar):
#   --pasta=C:/Jogos/Arena   usa outra pasta de instalação
#   --reparar=1              verifica e repara os arquivos assim que abrir
#   --demo=baixando|pronto|instalar|atualizar|erro   mostra um estado sem usar a internet
#   --painel=notas|config    abre um painel
#   --captura=arquivo.png    salva um print depois de 3 s (ou --captura_em=segundos) e fecha
extends Control

const Config := preload("res://nucleo/configuracao.gd")
const Versoes := preload("res://nucleo/versoes.gd")
const Instalacao := preload("res://nucleo/instalacao.gd")
const AutoAtualizacao := preload("res://nucleo/auto_atualizacao.gd")
const Preferencias := preload("res://nucleo/preferencias.gd")
const Textos := preload("res://nucleo/textos.gd")
const Rede := preload("res://nucleo/rede.gd")
const Baixador := preload("res://nucleo/baixador.gd")
const Delta := preload("res://nucleo/delta.gd")
const Reverificacao := preload("res://nucleo/reverificacao_launcher.gd")
const Tema := preload("res://interface/tema.gd")
const Estilo := preload("res://interface/estilo_chanfrado.gd")
const BotaoJogar := preload("res://interface/botao_jogar.gd")
const Barra := preload("res://interface/barra_progresso.gd")
const Cartao := preload("res://interface/cartao_noticia.gd")
const ItemMenu := preload("res://interface/item_menu.gd")

enum Estado { VERIFICANDO, NAO_INSTALADO, DESATUALIZADO, PRONTO, BAIXANDO, INSTALANDO, CONFERINDO, JOGANDO, ATUALIZANDO_LAUNCHER, ERRO }

const LARGURA_MENU := 84.0
const CARTOES := 3

var cfg: Dictionary
var prefs := Preferencias.new()
var rede: Node
var baixador: Node

var estado := Estado.VERIFICANDO
var pasta := ""
var release: Dictionary = {}
var online := false
var versao_local := ""
var edicao := "padrao"
var _baixando_launcher := false
var _sha_esperado := ""
var _baixando_destino := ""
var _thread: Thread
var _delta: Delta        # atualização parcial em andamento; null = nenhuma
var _pid := -1
var _reparando := false
var _rotulo_download := "baixando"
var _args := {}
var _instalacao := {}   # instalacao.ini do instalador; vazio = modo portátil (zip)
var _reverificacao := Reverificacao.new()   # prazos de 300 s, foco de 60 s e retorno do jogo

# notícias
var _noticias: Array = []
var _imagens := {}
var _inicio_noticias := 0
var _relogio_noticias := 0.0

# tela
var _fundo: TextureRect
var _logo: TextureRect
var _botao: BotaoJogar
var _barra: Barra
var _status: Label
var _detalhe: Label
var _linhas_status: HBoxContainer
var _seletor_edicao: OptionButton
var _rotulo_pasta: Label
var _rodape: Label
var _cartoes: Array = []
var _pontos: HBoxContainer
var _paineis := {}
var _itens_menu: Array = []
var _notas: RichTextLabel
var _cfg_pasta: LineEdit
var _cfg_ao_jogar: OptionButton
var _cfg_auto: CheckButton
var _cfg_info: Label


func _ready() -> void:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--") and "=" in a:
			_args[a.substr(2).get_slice("=", 0)] = a.get_slice("=", 1)
	cfg = Config.carregar()
	Textos.preparar(str(prefs.ler("idioma")))
	theme = Tema.preparar(cfg)
	DisplayServer.window_set_title(T("titulo_janela"))
	AutoAtualizacao.limpar_sobra()

	rede = Rede.new()
	add_child(rede)
	baixador = Baixador.new()
	add_child(baixador)
	baixador.progresso.connect(_ao_progresso_download)
	baixador.terminou.connect(_ao_terminar_download)

	_instalacao = Instalacao.ler_instalacao(Config.pasta_do_executavel())
	pasta = _decidir_pasta()
	_montar_tela()
	_entrada()
	_carregar_noticias()
	_carregar_notas()
	if _args.has("painel"):
		_abrir_painel(_args["painel"])
	if _args.has("demo"):
		_demo(_args["demo"])
	else:
		# Build nova pode sair com o launcher já aberto. O tique de 1 segundo
		# só pergunta ao módulo de prazos, que conta 300 segundos da última
		# procura ou do fechamento do jogo.
		_reverificacao.configurar(float(Config.valor(cfg, "github.reverificar_segundos", 300)))
		_verificar()
		var relogio := Timer.new()
		relogio.wait_time = 1.0
		relogio.timeout.connect(_reverificar_se_parado)
		add_child(relogio)
		relogio.start()
	_oferecer_apagar_pasta_antiga()
	if _args.has("captura"):
		get_tree().create_timer(float(_args.get("captura_em", "3"))).timeout.connect(_capturar)


## Texto no idioma escolhido (config/textos.json).
func T(chave: String, args: Array = []) -> String:
	return Textos.t(chave, args)


func _decidir_pasta() -> String:
	if _args.has("pasta"):
		return _args["pasta"]
	if not _instalacao.is_empty():
		return Config.pasta_do_executavel()   # instalado: o jogo fica junto do launcher
	var p := str(prefs.ler("pasta_instalacao"))
	if p == "":
		p = str(Config.valor(cfg, "jogo.pasta_instalacao", ""))
	return p if p != "" else Config.pasta_do_executavel()


# ---------------------------------------------------------------- tela

func _montar_tela() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var abismo := Tema.cor("abismo")
	var fundo_cor := ColorRect.new()
	fundo_cor.color = abismo
	fundo_cor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo_cor)

	_fundo = TextureRect.new()
	_fundo.texture = _carregar_textura(str(Config.valor(cfg, "visual.fundo", "")))
	_fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fundo.position = Vector2(LARGURA_MENU, 0)
	_fundo.size = Vector2(1280 - LARGURA_MENU, 720)
	_fundo.pivot_offset = _fundo.size * Vector2(0.5, 0.35)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fundo)

	# faíscas antes das sombras: somem no escuro do rodapé em vez de passar por cima do texto
	if bool(Config.valor(cfg, "visual.faiscas", true)):
		add_child(_criar_faiscas())

	var sombras := Control.new()
	sombras.set_anchors_preset(Control.PRESET_FULL_RECT)
	sombras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sombras.draw.connect(_desenhar_sombras.bind(sombras))
	add_child(sombras)

	_logo = TextureRect.new()
	_logo.texture = _carregar_textura(str(Config.valor(cfg, "visual.logo", "")))
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.size = Vector2(300, 250)
	_logo.position = Vector2(LARGURA_MENU + (1280 - LARGURA_MENU - 300) * 0.5, 22)
	_logo.pivot_offset = _logo.size * 0.5
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)

	_montar_menu_lateral()
	_montar_barra_titulo()
	_montar_inicio()
	_montar_notas()
	_montar_config()
	_montar_rodape()
	_abrir_painel("inicio")


func _desenhar_sombras(c: Control) -> void:
	var abismo := Tema.cor("abismo")
	# degradê do rodapé (escurece a arte embaixo)
	var topo := 470.0
	c.draw_polygon(PackedVector2Array([Vector2(LARGURA_MENU, topo), Vector2(1280, topo), Vector2(1280, 720), Vector2(LARGURA_MENU, 720)]),
		PackedColorArray([Color(abismo, 0), Color(abismo, 0), Color(abismo, 0.98), Color(abismo, 0.98)]))
	c.draw_rect(Rect2(LARGURA_MENU, 590, 1280 - LARGURA_MENU, 130), Color(abismo, 0.55))
	# topo levemente escuro para a barra de título
	c.draw_polygon(PackedVector2Array([Vector2(LARGURA_MENU, 0), Vector2(1280, 0), Vector2(1280, 90), Vector2(LARGURA_MENU, 90)]),
		PackedColorArray([Color(abismo, 0.7), Color(abismo, 0.7), Color(abismo, 0), Color(abismo, 0)]))
	# vinheta lateral
	c.draw_polygon(PackedVector2Array([Vector2(LARGURA_MENU, 0), Vector2(LARGURA_MENU + 160, 0), Vector2(LARGURA_MENU + 160, 720), Vector2(LARGURA_MENU, 720)]),
		PackedColorArray([Color(abismo, 0.6), Color(abismo, 0), Color(abismo, 0), Color(abismo, 0.6)]))
	# filete dourado separando o rodapé
	var y := 590.0
	for i in 2:
		var x0 := LARGURA_MENU + 28.0 if i == 0 else 980.0
		var x1 := 940.0 if i == 0 else 1252.0
		c.draw_line(Vector2(x0, y), Vector2(x1, y), Color(Tema.cor("ouro"), 0.28), 1.0)
	# losango no meio do filete
	var m := Vector2(960, y)
	c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -5), m + Vector2(5, 0), m + Vector2(0, 5), m + Vector2(-5, 0)]), Tema.cor("ouro"))


func _criar_faiscas() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = Vector2(LARGURA_MENU + (1280 - LARGURA_MENU) * 0.5, 740)
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(620, 10)
	p.direction = Vector2(0.15, -1)
	p.spread = 18
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 22
	p.initial_velocity_max = 60
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var g := Gradient.new()
	g.set_color(0, Color(Tema.cor("ouro"), 0.0))
	g.add_point(0.15, Color(Tema.cor("ouro").lightened(0.3), 0.85))
	g.add_point(0.7, Color(Tema.cor("celeste"), 0.45))
	g.set_color(g.get_point_count() - 1, Color(Tema.cor("celeste"), 0.0))
	p.color_ramp = g
	p.z_index = 0
	return p


func _montar_menu_lateral() -> void:
	var lado := Panel.new()
	lado.position = Vector2.ZERO
	lado.size = Vector2(LARGURA_MENU, 720)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(Tema.cor("abismo"), 0.94)
	estilo.border_width_right = 1
	estilo.border_color = Color(Tema.cor("ouro"), 0.3)
	lado.add_theme_stylebox_override("panel", estilo)
	add_child(lado)
	_arrastar_janela(lado)

	var icone := TextureRect.new()
	icone.texture = load("res://arte/icone.png")
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.position = Vector2(14, 12)
	icone.size = Vector2(56, 56)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lado.add_child(icone)

	var cima := VBoxContainer.new()
	cima.position = Vector2(0, 86)
	cima.size = Vector2(LARGURA_MENU, 420)
	cima.add_theme_constant_override("separation", 2)
	lado.add_child(cima)
	var baixo := VBoxContainer.new()
	baixo.position = Vector2(0, 720 - 80)
	baixo.size = Vector2(LARGURA_MENU, 70)
	lado.add_child(baixo)
	for item in Config.valor(cfg, "menu_lateral", []):
		var it = ItemMenu.new()
		it.item = item
		it.custom_minimum_size = Vector2(LARGURA_MENU, 66)
		it.escolhido.connect(_ao_menu)
		(baixo if item.get("embaixo", false) else cima).add_child(it)
		_itens_menu.append(it)


func _montar_barra_titulo() -> void:
	var barra := Control.new()
	barra.position = Vector2(LARGURA_MENU, 0)
	barra.size = Vector2(1280 - LARGURA_MENU, 34)
	add_child(barra)
	_arrastar_janela(barra)
	var nome := Tema.rotulo(T("cabecalho"), 13, Tema.fonte_forte, Color(Tema.cor("texto"), 0.45))
	nome.position = Vector2(18, 9)
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(nome)
	for i in 2:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(46, 34)
		b.position = Vector2(barra.size.x - 46 * (2 - i), 0)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var vazio := StyleBoxEmpty.new()
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(0.8, 0.2, 0.15, 0.85) if i == 1 else Color(1, 1, 1, 0.08)
		for s in ["normal", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(s, vazio)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		b.tooltip_text = T("minimizar") if i == 0 else T("fechar")
		b.draw.connect(_desenhar_botao_janela.bind(b, i))
		b.pressed.connect(_minimizar if i == 0 else _fechar)
		barra.add_child(b)


func _desenhar_botao_janela(b: Button, tipo: int) -> void:
	var c := b.size * 0.5
	var cor := Color(Tema.cor("texto"), 0.85)
	if tipo == 0:
		b.draw_line(c + Vector2(-6, 0), c + Vector2(6, 0), cor, 1.5)
	else:
		b.draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), cor, 1.5, true)
		b.draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), cor, 1.5, true)


func _montar_inicio() -> void:
	var p := Control.new()
	p.position = Vector2(LARGURA_MENU + 28, 300)
	p.size = Vector2(1280 - LARGURA_MENU - 56, 262)
	add_child(p)
	_paineis["inicio"] = p
	var largura := (p.size.x - 20 * (CARTOES - 1)) / CARTOES
	for i in CARTOES:
		var c = Cartao.new()
		c.position = Vector2(i * (largura + 20), 0)
		c.size = Vector2(largura, 236)
		c.clicado.connect(_ao_clicar_noticia)
		p.add_child(c)
		_cartoes.append(c)
		c.gui_input.connect(_ao_rolar_noticias)
	_pontos = HBoxContainer.new()
	_pontos.position = Vector2(0, 246)
	_pontos.size = Vector2(p.size.x, 10)
	_pontos.alignment = BoxContainer.ALIGNMENT_CENTER
	_pontos.add_theme_constant_override("separation", 8)
	p.add_child(_pontos)


func _montar_notas() -> void:
	var p := PanelContainer.new()
	p.position = Vector2(LARGURA_MENU + 28, 64)
	p.size = Vector2(1280 - LARGURA_MENU - 56, 500)
	var est := Estilo.criar(Color(Tema.cor("abismo"), 0.9), Color(Tema.cor("ouro"), 0.45), 22, 28)
	est.content_margin_top = 22
	est.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", est)
	add_child(p)
	_paineis["notas"] = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := Tema.rotulo(T("notas_titulo"), 34, Tema.fonte_titulo, Tema.cor("ouro"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	var fechar := Button.new()
	fechar.text = T("voltar_inicio")
	fechar.pressed.connect(_abrir_painel.bind("inicio"))
	topo.add_child(fechar)
	_notas = RichTextLabel.new()
	_notas.bbcode_enabled = true
	_notas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_notas.scroll_active = true
	_notas.selection_enabled = true
	_notas.add_theme_constant_override("line_separation", 3)
	_notas.text = T("notas_carregando")
	v.add_child(_notas)


func _montar_config() -> void:
	var p := PanelContainer.new()
	p.size = Vector2(720, 470)
	p.position = Vector2(LARGURA_MENU + (1280 - LARGURA_MENU - 720) * 0.5, 84)
	var est := Estilo.criar(Color(Tema.cor("abismo"), 0.94), Color(Tema.cor("ouro"), 0.45), 22, 32)
	est.content_margin_top = 24
	est.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", est)
	add_child(p)
	_paineis["config"] = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Tema.rotulo(T("config_titulo"), 34, Tema.fonte_titulo, Tema.cor("ouro")))

	v.add_child(Tema.rotulo(T("config_pasta"), 17, Tema.fonte_forte, Tema.cor("texto_fraco")))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	v.add_child(linha)
	_cfg_pasta = LineEdit.new()
	_cfg_pasta.editable = false
	_cfg_pasta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(_cfg_pasta)
	var trocar := Button.new()
	trocar.text = T("config_trocar_pasta")
	trocar.pressed.connect(_escolher_pasta)
	trocar.visible = _instalacao.is_empty()
	linha.add_child(trocar)
	if not _instalacao.is_empty():
		var aviso := Tema.rotulo(T("config_pasta_instalada"), 15, Tema.fonte_texto, Tema.cor("texto_fraco"))
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(aviso)

	var linha_idioma := HBoxContainer.new()
	linha_idioma.add_theme_constant_override("separation", 14)
	v.add_child(linha_idioma)
	var rot_idioma := Tema.rotulo(T("config_idioma"), 17, Tema.fonte_forte, Tema.cor("texto_fraco"))
	rot_idioma.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha_idioma.add_child(rot_idioma)
	var idioma := OptionButton.new()
	for sigla in Textos.idiomas():
		idioma.add_item(Textos.t_em(sigla, "nome_idioma"))
		idioma.set_item_metadata(idioma.item_count - 1, sigla)
		if sigla == Textos.idioma:
			idioma.select(idioma.item_count - 1)
	idioma.custom_minimum_size.x = 200
	idioma.item_selected.connect(_trocar_idioma.bind(idioma))
	linha_idioma.add_child(idioma)

	v.add_child(Tema.rotulo(T("config_ao_jogar"), 17, Tema.fonte_forte, Tema.cor("texto_fraco")))
	_cfg_ao_jogar = OptionButton.new()
	for par in [["minimizar", T("ao_jogar_minimizar")], ["manter", T("ao_jogar_manter")], ["fechar", T("ao_jogar_fechar")]]:
		_cfg_ao_jogar.add_item(par[1])
		_cfg_ao_jogar.set_item_metadata(_cfg_ao_jogar.item_count - 1, par[0])
		if prefs.ler("ao_jogar") == par[0]:
			_cfg_ao_jogar.select(_cfg_ao_jogar.item_count - 1)
	_cfg_ao_jogar.item_selected.connect(func(i): prefs.gravar("ao_jogar", _cfg_ao_jogar.get_item_metadata(i)))
	_cfg_ao_jogar.custom_minimum_size.x = 320
	_cfg_ao_jogar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(_cfg_ao_jogar)

	_cfg_auto = CheckButton.new()
	_cfg_auto.text = T("config_auto")
	_cfg_auto.button_pressed = bool(prefs.ler("atualizar_sozinho"))
	_cfg_auto.toggled.connect(func(on): prefs.gravar("atualizar_sozinho", on))
	_cfg_auto.add_theme_font_size_override("font_size", 18)
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_cfg_auto.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	v.add_child(_cfg_auto)

	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", 10)
	v.add_child(acoes)
	var reparar := Button.new()
	reparar.text = T("config_reparar")
	reparar.pressed.connect(_verificar_e_reparar)
	acoes.add_child(reparar)
	var abrir := Button.new()
	abrir.text = T("config_abrir_pasta")
	abrir.pressed.connect(_abrir_pasta_jogo)
	acoes.add_child(abrir)
	if not _instalacao.is_empty():
		var desinstalar := Button.new()
		desinstalar.text = T("config_desinstalar")
		desinstalar.pressed.connect(_desinstalar)
		acoes.add_child(desinstalar)
	var voltar := Button.new()
	voltar.text = T("voltar")
	voltar.pressed.connect(_abrir_painel.bind("inicio"))
	acoes.add_child(voltar)

	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(espaco)
	_cfg_info = Tema.rotulo("", 15, Tema.fonte_texto, Tema.cor("texto_fraco"))
	_cfg_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_cfg_info)


func _montar_rodape() -> void:
	# coluna da esquerda: edição e pasta
	var esq := VBoxContainer.new()
	esq.position = Vector2(LARGURA_MENU + 28, 606)
	esq.size = Vector2(250, 100)
	esq.add_theme_constant_override("separation", 6)
	add_child(esq)
	esq.add_child(Tema.rotulo(T("edicao"), 14, Tema.fonte_forte, Tema.cor("texto_fraco")))
	_seletor_edicao = OptionButton.new()
	_seletor_edicao.custom_minimum_size = Vector2(250, 38)
	_seletor_edicao.clip_text = true
	_seletor_edicao.item_selected.connect(_ao_trocar_edicao)
	esq.add_child(_seletor_edicao)
	_rotulo_pasta = Tema.rotulo("", 13, Tema.fonte_texto, Color(Tema.cor("texto_fraco"), 0.8))
	_rotulo_pasta.clip_text = true
	_rotulo_pasta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_rotulo_pasta.custom_minimum_size.x = 250
	esq.add_child(_rotulo_pasta)

	# meio: mensagem, barra e situação
	var meio := Control.new()
	meio.position = Vector2(LARGURA_MENU + 306, 604)
	meio.size = Vector2(560, 110)
	add_child(meio)
	_status = Tema.rotulo("", 20, Tema.fonte_forte, Tema.cor("texto"))
	_status.position = Vector2(0, 0)
	_status.size = Vector2(360, 26)
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meio.add_child(_status)
	_detalhe = Tema.rotulo("", 16, Tema.fonte_texto, Tema.cor("texto_fraco"))
	_detalhe.position = Vector2(376, 0)
	_detalhe.size = Vector2(184, 26)
	_detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	meio.add_child(_detalhe)
	_barra = Barra.new()
	_barra.position = Vector2(0, 32)
	_barra.size = Vector2(560, 20)
	meio.add_child(_barra)
	_linhas_status = HBoxContainer.new()
	_linhas_status.position = Vector2(0, 66)
	_linhas_status.size = Vector2(560, 22)
	_linhas_status.add_theme_constant_override("separation", 22)
	meio.add_child(_linhas_status)

	# direita: botão grande e versões
	_botao = BotaoJogar.new()
	_botao.position = Vector2(980, 604)
	_botao.size = Vector2(272, 72)
	_botao.pressed.connect(_ao_clicar_botao)
	add_child(_botao)
	_rodape = Tema.rotulo("", 13, Tema.fonte_texto, Color(Tema.cor("texto_fraco"), 0.75))
	_rodape.position = Vector2(980, 686)
	_rodape.size = Vector2(272, 20)
	_rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_rodape)


## Animação de abertura: a arte desce do escuro e o logo assenta. Uma vez só.
func _entrada() -> void:
	_fundo.modulate.a = 0.0
	_logo.modulate.a = 0.0
	_logo.scale = Vector2(0.94, 0.94)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_fundo, "modulate:a", 1.0, 0.9)
	tw.tween_property(_logo, "modulate:a", 1.0, 0.8).set_delay(0.25)
	tw.tween_property(_logo, "scale", Vector2.ONE, 1.1).set_delay(0.25)
	if bool(Config.valor(cfg, "visual.zoom_lento_no_fundo", true)):
		var z := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		z.tween_property(_fundo, "scale", Vector2(1.06, 1.06), 26.0)
		z.tween_property(_fundo, "scale", Vector2.ONE, 26.0)


func _arrastar_janela(c: Control) -> void:
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			DisplayServer.window_start_drag())


func _minimizar() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)


func _fechar() -> void:
	baixador.cancelar()
	if _delta:
		_delta.cancelado = true
	get_tree().quit()


func _abrir_painel(nome: String) -> void:
	if not _paineis.has(nome):
		nome = "inicio"
	for k in _paineis:
		_paineis[k].visible = k == nome
	_logo.visible = nome == "inicio"
	for it in _itens_menu:
		it.ativo = str(it.item.get("acao", "")) == "painel:" + nome
	if nome == "config":
		_atualizar_info_config()


func _ao_menu(item: Dictionary) -> void:
	var acao := str(item.get("acao", ""))
	if acao.begins_with("painel:"):
		_abrir_painel(acao.substr(7))
	elif acao.begins_with("url:"):
		OS.shell_open(acao.substr(4))
	elif acao == "pasta_jogo":
		_abrir_pasta_jogo()


# ---------------------------------------------------------------- notícias e notas

func _carregar_noticias() -> void:
	var local := Config.ler_json(str(Config.valor(cfg, "noticias.arquivo_local", "res://config/noticias.json")))
	_mostrar_noticias(local.get("noticias", []))
	var url := str(Config.valor(cfg, "noticias.url", ""))
	if url == "" or _args.has("demo"):
		return
	var r: Dictionary = await rede.pedir_json(url)
	if r["ok"] and r["dados"] is Dictionary and r["dados"].get("noticias", []) is Array and r["dados"]["noticias"].size() > 0:
		_mostrar_noticias(r["dados"]["noticias"])


func _mostrar_noticias(lista: Array) -> void:
	_noticias = lista
	_inicio_noticias = 0
	for n in _noticias:
		var img := str(n.get("imagem", ""))
		if img == "" or _imagens.has(img):
			continue
		if img.begins_with("http"):
			_imagens[img] = null
			_baixar_imagem(img)
		else:
			_imagens[img] = _carregar_textura(img)
	_preencher_cartoes()


func _baixar_imagem(url: String) -> void:
	var tex: Texture2D = await rede.pedir_imagem(url)
	_imagens[url] = tex
	_preencher_cartoes()


func _preencher_cartoes() -> void:
	for i in _cartoes.size():
		var c = _cartoes[i]
		if _noticias.is_empty():
			c.visible = false
			continue
		c.visible = i < _noticias.size()
		if not c.visible:
			continue
		var n: Dictionary = _noticias[(_inicio_noticias + i) % _noticias.size()]
		c.mostrar(n, _imagens.get(str(n.get("imagem", ""))))
	for f in _pontos.get_children():
		f.queue_free()
	if _noticias.size() > CARTOES:
		for i in _noticias.size():
			var ponto := ColorRect.new()
			ponto.custom_minimum_size = Vector2(18 if i == _inicio_noticias else 8, 4)
			ponto.color = Tema.cor("ouro") if i == _inicio_noticias else Color(Tema.cor("texto"), 0.3)
			_pontos.add_child(ponto)


func _process(delta: float) -> void:
	# troca as notícias de tempos em tempos (só se houver mais que cabem)
	if _noticias.size() > CARTOES and _paineis.get("inicio") and _paineis["inicio"].visible:
		_relogio_noticias += delta
		var intervalo := float(Config.valor(cfg, "noticias.trocar_a_cada_segundos", 7))
		var mouse_em_cima: bool = _paineis["inicio"].get_global_rect().has_point(get_global_mouse_position())
		if intervalo > 0 and _relogio_noticias >= intervalo and not mouse_em_cima:
			_relogio_noticias = 0.0
			_inicio_noticias = (_inicio_noticias + 1) % _noticias.size()
			var tw := create_tween()
			tw.tween_property(_paineis["inicio"], "modulate:a", 0.0, 0.18)
			tw.tween_callback(_preencher_cartoes)
			tw.tween_property(_paineis["inicio"], "modulate:a", 1.0, 0.25)
	# jogo aberto: volta ao normal quando ele fechar
	if estado == Estado.JOGANDO and _pid > 0 and not OS.is_process_running(_pid):
		print("[launcher] processo do jogo encerrou (PID %d, código %d); conferindo atualização" % [_pid, OS.get_process_exit_code(_pid)])
		_pid = -1
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		# Voltar do jogo não procura atualização na hora. Fica PRONTO e só
		# reverifica pelo relógio, pelo foco depois de 60 segundos ou pelo
		# reparar manual.
		_reverificacao.registrar_jogo_fechado(_agora())
		_definir_estado(Estado.PRONTO, T("tudo_pronto"))


func _ao_clicar_noticia(n: Dictionary) -> void:
	var acao := str(n.get("acao", ""))
	if acao.begins_with("painel:"):
		_abrir_painel(acao.substr(7))
	elif str(n.get("link", "")) != "":
		OS.shell_open(str(n["link"]))


func _carregar_notas() -> void:
	var url := str(Config.valor(cfg, "notas_de_patch.url", ""))
	var md := ""
	if FileAccess.file_exists(url):   # arquivo local (bom para testar)
		md = FileAccess.get_file_as_string(url)
	elif url != "":
		var r: Dictionary = await rede.pedir_texto(url)
		if r["ok"]:
			md = r["texto"]
	if md == "":
		_notas.text = T("notas_sem_internet")
		return
	var cel := Tema.cor("celeste").to_html(false)
	var ouro := Tema.cor("ouro").to_html(false)
	var b := ""
	for s in Versoes.ler_changelog(md, int(Config.valor(cfg, "notas_de_patch.quantas_versoes", 6))):
		b += "[font_size=24][color=#%s]%s[/color][/font_size]\n" % [ouro, Versoes.md_para_bbcode(s["titulo"], cel)]
		b += "[ul bullet=◆]"
		for item in s["itens"]:
			b += Versoes.md_para_bbcode(item, "#" + cel) + "\n"
		b = b.trim_suffix("\n") + "[/ul]\n\n"
	_notas.text = b


# ---------------------------------------------------------------- versões e estados

## Reconferência com o launcher aberto: só nos estados parados, nunca no meio
## de download, instalação, conferência ou partida.
func _agora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _estado_parado() -> bool:
	return estado in [Estado.PRONTO, Estado.ERRO]


func _reverificar_se_parado() -> void:
	if _reverificacao.pode_reverificar_pelo_relogio(_agora(), _estado_parado(), not _args.has("demo")):
		_verificar()


## Voltou para a janela do launcher depois de um tempo: confere na hora, sem
## esperar o relógio (mínimo de 60 s entre procuras para não gastar a API).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN \
			and _reverificacao.pode_reverificar_por_foco(_agora(), _estado_parado(), not _args.has("demo")):
		_verificar()


func _verificar() -> void:
	_reverificacao.registrar_verificacao_iniciada(_agora())
	_definir_estado(Estado.VERIFICANDO, T("procurando"))
	versao_local = Instalacao.versao_instalada(pasta, cfg)
	edicao = Instalacao.edicao_instalada(pasta, cfg) if prefs.ler("edicao") == "" else str(prefs.ler("edicao"))
	var r: Dictionary = await _buscar_release()
	online = r["ok"] and r["dados"] is Dictionary
	release = r["dados"] if online else {}
	_preencher_edicoes()
	if online and AutoAtualizacao.pode_rodar(cfg):
		var url: String = await AutoAtualizacao.verificar(rede, cfg, release)
		if url != "":
			_baixando_launcher = true
			_sha_esperado = str(Versoes.asset(release, str(Config.valor(cfg, "auto_atualizacao_launcher.asset", ""))).get("sha256", ""))
			_baixando_destino = Config.pasta_do_executavel().path_join(Instalacao.PASTA_TEMP).path_join("launcher.zip")
			_definir_estado(Estado.ATUALIZANDO_LAUNCHER, T("atualizando_launcher"))
			baixador.baixar(url, _baixando_destino)
			return
	_decidir_estado(r.get("erro", ""))
	if _args.has("reparar") and estado == Estado.PRONTO:
		_args.erase("reparar")
		_verificar_e_reparar()


## O canal interno fornece os arquivos, mas só a release pública confirma a build.
## O workflow publica atualizacao.json antes da release pública: não consumir
## uma build ainda em publicação (ou cuja publicação falhou).
func _buscar_release() -> Dictionary:
	var repo := str(Config.valor(cfg, "github.repositorio", ""))
	var site := str(Config.valor(cfg, "github.site", "https://github.com"))
	var tag := str(Config.valor(cfg, "github.tag_atualizacao", "atualizacao"))
	if tag == "":
		tag = "atualizacao"  # config antiga vazia não pode desligar o canal interno
	# Sem API do GitHub: o limite sem login (60/hora por IP) derrubava a
	# conferência e o launcher dizia sem conexão. Link direto não tem esse limite.
	var j: Dictionary = await rede.pedir_atualizacao(repo, tag, str(Config.valor(cfg, "github.asset_atualizacao", "atualizacao.json")), site)
	if not j["ok"]:
		return j
	var nomes: Array = [
		str(Config.valor(cfg, "github.asset_atualizacao", "atualizacao.json")),
		str(Config.valor(cfg, "github.asset_manifesto", "manifesto.json")),
		str(Config.valor(cfg, "auto_atualizacao_launcher.asset", "")),
		str(Config.valor(cfg, "auto_atualizacao_launcher.asset_versao", "")),
	]
	for e in Config.valor(cfg, "edicoes", []):
		nomes.append(str(e.get("asset", "")))
		nomes.append(str(e.get("asset_pck", "")))
	var interna := Versoes.montar_release_canal(repo, tag, j["dados"], nomes, site)
	if interna.is_empty():
		return {"ok": false, "codigo": j.get("codigo", 0), "dados": null, "erro": "atualizacao.json sem build"}
	var publica: Dictionary = await rede.tag_publica_mais_nova(repo, site)
	if not publica["ok"]:
		return {"ok": false, "codigo": publica.get("codigo", 0), "dados": null, "erro": str(publica.get("erro", ""))}
	var build_interna := str(interna.get("tag_name", ""))
	var build_publica := str(publica.get("tag", ""))
	if build_interna != build_publica:
		print("[launcher] build interna %s ainda não coincide com o canal público %s; ignorando canal interno" % [build_interna, build_publica])
		return {"ok": false, "codigo": publica.get("codigo", 0), "dados": null, "erro": T("build_publicando", [build_interna])}
	return {"ok": true, "codigo": j.get("codigo", 200), "dados": interna, "erro": ""}


## Edição fantasma (salva de config antiga ou asset que a build não publica) cai
## para a padrão se o zip dela estiver na release, em vez de travar na instalada.
func _fallback_edicao() -> void:
	if release.is_empty():
		return
	if not Versoes.asset(release, _asset_da_edicao(edicao)).is_empty():
		return
	if not Versoes.asset(release, _asset_da_edicao("padrao")).is_empty():
		edicao = "padrao"
		prefs.gravar("edicao", "")
		_preencher_edicoes()


func _decidir_estado(erro_rede := "") -> void:
	_fallback_edicao()
	var instalado := Instalacao.instalado(pasta, cfg)
	if not online:
		if instalado:
			_definir_estado(Estado.PRONTO, T("offline_abrindo"))
		else:
			_definir_estado(Estado.ERRO, T("sem_conexao"))
		_detalhe.text = erro_rede
		return
	var tag := str(release.get("tag_name", ""))
	var nome_asset := _asset_da_edicao(edicao)
	if Versoes.asset(release, nome_asset).is_empty():
		if instalado:
			_definir_estado(Estado.PRONTO, T("edicao_sem_build_instalado", [tag]))
		else:
			_definir_estado(Estado.ERRO, T("edicao_sem_build", [tag]))
		return
	var trocou_edicao := instalado and edicao != Instalacao.edicao_instalada(pasta, cfg)
	if not instalado:
		_definir_estado(Estado.NAO_INSTALADO, T("pronto_para_instalar", [tag]))
	elif Versoes.precisa_atualizar(versao_local, tag) or trocou_edicao:
		_definir_estado(Estado.DESATUALIZADO, T("atualizacao_disponivel", [tag]))
		if bool(prefs.ler("atualizar_sozinho")) and not _args.has("demo"):
			_baixar_jogo()
	else:
		_definir_estado(Estado.PRONTO, T("tudo_pronto"))


func _definir_estado(e: Estado, mensagem: String) -> void:
	estado = e
	_status.text = mensagem
	_status.add_theme_color_override("font_color", Tema.cor("erro") if e == Estado.ERRO else Tema.cor("texto"))
	_detalhe.text = ""
	_botao.disabled = false
	_botao.variante = "ouro"
	_botao.pulsar = false
	_barra.indeterminada = false
	_barra.ativa = false
	match e:
		Estado.VERIFICANDO:
			_botao.texto = T("aguarde")
			_botao.disabled = true
			_barra.indeterminada = true
		Estado.NAO_INSTALADO:
			_botao.texto = T("instalar")
			_botao.pulsar = true
			_barra.valor = 0.0
		Estado.DESATUALIZADO:
			_botao.texto = T("atualizar")
			_botao.pulsar = true
			_barra.valor = 0.0
		Estado.PRONTO:
			_botao.texto = T("jogar")
			_botao.pulsar = true
			_barra.valor = 1.0
		Estado.BAIXANDO, Estado.ATUALIZANDO_LAUNCHER:
			_botao.texto = T("cancelar")
			_botao.variante = "escuro"
			_botao.disabled = e == Estado.ATUALIZANDO_LAUNCHER
			_barra.ativa = true
			_barra.valor = 0.0
		Estado.INSTALANDO, Estado.CONFERINDO:
			_botao.texto = T("aguarde")
			_botao.disabled = true
			_barra.ativa = true
		Estado.JOGANDO:
			_botao.texto = T("em_jogo")
			_botao.disabled = true
			_barra.valor = 1.0
		Estado.ERRO:
			_botao.texto = T("tentar_de_novo")
			_botao.variante = "escuro"
			_barra.valor = 0.0
	_seletor_edicao.disabled = e in [Estado.BAIXANDO, Estado.INSTALANDO, Estado.CONFERINDO, Estado.VERIFICANDO, Estado.ATUALIZANDO_LAUNCHER]
	_atualizar_linhas()


func _atualizar_linhas() -> void:
	for c in _linhas_status.get_children():
		c.queue_free()
	var tag := str(release.get("tag_name", ""))
	var linhas := [
		[Tema.cor("ok") if online else Tema.cor("erro"), T("linha_online") if online else T("linha_offline")],
		[Tema.cor("celeste") if versao_local != "" else Tema.cor("texto_fraco"), T("linha_instalada", [versao_local if versao_local != "" else T("nenhuma")])],
		[Tema.cor("ouro") if tag != "" and tag != versao_local else Tema.cor("texto_fraco"), T("linha_mais_nova", [tag if tag != "" else "?"])],
	]
	for l in linhas:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 7)
		var ponto := ColorRect.new()
		ponto.color = l[0]
		ponto.custom_minimum_size = Vector2(7, 7)
		ponto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ponto)
		h.add_child(Tema.rotulo(l[1], 15, Tema.fonte_texto, Color(Tema.cor("texto"), 0.75)))
		_linhas_status.add_child(h)
	_rotulo_pasta.text = T("pasta_rotulo", [pasta])
	_rotulo_pasta.tooltip_text = pasta
	var v_jogo := versao_local if versao_local != "" else T("nao_instalado")
	_rodape.text = T("rodape", ["%s (%s)" % [ProjectSettings.get_setting("application/config/version", ""), Config.versao_launcher().left(7)], v_jogo])
	_rodape.tooltip_text = T("rodape_dica", [Config.versao_launcher()])


func _preencher_edicoes() -> void:
	_seletor_edicao.clear()
	var escolhida := 0
	for e in Config.valor(cfg, "edicoes", []):
		var nome := Textos.rotulo(e.get("nome", e.get("id", "")))
		var tem := release.is_empty() or not Versoes.asset(release, str(e.get("asset", ""))).is_empty()
		if not tem and e.get("id") != edicao:
			continue
		_seletor_edicao.add_item(nome if tem else T("edicao_indisponivel", [nome]))
		_seletor_edicao.set_item_metadata(_seletor_edicao.item_count - 1, e.get("id"))
		if e.get("id") == edicao:
			escolhida = _seletor_edicao.item_count - 1
	if _seletor_edicao.item_count > 0:
		_seletor_edicao.select(escolhida)


func _ao_trocar_edicao(i: int) -> void:
	edicao = str(_seletor_edicao.get_item_metadata(i))
	prefs.gravar("edicao", edicao)
	_decidir_estado()


func _asset_da_edicao(id: String, chave := "asset") -> String:
	for e in Config.valor(cfg, "edicoes", []):
		if e.get("id") == id:
			return str(e.get(chave, ""))
	return ""


func _ao_clicar_botao() -> void:
	match estado:
		Estado.PRONTO:
			_abrir_jogo()
		Estado.NAO_INSTALADO, Estado.DESATUALIZADO:
			_baixar_jogo()
		Estado.BAIXANDO:
			if _delta:
				_delta.cancelado = true   # a Thread para e _fim_delta arruma a tela
				_botao.disabled = true
				return
			baixador.cancelar()
			_reparando = false
			_decidir_estado()
			_status.text = T("download_cancelado")
		Estado.ERRO:
			_verificar()


# ---------------------------------------------------------------- baixar e instalar

## Atualização tenta primeiro baixar só o que mudou; reparo e instalação nova vão pelo zip.
func _baixar_jogo(reparo := false) -> void:
	if not reparo and _baixar_so_o_que_mudou():
		return
	_baixar_completo(reparo)


## Começa a atualização parcial (nucleo/delta.gd). false = não se aplica, use o zip.
func _baixar_so_o_que_mudou() -> bool:
	if not bool(Config.valor(cfg, "atualizacao_parcial.ativa", true)) or _thread or versao_local == "" \
			or not Instalacao.instalado(pasta, cfg) or edicao != Instalacao.edicao_instalada(pasta, cfg):
		return false
	var pck := Versoes.asset(release, _asset_da_edicao(edicao, "asset_pck"))
	var manifesto := Versoes.asset(release, str(Config.valor(cfg, "github.asset_manifesto", "manifesto.json")))
	if pck.is_empty() or manifesto.is_empty():
		return false   # Release de antes da atualização parcial
	var tag := str(release.get("tag_name", ""))
	var zip := Versoes.asset(release, _asset_da_edicao(edicao))
	_baixando_launcher = false
	_rotulo_download = "baixando"
	_definir_estado(Estado.BAIXANDO, T("procurando_mudancas", [tag]))
	_barra.indeterminada = true
	_delta = Delta.new()
	_delta.progresso_download.connect(_ao_progresso_download)
	_delta.progresso_montagem.connect(_ao_progresso_trabalho)
	_delta.montando.connect(func(): _definir_estado(Estado.INSTALANDO, T("instalando_tag", [tag])))
	_thread = Thread.new()
	_thread.start(_trabalho_delta.bind(_delta, str(manifesto["browser_download_url"]), str(pck["browser_download_url"]), int(zip.get("size", 0)), tag))
	return true


func _trabalho_delta(delta: Delta, url_manifesto: String, url_pck: String, tamanho_zip: int, tag: String) -> void:
	var r := delta.atualizar(url_manifesto, url_pck, tamanho_zip, pasta, cfg, tag)
	call_deferred("_fim_delta", r)


func _fim_delta(r: Dictionary) -> void:
	_thread.wait_to_finish()
	_thread = null
	var cancelou := _delta.cancelado
	_delta = null
	if r["ok"]:
		print("[launcher] atualização parcial: baixou %s" % Versoes.tamanho(r["baixados"]))
		_fim_instalar("")
	elif cancelou:
		_definir_estado(Estado.DESATUALIZADO, T("download_cancelado"))
	elif r.get("fatal", false):
		_fim_instalar(r["motivo"])
	else:
		print("[launcher] atualização parcial não serviu (%s); baixando o jogo completo" % r["motivo"])
		_baixar_completo()


func _baixar_completo(reparo := false) -> void:
	_rotulo_download = "reparando" if reparo else "baixando"
	var a := Versoes.asset(release, _asset_da_edicao(edicao))
	if a.is_empty():
		_definir_estado(Estado.ERRO, T("release_sem_arquivo"))
		return
	_baixando_launcher = false
	_sha_esperado = str(a.get("sha256", ""))
	_baixando_destino = Instalacao.pasta_temp(pasta).path_join(str(a["name"]))
	DirAccess.make_dir_recursive_absolute(pasta)
	_definir_estado(Estado.BAIXANDO, T("baixando_tag", [release.get("tag_name", "")]))
	_detalhe.text = Versoes.tamanho(float(a.get("size", 0)))
	baixador.baixar(str(a["browser_download_url"]), _baixando_destino)


func _ao_progresso_download(baixados: int, total: int, vel: float) -> void:
	if total <= 0:
		_barra.indeterminada = true
		_detalhe.text = "%s  |  %s" % [Versoes.tamanho(baixados), Versoes.velocidade(vel)]
		return
	_barra.indeterminada = false
	_barra.valor = float(baixados) / total
	var faltam := total - baixados
	_status.text = T("atualizando_launcher_faltam" if _baixando_launcher else _rotulo_download, [Versoes.tamanho(faltam)])
	_detalhe.text = T("restantes", [Versoes.velocidade(vel), Versoes.tempo(faltam / max(vel, 1.0))])


func _ao_terminar_download(ok: bool, erro: String) -> void:
	if ok and _sha_esperado != "" and FileAccess.get_sha256(_baixando_destino) != _sha_esperado:
		DirAccess.remove_absolute(_baixando_destino)
		ok = false
		erro = "arquivo baixado não confere com o hash do manifesto, tente de novo"
	_sha_esperado = ""
	if not ok:
		if _baixando_launcher:
			_decidir_estado()   # o launcher velho continua servindo
		else:
			_definir_estado(Estado.ERRO, T("download_falhou", [erro]))
		return
	if _baixando_launcher:
		var e := AutoAtualizacao.trocar_e_reiniciar(_baixando_destino, cfg)
		if e == "":
			get_tree().quit()
		else:
			_decidir_estado()
			_detalhe.text = e
		return
	_definir_estado(Estado.INSTALANDO, T("instalando_tag", [release.get("tag_name", "")]))
	_barra.valor = 0.0
	_thread = Thread.new()
	_thread.start(_trabalho_instalar.bind(_baixando_destino, str(release.get("tag_name", "")), edicao))


func _trabalho_instalar(zip: String, tag: String, ed: String) -> void:
	var erro := Instalacao.instalar_zip(zip, pasta, cfg, tag, ed, _ao_progresso_trabalho)
	call_deferred("_fim_instalar", erro)


func _ao_progresso_trabalho(fracao: float, texto: String) -> void:
	_barra.valor = fracao
	_detalhe.text = texto


func _fim_instalar(erro: String) -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	_reparando = false
	if erro != "":
		_definir_estado(Estado.ERRO, T("nao_instalou", [erro]))
		return
	versao_local = Instalacao.versao_instalada(pasta, cfg)
	prefs.gravar("edicao", "")
	if _instalacao.is_empty():
		prefs.gravar("pasta_portatil", pasta)   # o instalador usa isto para achar o jogo solto
	_conferir_arquivos(false)


# ---------------------------------------------------------------- verificar e reparar

func _verificar_e_reparar() -> void:
	# Manual e sem prazo, mas nunca por cima de outra operação nos arquivos.
	if not _reverificacao.pode_reparar(estado in [Estado.VERIFICANDO, Estado.BAIXANDO, Estado.INSTALANDO, Estado.CONFERINDO, Estado.JOGANDO, Estado.ATUALIZANDO_LAUNCHER]):
		return
	_abrir_painel("inicio")
	if not Instalacao.instalado(pasta, cfg):
		_decidir_estado()
		return
	_conferir_arquivos(true)


## reparar = true: se achar arquivo estragado, baixa e reinstala.
func _conferir_arquivos(reparar: bool) -> void:
	var manifesto := await _obter_manifesto()
	_definir_estado(Estado.CONFERINDO, T("verificando_arquivos"))
	_reparando = reparar
	_thread = Thread.new()
	_thread.start(func():
		var ruins := Instalacao.verificar(pasta, manifesto, _ao_progresso_trabalho)
		call_deferred("_fim_conferir", ruins))


func _obter_manifesto() -> Dictionary:
	var tag := str(release.get("tag_name", ""))
	var a := Versoes.asset(release, str(Config.valor(cfg, "github.asset_manifesto", "manifesto.json")))
	if not a.is_empty() and tag == versao_local:
		var r: Dictionary = await rede.pedir_json(str(a["browser_download_url"]))
		if r["ok"] and r["dados"] is Dictionary:
			return r["dados"]
	var local := Instalacao.manifesto_local(pasta, cfg)
	return local if not local.is_empty() else Instalacao.manifesto_minimo(cfg)


func _fim_conferir(ruins: Array) -> void:
	_thread.wait_to_finish()
	_thread = null
	if ruins.is_empty():
		_decidir_estado()
		if estado == Estado.PRONTO:
			_status.text = T("arquivos_ok")
		return
	if _reparando and online:
		_reparando = false
		_baixar_jogo(true)
		_status.text = T("arquivos_ruins_baixando", [ruins.size()])
	else:
		_definir_estado(Estado.ERRO, T("arquivos_ruins", [ruins.size(), ", ".join(ruins.map(func(x): return str(x).get_file()))]))


# ---------------------------------------------------------------- jogar

func _abrir_jogo() -> void:
	var exe := Instalacao.executavel(pasta, cfg)
	if not FileAccess.file_exists(exe):
		_decidir_estado()
		return
	var args: Array = Config.valor(cfg, "jogo.argumentos", [])
	_pid = OS.create_process(exe, PackedStringArray(args))
	if _pid <= 0:
		_definir_estado(Estado.ERRO, T("windows_nao_abriu"))
		return
	print("[launcher] jogo iniciado (PID %d)" % _pid)
	_definir_estado(Estado.JOGANDO, T("bom_jogo"))
	match str(prefs.ler("ao_jogar")):
		"minimizar":
			_minimizar()
		"fechar":
			get_tree().quit()


## Desinstalar pelo desinstalador do Windows (o caminho vem do instalacao.ini).
func _desinstalar() -> void:
	var exe := str(_instalacao.get("desinstalador", ""))
	if exe == "" or not FileAccess.file_exists(exe):
		_status.text = T("desinstalador_nao_achado")
		return
	OS.create_process(exe, [])
	get_tree().quit()


func _trocar_idioma(i: int, op: OptionButton) -> void:
	prefs.gravar("idioma", str(op.get_item_metadata(i)))
	get_tree().reload_current_scene()


## Instalado de verdade, mas o jogo ainda está solto numa pasta antiga (zip portátil)?
## Pergunta se apaga os arquivos do jogo de lá. Saves ficam em %APPDATA% e não são tocados.
func _oferecer_apagar_pasta_antiga() -> void:
	if _instalacao.is_empty():
		return
	for chave in ["pasta_portatil", "pasta_instalacao"]:
		var antiga := str(prefs.ler(chave))
		if not Instalacao.pasta_antiga_valida(antiga, pasta, cfg):
			continue
		_mostrar_aviso(T("antiga_titulo"), T("antiga_texto", [antiga]), T("antiga_apagar"), T("antiga_manter"),
			func(apagar: bool):
				if apagar:
					Instalacao.apagar_arquivos_antigos(antiga, cfg)
					_status.text = T("antiga_apagada")
				prefs.gravar(chave, ""))
		return


## Caixa de aviso por cima da tela, com dois botões. resposta.call(true) no primeiro.
func _mostrar_aviso(titulo: String, texto: String, sim: String, nao: String, resposta: Callable) -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(Tema.cor("abismo"), 0.7)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var p := PanelContainer.new()
	p.size = Vector2(620, 0)
	var est := Estilo.criar(Color(Tema.cor("abismo"), 0.97), Tema.cor("ouro"), 20, 30)
	est.content_margin_top = 24
	est.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", est)
	fundo.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(Tema.rotulo(titulo, 28, Tema.fonte_titulo, Tema.cor("ouro")))
	var t := Tema.rotulo(texto, 18, Tema.fonte_texto, Tema.cor("texto"))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 560
	v.add_child(t)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	for i in 2:
		var b := Button.new()
		b.text = sim if i == 0 else nao
		b.pressed.connect(func():
			fundo.queue_free()
			resposta.call(i == 0))
		h.add_child(b)
	await get_tree().process_frame
	p.position = (Vector2(1280, 720) - p.size) * 0.5


func _abrir_pasta_jogo() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	OS.shell_open(pasta)


func _escolher_pasta() -> void:
	var d := FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = true
	d.title = T("escolher_pasta")
	d.current_dir = pasta
	d.dir_selected.connect(func(dir):
		pasta = dir
		prefs.gravar("pasta_instalacao", dir)
		_atualizar_info_config()
		_verificar())
	add_child(d)
	d.popup_centered(Vector2i(800, 500))


func _atualizar_info_config() -> void:
	_cfg_pasta.text = pasta
	_cfg_info.text = T("config_info", [ProjectSettings.get_setting("application/config/version", ""), Config.versao_launcher().left(7), ProjectSettings.globalize_path("user://")])


# ---------------------------------------------------------------- utilidades

func _carregar_textura(caminho: String) -> Texture2D:
	if caminho == "":
		return null
	if caminho.begins_with("res://"):
		return load(caminho) if ResourceLoader.exists(caminho) else null
	var img := Image.load_from_file(caminho)
	return ImageTexture.create_from_image(img) if img else null


func _exit_tree() -> void:
	if _delta:
		_delta.cancelado = true
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


## Estados de mentira para ver a tela sem internet (--demo=...).
func _demo(qual: String) -> void:
	online = qual != "erro"
	release = {"tag_name": "build-69", "assets": [{"name": "ArenaOfAscendants-windows.zip", "size": 196867382}]}
	versao_local = "build-68" if qual in ["baixando", "atualizar"] else ("build-69" if qual == "pronto" else "")
	_preencher_edicoes()
	match qual:
		"baixando":
			_definir_estado(Estado.BAIXANDO, T("baixando_tag", ["build-69"]))
			_ao_progresso_download(122683392, 196867382, 8.6 * 1048576.0)
		"pronto":
			_definir_estado(Estado.PRONTO, T("tudo_pronto"))
		"instalar":
			_definir_estado(Estado.NAO_INSTALADO, T("pronto_para_instalar", ["build-69"]))
		"atualizar":
			_definir_estado(Estado.DESATUALIZADO, T("atualizacao_disponivel", ["build-69"]))
		_:
			_definir_estado(Estado.ERRO, T("sem_conexao"))
			_detalhe.text = T("confira_internet")


func _capturar() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_args["captura"])
	get_tree().quit()

func _ao_rolar_noticias(evento: InputEvent) -> void:
	# Scroll manual de lado; a alternancia automatica continua.
	if evento is InputEventMouseButton and evento.pressed:
		var dir := 0
		if evento.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]: dir = 1
		elif evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]: dir = -1
		if dir != 0 and _noticias.size() > 3:
			_inicio_noticias = posmod(_inicio_noticias + dir, _noticias.size())
			_relogio_noticias = 0.0
			_preencher_cartoes()
			accept_event()
