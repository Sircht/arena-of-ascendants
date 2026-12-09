extends RefCounted
# Tela de seleção de herói (inspirada no layout de seleção de jogos como BAPBAP):
# nome grande à esquerda, arte grande no centro, ícones de skill com descrição à direita,
# faixa de retratos inclinados embaixo, modo 1x1 / 3x3 no topo e botão PRONTO.
# Todos os números mostrados vêm de data/balance.json (mudou lá, muda aqui).

const UI := preload("res://interface/ui.gd")
const SPL := preload("res://interface/splash.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.03, 0.035, 0.06)
const SK_KEYS := ["b", "q", "e", "r", "s"]
const SK_LABEL := ["Básico", "Habilidade", "Habilidade", "Ultimate", "Mobilidade"]
const LOCK_TIME := 1.3


# ---------------------------------------------------------------- áreas clicáveis
static func mode_rect(i: int) -> Rect2:
	return Rect2(380.0 + i * 76.0, 18.0, 70.0, 34.0)

const MODES := ["1x1", "3x3", "ffa"]
const MODE_LABELS := ["1 x 1", "3 x 3", "TODOS"]

static func diff_rect(i: int) -> Rect2:
	return Rect2(640.0 + i * 74.0, 22.0, 70.0, 26.0)

static func logout_rect() -> Rect2:
	return Rect2(870.0, 56.0, 76.0, 22.0)

static func card_rect(g, i: int) -> Rect2:
	var n: int = g.ORDER.size()
	var w := 62.0
	var gap := 8.0
	var x0 := 480.0 - (n * w + (n - 1) * gap) * 0.5
	return Rect2(x0 + i * (w + gap), 478.0, w, 96.0)

static func skill_rect(i: int) -> Rect2:
	return Rect2(668.0 + i * 54.0, 214.0, 46.0, 46.0)

static func ready_rect() -> Rect2:
	return Rect2(770.0, 520.0, 172.0, 52.0)

static func arrow_rect(i: int) -> Rect2:
	return Rect2(8.0 if i == 0 else 916.0, 270.0, 36.0, 70.0)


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
	for i in range(3):
		if mode_rect(i).has_point(mp) and g.sel_phase == "pick":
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
			g.mode = MODES[(MODES.find(g.mode) + 1) % MODES.size()]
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


static func draw(g) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var cls: String = g.my_cls
	var col: Color = UI.CLS_COL[cls]
	var data: Dictionary = g.BAL.get(cls, {})
	var mp: Vector2 = g.get_global_mouse_position()
	bg(g, col)
	logo(g)
	# ---- topo: modos, dificuldade, conta
	for side in range(2):
		for k in range(5 if side == 0 else 3):
			var x0 := (366.0 - k * 14.0) if side == 0 else (616.0 + k * 14.0)
			g.draw_colored_polygon(PackedVector2Array([Vector2(x0, 31), Vector2(x0 + 9, 31), Vector2(x0 + 6, 38), Vector2(x0 - 3, 38)]), Color(0.35, 0.4, 0.75, 0.8))
	for i in range(3):
		var r := mode_rect(i)
		var on: bool = g.mode == MODES[i]
		var hov := r.has_point(mp)
		var shape := PackedVector2Array([r.position + Vector2(8, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(8, 0), Vector2(r.position.x, r.end.y)])
		g.draw_colored_polygon(shape, Color(0.25, 0.32, 0.75) if on else (Color(0.13, 0.15, 0.25) if hov else Color(0.08, 0.09, 0.15)))
		g.draw_polyline(shape + PackedVector2Array([shape[0]]), Color.WHITE if on else Color(0.35, 0.4, 0.6), 2.0)
		UI.text(g, MODE_LABELS[i], Vector2(r.position.x, r.position.y + 24), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	var sub: String = {"1x1": "DUELO", "3x3": "TIMES", "ffa": "TODOS CONTRA TODOS · %d JOGADORES · CARTAS" % g.ffa_n}.get(g.mode, "")
	UI.text(g, sub, Vector2(380, 66), 10, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 222.0)
	for i in range(3):
		var r := diff_rect(i)
		var on: bool = g.diff == i
		g.draw_rect(r, Color(0.25, 0.2, 0.08) if on else Color(0.08, 0.09, 0.15))
		g.draw_rect(r, GOLD if on else Color(0.3, 0.33, 0.5), false, 1.5)
		UI.text(g, g.DIFF_NAMES[i], Vector2(r.position.x, r.position.y + 18), 12, GOLD if on else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	UI.text(g, "BOTS", Vector2(640, 16), 9, Color(0.75, 0.78, 0.9))
	var who: String = g.acc_name + ("  <%s>" % g.acc_title if g.acc_title != "" else "")
	UI.text(g, who, Vector2(680, 72), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 184.0, true)
	var lr := logout_rect()
	g.draw_rect(lr, Color(0.12, 0.13, 0.2) if lr.has_point(mp) else Color(0.08, 0.09, 0.15))
	UI.text(g, "< VOLTAR", Vector2(lr.position.x, lr.position.y + 16), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, lr.size.x)
	# ---- centro: arte grande do herói (entra com "pop" e alterna pose de ataque)
	var pop := SPL.back_out(g.sel_anim / 0.35)
	var frame := "idle"
	var idl = g.FR[cls]["idle"]
	if idl is Array:
		frame = idl[int(t * 4.0) % idl.size()]
	else:
		frame = idl
	var cyc := fmod(g.sel_anim, 4.0)
	if g.sel_anim > 0.5 and cyc > 3.2:
		frame = SPL.POSE[cls]
	var h: float = 390.0 * pop if frame != SPL.POSE[cls] else SPL.POSE_H[cls] * 1.45 * pop
	var bob := sin(t * 2.2) * 5.0
	var foot := 470.0 + bob
	g.draw_set_transform(Vector2(480, 470), 0.0, Vector2(1.0, 0.22))
	g.draw_circle(Vector2.ZERO, 150.0, Color(0, 0, 0, 0.45))
	g.draw_arc(Vector2.ZERO, 165.0, 0.0, TAU, 64, Color(col.r, col.g, col.b, 0.5), 4.0)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if pop > 0.01:
		var glow := Color(col.r * 1.5, col.g * 1.5, col.b * 1.5, 0.5)
		for d in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 5)]:
			g.draw_spr(cls, frame, 480.0 + d.x, foot + d.y, h, false, glow)
		g.draw_spr(cls, frame, 480.0, foot, h, false, Color.WHITE)
		var fl := maxf(0.0, 1.0 - g.sel_anim / 0.2)
		if fl > 0.0:
			g.draw_spr(cls, frame, 480.0, foot, h, false, Color(3, 3, 3, fl))
	# ---- esquerda: nome, papel, atributos e frase
	var hero: String = str(data.get("heroi", cls)).to_upper()
	var slide := SPL.ease_out(g.sel_anim / 0.3)
	var lx := 60.0 - (1.0 - slide) * 40.0
	UI.text(g, hero, Vector2(lx, 170), 50, Color(1, 1, 1, slide), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	UI.text(g, "%s  ·  %s" % [data.get("nome", ""), data.get("papel", "")], Vector2(lx + 2, 192), 15, Color(col.r, col.g, col.b, slide).lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var dif := int(data.get("dificuldade", 1))
	UI.text(g, "Dificuldade", Vector2(lx + 2, 214), 10, Color(0.75, 0.78, 0.9))
	for k in range(3):
		var c := Vector2(lx + 80 + k * 16, 210)
		var star := PackedVector2Array()
		for j in range(10):
			var rr := 6.5 if j % 2 == 0 else 2.8
			var an := -PI * 0.5 + TAU * j / 10.0
			star.append(c + Vector2(cos(an), sin(an)) * rr)
		g.draw_colored_polygon(star, GOLD if k < dif else Color(0.25, 0.27, 0.35))
	var sv := stat_values(g, cls)
	for i in range(sv.size()):
		var y := 236.0 + i * 26.0
		UI.text(g, sv[i][0], Vector2(lx + 2, y + 9), 10, Color(0.8, 0.82, 0.92))
		var bar := Rect2(lx + 82, y, 150, 10)
		var bar_poly := PackedVector2Array([bar.position + Vector2(4, 0), Vector2(bar.end.x + 4, bar.position.y), Vector2(bar.end.x, bar.end.y), Vector2(bar.position.x, bar.end.y)])
		g.draw_colored_polygon(bar_poly, Color(0.12, 0.13, 0.2))
		var w: float = bar.size.x * sv[i][1] * slide
		g.draw_colored_polygon(PackedVector2Array([bar.position + Vector2(4, 0), Vector2(bar.position.x + w + 4, bar.position.y), Vector2(bar.position.x + w, bar.end.y), Vector2(bar.position.x, bar.end.y)]), col.lightened(0.15))
	g.draw_line(Vector2(lx + 2, 362), Vector2(lx + 150, 362), Color(0.35, 0.42, 0.8), 3.0)
	UI.text(g, "RESUMO", Vector2(lx + 2, 354), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	g.draw_multiline_string(ThemeDB.fallback_font, Vector2(lx + 2, 382), str(data.get("frase", "")), HORIZONTAL_ALIGNMENT_LEFT, 230.0, 12, -1, Color(0.85, 0.87, 0.95))
	# time (3x3): você + 2 bots; durante o "PRONTO" a roleta sorteia os aliados
	if g.mode == "3x3":
		UI.text(g, "SEU TIME", Vector2(lx + 2, 428), 11, Color(0.6, 0.8, 1.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		for i in range(3):
			var r := Rect2(lx + 2 + i * 48, 436, 40, 40)
			var c2: String = cls
			var known := i == 0
			if i > 0 and g.sel_phase == "lock":
				var reveal: bool = g.sel_t > 0.45 + i * 0.3
				c2 = g.ally_cls[i - 1] if reveal else g.ORDER[int(g.sel_t * 14.0 + i) % g.ORDER.size()]
				known = true
			if known:
				var tex: Texture2D = g.get_tex(c2, "idle")
				g.draw_rect(r, Color(0.1, 0.11, 0.16))
				if tex != null:
					g.draw_texture_rect_region(tex, r, Rect2(0, 0, tex.get_size().x, tex.get_size().x))
				g.draw_rect(r, UI.CLS_COL[c2], false, 2.0)
			else:
				g.draw_rect(r, Color(0.08, 0.09, 0.14))
				g.draw_rect(r, Color(0.3, 0.33, 0.5), false, 1.5)
				UI.text(g, "?", Vector2(r.position.x, r.position.y + 28), 20, Color(0.5, 0.55, 0.7), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	# ---- direita: ícones das skills e descrição da selecionada (ou do ícone sob o mouse)
	var show: int = g.sel_skill
	for i in range(5):
		if skill_rect(i).has_point(mp):
			show = i
	for i in range(5):
		var r := skill_rect(i)
		var c := r.get_center()
		var on := i == show
		g.draw_circle(c, 24.0 if on else 21.0, Color(0, 0, 0, 0.8))
		g.draw_circle(c, 21.0 if on else 19.0, Color(0.18, 0.2, 0.42) if on else Color(0.12, 0.13, 0.25))
		UI.icon(g, i, c, col.lightened(0.2) if on else col)
		g.draw_arc(c, 24.0 if on else 21.0, 0.0, TAU, 40, Color.WHITE if on else Color(0.35, 0.4, 0.65), 2.5 if on else 1.5)
	var sk: Dictionary = data.get("skills", {}).get(SK_KEYS[show], {})
	var title := "%s  |  %s" % [sk.get("nome", "?"), SK_LABEL[show]]
	UI.text(g, title, Vector2(682, 296), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 230.0, true)
	var kb := Rect2(640, 282, 36, 18)
	g.draw_rect(kb, Color(0.25, 0.32, 0.75))
	UI.text(g, UI.KEYS[show], Vector2(kb.position.x, kb.position.y + 13), 10 if show == 4 else 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, kb.size.x)
	g.draw_multiline_string(ThemeDB.fallback_font, Vector2(640, 320), str(sk.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, 300.0, 12, -1, Color(0.9, 0.91, 0.97))
	var dh := ThemeDB.fallback_font.get_multiline_string_size(str(sk.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, 300.0, 12).y
	UI.draw_skill_rows(g, UI.skill_rows(g, cls, show), Vector2(640, 320 + dh + 14.0), 300.0, col)
	# ---- setas laterais
	for i in range(2):
		var r := arrow_rect(i)
		var c := r.get_center()
		var s := -1.0 if i == 0 else 1.0
		var ac := Color.WHITE if r.has_point(mp) else Color(0.7, 0.72, 0.8)
		g.draw_polyline(PackedVector2Array([c + Vector2(-8 * s, -24), c + Vector2(10 * s, 0), c + Vector2(-8 * s, 24)]), ac, 6.0)
	# ---- faixa de retratos inclinados
	for i in range(g.ORDER.size()):
		var c3: String = g.ORDER[i]
		var r := card_rect(g, i)
		var sel: bool = c3 == cls
		var hov := r.has_point(mp)
		var up := -10.0 if sel else (-4.0 if hov else 0.0)
		var sl := 9.0
		var pts := PackedVector2Array([r.position + Vector2(sl, up), Vector2(r.end.x, r.position.y + up), Vector2(r.end.x - sl, r.end.y + up), Vector2(r.position.x, r.end.y + up)])
		g.draw_colored_polygon(pts, UI.CLS_COL[c3].darkened(0.55))
		var tex: Texture2D = g.get_tex(c3, "idle")
		if tex != null:
			# recorte do rosto/tronco no formato do card
			var aspect := r.size.x / r.size.y
			var tw := tex.get_size().x
			var th := tex.get_size().y
			var uw := 0.78
			var uh := minf(1.0, uw * tw / aspect / th)
			var u0 := 0.5 - uw * 0.5
			var uvs := PackedVector2Array([Vector2(u0 + uw * sl / r.size.x, 0), Vector2(u0 + uw, 0), Vector2(u0 + uw - uw * sl / r.size.x, uh), Vector2(u0, uh)])
			var mod := Color.WHITE if sel or hov else Color(0.62, 0.62, 0.7)
			g.draw_polygon(pts, PackedColorArray([mod, mod, mod, mod]), uvs, tex)
		g.draw_polyline(pts + PackedVector2Array([pts[0]]), GOLD if sel else (Color.WHITE if hov else Color(0.08, 0.08, 0.12)), 4.0 if sel else 2.0)
		var nb := Rect2(r.position.x - 4, r.end.y + up - 12, 16, 16)
		g.draw_rect(nb, Color.WHITE)
		UI.text(g, str(i + 1), Vector2(nb.position.x, nb.position.y + 13), 12, INK, HORIZONTAL_ALIGNMENT_CENTER, 16.0)
		if sel:
			g.draw_rect(Rect2(r.position.x + 6, r.end.y + up + 4, r.size.x - 12, 3), GOLD)
	# ---- botão PRONTO
	var rr := ready_rect()
	var locking: bool = g.sel_phase == "lock"
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	var bp := PackedVector2Array([rr.position + Vector2(12, 0), Vector2(rr.end.x, rr.position.y), rr.end - Vector2(12, 0), Vector2(rr.position.x, rr.end.y)])
	g.draw_colored_polygon(bp, GOLD.lightened(0.15 * pulse) if not locking else Color(0.3, 0.8, 0.45))
	g.draw_polyline(bp + PackedVector2Array([bp[0]]), Color.WHITE if rr.has_point(mp) else INK, 3.0)
	var lbl := "PRONTO!" if not locking else ("BUSCANDO" + ".".repeat(1 + int(g.sel_t * 6.0) % 3))
	UI.text(g, lbl, Vector2(rr.position.x, rr.position.y + 34), 22, INK, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
	if g.bal_err != "":
		UI.text(g, g.bal_err, Vector2(0, 116), 11, Color(1, 0.5, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
	g.draw_rect(Rect2(14, 574, 18, 16), Color.WHITE)
	UI.text(g, "M", Vector2(14, 587), 11, INK, HORIZONTAL_ALIGNMENT_CENTER, 18.0)
	UI.text(g, "troca modo   |   1-4 ou setas: herói   |   ENTER: pronto   |   F5: recarrega balanceamento", Vector2(38, 587), 10, Color(0.75, 0.77, 0.87))
