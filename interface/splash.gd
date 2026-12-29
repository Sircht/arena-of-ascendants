extends RefCounted
# Splash art animada de cada personagem e tela VS antes da partida.
# Tudo é desenhado com os sprites que já existem em assets/<classe>/.

const UI := preload("res://interface/ui.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const DUR := 3.8   # dá tempo de ler a dica (ESPAÇO pula)
# pose de destaque de cada classe na splash
const POSE := {"war": "atk3", "arc": "pierce3", "mag": "atk4", "dk": "ult4", "brom": "atk4", "ves": "atk_s2", "aion": "selecao", "atlas": "selecao", "daiken": "selecao", "vorana": "selecao", "mori": "selecao", "aurelia": "selecao", "gravion": "selecao", "anthares": "selecao", "solenne": "selecao", "tekton": "selecao", "sirius": "selecao"}
const POSE_H := {"war": 270.0, "arc": 270.0, "mag": 250.0, "dk": 300.0, "brom": 300.0, "ves": 280.0, "aion": 300.0, "atlas": 320.0, "daiken": 300.0, "vorana": 300.0, "mori": 310.0, "aurelia": 300.0, "gravion": 300.0, "anthares": 310.0, "solenne": 300.0, "tekton": 310.0, "sirius": 310.0}
const QUOTE := {
	"war": "\"Fique de pé, se conseguir.\"",
	"arc": "\"Uma flecha. Um alvo. Fim.\"",
	"mag": "\"O inverno não perdoa.\"",
	"dk": "\"A escuridão já te escolheu.\"",
	"brom": "\"Quanto mais você bate, mais eu cresço.\"",
	"ves": "\"Você nem vai me ver chegar.\"",
	"aion": "\"Eu conheço a última hora de todas as coisas.\"",
	"atlas": "\"O céu não cai. Eu seguro.\"",
	"daiken": "\"Escuta. O ar já bateu.\"",
	"vorana": "\"Mão pra cima. A minha já tá.\"",
	"mori": "\"Não, não, não. Hoje ninguém morre.\"",
	"aurelia": "\"A noite acaba onde eu piso.\"",
	"gravion": "\"Pode correr. A lâmina já está na sua frente.\"",
	"anthares": "\"Você e eu. O resto só atrapalha.\"",
	"solenne": "\"Fica na frente. Desta vez é bom levar um tiro meu.\"",
	"sirius": "\"Você viu o clarão. Agora conte.\"",
	"tekton": "\"Pode correr. Eu já desenhei a parede.\""
}


static var _arte_rework := {}
static var _luz: GradientTexture2D = null
static var _splash_rework := {}
static var _artes_padronizadas := {}

## Artes padronizadas aprovadas (data/artes_padronizadas.json): splash e retrato
## transparentes no mesmo canvas para todos, trocáveis só pelo PNG. Atlas segue
## com a arte atual, nomeado pendente no JSON, até ganhar a dele padronizada.
static func artes_padronizadas() -> Dictionary:
	if _artes_padronizadas.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/artes_padronizadas.json"))
		_artes_padronizadas = d if d is Dictionary else {}
	return _artes_padronizadas


static func caminho_arte_padronizada(cls: String, tipo: String, forma := "") -> String:
	var heroi: Dictionary = artes_padronizadas().get("herois", {}).get(cls, {})
	if forma != "":
		var formas: Dictionary = heroi.get("formas", {})
		if formas.has(forma):
			return str(formas[forma].get(tipo, ""))
	return str(heroi.get(tipo, ""))


static func tem_arte_padronizada(cls: String) -> bool:
	var heroi: Dictionary = artes_padronizadas().get("herois", {}).get(cls, {})
	return not heroi.is_empty() and not bool(heroi.get("pendente_padronizar", false))


static func retrato_padronizado(g, cls: String, forma := "") -> Texture2D:
	var chave := cls + ":retrato:" + forma
	if not _splash_rework.has(chave):
		var path := caminho_arte_padronizada(cls, "retrato", forma)
		_splash_rework[chave] = g.load_png(path) if path != "" and (FileAccess.file_exists(path) or ResourceLoader.exists(path)) else null
	return _splash_rework[chave]


## Caminho da arte de corpo inteiro: a da skin equipada (ou da forma pedida), a splash
## padronizada quando existe, senão selecao.png. forma "original" ignora a skin equipada.
## solta = true pede o boneco sem fundo (campo "recorte" da skin), para as telas de seleção e versus.
static func caminho_arte_rework(g, cls: String, forma := "", solta := false) -> String:
	if forma == "original":
		forma = ""
	elif cls == "atlas" or SKINS.ARQUIVOS.has(cls):   # Atlas e heróis com skin em nucleo/skins_heroi.gd
		var skin_id := forma
		if skin_id == "":
			skin_id = SKINS.equipada(cls, g.prof if g.prof is Dictionary else {})
		if skin_id != "":
			var skin: Dictionary = SKINS.dados(cls, skin_id)
			var cena := str(skin.get("splash", ""))
			return str(skin.get("recorte", cena)) if solta else cena
	var path := caminho_arte_padronizada(cls, "splash", forma)
	if path == "" or not (FileAccess.file_exists(path) or ResourceLoader.exists(path)):
		path = "res://assets/%s/selecao.png" % cls
	return path


## Corpo inteiro e solto do destaque, já carregado (lido uma vez por arquivo).
static func arte_rework(g, cls: String, forma := "") -> Texture2D:
	var path := caminho_arte_rework(g, cls, forma, true)
	if not _arte_rework.has(path):
		_arte_rework[path] = g.load_png(path) if path != "" and (FileAccess.file_exists(path) or ResourceLoader.exists(path)) else null
	return _arte_rework[path]


## Fundo do destaque: retrato padronizado esmaecido atrás do corpo. Quem ainda
## não tem arte padronizada (Atlas) mantém a splash_rework.jpg atual.
static func splash_rework(g, cls: String, forma := "") -> Texture2D:
	if tem_arte_padronizada(cls):
		return retrato_padronizado(g, cls, forma)
	var chave := cls + ":fundo"
	if not _splash_rework.has(chave):
		var path := "res://assets/%s/splash_rework.jpg" % cls
		_splash_rework[chave] = g.load_png(path) if FileAccess.file_exists(path) or ResourceLoader.exists(path) else null
	return _splash_rework[chave]


## Padronização da arte de corpo inteiro por herói (data/selecao_layout.json -> artes_destaque):
## escala ancorada no pé, descida de quem flutua no canvas, brilho de herói escuro e contorno.
static var _artes_destaque := {}
static func arte_padrao(cls: String) -> Dictionary:
	if _artes_destaque.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
		_artes_destaque = d.get("artes_destaque", {}) if d is Dictionary else {}
	var out: Dictionary = (_artes_destaque.get("padrao", {}) as Dictionary).duplicate()
	for k in (_artes_destaque.get(cls, {}) as Dictionary):
		out[k] = _artes_destaque[cls][k]
	return out


# luz redonda que some aos poucos, sem anéis marcados
static func luz(g, centro: Vector2, raio: float, cor: Color) -> void:
	if _luz == null:
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.5, Color(1, 1, 1, 0.42))
		_luz = GradientTexture2D.new()
		_luz.gradient = gr
		_luz.fill = GradientTexture2D.FILL_RADIAL
		_luz.fill_from = Vector2(0.5, 0.5)
		_luz.fill_to = Vector2(1.0, 0.5)
		_luz.width = 256
		_luz.height = 256
	g.draw_texture_rect(_luz, Rect2(centro - Vector2(raio, raio), Vector2(raio, raio) * 2.0), false, cor)


static func draw_rework(g, cls: String, cx: float, foot: float, h: float, flip := false, alpha := 1.0, flash := 0.0, forma := "", arte: Texture2D = null) -> bool:
	# arte: quem já carregou em segundo plano (o hub) entrega pronta; sem ela, lê aqui
	var art := arte if arte != null else arte_rework(g, cls, forma)
	if art == null or h <= 1.0:
		return false
	var pad := arte_padrao(cls)
	h *= float(pad.get("escala", 1.0))
	foot += h * float(pad.get("desloca_y_fracao", 0.0))
	var brilho := float(pad.get("brilho", 1.0))
	var w := h * float(art.get_width()) / float(art.get_height())
	var col: Color = UI.CLS_COL.get(cls, GOLD)
	# Boneco solto no fundo (ordem de Christopher, 16/12/2026): nada de quadrado,
	# caixa ou moldura delimitando o PNG inteiro. Destaque so por luz atras do corpo.
	luz(g, Vector2(cx, foot - h * 0.48), h * 0.50, Color(col, 0.26 * alpha))
	var rect := Rect2(cx - w * 0.5, foot - h, w, h)
	if flip:
		g.draw_set_transform(Vector2(cx, foot), 0.0, Vector2(-1.0, 1.0))
		rect.position.x = -w * 0.5
		rect.position.y = -h
	# contorno escuro atrás do corpo: leitura igual para herói fino ou escuro
	var contorno := float(pad.get("contorno", 0.0)) * alpha
	if contorno > 0.01:
		var passo := maxf(1.5, h * 0.008)
		for d in [Vector2(-passo, 0), Vector2(passo, 0), Vector2(0, -passo), Vector2(0, passo)]:
			g.draw_texture_rect(art, Rect2(rect.position + d, rect.size), false, Color(0.01, 0.02, 0.06, contorno))
	g.draw_texture_rect(art, rect, false, Color(brilho, brilho, brilho, alpha))
	if flash > 0.0:
		g.draw_texture_rect(art, rect, false, Color(3, 3, 3, flash * alpha))
	if flip:
		g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


static func ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


static func back_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c := 1.9
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


static func hero_name(g, cls: String) -> String:
	return str(g.CLS[cls]["name"]).to_upper()


static func class_name_of(g, cls: String) -> String:
	return str(g.CLS[cls].get("classe", g.CLS[cls]["name"]))


# Desenha a splash de uma classe. side: 0 = esquerda (jogador), 1 = direita (inimigo). t = segundos desde o início.
static func draw_side(g, cls: String, side: int, t: float, pname: String, title: String) -> void:
	var col: Color = UI.CLS_COL[cls]
	var s := 1.0 if side == 0 else -1.0
	var slide := ease_out(t / 0.35)
	var ox := (1.0 - slide) * -520.0 * s
	# painel diagonal na cor da classe
	var top_x := 560.0 if side == 0 else 400.0
	var bot_x := 400.0 if side == 0 else 560.0
	var edge := 0.0 if side == 0 else 960.0
	var poly := PackedVector2Array([Vector2(edge + ox, 0), Vector2(top_x + ox, 0), Vector2(bot_x + ox, 600), Vector2(edge + ox, 600)])
	var dark := Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.96)
	g.draw_colored_polygon(poly, dark)
	# faixas diagonais que correm (sensação de velocidade)
	for k in range(7):
		var yy := fmod(t * 380.0 * (1.0 + k * 0.13) + k * 97.0, 760.0) - 80.0
		var xx := (130.0 + k * 52.0) if side == 0 else (830.0 - k * 52.0)
		var c := Color(col.r, col.g, col.b, 0.10 + 0.04 * (k % 3))
		g.draw_line(Vector2(xx + ox + 40.0 * s, yy), Vector2(xx + ox - 40.0 * s, yy + 160.0), c, 6.0 + k % 3 * 4.0)
	# raios de luz girando atrás do personagem
	var cx := (250.0 if side == 0 else 710.0) + ox
	var cy := 300.0
	var rays := 12
	for k in range(rays):
		var a := t * 0.5 * s + TAU * float(k) / float(rays)
		var w := 0.09
		var r := 520.0
		var rc := Color(col.r, col.g, col.b, 0.10 if k % 2 == 0 else 0.05)
		g.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy), Vector2(cx + cos(a - w) * r, cy + sin(a - w) * r), Vector2(cx + cos(a + w) * r, cy + sin(a + w) * r)]), rc)
	# halo
	for k in range(5):
		g.draw_circle(Vector2(cx, cy), 150.0 - k * 26.0, Color(col.r, col.g, col.b, 0.05 + k * 0.025))
	# brasas subindo
	for k in range(26):
		var seed := float(k) * 12.9898
		var px := cx + (fmod(sin(seed) * 43758.5453, 1.0)) * 380.0 - 190.0
		var spd := 50.0 + fmod(absf(sin(seed * 1.7) * 9871.0), 90.0)
		var py := 640.0 - fmod(t * spd + k * 53.0, 700.0)
		var sz := 1.5 + fmod(absf(sin(seed * 3.1) * 777.0), 3.0)
		var flick := 0.5 + 0.5 * sin(t * 6.0 + k)
		g.draw_circle(Vector2(px + sin(t * 2.0 + k) * 8.0, py), sz, Color(col.r, col.g, col.b, 0.35 + 0.5 * flick).lightened(0.3))
	# personagem: entra com "pop", depois respira
	var pop := back_out((t - 0.12) / 0.45)
	if pop > 0.0:
		var h: float = 330.0 * pop
		var bob := sin(t * 2.4) * 4.0
		var foot := 452.0 + bob
		var fl := maxf(0.0, 1.0 - (t - 0.12) / 0.25)
		if not draw_rework(g, cls, cx, foot, h, side == 1, 1.0, fl):
			g.draw_spr(cls, POSE[cls], cx, foot, POSE_H[cls] * pop, side == 1, Color.WHITE)
	# textos: nome do herói, classe, título do jogador e frase
	var tx := ease_out((t - 0.3) / 0.35)
	if tx > 0.0:
		var a := tx
		var nx := (40.0 if side == 0 else 520.0) + (1.0 - tx) * -120.0 * s
		var al := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		UI.text(g, hero_name(g, cls), Vector2(nx, 500.0), 52, Color(1, 1, 1, a), al, 400.0, true)
		UI.text(g, class_name_of(g, cls).to_upper(), Vector2(nx, 526.0), 18, Color(col.r, col.g, col.b, a).lightened(0.3), al, 400.0, true)
		var who := pname + ("  <%s>" % title if title != "" else "")
		UI.text(g, who, Vector2(nx, 552.0), 14, Color(GOLD.r, GOLD.g, GOLD.b, a), al, 400.0, true)
		UI.text(g, QUOTE[cls], Vector2(nx, 576.0), 12, Color(0.85, 0.87, 0.95, a * 0.9), al, 400.0, true)


static func draw_vs(g, t: float) -> void:
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.02, 0.02, 0.04))
	var p0: String = g.my_cls
	var p1: String = g.enemy_cls
	draw_side(g, p0, 0, t, g.acc_name, g.acc_title)
	var three: bool = g.mode == "3x3"
	draw_side(g, p1, 1, maxf(0.0, t - 0.08), "Time inimigo" if three else "Bot " + g.DIFF_NAMES[g.diff], "")
	if three:
		# retratos dos outros membros de cada time
		for side in range(2):
			var list: Array = ([g.my_cls] + g.ally_cls) if side == 0 else g.foe_cls
			for i in range(list.size()):
				var k := ease_out((t - 0.6 - i * 0.12) / 0.3)
				if k <= 0.0:
					continue
				var x := (40.0 + i * 58.0) if side == 0 else (868.0 - i * 58.0)
				var r := Rect2(x, 60.0 - (1.0 - k) * 40.0, 52, 52)
				var tex: Texture2D = g.get_tex(list[i], "idle")
				g.draw_rect(r, Color(0.05, 0.05, 0.08, k))
				if tex != null:
					g.draw_texture_rect_region(tex, r, Rect2(0, 0, tex.get_size().x, tex.get_size().x), Color(1, 1, 1, k))
				g.draw_rect(r, Color(UI.CLS_COL[list[i]], k), false, 2.0)
		UI.text(g, "3 x 3", Vector2(0, 124), 26, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	# faixa central e "VS"
	var vt := (t - 0.45) / 0.3
	if vt > 0.0:
		var sc := back_out(vt) * (1.0 + 0.04 * sin(t * 9.0))
		var sz := int(110.0 * sc)
		var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * maxf(0.0, 1.0 - vt) * 10.0
		g.draw_line(Vector2(560, 0), Vector2(400, 600), Color(1, 1, 1, 0.9 * minf(1.0, vt)), 4.0)
		UI.text(g, "VS", Vector2(0, 330.0 + sz * 0.3) + shake, sz, GOLD.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
		var fl := maxf(0.0, 1.0 - vt * 2.5)
		if fl > 0.0:
			g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(1, 1, 1, fl * 0.6))
	draw_tip(g, t)


# faixa de cima: dica de jogo + um trecho de lore (data/dicas.json), troca a cada partida
static func draw_tip(g, t: float) -> void:
	var k := ease_out((t - 0.75) / 0.4)
	if k <= 0.0 or (g.vs_tip == "" and g.vs_lore == ""):
		return
	var r := Rect2(216, 8.0 - (1.0 - k) * 30.0, 528, 88)
	g.draw_rect(r, Color(0.03, 0.03, 0.05, 0.88 * k))
	g.draw_rect(r, Color(GOLD.r, GOLD.g, GOLD.b, 0.8 * k), false, 1.5)
	g.draw_rect(r.grow(-3.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.22 * k), false, 1.0)
	UI.gem(g, Vector2(r.position.x + 18, r.position.y + 15), 5.0, Color(GOLD.r, GOLD.g, GOLD.b, k))
	UI.text_serif(g, "DICA", Vector2(r.position.x + 30, r.position.y + 20), 12, Color(GOLD.r, GOLD.g, GOLD.b, k))
	var blink := 0.5 + 0.5 * sin(t * 6.0)
	UI.text(g, "clique ou ESPAÇO para pular", Vector2(r.position.x, r.position.y + 19), 9, Color(1, 1, 1, (0.35 + 0.35 * blink) * k), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12.0)
	var f := ThemeDB.fallback_font
	g.draw_multiline_string(f, Vector2(r.position.x + 14, r.position.y + 36), UI.IDIOMA.t(g.vs_tip), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28.0, 12, 2, Color(1, 0.97, 0.9, k))
	g.draw_line(Vector2(r.position.x + 14, r.position.y + 56), Vector2(r.end.x - 14, r.position.y + 56), Color(GOLD.r, GOLD.g, GOLD.b, 0.25 * k), 1.0)
	var lore := "\u201c%s\u201d  \u2014 %s" % [UI.IDIOMA.t(g.vs_lore), UI.IDIOMA.t(g.vs_lore_by)]
	g.draw_multiline_string(UI.body_font(), Vector2(r.position.x + 14, r.position.y + 70), lore, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28.0, 11, 2, Color(0.78, 0.74, 0.92, k))
