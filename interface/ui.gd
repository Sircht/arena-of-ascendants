extends RefCounted
# Interface em jogo: HUD estilo RPG, barras do topo e placa de nome/título.

const MOLDURA := preload("res://interface/moldura.gd")   # foto redonda e moldura nítidas
const GOLD := Color(0.94, 0.7, 0.29)
const PANEL := Color(0.05, 0.05, 0.09, 0.88)
const KEYS := ["M1", "Q", "E", "R", "ESPAÇO", "1", "C"]   # reserva, o nome de verdade vem de nucleo/controles.gd
const KEY_ACTS := ["ataque", "q", "e", "r", "dash", "pocao", "forma"]   # ações de nucleo/controles.gd na ordem de KEYS
const CTRL := preload("res://nucleo/controles.gd")
const SALA := preload("res://rede/sala_personalizada.gd")   # cor de equipe no nome
const IDIOMA := preload("res://interface/idioma.gd")
const CONTA := preload("res://interface/conta_skill.gd")   # número real das descrições e a conta do CTRL
const STATUS := preload("res://interface/status_personagem.gd")
const CORES := preload("res://interface/cores_leitura.gd")   # nome branco, relacao so barra, anel e seta   # tradução (português / inglês)


# nome da tecla escolhida pelo jogador (ou do botão do controle, se estiver jogando com ele)
static func key_name(g, idx: int) -> String:
	var n := CTRL.curto(g.settings, KEY_ACTS[idx])
	return KEYS[idx] if n == "—" else n

# ------------------------------------------------ bind desenhada abaixo da skill
# Simbolo fisico, nao caixa de texto. Mouse com botao apertado,
# tecla como keycap e ESPACO como barra larga. Tamanhos e cores em data/binds_hud.json.
static var _binds_cfg: Dictionary = {}

static func binds_cfg() -> Dictionary:
	if _binds_cfg.is_empty() and FileAccess.file_exists("res://data/binds_hud.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/binds_hud.json"))
		if d is Dictionary:
			_binds_cfg = d
	return _binds_cfg

static func _bind_num(chave: String, padrao: float) -> float:
	return float(binds_cfg().get(chave, padrao))

static func _bind_cor(chave: String, padrao: String) -> Color:
	return Color.html(str(binds_cfg().get(chave, padrao)))

static var _cantos: Dictionary = {}   # contorno de cada tamanho, a partir da origem: as teclas não mudam de forma

static func _contorno_redondo(tam: Vector2, raio: float) -> PackedVector2Array:
	var chave := Vector3(tam.x, tam.y, raio)
	if not _cantos.has(chave):
		var pts := PackedVector2Array()
		var centros := [Vector2(raio, raio), Vector2(tam.x - raio, raio), tam - Vector2(raio, raio), Vector2(raio, tam.y - raio)]
		for i in range(4):
			for j in range(5):
				pts.append(centros[i] + Vector2.from_angle(PI + float(i) * PI * 0.5 + float(j) * PI / 8.0) * raio)
		_cantos[chave] = pts
	return _cantos[chave]


static func _retangulo_redondo(g, r: Rect2, raio: float, fundo: Color, borda: Color) -> void:
	var pts := Transform2D(0.0, r.position) * _contorno_redondo(r.size, raio)
	g.draw_colored_polygon(pts, fundo)
	pts.append(pts[0])
	g.draw_polyline(pts, borda, 1.4, true)

static func desenhar_bind(g, idx: int, centro: Vector2, pronta: bool = true) -> void:
	var cfg := binds_cfg()
	var b: Array = CTRL.atual(g.settings, KEY_ACTS[idx], "controle" if CTRL.usando_controle else "teclas")
	var fundo := _bind_cor("cor_fundo", "#101722")
	var borda := _bind_cor("cor_borda", "#E8EEF7")
	var apertado := _bind_cor("cor_apertado", "#F2B632")
	if not pronta:
		borda = borda.darkened(0.35)
	var sombra := Color(0, 0, 0, float(cfg.get("sombra_alpha", 0.55)))
	var h := _bind_num("altura", 15.0)
	# Mouse: corpo oval, divisao dos botoes, rodinha e metade apertada acesa.
	if b.size() >= 2 and str(b[0]) == "m":
		var w := _bind_num("largura_mouse", 15.0)
		var hm := _bind_num("altura_mouse", 20.0)
		var r := Rect2(centro - Vector2(w, hm) * 0.5, Vector2(w, hm))
		_retangulo_redondo(g, Rect2(r.position + Vector2(0, 1.5), r.size), w * 0.46, sombra, sombra)
		_retangulo_redondo(g, r, w * 0.46, fundo, borda)
		var botao := int(b[1])
		var lado := -1.0 if botao == MOUSE_BUTTON_LEFT else (1.0 if botao == MOUSE_BUTTON_RIGHT else 0.0)
		if lado != 0.0:
			var metade := Rect2(Vector2(centro.x if lado > 0.0 else r.position.x + 1.0, r.position.y + 1.0), Vector2(w * 0.5 - 1.0, hm * 0.48))
			g.draw_rect(metade, apertado)
		g.draw_line(Vector2(centro.x, r.position.y + 1.0), Vector2(centro.x, centro.y), borda, 1.2, true)
		g.draw_line(Vector2(r.position.x + 1.5, centro.y), Vector2(r.end.x - 1.5, centro.y), borda, 1.0, true)
		g.draw_rect(Rect2(centro + Vector2(-1.0, -hm * 0.36), Vector2(2.0, 4.0)), apertado if botao == MOUSE_BUTTON_MIDDLE else borda)
		if botao >= MOUSE_BUTTON_XBUTTON1:
			text(g, str(botao - MOUSE_BUTTON_XBUTTON1 + 4), Vector2(centro.x - 8.0, centro.y + 5.0), 8, _bind_cor("cor_texto", "#FFFFFF"), HORIZONTAL_ALIGNMENT_CENTER, 16.0, true)
		return
	# Espaco: so o formato da barra larga, sem escrever ESPACO dentro de caixa.
	if b.size() >= 2 and str(b[0]) == "k" and int(b[1]) == KEY_SPACE:
		var w := _bind_num("largura_espaco", 38.0)
		var hs := _bind_num("altura_espaco", 10.0)
		var r := Rect2(centro - Vector2(w, hs) * 0.5, Vector2(w, hs))
		_retangulo_redondo(g, Rect2(r.position + Vector2(0, 2.0), r.size), 3.0, sombra, sombra)
		_retangulo_redondo(g, r, 3.0, fundo, borda)
		g.draw_line(Vector2(r.position.x + 5.0, r.end.y - 2.5), Vector2(r.end.x - 5.0, r.end.y - 2.5), apertado, 1.6, true)
		return
	# Shift: contorno largo igual ao do Espaco, setinha desenhada e SHIFT dentro.
	if b.size() >= 2 and str(b[0]) == "k" and int(b[1]) in [KEY_SHIFT, KEY_CTRL, KEY_ALT]:
		var nome_mod := "SHIFT" if int(b[1]) == KEY_SHIFT else ("CTRL" if int(b[1]) == KEY_CTRL else "ALT")
		var w := _bind_num("largura_shift", 46.0)
		var r := Rect2(centro - Vector2(w, h) * 0.5, Vector2(w, h))
		_retangulo_redondo(g, Rect2(r.position + Vector2(0, 2.5), r.size), _bind_num("raio_canto", 4.0), sombra, sombra)
		_retangulo_redondo(g, r, _bind_num("raio_canto", 4.0), fundo, borda)
		g.draw_line(Vector2(r.position.x + 3.0, r.end.y - 2.5), Vector2(r.end.x - 3.0, r.end.y - 2.5), apertado, 1.4, true)
		if nome_mod == "SHIFT":
			var ax := r.position.x + 9.0
			var seta := PackedVector2Array([Vector2(ax, centro.y - 4.5), Vector2(ax + 4.5, centro.y - 0.5), Vector2(ax + 2.0, centro.y - 0.5), Vector2(ax + 2.0, centro.y + 4.0), Vector2(ax - 2.0, centro.y + 4.0), Vector2(ax - 2.0, centro.y - 0.5), Vector2(ax - 4.5, centro.y - 0.5)])
			g.draw_colored_polygon(seta, apertado)
			g.draw_polyline(seta + PackedVector2Array([seta[0]]), _bind_cor("cor_texto", "#FFFFFF"), 1.0, true)
		text(g, nome_mod, Vector2(r.position.x + (12.0 if nome_mod == "SHIFT" else 0.0), centro.y + 3.5), 9, _bind_cor("cor_texto", "#FFFFFF"), HORIZONTAL_ALIGNMENT_CENTER, w - (12.0 if nome_mod == "SHIFT" else 0.0), true)
		return
	# Tecla e controle: contorno de keycap com a letra ou nome dentro.
	# O rotulo vem da bind atual em g.settings, entao trocar a bind troca o desenho.
	var rotulo := key_name(g, idx)
	var fonte := 9 if rotulo.length() > 2 else 10
	var texto_w := ThemeDB.fallback_font.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x
	var w := clampf(texto_w + 8.0, _bind_num("largura_tecla", 17.0), _bind_num("largura_tecla_longa_max", 42.0))
	var r := Rect2(centro - Vector2(w, h) * 0.5, Vector2(w, h))
	_retangulo_redondo(g, Rect2(r.position + Vector2(0, 2.5), r.size), _bind_num("raio_canto", 4.0), sombra, sombra)
	_retangulo_redondo(g, r, _bind_num("raio_canto", 4.0), fundo, borda)
	g.draw_line(Vector2(r.position.x + 3.0, r.end.y - 2.5), Vector2(r.end.x - 3.0, r.end.y - 2.5), apertado, 1.4, true)
	text(g, rotulo, Vector2(r.position.x, centro.y + 3.5), fonte, _bind_cor("cor_texto", "#FFFFFF"), HORIZONTAL_ALIGNMENT_CENTER, w, true)
const BCD := {"war": 0.42, "arc": 0.28, "mag": 0.38, "dk": 0.55, "brom": 0.55, "ves": 0.22, "aion": 0.42, "atlas": 0.5, "daiken": 0.34, "vorana": 0.27, "mori": 0.48, "aurelia": 0.48, "gravion": 0.38, "anthares": 0.5, "solenne": 0.5, "tekton": 0.7, "sirius": 0.65}
const CLS_COL := {"war": Color(0.9, 0.5, 0.28), "arc": Color(0.5, 0.82, 0.42), "mag": Color(0.45, 0.78, 1.0), "dk": Color(0.72, 0.4, 1.0), "brom": Color(1.0, 0.42, 0.2), "ves": Color(0.6, 0.36, 1.0), "aion": Color(0.94, 0.75, 0.32), "atlas": Color(0.62, 0.65, 0.70), "daiken": Color(0.25, 0.62, 0.95), "vorana": Color(1.0, 0.56, 0.2), "mori": Color(0.96, 0.84, 0.6), "aurelia": Color(1.0, 0.85, 0.48), "gravion": Color(0.32, 0.5, 1.0), "anthares": Color(0.95, 0.26, 0.16), "solenne": Color(0.36, 0.86, 0.66), "tekton": Color(0.46, 0.42, 1.0), "sirius": Color(0.30, 0.58, 1.0)}


static func text(g, s: String, pos: Vector2, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, outline: bool = false) -> void:
	s = IDIOMA.t(s)
	var f := ThemeDB.fallback_font
	if outline:
		g.draw_string_outline(f, pos, s, align, w, size, maxi(2, size / 4), Color(0, 0, 0, 0.9))
	g.draw_string(f, pos, s, align, w, size, col)

# Símbolos próprios SVG de uma cor só, branco tingido pela cor do dado, sem emoji
# no texto. Trocar arquivo/cor em data/simbolos_atributos.json e data/simbolos.json.
static var _simbolos_cfg: Dictionary = {}
static var _simbolos_tex: Dictionary = {}

static func simbolos_cfg() -> Dictionary:
	if _simbolos_cfg.is_empty() and FileAccess.file_exists("res://data/simbolos_atributos.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/simbolos_atributos.json"))
		if d is Dictionary:
			_simbolos_cfg = d
	return _simbolos_cfg

static func simbolo(g, nome: String, centro: Vector2, tamanho: float = 15.0, alpha: float = 1.0) -> void:
	if not _simbolos_tex.has(nome):
		var cfg: Dictionary = simbolos_cfg().get("icones", {}).get(nome, {})
		_simbolos_tex[nome] = load(str(cfg.get("arquivo", ""))) if cfg.has("arquivo") else null
	var tex: Texture2D = _simbolos_tex.get(nome)
	if tex != null:
		# SVG branco recebe a cor do significado; PNG antigo já vem colorido
		var cfg2: Dictionary = simbolos_cfg().get("icones", {}).get(nome, {})
		var tinta := Color(1, 1, 1, alpha)
		if str(cfg2.get("arquivo", "")).ends_with(".svg"):
			tinta = _cor_cfg(cfg2.get("cor", ""), Color.WHITE)
			tinta.a = alpha
		g.draw_texture_rect(tex, Rect2(centro - Vector2(tamanho, tamanho) * 0.5, Vector2(tamanho, tamanho)), false, tinta)

static func simbolo_token(nome: String) -> String:
	return "[icone:%s]" % nome


# ---------------------------------------------------------------- fontes do jogo
# Fontes livres (licença OFL) em assets/fontes/, caminhos e tamanhos do tooltip em data/fontes.json.
# Escolha de 15/12/2026: Noto Sans SemiBold reta e larga no corpo, HUD, tooltip e seleção,
# ExtraBold no nome sobre o personagem (data/nome_jogador.json), Oswald só nos títulos.
# Barlow Condensed anterior era estreita demais pequena; inclinada foi reprovada, não usar.
const FONTE_CORPO := "res://assets/fontes/NotoSans-SemiBold.ttf"
const FONTE_TITULO := "res://assets/fontes/Oswald.ttf"
const PESO_TITULO := 600   # Oswald vai de 200 (fino) a 700 (grosso)

static var _fontes_cfg: Dictionary = {}

static func fontes_cfg() -> Dictionary:
	if _fontes_cfg.is_empty() and FileAccess.file_exists("res://data/fontes.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/fontes.json"))
		if d is Dictionary:
			_fontes_cfg = d
	return _fontes_cfg

static func tooltip_tamanho(chave: String, padrao: int) -> int:
	var t: Dictionary = fontes_cfg().get("tooltip", {})
	return int(t.get(chave, padrao))

static var _body: Font = null
static var _title: Font = null
static var _nome_cfg: Dictionary = {}
static var _nome_font: Font = null
static var _icones_cfg: Dictionary = {}
static var _slot_estado: Dictionary = {}

# Nome sobre o personagem: fonte reta, tamanho e barra em data/nome_jogador.json.
static func nome_cfg() -> Dictionary:
	if _nome_cfg.is_empty() and FileAccess.file_exists("res://data/nome_jogador.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/nome_jogador.json"))
		if d is Dictionary:
			_nome_cfg = d
	return _nome_cfg

static func nome_font() -> Font:
	if _nome_font == null:
		var cfg := nome_cfg()
		var base = load(str(cfg.get("fonte", "res://assets/fontes/NotoSans-ExtraBold.ttf")))
		if not base is Font:
			return ThemeDB.fallback_font
		var fv := FontVariation.new()
		fv.base_font = base
		# sem inclinacao: Christopher reprovou a fonte inclinada em 15/12/2026, vale a reta anterior
		fv.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-float(cfg.get("inclinacao", 0.0)), 1.0), Vector2.ZERO)
		_nome_font = fv
	return _nome_font

static func body_font() -> Font:
	if _body == null:
		var f = load(str(fontes_cfg().get("corpo", FONTE_CORPO)))
		_body = f if f is Font else ThemeDB.fallback_font
	return _body


static func title_font() -> Font:
	if _title == null:
		var base = load(str(fontes_cfg().get("titulo", FONTE_TITULO)))
		if not base is Font:
			return ThemeDB.fallback_font
		var fv := FontVariation.new()
		fv.base_font = base
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): PESO_TITULO}
		_title = fv
	return _title


# texto com a fonte de título (mesmos parâmetros de text)
static func title(g, s: String, pos: Vector2, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, outline: bool = true) -> void:
	s = IDIOMA.t(s)
	var f := title_font()
	if outline:
		g.draw_string_outline(f, pos, s, align, w, size, maxi(2, size / 6), Color(0, 0, 0, 0.85))
	g.draw_string(f, pos, s, align, w, size, col)


# ---------------------------------------------------------------- botões elegantes
# os botões e títulos "gravados" usam a fonte de título
static func serif() -> Font:
	return title_font()


static func text_serif(g, s: String, pos: Vector2, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, spacing: int = 2) -> void:
	# letras espaçadas (como em títulos gravados): desenha letra por letra
	s = IDIOMA.t(s)
	var f := serif()
	var total := 0.0
	for ch in s:
		total += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + spacing
	total -= spacing
	var x := pos.x
	if w > 0.0 and align == HORIZONTAL_ALIGNMENT_CENTER:
		x = pos.x + (w - total) * 0.5
	elif w > 0.0 and align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = pos.x + w - total
	for ch in s:
		g.draw_string_outline(f, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, 0.55))
		g.draw_string(f, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + spacing


# enfeite da ponta: traço + losango + volutas pequenas (side = -1 esquerda, 1 direita)
static func flourish(g, c: Vector2, side: float, col: Color) -> void:
	var o := c + Vector2(side * 6.0, 0.0)
	g.draw_line(c, o, col, 1.0)
	gem(g, o, 3.0, col)
	g.draw_rect(Rect2(o + Vector2(side * 6.0 - 1.0, -1.0), Vector2(2, 2)), col)
	g.draw_rect(Rect2(o + Vector2(side * 3.0 - 1.0, -5.0), Vector2(2, 1)), col)
	g.draw_rect(Rect2(o + Vector2(side * 3.0 - 1.0, 4.0), Vector2(2, 1)), col)


# botão no estilo "gravado em ouro": fundo escuro translúcido, cantos chanfrados, contorno dourado fino
# duplo, enfeites nas pontas e brilho quente quando o mouse está em cima (ou é o botão principal)
static func ornate_button(g, r: Rect2, label: String, size: int, hot: bool, enabled: bool = true, primary: bool = false) -> void:
	hov(g, r, hot and enabled)
	label = IDIOMA.t(label)
	var t := Time.get_ticks_msec() / 1000.0
	var ch := minf(7.0, r.size.y * 0.25)
	var pts := PackedVector2Array([r.position + Vector2(ch, 0), Vector2(r.end.x - ch, r.position.y), Vector2(r.end.x, r.position.y + ch),
		Vector2(r.end.x, r.end.y - ch), r.end - Vector2(ch, 0), Vector2(r.position.x + ch, r.end.y), Vector2(r.position.x, r.end.y - ch), r.position + Vector2(0, ch)])
	var lit := enabled and (hot or primary)
	# brilho quente em volta (degraus, como pixel art)
	if lit:
		var pulse := 0.75 + 0.25 * sin(t * 3.0)
		for i in range(4):
			var gr := r.grow(2.0 + i * 2.0); var cg := ch + 2.0 + i * 2.0; var pg := PackedVector2Array([gr.position + Vector2(cg, 0), Vector2(gr.end.x - cg, gr.position.y), Vector2(gr.end.x, gr.position.y + cg), Vector2(gr.end.x, gr.end.y - cg), gr.end - Vector2(cg, 0), Vector2(gr.position.x + cg, gr.end.y), Vector2(gr.position.x, gr.end.y - cg), gr.position + Vector2(0, cg), gr.position + Vector2(cg, 0)])
			g.draw_polyline(pg, Color(1.0, 0.62, 0.2, (0.16 - i * 0.035) * pulse * (1.0 if hot else 0.7)), 2.0, true)
	# sombra
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(0, 3))
	g.draw_colored_polygon(sh, Color(0, 0, 0, 0.4))
	# fundo em degradê
	var top := Color(0.11, 0.07, 0.05, 0.86)
	var bot := Color(0.04, 0.03, 0.04, 0.9)
	if lit:
		top = Color(0.46, 0.27, 0.08, 0.92) if hot else Color(0.36, 0.2, 0.06, 0.9)
		bot = Color(0.2, 0.09, 0.03, 0.94)
	if not enabled:
		top = Color(0.09, 0.09, 0.1, 0.8)
		bot = Color(0.05, 0.05, 0.06, 0.85)
	var cols := PackedColorArray([top, top, top.lerp(bot, ch / r.size.y), bot.lerp(top, ch / r.size.y), bot, bot, bot.lerp(top, ch / r.size.y), top.lerp(bot, ch / r.size.y)])
	g.draw_polygon(pts, cols)
	# luz no topo (meia altura) quando aceso
	if lit:
		g.draw_rect(Rect2(r.position.x + ch, r.position.y + 2, r.size.x - ch * 2.0, 2), Color(1, 0.85, 0.5, 0.35))
	var line := GOLD if enabled else Color(0.35, 0.33, 0.33)
	if lit:
		line = Color(1.0, 0.86, 0.5)
	g.draw_polyline(pts + PackedVector2Array([pts[0]]), line, 1.0)
	var inner := PackedVector2Array()
	var c := r.get_center()
	for p in pts:
		inner.append(p + (c - p).sign() * 3.0)
	g.draw_polyline(inner + PackedVector2Array([inner[0]]), Color(line, 0.35), 1.0)
	# enfeites nas pontas
	var fc := Color(line, 0.95 if lit else 0.7)
	flourish(g, Vector2(r.position.x - 2.0, c.y), -1.0, fc)
	flourish(g, Vector2(r.end.x + 2.0, c.y), 1.0, fc)
	var tc := Color(1.0, 0.95, 0.82) if lit else Color(0.93, 0.84, 0.66)
	if not enabled:
		tc = Color(0.5, 0.48, 0.5)
	# o texto encolhe se não couber
	var sz := size
	var sp := 2 if size < 18 else 3
	while sz > 9 and serif().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + sp * label.length() > r.size.x - 14.0:
		if sp > 0:
			sp -= 1
		else:
			sz -= 1
	text_serif(g, label, Vector2(r.position.x, c.y + sz * 0.36), sz, tc, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, sp)


# ---------------------------------------------------------------- retrato do herói
# assets/ui/rostos/<classe>.png: rosto pequeno tirado da mesma arte da seleção e da aba Personagens
# (ferramentas/gerar_rostos.py), para o herói ser o mesmo no placar, nos abates, nos aliados, nas
# cartas e no Dojo. Pequeno de propósito: abrir a arte inteira no meio da luta dava engasgo.
static var _rostos := {}   # classe -> textura, lida uma vez

static func caminho_rosto(cls: String) -> String:
	return "res://assets/ui/rostos/%s.png" % cls


static func rosto(cls: String) -> Texture2D:
	if not _rostos.has(cls):
		var p := caminho_rosto(cls)
		_rostos[cls] = load(p) if ResourceLoader.exists(p) else null
	return _rostos[cls]


static func portrait(g, cls: String, r: Rect2, dim: bool = false, a: float = 1.0) -> void:
	var col: Color = CLS_COL.get(cls, GOLD)
	# fundo: degradê com um brilho da cor do herói atrás da cabeça
	var top := Color(0.13, 0.1, 0.12, a)
	var bot := Color(0.04, 0.035, 0.05, a)
	g.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, bot, bot]))
	if not dim:
		g.draw_circle(r.get_center() + Vector2(0, r.size.y * 0.08), r.size.x * 0.42, Color(col, 0.22 * a))
	var tex := rosto(cls)
	if tex != null:
		var inner := r.grow(-2.0)
		g.draw_texture_rect(MOLDURA.reduzida(g, tex, caminho_rosto(cls), inner.size.x), inner, false, Color(0.42, 0.42, 0.48, a) if dim else Color(1, 1, 1, a))
	# moldura: fio escuro, fio dourado, fio da cor do herói por dentro e cantos com gema
	var gd := GOLD.darkened(0.25) if dim else GOLD
	g.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.7 * a), false, 1.0)
	g.draw_rect(r, Color(gd, a), false, 1.0)
	g.draw_rect(r.grow(-2.0), Color(col, (0.4 if dim else 0.85) * a), false, 1.0)
	if r.size.x >= 40.0:
		var gr := 3.0 if r.size.x < 56.0 else 4.0
		for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			gem(g, c, gr, Color(GOLD, a))
			gem(g, c, gr * 0.45, Color(col, a))


## Imagem de perfil da Coleção (nucleo/colecao.gd): o avatar escolhido ou, sem nada equipado, o
## avatar do herói `cls`. Herói ainda sem avatar pintado usa o retrato antigo.
static func avatar(g, icone: String, cls: String, r: Rect2, dim: bool = false) -> void:
	var COL = load("res://nucleo/colecao.gd")
	icone = COL.icone_ou_heroi(icone, cls)
	var heroi: String = COL.heroi_icone(icone)
	var arte: String = COL.arte_icone(icone)
	if arte == "" or not ResourceLoader.exists(arte):
		portrait(g, heroi if heroi != "" else cls, r, dim)
		return
	var tex: Texture2D = g.ui_tex(arte) if g.has_method("ui_tex") else load(arte)
	g.draw_rect(r, Color(0.06, 0.05, 0.07))
	if tex != null:
		g.draw_texture_rect(MOLDURA.reduzida(g, tex, arte, r.size.x - 4.0), r.grow(-2.0), false, Color(0.45, 0.45, 0.5) if dim else Color.WHITE)
	g.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.7), false, 1.0)
	g.draw_rect(r, GOLD.darkened(0.25) if dim else GOLD, false, 1.0)


# ---------------------------------------------------------------- pacote beta tester
# Desenho dos itens exclusivos (nucleo/colecao.gd -> pacote_beta): arte do item, moldura sobre a
# foto e adorno atrás do nome. Sem item equipado, nada muda no desenho de antes.

## Textura da arte de um item da Coleção (null se o id não tem arte).
static func tex_item(g, id: String) -> Texture2D:
	var COL = load("res://nucleo/colecao.gd")
	var arte: String = COL.arte_do_item(id)
	if arte == "" or not ResourceLoader.exists(arte):
		return null
	return g.ui_tex(arte) if g.has_method("ui_tex") else load(arte)


## Arte do item cabendo no retângulo, sem distorcer (miniatura da Coleção).
static func arte_item(g, id: String, r: Rect2, dim: bool = false) -> void:
	var tex := tex_item(g, id)
	if tex == null:
		return
	var esc := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var tam := Vector2(tex.get_width(), tex.get_height()) * esc
	g.draw_texture_rect(tex, Rect2(r.get_center() - tam * 0.5, tam), false,
		Color(0.45, 0.45, 0.5) if dim else Color.WHITE)


## Foto de perfil com a moldura equipada: a foto vira um círculo na abertura da moldura, no centro
## de r. A moldura passa um pouco de r (folga, em data/colecao.json). Sem moldura, é só a foto.
static func avatar_moldura(g, icone: String, cls: String, r: Rect2, moldura: String, dim: bool = false) -> void:
	var tex := tex_item(g, moldura) if moldura != "" else null
	if tex == null:
		avatar(g, icone, cls, r, dim)
		return
	var rects: Array = load("res://nucleo/colecao.gd").rects_moldura(moldura, r, tex.get_size())
	foto_redonda(g, icone, cls, rects[1], dim)
	var arte: Texture2D = MOLDURA.reduzida(g, tex, moldura, (rects[0] as Rect2).size.x)
	g.draw_texture_rect(arte, rects[0], false, Color(0.6, 0.6, 0.65) if dim else Color.WHITE)


## Foto em círculo dentro da moldura: imagem de perfil escolhida ou o rosto do herói `cls`.
static func foto_redonda(g, icone: String, cls: String, r: Rect2, dim: bool = false) -> void:
	var COL = load("res://nucleo/colecao.gd")
	icone = COL.icone_ou_heroi(icone, cls)
	var heroi: String = COL.heroi_icone(icone)
	var arte: String = COL.arte_icone(icone)
	if heroi != "":
		cls = heroi
	g.draw_circle(r.get_center(), r.size.x * 0.5, Color(0.05, 0.07, 0.15), true, -1.0, true)
	var tex: Texture2D = null
	var src := Rect2()
	var chave := arte
	if arte != "" and ResourceLoader.exists(arte):
		tex = g.ui_tex(arte) if g.has_method("ui_tex") else load(arte)
		if tex != null:
			var lado := minf(tex.get_width(), tex.get_height())
			src = Rect2((tex.get_size() - Vector2(lado, lado)) * 0.5, Vector2(lado, lado))
	else:   # o mesmo rosto do placar
		chave = caminho_rosto(cls)
		tex = rosto(cls)
		if tex != null:
			src = Rect2(Vector2.ZERO, tex.get_size())
	if tex != null:
		g.draw_texture_rect(MOLDURA.redonda(g, tex, chave, src, r.size.x), r, false, Color(0.45, 0.45, 0.5) if dim else Color.WHITE)


## Adorno de nome equipado: desenha a faixa e devolve o espaço livre onde o nome deve entrar.
## Sem adorno, devolve o próprio r.
static func adorno_atras(g, id: String, r: Rect2, mod: Color = Color.WHITE) -> Rect2:
	var tex := tex_item(g, id) if id != "" else null
	if tex == null:
		return r
	var rects: Array = load("res://nucleo/colecao.gd").rects_adorno(id, r, tex.get_size())
	g.draw_texture_rect(MOLDURA.reduzida(g, tex, id, (rects[0] as Rect2).size.x), rects[0], false, mod)
	return rects[1]


static var _leques := {}   # 3 a 48 triângulos, sem retriangular a recarga a cada quadro


static func pie(g, c: Vector2, r: float, frac: float, col: Color) -> void:
	if frac <= 0.0:
		return
	frac = minf(frac, 1.0)
	var n := maxi(3, int(48.0 * frac))
	if not _leques.has(n):
		var indices := PackedInt32Array()
		for i in n:
			indices.append(0)   # centro
			indices.append(i + 1)
			indices.append(i + 2)
		_leques[n] = indices
	var pts := PackedVector2Array()
	pts.resize(n + 2)
	pts[0] = c
	for i in range(n + 1):
		var a := -PI * 0.5 + TAU * frac * float(i) / float(n)
		pts[i + 1] = c + Vector2.from_angle(a) * r
	RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(), _leques[n], pts, PackedColorArray([col]))


static func icon(g, idx: int, c: Vector2, col: Color) -> void:
	var dark := Color(0, 0, 0, 0.6)
	match idx:
		0:
			g.draw_arc(c, 13.0, -2.4, 0.7, 14, dark, 7.0)
			g.draw_arc(c, 13.0, -2.4, 0.7, 14, col, 4.0)
			g.draw_line(c + Vector2(-8, 9), c + Vector2(10, -10), col, 3.0)
		1:
			var pts := PackedVector2Array([c + Vector2(0, 14)])
			for i in range(9):
				var a := -PI * 0.5 - 0.8 + 1.6 * float(i) / 8.0
				pts.append(c + Vector2(cos(a), sin(a)) * 18.0 + Vector2(0, 6))
			g.draw_colored_polygon(pts, col)
		2:
			var d := PackedVector2Array([c + Vector2(0, -15), c + Vector2(13, -5), c + Vector2(9, 11), c + Vector2(0, 17), c + Vector2(-9, 11), c + Vector2(-13, -5)])
			g.draw_colored_polygon(d, col)
			g.draw_polyline(d + PackedVector2Array([d[0]]), dark, 2.0)
		3:
			var s := PackedVector2Array()
			for i in range(16):
				var rr := 19.0 if i % 2 == 0 else 7.0
				var a := -PI * 0.5 + TAU * float(i) / 16.0
				s.append(c + Vector2(cos(a), sin(a)) * rr)
			g.draw_colored_polygon(s, col)
		4:
			for k in range(2):
				var o := Vector2(-6.0 + k * 11.0, 0)
				g.draw_polyline(PackedVector2Array([c + o + Vector2(-5, -11), c + o + Vector2(5, 0), c + o + Vector2(-5, 11)]), col, 4.0)
		5:
			# frasco de poção: gargalo + corpo redondo + brilho
			g.draw_rect(Rect2(c + Vector2(-3, -15), Vector2(6, 8)), col.darkened(0.35))
			g.draw_circle(c + Vector2(0, 5), 11.0, col)
			g.draw_circle(c + Vector2(0, 6), 7.5, col.lightened(0.3))
			g.draw_rect(Rect2(c + Vector2(-6, -1), Vector2(3, 7)), Color(1, 1, 1, 0.55))


# arte da skill idx (0 M1, 1 Q, 2 E, 3 R, 4 SHIFT) do herói; 5 (poção) e herói sem arte = null
# SVG de traço perde o alfa no importador, então o ícone do Ponteiro carrega
# direto do arquivo modular em tempo de execução, com cache por caminho.
static var _tex_svg_cache: Dictionary = {}

## Arte lida com suavização: a tela do jogo desenha sem suavizar, e arte grande reduzida serrilhava.
static var _suaves: Dictionary = {}

static func tex_suave(caminho: String) -> Texture2D:
	if not _suaves.has(caminho):
		var ct: CanvasTexture = null
		if ResourceLoader.exists(caminho):
			ct = CanvasTexture.new()
			ct.diffuse_texture = load(caminho)
			ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_suaves[caminho] = ct
	return _suaves[caminho]


## Frasco da poção ("cura" ou "escudo"); pb = versão preto e branco da recarga.
static func arte_pocao(tipo: String, pb := false) -> Texture2D:
	return tex_suave("res://assets/ui/icones/pocao_%s%s.png" % [tipo, "_pb" if pb else ""])


static func tex_svg(caminho: String) -> Texture2D:
	if _tex_svg_cache.has(caminho):
		return _tex_svg_cache[caminho]
	var img := Image.new()
	var tex: Texture2D = null
	if img.load_svg_from_buffer(FileAccess.get_file_as_bytes(caminho), 8.0) == OK:
		tex = ImageTexture.create_from_image(img)
	_tex_svg_cache[caminho] = tex
	return tex


static var _icones_skill_cfg: Dictionary = {}

static func icones_skill_cfg() -> Dictionary:
	if _icones_skill_cfg.is_empty() and FileAccess.file_exists("res://data/icones_skill_svg.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/icones_skill_svg.json"))
		if d is Dictionary:
			_icones_skill_cfg = d
	return _icones_skill_cfg


static var _icones_pintados_cfg: Dictionary = {}

static func icones_pintados_cfg() -> Dictionary:
	if _icones_pintados_cfg.is_empty() and FileAccess.file_exists("res://data/icones_skill_pintados.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/icones_skill_pintados.json"))
		if d is Dictionary:
			_icones_pintados_cfg = d
	return _icones_pintados_cfg


# caminho do PNG pintado aprovado, modular em data/icones_skill_pintados.json
# (trocar arquivo ou caminho troca o icone sem codigo; _pb = cooldown)
static func caminho_icone_pintado(cls: String, tecla: String, forma: int = 0, preto_branco: bool = false) -> String:
	var heroi: Dictionary = icones_pintados_cfg().get("herois", {}).get(cls, {})
	var caminho := ""
	if cls == "aion":
		caminho = str(heroi.get("ponteiro" if forma == 1 else "tecelao", {}).get(tecla, ""))
	else:
		caminho = str(heroi.get("raijin" if forma == 1 and heroi.has("raijin") else "icones", {}).get(tecla, ""))
	if preto_branco and caminho.ends_with(".png"):
		caminho = caminho.trim_suffix(".png") + "_pb.png"
	return caminho


# caminho SVG mono cor da skill, modular em data/icones_skill_svg.json
static func caminho_icone_skill(cls: String, tecla: String, forma: int = 0) -> String:
	var heroi: Dictionary = icones_skill_cfg().get("herois", {}).get(cls, {})
	if cls == "aion":
		return str(heroi.get("ponteiro" if forma == 1 else "tecelao", {}).get(tecla, ""))
	return str(heroi.get("icones", {}).get(tecla, ""))


# Imagens de skill, passiva e forma já achadas. A barra de skills pede todas em todo quadro, e achar de novo
# era perguntar ao disco se o arquivo existe dezenas de vezes por quadro.
static var _arte_achada: Dictionary = {}

static func _guardar_arte(chave: String, tex: Texture2D) -> Texture2D:
	if tex != null:
		_arte_achada[chave] = tex
	return tex


static func arte_skill(g, cls: String, idx: int, forma: int = 0, preto_branco: bool = false) -> Texture2D:
	if idx < 0 or idx > 4:
		return null
	var chave := "%s%d%d%d" % [cls, idx, forma, int(preto_branco)]
	if _arte_achada.has(chave):
		return _arte_achada[chave]
	return _guardar_arte(chave, _achar_arte_skill(g, cls, idx, forma, preto_branco))


static func _achar_arte_skill(g, cls: String, idx: int, forma: int, preto_branco: bool) -> Texture2D:
	var pintado := caminho_icone_pintado(cls, ["b", "q", "e", "r", "s"][idx], forma, preto_branco)
	if pintado != "" and ResourceLoader.exists(pintado):   # no jogo exportado o PNG só existe como recurso importado
		return g.ui_tex(pintado)
	var caminho := caminho_icone_skill(cls, ["b", "q", "e", "r", "s"][idx], forma)
	if caminho != "" and FileAccess.file_exists(caminho):
		return tex_svg(caminho)
	var prefixo := "aionm" if cls == "aion" and forma == 1 else cls
	var t: Texture2D = g.ui_tex("res://assets/ui/skills/%s_%s%s.png" % [prefixo, ["b", "q", "e", "r", "s"][idx], "_pb" if preto_branco else ""])
	if t == null:
		var sel = load("res://interface/ui_select.gd")
		if sel.SK_ICONES.has(cls):
			t = load("res://interface/ui_cards.gd").arte_carta(str(sel.SK_ICONES[cls][idx]))
	return t


## Forma do herói agora: o Aion e o Sirius trocam de kit com o C. Os outros têm uma só.
static func forma_de(m) -> int:
	return int(m.aion_forma) if m.cls == "aion" else (int(m.sirius_forma) if m.cls == "sirius" else 0)


# passiva do heroi (6o icone da folha) e C do Aion (trocar de forma, metade
# ranged metade melee). Arquivo trocavel em assets/ui/skills/, sem codigo.
static func arte_passiva(g, cls: String, forma: int = 0, preto_branco: bool = false) -> Texture2D:
	var chave := "%sp%d%d" % [cls, forma, int(preto_branco)]
	if _arte_achada.has(chave):
		return _arte_achada[chave]
	return _guardar_arte(chave, _achar_arte_passiva(g, cls, forma, preto_branco))


static func _achar_arte_passiva(g, cls: String, forma: int, preto_branco: bool) -> Texture2D:
	var pintado := caminho_icone_pintado(cls, "p", forma, preto_branco)
	if pintado != "" and ResourceLoader.exists(pintado):   # no jogo exportado o PNG só existe como recurso importado
		return g.ui_tex(pintado)
	var caminho := caminho_icone_skill(cls, "p", forma)
	if caminho != "" and FileAccess.file_exists(caminho) and not preto_branco:
		return tex_svg(caminho)
	var prefixo := "aionm" if cls == "aion" and forma == 1 else cls
	return g.ui_tex("res://assets/ui/skills/%s_p%s.png" % [prefixo, "_pb" if preto_branco else ""])


# Fatia do icone, do mesmo jeito da varredura das skills: comeca no topo e anda no sentido horario.
static func fatia_icone(g, tex: Texture2D, c: Vector2, lado: float, frac_ini: float, frac_fim: float) -> void:
	if tex == null or frac_fim <= frac_ini + 0.001:
		return
	var meio := lado * 0.5
	var origem := c - Vector2(meio, meio)
	var pts := PackedVector2Array([c])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	var cols := PackedColorArray([Color.WHITE])
	var passos := maxi(3, int(ceil(48.0 * (frac_fim - frac_ini))))
	for i in range(passos + 1):
		var f := frac_ini + (frac_fim - frac_ini) * float(i) / float(passos)
		var a := -PI * 0.5 + TAU * f
		var p := c + Vector2(cos(a), sin(a)) * meio
		pts.append(p)
		uvs.append((p - origem) / lado)
		cols.append(Color.WHITE)
	g.draw_polygon(pts, cols, uvs, tex)


# Passiva com tempo: a parte ainda ativa fica colorida, a parte ja gasta fica preto e branco,
# e a linha branca marca a varredura, como no cooldown das skills.
static func desenhar_passiva_tempo(g, m, c: Vector2, frac: float) -> void:
	var forma := forma_de(m)
	var arte: Texture2D = arte_passiva(g, m.cls, forma, false)
	var arte_pb: Texture2D = arte_passiva(g, m.cls, forma, true)
	var lado := 22.0
	var cheio := clampf(frac, 0.0, 1.0)
	if arte == null and arte_pb == null:
		var base_t: Transform2D = g.tela_base()
		g.draw_set_transform_matrix(base_t * Transform2D(0.0, Vector2(0.55, 0.55), 0.0, c * 0.45))
		icon(g, 3, c, Color(0.55, 0.55, 0.55) if cheio < 1.0 else CLS_COL[m.cls].lightened(0.25))
		g.draw_set_transform_matrix(base_t)
	elif cheio >= 0.999 or arte_pb == null:
		g.draw_texture_rect(arte if arte != null else arte_pb, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false)
	elif cheio <= 0.001:
		g.draw_texture_rect(arte_pb, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false)
	else:
		g.draw_texture_rect(arte_pb, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false)
		fatia_icone(g, arte if arte != null else arte_pb, c, lado, 0.0, cheio)
	if cheio < 0.999:
		var ang := -PI * 0.5 + TAU * cheio
		g.draw_line(c, c + Vector2(cos(ang), sin(ang)) * 11.0, Color.WHITE, 1.6, true)
		g.draw_arc(c, 13.5, -PI * 0.5, -PI * 0.5 + TAU * cheio, 28, Color.WHITE, 1.8, true)


static func arte_forma(g, forma: int = 0, preto_branco: bool = false, cls := "aion") -> Texture2D:
	if cls != "aion":
		return g.ui_tex(caminho_icone_pintado(cls, "c", forma, preto_branco))
	var chave := "forma%d%d" % [forma, int(preto_branco)]
	if _arte_achada.has(chave):
		return _arte_achada[chave]
	var caminho := caminho_icone_skill("aion", "c", forma)
	if caminho != "" and FileAccess.file_exists(caminho):
		return _guardar_arte(chave, tex_svg(caminho))
	return _guardar_arte(chave, g.ui_tex("res://assets/ui/skills/%s_f%s.png" % ["aionm" if forma == 1 else "aion", "_pb" if preto_branco else ""]))



# Icones simples de vetor do HUD: cor predominante, simbolo por tecla, flash e pop
# ficam em data/icones_hud.json. Trocar o JSON troca moldura e simbolo sem codigo.
static func icones_cfg() -> Dictionary:
	if _icones_cfg.is_empty() and FileAccess.file_exists("res://data/icones_hud.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/icones_hud.json"))
		if d is Dictionary:
			_icones_cfg = d
	return _icones_cfg


static func _cor_cfg(valor, padrao: Color) -> Color:
	var texto := str(valor)
	return Color.html(texto) if texto.begins_with("#") and texto.length() >= 7 else padrao


static var _heroi_icones: Dictionary = {}   # já montado, por herói: é pedido várias vezes por quadro

## Só para leitura: o mesmo dicionário volta para todo mundo.
static func heroi_icones(cls: String) -> Dictionary:
	if _heroi_icones.has(cls):
		return _heroi_icones[cls]
	var d: Dictionary = icones_cfg().get("herois", {}).get(cls, {}).duplicate()
	if cls == "aion" and not d.has("arte_ponteiro_svg"):
		var sim: Dictionary = {} 
		if FileAccess.file_exists("res://data/simbolos.json"):
			sim = JSON.parse_string(FileAccess.get_file_as_string("res://data/simbolos.json"))
		d["arte_ponteiro_svg"] = sim.get("aion_ponteiro", "")
	_heroi_icones[cls] = d
	return d


static func cor_predominante(cls: String) -> Color:
	return _cor_cfg(heroi_icones(cls).get("cor_predominante", ""), CLS_COL.get(cls, GOLD))


static func simbolo_skill(cls: String, idx: int, forma: int = 0) -> String:
	var heroi := heroi_icones(cls)
	if idx == 6:
		# tecla C do Aion: símbolo da forma atual em herois.aion.forma do JSON
		var f: Dictionary = heroi.get("forma", {})
		return str(f.get("ponteiro" if forma == 1 else "tecelao", {}).get("simbolo", "espada_ponteiro" if forma == 1 else "circulos_tecelao"))
	var chave := "simbolos_melee" if forma == 1 and heroi.has("simbolos_melee") else "simbolos"
	return str(heroi.get(chave, {}).get(["b", "q", "e", "r", "s"][idx], "")) if idx >= 0 and idx <= 4 else ""


# arte da forma do Aion (tecla C): caminho modular em data/icones_hud.json
# herois.aion.forma.tecelao.arte / ponteiro.arte. Vazio ou arquivo faltando =
# símbolo vetor de reserva. Trocar a arte depois é só pôr o PNG e o caminho.
static func arte_forma_aion(g, forma: int) -> Texture2D:
	var f: Dictionary = heroi_icones("aion").get("forma", {})
	var caminho := str(f.get("ponteiro" if forma == 1 else "tecelao", {}).get("arte", ""))
	if caminho == "" or not FileAccess.file_exists(caminho):
		return null
	if caminho.ends_with(".svg"):
		return tex_svg(caminho)
	return g.ui_tex(caminho) if g.has_method("ui_tex") else load(caminho)


static func _p(c: Vector2, r: float, x: float, y: float) -> Vector2:
	return c + Vector2(x, y) * r


static func _linha(g, c: Vector2, r: float, pts: Array, col: Color, esp: float = 0.17) -> void:
	var v := PackedVector2Array()
	for q in pts:
		v.append(_p(c, r, q.x, q.y))
	g.draw_polyline(v, col, maxf(2.2, r * esp), true)


static func _poligono(g, c: Vector2, r: float, pts: Array, col: Color) -> void:
	var v := PackedVector2Array()
	for q in pts:
		v.append(_p(c, r, q.x, q.y))
	g.draw_colored_polygon(v, col)


static func _flecha(g, c: Vector2, r: float, de: Vector2, ate: Vector2, col: Color) -> void:
	_linha(g, c, r, [de, ate], col, 0.16)
	var dir := (ate - de).normalized()
	var lado := Vector2(-dir.y, dir.x)
	_poligono(g, c, r, [ate + dir * 0.18, ate - dir * 0.16 + lado * 0.18, ate - dir * 0.16 - lado * 0.18], col)


# Simbolo chapado, traco grosso e uma ideia so, para ler no tamanho pequeno do HUD.
static func simbolo_vetor(g, nome: String, c: Vector2, r: float, col: Color, destaque: Color, fundo: Color) -> void:
	match nome:
		"combo_espada", "espada_ponteiro":
			_poligono(g, c, r, [Vector2(0.58, -0.62), Vector2(0.34, -0.18), Vector2(-0.08, 0.24), Vector2(-0.28, 0.04)], col)
			_linha(g, c, r, [Vector2(-0.42, 0.08), Vector2(0.02, 0.52)], destaque, 0.18)
			_linha(g, c, r, [Vector2(-0.18, 0.28), Vector2(-0.52, 0.62)], col, 0.2)
			_linha(g, c, r, [Vector2(-0.62, -0.28), Vector2(-0.28, -0.58)], destaque, 0.14)
		"golpe_sismico":
			_poligono(g, c, r, [Vector2(0.08, -0.68), Vector2(0.3, -0.2), Vector2(0.08, 0.18), Vector2(-0.14, -0.2)], col)
			_linha(g, c, r, [Vector2(-0.68, 0.42), Vector2(-0.3, 0.3), Vector2(-0.08, 0.58), Vector2(0.2, 0.32), Vector2(0.68, 0.46)], destaque, 0.18)
		"escudo":
			_poligono(g, c, r, [Vector2(0, -0.66), Vector2(0.52, -0.42), Vector2(0.44, 0.28), Vector2(0, 0.68), Vector2(-0.44, 0.28), Vector2(-0.52, -0.42)], col)
			_poligono(g, c, r, [Vector2(0, -0.38), Vector2(0.28, -0.24), Vector2(0.23, 0.18), Vector2(0, 0.42), Vector2(-0.23, 0.18), Vector2(-0.28, -0.24)], destaque)
		"quebra_terra", "terremoto":
			_linha(g, c, r, [Vector2(-0.7, 0.48), Vector2(-0.34, 0.34), Vector2(-0.12, 0.62), Vector2(0.14, 0.3), Vector2(0.42, 0.56), Vector2(0.7, 0.4)], col, 0.18)
			_linha(g, c, r, [Vector2(0, -0.66), Vector2(-0.12, -0.28), Vector2(0.16, -0.06), Vector2(-0.02, 0.34)], destaque, 0.2)
			_linha(g, c, r, [Vector2(-0.5, -0.42), Vector2(-0.28, -0.12)], col, 0.14)
			_linha(g, c, r, [Vector2(0.52, -0.44), Vector2(0.3, -0.14)], col, 0.14)
		"investida":
			_linha(g, c, r, [Vector2(-0.58, -0.5), Vector2(-0.05, 0), Vector2(-0.58, 0.5)], col, 0.22)
			_linha(g, c, r, [Vector2(-0.08, -0.5), Vector2(0.45, 0), Vector2(-0.08, 0.5)], destaque, 0.22)
		"arco_flecha":
			g.draw_arc(c + Vector2(-0.18, 0) * r, r * 0.58, -1.25, 1.25, 24, col, maxf(2.4, r * 0.17), true)
			_flecha(g, c, r, Vector2(-0.42, 0.42), Vector2(0.48, -0.42), destaque)
		"flecha_perfurante":
			_linha(g, c, r, [Vector2(0, -0.48), Vector2(0.42, 0), Vector2(0, 0.48), Vector2(-0.42, 0), Vector2(0, -0.48)], col, 0.14)
			_flecha(g, c, r, Vector2(-0.66, 0.48), Vector2(0.52, -0.48), destaque)
		"armadilha_espinhos":
			_linha(g, c, r, [Vector2(-0.68, 0.52), Vector2(0.68, 0.52)], col, 0.18)
			for x in [-0.45, -0.15, 0.15, 0.45]:
				_poligono(g, c, r, [Vector2(x - 0.13, 0.48), Vector2(x, -0.42), Vector2(x + 0.13, 0.48)], destaque if x == -0.15 or x == 0.15 else col)
		"chuva_flechas":
			for x in [-0.42, 0.0, 0.42]:
				_flecha(g, c, r, Vector2(x - 0.22, -0.58), Vector2(x + 0.18, 0.42), col if x == 0.0 else destaque)
		"rolamento", "passo_anterior":
			g.draw_arc(c, r * 0.52, 0.45, TAU - 0.75, 36, col, maxf(2.6, r * 0.2), true)
			_poligono(g, c, r, [Vector2(0.62, -0.2), Vector2(0.18, -0.3), Vector2(0.42, 0.14)], destaque)
			if nome == "passo_anterior":
				_linha(g, c, r, [Vector2(0, 0), Vector2(0, -0.34)], destaque, 0.16)
				_linha(g, c, r, [Vector2(0, 0), Vector2(-0.28, 0.12)], destaque, 0.16)
		"estilhaco_gelo":
			_poligono(g, c, r, [Vector2(0.12, -0.7), Vector2(0.42, -0.08), Vector2(0.08, 0.68), Vector2(-0.34, 0.12), Vector2(-0.22, -0.42)], col)
			_linha(g, c, r, [Vector2(0.1, -0.5), Vector2(0.02, 0.42)], destaque, 0.13)
		"lanca_gelo":
			_poligono(g, c, r, [Vector2(0.58, -0.62), Vector2(0.3, 0.02), Vector2(-0.3, 0.5), Vector2(-0.5, 0.3), Vector2(0.02, -0.3)], col)
			_linha(g, c, r, [Vector2(-0.34, 0.34), Vector2(-0.62, 0.62)], destaque, 0.18)
		"muralha_gelo":
			for x in [-0.42, 0.0, 0.42]:
				_poligono(g, c, r, [Vector2(x - 0.2, 0.58), Vector2(x, -0.58 if x == 0.0 else -0.34), Vector2(x + 0.2, 0.58)], col if x == 0.0 else destaque)
		"zero_absoluto":
			for i in range(6):
				var dir := Vector2(cos(TAU * i / 6.0 - PI * 0.5), sin(TAU * i / 6.0 - PI * 0.5))
				_linha(g, c, r, [Vector2.ZERO, dir * 0.62], col, 0.16)
				_linha(g, c, r, [dir * 0.42, dir * 0.62 + Vector2(-dir.y, dir.x) * 0.18], destaque, 0.12)
			g.draw_circle(c, r * 0.16, destaque)
		"blink":
			_poligono(g, c, r, [Vector2(0, -0.68), Vector2(0.2, -0.2), Vector2(0.68, 0), Vector2(0.2, 0.2), Vector2(0, 0.68), Vector2(-0.2, 0.2), Vector2(-0.68, 0), Vector2(-0.2, -0.2)], col)
			g.draw_circle(c, r * 0.15, destaque)
		"orbes":
			g.draw_circle(_p(c, r, -0.3, 0.16), r * 0.34, col)
			g.draw_circle(_p(c, r, 0.3, -0.2), r * 0.4, destaque)
			g.draw_circle(_p(c, r, 0.18, -0.34), r * 0.12, fundo)
		"corrente_almas":
			g.draw_arc(_p(c, r, -0.3, -0.26), r * 0.3, 0, TAU, 28, col, maxf(2.4, r * 0.17), true)
			g.draw_arc(_p(c, r, 0.24, 0.24), r * 0.3, 0, TAU, 28, destaque, maxf(2.4, r * 0.17), true)
			_linha(g, c, r, [Vector2(-0.12, -0.08), Vector2(0.08, 0.08)], col, 0.16)
		"portal_sombrio":
			_poligono(g, c, r, [Vector2(0, -0.68), Vector2(0.48, 0), Vector2(0, 0.68), Vector2(-0.48, 0)], col)
			_poligono(g, c, r, [Vector2(0, -0.4), Vector2(0.24, 0), Vector2(0, 0.4), Vector2(-0.24, 0)], fundo)
			g.draw_circle(c, r * 0.13, destaque)
		"eclipse":
			g.draw_circle(c, r * 0.56, col)
			g.draw_circle(_p(c, r, 0.24, -0.16), r * 0.46, fundo)
			g.draw_arc(c, r * 0.62, 0, TAU, 40, destaque, maxf(2.2, r * 0.13), true)
		"nevoa":
			for linha in range(3):
				var pts: Array = []
				for i in range(13):
					var x := -0.66 + 1.32 * float(i) / 12.0
					pts.append(Vector2(x, -0.34 + linha * 0.34 + sin(float(i) * 1.15 + linha) * 0.1))
				_linha(g, c, r, pts, col if linha == 1 else destaque, 0.17)
		"martelo":
			_linha(g, c, r, [Vector2(-0.5, 0.62), Vector2(0.18, -0.12)], col, 0.22)
			_poligono(g, c, r, [Vector2(-0.08, -0.62), Vector2(0.62, -0.38), Vector2(0.44, 0.08), Vector2(-0.26, -0.16)], destaque)
		"rugido":
			_poligono(g, c, r, [Vector2(-0.62, -0.28), Vector2(-0.18, 0), Vector2(-0.62, 0.28)], col)
			for raio in [0.34, 0.56]:
				g.draw_arc(c + Vector2(-0.12, 0) * r, r * raio, -0.85, 0.85, 24, destaque, maxf(2.4, r * 0.17), true)
		"colosso":
			g.draw_circle(_p(c, r, 0, -0.42), r * 0.24, col)
			_poligono(g, c, r, [Vector2(-0.52, 0.62), Vector2(-0.36, -0.12), Vector2(0.36, -0.12), Vector2(0.52, 0.62), Vector2(0.18, 0.62), Vector2(0.1, 0.18), Vector2(-0.1, 0.18), Vector2(-0.18, 0.62)], destaque)
		"avalanche":
			_poligono(g, c, r, [Vector2(-0.7, 0.58), Vector2(-0.08, -0.58), Vector2(0.58, 0.58)], col)
			_poligono(g, c, r, [Vector2(-0.08, -0.58), Vector2(0.16, -0.14), Vector2(-0.08, 0.02), Vector2(-0.3, -0.18)], destaque)
			g.draw_circle(_p(c, r, 0.48, -0.38), r * 0.17, destaque)
			g.draw_circle(_p(c, r, 0.62, -0.02), r * 0.13, col)
		"corte_duplo":
			g.draw_arc(c, r * 0.54, -2.25, 0.55, 28, col, maxf(2.8, r * 0.22), true)
			g.draw_arc(c, r * 0.54, 0.9, 3.7, 28, destaque, maxf(2.8, r * 0.22), true)
		"corte_x", "corte_curto":
			_linha(g, c, r, [Vector2(-0.56, -0.56), Vector2(0.56, 0.56)], col, 0.24)
			_linha(g, c, r, [Vector2(0.56, -0.56), Vector2(-0.56, 0.56)], destaque, 0.24)
		"marca_morte":
			_poligono(g, c, r, [Vector2(0, -0.7), Vector2(0.42, -0.18), Vector2(0.34, 0.42), Vector2(0, 0.7), Vector2(-0.34, 0.42), Vector2(-0.42, -0.18)], col)
			_poligono(g, c, r, [Vector2(0, -0.42), Vector2(0.13, 0), Vector2(0, 0.42), Vector2(-0.13, 0)], fundo)
			g.draw_circle(c, r * 0.13, destaque)
		"danca_laminas":
			for ang in [-0.75, 0.0, 0.75]:
				var dir := Vector2(sin(ang), -cos(ang))
				_poligono(g, c, r, [dir * 0.72, Vector2(-dir.y, dir.x) * 0.34, dir * -0.34], col if ang == 0.0 else destaque)
		"adaga_passo":
			_poligono(g, c, r, [Vector2(0.58, -0.6), Vector2(0.28, 0.02), Vector2(-0.12, 0.34), Vector2(-0.3, 0.14)], col)
			_linha(g, c, r, [Vector2(-0.62, -0.34), Vector2(-0.3, -0.34)], destaque, 0.15)
			_linha(g, c, r, [Vector2(-0.68, 0.02), Vector2(-0.34, 0.02)], destaque, 0.15)
			_linha(g, c, r, [Vector2(-0.58, 0.38), Vector2(-0.28, 0.38)], destaque, 0.15)
		"ponteiro_relogio", "corte_segundo":
			g.draw_arc(c, r * 0.58, 0, TAU, 40, col, maxf(2.5, r * 0.17), true)
			_linha(g, c, r, [Vector2(0, 0), Vector2(0, -0.42)], destaque, 0.18)
			_linha(g, c, r, [Vector2(0, 0), Vector2(0.34, 0.18)], destaque, 0.18)
			if nome == "corte_segundo":
				_linha(g, c, r, [Vector2(-0.62, 0.58), Vector2(0.62, -0.58)], col, 0.14)
		"circulos_tecelao":
			# Tecelão: dois círculos de conjuração, um em cada mão
			g.draw_arc(_p(c, r, -0.34, 0.05), r * 0.34, 0, TAU, 32, col, maxf(2.4, r * 0.15), true)
			g.draw_arc(_p(c, r, 0.34, 0.05), r * 0.34, 0, TAU, 32, col, maxf(2.4, r * 0.15), true)
			g.draw_circle(_p(c, r, -0.34, 0.05), r * 0.11, destaque)
			g.draw_circle(_p(c, r, 0.34, 0.05), r * 0.11, destaque)
			_linha(g, c, r, [Vector2(0, -0.62), Vector2(0, -0.28)], destaque, 0.15)
			g.draw_circle(_p(c, r, 0, -0.68), r * 0.09, destaque)
		"bolha_tempo":
			g.draw_arc(c, r * 0.6, 0, TAU, 40, col, maxf(2.5, r * 0.16), true)
			_poligono(g, c, r, [Vector2(-0.26, -0.38), Vector2(0.26, -0.38), Vector2(0.05, 0), Vector2(0.26, 0.38), Vector2(-0.26, 0.38), Vector2(-0.05, 0)], destaque)
		"fim_eras":
			g.draw_arc(c, r * 0.58, -0.5, TAU - 1.0, 40, col, maxf(2.8, r * 0.2), true)
			_poligono(g, c, r, [Vector2(0.42, -0.62), Vector2(0.54, -0.28), Vector2(0.88, -0.24), Vector2(0.6, -0.02), Vector2(0.7, 0.3), Vector2(0.42, 0.1), Vector2(0.16, 0.3), Vector2(0.24, -0.02), Vector2(-0.02, -0.24), Vector2(0.32, -0.28)], destaque)
			_linha(g, c, r, [Vector2(-0.3, 0.34), Vector2(0.08, -0.12)], col, 0.16)
		_:
			g.draw_circle(c, r * 0.42, col)
			g.draw_circle(c, r * 0.18, destaque)


static func slot(g, m, idx: int, c: Vector2, r: float, compact: bool = false) -> void:
	var cd: Dictionary = g.CLS[m.cls]
	var t := Time.get_ticks_msec() / 1000.0
	var col: Color = cor_predominante(m.cls)
	var frac := 0.0
	var secs := 0.0
	var ready := true
	var label := ""
	match idx:
		0:
			var bs: Dictionary = g.sk(m, "b")
			var bcd := maxf(float(bs.get("recarga", BCD.get(m.cls, 0.4))), float(bs.get("recarga_final", 0.0)))
			secs = m.cd["b"]
			frac = clampf(m.cd["b"] / bcd, 0.0, 1.0)
			ready = m.cd["b"] <= 0.0
		1, 2, 4:
			var k: String = ["", "q", "e", "", "s"][idx]
			secs = m.cd[k]
			frac = clampf(m.cd[k] / maxf(0.1, cd[k]), 0.0, 1.0)
			ready = m.cd[k] <= 0.0
		3:
			ready = g.ult_ready(m)
			var rcd: float = m.cd.get("r", 0.0)
			if rcd > 0.0:
				secs = rcd
				frac = clampf(rcd / maxf(0.1, float(g.sk(m, "r").get("recarga", 40.0))), 0.0, 1.0)
			else:
				frac = 1.0 - clampf(m.ult / 100.0, 0.0, 1.0)
				label = "" if ready else "%d%%" % int(m.ult)
			if m.cls == "vorana" and float(m.chg_t.get("vult_n", 0.0)) > 0.0:
				# dashes da ult que ainda faltam; a varredura é o tempo que resta para usar
				secs = 0.0
				ready = true
				frac = 0.0
				label = "x%d" % int(m.chg_t["vult_n"])
			elif m.cls == "aurelia" and g.SK["aurelia"].na_ult(m):
				# transformado: quanto falta, e o R de novo solta o acumulado
				secs = 0.0
				ready = true
				frac = 0.0
				label = "%d s" % ceili(float(m.chg_t["au_r"]))
		6:
			# tecla C do Aion: recarga da troca de forma (balance aion.skills.f)
			secs = float(m.cd.get("f", 0.0))
			frac = clampf(secs / maxf(0.1, float(g.sk(m, "f").get("recarga", 6.0))), 0.0, 1.0)
			ready = secs <= 0.0
		5:
			secs = m.cd.get("p", 0.0)
			frac = clampf(m.cd.get("p", 0.0) / maxf(0.1, float(g.BAL.get("pocao", {}).get("recarga", 40.0))), 0.0, 1.0)
			ready = m.cd.get("p", 0.0) <= 0.0
	var sem_energia := false
	if m.cls == "sirius" and idx != 5:
		# sem energia para a tecla, ou ult na forma humana: apagada, mesmo sem recarga
		sem_energia = not g.SK["sirius"].pode(g, m, ["b", "q", "e", "r", "s", "", "f"][idx])
		ready = ready and not sem_energia
		if idx == 3 and g.SK["sirius"].na_ult(m):
			ready = true
			frac = 0.0
			label = "%d s" % ceili(maxf(0.0, float(m.sirius_feixe[1]) - g.gtime))
		elif idx == 1 and g.SK["sirius"].lobo(m) and g.SK["sirius"].orbe(g, m) != null:
			ready = true
			secs = 0.0
			frac = 0.0
			label = "Q"
	if idx == 2 and m.blk:
		ready = true
		frac = 0.0
		label = "ATIVO"
	# Simbolo simples de vetor, moldura na cor predominante do heroi em data/icones_hud.json.
	# Indisponivel fica preto e branco com varredura. Ao voltar, cor, flash branco e pop.
	var cfg := icones_cfg()
	var forma := forma_de(m)
	var estado_chave := "%s_%d_%d" % [m.cls, idx, forma]
	var estado: Dictionary = _slot_estado.get(estado_chave, {})
	if estado.has("pronto") and not bool(estado["pronto"]) and ready:
		estado["flash"] = t
		if idx == 3:
			var fb = load("res://combate/feedback.gd")
			g.sfx.play(str(fb.cfg().get("ult_som", "confirm_4")),
				fb.num("ult_som_volume_db", -8.0), fb.num("ult_som_pitch", 1.25))
	estado["pronto"] = ready
	_slot_estado[estado_chave] = estado
	var flash_dur := maxf(0.05, float(cfg.get("flash_duracao", 0.38)))
	var flash_t := clampf((t - float(estado.get("flash", -99.0))) / flash_dur, 0.0, 1.0)
	var flash := (1.0 - flash_t) if ready and estado.has("flash") else 0.0
	var pop := 1.0 + float(cfg.get("pop_escala", 0.24)) * sin(flash * PI) if flash > 0.0 else 1.0
	var rr := r * pop
	var cor_moldura := col
	if idx == 6:
		cor_moldura = cor_predominante(m.cls) if m.cls != "aion" else _cor_cfg(heroi_icones("aion").get("forma", {}).get("moldura", ""), GOLD)
	if idx == 5:
		cor_moldura = Color(0.95, 0.25, 0.30) if m.pocao_tipo == "cura" else Color(0.4, 0.7, 1.0)
	var fundo := Color(0.015, 0.02, 0.035, 0.96).lerp(Color(cor_moldura.r, cor_moldura.g, cor_moldura.b, 0.96), float(cfg.get("fundo_pronto_mistura", 0.22)))
	var simbolo := _cor_cfg(heroi_icones(m.cls).get("cor_simbolo", ""), Color.WHITE)
	var destaque := cor_moldura.lightened(0.28)
	if not ready:
		fundo = _cor_cfg(cfg.get("cooldown_fundo", ""), Color(0.02, 0.02, 0.02, 0.96))
		fundo.a = 0.96
		cor_moldura = _cor_cfg(cfg.get("cooldown_moldura", ""), Color(0.44, 0.46, 0.49))
		simbolo = _cor_cfg(cfg.get("cooldown_simbolo", ""), Color(0.95, 0.95, 0.95))
		destaque = Color(0.62, 0.62, 0.62)
	g.draw_circle(c + Vector2(0, 2.0), rr + 2.0, Color(0, 0, 0, 0.55))
	g.draw_circle(c, rr, fundo)
	if idx == 5:
		# frasco da poção escolhida; em recarga entra a versão preto e branco
		var frasco := arte_pocao(m.pocao_tipo, not ready)
		if frasco != null:
			var lado := rr * 1.95
			g.draw_texture_rect(frasco, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false,
				Color.WHITE if ready else Color(0.6, 0.6, 0.6))
	elif idx == 6 and m.cls == "aion" and arte_forma_aion(g, forma) != null:
		# arte da forma vinda do JSON modular; em recarga entra cinza (preto e branco)
		var arte := arte_forma_aion(g, forma)
		var lado := rr * 1.7
		g.draw_texture_rect(arte, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false,
			Color(0.55, 0.55, 0.55) if not ready else Color.WHITE)
	else:
		# icone minimalista da folha do heroi; cooldown usa a versao _pb
		# preto e branco, pronta volta a cor com flash e pop (abaixo)
		var arte: Texture2D = arte_forma(g, forma, not ready, m.cls) if idx == 6 else arte_skill(g, m.cls, idx, forma, not ready)
		if arte != null:
			var lado := rr * 1.72
			# SVG branco do Ponteiro tinge com a cor do símbolo, cinza na recarga
			# SVG mono cor branco tinge com a cor do simbolo do heroi, cinza na recarga
			var tinta_arte := simbolo if ready else Color(0.55, 0.55, 0.55)
			g.draw_texture_rect(arte, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, tinta_arte)
		else:
			simbolo_vetor(g, simbolo_skill(m.cls, idx, forma), c, rr * 0.78, simbolo, destaque, fundo)
	if not ready and frac > 0.0:
		# Varredura preta sobre o simbolo branco, borda branca marca o tempo que falta.
		pie(g, c, rr - 1.0, frac, Color(0, 0, 0, float(cfg.get("cooldown_varredura_alpha", 0.78))))
		var ang := -PI * 0.5 + TAU * frac
		g.draw_line(c, c + Vector2(cos(ang), sin(ang)) * (rr - 1.0), Color.WHITE, 2.0, true)
		g.draw_arc(c, rr + 2.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 40, Color.WHITE, 2.5, true)
	if flash > 0.0:
		g.draw_circle(c, rr, Color(1, 1, 1, 0.28 * flash))
		g.draw_arc(c, rr + 3.0 + (1.0 - flash) * 7.0, 0.0, TAU, 48, Color(1, 1, 1, 0.85 * flash), 3.0, true)
	if idx == 3 and ready:
		var fb = load("res://combate/feedback.gd")
		var pulso := 0.5 + 0.5 * sin(t * 7.0)
		g.draw_circle(c, rr + 4.0, Color(GOLD.r, GOLD.g, GOLD.b,
			fb.num("ult_brilho_alpha", 0.16) * (0.6 + 0.4 * pulso)))
		g.draw_arc(c, rr + fb.num("ult_anel_raio_extra_px", 5.0) + pulso * fb.num("ult_anel_pulso_px", 2.0),
			0.0, TAU, 48, Color(GOLD.r, GOLD.g, GOLD.b, 0.55 + 0.45 * pulso), 3.0, true)
	g.draw_arc(c, rr + 0.5, 0.0, TAU, 48, cor_moldura, float(cfg.get("espessura_moldura", 3.6)) if ready else 2.4, true)
	var fs := 13 if compact else 16
	if secs > 0.0 and idx != 0:
		text(g, "%.1f" % secs if secs < 10.0 else str(int(ceilf(secs))), c + Vector2(-r, fs * 0.38), fs, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, true)
	elif label != "":
		text(g, label, c + Vector2(-r, 4.0), 10 if compact else 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, true)
	# cargas: número no canto e um arco mostrando a próxima carga voltando
	var ck: String = ["", "q", "e", "r", "s", "", ""][idx]
	if ck != "" and g.max_charges(m, ck) > 1:
		var n: int = g.charges(m, ck)
		var mx: int = g.max_charges(m, ck)
		if n < mx:
			var full := float(g.sk(m, ck).get("recarga", 5.0))
			var pr := clampf(float(m.chg_t.get(ck, 0.0)) / maxf(0.1, full), 0.0, 1.0)
			g.draw_arc(c, r + 3.0, -PI * 0.5, -PI * 0.5 + TAU * pr, 32, cor_moldura if ready else Color.WHITE, 2.0)
		var bc := c + Vector2(r * 0.72, -r * 0.72)
		g.draw_circle(bc, 8.0, Color(0.05, 0.05, 0.09, 0.95))
		g.draw_arc(bc, 8.0, 0.0, TAU, 16, GOLD if n > 0 else Color(0.4, 0.42, 0.5), 1.5)
		text(g, str(n), bc + Vector2(-8.0, 4.0), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 16.0, true)
		# pipinhas no topo: uma por carga guardada, apagada a que ainda está voltando
		for i in mx:
			var pp := c + Vector2((float(i) - float(mx - 1) * 0.5) * 9.0, -r - 6.0)
			g.draw_circle(pp, 3.2, GOLD if i < n else Color(0.35, 0.37, 0.45, 0.9))
	# cartas de especialista (todos contra todos): skill travada ganha um X
	if idx in [0, 1, 2] and g.modv(m, "trava_" + ["b", "q", "e"][idx]) > 0.0:
		g.draw_circle(c, r, Color(0.05, 0.02, 0.03, 0.85))
		g.draw_line(c + Vector2(-r * 0.45, -r * 0.45), c + Vector2(r * 0.45, r * 0.45), Color(1.0, 0.35, 0.35, 0.9), 3.0)
		g.draw_line(c + Vector2(r * 0.45, -r * 0.45), c + Vector2(-r * 0.45, r * 0.45), Color(1.0, 0.35, 0.35, 0.9), 3.0)
	if m.cls == "sirius" and idx != 5:
		_slot_energia(g, m, idx, c, r, sem_energia)
	# Simbolo da bind centralizado abaixo da skill, sem cobrir a arte.
	desenhar_bind(g, idx, Vector2(c.x, c.y + r + _bind_num("deslocamento_y", 3.0) + _bind_num("altura", 15.0) * 0.5), ready)
	if compact:
		return
	if idx < 5:
		text(g, cd["keys"][idx], Vector2(c.x - 40.0, c.y + r + 28.0), 9, Color(0.8, 0.82, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 80.0)


# Sirius: custo de energia no canto de cada skill do lobo, cadeado na ult da forma humana e o mínimo do C.
static func _slot_energia(g, m, idx: int, c: Vector2, r: float, falta: bool) -> void:
	var S = g.SK["sirius"]
	if idx == 3 and not S.lobo(m):
		g.draw_circle(c, r * 0.44, Color(0.02, 0.03, 0.07, 0.86))
		var cor := GOLD if m.ult >= 100.0 else Color(0.72, 0.76, 0.86)   # dourado: a barra já encheu, falta virar Raijin
		g.draw_arc(c + Vector2(0, -r * 0.08), r * 0.15, PI, TAU, 16, cor, maxf(1.6, r * 0.08), true)
		g.draw_rect(Rect2(c.x - r * 0.22, c.y - r * 0.06, r * 0.44, r * 0.32), cor)
		return
	var custa: float = S.custo(g, m, ["b", "q", "e", "", "s", "", ""][idx]) if idx in [0, 1, 2, 4] else 0.0
	if idx == 3:
		custa = float(g.sk(m, "r").get("energia_minima", 30.0))
	elif idx == 6 and not S.lobo(m):
		custa = float(g.sk(m, "f").get("energia_minima", 40.0))
	if custa <= 0.0:
		return
	var p := c + Vector2(r * 0.70, -r * 0.70)
	g.draw_circle(p, 8.5, Color(0.03, 0.05, 0.12, 0.96))
	g.draw_arc(p, 8.5, 0.0, TAU, 20, Color(1.0, 0.36, 0.36) if falta else Color(0.42, 0.90, 1.0), 1.6, true)
	text(g, str(int(custa)), p + Vector2(-9.0, 4.0), 10, Color(1.0, 0.62, 0.6) if falta else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 18.0, true)


static func mini_hud(g, c: Vector2, r: float, col: Color, frac: float = 1.0) -> void:
	g.draw_circle(c + Vector2(0, 1.5), r + 1.5, Color(0, 0, 0, 0.5))
	g.draw_circle(c, r, Color(0.035, 0.09, 0.16, 0.92))
	g.draw_arc(c, r, 0.0, TAU, 32, Color(col, 0.9), 2.0)
	if frac < 1.0:
		g.draw_arc(c, r + 2.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(frac, 0.0, 1.0), 32, Color(col.lightened(0.3), 0.95), 2.5)


# Tooltip do HUD some se o heroi caiu, o menu abriu ou a janela perdeu o foco.
static func tooltip_pode_aparecer(g, m) -> bool:
	if m == null:
		return false
	if "hp" in m and float(m.hp) <= 0.0:
		return false
	if "pause_open" in g and bool(g.pause_open):
		return false
	if not FocoJanela.aceita_hover():
		return false
	if g.has_method("get_window"):
		var janela = g.get_window()
		if janela != null and not janela.has_focus():
			return false
	return true


static func hud_extras(g, m, base: Vector2, mp := Vector2(-999.0, -999.0)) -> void:
	# Direita menor: passiva do herói, cartas escolhidas e buffs ativos com tempo restante.
	var itens: Array = []
	var cc := STATUS.cc_principal(m)
	if not cc.is_empty():
		itens.append({"tipo": "cc", "icone": str(cc["icone"]), "col": cc["cor"],
			"frac": float(cc["fracao"]), "numero": int(ceilf(float(cc["restante"]))), "status": cc})
	var frac_passiva := 1.0
	if m.cls == "aion":
		frac_passiva = clampf(float(m.aion_areia) / maxf(1.0, float(g.sk(m, "b").get("areia_max", 5.0))), 0.0, 1.0)
	elif m.cls == "atlas":
		frac_passiva = clampf(float(m.atlas_placas) / maxf(1.0, float(g.sk(m, "b").get("placas_max", 4.0))), 0.0, 1.0)
	elif m.cls == "mori":
		frac_passiva = g.SK["mori"].chama_fracao(g, m)   # cheio = a Chama Teimosa está acesa
	elif m.cls == "aurelia":
		frac_passiva = g.SK["aurelia"].luz_fracao(m)   # cheio = o próximo golpe cura
	elif m.cls == "gravion":
		frac_passiva = clampf(float(g.SK["gravion"].cravadas(m, g.gtime).size()) / maxf(1.0, float(g.sk(m, "b").get("limite", 6.0))), 0.0, 1.0)   # lâminas no chão
	elif m.cls == "anthares":
		frac_passiva = g.SK["anthares"].fracao(g, m)   # tempo até a lâmina apagar
	elif m.cls == "solenne":
		frac_passiva = g.SK["solenne"].canos(g, m) / g.SK["solenne"].canos_max(g, m)   # canos carregados
	elif m.cls == "sirius":
		frac_passiva = m.sirius_energia / g.SK["sirius"].energia_max(g)
	elif m.cls == "tekton":
		frac_passiva = clampf(float(g.SK["tekton"].de_pe(g, m).size()) / maxf(1.0, float(g.BAL["tekton"].get("limite", 3.0))), 0.0, 1.0)   # obeliscos de pé
	elif m.cls == "mag":
		frac_passiva = clampf(float(m.boreas_ritmo) / maxf(1.0, float(g.sk(m, "b").get("ritmo_max", 5.0))), 0.0, 1.0)
	itens.append({"tipo": "passiva", "col": CLS_COL[m.cls], "frac": frac_passiva})
	for id in m.cards:
		var cd: Dictionary = g.card_by_id(id)
		if not cd.is_empty():
			itens.append({"tipo": "carta", "cd": cd, "col": Color(0.65, 0.8, 1.0), "frac": 1.0})
	var bc: Dictionary = g.BAL.get("buffs", {})
	if m.buff_dano_t > 0.0:
		itens.append({"tipo": "buff", "id": "dano", "icone": 3, "col": Color(1.0, 0.42, 0.22), "frac": m.buff_dano_t / maxf(0.1, float(bc.get("dano", {}).get("duracao", 12.0)))})
	if m.buff_vel_t > 0.0:
		itens.append({"tipo": "buff", "id": "velocidade", "icone": 4, "col": Color(0.3, 0.9, 0.85), "frac": m.buff_vel_t / maxf(0.1, float(bc.get("velocidade", {}).get("duracao", 12.0)))})
	if m.regen_t > 0.0:
		itens.append({"tipo": "buff", "id": "regeneracao", "icone": 5, "col": Color(0.45, 0.95, 0.45), "frac": m.regen_t / maxf(0.1, float(bc.get("regeneracao", {}).get("duracao", 10.0)))})
	if m.rage_t > 0.0:
		itens.append({"tipo": "buff", "id": "fúria", "icone": 3, "col": Color(1.0, 0.5, 0.2), "frac": clampf(m.rage_t / 8.0, 0.0, 1.0)})
	if m.cold > 0.0:
		itens.append({"tipo": "buff", "id": "frio", "icone": 2, "col": Color(0.5, 0.88, 1.0), "frac": clampf(m.cold / 3.0, 0.0, 1.0)})
	elif m.congelar_cd_ate > g.gtime:  # cooldown de recongelar o mesmo alvo (Boreas)
		var cd_total := maxf(0.01, float(g.BAL.get("mag", {}).get("cooldown_congelar_mesmo_alvo_s", 6.0)))
		itens.append({"tipo": "debuff", "id": "imunidade_frio", "icone": 2, "col": Color(0.5, 0.88, 1.0), "frac": clampf((m.congelar_cd_ate - g.gtime) / cd_total, 0.0, 1.0)})
	if g.respawn_cargas(m) > 0:
		var janela: float = g.gv("tempo_renascer_janela_cargas", 60.0)
		itens.append({"tipo": "renascer", "col": Color(0.9, 0.3, 0.38), "frac": clampf(m.renascer_cargas_t / maxf(0.1, g.respawn_time(m) + janela), 0.0, 1.0)})
	var renascer_hover := Vector2.INF
	var status_hover := {}
	var uic = load("res://interface/ui_cards.gd")
	for i in range(itens.size()):
		var it: Dictionary = itens[i]
		var c := base + Vector2(float(i % 7) * 29.0, -float(i / 7) * 29.0)
		var col: Color = it["col"]
		if it["tipo"] == "cc":
			STATUS.desenhar_icone(g, str(it["icone"]), c + Vector2(0, -3), 5.5, col.lightened(0.2))
			text(g, "%ds" % int(it["numero"]), c + Vector2(-12, 11), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 24.0, true)
			if mp.distance_to(c) <= 15.0:
				status_hover = {"tipo": "cc", "item": it, "anchor": c}
		elif it["tipo"] == "carta":
			col = uic.rar_col(str(it["cd"].get("raridade", "comum")))
		mini_hud(g, c, 12.5, col, float(it.get("frac", 1.0)))
		if it["tipo"] == "carta":
			uic.icon_carta(g, it["cd"], c, 5.2, uic.fam_col(g, str(it["cd"].get("familia", ""))).lightened(0.35))
		elif it["tipo"] == "renascer":
			simbolo_renascer(g, c, col)
			text(g, "x%d" % g.respawn_cargas(m), c + Vector2(3, 12), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 24.0, true)
			if mp.distance_to(c) <= 15.0:
				renascer_hover = c
		elif it["tipo"] == "passiva":
			desenhar_passiva_tempo(g, m, c, float(it.get("frac", 1.0)))
			if mp.distance_to(c) <= 15.0:
				status_hover = {"tipo": "passiva", "anchor": c}
		else:
			var base_t: Transform2D = g.tela_base()
			g.draw_set_transform_matrix(base_t * Transform2D(0.0, Vector2(0.55, 0.55), 0.0, c * 0.45))
			icon(g, int(it["icone"]), c, col.lightened(0.2))
			g.draw_set_transform_matrix(base_t)
			if it["tipo"] in ["buff", "debuff"] and mp.distance_to(c) <= 15.0:
				status_hover = {"tipo": str(it["tipo"]), "item": it, "anchor": c}

	if not tooltip_pode_aparecer(g, m):
		return
	if renascer_hover != Vector2.INF:
		renascer_tip(g, m, renascer_hover)
	elif not status_hover.is_empty():
		status_tip(g, m, status_hover, g.gtime)


# A seta ocupa 8 px. Reserve a faixa de Helmy (y=512) e os ícones abaixo dela.
static func _quadro_tooltip(g, anchor: Vector2, w: float, h: float) -> Rect2:
	var tela: Rect2 = g.screen_rect().grow(-6.0)
	var limite := anchor.y - 14.0
	if g.get("state") == "play":
		limite = minf(limite, 498.0)
	var x := clampf(anchor.x - w * 0.5, tela.position.x, tela.end.x - w)
	var y := clampf(limite - h, tela.position.y, maxf(tela.position.y, tela.end.y - h))
	var r := Rect2(x, y, w, h)
	if g.get("minimapa_tex") != null and g.MINIMAPA.aparece(g):
		var mapa: Rect2 = g.MINIMAPA.quadro(g).grow(12.0)
		if r.intersects(mapa):
			if mapa.position.y - h >= tela.position.y:
				r.position.y = mapa.position.y - h
			elif mapa.position.x - w >= tela.position.x:
				r.position.x = mapa.position.x - w
			else:
				r.position.x = minf(mapa.end.x, tela.end.x - w)
	return r


static func _seta_tooltip(g, r: Rect2, anchor: Vector2) -> void:
	var x := clampf(anchor.x, r.position.x + 10.0, r.end.x - 10.0)
	g.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, r.end.y), Vector2(x + 7, r.end.y), Vector2(x, r.end.y + 8)]), GOLD)


static func status_tip(g, m, hover: Dictionary, agora: float) -> void:
	var titulo := ""
	var desc := ""
	var tempo := ""
	var col: Color = CLS_COL.get(m.cls, GOLD)
	var item: Dictionary = hover.get("item", {})
	if str(hover.get("tipo", "")) == "passiva":
		var p: Dictionary = passiva_dados(g, m)
		titulo = str(p.get("nome", "Passiva"))
		desc = str(p.get("desc", ""))
	elif str(hover.get("tipo", "")) == "cc":
		var status: Dictionary = item.get("status", {})
		titulo = str(status.get("rotulo", "Status"))
		desc = "Efeito de controle ativo por %s s." % num(float(status.get("restante", 0.0)))
		col = status.get("cor", col)
	else:
		var bc: Dictionary = g.BAL.get("buffs", {})
		var id := str(item.get("id", ""))
		match id:
			"dano":
				titulo = "Fúria do mapa"
				desc = "Aumenta o dano causado em %s por %s s." % [CONTA.pct(float(bc.get("dano", {}).get("bonus", 0.25))), num(float(bc.get("dano", {}).get("duracao", 10.0)))]
				col = Color(1.0, 0.42, 0.22)
			"fúria":
				titulo = "Fúria"
				desc = "Durante a transformação Colosso, Magnus fica mais veloz."
				col = Color(1.0, 0.5, 0.2)
			"velocidade":
				titulo = "Velocidade"
				desc = "Aumenta a velocidade de movimento em %s por %s s." % [CONTA.pct(float(bc.get("velocidade", {}).get("bonus", 0.2))), num(float(bc.get("velocidade", {}).get("duracao", 10.0)))]
				col = Color(0.3, 0.9, 0.85)
			"regeneracao":
				titulo = "Regeneração"
				desc = "Recupera %s da vida máxima por segundo durante %s s." % [CONTA.pct(float(bc.get("regeneracao", {}).get("pct_por_seg", 0.06))), num(float(bc.get("regeneracao", {}).get("duracao", 5.0)))]
				col = Color(0.45, 0.95, 0.45)
			"imunidade_frio":
				titulo = "Imunidade a congelamento"
				var dur := float(g.BAL.get("mag", {}).get("cooldown_congelar_mesmo_alvo_s", 6.0))
				desc = "Após descongelar, este alvo não pode receber Frio por mais %s s." % num(dur)
				col = Color(0.5, 0.88, 1.0)
			"frio":
				titulo = "Frio"
				desc = "Acúmulos de Frio deixam o alvo mais lento. A duração depende do efeito que aplicou Frio."
				col = Color(0.5, 0.88, 1.0)
		if id != "frio":
			var restante := float(item.get("frac", 0.0))
			match id:
				"imunidade_frio": restante = maxf(0.0, float(m.congelar_cd_ate) - agora)
				"dano": restante = float(m.buff_dano_t)
				"velocidade": restante = float(m.buff_vel_t)
				"regeneracao": restante = float(m.regen_t)
				"fúria": restante = float(m.rage_t)
			tempo = " " + IDIOMA.t("Restante: %s s." % num(restante))
	var f := ThemeDB.fallback_font
	var w := 280.0
	var corpo := IDIOMA.t(desc) + tempo
	var dh := f.get_multiline_string_size(corpo, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13)).y
	var h := 50.0 + dh + 10.0
	var anchor: Vector2 = hover.get("anchor", Vector2.ZERO)
	var r := _quadro_tooltip(g, anchor, w, h)
	g.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.45))
	panel_bg(g, r)
	g.draw_rect(r, GOLD, false, 1.5)
	g.draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), col)
	text(g, IDIOMA.t(titulo), r.position + Vector2(12.0, 25.0), tooltip_tamanho("titulo_tamanho", 16), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, true)
	g.draw_multiline_string(f, r.position + Vector2(12.0, 48.0), corpo, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13), -1, Color(0.85, 0.86, 0.94))
	_seta_tooltip(g, r, anchor)


static func passiva_dados(g, m) -> Dictionary:
	var B: Dictionary = g.sk(m, "b")
	match m.cls:
		"aion": return {"nome": "Última Hora", "desc": "A cada %s s marca o inimigo visível mais próximo por %s s. Acertá-lo com o básico ou Q reduz recargas em %s s e gera 1 Areia; com %s Areia, a próxima skill sai ampliada." % [num(float(B.get("marca_intervalo", 12.0))), num(float(B.get("marca_duracao", 3.0))), num(float(B.get("areia_recarga", 0.0))), num(float(B.get("areia_max", 5.0)))]}
		"atlas": return {"nome": "Placas do Firmamento", "desc": "Parado, ganha 1 placa a cada %s s, até %s placas. Cada placa reduz o dano recebido em %s; andar derruba as placas." % [num(float(B.get("placas_tempo", 0.8))), num(float(B.get("placas_max", 4.0))), CONTA.pct(float(B.get("placas_reducao", 0.06)))]}
		"mag": return {"nome": "Ritmo Glacial", "desc": "Cada ataque seguido conjura e recarrega %s mais rápido, até %s acúmulos. Ficar %s s sem atacar zera o ritmo." % [CONTA.pct(float(B.get("ritmo_bonus", 0.08))), num(float(B.get("ritmo_max", 5.0))), num(float(B.get("ritmo_janela", 1.4)))]}
		"ves": return {"nome": "Caça Silenciosa", "desc": "Golpes pelas costas causam %s do dano normal e aplicam 1 Sombra por %s s. Com %s Sombras, o próximo golpe explode e causa %s de dano adicional." % [CONTA.pct(float(B.get("dano_costas", 1.5))), num(float(B.get("sombra_dur", 4.0))), num(float(B.get("sombra_max", 3.0))), num(float(B.get("dano_sombra", 98.0)))]}
		"mori":
			var E: Dictionary = g.sk(m, "e")
			var corrida := num(B.get("chama_corrida", 1.5))
			if IDIOMA.atual == "en":
				corrida = corrida.replace(",", ".")
			return {"nome": "Chama Teimosa", "desc": "Um golpe fatal deixa Mori com 1 de vida. Por %s s, ganha escudo de %s da vida máxima e recebe %s mais cura. Corre mais rápido por %s s. A mesma carga pode salvar um aliado do Elo com 1 de vida e escudo de %s da vida máxima de Mori por %s s. Mori perde %s da vida atual e o Elo termina. Recarga de %s s." % [
				num(B.get("chama_duracao", 3.0)), CONTA.pct(B.get("chama_escudo", 0.12)),
				CONTA.pct(B.get("chama_cura_extra", 0.5)), corrida,
				CONTA.pct(E.get("escudo", 0.08)), num(E.get("escudo_duracao", 2.0)),
				CONTA.pct(E.get("custo_salvar", 0.15)), num(B.get("chama_recarga", 90.0))]}
		"vorana":
			var Q: Dictionary = g.BAL.get("vorana", {}).get("skills", {}).get("q", {})
			return {"nome": "Pavio Aceso", "desc": "Q aplica Brasa por %s s. O próximo tiro da Ember no alvo consome a marca e explode, causando %s de dano em área de %s m." % [num(float(Q.get("marca_duracao", 4.0))), num(float(Q.get("dano_brasa", 80.0))), num(float(Q.get("raio_brasa", 54.0)) / 24.0)]}
		"aurelia": return {"nome": "Luz da Aurora", "desc": "O terceiro golpe da maça, quando acerta, cura Aurelia em %s da vida máxima e o aliado mais ferido por perto em %s. Sem aliado ferido por perto, a cura dela aumenta %s." % [CONTA.pct(B.get("luz_cura", 0.02)), CONTA.pct(B.get("luz_aliado", 0.03)), CONTA.pct(float(B.get("luz_sozinha", 1.5)) - 1.0)]}
		"gravion": return {"nome": "Seis Lâminas", "desc": "Passar por uma lâmina cravada deixa Gravithar %s mais rápido por %s s e faz o próximo ataque básico causar %s a mais de dano. Cada lâmina vale uma vez. Cabem até %s no chão." % [CONTA.pct(float(g.buffs_cfg().get("velocidade", {}).get("bonus", 0.2))), num(float(g.BAL["gravion"].get("passiva_corrida", 1.5))), CONTA.pct(g.BAL["gravion"].get("passiva_dano", 0.4)), num(float(B.get("limite", 6.0)))]}
		"anthares": return {"nome": "Lâmina Acesa", "desc": "Cada golpe que acerta um herói acende mais a lâmina, até %s vezes, e cada vez o ataque básico alcança %s m a mais. Apaga depois de %s s sem acertar ninguém." % [num(float(g.BAL["anthares"].get("passiva_niveis", 3.0))), num(snappedf(float(g.BAL["anthares"].get("passiva_alcance", 10.0)) / 24.0, 0.1)), num(float(g.BAL["anthares"].get("passiva_duracao", 5.0)))]}
		"solenne": return {"nome": "Luz Atravessada", "desc": "Fragmento do básico ou raio do Q que passa por um aliado ou pela luz do frasco causa %s a mais de dano e, se acertar um inimigo, cura Selenne em %s da vida máxima. Sem aliado por perto, a cura sobe para %s. Vale uma vez por tiro." % [CONTA.pct(g.BAL["solenne"].get("passiva_dano", 0.25)), CONTA.pct(g.BAL["solenne"].get("passiva_cura", 0.015)), CONTA.pct(g.BAL["solenne"].get("passiva_cura_sozinha", 0.025))]}
		"sirius":
			var Z: Dictionary = g.BAL["sirius"]
			return {"nome": "Despertar da Tempestade", "desc": "Na forma humana, acertar herói inimigo dá Energia Arcana: %s no básico, %s no Q e %s no E, com metade por herói a mais no mesmo golpe. Depois de %s s sem acertar, cai %s por segundo. Como Raijin, a energia cai %s por segundo e, no zero, ele volta a ser humano." % [num(Z["skills"]["b"]["energia"]), num(Z["skills"]["q"]["energia"]), num(Z["skills"]["e"]["energia"]), num(Z["espera_queda"]), num(Z["queda"]), num(Z["gasto"])]}
		"tekton":
			var T: Dictionary = g.BAL["tekton"]
			return {"nome": "Geometria Viva", "desc": "Até %s obeliscos ficam de pé e uma linha de luz liga os que estão a até %s m um do outro. Inimigo que cruza a linha fica %s mais lento por %s s. Só ataque básico quebra um obelisco, em %s golpes. Quebrado, ou longe demais de você, devolve metade da recarga de uma carga." % [num(float(T.get("limite", 3.0))), num(float(T.get("liga", 240.0)) / 24.0), CONTA.pct(T.get("linha_lentidao", 0.2)), num(float(T.get("linha_lentidao_s", 1.0))), num(float(T.get("golpes", 5.0)))]}
		"daiken": return {"nome": "Ressonância", "desc": "Usar Q, E, R ou SHIFT carrega a próxima palma básica com uma onda dourada e dano extra."}
		"brom": return {"nome": "Fúria", "desc": "Causar e receber dano enche a barra da Fúria. O ganho base de Magnus é 1,3× a taxa normal; modificadores de furia_ganho alteram esse multiplicador. Com a barra cheia, R o transforma no Colosso."}
		"war":
			var war: Dictionary = g.BAL.get("war", {})
			if war.has_all(["passiva", "impeto_max", "impeto_bonus"]):
				return {"nome": war.passiva, "desc": "Ao sofrer dano, bloquear ou aparar um golpe de herói, ganha 1 Ímpeto por golpe. Com %s, o próximo básico que acertar consome tudo e causa %s a mais de dano base em todos os alvos." % [int(war.impeto_max), CONTA.pct(float(war.impeto_bonus))]}
		"arc":
			var arc: Dictionary = g.BAL.get("arc", {})
			if arc.has_all(["passiva", "ressonancia_max", "ressonancia_bonus"]):
				return {"nome": arc.passiva, "desc": "Cada habilidade que acerta um herói gera 1 carga por conjuração. Com %s, o próximo acerto de uma habilidade ofensiva consome as cargas e soma %s do poder mágico como dano mágico. Na Chuva, o bônus vale só na primeira onda que acertar." % [int(arc.ressonancia_max), CONTA.pct(float(arc.ressonancia_bonus))]}
		"dk":
			# O Pacto veio no mesmo pacote de passivas, sem chave própria no balanceamento.
			if g.BAL.get("war", {}).has("impeto_max") and g.BAL.get("arc", {}).has("ressonancia_max"):
				return {"nome": "Pacto do Sepulcro", "desc": "Ao eliminar um herói, recupera 8% da vida máxima em vez da cura padrão. Se estava abaixo de 50% de vida, recupera 12%. Assistências não curam."}
	return {"nome": "Sem passiva própria", "desc": "O código atual não implementa uma passiva separada para este herói."}

# Simbolo proprio do debuff: ampulheta rachada (o tempo de renascer pesando).
static func simbolo_renascer(g, c: Vector2, col: Color) -> void:
	g.draw_line(c + Vector2(-7, -8), c + Vector2(7, -8), col, 2.0)
	g.draw_line(c + Vector2(-7, 8), c + Vector2(7, 8), col, 2.0)
	g.draw_line(c + Vector2(-6, -8), c + Vector2(6, 8), col, 1.6)
	g.draw_line(c + Vector2(6, -8), c + Vector2(-6, 8), col, 1.6)
	g.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 8), c + Vector2(4, 8), c + Vector2(0, 2)]), col)
	g.draw_line(c + Vector2(-1, -8), c + Vector2(2, -3), Color.WHITE, 1.2)

# Tooltip do debuff: cargas, tempo de renascer com elas e quando expiram.
static func renascer_tip(g, m, anchor: Vector2) -> void:
	var cargas: int = g.respawn_cargas(m)
	var tempo: float = g.respawn_time(m)
	var teto: float = g.gv("tempo_renascer_maximo", 15.0)
	var prox: float = minf(teto, tempo + g.gv("tempo_renascer_acrescimo_por_carga", 1.0))
	var r := Rect2(anchor + Vector2(-226, -118), Vector2(220, 104))
	panel_bg(g, r)
	deco_frame(g, r, Color(0.9, 0.3, 0.38))
	simbolo_renascer(g, r.position + Vector2(18, 20), Color(0.9, 0.3, 0.38))
	text(g, "RENASCER LENTO", r.position + Vector2(34, 24), 14, Color(1.0, 0.62, 0.66), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	text(g, "Cargas: x%d" % cargas, r.position + Vector2(14, 48), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	text(g, "Tempo para renascer: %.0fs (teto %.0fs)" % [tempo, teto], r.position + Vector2(14, 68), 12, Color(0.92, 0.9, 0.85), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	text(g, "Se morrer de novo: %.0fs - expiram em %ds" % [prox, int(ceil(m.renascer_cargas_t))], r.position + Vector2(14, 88), 12, Color(0.92, 0.9, 0.85), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)

static func hud(g) -> void:
	# HUD circular numa fila só: item, skills no centro inferior e extras menores logo depois.
	# Sem moldura grande e sem painel no meio, para o centro da tela ficar livre durante o combate.
	var m = g.P[0]
	var y := 558.0
	var mp: Vector2 = g.get_global_mouse_position()
	var mostrar_tip := tooltip_pode_aparecer(g, m)
	var tip := -1
	var centros := {}
	# item consumível separado à esquerda
	var item_c := Vector2(334.0, y)
	centros[5] = item_c
	slot(g, m, 5, item_c, 17.0, true)
	if mostrar_tip and mp.distance_to(item_c) < 20.0:
		tip = 5
	# básico, Q, E, ultimate e dash no centro inferior; ult um pouco maior
	var ordem := [0, 1, 2, 3, 4]
	var raios := [17.0, 19.0, 19.0, 22.0, 18.0]
	for j in range(ordem.size()):
		var idx: int = ordem[j]
		var c := Vector2(480.0 + (float(j) - 2.0) * 46.0, y)
		centros[idx] = c
		slot(g, m, idx, c, raios[j], true)
		if mostrar_tip and mp.distance_to(c) < raios[j] + 3.0:
			tip = idx
	# ult sem texto e sem barra: pronta e so brilho, anel dourado pulsante e som curto no icone (slot)
	var extras_x := 622.0
	if m.cls == "sirius":
		_barra_energia(g, m, Rect2(369.0, y - 41.0, 222.0, 8.0))
	if m.cls in ["aion", "sirius"]:
		# C troca de forma: icone metade ranged metade melee, recarga do f
		var forma_c := Vector2(618.0, y)
		centros[6] = forma_c
		slot(g, m, 6, forma_c, 17.0, true)
		if mostrar_tip and mp.distance_to(forma_c) < 20.0:
			tip = 6
		extras_x = 664.0
	hud_extras(g, m, Vector2(extras_x, y), mp if mostrar_tip else Vector2(-999.0, -999.0))
	if tip >= 0:
		var c: Vector2 = centros[tip]
		if tip == 5:
			pocao_tip(g, m, Vector2(c.x, c.y - 30.0))
		elif tip == 6:
			forma_tip(g, m, Vector2(c.x, c.y - 34.0))
		else:
			skill_tip(g, m.cls, tip, Vector2(c.x, c.y - 34.0), m)


# Sirius: Energia Arcana em cima das skills. Traço no mínimo para virar Raijin; caindo, a ponta pisca; acabando, pulsa.
static func _barra_energia(g, m, r: Rect2) -> void:
	var S = g.SK["sirius"]
	var maximo: float = S.energia_max(g)
	var lobo: bool = S.lobo(m)
	var k := clampf(m.sirius_energia / maximo, 0.0, 1.0)
	var minimo := float(g.sk(m, "f").get("energia_minima", 40.0)) / maximo
	var cor := Color(0.26, 0.88, 1.0) if lobo else Color(0.20, 0.52, 1.0)
	if lobo and m.sirius_energia < 20.0:
		cor = cor.lerp(Color(1.0, 0.42, 0.86), 0.5 + 0.5 * sin(g.gtime * 11.0))
	g.draw_rect(r.grow(2.0), Color(0.02, 0.03, 0.07, 0.85))
	g.draw_rect(r.grow(1.0), Color(0.72, 0.60, 0.34, 0.9), false, 1.0)
	var cheio := Rect2(r.position, Vector2(r.size.x * k, r.size.y))
	g.draw_rect(cheio, cor)
	g.draw_rect(Rect2(cheio.position, Vector2(cheio.size.x, 3.0)), cor.lightened(0.45))
	if lobo:
		g.draw_rect(Rect2(cheio.position + Vector2(0, 6.0), Vector2(cheio.size.x, 2.0)), Color(0.56, 0.32, 1.0))
	var caindo: bool = lobo or m.sirius_caindo
	if caindo and k > 0.0:
		g.draw_rect(Rect2(cheio.end.x - 3.0, r.position.y - 1.0, 4.0, r.size.y + 2.0), Color(1, 1, 1, 0.45 + 0.45 * sin(g.gtime * 9.0)))
	var mx := r.position.x + r.size.x * minimo
	g.draw_rect(Rect2(mx - 1.0, r.position.y - 3.0, 2.0, r.size.y + 6.0), GOLD if k >= minimo else Color(0.62, 0.64, 0.72))
	text(g, "%d / %d" % [int(m.sirius_energia), int(maximo)], Vector2(r.position.x, r.position.y - 4.0), 10, cor.lightened(0.45), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x, true)
	text(g, "RAIJIN" if lobo else "ENERGIA", Vector2(r.position.x, r.position.y - 4.0), 10, Color(0.80, 0.86, 0.98), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)


# moldura da barra de skills: placa escura com cantos chanfrados, filete duplo dourado,
# asas nas pontas, gema no topo e divisórias entre os botões
static func skill_frame(g, r: Rect2) -> void:
	var k := 10.0
	var pts := PackedVector2Array([
		r.position + Vector2(k, 0), Vector2(r.end.x - k, r.position.y), Vector2(r.end.x, r.position.y + k),
		Vector2(r.end.x, r.end.y - k), Vector2(r.end.x - k, r.end.y), Vector2(r.position.x + k, r.end.y),
		Vector2(r.position.x, r.end.y - k), Vector2(r.position.x, r.position.y + k)])
	# sombra e placa
	# fundo quase transparente: dá para ver a arena por trás da barra
	var top := Color(0.05, 0.04, 0.07, 0.18)
	var bot := Color(0.03, 0.03, 0.05, 0.3)
	var cols := PackedColorArray()
	for q in pts:
		cols.append(top.lerp(bot, (q.y - r.position.y) / r.size.y))
	g.draw_polygon(pts, cols)
	# asas laterais
	var my := r.position.y + r.size.y * 0.45
	for sd in [-1.0, 1.0]:
		var ex: float = r.position.x if sd < 0.0 else r.end.x
		var wing := PackedVector2Array([Vector2(ex, my - 12.0), Vector2(ex + sd * 12.0, my), Vector2(ex, my + 12.0)])
		g.draw_colored_polygon(wing, Color(0.06, 0.05, 0.08, 0.3))
		g.draw_polyline(PackedVector2Array([wing[0], wing[1], wing[2]]), GOLD, 1.5)
		gem(g, Vector2(ex + sd * 5.0, my), 3.0, Color(0.75, 0.15, 0.1))
	# filetes
	var outline := pts.duplicate()
	outline.append(pts[0])
	g.draw_polyline(outline, GOLD.darkened(0.1), 2.0)
	var inner := PackedVector2Array()
	var ir := r.grow(-4.0)
	var k2 := k - 3.0
	for q in [ir.position + Vector2(k2, 0), Vector2(ir.end.x - k2, ir.position.y), Vector2(ir.end.x, ir.position.y + k2),
		Vector2(ir.end.x, ir.end.y - k2), Vector2(ir.end.x - k2, ir.end.y), Vector2(ir.position.x + k2, ir.end.y),
		Vector2(ir.position.x, ir.end.y - k2), Vector2(ir.position.x, ir.position.y + k2), ir.position + Vector2(k2, 0)]:
		inner.append(q)
	g.draw_polyline(inner, Color(GOLD.r, GOLD.g, GOLD.b, 0.25), 1.0)
	# divisórias entre os botões
	var sp := (r.size.x - 26.0) / 6.0
	for i in range(1, 6):
		var x := r.position.x + 13.0 + i * sp
		g.draw_line(Vector2(x, r.position.y + 12.0), Vector2(x, r.end.y - 12.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.16), 1.0)
	# gema central no topo e detalhes nos cantos
	var gc := Vector2(r.get_center().x, r.position.y)
	g.draw_colored_polygon(PackedVector2Array([gc + Vector2(-16, 0), gc + Vector2(-7, -6), gc + Vector2(7, -6), gc + Vector2(16, 0)]), Color(0.06, 0.05, 0.08, 0.3))
	g.draw_polyline(PackedVector2Array([gc + Vector2(-16, 0), gc + Vector2(-7, -6), gc + Vector2(7, -6), gc + Vector2(16, 0)]), GOLD, 1.5)
	gem(g, gc + Vector2(0, -2), 5.0, GOLD)
	gem(g, gc + Vector2(0, -2), 2.5, Color(0.75, 0.15, 0.1))
	for c in [Vector2(r.position.x + k * 0.5, r.position.y + k * 0.5), Vector2(r.end.x - k * 0.5, r.position.y + k * 0.5),
		Vector2(r.position.x + k * 0.5, r.end.y - k * 0.5), Vector2(r.end.x - k * 0.5, r.end.y - k * 0.5)]:
		gem(g, c, 2.5, GOLD)


static func top_bars(g) -> void:
	var m = g.P[0]
	var e = g.foe(m)
	for side in range(2):
		var f = m if side == 0 else e
		var x := 40.0 if side == 0 else 620.0
		var al := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var pct := clampf(f.hp / f.maxhp, 0.0, 1.0)
		var bar := Rect2(x, 30.0, 300.0, 14.0)
		g.draw_rect(bar.grow(2.0), Color(0, 0, 0, 0.75))
		var fill := Rect2(bar.position, Vector2(bar.size.x * pct, bar.size.y))
		if side == 1:
			fill = Rect2(Vector2(bar.end.x - bar.size.x * pct, bar.position.y), Vector2(bar.size.x * pct, bar.size.y))
		# barra "fantasma": o pedaço perdido fica branco e some devagar (mostra o tamanho do golpe)
		var gp := clampf(f.ghost_hp / f.maxhp, 0.0, 1.0)
		var gfill := Rect2(bar.position, Vector2(bar.size.x * gp, bar.size.y))
		if side == 1:
			gfill = Rect2(Vector2(bar.end.x - bar.size.x * gp, bar.position.y), Vector2(bar.size.x * gp, bar.size.y))
		g.draw_rect(gfill, Color(1, 0.95, 0.85, 0.7))
		var low: bool = pct < 0.3 and pct > 0.0
		var bc := Color(0.35, 0.8, 0.55) if side == 0 else Color(0.9, 0.33, 0.33)
		if low:
			bc = bc.lightened(0.35 * absf(sin(Time.get_ticks_msec() / 120.0)))
		g.draw_rect(fill, bc)
		if f.escudo > 0.0:
			var sw := minf(bar.size.x - bar.size.x * pct, bar.size.x * clampf(f.escudo / f.maxhp, 0.0, 1.0))
			var srect := Rect2(bar.position.x + bar.size.x * pct, bar.position.y, sw, bar.size.y) if side == 0 else Rect2(bar.end.x - bar.size.x * pct - sw, bar.position.y, sw, bar.size.y)
			g.draw_rect(Rect2(srect.position, Vector2(srect.size.x * 0.5, srect.size.y)), Color(0.45, 0.75, 1.0, 0.9))
			g.draw_rect(Rect2(srect.position + Vector2(srect.size.x * 0.5, 0.0), Vector2(srect.size.x * 0.5, srect.size.y)), Color(0.45, 0.75, 1.0, 0.4))
		text(g, f.nome_tela(), Vector2(x, 24.0), 13, Color.WHITE, al, 300.0, true)
	text(g, g.placar_pontos_texto(), Vector2(0, 44.0), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	text(g, g.matchpoint_texto() + " · vença a rodada" if g.matchpoint_texto() != "" else "Meta: %d pontos · matchpoint" % g.meta_pontos_partida, Vector2(0, 58.0), 10, Color(1.0, 0.85, 0.3) if g.matchpoint_texto() != "" else Color(0.8, 0.82, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 960.0)


# Nome acima do personagem. O título do jogador não aparece na partida: só no loading
# (interface/tela_versus.gd), no hub e na sala.
static func name_tag(g, f, is_player: bool, anchor: Vector2 = Vector2(INF, INF)) -> void:
	if anchor.x == INF:
		anchor = Vector2(f.x, f.y - 78.0)
	var by: float = anchor.y
	var cfg := nome_cfg()
	var tam := int(cfg.get("tamanho", 11))
	var larg := float(cfg.get("largura_maxima", 140.0))
	var ny := by - 5.0   # acima da moldura da barra
	var nome: String = f.nome_tela()
	var fonte := nome_font()
	var cor := CORES.cor_nome()   # nome sempre branco, ordem de 15/12/2026
	g.draw_string_outline(fonte, Vector2(anchor.x - larg * 0.5, ny), nome, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, int(cfg.get("contorno_px", 2)), Color.html(str(cfg.get("cor_contorno", "05070d"))))
	g.draw_string(fonte, Vector2(anchor.x - larg * 0.5, ny), nome, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, cor)
	if f.emote_t > 0.0 and f.emote in g.EMOTES.IDS:
		# roda de emotes (segurar T): balão com mascote e pop elástico, some sozinho
		g.EMOTES.desenhar_balao(g, f, anchor, ny)
	elif f.emote_t > 0.0 and f.emote != "":
		# emote de texto da Coleção: balão em cima do nome, some sozinho
		var a := clampf(f.emote_t / 0.4, 0.0, 1.0)
		var br := Rect2(anchor.x - 26.0, ny - 34.0, 52.0, 22.0)
		g.draw_rect(br, Color(0.06, 0.05, 0.08, 0.85 * a))
		g.draw_rect(br, Color(GOLD, a), false, 1.5)
		g.draw_colored_polygon(PackedVector2Array([Vector2(anchor.x - 5, br.end.y), Vector2(anchor.x + 5, br.end.y), Vector2(anchor.x, br.end.y + 6)]), Color(GOLD, a))
		text(g, f.emote, Vector2(br.position.x, br.position.y + 16.0), 13, Color(1, 0.95, 0.8, a), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, true)


# ---------------------------------------------------------------- estilo "Arena of Ascendants" (dourado, gemas, brasas)
const GOLD_UI := Color(0.94, 0.7, 0.29)

static func gem(g, c: Vector2, r: float, col: Color) -> void:
	g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)


# moldura de painel: borda dourada, filete interno e gemas nos cantos
static func deco_frame(g, r: Rect2, accent: Color = GOLD_UI, gems: bool = true) -> void:
	g.draw_rect(r.grow(3), Color(0, 0, 0, 0.35), false, 3.0)
	g.draw_rect(r, accent.darkened(0.15), false, 1.5)
	g.draw_rect(r.grow(-4), Color(accent, 0.22), false, 1.0)
	if gems:
		for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			gem(g, c, 5.0, accent)
			gem(g, c, 2.5, Color(0.7, 0.14, 0.1))


# fundo escuro com degradê de cima para baixo
static func panel_bg(g, r: Rect2, top: Color = Color(0.07, 0.06, 0.08, 0.94), bottom: Color = Color(0.03, 0.03, 0.05, 0.96)) -> void:
	g.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, bottom, bottom]))


# título de seção com gema e traço dourado
static func section(g, s: String, pos: Vector2, size: int = 15, w: float = 200.0) -> void:
	gem(g, pos + Vector2(4, -size * 0.35), 4.0, GOLD_UI)
	text(g, s, pos + Vector2(14, 0), size, GOLD_UI, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	g.draw_line(pos + Vector2(14, 5), pos + Vector2(14 + w, 5), Color(GOLD_UI, 0.35), 1.0)


static func embers(g, t: float, n: int = 46, area: Rect2 = Rect2(0, 0, 960, 600)) -> void:
	for i in range(n):
		var h := absi(hash(i * 7919))
		var sp := 18.0 + float(h % 40)
		var x := area.position.x + float(h % int(area.size.x)) + sin(t * 0.7 + i) * 18.0
		var y := area.end.y + 40.0 - fposmod(t * sp + float(h % 700), area.size.y + 100.0)
		var a := (0.35 + 0.35 * sin(t * 3.0 + i)) * clampf((y - area.position.y) / area.size.y, 0.0, 1.0)
		var s := 1.5 + float(h % 3)
		g.draw_rect(Rect2(x, y, s, s), Color(1.0, 0.55 + float(h % 30) / 100.0, 0.2, a))


# engrenagem de configurações
static func gear(g, r: Rect2, hov_on: bool) -> void:
	hov(g, r, hov_on)
	var c := r.get_center()
	var rad := minf(r.size.x, r.size.y) * 0.5
	var col := Color(1, 0.85, 0.5) if hov_on else Color(0.85, 0.75, 0.6)
	g.draw_rect(r, Color(0.2, 0.12, 0.1) if hov_on else Color(0.08, 0.07, 0.08))
	g.draw_rect(r, GOLD_UI, false, 1.0)
	var t := Time.get_ticks_msec() / 1000.0 if hov_on else 0.0
	for i in range(8):
		var a := t * 1.5 + i * TAU / 8.0
		var d := Vector2(cos(a), sin(a))
		var p := Vector2(-d.y, d.x)
		var o := c + d * rad * 0.52
		var w := rad * 0.16
		g.draw_colored_polygon(PackedVector2Array([o + p * w, o + d * rad * 0.28 + p * w * 0.8, o + d * rad * 0.28 - p * w * 0.8, o - p * w]), col)
	g.draw_circle(c, rad * 0.56, col)
	g.draw_circle(c, rad * 0.24, Color(0.06, 0.05, 0.06))


# ---------------------------------------------------------------- tooltip das skills
const SK_KEYS := ["b", "q", "e", "r", "s", "f"]
const SK_LABEL := ["Básico", "Habilidade", "Habilidade", "Ultimate", "Mobilidade", "Forma"]
const AION_SK := preload("res://herois/skills_aion.gd")   # números por forma do Aion, mesmos do combate


static func num(v) -> String:
	var f := float(v)
	if absf(f - roundf(f)) < 0.001:
		return str(int(roundf(f)))
	return ("%.1f" % f).replace(".", ",")


static func meters(px: float) -> String:
	return num(roundf(px / 24.0 * 10.0) / 10.0) + " m"


# linhas [rótulo, valor] com os números de verdade do balance.json (dano, recarga, alcance, efeitos)
# detalhe = true (jogador segurando CTRL): soma a linha CONTA, com a fórmula e o que cada carta deu
static func skill_rows(g, cls: String, idx: int, m = null, detalhe: bool = false) -> Array:
	if idx == 6:
		idx = 5   # tecla C do Aion = skill "f" no balance.json
	var S: Dictionary = g.BAL.get(cls, {}).get("skills", {}).get(SK_KEYS[idx], {})
	# Aion: números da forma atual, os mesmos que o combate aplica (numeros())
	var forma := 0
	if cls == "aion" and m != null and idx <= 4:
		forma = int(m.aion_forma)
		S = AION_SK.numeros(g, m, SK_KEYS[idx])
	elif cls == "sirius" and m != null and idx <= 4:
		S = g.sk(m, SK_KEYS[idx])   # Raijin: outra skill na mesma tecla
	var rows: Array = []
	# dano com a fórmula de verdade: base + escala x atributo = total, com símbolo do tipo
	# físico, mágico e verdadeiro usam símbolo PNG próprio, nunca emoji no texto
	var H: Dictionary = g.BAL.get(cls, {})
	var tipo := str(S.get("tipo_dano", ""))
	var simbolo: String = simbolo_token(tipo) if tipo in ["fisico", "magico", "verdadeiro"] else ""
	var tipo_txt: String = {"fisico": "físico", "magico": "mágico", "verdadeiro": "verdadeiro"}.get(tipo, tipo)
	tipo_txt = IDIOMA.t(tipo_txt)
	var tecla: String = SK_KEYS[idx]
	var mods: Dictionary = CONTA.mods_de_quem(m)
	var escala_txt: Array = []   # "35% × (símbolo) 95", só no detalhe
	if float(S.get("escala_forca", 0.0)) > 0.0:
		escala_txt.append("%s × %s %s" % [CONTA.pct(float(S["escala_forca"])), simbolo_token("fisico"), CONTA.num(snappedf(float(H.get("forca", 0.0)), 0.1))])
	if float(S.get("escala_magia", 0.0)) > 0.0:
		escala_txt.append("%s × %s %s" % [CONTA.pct(float(S["escala_magia"])), simbolo_token("magico"), CONTA.num(snappedf(float(H.get("poder_magico", 0.0)), 0.1))])
	var escala_val := CONTA.escala(H, S)
	var base_dano := CONTA.base_dano(cls, idx, S, forma)
	# cartas (e buff Fúria do mapa) multiplicam tudo: o número normal já é o final
	var mult := CONTA.mult_dano(g, mods, tecla)
	var origem := CONTA.partes_dano(g, m, tecla)
	if m != null and "buff_dano_t" in m and m.buff_dano_t > 0.0:
		var furia := float(g.BAL.get("buffs", {}).get("dano", {}).get("bonus", 0.25))
		mult *= 1.0 + furia
		origem.append("+%s %s" % [CONTA.pct(furia), IDIOMA.t("Fúria do mapa")])
	var final_de := func(v: float) -> String: return str(roundi(v * mult))
	var d := ""
	if base_dano > 0.0:
		d = "%s %s %s" % [final_de.call(base_dano + escala_val), simbolo, tipo_txt]
		if cls == "aion" and forma == 1 and idx == 0:
			d += " · +%s por acerto seguido, até +%s" % [final_de.call(float(S.get("combo_bonus_ponteiro", 14.0))), final_de.call(float(S.get("combo_bonus_ponteiro", 14.0)) * float(S.get("combo_max_ponteiro", 4.0)))]
		if cls == "aion" and forma == 1 and idx == 3:
			d += " · %s lanças" % num(S.get("quantidade_lancas_ponteiro", 7.0))
		if S.has("tick") and not (cls == "aion" and forma == 0 and idx == 2):
			d += " a cada %s s" % CONTA.num(float(S["tick"]))
	if float(S.get("dano_final", 0.0)) > 0.0:
		var fim_txt: String = final_de.call(float(S["dano_final"]) + escala_val)
		if d == "":
			d = "%s %s %s" % [fim_txt, simbolo, tipo_txt]   # só tem o golpe final (ult do Atlas)
		else:
			d += (" · %s na explosão" if S.has("tick") or cls == "vorana" else " · %s no golpe final") % fim_txt
	if d != "":
		if float(S.get("dano_carregado", 0.0)) > 0.0:
			d += " · carregado %s" % final_de.call(float(S["dano_carregado"]) + escala_val)
		if float(S.get("bonus_distancia", 0.0)) > 0.0:
			d += " · +%s de longe" % final_de.call(float(S["bonus_distancia"]))
		if float(S.get("parte_verdadeira", 0.0)) > 0.0:
			d += " · %s%% %s %s" % [num(float(S["parte_verdadeira"]) * 100.0), simbolo_token("verdadeiro"), IDIOMA.t("ignora defesa")]
		rows.append(["DANO", d])
	# CTRL: de onde o número sai, passo a passo
	if detalhe and d != "":
		var b0 := base_dano if base_dano > 0.0 else float(S.get("dano_final", 0.0))
		var conta := "%s base" % CONTA.num(b0)
		if not escala_txt.is_empty():
			conta += " + %s (%s) = %s" % [CONTA.num(snappedf(escala_val, 0.1)), " + ".join(escala_txt), CONTA.num(snappedf(b0 + escala_val, 0.1))]
		if not origem.is_empty():
			conta += " × %s (%s) = %s" % [CONTA.num(mult), ", ".join(origem), final_de.call(b0 + escala_val)]
		rows.append(["CONTA", conta])
		# efeitos de carta que dependem da hora (sorte, vida do alvo): ficam fora do total
		var bonus: Array = CONTA.bonus_condicional(g, m, S)
		if not bonus.is_empty():
			rows.append(["BÔNUS", " · ".join(bonus)])
	# penetração: quanto da defesa do alvo esta skill atravessa
	var pen_pct := float(S.get("penetracao_pct", 0.0))
	var pen_flat := 0.0
	if tipo == "fisico":
		pen_flat = float(H.get("penetracao_fisica", 0.0))
		pen_pct += float(H.get("penetracao_fisica_pct", 0.0))
	elif tipo == "magico":
		pen_flat = float(H.get("penetracao_magica", 0.0))
		pen_pct += float(H.get("penetracao_magica_pct", 0.0))
	if detalhe and (pen_pct > 0.0 or pen_flat > 0.0):
		var alvo_def := "armadura" if tipo == "fisico" else "resistência mágica"
		var pen_txt := ""
		if pen_pct > 0.0:
			pen_txt += "ignora %s%% da %s" % [num(pen_pct * 100.0), alvo_def]
		if pen_flat > 0.0:
			pen_txt += "%s%s de penetração" % [" · " if pen_txt != "" else "", num(pen_flat)]
		rows.append(["PENETRA", pen_txt])
	# cura com fórmula: fração da vida máxima + escala x força
	if float(S.get("cura", 0.0)) > 0.0:
		var vida_max: float = m.maxhp if m != null and "maxhp" in m else float(H.get("vida", 0.0))
		var cura_total: float = vida_max * float(S["cura"]) + float(S.get("escala_cura", 0.0)) * float(H.get("forca", 0.0))
		rows.append(["CURA", "%s %s" % [simbolo_token("vida"), num(roundf(cura_total))]] if not detalhe else ["CURA", "%s × %s %s + %s × %s %s = %s" % [CONTA.pct(float(S["cura"])), num(roundf(vida_max)), simbolo_token("vida"), CONTA.pct(float(S.get("escala_cura", 0.0))), num(H.get("forca", 0.0)), simbolo_token("fisico"), num(roundf(cura_total))]])
	# recarga
	var rc := ""
	if idx == 3:
		rc = "Fúria no ápice (apanhar enche)" if cls == "brom" else "barra de ult cheia (causar dano enche)"
		if float(S.get("recarga", 0)) > 0.0:
			rc += " · %s s" % num(S["recarga"])
	elif float(S.get("recarga", 0)) > 0.0:
		# cartas de recarga fazem o tempo andar mais rápido: mostra quanto demora de verdade
		var ritmo := CONTA.pressa(g, mods, tecla)
		var rec_final := CONTA.num(snappedf(float(S["recarga"]) / ritmo, 0.01 if float(S["recarga"]) < 2.0 else 0.1)) + " s"
		rc = rec_final
		var origem_rec := CONTA.partes_recarga(g, m, tecla)
		if detalhe and not origem_rec.is_empty():
			rc = "%s s ÷ %s (%s) = %s" % [CONTA.num(float(S["recarga"])), CONTA.num(ritmo), ", ".join(origem_rec), rec_final]
		if float(S.get("recarga_final", 0)) > 0.0:
			rc += " (último golpe %s s)" % CONTA.num(snappedf(float(S["recarga_final"]) / ritmo, 0.01))
	if int(S.get("cargas", 0)) > 1:
		rc += " · %d cargas" % int(S["cargas"])
	if rc != "":
		rows.append(["RECARGA", rc])
	# alcance
	var al := ""
	if float(S.get("alcance", 0)) > 0.0:
		al = meters(float(S["alcance"]))
		if float(S.get("raio", 0)) >= 24.0:
			al += " · área de %s" % meters(float(S["raio"]))
	elif float(S.get("distancia", 0)) > 0.0:
		al = meters(float(S["distancia"]))
	elif idx == 4 and float(S.get("velocidade", 0)) > 0.0 and float(S.get("duracao", 0)) > 0.0:
		al = "avança %s" % meters(float(S["velocidade"]) * float(S["duracao"]))
	elif float(S.get("raio", 0)) > 12.0:
		al = "corpo a corpo · %s" % meters(float(S["raio"])) if idx == 0 else "área de %s" % meters(float(S["raio"]))
	if al != "":
		rows.append(["ALCANCE", al])
	# efeitos
	var ef: Array = []
	for k in [["atordoa", "atordoa %s s"], ["atordoa_parry", "parry atordoa %s s"], ["prende", "prende %s s"], ["frio", "+%s Frio"],
			["lentidao", "lentidão"], ["perfura", "atravessa"], ["quica", "ricocheteia"], ["armadura", "imparável"],
			["teleguiado", "teleguiado"], ["puxao", "puxa"], ["forca_puxao", "puxa"], ["duracao", "dura %s s"]]:
		var v := float(S.get(k[0], 0))
		if v <= 0.0 or (k[0] == "duracao" and idx == 4):
			continue
		if k[0] in ["perfura", "quica"] and v < 1.0:
			continue
		var s: String = k[1] % CONTA.num(v) if "%s" in k[1] else k[1]
		if not s in ef:
			ef.append(s)
	if not ef.is_empty():
		rows.append(["EFEITOS", ", ".join(ef.slice(0, 4))])
	return rows


static func _linha_tokens(txt: String) -> Array:
	var out: Array = []
	var resto := IDIOMA.t(txt)
	while resto != "":
		var ini := resto.find("[icone:")
		if ini < 0:
			for palavra in resto.split(" ", false):
				out.append(palavra)
			break
		if ini > 0:
			for palavra in resto.substr(0, ini).split(" ", false):
				out.append(palavra)
		var fim := resto.find("]", ini)
		if fim < 0:
			out.append(resto.substr(ini))
			break
		out.append({"icone": resto.substr(ini + 7, fim - ini - 7)})
		resto = resto.substr(fim + 1)
	return out


static func _linha_layout(txt: String, largura: float, tamanho: int) -> Array:
	var f := ThemeDB.fallback_font
	var linhas: Array = [[]]
	var x := 0.0
	var icone_tam := float(simbolos_cfg().get("tamanho_tooltip", 15))
	for token in _linha_tokens(txt):
		var tw := icone_tam if token is Dictionary else f.get_string_size(str(token), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
		var espaco := 4.0 if x > 0.0 else 0.0
		if x + espaco + tw > largura and x > 0.0:
			linhas.append([])
			x = 0.0
			espaco = 0.0
		linhas[-1].append([token, x + espaco, tw])
		x += espaco + tw
	return linhas


static func rows_height(rows: Array, w: float) -> float:
	var h := 0.0
	for r in rows:
		var linhas := _linha_layout(str(r[1]), w - 70.0, tooltip_tamanho("linha_tamanho", 12))
		h += maxf(20.0, float(linhas.size()) * 16.0 + 4.0)
	return h


static func draw_skill_rows(g, rows: Array, pos: Vector2, w: float, col: Color, a: float = 1.0) -> float:
	var y := pos.y
	var f := ThemeDB.fallback_font
	var tamanho := tooltip_tamanho("linha_tamanho", 12)
	var icone_tam := float(simbolos_cfg().get("tamanho_tooltip", 15))
	for r in rows:
		g.draw_rect(Rect2(pos.x, y - 10.0, 62.0, 14.0), Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, 0.9 * a))
		text(g, r[0], Vector2(pos.x, y + 1.5), tooltip_tamanho("rotulo_tamanho", 10), Color(col.r, col.g, col.b, a).lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER, 62.0)
		var linhas := _linha_layout(str(r[1]), w - 70.0, tamanho)
		for li in range(linhas.size()):
			for item in linhas[li]:
				var token = item[0]
				var tx: float = pos.x + 70.0 + float(item[1])
				var ty: float = y + 1.0 + float(li) * 16.0
				if token is Dictionary:
					simbolo(g, str(token["icone"]), Vector2(tx + icone_tam * 0.5, ty - 4.0), icone_tam, a)
				else:
					g.draw_string(f, Vector2(tx, ty), str(token), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color(0.95, 0.95, 1.0, a))
		y += maxf(20.0, float(linhas.size()) * 16.0 + 4.0)
	return y


# painel flutuante: nome, tecla, descrição e as linhas de números
static func skill_tip(g, cls: String, idx: int, anchor: Vector2, m = null) -> void:
	var tecla_idx := idx
	if idx == 6:
		idx = 5   # tecla C do Aion: tooltip da skill "f", explicando os dois kits
	var S: Dictionary = g.BAL.get(cls, {}).get("skills", {}).get(SK_KEYS[idx], {})
	if cls == "sirius" and m != null and idx <= 4:
		S = g.sk(m, SK_KEYS[idx])
	var col: Color = CLS_COL.get(cls, GOLD)
	var rows := skill_rows(g, cls, idx, m, CONTA.detalhe())
	var w := 320.0
	var f := ThemeDB.fallback_font
	var chave_desc := "desc"
	if cls == "aion" and m != null and idx <= 4:
		chave_desc = "desc_perto" if int(m.aion_forma) == 1 else "desc_longe"
	var desc := CONTA.descricao(g, cls, SK_KEYS[idx], S, chave_desc, m)
	var dh := f.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13)).y
	# o aviso do CTRL só aparece quando há conta para mostrar (skill sem dano nem cura não tem)
	var dica: bool = not CONTA.detalhe() and rows.any(func(l): return l[0] in ["DANO", "CURA"])
	var topo := 58.0   # a descrição começa embaixo do ícone, para não passar por cima dele
	var h := topo - 8.0 + dh + 10.0 + rows_height(rows, w - 24.0) + (20.0 if dica else 4.0)
	var r := _quadro_tooltip(g, anchor, w, h)
	g.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.45))
	panel_bg(g, r)
	g.draw_rect(r, GOLD, false, 1.5)
	g.draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), col)
	var kb := Rect2(r.position.x + 12.0, r.position.y + 10.0, 42.0, 18.0)
	g.draw_rect(kb, Color(col.r * 0.45, col.g * 0.45, col.b * 0.45))
	g.draw_rect(kb, col, false, 1.0)
	text(g, key_name(g, tecla_idx), Vector2(kb.position.x, kb.position.y + 13.0), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, kb.size.x)
	text(g, str(S.get("nome", "?")), Vector2(r.position.x + 62.0, r.position.y + 25.0), tooltip_tamanho("titulo_tamanho", 16), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, w - 150.0, true)
	var arte_tip: Texture2D = arte_skill(g, cls, idx, forma_de(m) if m != null else 0)
	if arte_tip != null:
		g.draw_texture_rect(arte_tip, Rect2(r.end.x - 46.0, r.position.y + 6.0, 38.0, 38.0), false)
		g.draw_rect(Rect2(r.end.x - 46.0, r.position.y + 6.0, 38.0, 38.0), cor_predominante(cls), false, 1.5)
	else:
		text(g, SK_LABEL[idx].to_upper(), Vector2(r.position.x, r.position.y + 24.0), 9, Color(col.r, col.g, col.b).lightened(0.3), HORIZONTAL_ALIGNMENT_RIGHT, w - 12.0)
	g.draw_multiline_string(f, Vector2(r.position.x + 12.0, r.position.y + topo), desc, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13), -1, Color(0.85, 0.86, 0.94))
	draw_skill_rows(g, rows, Vector2(r.position.x + 12.0, r.position.y + topo + dh + 10.0), w - 24.0, col)
	if dica:
		text(g, "Segure CTRL para ver a conta", Vector2(r.position.x, r.end.y - 8.0), 10, Color(0.62, 0.68, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, w - 12.0)
	# setinha apontando para o ícone
	_seta_tooltip(g, r, anchor)


# tooltip do C do Aion: trocar de forma, dois kits de skills
static func forma_tip(g, m, anchor: Vector2) -> void:
	var S: Dictionary = g.BAL.get(m.cls, {}).get("skills", {}).get("f", {})
	var col: Color = cor_predominante(m.cls)
	var w := 320.0
	var desc := CONTA.descricao(g, m.cls, "f", S, "desc", m)
	var f := ThemeDB.fallback_font
	var dh := f.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13)).y
	var h := 52.0 + dh + 22.0
	var r := _quadro_tooltip(g, anchor, w, h)
	g.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.45))
	panel_bg(g, r)
	g.draw_rect(r, GOLD, false, 1.5)
	g.draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), col)
	var arte_f: Texture2D = arte_forma(g, forma_de(m), false, m.cls)
	if arte_f != null:
		g.draw_texture_rect(arte_f, Rect2(r.position.x + 12.0, r.position.y + 8.0, 38.0, 38.0), false)
		g.draw_rect(Rect2(r.position.x + 12.0, r.position.y + 8.0, 38.0, 38.0), col, false, 1.5)
	text(g, str(S.get("nome", "Trocar de Forma")), Vector2(r.position.x + 60.0, r.position.y + 25.0), tooltip_tamanho("titulo_tamanho", 16), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, w - 130.0, true)
	text(g, key_name(g, 6), Vector2(r.position.x + 60.0, r.position.y + 42.0), 11, Color(col.r, col.g, col.b).lightened(0.35))
	g.draw_multiline_string(f, Vector2(r.position.x + 12.0, r.position.y + 64.0), desc, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13), -1, Color(0.85, 0.86, 0.94))
	text(g, "RECARGA  %s s" % num(float(S.get("recarga", 5.0))), Vector2(r.position.x + 12.0, r.end.y - 8.0), 11, Color(0.85, 0.9, 1.0))
	_seta_tooltip(g, r, anchor)


# tooltip do slot de poção (6º slot do HUD)
static func pocao_tip(g, m, anchor: Vector2) -> void:
	var PC: Dictionary = g.BAL.get("pocao", {})
	var cura: bool = m.pocao_tipo == "cura"
	var col := Color(0.95, 0.25, 0.30) if cura else Color(0.4, 0.7, 1.0)
	var rows: Array = []
	rows.append(["TIPO", "Cura" if cura else "Escudo"])
	if cura:
		rows.append(["EFEITO", "Cura %d%% da vida máx na hora" % int(float(PC.get("cura_pct", 0.30)) * 100.0)])
	else:
		rows.append(["EFEITO", "Escudo %d%% da vida máx por %d s" % [int(float(PC.get("escudo_pct", 0.25)) * 100.0), int(float(PC.get("escudo_duracao", 4.0)))]])
	rows.append(["RECARGA", "%d s" % int(float(PC.get("recarga", 40.0)))])
	rows.append(["TECLA", key_name(g, 5)])
	var w := 320.0
	var f := ThemeDB.fallback_font
	var desc := IDIOMA.t("Escolhida no loadout, antes da partida. Começa pronta.")
	var dh := f.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13)).y
	var h := 40.0 + dh + 10.0 + rows_height(rows, w - 24.0) + 4.0
	var r := _quadro_tooltip(g, anchor, w, h)
	g.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.45))
	panel_bg(g, r)
	g.draw_rect(r, GOLD, false, 1.5)
	g.draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), col)
	var kb := Rect2(r.position.x + 12.0, r.position.y + 10.0, 42.0, 18.0)
	g.draw_rect(kb, Color(col.r * 0.45, col.g * 0.45, col.b * 0.45))
	g.draw_rect(kb, col, false, 1.0)
	text(g, key_name(g, 5), Vector2(kb.position.x, kb.position.y + 13.0), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, kb.size.x)
	text(g, "Poção de " + ("Cura" if cura else "Escudo"), Vector2(r.position.x + 62.0, r.position.y + 25.0), tooltip_tamanho("titulo_tamanho", 16), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, w - 150.0, true)
	text(g, "CONSUMÍVEL", Vector2(r.position.x, r.position.y + 24.0), 9, Color(col.r, col.g, col.b).lightened(0.3), HORIZONTAL_ALIGNMENT_RIGHT, w - 12.0)
	g.draw_multiline_string(f, Vector2(r.position.x + 12.0, r.position.y + 48.0), desc, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, tooltip_tamanho("descricao_tamanho", 13), -1, Color(0.85, 0.86, 0.94))
	draw_skill_rows(g, rows, Vector2(r.position.x + 12.0, r.position.y + 48.0 + dh + 10.0), w - 24.0, col)
	_seta_tooltip(g, r, anchor)


# ---------------------------------------------------------------- som de hover
# Toda tela chama UI.hov(g, retângulo, mouse_em_cima) ao desenhar um botão/carta. Quando o mouse
# entra num retângulo novo, toca o som "hover" (uma vez). main.gd chama hover_tick no começo do _draw.
static var _hov_now := Rect2()
static var _hov_last := Rect2()
static var _hov_any := false


static func hov(_g, r: Rect2, on: bool) -> void:
	on= on and FocoJanela.aceita_hover()
	if on:
		_hov_now = r
		_hov_any = true


static func hover_tick(g) -> void:
	if _hov_any and _hov_now != _hov_last and g.settings.get("som_hover", true):
		g.sfx.play("hover")
	_hov_last = _hov_now if _hov_any else Rect2()
	_hov_any = false
