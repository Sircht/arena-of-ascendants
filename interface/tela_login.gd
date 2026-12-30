extends Control
# Tela de login nova (estandarte azul, controles iguais ao Albion, em PT e EN).
#
# TUDO MODULAR, NADA GRUDADO:
# - Cada peça é um PNG separado em assets/interface/login/ (fundo, estandarte, logo, mascote, campo,
#   botões, checks, ícones, bandeiras, logo do estúdio). Trocar a imagem = salvar por cima com o mesmo nome.
# - Posição e tamanho de cada peça: data/login_layout.json (pixels de uma tela 1920x1080).
# - Todos os textos, em português e inglês: data/textos_login.json.
# - Passar o mouse / apertar / desativado: brilho e escala sobre o mesmo PNG (números em
#   login_layout.json -> "estados_botao").
# Guia para trocar peças: assets/interface/login/COMO-TROCAR.md
#
# QUEM FAZ O QUÊ:
# - As contas (e-mail, senha com hash, lembrar, entrar automático) são de nucleo/accounts.gd.
# - Esta tela só mostra, lê o que foi digitado e chama as funções da conta.
# - Quando o login dá certo, chama ao_entrar(nome_da_conta) (no jogo: main.gd -> entrar_conta).

const ARQ_LAYOUT := "res://data/login_layout.json"
const ARQ_TEXTOS := "res://data/textos_login.json"
const ARQ_VERSAO := "res://data/versao.json"  # fonte única da versão do canto do login
const REF := Vector2(1920.0, 1080.0)   # tamanho de tela em que os números do layout foram medidos
const ACC := preload("res://nucleo/accounts.gd")
const SESSAO := preload("res://nucleo/sessao_login.gd")

var g                       # o jogo (main.gd): settings, sfx, configurações
var contas                  # nucleo/accounts.gd (o teste usa um arquivo de contas só dele)
var ao_entrar: Callable     # chamado com o nome da conta quando o login dá certo

var L := {}                 # data/login_layout.json
var T := {}                 # data/textos_login.json
var modo := "login"         # login | criar | esqueci | vincular
var lembrar := false
var automatico := false
var mostrar_senha := false  # olhinho
var msg := ""               # mensagem já traduzida
var msg_cor := "erro"       # erro | sucesso | info
var pendente := ""          # conta antiga que acabou de entrar e vai vincular o e-mail
var aguardando := false     # esperando o Supabase responder (botão travado)
var online_permitido := true  # teste da tela local desliga: sem rede, fluxo local determinístico
var auto_t := 0.0           # contagem do "Entrar automaticamente" (0 = parado)
var auto_nome := ""
var voltar_t := 0.0         # janela para o segundo clique em voltar (fecha o jogo)

var k := 1.0                # escala: tela real / 1920x1080
var base := Vector2.ZERO    # onde o quadro 1920x1080 começa na tela real
var campos: Array = []      # [{id, tipo, le: LineEdit}]
var alvos := {}             # id -> Rect2 clicável (refeito a cada desenho)
var hover := ""
var apertado := ""
var _tex := {}
var _fonte := {}
var versao_texto := ""  # vinda de data/versao.json, nunca fixa no código


# ---------------------------------------------------------------- montar
func _init(jogo = null, arquivo_contas = null) -> void:
	g = jogo
	contas = arquivo_contas
	if contas == null and g != null:
		contas = g.accounts
	if g != null and g.has_method("entrar_conta"):
		ao_entrar = g.entrar_conta
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# peças grandes desenhadas menores: filtro suave com mipmaps (o jogo usa pixel art no resto)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	carregar_dados()


func carregar_dados() -> void:
	L = _ler_json(ARQ_LAYOUT)
	T = _ler_json(ARQ_TEXTOS)
	versao_texto = _ler_versao()
	_tex.clear()


# Versão do canto inferior esquerdo: fonte única em data/versao.json.
# A Release injeta "build" na hora de exportar. Se o arquivo falhar,
# mostra a última versão conhecida (a do projeto) sem quebrar o login.
static func _ler_versao() -> String:
	var d := _ler_json(ARQ_VERSAO)
	var v := str(d.get("versao", "")).strip_edges()
	if v == "":
		v = str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()
	if v == "":
		return ""
	if not v.begins_with("v"):
		v = "v" + v
	var build := str(d.get("build", "")).strip_edges()
	if build != "":
		v += " (" + build + ")"
	return v


static func _ler_json(p: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(p)) != OK or not (j.data is Dictionary):
		push_warning("tela_login: não abriu " + p)
		return {}
	return j.data


func _ready() -> void:
	resized.connect(_posicionar_campos)
	mudar_modo("login")


# abre a tela já preenchida (conta lembrada ou a última usada)
func abrir() -> void:
	pendente = ""
	auto_t = 0.0
	msg = ""
	mudar_modo("login")
	var rem: String = contas.remembered_user() if contas != null else ""
	var conta: String = rem if rem != "" else (str(contas.last_user) if contas != null else "")
	lembrar = rem != ""
	automatico = lembrar and contas.auto_login_on()
	var em: String = contas.email_of(conta) if conta != "" else ""
	_set_campo("email", em if em != "" else conta)
	_atualizar_dicas()
	_focar_primeiro_vazio()


# começa a contagem do "Entrar automaticamente" (ESC ou voltar cancela)
func iniciar_auto(n: String) -> void:
	if not SESSAO.registrar_disparo_auto():
		return
	auto_nome = n
	auto_t = float(L.get("entrar_automatico_espera_s", 1.5))
	_msg(tx("entrando_auto"), "info")


# ---------------------------------------------------------------- textos (data/textos_login.json)
func idioma() -> String:
	var lang := "pt"
	if g != null:
		lang = str(g.settings.get("idioma", "pt"))
	return lang if T.has(lang) else "pt"


func tx(chave: String) -> String:
	var d: Dictionary = T.get(idioma(), {})
	if d.has(chave):
		return str(d[chave])
	return str(T.get("pt", {}).get(chave, chave))


func erro_tx(codigo: String, espera: int = 0) -> String:
	var d: Dictionary = T.get(idioma(), {}).get("erros", {})
	var s := str(d.get(codigo, T.get("pt", {}).get("erros", {}).get(codigo, codigo)))
	return s % espera if "%d" in s else s


func _msg(s: String, cor: String) -> void:
	msg = s
	msg_cor = cor


# ---------------------------------------------------------------- modos e campos
# campos de cada modo: [id, tipo (ícone), chave do texto de dica]
func _campos_do_modo(m: String) -> Array:
	match m:
		"criar":
			return [["email", "email", "email"], ["nome", "nome", "nome"], ["senha", "senha", "senha"], ["senha2", "senha", "confirmar_senha"]]
		"esqueci":
			if _online() != null:
				return [["email", "email", "email"]]
			return [["email", "email", "email"], ["senha", "senha", "nova_senha"], ["senha2", "senha", "confirmar_senha"]]
		"vincular":
			return [["email", "email", "email"]]
	return [["email", "email", "email"], ["senha", "senha", "senha"]]


func mudar_modo(m: String) -> void:
	var email_antes := campo("email")
	modo = m
	mostrar_senha = false
	voltar_t = 0.0
	for c in campos:
		remove_child(c["le"])
		c["le"].queue_free()
	campos.clear()
	for def in _campos_do_modo(m):
		var le := LineEdit.new()
		le.name = "campo_" + def[0]
		le.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		le.max_length = 80 if def[0] == "email" else (16 if def[0] == "nome" else 32)
		le.secret = def[1] == "senha"
		le.context_menu_enabled = def[1] != "senha"
		le.select_all_on_focus = false
		var vazio := StyleBoxEmpty.new()
		for st in ["normal", "focus", "read_only"]:
			le.add_theme_stylebox_override(st, vazio)
		le.text_changed.connect(_ao_digitar.bind(def[0]))
		le.text_submitted.connect(func(_t): enviar())
		add_child(le)
		campos.append({"id": def[0], "tipo": def[1], "dica": def[2], "le": le})
	# TAB passa para o próximo campo
	for i in campos.size():
		var a: LineEdit = campos[i]["le"]
		var b: LineEdit = campos[(i + 1) % campos.size()]["le"]
		a.focus_next = NodePath("../" + String(b.name))
		a.focus_neighbor_bottom = a.focus_next
	if m == "vincular" or m == "esqueci" or m == "criar":
		_set_campo("email", "" if m == "vincular" else email_antes)
	else:
		_set_campo("email", email_antes)
	if m == "vincular":
		_msg(tx("info_vincular") % pendente, "info")
	elif m != "login":
		_msg(tx("info_esqueci_online" if m == "esqueci" and _online() != null else "info_" + m), "info")
	_posicionar_campos()
	_atualizar_dicas()
	queue_redraw()


func campo(id: String) -> String:
	for c in campos:
		if c["id"] == id:
			return str(c["le"].text)
	return ""


func _le(id: String) -> LineEdit:
	for c in campos:
		if c["id"] == id:
			return c["le"]
	return null


func _set_campo(id: String, v: String) -> void:
	var le := _le(id)
	if le != null:
		le.text = v
		le.caret_column = v.length()


func _ao_digitar(t: String, id: String) -> void:
	if id == "email":
		var limpo := t.strip_edges()
		if limpo != t:
			_set_campo("email", limpo)
		_atualizar_dicas()
	if auto_t <= 0.0 and modo == "login":
		msg = ""


func _focar_primeiro_vazio() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	for c in campos:
		if str(c["le"].text) == "" and not (c["id"] == "senha" and _lembrada()):
			c["le"].grab_focus()
			return
	if not campos.is_empty():
		campos[-1]["le"].grab_focus()


# textos de dica dentro dos campos (mudam com o idioma e com a conta lembrada)
func _atualizar_dicas() -> void:
	for c in campos:
		var dica := tx(c["dica"])
		if c["id"] == "senha" and modo == "login" and _lembrada():
			var nome: String = contas.remembered_user()
			dica = tx("senha_lembrada") % contas.remember_until_text(nome)
		c["le"].placeholder_text = dica
		c["le"].secret = c["tipo"] == "senha" and not mostrar_senha


# o e-mail digitado é da conta lembrada? (então dá para entrar sem senha)
func _lembrada() -> bool:
	if contas == null:
		return false
	var rem: String = contas.remembered_user()
	if rem == "":
		return false
	var dono: String = contas.name_by_ident(campo("email"))
	return dono != "" and ACC.key_of(dono) == ACC.key_of(rem)


# ---------------------------------------------------------------- ações
func pode_enviar() -> bool:
	if aguardando:
		return false
	match modo:
		"login":
			return campo("email") != "" and (campo("senha") != "" or _lembrada())
		"criar":
			return campo("email") != "" and campo("nome") != "" and campo("senha") != "" and campo("senha2") != ""
		"esqueci":
			return campo("email") != "" and (_online() != null or (campo("senha") != "" and campo("senha2") != ""))
		"vincular":
			return campo("email") != ""
	return false


# Conta online ligada (data/supabase.json)? A tela chama o cliente e espera.
# Desligado, tudo segue nas contas locais, igual sempre foi.
func _online():
	if online_permitido and g != null and "supabase" in g and g.supabase != null and g.supabase.configurado():
		return g.supabase
	return null


func enviar() -> void:
	auto_t = 0.0
	if aguardando:
		return
	var online = _online()
	# Login lembrado tem que recuperar o Supabase antes de abrir o hub.
	if online != null and modo == "login" and campo("senha") == "" and _lembrada():
		_entrar_lembrado(contas.remembered_user(), online)
		return
	if online != null and modo in ["login", "criar", "esqueci"]:
		_enviar_online(online)
		return
	match modo:
		"login":
			if campo("senha") == "" and _lembrada():
				var n: String = contas.remembered_user()
				if contas.login_remembered(n) == "":
					_depois_do_login(n, contas.email_of(n) == "")
					return
			var r: Dictionary = contas.login_ident(campo("email"), campo("senha"))
			if r["erro"] != "":
				_falhou(erro_tx(r["erro"], int(r["espera"])))
				return
			_depois_do_login(r["nome"], r["sem_email"])
		"criar":
			var c: String = contas.register_email(campo("email"), campo("nome"), campo("senha"), campo("senha2"))
			if c != "":
				_falhou(erro_tx(c))
				return
			var n: String = contas.display_name(campo("nome"))
			_msg(tx("conta_criada") % n, "sucesso")
			_entrar(n)
		"esqueci":
			var c: String = contas.reset_by_ident(campo("email"), campo("senha"), campo("senha2"))
			if c != "":
				_falhou(erro_tx(c))
				return
			mudar_modo("login")
			lembrar = false
			automatico = false
			_atualizar_dicas()
			_msg(tx("senha_salva"), "sucesso")
			_som("click")
			_focar_primeiro_vazio()
		"vincular":
			var c: String = contas.link_email(pendente, campo("email"))
			if c != "":
				_falhou(erro_tx(c))
				return
			var n := pendente
			pendente = ""
			_msg(tx("email_vinculado"), "sucesso")
			_entrar(n)


func _enviar_online(online) -> void:
	aguardando = true
	_msg(tx("conectando"), "info")
	queue_redraw()
	var r: Dictionary
	match modo:
		"login":
			r = await online.entrar(campo("email"), campo("senha"))
		"criar":
			r = await online.cadastrar(campo("email"), campo("nome"), campo("senha"), campo("senha2"))
		_:
			r = await online.recuperar_senha(campo("email"))
	aguardando = false
	if not bool(r.get("ok", false)):
		_falhou(erro_tx(str(r.get("erro", "erro_servidor"))))
		return
	if modo == "esqueci":
		mudar_modo("login")
		_msg(erro_tx("email_recuperacao"), "sucesso")
		_som("click")
		_focar_primeiro_vazio()
		return
	if str(r.get("aviso", "")) == "confirme_email":
		mudar_modo("login")
		_msg(erro_tx("confirme_email"), "info")
		_som("click")
		return
	var n := str(r.get("nome", ""))
	if modo == "criar":
		_msg(tx("conta_criada") % n, "sucesso")
	_depois_do_login(n, bool(r.get("sem_email", false)))


func _falhou(texto: String) -> void:
	_msg(texto, "erro")
	_som("block")
	var s := _le("senha")
	if s != null and modo == "login":
		s.text = ""
	_focar_primeiro_vazio()


# Lembrar de mim: guarda um código de 30 dias (nunca a senha). Entrar automaticamente só junto com ele.
func _depois_do_login(n: String, sem_email: bool) -> void:
	if lembrar:
		contas.remember(n)
		contas.set_auto_login(automatico)
	else:
		contas.forget()
	if sem_email:
		pendente = n
		mudar_modo("vincular")
		_som("click")
		_focar_primeiro_vazio()
		return
	_entrar(n)


func _entrar(n: String) -> void:
	SESSAO.iniciar(n)
	for c in campos:
		if c["tipo"] == "senha":
			c["le"].text = ""
	if ao_entrar.is_valid():
		ao_entrar.call(n)


# O main.gd recebe ESC antes desta tela: ambos usam o mesmo cancelamento.
func cancelar_auto() -> bool:
	SESSAO.cancelar_auto()
	if auto_t <= 0.0:
		return false
	auto_t = 0.0
	auto_nome = ""
	msg = ""
	queue_redraw()
	return true


func _entrar_automatico() -> void:
	auto_t = 0.0
	if contas.login_remembered(auto_nome) == "":
		_entrar_lembrado(auto_nome, _online())
	else:
		_msg("", "info")


func _entrar_lembrado(n: String, online) -> void:
	if online != null and contas.email_of(n) != "":
		aguardando = true
		_msg(tx("conectando"), "info")
		queue_redraw()
		var r: Dictionary = await online.tentar_sessao_online(n)
		aguardando = false
		if not r.get("ok", false):
			_falhou(erro_tx("sessao_online_necessaria" if r.get("motivo") != "rede" else "sem_conexao"))
			return
	_depois_do_login(n, contas.email_of(n) == "")


func _pode_offline() -> bool:
	var online = _online()
	return online != null and online.config.get("fallback_offline", false) and contas != null and contas.name_by_ident(campo("email")) != "" and campo("senha") != ""


func clicar(id: String) -> void:
	match id:
		"entrar":
			if pode_enviar():
				enviar()
			return
		"offline":
			if not aguardando and _pode_offline():
				var r: Dictionary = _online().entrar_offline(campo("email"), campo("senha"))
				if r["ok"]:
					# Offline explícito: não restaura a sessão automaticamente neste login.
					lembrar = false
					automatico = false
					_depois_do_login(r["nome"], r["sem_email"])
				else:
					_falhou(erro_tx(r["erro"]))
			return
		"check_lembrar":
			lembrar = not lembrar
			if not lembrar:
				automatico = false
		"check_automatico":
			automatico = not automatico
			if automatico:
				lembrar = true
				SESSAO.liberar_auto_login()
		"olho":
			mostrar_senha = not mostrar_senha
			_atualizar_dicas()
		"esqueci":
			if modo == "vincular":
				# "Agora não": entra sem vincular (pergunta de novo no próximo login)
				var n := pendente
				pendente = ""
				msg = ""
				_entrar(n)
				return
			mudar_modo("esqueci")
			_focar_primeiro_vazio()
		"criar_conta":
			mudar_modo("criar")
			_focar_primeiro_vazio()
		"voltar":
			if cancelar_auto():
				_som("click")
				return
			if modo != "login":
				pendente = ""
				mudar_modo("login")
				msg = ""
				_focar_primeiro_vazio()
			elif voltar_t > 0.0:
				get_tree().quit()
			else:
				voltar_t = float(L.get("voltar_fechar_jogo_janela_s", 3.0))
				_msg(tx("voltar_fechar"), "info")
		"bandeira_pt", "bandeira_en":
			var lang := "pt" if id == "bandeira_pt" else "en"
			if g != null:
				g.settings["idioma"] = lang
				g.UIPA.save_settings(g)
				g.UIPA.apply(g)
			_atualizar_dicas()
			if modo != "login" and msg_cor == "info":
				mudar_modo(modo)
		"icone_configuracoes":
			if g != null:
				g.open_settings()
				return
	_som("click")
	queue_redraw()


func _som(s: String) -> void:
	if g != null and g.sfx != null:
		g.sfx.play(s)


# ---------------------------------------------------------------- entrada
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if auto_t > 0.0:
		auto_t -= delta
		if auto_t <= 0.0:
			_entrar_automatico()
	if voltar_t > 0.0:
		voltar_t -= delta
		if voltar_t <= 0.0 and modo == "login" and msg == tx("voltar_fechar"):
			msg = ""
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var mm := ev as InputEventMouseMotion
	if mm != null:
		var h := _alvo_em(mm.position)
		if h != hover:
			hover = h
			if h != "" and g != null and g.settings.get("som_hover", true):
				_som("hover")
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
	var mb := ev as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			apertado = _alvo_em(mb.position)
			if apertado == "":
				# clique num campo: foca a caixa de texto
				for c in campos:
					if _rect_campo(c["id"]).has_point(mb.position):
						c["le"].grab_focus()
		else:
			var solto := _alvo_em(mb.position)
			if solto != "" and solto == apertado and _ativo(solto):
				clicar(solto)
			apertado = ""
		accept_event()


func _unhandled_key_input(ev: InputEvent) -> void:
	var ke := ev as InputEventKey
	if ke != null and ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE and is_visible_in_tree():
		cancelar_auto()
		get_viewport().set_input_as_handled()


func _alvo_em(p: Vector2) -> String:
	for id in alvos:
		if alvos[id].has_point(p):
			return id
	return ""


func _ativo(id: String) -> bool:
	return id != "entrar" or pode_enviar()


# ---------------------------------------------------------------- posições (1920x1080 -> tela real)
func _recalcular() -> void:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		s = REF
	k = minf(s.x / REF.x, s.y / REF.y)
	base = ((s - REF * k) * 0.5).round()


func peca(nome: String) -> Dictionary:
	var d = L.get(nome, {})
	return d if d is Dictionary else {}


func visivel(nome: String) -> bool:
	return bool(peca(nome).get("visivel", true)) and not peca(nome).is_empty()


# ponto do layout na tela real, medido a partir do canto da "ancora"
func ponto(d: Dictionary) -> Vector2:
	var p := Vector2(float(d.get("x", 0)), float(d.get("y", 0)))
	match str(d.get("ancora", "centro")):
		"superior_direito":
			return Vector2(size.x - (REF.x - p.x) * k, p.y * k)
		"inferior_esquerdo":
			return Vector2(p.x * k, size.y - (REF.y - p.y) * k)
		"inferior_direito":
			return Vector2(size.x - (REF.x - p.x) * k, size.y - (REF.y - p.y) * k)
	return base + p * k


func rect_de(d: Dictionary, tex: Texture2D = null) -> Rect2:
	var w := float(d.get("largura", 100)) * k
	var h := float(d.get("altura", 0)) * k
	if h <= 0.0:
		h = w * (tex.get_height() / float(tex.get_width())) if tex != null and tex.get_width() > 0 else w
	return Rect2(ponto(d), Vector2(w, h))


func textura(arquivo: String) -> Texture2D:
	if arquivo == "":
		return null
	if _tex.has(arquivo):
		return _tex[arquivo]
	var p := str(L.get("pasta", "res://assets/interface/login/")).path_join(arquivo)
	var t: Texture2D = null
	if ResourceLoader.exists(p):
		t = load(p)
	elif FileAccess.file_exists(p):
		# peça nova ainda não importada pelo Godot: lê o PNG direto
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	if t == null:
		push_warning("tela_login: faltou a peça " + p)
	_tex[arquivo] = t
	return t


func fonte(tipo: String) -> Font:
	if not _fonte.has(tipo):
		var p := str(L.get("fontes", {}).get(tipo, ""))
		var f: Font = load(p) if p != "" and ResourceLoader.exists(p) else null
		_fonte[tipo] = f if f != null else ThemeDB.fallback_font
	return _fonte[tipo]


func cor(nome: String, padrao := Color.WHITE) -> Color:
	var c = L.get("cores", {}).get(nome, "")
	return Color.from_string(str(c), padrao) if str(c) != "" else padrao


# retângulo do campo id no modo atual
func _rect_campo(id: String) -> Rect2:
	var tex := textura("campo.png")
	if modo == "login":
		return rect_de(peca("campo_email" if id == "email" else "campo_senha"), tex)
	var f := peca("formulario")
	for i in campos.size():
		if campos[i]["id"] == id:
			var d := f.duplicate()
			d["y"] = float(f.get("y", 486)) + i * float(f.get("espaco", 64))
			return rect_de(d, tex)
	return Rect2()


func _tamanho_texto_campo() -> float:
	return float(peca("campo_email" if modo == "login" else "formulario").get("tamanho_texto", 24))


func _posicionar_campos() -> void:
	_recalcular()
	var ic: Dictionary = L.get("icones_campos", {})
	var fs := maxi(8, int(round(_tamanho_texto_campo() * k)))
	for c in campos:
		var r := _rect_campo(c["id"])
		var le: LineEdit = c["le"]
		var esq := float(ic.get("margem_texto", 64)) * k
		var dir := (float(ic.get("olho", {}).get("largura", 32)) + 30.0) * k if c["tipo"] == "senha" else 18.0 * k
		le.position = Vector2(r.position.x + esq, r.position.y)
		le.size = Vector2(maxf(10.0, r.size.x - esq - dir), r.size.y)
		le.add_theme_font_override("font", fonte("texto"))
		le.add_theme_font_size_override("font_size", fs)
		le.add_theme_color_override("font_color", cor("texto_campo", Color(0.17, 0.13, 0.09)))
		le.add_theme_color_override("font_placeholder_color", cor("dica_campo", Color(0.5, 0.42, 0.33)))
		le.add_theme_color_override("caret_color", cor("texto_campo", Color(0.17, 0.13, 0.09)))
		le.add_theme_color_override("selection_color", Color(0.85, 0.65, 0.25, 0.45))


# ---------------------------------------------------------------- desenho
func _draw() -> void:
	_recalcular()
	alvos.clear()
	_desenhar_fundo()
	for nome in ["estandarte", "logo"]:
		_peca_simples(nome)
	_linha_logo()
	_peca_simples("gema")
	if visivel("titulo"):
		var tit := {"login": "titulo", "criar": "titulo_criar", "esqueci": "titulo_esqueci", "vincular": "titulo_vincular"}
		_texto(tx(tit[modo]), peca("titulo"), cor("titulo"), "negrito")
	_mensagem()
	for c in campos:
		_desenhar_campo(c)
	if modo == "login":
		_check("check_lembrar", lembrar, tx("lembrar"))
		_check("check_automatico", automatico, tx("entrar_automatico"))
	if modo == "login" or modo == "vincular":
		_botao("esqueci", "botao_esqueci", tx("agora_nao") if modo == "vincular" else tx("esqueci"), "texto_botao_secundario")
	_botao("voltar", "botao_voltar", "", "")
	var rotulo := {"login": "entrar", "criar": "criar", "esqueci": "salvar_senha", "vincular": "vincular"}
	_botao("entrar", "botao_entrar", tx("enviar_email" if modo == "esqueci" and _online() != null else rotulo[modo]), "texto_botao_principal")
	if modo == "login" and visivel("link_criar_conta"):
		_link("criar_conta", tx("criar_conta"), peca("link_criar_conta"))
		if _pode_offline() and not aguardando:
			_link("offline", tx("jogar_offline"), {"x": 960, "y": 855, "tamanho": 19})
	_peca_simples("mascote")
	if visivel("frase"):
		_texto(tx("frase"), peca("frase"), cor("frase"), "texto")
	_canto()
	if visivel("versao"):
		_texto(versao_texto, peca("versao"), cor("versao"), "texto", false)
	var le := peca("logo_estudio")
	if visivel("logo_estudio"):
		var t := textura(str(le.get("arquivo", "")))
		if t != null:
			draw_texture_rect(t, rect_de(le, t), false, Color(1, 1, 1, float(le.get("opacidade", 1.0))))


func _desenhar_fundo() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.09))
	var d := peca("fundo")
	var t := textura(str(d.get("arquivo", "fundo.png")))
	if t == null or not visivel("fundo"):
		return
	# cobre a tela inteira sem distorcer (corta as sobras, igual papel de parede)
	var ts := Vector2(t.get_width(), t.get_height())
	var esc := maxf(size.x / ts.x, size.y / ts.y)
	var tam := ts * esc
	draw_texture_rect(t, Rect2((size - tam) * 0.5, tam), false)


func _peca_simples(nome: String) -> void:
	if not visivel(nome):
		return
	var d := peca(nome)
	var t := textura(str(d.get("arquivo", "")))
	if t != null:
		draw_texture_rect(t, rect_de(d, t), false, Color(1, 1, 1, float(d.get("opacidade", 1.0))))


func _linha_logo() -> void:
	if not visivel("linha_logo"):
		return
	var d := peca("linha_logo")
	var a := ponto(d)
	var w := float(d.get("largura", 300)) * k
	var c := cor("linha_divisoria", Color(0.85, 0.7, 0.37))
	var meio := a + Vector2(w * 0.5, 0)
	draw_polyline_colors(PackedVector2Array([a, meio, a + Vector2(w, 0)]),
		PackedColorArray([Color(c, 0.0), Color(c, 0.9), Color(c, 0.0)]), maxf(1.0, 2.0 * k), true)


# texto com o meio (x, y) do layout; alinhado à esquerda se centro = false
func _texto(s: String, d: Dictionary, c: Color, tipo: String, centro := true, sombra := true) -> Rect2:
	var f := fonte(tipo)
	var fs := maxi(6, int(round(float(d.get("tamanho", 20)) * k)))
	var p := ponto(d)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := p.x - w * 0.5 if centro else p.x
	var y := p.y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
	if sombra:
		draw_string(f, Vector2(x, y) + Vector2(1, 1) * maxf(1.0, 1.6 * k), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.65))
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	return Rect2(x, p.y - fs * 0.6, w, fs * 1.2)


func _mensagem() -> void:
	if msg == "" or not visivel("mensagem"):
		return
	var d := peca("mensagem")
	var f := fonte("texto")
	var fs := maxi(6, int(round(float(d.get("tamanho", 19)) * k)))
	var w := float(d.get("largura", 400)) * k
	var c := cor("erro") if msg_cor == "erro" else (cor("sucesso") if msg_cor == "sucesso" else cor("texto_claro"))
	var linhas := 2 if ("\n" in msg or f.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w) else 1
	var alt := f.get_height(fs)
	var p := ponto(d)
	var y := p.y - alt * (linhas - 1) * 0.5 + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
	var pos := Vector2(p.x - w * 0.5, y)
	draw_multiline_string(f, pos + Vector2(1, 1) * maxf(1.0, 1.6 * k), msg, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 2, Color(0, 0, 0, 0.7))
	draw_multiline_string(f, pos, msg, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 2, c)


# desenha um PNG esticado só no meio (as pontas arredondadas não deformam)
func _fatiado(t: Texture2D, r: Rect2, mod: Color) -> void:
	var ts := Vector2(t.get_width(), t.get_height())
	var ponta := minf(ts.y * 0.5, ts.x * 0.5)
	var esc := r.size.y / ts.y
	var pw := ponta * esc
	if r.size.x <= pw * 2.0:
		draw_texture_rect(t, r, false, mod)
		return
	draw_texture_rect_region(t, Rect2(r.position, Vector2(pw, r.size.y)), Rect2(0, 0, ponta, ts.y), mod)
	draw_texture_rect_region(t, Rect2(r.position + Vector2(pw, 0), Vector2(r.size.x - pw * 2.0, r.size.y)), Rect2(ponta, 0, ts.x - ponta * 2.0, ts.y), mod)
	draw_texture_rect_region(t, Rect2(r.end.x - pw, r.position.y, pw, r.size.y), Rect2(ts.x - ponta, 0, ponta, ts.y), mod)


func _desenhar_campo(c: Dictionary) -> void:
	var r := _rect_campo(c["id"])
	var t := textura(str(peca("formulario" if modo != "login" else "campo_email").get("arquivo", "campo.png")))
	if t != null:
		_fatiado(t, r, Color.WHITE)
	var ic: Dictionary = L.get("icones_campos", {})
	var d: Dictionary = ic.get(c["tipo"], {})
	var it := textura(str(d.get("arquivo", "")))
	if it != null:
		var w := float(d.get("largura", 28)) * k
		var h := w * it.get_height() / float(it.get_width())
		var lim := r.size.y * 0.62
		if h > lim:
			w *= lim / h
			h = lim
		var cx := r.position.x + float(ic.get("margem_esquerda", 22)) * k + 14.0 * k
		draw_texture_rect(it, Rect2(cx - w * 0.5, r.get_center().y - h * 0.5, w, h), false)
	if c["id"] == "senha":
		var od: Dictionary = ic.get("olho", {})
		var ot := textura(str(od.get("arquivo", "icone-olho.png")))
		if ot != null:
			var w := float(od.get("largura", 32)) * k
			var h := w * ot.get_height() / float(ot.get_width())
			var orr := Rect2(r.end.x - 22.0 * k - w, r.get_center().y - h * 0.5, w, h)
			var id := "olho"
			alvos[id] = orr.grow(6.0 * k)
			var b := 1.0 if mostrar_senha else 0.62
			if hover == id:
				b += 0.2
			draw_texture_rect(ot, orr, false, Color(b, b, b, 1.0))
			if not mostrar_senha:
				# risco por cima do olho = senha escondida
				draw_line(orr.position + Vector2(w * 0.12, h * 0.9), orr.position + Vector2(w * 0.88, h * 0.1), Color(0.35, 0.24, 0.1, 0.9), maxf(1.5, 3.0 * k), true)


func _estado(id: String) -> Array:
	# [brilho, escala, opacidade]
	var e: Dictionary = L.get("estados_botao", {})
	if not _ativo(id):
		return [float(e.get("desativado_brilho", 0.6)), 1.0, float(e.get("desativado_opacidade", 0.7))]
	if apertado == id and hover == id:
		return [float(e.get("apertado_brilho", 0.85)), float(e.get("apertado_escala", 0.97)), 1.0]
	if hover == id:
		return [float(e.get("hover_brilho", 1.15)), float(e.get("hover_escala", 1.03)), 1.0]
	return [1.0, 1.0, 1.0]


func _botao(id: String, nome: String, rotulo: String, cor_texto: String) -> void:
	if not visivel(nome):
		return
	var d := peca(nome)
	var t := textura(str(d.get("arquivo", "")))
	if t == null:
		return
	var r := rect_de(d, t)
	alvos[id] = r
	var st := _estado(id)
	var rr := Rect2(r.get_center() - r.size * st[1] * 0.5, r.size * st[1])
	var mod := Color(st[0], st[0], st[0], st[2])
	if d.has("altura"):
		_fatiado(t, rr, mod)
	else:
		draw_texture_rect(t, rr, false, mod)
	if rotulo != "":
		var f := fonte("negrito")
		var fs := maxi(6, int(round(float(d.get("tamanho_texto", 20)) * k * st[1])))
		var w := f.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(rr.get_center().x - w * 0.5, rr.get_center().y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5)
		var ct := cor(cor_texto)
		draw_string(f, p, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ct.r, ct.g, ct.b, st[2]))


func _check(id: String, marcado: bool, rotulo: String) -> void:
	if not visivel(id):
		return
	var d := peca(id)
	var t := textura(str(d.get("arquivo_marcado" if marcado else "arquivo_vazio", "")))
	if t == null:
		return
	var r := rect_de(d, t)
	var st := _estado(id)
	var rr := Rect2(r.get_center() - r.size * st[1] * 0.5, r.size * st[1])
	draw_texture_rect(t, rr, false, Color(st[0], st[0], st[0], 1.0))
	var td := {"x": float(d.get("x", 0)) + float(d.get("largura", 26)) + 10.0, "y": float(d.get("y", 0)) + float(d.get("largura", 26)) * 0.5, "tamanho": d.get("tamanho_texto", 20)}
	var tr := _texto(rotulo, td, cor("texto_claro").lightened(0.15 if hover == id else 0.0), "texto", false)
	alvos[id] = r.merge(tr).grow(3.0 * k)


func _link(id: String, rotulo: String, d: Dictionary) -> void:
	var c := cor("link")
	if hover == id:
		c = c.lightened(0.3)
	var r := _texto(rotulo, d, c, "negrito")
	var y := r.end.y - 1.0 * k
	draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(c, 0.85), maxf(1.0, 1.5 * k))
	alvos[id] = r.grow(4.0 * k)


# bandeiras PT/EN e engrenagem no canto de cima
func _canto() -> void:
	if visivel("painel_canto"):
		var d := peca("painel_canto")
		var r := rect_de(d)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.03, 0.08, float(d.get("opacidade", 0.55)))
		sb.border_color = Color(cor("linha_divisoria"), 0.55)
		sb.set_border_width_all(maxi(1, int(round(2.0 * k))))
		sb.set_corner_radius_all(int(r.size.y * 0.5))
		draw_style_box(sb, r)
	for b in ["bandeira_pt", "bandeira_en"]:
		if not visivel(b):
			continue
		var d := peca(b)
		var t := textura(str(d.get("arquivo", "")))
		if t == null:
			continue
		var r := rect_de(d, t)
		alvos[b] = r.grow(3.0 * k)
		var on := idioma() == ("pt" if b == "bandeira_pt" else "en")
		var br := 1.0 if on else (0.85 if hover == b else 0.5)
		draw_texture_rect(t, r, false, Color(br, br, br, 1.0))
		if on:
			draw_rect(r.grow(1.5 * k), cor("linha_divisoria"), false, maxf(1.0, 2.0 * k))
	if visivel("icone_configuracoes"):
		var d := peca("icone_configuracoes")
		var t := textura(str(d.get("arquivo", "")))
		if t != null:
			var r := rect_de(d, t)
			alvos["icone_configuracoes"] = r
			var st := _estado("icone_configuracoes")
			var rr := Rect2(r.get_center() - r.size * st[1] * 0.5, r.size * st[1])
			draw_texture_rect(t, rr, false, Color(st[0], st[0], st[0], 1.0))
