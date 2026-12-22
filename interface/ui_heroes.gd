extends RefCounted
# Aba HERÓIS do hub: galeria para conhecer cada personagem.
# Esquerda: lista dos heróis. Centro: o herói animado (parado, correndo, cada skill, dano e queda),
# com botões para escolher a animação. Direita: lore, atributos (do balance.json) e as skills
# com os números de verdade. Embaixo do palco: as suas estatísticas com aquele herói.

const UI := preload("res://interface/ui.gd")
const UIS := preload("res://interface/ui_select.gd")
const SPL := preload("res://interface/splash.gd")
const PRG := preload("res://nucleo/progress.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.03, 0.035, 0.06)

# animações de cada herói: [quadros, duração em segundos]. As das skills são as mesmas sequências do jogo.
const ANIMS := {
	"war": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5", "atk6"], 0.9], "q": [["q1", "q2", "q3", "q4", "q5", "q6"], 0.75],
		"e": [["guard1", "guard2", "guard3", "guard4", "guard5"], 0.8], "r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.95], "s": [["dash1", "dash2", "dash3", "dash4", "dash5"], 0.45]},
	"arc": {"b": [["shot1", "shot2", "shot3", "shot4", "shot5", "shot2", "pierce2", "pierce3", "pierce3", "shot4", "shot5"], 1.5],
		"q": [["pierce1", "pierce2", "pierce3", "pierce4", "pierce5", "pierce6"], 0.75],
		"e": [["trap1", "trap2", "trap3", "trap4", "trap5"], 0.75], "r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 1.0],
		"s": [["roll1", "roll2", "roll3", "land", "land2"], 0.65]},
	"mag": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5", "atk6"], 0.5], "q": [["q1", "q2", "q3", "q4", "q5"], 0.6], "e": [["wall1", "wall2", "wall3", "wall4"], 0.5],
		"r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.9], "s": [["blink1", "blink2", "blink3", "blink4"], 0.4]},
	"dk": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5", "atk6"], 0.5], "q": [["q1", "q2", "q3", "q4", "q5", "q6"], 0.6], "e": [["step1", "step2", "step3", "step4", "step5"], 0.6],
		"r": [["ult1", "ult2", "ult3", "ult4", "ult5", "ult6"], 0.9], "s": [["mist1", "mist2", "mist3", "mist4", "mist5"], 0.5]},
	"brom": {"b": [["atk1", "atk2", "atk3", "atk4", "atk5"], 0.8], "q": [["q1", "q2", "q3", "q4", "q5"], 0.7],
		"e": [["roar1", "roar2", "roar3", "roar4"], 0.7], "r": [["ult1", "ult2", "ult3", "ult4", "ult5"], 0.9], "s": [["dash1", "dash2", "dash3", "dash4"], 0.45]},
	"ves": {"b": [["atk_s0", "atk_s1", "atk_s2", "atk_s3", "atk_s1", "atk_s2", "atk_s1"], 0.8], "q": [["atk_s1", "atk_s2", "atk_s2", "atk_s3"], 0.4],
		"e": [["atk_s0", "atk_s0"], 0.3], "r": [["atk_f0", "atk_f2", "atk_s1", "atk_s2", "atk_b1", "atk_b2"], 0.9], "s": [["run_s1", "run_s1"], 0.3]},
	# Aion provisório: arte da seleção em todas as animações até o modelo 3D entrar
	"aion": {"b": [["selecao"], 0.5], "q": [["selecao"], 0.5], "e": [["selecao"], 0.5],
		"r": [["selecao"], 0.9], "s": [["selecao"], 0.4]},
	# Atlas: modelo 3D procedural na partida, galeria usa a arte da selecao
	"atlas": {"b": [["selecao"], 0.6], "q": [["selecao"], 0.8], "e": [["selecao"], 0.7],
		"r": [["selecao"], 1.4], "s": [["selecao"], 0.5]},
	# Daiken: modelo 3D na partida, galeria usa a arte da selecao
	"daiken": {"b": [["selecao"], 0.5], "q": [["selecao"], 0.7], "e": [["selecao"], 0.7],
		"r": [["selecao"], 1.1], "s": [["selecao"], 0.4]},
}
const HURT := {}   # sequência de dano própria (sem entrada, usa o "hurt" do herois.gd)
const FALL := {}   # sequência de queda própria (sem entrada, usa o "down" do herois.gd)
# abas internas da aba Personagens: Visao geral, Skills e Lore, sem poluir a tela
const SUBABAS := [["geral", "VISÃO GERAL"], ["skills", "SKILLS"], ["lore", "LORE"]]
static var aba_interna := "geral"
static var forma_aion := 0   # 0 Tecelao de longe, 1 Ponteiro de perto
static var _lore_canon := {}
static var _faccoes := {}
static var _emblema_tex := {}
# facção do herói vem de data/faccoes.json: nome, cidade, lema e emblema trocáveis sem código
static func faccoes_data() -> Dictionary:
	if _faccoes.is_empty() and FileAccess.file_exists("res://data/faccoes.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/faccoes.json"))
		if d is Dictionary:
			_faccoes = d
	return _faccoes
static func faccao_de(cls: String) -> Dictionary:
	var d := faccoes_data()
	var fid := str(d.get("herois", {}).get(cls, ""))
	if fid == "":
		return {}
	return d.get("faccoes", {}).get(fid, {})
static func desenha_emblema(g, cls: String, centro: Vector2, tamanho: float) -> bool:
	var fac := faccao_de(cls)
	var caminho := str(fac.get("emblema", ""))
	if caminho == "" or not ResourceLoader.exists(caminho):
		return false
	if not _emblema_tex.has(caminho):
		_emblema_tex[caminho] = load(caminho)
	var tex: Texture2D = _emblema_tex[caminho]
	if tex == null:
		return false
	var sz := tex.get_size()
	var esc := tamanho / maxf(sz.x, sz.y)
	var dim := sz * esc
	g.draw_texture_rect(tex, Rect2(centro - dim * 0.5, dim), false)
	return true
static func lore_canon(cls: String) -> Dictionary:
	if _lore_canon.is_empty() and FileAccess.file_exists("res://data/personagens_lore.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/personagens_lore.json"))
		if d is Dictionary:
			_lore_canon = d.get("herois", {})
	return _lore_canon.get(cls, {})
static func subaba_rect(i: int) -> Rect2:
	return Rect2(590.0 + i * 112.0, 104.0, 106.0, 28.0)
static func forma_rect(i: int) -> Rect2:
	return Rect2(590.0 + i * 168.0, 142.0, 162.0, 26.0)
const TOP_PILLS := [["auto", "AUTO"], ["idle", "PARADO"], ["run", "CORRER"], ["hurt", "DANO"], ["down", "QUEDA"]]
const AUTO_ORDER := ["idle", "run", "b", "q", "e", "r", "s"]


# ---------------------------------------------------------------- áreas clicáveis
# lista da esquerda: cabem LIST_VIS heróis; com mais, ela rola (rodinha do mouse em cima da lista,
# setas/D-pad trocam de herói e a lista acompanha). Para mudar a altura de cada cartão, mude LIST_ROW.
const LIST_TOP := 92.0
const LIST_H := 486.0   # mesma altura do palco e do painel da direita
const LIST_ROW := 98.0
const LIST_VIS := 5     # quantos cartões cabem em LIST_H

# cartão na posição "slot" da tela (0 = primeiro visível)
static func list_rect(i: int) -> Rect2:
	return Rect2(20.0, LIST_TOP + i * LIST_ROW, 150.0, 90.0)

# cartão do herói de índice i em g.ORDER, já descontando a rolagem
static func hero_rect(g, i: int) -> Rect2:
	return list_rect(i - g.gal_list_scroll)

static func hero_visible(g, i: int) -> bool:
	return i >= g.gal_list_scroll and i < g.gal_list_scroll + LIST_VIS

static func list_max_scroll(g) -> int:
	return maxi(0, lista(g).size() - LIST_VIS)

# barra de rolagem fininha entre a lista e o palco
static func scrollbar_rect() -> Rect2:
	return Rect2(177.0, LIST_TOP, 4.0, LIST_H - 8.0)

static func list_area() -> Rect2:
	return Rect2(0.0, LIST_TOP, 182.0, LIST_H)

static func pill_rect(row: int, i: int) -> Rect2:
	return Rect2(196.0 + i * 72.0, 390.0 + row * 30.0, 66.0, 24.0)

static func skill_rect(i: int) -> Rect2:
	return Rect2(598.0 + i * 66.0, 352.0, 46.0, 46.0)

static func arrow_rect(i: int) -> Rect2:
	return Rect2(190.0 if i == 0 else 514.0, 200.0, 40.0, 90.0)


# ---------------------------------------------------------------- estado
static func open(g) -> void:
	if not g.ORDER.has(g.gal_cls):
		g.gal_cls = g.my_cls if g.ORDER.has(g.my_cls) else g.ORDER[0]
	show_selected(g)
	pick_anim(g, "auto")


# rola a lista o mínimo para o herói escolhido aparecer inteiro
static func show_selected(g) -> void:
	var i: int = g.ORDER.find(g.gal_cls)
	if i < g.gal_list_scroll:
		g.gal_list_scroll = i
	elif i >= g.gal_list_scroll + LIST_VIS:
		g.gal_list_scroll = i - LIST_VIS + 1
	g.gal_list_scroll = clampi(g.gal_list_scroll, 0, list_max_scroll(g))


static func scroll_list(g, d: int) -> void:
	var s := clampi(g.gal_list_scroll + d, 0, list_max_scroll(g))
	if s != g.gal_list_scroll:
		g.gal_list_scroll = s
		g.sfx.play("click")


# rodinha do mouse: em cima da lista rola a lista; no resto da tela troca de herói (como antes)
static func wheel(g, d: int, mp: Vector2) -> void:
	if list_area().has_point(mp) and list_max_scroll(g) > 0:
		scroll_list(g, d)
	else:
		cycle(g, d)


static func pick_hero(g, cls: String) -> void:
	if cls == g.gal_cls:
		return
	g.gal_cls = cls
	show_selected(g)
	g.gal_pop = 0.0
	g.gal_skill = 0
	pick_anim(g, "auto")
	g.sfx.play("select")


static func cycle(g, d: int) -> void:
	var i: int = g.ORDER.find(g.gal_cls)
	pick_hero(g, g.ORDER[posmod(i + d, g.ORDER.size())])


static func pick_anim(g, a: String) -> void:
	g.gal_anim = a
	g.gal_t = 0.0
	g.gal_auto_i = 0


static func update(g, dt: float) -> void:
	if not g.ORDER.has(g.gal_cls):
		open(g)
	g.gal_t += dt
	g.gal_pop += dt
	if g.gal_anim == "auto":
		var k: String = AUTO_ORDER[g.gal_auto_i % AUTO_ORDER.size()]
		if g.gal_t >= anim_len(g, g.gal_cls, k) + 0.5:
			g.gal_t = 0.0
			g.gal_auto_i += 1


# quadros e duração de uma animação
static func anim_of(g, cls: String, a: String) -> Array:
	var fr: Dictionary = g.FR[cls]
	match a:
		"idle":
			var idl = fr["idle"]
			return [idl if idl is Array else [idl], (0.25 * idl.size()) if idl is Array else 1.2]
		"run":
			var rn: Array = fr["run"]
			return [rn, rn.size() / float(fr.get("run_fps", 10.0))]
		"hurt":
			var st = fr["stun"]
			var hs: Array = HURT.get(cls, fr.get("hurt", st if st is Array else [st]))
			return [hs, maxf(0.6, hs.size() * 0.2)]
		"down":
			var dn = fr["down"]
			var ds: Array = FALL.get(cls, dn if dn is Array else [dn])
			return [ds, maxf(0.8, ds.size() * 0.25)]
	return ANIMS[cls].get(a, [[fr["idle"] if not fr["idle"] is Array else fr["idle"][0]], 1.0])


static func anim_len(g, cls: String, a: String) -> float:
	var an := anim_of(g, cls, a)
	return float(an[1]) * (2.0 if a in ["idle", "run"] else 1.0)


static func current_anim(g) -> String:
	if g.gal_anim == "auto":
		return AUTO_ORDER[g.gal_auto_i % AUTO_ORDER.size()]
	return g.gal_anim


# quadro atual: a animação toca e, nas skills, segura o último quadro um pouco antes de repetir
static func current_frame(g) -> String:
	var a := current_anim(g)
	var an := anim_of(g, g.gal_cls, a)
	var frames: Array = an[0]
	var dur: float = an[1]
	var t: float = g.gal_t
	if a in ["idle", "run"]:
		t = fmod(t, dur)
	elif g.gal_anim != "auto":
		t = fmod(t, dur + 0.6)
	var k := clampi(int(t / dur * frames.size()), 0, frames.size() - 1)
	return frames[k]


# ---------------------------------------------------------------- entrada
static func click(g, mp: Vector2) -> void:
	for i in range(SUBABAS.size()):
		if subaba_rect(i).has_point(mp):
			aba_interna = SUBABAS[i][0]
			g.sfx.play("click")
			return
	if g.gal_cls == "aion" and aba_interna == "skills":
		for i in range(2):
			if forma_rect(i).has_point(mp):
				forma_aion = i
				g.sfx.play("select")
				return
	for i in range(lista(g).size()):
		if hero_visible(g, i) and hero_rect(g, i).has_point(mp):
			pick_hero(g, lista(g)[i])
			return
	# clique na barra de rolagem: acima do trilho rola para cima, abaixo rola para baixo
	if list_max_scroll(g) > 0 and scrollbar_rect().grow_individual(4, 0, 4, 0).has_point(mp):
		var th := scrollbar_thumb(g)
		if mp.y < th.position.y:
			scroll_list(g, -1)
		elif mp.y > th.end.y:
			scroll_list(g, 1)
		return
	for i in range(2):
		if arrow_rect(i).has_point(mp):
			cycle(g, -1 if i == 0 else 1)
			return
	for i in range(TOP_PILLS.size()):
		if pill_rect(0, i).has_point(mp):
			pick_anim(g, TOP_PILLS[i][0])
			g.sfx.play("click")
			return
	for i in range(5):
		var topo_skill := 210.0 if g.gal_cls == "aion" else 170.0
		var icone := Rect2(skill_rect(i).position.x, topo_skill, 46, 46)
		if pill_rect(1, i).has_point(mp) or (aba_interna == "skills" and icone.has_point(mp)):
			g.gal_skill = i
			pick_anim(g, UI.SK_KEYS[i])
			g.sfx.play("click")
			return


static func key(g, code: int) -> void:
	match code:
		KEY_LEFT, KEY_A:
			cycle(g, -1)
		KEY_RIGHT, KEY_D:
			cycle(g, 1)
		KEY_UP, KEY_W:
			g.gal_skill = posmod(g.gal_skill - 1, 5)
			pick_anim(g, UI.SK_KEYS[g.gal_skill])
		KEY_DOWN, KEY_S:
			g.gal_skill = posmod(g.gal_skill + 1, 5)
			pick_anim(g, UI.SK_KEYS[g.gal_skill])


# ---------------------------------------------------------------- desenho
static func lore_lines(g, cls: String) -> Array:
	if g.dicas_data.is_empty():
		var f := FileAccess.open("res://data/dicas.json", FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				g.dicas_data = d
	return g.dicas_data.get("lore", {}).get(cls, [])


static func draw(g, mp: Vector2) -> void:
	if not g.ORDER.has(g.gal_cls):
		open(g)
	var t: float = Time.get_ticks_msec() / 1000.0
	var cls: String = g.gal_cls
	var col: Color = UI.CLS_COL[cls]
	var data: Dictionary = g.BAL.get(cls, {})
	draw_list(g, mp)
	draw_stage(g, cls, col, data, mp, t)
	draw_info(g, cls, col, data, mp)
	var sr := Rect2(440, 58, 120, 24)
	g.draw_rect(sr, Color(0.98, 0.76, 0.34) if sr.has_point(mp) else Color(0.16, 0.12, 0.08))
	g.draw_rect(sr, Color(1, 0.92, 0.65), false, 1.5)
	UI.text(g, "VER SKINS", Vector2(sr.position.x, sr.position.y + 17), 12, Color(0.18, 0.07, 0.02) if sr.has_point(mp) else Color(0.95, 0.86, 0.55), HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, true)


# pedaço claro da barra: tamanho = parte visível da lista, posição = rolagem
static func scrollbar_thumb(g) -> Rect2:
	var tr := scrollbar_rect()
	var n: int = maxi(1, g.ORDER.size())
	var h := tr.size.y * minf(1.0, float(LIST_VIS) / n)
	var mx := list_max_scroll(g)
	var y := tr.position.y + ((tr.size.y - h) * float(g.gal_list_scroll) / mx if mx > 0 else 0.0)
	return Rect2(tr.position.x, y, tr.size.x, h)


static func lista(g) -> Array:
	var le = g.city.get("busca_herois_le")
	var q := str(le.text).strip_edges().to_lower() if le != null else ""
	var out: Array = []
	for cls in g.ORDER:
		var nome := str(g.BAL.get(cls, {}).get("heroi", cls))
		if q == "" or nome.to_lower().contains(q) or str(cls).to_lower().contains(q):
			out.append(cls)
	var pares: Array = []
	for cls2 in out:
		pares.append([str(g.BAL.get(cls2, {}).get("heroi", cls2)).to_lower(), cls2])
	pares.sort()
	out.clear()
	for par in pares:
		out.append(par[1])
	return out

static func busca_campo() -> Rect2:
	return Rect2(20, 58, 150, 26)

static func campo_busca(g):
	if g.city.has("busca_herois_le") and is_instance_valid(g.city["busca_herois_le"]):
		return g.city["busca_herois_le"]
	var le := LineEdit.new()
	g.style_le(le, 13, true)
	le.max_length = 40
	le.placeholder_text = "Pesquisar..."
	le.clear_button_enabled = true
	le.visible = false
	le.text_changed.connect(func(_t): g.gal_list_scroll = 0.0)
	le.text_submitted.connect(func(_t): le.release_focus())
	g.ui_layer.add_child(le)
	g.city["busca_herois_le"] = le
	return le

static func draw_list(g, mp: Vector2) -> void:
	g.gal_list_scroll = clampi(g.gal_list_scroll, 0, list_max_scroll(g))
	for i in range(lista(g).size()):
		if not hero_visible(g, i):
			continue
		var c: String = lista(g)[i]
		var r := hero_rect(g, i)
		var sel: bool = c == g.gal_cls
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		var cc: Color = UI.CLS_COL[c]
		var x := r.position.x + (8.0 if sel else (3.0 if hov else 0.0))
		var rr := Rect2(x, r.position.y, r.size.x, r.size.y)
		UI.panel_bg(g, rr, Color(cc.r * 0.3, cc.g * 0.3, cc.b * 0.3, 0.95) if sel else Color(0.07, 0.06, 0.08, 0.92), Color(0.03, 0.03, 0.05, 0.96))
		g.draw_rect(rr, cc if sel else (GOLD if hov else Color(0.3, 0.26, 0.22)), false, 2.0 if sel else 1.0)
		g.draw_rect(Rect2(rr.position, Vector2(4, rr.size.y)), cc)
		UI.portrait(g, c, Rect2(rr.position.x + 10, rr.position.y + 15, 58, 58), not sel and not hov)
		var d: Dictionary = g.BAL.get(c, {})
		UI.text(g, str(d.get("heroi", g.CLS[c]["name"])).to_upper(), Vector2(rr.position.x + 76, rr.position.y + 32), 14, Color.WHITE if sel or hov else Color(0.8, 0.8, 0.86), HORIZONTAL_ALIGNMENT_LEFT, 72.0, true)
		UI.text(g, str(d.get("nome", g.CLS[c]["classe"])), Vector2(rr.position.x + 76, rr.position.y + 47), 10, cc.lightened(0.3))
		var hd: Dictionary = g.prof.get("heroes", {}).get(c, {})
		var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
		UI.text(g, "Maestria %d" % ml[0], Vector2(rr.position.x + 76, rr.position.y + 63), 10, GOLD)
	# barra de rolagem por cima dos cartões
	if list_max_scroll(g) > 0:
		var tr := scrollbar_rect()
		var hov := tr.grow_individual(4, 0, 4, 0).has_point(mp)
		g.draw_rect(tr, Color(0.07, 0.06, 0.08, 0.9))
		g.draw_rect(scrollbar_thumb(g), GOLD if hov else Color(0.55, 0.45, 0.32))
		# setinhas avisando que tem mais herói para cima/para baixo
		var cx := 95.0
		if g.gal_list_scroll > 0:
			var y0 := LIST_TOP - 6.0
			g.draw_colored_polygon(PackedVector2Array([Vector2(cx - 8, y0 + 4), Vector2(cx + 8, y0 + 4), Vector2(cx, y0 - 4)]), GOLD)
		if g.gal_list_scroll < list_max_scroll(g):
			var y1 := LIST_TOP + LIST_H + 2.0
			g.draw_colored_polygon(PackedVector2Array([Vector2(cx - 8, y1 - 4), Vector2(cx + 8, y1 - 4), Vector2(cx, y1 + 4)]), GOLD)


static func draw_stage(g, cls: String, col: Color, data: Dictionary, mp: Vector2, t: float) -> void:
	var S := Rect2(184, 92, 376, 486)
	UI.panel_bg(g, S)
	UI.deco_frame(g, S, col.lerp(GOLD, 0.5))
	# brilho da cor do herói atrás do palco
	for k in range(6):
		g.draw_circle(Vector2(372, 300), 170.0 - k * 26.0, Color(col.r, col.g, col.b, 0.025 + k * 0.01))
	var slide := SPL.ease_out(g.gal_pop / 0.3)
	var hero: String = str(data.get("heroi", g.CLS[cls]["name"])).to_upper()
	UI.text(g, hero, Vector2(184, 138 - (1.0 - slide) * 16.0), 38, Color(1, 1, 1, slide), HORIZONTAL_ALIGNMENT_CENTER, 376.0, true)
	var sub := str(data.get("nome", ""))
	if str(data.get("papel", "")) != "" and str(data.get("papel", "")) != sub:
		sub += "  ·  " + str(data.get("papel", ""))
	UI.text(g, sub, Vector2(184, 160), 13, Color(col.r, col.g, col.b, slide).lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER, 376.0, true)
	# chão do palco
	var foot := 366.0
	g.draw_set_transform(Vector2(372, foot), 0.0, Vector2(1.0, 0.24))
	g.draw_circle(Vector2.ZERO, 110.0, Color(0, 0, 0, 0.5))
	g.draw_arc(Vector2.ZERO, 124.0, 0.0, TAU, 64, Color(0.94, 0.7, 0.29, 0.65), 3.0)
	g.draw_arc(Vector2.ZERO, 112.0, 0.0, TAU, 64, Color(col.r, col.g, col.b, 0.55), 2.0)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var a := current_anim(g)
	var frame := current_frame(g)
	var pop := SPL.back_out(g.gal_pop / 0.35)
	var h: float = 205.0 * pop * fit_scale(g, cls, a) * (1.06 if cls == "brom" else 1.0)
	var bob := sin(t * 2.2) * 3.0 if a == "idle" else 0.0
	var dx := 0.0
	if a == "run":
		# poeira passando no chão para dar sensação de corrida
		for k in range(5):
			var px := 372.0 + 120.0 - fmod(t * 260.0 + k * 52.0, 260.0)
			g.draw_rect(Rect2(px, foot - 3.0 + (k % 2) * 4.0, 10, 3), Color(1, 1, 1, 0.18))
		bob = -absf(sin(t * 10.0)) * 4.0
	if a in ["b", "q", "e", "r", "s"]:
		# pulso da cor do herói no momento da skill
		var an := anim_of(g, cls, a)
		var p := clampf(fmod(g.gal_t, float(an[1]) + 0.6) / float(an[1]), 0.0, 1.0)
		var glow := sin(p * PI)
		g.draw_circle(Vector2(372, foot - h * 0.45), 70.0 + 40.0 * glow, Color(col.r, col.g, col.b, 0.10 * glow))
		if a == "s":
			dx = sin(p * PI) * 26.0
	if pop > 0.01 and cls == "aion":
		# Aion: splash padronizada da forma escolhida nas abas de Skills
		SPL.draw_rework(g, cls, 372.0, foot + bob, 192.0 * pop, false, 1.0, 0.0, "ponteiro" if forma_aion == 1 else "tecelao")
	elif pop > 0.01:
		var gl := Color(col.r * 1.5, col.g * 1.5, col.b * 1.5, 0.45)
		for d in [Vector2(-4, 0), Vector2(4, 0), Vector2(0, -4), Vector2(0, 4)]:
			g.draw_spr(cls, frame, 372.0 + dx + d.x, foot + bob + d.y, h, false, gl)
		g.draw_spr(cls, frame, 372.0 + dx, foot + bob, h, false, Color.WHITE)
		var fl := maxf(0.0, 1.0 - g.gal_pop / 0.2)
		if fl > 0.0:
			g.draw_spr(cls, frame, 372.0 + dx, foot + bob, h, false, Color(3, 3, 3, fl))
	# nome da animação tocando
	var label := ""
	for p in TOP_PILLS:
		if p[0] == a:
			label = p[1]
	var si := UI.SK_KEYS.find(a)
	if si >= 0:
		label = "%s  ·  %s" % [UI.key_name(g, si), data.get("skills", {}).get(a, {}).get("nome", "")]
	UI.text(g, label, Vector2(184, 382), 11, Color(0.85, 0.86, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 376.0)
	# setas para trocar de herói
	for i in range(2):
		var r := arrow_rect(i)
		var c := r.get_center()
		var s := -1.0 if i == 0 else 1.0
		var ac := Color.WHITE if r.has_point(mp) else Color(0.6, 0.62, 0.7)
		g.draw_polyline(PackedVector2Array([c + Vector2(-7 * s, -20), c + Vector2(9 * s, 0), c + Vector2(-7 * s, 20)]), ac, 5.0)
	# botões de animação
	for i in range(TOP_PILLS.size()):
		pill(g, pill_rect(0, i), TOP_PILLS[i][1], g.gal_anim == TOP_PILLS[i][0], mp, col)
	for i in range(5):
		pill(g, pill_rect(1, i), UI.key_name(g, i), g.gal_anim == UI.SK_KEYS[i], mp, col)
	# suas estatísticas com o herói
	UI.section(g, "VOCÊ COM %s" % hero, Vector2(200, 476), 12, 340.0)
	var hd: Dictionary = g.prof.get("heroes", {}).get(cls, {})
	var games := int(hd.get("g", 0))
	var ml: Array = PRG.mastery_level(int(hd.get("mxp", 0)))
	var boxes := [
		["PARTIDAS", str(games)],
		["VITÓRIAS", "%d (%s)" % [int(hd.get("w", 0)), ("%d%%" % int(round(100.0 * float(hd.get("w", 0)) / games))) if games > 0 else "-"]],
		["KDA", ("%.2f" % ((float(hd.get("k", 0)) + float(hd.get("a", 0))) / maxf(1.0, float(hd.get("d", 0))))) if games > 0 else "-"],
		["MAESTRIA", "%d · %s" % [ml[0], ml[1]]],
	]
	for i in range(4):
		var x := 200.0 + (i % 2) * 176.0
		var y := 488.0 + int(i / 2) * 42.0
		g.draw_rect(Rect2(x, y, 168, 36), Color(0.11, 0.09, 0.09))
		g.draw_rect(Rect2(x, y, 2, 36), Color(col, 0.8))
		UI.text(g, boxes[i][0], Vector2(x + 8, y + 12), 9, Color(0.7, 0.72, 0.85))
		UI.text(g, boxes[i][1], Vector2(x + 8, y + 29), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 156.0, true)
	if int(ml[3]) > 0:
		var bar := Rect2(376 + 8, 488 + 42 + 31, 152, 3)
		g.draw_rect(bar, Color(0.2, 0.17, 0.12))
		g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(ml[2]) / float(ml[3]), bar.size.y)), GOLD)


# quadros com efeitos grandes (magias do Thalion, por exemplo) encolhem para caber no palco;
# a escala é a mesma para todos os quadros da animação, então o herói não "pula" de tamanho
static func fit_scale(g, cls: String, a: String) -> float:
	var key := cls + ":" + a
	if g.gal_fit.has(key):
		return g.gal_fit[key]
	var k := 1.0
	for nm in anim_of(g, cls, a)[0]:
		var tex: Texture2D = g.get_tex(cls, nm)
		if tex == null:
			continue
		var sz: Vector2 = tex.get_size() * (172.0 / g.sprite_ref(cls, nm))
		k = minf(k, minf(330.0 / sz.x, 200.0 / sz.y))
	g.gal_fit[key] = k
	return k


static func pill(g, r: Rect2, label: String, on: bool, mp: Vector2, col: Color) -> void:
	var hov := r.has_point(mp)
	UI.hov(g, r, hov)   # som de hover
	if on:
		UI.panel_bg(g, r, col.lightened(0.15), col.darkened(0.35))
	else:
		g.draw_rect(r, Color(0.13, 0.11, 0.12) if hov else Color(0.06, 0.06, 0.08))
	g.draw_rect(r, Color.WHITE if on else (GOLD if hov else Color(0.4, 0.33, 0.25)), false, 1.5)
	UI.text(g, label, Vector2(r.position.x, r.position.y + 16), 10, INK if on else Color(0.9, 0.87, 0.82), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, on)


static func draw_info(g, cls: String, col: Color, data: Dictionary, mp: Vector2) -> void:
	var R := Rect2(574, 92, 366, 486)
	UI.panel_bg(g, R)
	UI.deco_frame(g, R)
	var f := ThemeDB.fallback_font
	# abas internas: texto com sublinhado na cor do heroi, igual ao topo do hub
	for i in range(SUBABAS.size()):
		var r := subaba_rect(i)
		var on: bool = aba_interna == SUBABAS[i][0]
		UI.text(g, SUBABAS[i][1], Vector2(r.position.x, r.position.y + 19), 12,
			col.lightened(0.35) if on else Color(0.85, 0.86, 0.92, 0.75),
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
		if on:
			g.draw_rect(Rect2(r.position.x + 10, r.end.y - 3, r.size.x - 20, 3), col.lightened(0.2))
	if aba_interna == "lore":
		draw_lore(g, cls, col, data)
	elif aba_interna == "skills":
		draw_skills(g, cls, col, data, mp)
	else:
		draw_geral(g, cls, col, data, f)


static func draw_geral(g, cls: String, col: Color, data: Dictionary, f) -> void:
	var canon := lore_canon(cls)
	UI.section(g, "VISÃO GERAL", Vector2(590, 156), 13, 320.0)
	# emblema da facção ao lado da terra, cidade e lema, tudo de data/faccoes.json
	var fac := faccao_de(cls)
	var tam := float(faccoes_data().get("layout", {}).get("emblema_tamanho_px", 72))
	var tem_emblema := desenha_emblema(g, cls, Vector2(590 + tam * 0.5, 166 + tam * 0.5), tam)
	var tx := 590.0 + (tam + 10.0 if tem_emblema else 0.0)
	var tw := 334.0 - (tx - 590.0)
	if str(canon.get("terra", "")) != "":
		UI.text(g, str(canon["terra"]), Vector2(tx, 184), 13, col.lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, tw, true)
	if not fac.is_empty():
		UI.text(g, str(fac.get("nome", "")), Vector2(tx, 204), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, tw, true)
		UI.text(g, str(fac.get("cidade", "")), Vector2(tx, 220), 10, Color(0.78, 0.80, 0.92), HORIZONTAL_ALIGNMENT_LEFT, tw)
		g.draw_multiline_string(f, Vector2(tx, 236), "“%s”" % str(fac.get("lema", "")), HORIZONTAL_ALIGNMENT_LEFT, tw, 10, 2, Color(0.72, 0.74, 0.88))
	else:
		UI.text(g, "Sem facção", Vector2(tx, 204), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, tw, true)
	g.draw_multiline_string(f, Vector2(590, 262), UI.IDIOMA.t(str(data.get("frase", ""))), HORIZONTAL_ALIGNMENT_LEFT, 334.0, 12, 3, Color(0.90, 0.91, 0.97))
	UI.section(g, "ATRIBUTOS", Vector2(590, 318), 13, 320.0)
	var sv := UIS.stat_values(g, cls)
	var raw := ["%d" % int(data.get("vida", g.CLS[cls]["hp"])), "%d" % int(data.get("forca", 0)), "%d" % int(data.get("poder_magico", 0)), "%d/%d" % [int(data.get("defesa_fisica", 0)), int(data.get("resistencia_magica", 0))]]
	for i in range(sv.size()):
		var yy := 332.0 + i * 22.0
		UI.simbolo(g, str(sv[i][2]), Vector2(598, yy + 6), 14.0)
		UI.text(g, sv[i][0], Vector2(610, yy + 10), 9, Color(0.8, 0.82, 0.92))
		var bar := Rect2(668, yy + 2, 200, 9)
		g.draw_rect(bar, Color(0.12, 0.13, 0.2))
		g.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(sv[i][1]), bar.size.y)), col.lightened(0.15))
		UI.text(g, raw[i], Vector2(874, yy + 10), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 50.0)
	var dif := int(data.get("dificuldade", 1))
	UI.text(g, "DIFICULDADE", Vector2(592, 438), 9, Color(0.8, 0.82, 0.92))
	for k in range(3):
		var c := Vector2(676 + k * 16, 434)
		var star := PackedVector2Array()
		for j in range(10):
			var rr := 6.0 if j % 2 == 0 else 2.6
			var an := -PI * 0.5 + TAU * j / 10.0
			star.append(c + Vector2(cos(an), sin(an)) * rr)
		g.draw_colored_polygon(star, GOLD if k < dif else Color(0.25, 0.27, 0.35))
	if cls == "aion":
		UI.text(g, "Tecla C troca a forma e o kit. Veja os dois em Skills.", Vector2(590, 470), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 334.0)
	UI.text(g, "Skills com fórmulas na aba Skills. História na aba Lore.", Vector2(590, 540), 10, Color(0.72, 0.74, 0.86), HORIZONTAL_ALIGNMENT_LEFT, 334.0)


static func draw_lore(g, cls: String, col: Color, data: Dictionary) -> void:
	var canon := lore_canon(cls)
	UI.section(g, "LORE", Vector2(590, 156), 13, 320.0)
	var fac := faccao_de(cls)
	var tam_lore := float(faccoes_data().get("layout", {}).get("emblema_lore_px", 52))
	desenha_emblema(g, cls, Vector2(924 - tam_lore * 0.5, 150 + tam_lore * 0.5), tam_lore)
	if str(canon.get("terra", "")) != "":
		UI.text(g, str(canon["terra"]), Vector2(590, 180), 13, col.lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, 262.0, true)
	if not fac.is_empty():
		UI.text(g, str(fac.get("nome", "")), Vector2(590, 198), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 262.0, true)
	var y := 222.0
	if str(canon.get("resumo", "")) != "":
		g.draw_multiline_string(UI.body_font(), Vector2(590, y), str(canon["resumo"]), HORIZONTAL_ALIGNMENT_LEFT, 334.0, 13, 8, Color(0.92, 0.90, 0.96))
		y += UI.body_font().get_multiline_string_size(str(canon["resumo"]), HORIZONTAL_ALIGNMENT_LEFT, 334.0, 13).y + 18.0
	for ln in lore_lines(g, cls):
		var s := "“%s”" % UI.IDIOMA.t(ln)
		g.draw_multiline_string(UI.body_font(), Vector2(590, y), s, HORIZONTAL_ALIGNMENT_LEFT, 334.0, 12, 4, Color(0.82, 0.78, 0.94))
		y += UI.body_font().get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 334.0, 12).y + 8.0
	UI.text(g, "Resumo do Cânone. Texto em data/personagens_lore.json", Vector2(590, 560), 9, Color(0.62, 0.64, 0.76), HORIZONTAL_ALIGNMENT_LEFT, 334.0)


static func draw_skills(g, cls: String, col: Color, data: Dictionary, mp: Vector2) -> void:
	var f := ThemeDB.fallback_font
	var topo := 156.0
	if cls == "aion":
		# dois kits: alternador de forma, descricao e numeros mudam junto
		for i in range(2):
			pill(g, forma_rect(i), "TECELÃO · LONGE" if i == 0 else "PONTEIRO · PERTO", forma_aion == i, mp, col)
		topo = 196.0
	UI.section(g, "HABILIDADES", Vector2(590, topo), 13, 320.0)
	var show: int = g.gal_skill
	for i in range(5):
		if skill_rect(i).has_point(mp):
			show = i
	for i in range(5):
		var r := Rect2(skill_rect(i).position.x, topo + 14.0, 46, 46)
		var c := r.get_center()
		var on := i == show
		g.draw_circle(c, 23.0 if on else 20.0, Color(0, 0, 0, 0.8))
		g.draw_circle(c, 20.0 if on else 18.0, Color(col.r * 0.35, col.g * 0.35, col.b * 0.35) if on else Color(0.1, 0.1, 0.14))
		UI.icon(g, i, c, col.lightened(0.2) if on else col)
		g.draw_arc(c, 23.0 if on else 20.0, 0.0, TAU, 40, Color.WHITE if on else Color(0.35, 0.33, 0.4), 2.5 if on else 1.5)
		UI.text(g, UI.key_name(g, i), Vector2(r.position.x - 14, r.end.y + 12), 9, Color.WHITE if on else Color(0.7, 0.72, 0.82), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 28)
	var sk: Dictionary = data.get("skills", {}).get(UI.SK_KEYS[show], {})
	var nome_y := topo + 92.0
	UI.text(g, str(sk.get("nome", "?")), Vector2(590, nome_y), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 240.0, true)
	UI.text(g, UI.SK_LABEL[show].to_upper(), Vector2(590, nome_y), 9, col.lightened(0.3), HORIZONTAL_ALIGNMENT_RIGHT, 330.0)
	var desc := str(sk.get("desc", ""))
	if cls == "aion":
		desc = str(sk.get("desc_longe" if forma_aion == 0 else "desc_perto", desc))
	desc = UI.IDIOMA.t(desc)
	g.draw_multiline_string(f, Vector2(590, nome_y + 20.0), desc, HORIZONTAL_ALIGNMENT_LEFT, 334.0, 12, 4, Color(0.9, 0.91, 0.97))
	var dh := minf(f.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, 334.0, 12).y, 64.0)
	# formulas de verdade do balance: dano, tipo, escala, recarga e alcance
	UI.draw_skill_rows(g, UI.skill_rows(g, cls, show), Vector2(590, nome_y + 24.0 + dh + 8.0), 334.0, col)
