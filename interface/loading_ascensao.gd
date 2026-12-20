extends CanvasLayer
# Tela de carregamento do Ascension. Progresso é etapa real concluída,
# nunca percentual inventado. Bloqueia mouse e teclado até liberar.

signal voltar

const IDIOMA := preload("res://interface/idioma.gd")
var etapa := "Preparando a arena"
var concluidas := 0
var total := 7
var erro := ""
var _t := 0.0
var _desenho: Node2D
var _botao: Button
var lutadores = []

func _ready() -> void:	
	layer = 90
	var fundo := ColorRect.new()
	fundo.color = Color(0.025, 0.03, 0.07, 1.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fundo)
	_desenho = Node2D.new()
	_desenho.set_script(preload("res://interface/loading_ascensao_desenho.gd"))
	add_child(_desenho)
	var cfg = Engine.get_meta("arena3d_partida", {}) if Engine.has_meta("arena3d_partida") else {}
	var nomes = Array(cfg.get("bot_names", []))
	var foes = Array(cfg.get("foe_cls", []))
	var diffs = ["FACIL", "NORMAL", "DIFICIL", "MESTRE"]
	lutadores = [{"nome": str(cfg.get("acc_name", "VOCE")), "cls": str(cfg.get("my_cls", "arc")), "titulo": str(cfg.get("acc_title", ""))}]
	for i in foes.size():
		var nome_bot = str(nomes[nomes.size() - 1 - i]) if i < nomes.size() else "Bot %d" % (i + 1)
		lutadores.append({"nome": nome_bot, "cls": str(foes[i]), "titulo": "BOT " + diffs[clampi(int(cfg.get("diff", 1)), 0, 3)]})
	_desenho.set("lutadores", lutadores)
	_botao = Button.new()
	_botao.text = "VOLTAR"
	_botao.custom_minimum_size = Vector2(180, 42)
	_botao.visible = false
	_botao.pressed.connect(func() -> void: voltar.emit())
	add_child(_botao)
	_posicionar_botao()
	get_viewport().size_changed.connect(_posicionar_botao)

func _posicionar_botao() -> void:
	if _botao == null:
		return
	var vs := get_viewport().get_visible_rect().size
	_botao.position = Vector2(vs.x * 0.5 - 90.0, vs.y * 0.90)

func _process(dt: float) -> void:
	_t += dt
	if _desenho != null:
		_desenho.set("tempo", _t)
		_desenho.set("etapa", IDIOMA.t(etapa))
		_desenho.set("concluidas", concluidas)
		_desenho.set("total", total)
		_desenho.set("erro", IDIOMA.t(erro))
		_desenho.queue_redraw()

func definir(nova_etapa: String, feitas: int, total_etapas: int) -> void:
	etapa = nova_etapa
	concluidas = feitas
	total = maxi(1, total_etapas)

func mostrar_erro(mensagem: String) -> void:
	erro = mensagem
	etapa = "Não foi possível entrar"
	_botao.visible = true

func _unhandled_input(event: InputEvent) -> void:
	# Durante o loading nenhum comando chega à partida.
	get_viewport().set_input_as_handled()
