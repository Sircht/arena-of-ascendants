extends Control
# JANELA DA FERRAMENTA ADMIN: gera lotes de códigos, mostra o estado de cada um, revoga e salva o
# arquivo para distribuir. Os prêmios saem dos dados do jogo (Coleção, Mercado e ouro).
# Abra por ferramentas/codigos_promocionais.bat. Guia: docs/CODIGOS_PROMOCIONAIS.md.

const COL := preload("res://nucleo/colecao.gd")
const PAINEL := preload("res://interface/hub/painel_codigo.gd")     # nomes dos prêmios, iguais aos do jogo
const SERVIDOR := preload("res://ferramentas/codigos_admin/servidor.gd")
const ESTADOS := {"nao_usado": "Não usado", "usado": "Usado", "expirado": "Expirado", "revogado": "Revogado"}

var srv := SERVIDOR.new()
var novos: Array = []            # códigos recém-gerados, até salvar o arquivo
var novos_info := {}
var _confirmado := Callable()

var chave := LineEdit.new()
var status := Label.new()
var nome := LineEdit.new()
var mensagem := LineEdit.new()
var ouro := SpinBox.new()
var busca := LineEdit.new()
var itens := Tree.new()
var resumo := Label.new()
var quantidade := SpinBox.new()
var dias := SpinBox.new()
var bt_gerar := Button.new()
var bt_salvar := Button.new()
var lotes := Tree.new()
var codigos := Tree.new()
var bt_rev_codigo := Button.new()
var bt_rev_lote := Button.new()
var arquivo := FileDialog.new()
var pergunta := ConfirmationDialog.new()


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(srv)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color("0b1330")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	theme = _tema()
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 18)
	add_child(margem)
	var tudo := _caixa(VBoxContainer.new(), margem, 12)
	_titulo("Códigos promocionais", tudo, 24)
	var topo := _caixa(HBoxContainer.new(), tudo, 8)
	chave.secret = true
	chave.placeholder_text = "Chave secreta do Supabase (fica só na memória desta janela)"
	chave.text = srv.chave
	chave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chave.text_submitted.connect(func(_t): conectar())
	topo.add_child(chave)
	_botao("Conectar", topo, conectar)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tudo.add_child(status)
	var colunas := _caixa(HBoxContainer.new(), tudo, 18)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_montar_novo(_caixa(VBoxContainer.new(), colunas, 8))
	_montar_lotes(_caixa(VBoxContainer.new(), colunas, 8))
	arquivo.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	arquivo.access = FileDialog.ACCESS_FILESYSTEM
	arquivo.use_native_dialog = true
	arquivo.filters = PackedStringArray(["*.csv ; Planilha CSV"])
	arquivo.file_selected.connect(salvar)
	add_child(arquivo)
	pergunta.cancel_button_text = "Voltar"
	pergunta.confirmed.connect(func(): _confirmado.call())
	add_child(pergunta)
	get_tree().auto_accept_quit = false
	_atualizar_botoes()
	if srv.chave != "":
		conectar()


# ---------------------------------------------------------------- montagem
func _tema() -> Theme:
	var t := Theme.new()
	var cores := {"normal": Color("22356f"), "hover": Color("2f4a96"), "pressed": Color("1a2958"), "disabled": Color("151d3c")}
	for estado in cores:
		t.set_stylebox(estado, "Button", _fundo(cores[estado]))
	t.set_stylebox("normal", "LineEdit", _fundo(Color("18234a")))
	t.set_stylebox("panel", "Tree", _fundo(Color("18234a")))
	t.set_color("font_color", "Tree", Color("dde3f2"))
	# caixinha vazia clara, para dar para ver no fundo escuro
	var vazia := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	vazia.fill(Color("98a5c8"))
	vazia.fill_rect(Rect2i(2, 2, 12, 12), Color("0b1330"))
	t.set_icon("unchecked", "Tree", ImageTexture.create_from_image(vazia))
	return t

func _fundo(cor: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(4)
	s.set_content_margin_all(6)
	return s

func _caixa(c: BoxContainer, pai: Node, espaco: int) -> BoxContainer:
	c.add_theme_constant_override("separation", espaco)
	pai.add_child(c)
	return c

func _titulo(t: String, pai: Node, tam := 17) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color("ffdf94"))
	pai.add_child(l)

func _botao(t: String, pai: Node, acao: Callable, b := Button.new()) -> void:
	b.text = t
	b.pressed.connect(acao)
	pai.add_child(b)

func _campo(rotulo: String, pai: Node, c: Control) -> void:
	var h := _caixa(HBoxContainer.new(), pai, 8)
	var l := Label.new()
	l.text = rotulo
	l.custom_minimum_size.x = 120
	h.add_child(l)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)

func _numero(s: SpinBox, minimo: int, maximo: int, valor: int, sufixo: String) -> void:
	s.min_value = minimo
	s.max_value = maximo
	s.value = valor
	s.suffix = sufixo


func _montar_novo(v: BoxContainer) -> void:
	v.custom_minimum_size.x = 430
	_titulo("Novo lote", v)
	nome.max_length = 60
	nome.placeholder_text = "Nome do lote ou campanha"
	_campo("Lote", v, nome)
	mensagem.max_length = 200
	mensagem.placeholder_text = "Um presente do adm para você!"
	_campo("Mensagem", v, mensagem)
	_numero(quantidade, 1, 1000, 10, "códigos")
	_campo("Quantidade", v, quantidade)
	_numero(dias, 0, 730, 30, "dias (0 = sem prazo)")
	_campo("Validade", v, dias)
	_numero(ouro, 0, 100000, 0, "de Prata")
	ouro.value_changed.connect(func(_x): _resumir())
	_campo("Prata", v, ouro)
	busca.placeholder_text = "Procurar item do jogo..."
	busca.text_changed.connect(_filtrar)
	_campo("Itens", v, busca)
	itens.hide_root = true
	itens.size_flags_vertical = Control.SIZE_EXPAND_FILL
	itens.custom_minimum_size.y = 180
	itens.item_edited.connect(_marcou)
	v.add_child(itens)
	_listar_itens()
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(resumo)
	_botao("Gerar códigos", v, gerar, bt_gerar)
	_botao("Salvar arquivo com os códigos", v, _escolher_arquivo, bt_salvar)
	_resumir()


func _montar_lotes(v: BoxContainer) -> void:
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo("Lotes", v)
	_tabela(lotes, ["Lote", "Prêmio", "Validade", "Não usados", "Usados", "Expirados", "Revogados"], [4, 6, 3, 3, 2, 3, 3])
	lotes.item_selected.connect(abrir_lote)
	v.add_child(lotes)
	_titulo("Códigos do lote", v)
	_tabela(codigos, ["Número", "Estado", "Conta", "Usado em"], [1, 2, 3, 3])
	codigos.item_selected.connect(_atualizar_botoes)
	v.add_child(codigos)
	var h := _caixa(HBoxContainer.new(), v, 8)
	_botao("Atualizar", h, atualizar)
	_botao("Revogar código", h, func(): _perguntar("Revogar o código nº %d? Ele deixa de valer." % int(codigos.get_selected().get_metadata(0)), revogar.bind(false)), bt_rev_codigo)
	_botao("Revogar lote", h, func(): _perguntar("Revogar todos os códigos não usados deste lote?", revogar.bind(true)), bt_rev_lote)


func _tabela(t: Tree, nomes: Array, pesos: Array) -> void:
	t.columns = nomes.size()
	t.hide_root = true
	t.select_mode = Tree.SELECT_ROW
	t.column_titles_visible = true
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in range(nomes.size()):
		t.set_column_clip_content(i, true)
		t.set_column_title(i, nomes[i])
		t.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_LEFT)
		t.set_column_expand_ratio(i, pesos[i])
		if nomes[i] in ["Lote", "Prêmio", "Validade"]:
			t.set_column_custom_minimum_width(i, 110)


# ---------------------------------------------------------------- prêmio
# tudo que existe no jogo e pode ser dado: skins, pacotes, títulos, imagens de perfil e Mercado.
# As skins avulsas (Arauto da Fênix, Guardiã Lunar, Reflexo da Loucura) entram no grupo Skins,
# que é o presente que o adm gera código para entregar.
func _listar_itens() -> void:
	var raiz := itens.create_item()
	var por_tipo := {"titulo": "Títulos", "icone": "Imagens de perfil"}
	var grupos := {"Skins": COL.itens_skins_avulsas(), "Pacote Alpha": COL.itens_alpha(),
		"Pacote Beta": COL.itens_beta(), "Molduras": COL.itens_molduras_novas()}
	for tipo in por_tipo:
		grupos[por_tipo[tipo]] = (COL.catalogo() + COL.avatares_exclusivos()).filter(func(x): return x["tipo"] == tipo)
	grupos["Mercado"] = JSON.parse_string(FileAccess.get_file_as_string("res://data/loja.json"))["itens"]
	for g in grupos:
		var no := _marcavel(raiz, g)
		no.collapsed = true
		for it in grupos[g]:
			var f := _marcavel(no, str(it["nome"]))
			f.set_metadata(0, {"id": str(it["id"]), "campo": "mercado" if g == "Mercado" else "colecao"})


func _marcavel(pai: TreeItem, t: String) -> TreeItem:
	var i := itens.create_item(pai)
	i.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
	i.set_editable(0, true)
	i.set_text(0, t)
	return i


# marcar o grupo marca os itens dele
func _marcou() -> void:
	var i := itens.get_edited()
	for f in i.get_children():
		f.set_checked(0, i.is_checked(0))
	if i.get_parent() != itens.get_root():
		i.get_parent().set_checked(0, i.get_parent().get_children().all(func(x): return x.is_checked(0)))
	_resumir()


func _filtrar(t: String) -> void:
	var q := COL._normalizar(t.strip_edges())
	for g in itens.get_root().get_children():
		for f in g.get_children():
			f.visible = q == "" or q in COL._normalizar(f.get_text(0))
		g.visible = g.get_children().any(func(x): return x.visible)
		g.collapsed = q == ""


func premio() -> Dictionary:
	var r := {}
	if ouro.value > 0:
		r["ouro"] = int(ouro.value)
	if mensagem.text.strip_edges() != "":
		r["mensagem"] = mensagem.text.strip_edges()
	for g in itens.get_root().get_children():
		for f in g.get_children():
			if f.is_checked(0):
				var m: Dictionary = f.get_metadata(0)
				r[m["campo"]] = r.get(m["campo"], []) + [m["id"]]
	return r


func _nomes(r: Dictionary) -> String:
	var n: Array = PAINEL.premios(r).map(func(x): return x["nome"])
	return ", ".join(n) if n.size() <= 6 else ", ".join(n.slice(0, 5)) + " e mais %d" % (n.size() - 5)


func _resumir() -> void:
	var p := premio()
	var sem_premio: bool = not p.has("ouro") and not p.has("colecao") and not p.has("mercado")
	resumo.text = "Escolha o prêmio de cada código." if sem_premio else "Cada código dá: " + _nomes(p)


# ---------------------------------------------------------------- ações
func _dizer(t: String, bom := true) -> void:
	status.text = t
	status.add_theme_color_override("font_color", Color("93dc6b") if bom else Color("f0736a"))
	_atualizar_botoes()


func _atualizar_botoes() -> void:
	bt_salvar.visible = not novos.is_empty()
	bt_gerar.disabled = not novos.is_empty()        # um lote por vez: primeiro salva o que já saiu
	bt_rev_lote.disabled = lotes.get_selected() == null
	bt_rev_codigo.disabled = codigos.get_selected() == null


func _perguntar(t: String, acao: Callable) -> void:
	pergunta.dialog_text = t
	_confirmado = acao
	pergunta.popup_centered()


func conectar() -> void:
	srv.chave = chave.text.strip_edges()
	if await atualizar():
		_dizer("Conectado.")


func atualizar() -> bool:
	var r: Dictionary = await srv.lotes()
	if r["erro"] != "":
		_dizer(r["erro"], false)
		return false
	lotes.clear()
	codigos.clear()
	var raiz := lotes.create_item()
	for l in r["dados"]:
		var i := lotes.create_item(raiz)
		i.set_metadata(0, str(l["lote"]))
		var textos := [str(l["nome"]), _nomes(l["recompensa"]), _data(l["expira_em"]) if l["expira_em"] != null else "Sem prazo",
			str(int(l["nao_usado"])), str(int(l["usado"])), str(int(l["expirado"])), str(int(l["revogado"]))]
		for c in range(textos.size()):
			i.set_text(c, textos[c])
			i.set_tooltip_text(c, textos[c])
	_atualizar_botoes()
	return true


func abrir_lote() -> void:
	var lote := str(lotes.get_selected().get_metadata(0))
	var r: Dictionary = await srv.listar(lote)
	if r["erro"] != "":
		_dizer(r["erro"], false)
		return
	codigos.clear()
	var raiz := codigos.create_item()
	for c in r["dados"]:
		var i := codigos.create_item(raiz)
		i.set_metadata(0, int(c["numero"]))
		i.set_text(0, str(int(c["numero"])))
		i.set_text(1, ESTADOS.get(str(c["estado"]), str(c["estado"])))
		i.set_text(2, str(c["conta"]) if c["conta"] != null else "")
		i.set_text(3, _data(c["usado_em"]) if c["usado_em"] != null else "")
	_atualizar_botoes()


func gerar() -> void:
	var p := premio()
	if nome.text.strip_edges() == "" or not (p.has("ouro") or p.has("colecao") or p.has("mercado")):
		_dizer("Dê um nome ao lote e escolha pelo menos um prêmio.", false)
		return
	var expira: Variant = null
	if dias.value > 0:
		expira = Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) + int(dias.value) * 86400) + "Z"
	bt_gerar.disabled = true
	var r: Dictionary = await srv.gerar(nome.text.strip_edges(), p, int(quantidade.value), expira)
	if r["erro"] != "":
		_dizer(r["erro"], false)
		return
	novos = r["dados"]["codigos"]
	novos_info = {"nome": nome.text.strip_edges(), "premio": _nomes(p), "validade": _data(expira) if expira != null else "sem prazo"}
	nome.text = ""
	mensagem.text = ""
	await atualizar()
	_dizer("%d códigos gerados. Salve o arquivo agora: o banco não guarda o texto e eles não aparecem de novo." % novos.size())


func _escolher_arquivo() -> void:
	arquivo.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	arquivo.current_file = "codigos-" + str(novos_info["nome"]).validate_filename().replace(" ", "-") + ".csv"
	arquivo.popup_centered(Vector2i(800, 560))


## Grava o arquivo uma única vez e esquece os códigos.
func salvar(caminho: String) -> bool:
	if caminho.simplify_path().to_lower().begins_with(ProjectSettings.globalize_path("res://").simplify_path().to_lower()):
		_dizer("Salve fora da pasta do jogo, para os códigos não irem parar no repositório.", false)
		return false
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		_dizer("Não deu para gravar nesse lugar. Escolha outra pasta.", false)
		return false
	var foi := f.store_string(String.chr(0xFEFF))        # para o Excel abrir com os acentos certos
	foi = f.store_csv_line(PackedStringArray(["numero", "codigo", "lote", "premio", "validade"]), ";") and foi
	for c in novos:
		foi = f.store_csv_line(PackedStringArray([str(int(c["numero"])), c["codigo"], novos_info["nome"], novos_info["premio"], novos_info["validade"]]), ";") and foi
	f.flush()
	foi = foi and f.get_error() == OK
	f.close()
	if not foi:
		_dizer("O arquivo não gravou inteiro. Tente em outra pasta.", false)
		return false
	novos = []
	_dizer("Arquivo salvo em %s." % caminho)
	return true


func revogar(lote_todo: bool) -> void:
	var numero: Variant = null if lote_todo else codigos.get_selected().get_metadata(0)
	var r: Dictionary = await srv.revogar(str(lotes.get_selected().get_metadata(0)), numero)
	if r["erro"] != "":
		_dizer(r["erro"], false)
		return
	await atualizar()
	var n := int(r["dados"])
	_dizer("%d código(s) revogado(s)." % n if n > 0 else "Nada para revogar: já estava usado ou revogado.", n > 0)


static func _data(iso: String) -> String:
	var p := iso.left(10).split("-")
	return "%s/%s/%s" % [p[2], p[1], p[0]] if p.size() == 3 else iso


func _notification(o: int) -> void:
	if o != NOTIFICATION_WM_CLOSE_REQUEST:
		return
	if novos.is_empty():
		get_tree().quit()
	else:
		_perguntar("Há %d códigos que ainda não foram salvos. Se fechar agora, eles se perdem. Fechar mesmo assim?" % novos.size(), get_tree().quit)
