extends RefCounted
# Tela de seleção de herói, no formato de "página do herói": palco com nome enorme, citação da
# história e atributos à esquerda e o herói grande à direita; faixa inclinada com as habilidades;
# embaixo, como jogar + habilidade escolhida e a grade de HERÓIS com o botão PRONTO.
# Todos os números mostrados vêm de data/balance.json (mudou lá, muda aqui).

const UI := preload("res://interface/ui.gd")
const SPL := preload("res://interface/splash.gd")
const CARTAS := preload("res://interface/ui_cards.gd")  # arte dos ícones de skill (cartas existentes)
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.03, 0.035, 0.06)
const SK_KEYS := ["b", "q", "e", "r", "s"]
const SK_LABEL := ["Básico", "Habilidade", "Habilidade", "Ultimate", "Mobilidade"]
const LOCK_TIME := 1.3
# ícone de cada skill no draft: arte das cartas (assets/ui/cartas/<id>.png), ordem b/q/e/r/s
const SK_ICONES := {
	"war": ["lamina_afiada", "sangue_de_vulcao", "broquel", "supernova", "botas_do_vento"],
	"arc": ["skilled_sniper", "labareda", "espinheiro", "chuva_de_flechas", "passo_leve"],
	"mag": ["pedra_lunar", "faisca", "fortaleza_de_pedraluz", "coracao_sem_degelo", "atravessador"],
	"dk": ["enxame_do_eclipse", "olho_do_abismo", "fantasma", "porta_do_eclipse", "bolhas"],
	"brom": ["martelo_atordoante", "pele_de_pedra", "dente_de_lobo", "berserker", "sete_leguas"],
	"ves": ["duelista", "terceiro_ato", "marca_sem_nome", "redemoinho", "caca_sem_rosto"],
}


# ---------------------------------------------------------------- áreas clicáveis
static func mode_rect(i: int) -> Rect2:
	return Rect2(380.0 + i * 64.0, 18.0, 60.0, 34.0)

const MODES := ["1x1", "3x3", "ffa", "ffa"]
const MODE_LABELS := ["1 x 1", "3 x 3", "CAOS", "ASCENSÃO"]

static func diff_rect(i: int) -> Rect2:
	return Rect2(640.0 + i * 74.0, 22.0, 70.0, 26.0)

static func logout_rect() -> Rect2:
	return Rect2(870.0, 56.0, 76.0, 22.0)

static func card_rect(g, i: int) -> Rect2:
	# grade de retratos inclinados (canto de baixo à direita)
	# 6 ou mais heróis: os cards encolhem para caber até a borda (960 px)
	var n: int = maxi(5, g.ORDER.size())
	var passo := minf(74.0, 380.0 / float(n))
	return Rect2(566.0 + i * passo, 434.0, passo - 10.0, 80.0)

static func skill_rect(i: int) -> Rect2:
	# fileira de ícones em cima da faixa (o 1º quadrado é o retrato do herói)
	return Rect2(108.0 + i * 60.0, 350.0, 52.0, 52.0)

static func pocao_rect(tipo: String) -> Rect2:
	# 6º slot dividido em dois mini-slots (cura à esquerda, escudo à direita)
	var pr6 := skill_rect(5)
	return Rect2(pr6.position.x, pr6.position.y, 25.0, 52.0) if tipo == "cura" else Rect2(pr6.position.x + 27.0, pr6.position.y, 25.0, 52.0)

static func ready_rect() -> Rect2:
	return Rect2(770.0, 530.0, 172.0, 50.0)

static func arrow_rect(i: int) -> Rect2:
	return Rect2(420.0 if i == 0 else 904.0, 170.0, 36.0, 70.0)


# ---------------------------------------------------------------- estado
static func reset(g) -> void:
	g.sel_phase = "pick"
	g.sel_t = 0.0
	g.foe_cls = []
	g.ally_cls = []


static func choose(g, cls: String) -> void:
	if g.sel_phase != "pick" or cls == g.my_cls:
		return
	g.my_cls = cls
	g.sel_anim = 0.0
	g.sfx.play("select", -2.0, 1.0 + g.ORDER.find(cls) * 0.05)


static func cycle(g, d: int) -> void:
	var i: int = g.ORDER.find(g.my_cls)
	choose(g, g.ORDER[posmod(i + d, g.ORDER.size())])


static func lock_in(g) -> void:
	if g.sel_phase != "pick":
		return
	g.pick_teams()
	g.sel_phase = "lock"
	g.sel_t = 0.0
	g.sfx.play("lockin")


static func update(g, dt: float) -> void:
	if g.sel_phase == "lock":
		var before: float = g.sel_t
		g.sel_t += dt
		# "tique" de roleta enquanto os bots escolhem
		if int(before * 12.0) != int(g.sel_t * 12.0) and g.sel_t < LOCK_TIME - 0.3:
			g.sfx.play("click", -10.0, 1.4)
		if g.sel_t >= LOCK_TIME:
			g.sel_phase = "pick"
			g.begin()


static func click(g, mp: Vector2) -> void:
	for i in range(4):
		if mode_rect(i).has_point(mp) and g.sel_phase == "pick":
			g.modo3d = i == 3
			g.mode = MODES[i]
			g.sfx.play("click")
	for i in range(3):
		if diff_rect(i).has_point(mp):
			g.diff = i
			g.sfx.play("click")
	for i in range(g.ORDER.size()):
		if card_rect(g, i).has_point(mp):
			choose(g, g.ORDER[i])
	for i in range(5):
		if skill_rect(i).has_point(mp):
			g.sel_skill = i
			g.sfx.play("click", -4.0, 1.2)
	if pocao_rect("cura").has_point(mp):
		g.my_pocao = "cura"
		g.sfx.play("click")
	elif pocao_rect("escudo").has_point(mp):
		g.my_pocao = "escudo"
		g.sfx.play("click")
	for i in range(2):
		if arrow_rect(i).has_point(mp):
			cycle(g, -1 if i == 0 else 1)
	if logout_rect().has_point(mp) and g.sel_phase == "pick":
		g.go_hub()
	elif ready_rect().has_point(mp):
		lock_in(g)


static func key(g, code: int) -> void:
	match code:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var i := code - KEY_1
			if i < g.ORDER.size():
				choose(g, g.ORDER[i])
		KEY_LEFT, KEY_A:
			cycle(g, -1)
		KEY_RIGHT, KEY_D:
			cycle(g, 1)
		KEY_UP, KEY_W:
			g.sel_skill = posmod(g.sel_skill - 1, 5)
		KEY_DOWN, KEY_S:
			g.sel_skill = posmod(g.sel_skill + 1, 5)
		KEY_M:
			if g.modo3d:
				g.modo3d = false
				g.mode = "1x1"
			elif g.mode == "1x1":
				g.mode = "3x3"
			elif g.mode == "3x3":
				g.mode = "ffa"
			else:
				g.modo3d = true
			g.sfx.play("click")
		KEY_F:
			g.my_pocao = "escudo" if g.my_pocao == "cura" else "cura"
			g.sfx.play("click")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			lock_in(g)
		KEY_ESCAPE:
			if g.sel_phase == "pick":
				g.go_hub()


# ---------------------------------------------------------------- números automáticos
static func stat_values(g, cls: String) -> Array:
	var d: Dictionary = g.BAL.get(cls, {})
	var sks: Dictionary = d.get("skills", {})
	var b: Dictionary = sks.get("b", {})
	var q: Dictionary = sks.get("q", {})
	var dps := float(b.get("dano", 5)) / maxf(0.1, float(b.get("recarga", 0.4))) + float(q.get("dano", 10)) / maxf(1.0, float(q.get("recarga", 5)))
	var rng := maxf(float(b.get("alcance", 0)), float(b.get("raio", 60)) * 1.3)
	return [
		["VIDA", clampf(float(d.get("vida", 100)) / 160.0, 0.05, 1.0)],
		["VELOCIDADE", clampf(float(d.get("velocidade", 170)) / 210.0, 0.05, 1.0)],
		["DANO", clampf(dps / 34.0, 0.05, 1.0)],
		["ALCANCE", clampf(rng / 560.0, 0.05, 1.0)],
	]


static func fmt(v) -> String:
	var f := float(v)
	if absf(f - roundf(f)) < 0.001:
		return str(int(roundf(f)))
	return ("%.2f" % f).rstrip("0").replace(".", ",")


static func skill_numbers(S: Dictionary) -> String:
	var parts: Array = []
	var names := {"dano": "Dano", "dano_final": "Golpe final", "dano_carregado": "Carregado", "recarga": "Recarga",
		"alcance": "Alcance", "raio": "Raio", "velocidade": "Velocidade", "duracao": "Duração", "atordoa": "Atordoa",
		"perfura": "Perfura", "quica": "Quica", "salta": "Salta", "quantidade": "Tiros", "frio": "Frio", "prende": "Prende"}
	for k in names:
		if S.has(k) and float(S[k]) != 0.0:
			var v: String = fmt(S[k])
			if k in ["recarga", "duracao", "atordoa", "prende"]:
				v += " s"
			if k == "perfura" and int(S[k]) >= 99:
				v = "todos"
			parts.append("%s %s" % [names[k], v])
		if parts.size() >= 5:
			break
	return "  ·  ".join(parts)


# ---------------------------------------------------------------- desenho
# fundo escuro com grade de pontos e brilho de uma cor (também usado na hub)
static func bg(g, col: Color) -> void:
	# a ilha da arena bem escura ao fundo, brilho da cor do herói e brasas subindo
	g.draw_bg(0.82)
	for k in range(6):
		g.draw_circle(Vector2(260, 360), 330.0 - k * 50.0, Color(col.r, col.g, col.b, 0.02 + k * 0.007))
	g.draw_polygon(PackedVector2Array([Vector2(-400, -300), Vector2(1360, -300), Vector2(1360, 90), Vector2(-400, 90)]),
		PackedColorArray([Color(0.02, 0.02, 0.03, 0.85), Color(0.02, 0.02, 0.03, 0.85), Color(0.02, 0.02, 0.03, 0.0), Color(0.02, 0.02, 0.03, 0.0)]))
	g.draw_line(Vector2(0, 84), Vector2(960, 84), Color(GOLD_LINE, 0.25), 1.0)
	UI.embers(g, Time.get_ticks_msec() / 1000.0, 30)


const GOLD_LINE := Color(0.94, 0.7, 0.29)


static func logo(g) -> void:
	if g.marca_tex != null:
		g.draw_texture(g.marca_tex, Vector2(14, 4))
		return
	var lg := PackedVector2Array([Vector2(24, 18), Vector2(150, 18), Vector2(142, 56), Vector2(16, 56)])
	g.draw_colored_polygon(lg, Color.WHITE)
	g.draw_polyline(lg + PackedVector2Array([lg[0]]), INK, 3.0)
	UI.text(g, "ARENA", Vector2(16, 47), 28, INK, HORIZONTAL_ALIGNMENT_CENTER, 134.0)
	g.draw_rect(Rect2(40, 54, 92, 12), Color(0.2, 0.75, 0.35))
	UI.text(g, "PVP", Vector2(40, 64), 9, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 92.0)


const CREAM := Color(0.98, 0.93, 0.8)          # títulos e barras cheias
const TEAL := Color(0.3, 0.83, 0.85)           # faixa e molduras (cor do Santuário)
const DEEP := Color(0.025, 0.075, 0.09)        # fundo da parte de baixo
const STAT_PT := ["VIDA", "VELOCIDADE", "DANO", "ALCANCE"]


# Layout (960 x 600), de cima para baixo:
#   topo: logo, modo, bots, conta
#   palco: nome enorme, frase da história, atributos à esquerda; herói grande à direita
#   faixa azul inclinada com o retrato + 5 habilidades (passe o mouse ou W/S para ver)
#   embaixo: como jogar e a habilidade escolhida à esquerda; grade de HERÓIS, time e PRONTO à direita
static func draw(g) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var cls: String = g.my_cls
	var col: Color = UI.CLS_COL[cls]
	var data: Dictionary = g.BAL.get(cls, {})
	var mp: Vector2 = g.get_global_mouse_position()
	var slide := SPL.ease_out(g.sel_anim / 0.3)
	draw_stage_bg(g, col, t)
	draw_top(g, mp)
	draw_hero_art(g, cls, col, t)
	draw_identity(g, cls, col, data, slide)
	draw_band(g, cls, col, mp, t)
	draw_skill_info(g, cls, col, data, mp)
	draw_roster(g, cls, mp)
	draw_team(g, cls)
	draw_ready(g, mp, t)
	if g.bal_err != "":
		UI.text(g, g.bal_err, Vector2(0, 116), 11, Color(1, 0.5, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	UI.text(g, "M: modo   ·   1-5 ou A/D: herói   ·   W/S: habilidade   ·   ENTER: pronto   ·   ESC: voltar", Vector2(40, 594), 11, Color(0.55, 0.7, 0.72))


# céu e ilha do Santuário ao fundo, puxados para o azul, e a parte de baixo escura
static func draw_stage_bg(g, col: Color, t: float) -> void:
	g.draw_bg(0.35)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.02, 0.2, 0.24, 0.32))
	# névoa da selva/ruínas: escurece as bordas e deixa o centro do herói aceso
	for k in range(7):
		g.draw_circle(Vector2(660, 230), 300.0 - k * 38.0, Color(col.r * 0.5 + 0.15, col.g * 0.5 + 0.4, col.b * 0.5 + 0.42, 0.018 + k * 0.006))
	g.draw_polygon(PackedVector2Array([Vector2(0, 64), Vector2(470, 64), Vector2(380, 390), Vector2(0, 390)]),
		PackedColorArray([Color(0.01, 0.05, 0.06, 0.82), Color(0.01, 0.05, 0.06, 0.0), Color(0.01, 0.05, 0.06, 0.0), Color(0.01, 0.05, 0.06, 0.82)]))
	UI.embers(g, t, 22, Rect2(380, 60, 580, 320))
	# parte de baixo
	var low := PackedVector2Array([Vector2(-10, 394), Vector2(970, 372), Vector2(970, 610), Vector2(-10, 610)])
	g.draw_polygon(low, PackedColorArray([DEEP, DEEP, Color(0.015, 0.045, 0.055), Color(0.015, 0.045, 0.055)]))
	for k in range(5):
		g.draw_circle(Vector2(250, 470), 260.0 - k * 45.0, Color(TEAL.r, TEAL.g, TEAL.b, 0.012))


static func draw_top(g, mp: Vector2) -> void:
	g.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(960, 0), Vector2(960, 86), Vector2(0, 86)]),
		PackedColorArray([Color(0.01, 0.04, 0.05, 0.95), Color(0.01, 0.04, 0.05, 0.95), Color(0.01, 0.04, 0.05, 0.0), Color(0.01, 0.04, 0.05, 0.0)]))
	logo(g)
	for i in range(4):
		var r := mode_rect(i)
		var on: bool = g.modo3d if i == 3 else (g.mode == MODES[i] and not g.modo3d)
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		var shape := PackedVector2Array([r.position + Vector2(8, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(8, 0), Vector2(r.position.x, r.end.y)])
		g.draw_colored_polygon(shape, TEAL.darkened(0.35) if on else (Color(0.06, 0.16, 0.19) if hov else Color(0.03, 0.09, 0.11, 0.9)))
		g.draw_polyline(shape + PackedVector2Array([shape[0]]), CREAM if on else Color(TEAL, 0.45), 2.0)
		UI.title(g, MODE_LABELS[i], Vector2(r.position.x, r.position.y + 25), 12 if i == 3 else 17, CREAM if on else Color(0.8, 0.9, 0.9), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var sub: String = {"1x1": "DUELO", "3x3": "TIMES", "ffa": ("MODO CAOS · %d DUPLAS · CARTAS" % (g.ffa_n / 2)) if g.ffa_duplas else ("MODO CAOS · %d JOGADORES · CARTAS" % g.ffa_n)}.get(g.mode, "")
	if g.modo3d:
		sub = "ASCENSÃO 3D · PEDRALUZ · CARTAS"
	UI.text(g, sub, Vector2(380, 68), 12, Color(0.7, 0.85, 0.86), HORIZONTAL_ALIGNMENT_CENTER, 252.0)
	UI.text(g, "BOTS", Vector2(640, 17), 11, Color(0.7, 0.85, 0.86))
	for i in range(3):
		var r := diff_rect(i)
		var on: bool = g.diff == i
		g.draw_rect(r, Color(0.25, 0.2, 0.08) if on else Color(0.03, 0.09, 0.11, 0.9))
		g.draw_rect(r, GOLD if on else Color(TEAL, 0.4), false, 1.5)
		UI.text(g, g.DIFF_NAMES[i], Vector2(r.position.x, r.position.y + 18), 14, GOLD if on else CREAM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var who: String = g.acc_name + ("  <%s>" % g.acc_title if g.acc_title != "" else "")
	UI.text(g, who, Vector2(680, 72), 13, CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 184.0, true)
	var lr := logout_rect()
	g.draw_rect(lr, Color(0.06, 0.16, 0.19) if lr.has_point(mp) else Color(0.03, 0.09, 0.11, 0.9))
	g.draw_rect(lr, Color(TEAL, 0.4), false, 1.0)
	UI.text(g, "< VOLTAR", Vector2(lr.position.x, lr.position.y + 16), 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, lr.size.x)


# o herói grande, à direita do palco; a cada 4 s faz a pose de ataque
static func draw_hero_art(g, cls: String, col: Color, t: float) -> void:
	var pop := SPL.back_out(g.sel_anim / 0.35)
	var frame := "idle"
	var idl = g.FR[cls]["idle"]
	frame = idl[int(t * 4.0) % idl.size()] if idl is Array else idl
	var cyc := fmod(g.sel_anim, 4.0)
	var posing: bool = g.sel_anim > 0.5 and cyc > 3.0
	if posing:
		frame = SPL.POSE[cls]
	var h: float = (SPL.POSE_H[cls] * 1.2 if posing else 330.0) * pop
	var cx := 664.0
	var foot := 372.0 + sin(t * 2.2) * 4.0
	# arte pintada opcional: se existir assets/<classe>/selecao.png, ela entra no lugar do sprite
	var art := painted_art(g, cls)
	if art != null:
		var ah := 330.0 * pop
		var aw := ah * art.get_width() / float(art.get_height())
		g.draw_texture_rect(art, Rect2(cx - aw * 0.5, foot - ah, aw, ah), false)
		return
	g.draw_set_transform(Vector2(cx, 372), 0.0, Vector2(1.0, 0.2))
	g.draw_circle(Vector2.ZERO, 140.0, Color(0, 0, 0, 0.45))
	g.draw_arc(Vector2.ZERO, 156.0, 0.0, TAU, 64, Color(col, 0.45), 4.0)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if pop > 0.01:
		var glow := Color(col.r * 1.5, col.g * 1.5, col.b * 1.5, 0.5)
		for d in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 5)]:
			g.draw_spr(cls, frame, cx + d.x, foot + d.y, h, false, glow)
		g.draw_spr(cls, frame, cx, foot, h, false, Color.WHITE)
		var fl := maxf(0.0, 1.0 - g.sel_anim / 0.2)
		if fl > 0.0:
			g.draw_spr(cls, frame, cx, foot, h, false, Color(3, 3, 3, fl))
	for i in range(2):
		var r := arrow_rect(i)
		var c := r.get_center()
		var s := -1.0 if i == 0 else 1.0
		var ac := CREAM if r.has_point(mp_of(g)) else Color(0.6, 0.78, 0.8, 0.8)
		g.draw_polyline(PackedVector2Array([c + Vector2(-8 * s, -24), c + Vector2(10 * s, 0), c + Vector2(-8 * s, 24)]), Color(0, 0, 0, 0.6), 9.0)
		g.draw_polyline(PackedVector2Array([c + Vector2(-8 * s, -24), c + Vector2(10 * s, 0), c + Vector2(-8 * s, 24)]), ac, 5.0)


static var _art := {}

static func painted_art(g, cls: String) -> Texture2D:
	if not _art.has(cls):
		var path := "res://assets/%s/selecao.png" % cls
		_art[cls] = g.load_png(path) if FileAccess.file_exists(path) or ResourceLoader.exists(path) else null
	return _art[cls]


static func mp_of(g) -> Vector2:
	return g.get_global_mouse_position()


# nome enorme, classe e papel, frase da história numa caixa de citação e as barras de atributo
static func draw_identity(g, cls: String, col: Color, data: Dictionary, slide: float) -> void:
	var lx := 40.0 - (1.0 - slide) * 40.0
	var hero: String = str(data.get("heroi", cls)).to_upper()
	UI.title(g, hero, Vector2(lx, 138), 56, Color(CREAM, slide), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var sub := UI.IDIOMA.t("%s  ·  %s" % [data.get("nome", ""), data.get("papel", "")])
	UI.text(g, sub, Vector2(lx + 2, 163), 18, Color(col.lightened(0.35), slide), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var sw := UI.body_font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var dif := int(data.get("dificuldade", 1))
	for k in range(3):
		star(g, Vector2(lx + sw + 22 + k * 16, 157), GOLD if k < dif else Color(0.2, 0.3, 0.33))
	# título do herói (ex.: "a Lâmina de Brasa"), em dourado depois das estrelas
	var titulo := str(data.get("titulo", ""))
	if titulo != "":
		UI.text(g, titulo, Vector2(lx + sw + 22 + 3 * 16 + 12, 163), 16, Color(GOLD, slide), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	# citação: a primeira frase da história do herói (data/dicas.json -> lore)
	var lore: Array = lore_lines(g, cls)
	var quote: String = UI.IDIOMA.t(str(lore[0]) if lore.size() > 0 else str(data.get("frase", "")))
	var box := Rect2(lx, 178, 350, 76)
	g.draw_rect(box, Color(0.02, 0.08, 0.1, 0.78))
	g.draw_rect(box, Color(TEAL, 0.55), false, 1.0)
	UI.title(g, "“", Vector2(box.position.x - 6, box.position.y + 22), 40, TEAL, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	UI.title(g, "”", Vector2(box.end.x - 12, box.end.y + 22), 40, TEAL, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	var f := UI.body_font()
	g.draw_multiline_string(f, Vector2(box.position.x + 16, box.position.y + 24), quote, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 30.0, 15, 3, Color(CREAM, slide))
	UI.text(g, "— Crônicas do Santuário", Vector2(box.position.x, box.end.y - 8), 12, Color(0.6, 0.8, 0.82, slide), HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 14.0)
	# atributos com porcentagem
	var sv := stat_values(g, cls)
	for i in range(sv.size()):
		var y := 266.0 + i * 19.0
		UI.title(g, STAT_PT[i], Vector2(lx, y + 10), 13, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
		var bar := Rect2(lx + 96, y, 220, 11)
		g.draw_rect(bar, Color(0.02, 0.06, 0.07, 0.9))
		g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(sv[i][1]) * slide, bar.size.y)), CREAM)
		g.draw_rect(bar, Color(TEAL, 0.5), false, 1.0)
		UI.text(g, "%d%%" % int(round(float(sv[i][1]) * 100.0)), Vector2(bar.end.x + 8, y + 10), 13, CREAM)


static func star(g, c: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for j in range(10):
		var rr := 6.5 if j % 2 == 0 else 2.8
		var an := -PI * 0.5 + TAU * j / 10.0
		pts.append(c + Vector2(cos(an), sin(an)) * rr)
	g.draw_colored_polygon(pts, color)


# faixa inclinada atravessando a tela com o retrato e as 5 habilidades em cima
static func draw_band(g, cls: String, col: Color, mp: Vector2, t: float) -> void:
	g.draw_colored_polygon(PackedVector2Array([Vector2(-10, 386), Vector2(970, 364), Vector2(970, 374), Vector2(-10, 396)]), GOLD)
	g.draw_colored_polygon(PackedVector2Array([Vector2(-10, 396), Vector2(970, 374), Vector2(970, 378), Vector2(-10, 400)]), GOLD.darkened(0.45))
	# retrato do herói (1º quadrado)
	var pr := Rect2(40, 350, 52, 52)
	UI.portrait(g, cls, pr)
	g.draw_rect(pr, CREAM, false, 2.0)
	var show := shown_skill(g, mp)
	for i in range(5):
		var r := skill_rect(i)
		var on := i == show
		var c := r.get_center()
		var top := Color(col.r * 0.55, col.g * 0.55, col.b * 0.55) if on else Color(col.r * 0.32, col.g * 0.32, col.b * 0.32)
		UI.panel_bg(g, r, top, Color(col.r * 0.14, col.g * 0.14, col.b * 0.14))
		# ícone próprio da skill (Chat) quando existir; senão arte da carta
		var arte: Texture2D = g.ui_tex("res://assets/ui/skills/%s_%s.png" % [cls, SK_KEYS[i]])
		if arte == null and SK_ICONES.has(cls):
			arte = CARTAS.arte_carta(str(SK_ICONES[cls][i]))
		if arte != null:
			g.draw_texture_rect(arte, r.grow(-3.0), false, Color.WHITE if on else Color(0.82, 0.82, 0.86))
		else:
			UI.icon(g, i, c, col.lightened(0.45) if on else col.lightened(0.1))
		g.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.8), false, 1.0)
		g.draw_rect(r, CREAM if on else col.darkened(0.1), false, 2.0 if on else 1.0)
		# tecla no canto
		var kw := 16.0 if i < 4 else 30.0
		var kb := Rect2(r.end.x - kw, r.end.y - 13, kw, 13)
		g.draw_rect(kb, Color(0, 0, 0, 0.75))
		UI.text(g, UI.KEYS[i], Vector2(kb.position.x, kb.end.y - 2), 11, CREAM, HORIZONTAL_ALIGNMENT_CENTER, kw)
		if on:
			# setinha embaixo do ícone escolhido, como no site de referência
			var bx := c.x
			g.draw_colored_polygon(PackedVector2Array([Vector2(bx - 8, r.end.y + 3), Vector2(bx + 8, r.end.y + 3), Vector2(bx, r.end.y + 11)]), CREAM)
	# poção: 6º slot da faixa — DOIS mini-slots, um por tipo (clica para escolher, F alterna)
	var pr6 := skill_rect(5)
	var pcol_cura := Color(0.95, 0.25, 0.30)
	var pcol_esc := Color(0.4, 0.7, 1.0)
	for tipo in ["cura", "escudo"]:
		var mr := pocao_rect(tipo)
		var pcol := pcol_cura if tipo == "cura" else pcol_esc
		var sel: bool = g.my_pocao == tipo
		var hov := mr.has_point(mp)
		UI.hov(g, mr, hov)
		var ba := 0.55 if sel else (0.38 if hov else 0.22)
		g.draw_rect(mr, Color(pcol.r, pcol.g, pcol.b, ba))
		var cc := mr.get_center()
		var ptex = g.ui_tex("res://assets/ui/icones/pocao_%s.png" % tipo)
		var fa := 1.0 if sel else (0.75 if hov else 0.45)
		if ptex != null:
			g.draw_texture_rect(ptex, Rect2(cc - Vector2(11, 11), Vector2(22, 22)), false, Color(1, 1, 1, fa))
		else:
			UI.icon(g, 5, cc, Color(pcol.r, pcol.g, pcol.b, fa))
		g.draw_rect(mr.grow(1.0), Color(0, 0, 0, 0.8), false, 1.0)
		g.draw_rect(mr, GOLD if sel else pcol, false, 2.0 if sel else 1.0)
	var kw6 := 16.0
	var kb6 := Rect2(pr6.end.x - kw6, pr6.end.y - 13, kw6, 13)
	g.draw_rect(kb6, Color(0, 0, 0, 0.75))
	UI.text(g, UI.KEYS[5], Vector2(kb6.position.x, kb6.end.y - 2), 11, CREAM, HORIZONTAL_ALIGNMENT_CENTER, kw6)
	UI.text(g, "POÇÃO — CLIQUE PARA ESCOLHER · F TROCA", Vector2(pr6.get_center().x - 110, pr6.end.y + 14), 10, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 220.0)


static func shown_skill(g, mp: Vector2) -> int:
	for i in range(5):
		if skill_rect(i).has_point(mp):
			return i
	return g.sel_skill


# embaixo à esquerda: como jogar (frase) e a habilidade escolhida com os números do balance.json
static func draw_skill_info(g, cls: String, col: Color, data: Dictionary, mp: Vector2) -> void:
	var x := 40.0
	var w := 480.0
	var f := UI.body_font()
	UI.title(g, "COMO JOGAR", Vector2(x, 438), 22, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	g.draw_multiline_string(f, Vector2(x, 458), UI.IDIOMA.t(str(data.get("frase", ""))), HORIZONTAL_ALIGNMENT_LEFT, w, 15, 2, Color(0.82, 0.9, 0.9))
	var show := shown_skill(g, mp)
	var sk: Dictionary = data.get("skills", {}).get(SK_KEYS[show], {})
	var kb := Rect2(x, 474, 40, 18)
	g.draw_rect(kb, col.darkened(0.35))
	g.draw_rect(kb, col.lightened(0.2), false, 1.0)
	UI.text(g, UI.KEYS[show], Vector2(kb.position.x, kb.end.y - 3), 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, kb.size.x)
	UI.title(g, str(sk.get("nome", "?")), Vector2(x + 48, 490), 18, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	var nw := UI.title_font().get_string_size(UI.IDIOMA.t(str(sk.get("nome", "?"))), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	UI.text(g, SK_LABEL[show].to_upper(), Vector2(x + 56 + nw, 489), 13, TEAL)
	var desc := UI.IDIOMA.t(str(sk.get("desc", "")))
	g.draw_multiline_string(f, Vector2(x, 510), desc, HORIZONTAL_ALIGNMENT_LEFT, w, 14, 2, Color(0.92, 0.94, 0.95))
	var dh := minf(f.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, w, 14).y, 34.0)
	UI.draw_skill_rows(g, UI.skill_rows(g, cls, show).slice(0, 3), Vector2(x, 510 + dh + 10.0), w, col)


# embaixo à direita: aba HERÓIS e os retratos inclinados (clique ou 1-5)
static func draw_roster(g, cls: String, mp: Vector2) -> void:
	var tab := PackedVector2Array([Vector2(556, 404), Vector2(668, 402), Vector2(656, 428), Vector2(556, 430)])
	g.draw_colored_polygon(tab, Color(0.02, 0.07, 0.08))
	g.draw_colored_polygon(PackedVector2Array([Vector2(556, 400), Vector2(670, 398), Vector2(670, 402), Vector2(556, 404)]), GOLD)
	UI.title(g, "HERÓIS", Vector2(566, 425), 20, CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	for i in range(g.ORDER.size()):
		var c3: String = g.ORDER[i]
		var r := card_rect(g, i)
		var sel: bool = c3 == cls
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		var up := -6.0 if sel else (-3.0 if hov else 0.0)
		var sl := 10.0
		var pts := PackedVector2Array([r.position + Vector2(sl, up), Vector2(r.end.x, r.position.y + up), Vector2(r.end.x - sl, r.end.y + up), Vector2(r.position.x, r.end.y + up)])
		var cc: Color = UI.CLS_COL[c3]
		g.draw_polygon(pts, PackedColorArray([cc.darkened(0.45), cc.darkened(0.45), Color(0.03, 0.08, 0.1), Color(0.03, 0.08, 0.1)]))
		var tex: Texture2D = g.get_tex(c3, "idle")
		if tex != null:
			# recorte do rosto (mesmo recorte dos retratos do jogo), esticado no formato do card
			var src := UI.face_rect(g, c3, tex)
			var ts := tex.get_size()
			var asp := r.size.x / r.size.y
			var sh := src.size.y
			var sw2 := sh * asp
			var sx := src.get_center().x - sw2 * 0.5
			var u0 := sx / ts.x
			var u1 := (sx + sw2) / ts.x
			var v0 := src.position.y / ts.y
			var v1 := (src.position.y + sh) / ts.y
			var du := (u1 - u0) * sl / r.size.x
			var uvs := PackedVector2Array([Vector2(u0 + du, v0), Vector2(u1, v0), Vector2(u1 - du, v1), Vector2(u0, v1)])
			var mod := Color.WHITE if sel or hov else Color(0.6, 0.66, 0.7)
			g.draw_polygon(pts, PackedColorArray([mod, mod, mod, mod]), uvs, tex)
		g.draw_polyline(pts + PackedVector2Array([pts[0]]), CREAM if sel else (TEAL if hov else Color(TEAL, 0.35)), 3.0 if sel else 1.5)
		var nb := Rect2(r.position.x - 3, r.end.y + up - 13, 15, 15)
		g.draw_rect(nb, CREAM if sel else Color(0.02, 0.07, 0.08))
		UI.text(g, str(i + 1), Vector2(nb.position.x, nb.end.y - 2), 13, INK if sel else CREAM, HORIZONTAL_ALIGNMENT_CENTER, nb.size.x)
		var nm: String = str(g.BAL.get(c3, {}).get("heroi", c3)).to_upper()
		UI.text(g, nm, Vector2(r.position.x, r.end.y + 14), 12, CREAM if sel else Color(0.65, 0.78, 0.8), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


# 3x3: você + 2 bots; durante o "PRONTO" a roleta sorteia os aliados
static func draw_team(g, cls: String) -> void:
	if g.mode != "3x3":
		return
	UI.title(g, "SEU TIME", Vector2(566, 546), 13, Color(0.6, 0.85, 1.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	for i in range(3):
		var r := Rect2(640 + i * 40, 534, 34, 34)
		var c2: String = cls
		var known := i == 0
		if i > 0 and g.sel_phase == "lock":
			var reveal: bool = g.sel_t > 0.45 + i * 0.3
			c2 = g.ally_cls[i - 1] if reveal else g.ORDER[int(g.sel_t * 14.0 + i) % g.ORDER.size()]
			known = true
		if known:
			UI.portrait(g, c2, r)
		else:
			g.draw_rect(r, Color(0.02, 0.07, 0.08))
			g.draw_rect(r, Color(TEAL, 0.4), false, 1.5)
			UI.title(g, "?", Vector2(r.position.x, r.position.y + 25), 20, Color(0.5, 0.65, 0.7), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, false)


static func draw_ready(g, mp: Vector2, t: float) -> void:
	var rr := ready_rect()
	var locking: bool = g.sel_phase == "lock"
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	var bp := PackedVector2Array([rr.position + Vector2(12, 0), Vector2(rr.end.x, rr.position.y), rr.end - Vector2(12, 0), Vector2(rr.position.x, rr.end.y)])
	g.draw_colored_polygon(bp, GOLD.lightened(0.15 * pulse) if not locking else Color(0.3, 0.8, 0.45))
	g.draw_polyline(bp + PackedVector2Array([bp[0]]), CREAM if rr.has_point(mp) else INK, 3.0)
	var lbl := "PRONTO!" if not locking else ("BUSCANDO" + ".".repeat(1 + int(g.sel_t * 6.0) % 3))
	UI.title(g, lbl, Vector2(rr.position.x, rr.position.y + 35), 26, INK, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, false)


# frases da história (data/dicas.json -> lore); a aba HERÓIS do hub usa as mesmas
static func lore_lines(g, cls: String) -> Array:
	if g.dicas_data.is_empty():
		var f := FileAccess.open("res://data/dicas.json", FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				g.dicas_data = d
	return g.dicas_data.get("lore", {}).get(cls, [])
