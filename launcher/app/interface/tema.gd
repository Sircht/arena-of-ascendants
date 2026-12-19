# Fontes, cores e o Theme do launcher, montados a partir do config/launcher.json.
# Outros scripts usam Tema.cor("ouro"), Tema.fonte_titulo etc.
extends RefCounted

const Config := preload("res://nucleo/configuracao.gd")
const Estilo := preload("res://interface/estilo_chanfrado.gd")

static var cores := {}
static var fonte_titulo: Font
static var fonte_jogar: Font  # Cinzel 700 (OFL, livre): só o botão JOGAR      # Oswald: botões e títulos
static var fonte_forte: Font       # Barlow Condensed Bold
static var fonte_texto: Font       # Barlow Condensed Medium


static func preparar(cfg: Dictionary) -> Theme:
	for nome in ["abismo", "painel", "ouro", "ouro_escuro", "celeste", "arcano", "texto", "texto_fraco", "erro", "ok"]:
		cores[nome] = Config.cor(cfg, nome, Color.WHITE)
	fonte_titulo = load("res://arte/fontes/Oswald.ttf")
	fonte_jogar = load("res://arte/fontes/Cinzel-Bold.ttf") if ResourceLoader.exists("res://arte/fontes/Cinzel-Bold.ttf") else fonte_titulo
	fonte_forte = load("res://arte/fontes/BarlowCondensed-Bold.ttf")
	fonte_texto = load("res://arte/fontes/BarlowCondensed-Medium.ttf")

	var t := Theme.new()
	t.default_font = fonte_texto
	t.default_font_size = 18
	t.set_color("font_color", "Label", cor("texto"))
	t.set_color("default_color", "RichTextLabel", cor("texto"))
	t.set_font("bold_font", "RichTextLabel", fonte_forte)
	t.set_font_size("normal_font_size", "RichTextLabel", 18)
	t.set_font_size("bold_font_size", "RichTextLabel", 18)

	# botões secundários (configurações, painéis)
	var normal := Estilo.criar(Color(cor("painel"), 0.9), Color(cor("ouro"), 0.35), 8, 14)
	var hover := Estilo.criar(Color(cor("painel").lightened(0.08), 0.95), cor("ouro"), 8, 14)
	var press := Estilo.criar(Color(cor("ouro_escuro"), 0.9), cor("ouro"), 8, 14)
	var desl := Estilo.criar(Color(cor("painel"), 0.5), Color(cor("texto_fraco"), 0.2), 8, 14)
	for tipo in ["Button", "OptionButton"]:
		t.set_stylebox("normal", tipo, normal)
		t.set_stylebox("hover", tipo, hover)
		t.set_stylebox("pressed", tipo, press)
		t.set_stylebox("disabled", tipo, desl)
		t.set_stylebox("focus", tipo, Estilo.criar(Color(0, 0, 0, 0), cor("celeste"), 8, 14))
		t.set_font(  "font", tipo, fonte_forte)
		t.set_font_size("font_size", tipo, 18)
		t.set_color("font_color", tipo, cor("texto"))
		t.set_color("font_hover_color", tipo, cor("ouro"))
		t.set_color("font_pressed_color", tipo, cor("texto"))
		t.set_color("font_disabled_color", tipo, cor("texto_fraco"))

	# menu suspenso (edição)
	var popup := Estilo.criar(Color(cor("abismo"), 0.97), Color(cor("ouro"), 0.5), 8, 8)
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("hover", "PopupMenu", Estilo.criar(Color(cor("ouro"), 0.18), Color(0, 0, 0, 0), 4, 6))
	t.set_font("font", "PopupMenu", fonte_texto)
	t.set_font_size("font_size", "PopupMenu", 18)
	t.set_color("font_color", "PopupMenu", cor("texto"))
	t.set_color("font_hover_color", "PopupMenu", cor("ouro"))

	# barras de rolagem finas
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(1, 1, 1, 0.04)
	trilho.content_margin_left = 3
	trilho.content_margin_right = 3
	var pega := StyleBoxFlat.new()
	pega.bg_color = Color(cor("ouro"), 0.45)
	pega.content_margin_left = 3
	pega.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", trilho)
	t.set_stylebox("grabber", "VScrollBar", pega)
	t.set_stylebox("grabber_highlight", "VScrollBar", pega)
	t.set_stylebox("grabber_pressed", "VScrollBar", pega)

	t.set_stylebox("normal", "LineEdit", Estilo.criar(Color(cor("abismo"), 0.8), Color(cor("texto_fraco"), 0.3), 6, 10))
	t.set_stylebox("read_only", "LineEdit", Estilo.criar(Color(cor("abismo"), 0.8), Color(cor("texto_fraco"), 0.3), 6, 10))
	t.set_color("font_uneditable_color", "LineEdit", cor("texto"))
	t.set_stylebox("panel", "TooltipPanel", Estilo.criar(Color(cor("abismo"), 0.97), Color(cor("ouro"), 0.5), 6, 8))
	return t


static func cor(nome: String) -> Color:
	return cores.get(nome, Color.WHITE)


## Label pronto, com fonte e tamanho.
static func rotulo(texto: String, tamanho := 18, fonte: Font = null, c := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fonte if fonte else fonte_texto)
	l.add_theme_font_size_override("font_size", tamanho)
	if c.a > 0.0:
		l.add_theme_color_override("font_color", c)
	return l
