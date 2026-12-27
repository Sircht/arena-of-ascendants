extends RefCounted
# CAMPOS DE TEXTO DO HUB (pesquisas, código de resgate e nome de amigo). Um lugar só cria,
# posiciona, mostra e esconde. A moldura é desenhada por componentes.gd -> campo().
# As teclas do hub só valem quando nenhum campo está com o foco (com_foco).

const E := preload("res://interface/hub/estilo.gd")
const TX := preload("res://interface/hub/textos.gd")

const LIMITES := {"guild_nome": 24, "guild_tag": 5, "guild_convite": 16}     # letras por campo; os outros, 40
const CHAVE := "campo_hub_"
static var _mostrados := {}      # nome -> quadro em que a aba pediu o campo


static func de(g, nome: String) -> LineEdit:
	var chave := CHAVE + nome
	if g.city.has(chave) and is_instance_valid(g.city[chave]):
		return g.city[chave]
	var le := LineEdit.new()
	for k in ["normal", "focus", "read_only"]:
		le.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	le.add_theme_font_override("font", E.corpo())
	le.add_theme_font_size_override("font_size", E.T_CORPO)
	le.add_theme_color_override("font_color", E.MARFIM)
	le.add_theme_color_override("caret_color", E.OURO_CLARO)
	le.add_theme_color_override("selection_color", Color(E.AZUL_TOPO, 0.8))
	le.add_theme_color_override("font_placeholder_color", Color(E.APAGADO, 0.85))
	le.add_theme_color_override("clear_button_color", E.OURO)
	le.add_theme_color_override("clear_button_color_pressed", E.OURO_CLARO)
	le.max_length = int(LIMITES.get(nome, 40))
	le.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	le.clear_button_enabled = true
	le.visible = false
	le.text_submitted.connect(func(_t): _enter(g, nome))
	if g.ui_layer != null:
		g.ui_layer.add_child(le)
	else:
		g.add_child(le)
	g.city[chave] = le
	return le


# Enter confirma onde há o que confirmar e solta o campo
static func _enter(g, nome: String) -> void:
	de(g, nome).release_focus()
	if nome == "amigo":
		g.UIH.AMIGOS.adicionar(g)
	elif nome == "codigo":
		g.UIH.CODIGO.resgatar(g)
	elif nome == "guild_convite":
		g.UIH.GUILD.convidar(g)
	elif nome in ["guild_nome", "guild_tag"]:
		g.UIH.GUILD.criar(g)


static func texto(g, nome: String) -> String:
	var chave := CHAVE + nome
	return str(g.city[chave].text).strip_edges() if g.city.has(chave) and is_instance_valid(g.city[chave]) else ""


static func limpar(g, nome: String) -> void:
	de(g, nome).text = ""


# chamado pela aba enquanto desenha: o campo aparece em "r" só nos quadros em que é pedido
static func mostrar(g, nome: String, r: Rect2) -> LineEdit:
	var le := de(g, nome)
	le.placeholder_text = g.UI.IDIOMA.t(TX.t("campos." + nome))
	le.position = r.position + Vector2(26, 0)   # a lupa fica à esquerda
	le.size = Vector2(r.size.x - 30, r.size.y)
	_mostrados[nome] = Engine.get_process_frames()
	return le


# uma janela abriu por cima da aba: os campos da aba somem (a janela pede os dela depois)
static func cobrir() -> void:
	for nome in _mostrados:
		_mostrados[nome] = -10


# chamado a cada quadro pelo main.gd, antes do desenho
static func sincronizar(g) -> void:
	var livre: bool = g.state == "hub" and not g.lan_open and not g.hadm_open and not g.pause_open and not g.logout_confirm and not g.admin_console_aberto
	for nome in _mostrados:
		var le := de(g, nome)
		var ver: bool = livre and Engine.get_process_frames() - int(_mostrados[nome]) <= 1
		if le.visible != ver:
			le.visible = ver
			if not ver:
				le.release_focus()


static func com_foco(g) -> bool:
	return foco_em(g) != ""


static func foco_em(g) -> String:
	for nome in _mostrados:
		var chave: String = CHAVE + nome
		if g.city.has(chave) and is_instance_valid(g.city[chave]) and g.city[chave].has_focus():
			return nome
	return ""


static func soltar(g) -> void:
	for nome in _mostrados:
		de(g, nome).release_focus()
