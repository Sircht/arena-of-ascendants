extends RefCounted
# EDITOR DE MAPA (hub > card Sala de Treino > EDITOR)
# Paleta à esquerda: clique num item e clique no chão para colocar. Clique num objeto para selecionar e arrastar.
# Botão direito ou do meio arrasta a câmera; WASD também. Rodinha: zoom. DEL apaga, CTRL+Z desfaz, CTRL+D duplica,
# CTRL+S salva, M liga/desliga o espelho (coloca um par simétrico), G liga/desliga a grade, ESC solta o item / sai.
# Para ter novos objetos, use + IMPORTAR PNG na paleta (ou coloque PNGs em assets/props/). A base do desenho fica no chão.

const UI := preload("res://interface/ui.gd")
const CH := preload("res://mundo/chao.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const INK := Color(0.05, 0.06, 0.1, 0.94)
const LINE := Color(0.35, 0.4, 0.6)
const PAL := Rect2(8, 58, 152, 534)
const PROPS := Rect2(752, 58, 200, 330)
const TILE := 66.0
const GRID := 10.0
const LUZES := ["", "azul", "laranja", "verde", "roxa", "branca", "vermelha", "dourada"]


# ---------------------------------------------------------------- abrir / fechar
static func open(g, map_name: String = "") -> void:
	var n: String = map_name if map_name != "" else str(g.ed.get("map", "arena"))
	g.state = "editor"
	g.desvincular_elenco()
	g.P = []
	g.proj.clear()
	g.areas.clear()
	g.pick_open = false
	g.adm_open = false
	g.card_open = false
	g.test_map = ""
	var keep_cam: bool = g.ed.get("map", "") == n and g.ed.has("cam")
	var cam: Vector2 = g.ed.get("cam", g.CENTER)
	var zoom: float = g.ed.get("zoom", 0.6)
	g.ed = {"map": n, "objs": [], "sel": -1, "tool": "", "mirror": true, "snap": true, "cam": cam if keep_cam else g.CENTER,
		"zoom": zoom, "undo": [], "drag": false, "pan": false, "dirty": false, "msg": "", "msg_t": 0.0, "pal_scroll": 0, "last": Vector2.ZERO,
		"tab": g.ed.get("tab", "obj"), "mat": "", "brush": int(g.ed.get("brush", 2)), "bucket": false, "painting": false, "chao_scroll": 0}
	load_map(g, n)


static func load_map(g, n: String) -> void:
	var err: String = g.load_arena(n)
	g.ed["map"] = n
	g.ed["objs"] = []
	for o in g.map_info.get("obstaculos", []):
		if typeof(o) == TYPE_DICTIONARY:
			# sem largura/profundidade no JSON: usa o tamanho padrão do objeto (e não 40x30)
			var c: Dictionary = o.duplicate()
			var info: Dictionary = g.PROP_INFO.get(str(c.get("tipo", "")), {})
			for k in ["largura", "profundidade"]:
				if not c.has(k):
					c[k] = int(info.get(k, 40 if k == "largura" else 30))
			g.ed["objs"].append(c)
	g.ed["sel"] = -1
	g.ed["undo"] = []
	g.ed["dirty"] = false
	rebuild(g)
	note(g, err if err != "" else "Mapa \"%s\" aberto" % n)


static func leave(g) -> void:
	g.load_arena("arena")
	g.go_hub()


static func note(g, s: String) -> void:
	g.ed["msg"] = s
	g.ed["msg_t"] = 3.0


# remonta os obstáculos do jogo a partir da lista editada (assim o desenho, as luzes e as colisões ficam iguais ao jogo)
static func rebuild(g) -> void:
	g.obstacles.clear()
	g.obs_draw.clear()
	g.set_map_scale(clampf(float(g.map_info.get("escala", 1.0)), 0.5, 3.0))
	for o in g.ed["objs"]:
		g.add_obstacle_from(o)


static func snapshot(g) -> void:
	var u: Array = g.ed["undo"]
	u.append(state_json(g))
	if u.size() > 80:
		u.pop_front()
	g.ed["dirty"] = true


static func state_json(g) -> String:
	return JSON.stringify({"objs": g.ed["objs"], "escala": g.map_info.get("escala", 1.0), "chao": CH.to_json(g)})


static func undo(g) -> void:
	var u: Array = g.ed["undo"]
	if u.is_empty():
		note(g, "Nada para desfazer")
		return
	var d: Dictionary = JSON.parse_string(u.pop_back())
	g.ed["objs"] = d["objs"]
	g.map_info["escala"] = d["escala"]
	g.ed["sel"] = -1
	rebuild(g)
	if d.get("chao") != null:
		g.map_info["chao"] = d["chao"]
	else:
		g.map_info.erase("chao")
	CH.load_from(g, g.map_info)
	rebuild(g)
	g.sfx.play("click", -6.0, 0.8)


# ---------------------------------------------------------------- dados
static func palette(g) -> Array:
	var out: Array = g.BASE_TYPES.duplicate()
	var props: Array = g.prop_tex.keys()
	props.sort()
	out.append_array(props)
	return out


static func defaults(g, tipo: String) -> Dictionary:
	var info: Dictionary = g.PROP_INFO.get(tipo, {})
	var o := {"tipo": tipo, "largura": 56, "profundidade": 30}
	if tipo == "pilar":
		o["largura"] = 50
	elif tipo == "muro":
		o["largura"] = 112
	elif g.textura_prop(tipo) != null:
		var t: Texture2D = g.textura_prop(tipo)
		o["largura"] = int(info.get("largura", clampf(t.get_size().x * 0.6, 20.0, 120.0)))
		o["profundidade"] = int(info.get("profundidade", 24))
		if info.has("luz"):
			o["luz"] = info["luz"]
		if info.has("solido") and not info["solido"]:
			o["solido"] = false
		if info.has("escala"):
			o["escala"] = info["escala"]
	return o


static func world_mouse(g) -> Vector2:
	return g.get_local_mouse_position()


static func rel(g, w: Vector2) -> Vector2:
	var r: Vector2 = w - g.CENTER
	if g.ed["snap"]:
		r = (r / GRID).round() * GRID
	return r


# retângulo de seleção do objeto (base + altura do desenho)
static func pick_rect(g, i: int) -> Rect2:
	var ob: Dictionary = g.obs_draw[i]
	var r: Rect2 = ob["r"]
	var tex: Texture2D = g.obstacle_tex(ob["tipo"])
	var h := 60.0
	if tex != null:
		h = tex.get_size().y * (r.size.x * 1.12 * float(ob.get("escala", 1.0)) / tex.get_size().x)
	if ob["tipo"] == "muro":
		h = 70.0
	return Rect2(r.position.x, r.end.y - h, r.size.x, h).merge(r).grow(4.0)


static func hit(g, w: Vector2) -> int:
	var best := -1
	var by := -INF
	for i in range(g.obs_draw.size()):
		if pick_rect(g, i).has_point(w):
			var y: float = g.obs_draw[i]["r"].end.y
			if y > by:
				by = y
				best = i
	return best


static func spawns(g) -> Array:
	var out: Array = [g.CENTER + Vector2(-420, 0), g.CENTER + Vector2(420, 0)]
	if g.ed["map"] != "arena":
		out = []
		for i in range(10):
			var a := TAU * i / 10.0 + PI
			out.append(g.CENTER + Vector2(cos(a) * g.RAD.x, sin(a) * g.RAD.y) * 0.62)
	return out


static func invalid(g, i: int) -> bool:
	var r: Rect2 = g.obs_draw[i]["r"]
	# enfeite (não sólido) pode ficar em qualquer lugar, até flutuando fora da ilha
	if not g.obs_draw[i].get("solido", true):
		return false
	if g.ellipse_u(r.get_center().x, r.end.y) > 1.0:
		return true
	for sp in spawns(g):
		if r.grow(16.0).has_point(sp):
			return true
	return false


static func place(g, tipo: String, at: Vector2) -> void:
	snapshot(g)
	var o := defaults(g, tipo)
	o["x"] = int(at.x)
	o["y"] = int(at.y)
	g.ed["objs"].append(o)
	if g.ed["mirror"] and absf(at.x) >= GRID:
		var m: Dictionary = o.duplicate()
		m["x"] = -int(at.x)
		g.ed["objs"].append(m)
	g.ed["sel"] = g.ed["objs"].size() - 1
	rebuild(g)
	g.sfx.play("click", -4.0, 1.1)


static func delete_sel(g) -> void:
	var i: int = g.ed["sel"]
	if i < 0:
		return
	snapshot(g)
	g.ed["objs"].remove_at(i)
	g.ed["sel"] = -1
	rebuild(g)
	g.sfx.play("block", -6.0)


static func duplicate_sel(g) -> void:
	var i: int = g.ed["sel"]
	if i < 0:
		return
	snapshot(g)
	var o: Dictionary = g.ed["objs"][i].duplicate()
	o["x"] = int(o.get("x", 0)) + 40
	o["y"] = int(o.get("y", 0)) + 30
	g.ed["objs"].append(o)
	g.ed["sel"] = g.ed["objs"].size() - 1
	rebuild(g)


static func mirror_sel(g) -> void:
	var i: int = g.ed["sel"]
	if i < 0:
		return
	snapshot(g)
	var o: Dictionary = g.ed["objs"][i].duplicate()
	o["x"] = -int(o.get("x", 0))
	g.ed["objs"].append(o)
	rebuild(g)
	note(g, "Cópia espelhada criada")


# gera um mapa aleatório simétrico, longe dos pontos de nascer e do centro
static func generate(g) -> void:
	snapshot(g)
	var objs: Array = []
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var k: float = g.map_scale
	var kinds: Array = ["pilar", "pilar"]
	for p in g.prop_tex.keys():
		kinds.append(p)
	var pairs := int(rng.randi_range(6, 9) * k)
	var tries := 0
	var rects: Array = []
	var sp: Array = spawns(g)
	while objs.size() < pairs * 2 and tries < 600:
		tries += 1
		var tipo: String = kinds[rng.randi() % kinds.size()]
		var o := defaults(g, tipo)
		if tipo == "muro" and rng.randf() < 0.4:
			o["largura"] = 30
			o["profundidade"] = rng.randi_range(80, 140)
		var a := rng.randf() * TAU
		var u := rng.randf_range(0.22, 0.84)
		var x := snappedf(cos(a) * g.RAD.x * u, GRID)
		var y := snappedf(sin(a) * g.RAD.y * u, GRID)
		if absf(x) < 30.0:
			continue
		var ok := true
		for sx in [x, -x]:
			var r := Rect2(g.CENTER.x + sx - o["largura"] * 0.5, g.CENTER.y + y - o["profundidade"] * 0.5, o["largura"], o["profundidade"])
			if r.grow(36.0 * k).has_point(g.CENTER):
				ok = false
			for s in sp:
				if r.grow(70.0).has_point(s):
					ok = false
			for q in rects:
				if r.grow(46.0).intersects(q):
					ok = false
			if g.ellipse_u(r.get_center().x, r.end.y) > 0.9:
				ok = false
		if not ok:
			continue
		for sx in [x, -x]:
			var c: Dictionary = o.duplicate()
			c["x"] = int(sx)
			c["y"] = int(y)
			objs.append(c)
			rects.append(Rect2(g.CENTER.x + sx - o["largura"] * 0.5, g.CENTER.y + y - o["profundidade"] * 0.5, o["largura"], o["profundidade"]))
	g.ed["objs"] = objs
	g.ed["sel"] = -1
	rebuild(g)
	note(g, "Mapa gerado: %d objetos (CTRL+Z desfaz)" % objs.size())
	g.sfx.play("select")


static func clean(o: Dictionary) -> Dictionary:
	var c := {"tipo": str(o.get("tipo", "rochas_musgo")), "x": int(o.get("x", 0)), "y": int(o.get("y", 0)),
		"largura": int(o.get("largura", 40)), "profundidade": int(o.get("profundidade", 30))}
	if float(o.get("escala", 1.0)) != 1.0:
		c["escala"] = snappedf(float(o["escala"]), 0.05)
	if o.has("solido"):
		c["solido"] = bool(o["solido"])
	if o.has("luz"):
		c["luz"] = str(o["luz"])
	if o.has("altura"):
		c["altura"] = o["altura"]
	if str(o.get("material", "")) != "":
		c["material"] = str(o["material"])
	return c


static func save(g) -> void:
	var lines: Array = []
	var ch = CH.to_json(g)
	if ch == null:
		g.map_info.erase("chao")
	else:
		g.map_info["chao"] = ch
	var head: Dictionary = g.map_info.duplicate()
	head.erase("obstaculos")
	head.erase("chao")
	if not head.has("_LEIA"):
		head["_LEIA"] = "Mapa feito no EDITOR DE MAPA. Veja o _LEIA de data/arena.json para o que cada campo faz."
	for k in head:
		lines.append("  %s: %s" % [JSON.stringify(k), JSON.stringify(head[k], "", false)])
	var obs: Array = []
	for o in g.ed["objs"]:
		obs.append("    " + JSON.stringify(clean(o), "", false))
	if ch != null:
		var rows: Array = []
		for r in ch["grade"]:
			rows.append("      " + JSON.stringify(r))
		lines.append("  \"chao\": {\n    \"forma\": %s,\n    \"materiais\": %s,\n    \"grade\": [\n%s\n    ]\n  }" % [JSON.stringify(ch["forma"]), JSON.stringify(ch["materiais"]), ",\n".join(rows)])
	lines.append("  \"obstaculos\": [\n" + ",\n".join(obs) + "\n  ]")
	var txt := "{\n" + ",\n".join(lines) + "\n}\n"
	var path: String = g.map_path(g.ed["map"])
	if g.ed["map"] != "arena":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(g.MAPS_DIR))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		note(g, "Não consegui salvar em %s" % path)
		g.sfx.play("block")
		return
	f.store_string(txt)
	f.close()
	g.ed["dirty"] = false
	note(g, "Salvo em %s" % path)
	g.sfx.play("lockin")


static func new_map(g) -> void:
	var names: Array = g.list_maps()
	var i := 1
	while names.has("mapa_%d" % i):
		i += 1
	var n := "mapa_%d" % i
	g.ed["map"] = n
	g.map_info = {"_LEIA": "Mapa feito no EDITOR DE MAPA. Veja o _LEIA de data/arena.json para o que cada campo faz.", "nome": n, "escala": g.map_info.get("escala", 1.0)}
	save(g)
	note(g, "Novo mapa: data/mapas/%s.json" % n)


static func cycle_map(g, d: int) -> void:
	var names: Array = g.list_maps()
	var i: int = names.find(g.ed["map"])
	load_map(g, names[posmod(i + d, names.size())])
	g.sfx.play("click")


static func set_scale(g, d: float) -> void:
	snapshot(g)
	g.map_info["escala"] = clampf(snappedf(float(g.map_info.get("escala", 1.0)) + d, 0.1), 0.5, 3.0)
	rebuild(g)


static func test(g) -> void:
	save(g)
	var n: String = g.ed["map"]
	g.test_map = n
	g.mode = "treino"
	g.match_vs = "treino"
	g.begin()
	g.state = "play"
	g.start_training()
	g.test_map = n
	g.sfx.play("fight")


# ---------------------------------------------------------------- botões
static func top_buttons(g) -> Array:
	# [rect, id, texto]
	var out: Array = []
	var x := 96.0
	for b in [["prev", "<", 22], ["next", ">", 22], ["new", "NOVO", 46], ["sdown", "-", 22], ["sup", "+", 22],
			["mirror", "ESPELHO", 62], ["snap", "GRADE", 54], ["gen", "GERAR", 54], ["undo", "DESFAZER", 70], ["clear", "LIMPAR", 56],
			["save", "SALVAR", 58], ["test", "TESTAR", 58], ["exit", "SAIR", 44]]:
		if b[0] == "sdown":
			x += 74.0
		out.append([Rect2(x, 12, b[2], 30), b[0], b[1]])
		x += b[2] + 4.0
		if b[0] == "prev":
			x += 118.0
	return out


static func prop_buttons(g) -> Array:
	var out: Array = []
	var y := PROPS.position.y + 96.0
	for f in [["largura", 8], ["profundidade", 6], ["escala", 0.1]]:
		out.append([Rect2(PROPS.position.x + 112, y - 13, 22, 20), "dec", f[0], f[1]])
		out.append([Rect2(PROPS.position.x + 170, y - 13, 22, 20), "inc", f[0], f[1]])
		y += 26.0
	out.append([Rect2(PROPS.position.x + 10, y, 86, 24), "solido", "", 0])
	out.append([Rect2(PROPS.position.x + 104, y, 86, 24), "luz", "", 0])
	y += 32.0
	out.append([Rect2(PROPS.position.x + 10, y, 180, 24), "material", "", 0])
	y += 32.0
	out.append([Rect2(PROPS.position.x + 10, y, 86, 24), "espelhar", "", 0])
	out.append([Rect2(PROPS.position.x + 104, y, 86, 24), "duplicar", "", 0])
	y += 32.0
	out.append([Rect2(PROPS.position.x + 10, y, 180, 26), "apagar", "", 0])
	return out


static func import_rect() -> Rect2:
	return Rect2(PAL.position.x + 6, PAL.end.y - 46, PAL.size.x - 12, 26)


# ---------------------------------------------------------------- importar PNG
# abre o seletor de arquivos; o PNG é copiado para assets/props/ e vira um objeto da paleta
static func import_png(g) -> void:
	var fd: FileDialog = g.get_node_or_null("ImportarPNG")
	if fd == null:
		fd = FileDialog.new()
		fd.name = "ImportarPNG"
		fd.title = "Escolha um PNG para virar objeto do mapa"
		fd.file_mode = FileDialog.FILE_MODE_OPEN_FILES
		fd.access = FileDialog.ACCESS_FILESYSTEM
		fd.filters = PackedStringArray(["*.png ; Imagens PNG"])
		fd.use_native_dialog = true
		g.add_child(fd)
		fd.files_selected.connect(func(paths): on_files(g, paths))
	fd.popup_centered(Vector2i(820, 520))


static func on_files(g, paths: PackedStringArray) -> void:
	if g.ed.get("tab", "obj") == "chao":
		on_floor_files(g, paths)
		return
	var last := ""
	var n := 0
	for p in paths:
		var nm := add_png(g, p)
		if nm != "":
			last = nm
			n += 1
	g.load_props()
	if last != "":
		g.ed["tool"] = last
		var pal := palette(g)
		g.ed["pal_scroll"] = maxi(0, int(pal.find(last) / 2) - 3)
		note(g, ("\"%s\" adicionado à paleta" % last) if n == 1 else "%d objetos adicionados à paleta" % n)
		g.sfx.play("lockin")


# PNG de chão: copia para assets/chao/ (quadradinho pequeno ou textura grande que se repete)
static func on_floor_files(g, paths: PackedStringArray) -> void:
	var dir := ProjectSettings.globalize_path(CH.DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var last := ""
	for p in paths:
		var img := Image.load_from_file(p)
		if img == null or img.is_empty():
			note(g, "Não consegui abrir " + p.get_file())
			continue
		img.convert(Image.FORMAT_RGBA8)
		if img.get_width() > 256 or img.get_height() > 256:
			var k := 256.0 / maxf(img.get_width(), img.get_height())
			img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		var nm := clean_name(p)
		if CH.BUILTIN.has(nm):
			nm += "_png"
		if img.save_png(dir.path_join(nm + ".png")) == OK:
			last = nm
	CH.load_pngs(g)
	CH.bake(g)
	if last != "":
		g.ed["mat"] = last
		note(g, "Material \"%s\" adicionado" % last)
		g.sfx.play("lockin")


static func clean_name(p: String) -> String:
	var base := p.get_file().get_basename().to_lower()
	var from := "áàâãäéèêëíìîïóòôõöúùûüçñ"
	var to := "aaaaaeeeeiiiiooooouuuucn"
	var out := ""
	for ch in base:
		var k := from.find(ch)
		if k >= 0:
			ch = to[k]
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.strip_edges().trim_prefix("_").trim_suffix("_")
	return out if out != "" else "objeto"


# tira o fundo liso (se os 4 cantos tiverem a mesma cor) e corta as bordas vazias, para a base do desenho ficar no chão
static func add_png(g, path: String) -> String:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		note(g, "Não consegui abrir " + path.get_file())
		return ""
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var cs := [img.get_pixel(0, 0), img.get_pixel(w - 1, 0), img.get_pixel(0, h - 1), img.get_pixel(w - 1, h - 1)]
	var flat := true
	for c in cs:
		if c.a < 0.9 or absf(c.r - cs[0].r) + absf(c.g - cs[0].g) + absf(c.b - cs[0].b) > 0.08:
			flat = false
	if flat:
		var bg: Color = cs[0]
		for y in range(h):
			for x in range(w):
				var c := img.get_pixel(x, y)
				var d := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)
				if d < 0.1:
					img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
				elif d < 0.2:
					img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * (d - 0.1) / 0.1))
	var used := img.get_used_rect()
	if used.size.x > 0 and used.size.y > 0 and used != Rect2i(0, 0, w, h):
		img = img.get_region(used)
	# imagens enormes ficam com no máximo 512 px de altura (o jogo desenha em escala de qualquer jeito)
	if img.get_height() > 512:
		var k := 512.0 / img.get_height()
		img.resize(maxi(1, int(img.get_width() * k)), 512, Image.INTERPOLATE_NEAREST)
	var nm := clean_name(path)
	var dir := ProjectSettings.globalize_path(g.PROPS_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	# mesmo nome = substitui (assim dá para reimportar uma versão nova da arte)
	var final := nm
	if img.save_png(dir.path_join(final + ".png")) != OK:
		note(g, "Não consegui salvar em assets/props/")
		return ""
	return final


# ---------------------------------------------------------------- aba CHÃO
const CT := 42.0               # tamanho do quadradinho de material na paleta
const CHAO_END := 386.0        # onde termina a lista de materiais

static func tab_rect(i: int) -> Rect2:
	return Rect2(PAL.position.x + 6 + i * 72, PAL.position.y + 6, 68, 22)


static func chao_list(g) -> Array:
	var out: Array = ["vazio"]
	out.append_array(CH.materials(g))
	return out


static func chao_rect(i: int, scroll: int) -> Rect2:
	var j := i - scroll * 3
	return Rect2(PAL.position.x + 6 + (j % 3) * (CT + 6), PAL.position.y + 36 + int(j / 3) * (CT + 16), CT, CT)


static func chao_visible(r: Rect2) -> bool:
	return r.position.y >= PAL.position.y + 30 and r.end.y + 12 <= CHAO_END


static func chao_buttons(g) -> Array:
	# [rect, id, texto]
	var x := PAL.position.x + 6
	var out: Array = []
	var sizes := [1, 2, 3, 5]
	for k in range(4):
		out.append([Rect2(x + k * 35, 404, 31, 24), "brush%d" % sizes[k], str(sizes[k])])
	out.append([Rect2(x, 434, 140, 24), "bucket", "BALDE (preencher)"])
	out.append([Rect2(x, 464, 140, 24), "forma", "FORMA: LIVRE" if g.floor_free else "FORMA: ILHA PRONTA"])
	out.append([Rect2(x, 494, 68, 24), "encher", "ENCHER"])
	out.append([Rect2(x + 72, 494, 68, 24), "limpar_chao", "LIMPAR"])
	return out


static func chao_button(g, id: String) -> void:
	if id.begins_with("brush"):
		g.ed["brush"] = int(id.substr(5))
		g.ed["bucket"] = false
		return
	match id:
		"bucket":
			g.ed["bucket"] = not g.ed["bucket"]
			note(g, "Balde: clique numa área para encher" if g.ed["bucket"] else "Pincel")
		"forma":
			snapshot(g)
			CH.ensure(g)
			g.floor_free = not g.floor_free
			if g.floor_free and CH.is_empty(g):
				CH.fill_ellipse(g, "mato")
			rebuild(g)
			CH.bake(g)
			note(g, "Forma livre: só dá para andar no chão pintado" if g.floor_free else "Ilha pronta: o chão pintado é só por cima (a água bloqueia)")
		"encher":
			var m: String = g.ed["mat"] if g.ed["mat"] not in ["", "vazio"] else "mato"
			snapshot(g)
			CH.fill_ellipse(g, m)
			note(g, "Área de andar cheia de " + m.replace("_", " "))
		"limpar_chao":
			snapshot(g)
			var free: bool = g.floor_free
			CH.clear(g)
			g.floor_free = free
			if free:
				CH.ensure(g)
				CH.bake(g)
			rebuild(g)
			note(g, "Chão limpo (CTRL+Z desfaz)")


static func paint_at(g, w: Vector2) -> void:
	var m: String = g.ed["mat"]
	var name := "" if m == "vazio" else m
	var c := CH.cell_at(g, w)
	if g.ed["bucket"]:
		if CH.fill(g, c, name, g.ed["mirror"]):
			g.ed["dirty"] = true
		return
	if CH.paint(g, c, name, int(g.ed["brush"]), g.ed["mirror"]):
		g.ed["dirty"] = true


static func pal_rect(i: int, scroll: int) -> Rect2:
	var j := i - scroll * 2
	return Rect2(PAL.position.x + 6 + (j % 2) * (TILE + 8), PAL.position.y + 30 + int(j / 2) * (TILE + 18), TILE, TILE)


static func over_ui(g, sp: Vector2) -> bool:
	if sp.y < 50.0 or PAL.has_point(sp):
		return true
	return g.ed["sel"] >= 0 and PROPS.has_point(sp)


static func button(g, id: String) -> void:
	match id:
		"prev":
			cycle_map(g, -1)
		"next":
			cycle_map(g, 1)
		"new":
			new_map(g)
		"sdown":
			set_scale(g, -0.1)
		"sup":
			set_scale(g, 0.1)
		"mirror":
			g.ed["mirror"] = not g.ed["mirror"]
		"snap":
			g.ed["snap"] = not g.ed["snap"]
		"gen":
			generate(g)
		"undo":
			undo(g)
		"clear":
			snapshot(g)
			g.ed["objs"] = []
			g.ed["sel"] = -1
			rebuild(g)
			note(g, "Mapa limpo (CTRL+Z desfaz)")
		"save":
			save(g)
		"test":
			test(g)
		"exit":
			leave(g)
	g.sfx.play("click", -4.0)


static func prop_click(g, b: Array) -> void:
	var i: int = g.ed["sel"]
	var o: Dictionary = g.ed["objs"][i]
	snapshot(g)
	match b[1]:
		"dec", "inc":
			var sgn := -1.0 if b[1] == "dec" else 1.0
			var k: String = b[2]
			if k == "escala":
				o[k] = clampf(snappedf(float(o.get(k, 1.0)) + sgn * b[3], 0.05), 0.3, 4.0)
			else:
				o[k] = int(clampf(float(o.get(k, 30)) + sgn * b[3], 10.0, 600.0))
		"solido":
			o["solido"] = not bool(o.get("solido", g.PROP_INFO.get(o["tipo"], {}).get("solido", true)))
		"material":
			if not g.PROP_MAT.has(o["tipo"]):
				g.ed["undo"].pop_back()
				note(g, "Este objeto não tem outros materiais")
				return
			var opts: Array = g.MAT_SETS[g.PROP_MAT[o["tipo"]]]
			var cur_m := str(o.get("material", opts[0]))
			var nm: String = opts[(opts.find(cur_m) + 1) % opts.size()]
			if nm == opts[0]:
				o.erase("material")
			else:
				o["material"] = nm
			# a luz acompanha o material, a não ser que tenha sido escolhida à mão
			o.erase("luz")
		"luz":
			var cur := str(o.get("luz", g.PROP_INFO.get(o["tipo"], {}).get("luz", "")))
			o["luz"] = LUZES[(LUZES.find(cur) + 1) % LUZES.size()]
		"espelhar":
			mirror_sel(g)
			return
		"duplicar":
			duplicate_sel(g)
			return
		"apagar":
			g.ed["undo"].pop_back()
			delete_sel(g)
			return
	rebuild(g)
	g.sfx.play("click", -6.0, 1.2)


# ---------------------------------------------------------------- entrada
static func update(g, dt: float) -> void:
	g.ed["msg_t"] = maxf(0.0, g.ed["msg_t"] - dt)
	if g.ed.get("typing", false):
		return
	var v := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if v != Vector2.ZERO and not Input.is_key_pressed(KEY_CTRL):
		g.ed["cam"] += v.normalized() * 700.0 * dt / g.ed["zoom"]


static func input(g, event: InputEvent) -> void:
	var fd: FileDialog = g.get_node_or_null("ImportarPNG")
	if fd != null and fd.visible:
		return
	var sp: Vector2 = g.get_global_mouse_position()
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var d := 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			if PAL.has_point(sp) and g.ed["tab"] == "chao":
				var crow := int(ceil(chao_list(g).size() / 3.0))
				g.ed["chao_scroll"] = clampi(g.ed["chao_scroll"] + d, 0, maxi(0, crow - 5))
			elif PAL.has_point(sp):
				var rows := int(ceil(palette(g).size() / 2.0))
				g.ed["pal_scroll"] = clampi(g.ed["pal_scroll"] + d, 0, maxi(0, rows - 4))
			else:
				var before: Vector2 = world_mouse(g)
				g.ed["zoom"] = clampf(g.ed["zoom"] * (1.0 / 1.12 if d > 0 else 1.12), 0.2, 1.6)
				# zoom em direção ao mouse
				var z: float = g.ed["zoom"]
				g.ed["cam"] = before - (sp - Vector2(480, 300)) / z
			return
		if mb.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and (g.ed["tool"] != "" or g.ed["mat"] != ""):
				g.ed["tool"] = ""
				g.ed["mat"] = ""
				return
			g.ed["pan"] = mb.pressed
			g.ed["last"] = sp
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if not mb.pressed:
				g.ed["drag"] = false
				g.ed["painting"] = false
				return
			left_click(g, sp)
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if g.ed["pan"]:
			g.ed["cam"] -= (sp - g.ed["last"]) / g.ed["zoom"]
			g.ed["last"] = sp
		elif g.ed["painting"] and not g.ed["bucket"] and not over_ui(g, sp):
			paint_at(g, world_mouse(g))
		elif g.ed["drag"] and g.ed["sel"] >= 0:
			var o: Dictionary = g.ed["objs"][g.ed["sel"]]
			var at := rel(g, world_mouse(g) + g.ed["drag_off"])
			if int(o.get("x", 0)) != int(at.x) or int(o.get("y", 0)) != int(at.y):
				o["x"] = int(at.x)
				o["y"] = int(at.y)
				rebuild(g)
		return
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	var ctrl := ke.ctrl_pressed or ke.meta_pressed
	match ke.keycode:
		KEY_ESCAPE:
			if g.ed["mat"] != "":
				g.ed["mat"] = ""
			elif g.ed["tool"] != "":
				g.ed["tool"] = ""
			elif g.ed["sel"] >= 0:
				g.ed["sel"] = -1
			else:
				leave(g)
		KEY_DELETE, KEY_BACKSPACE:
			delete_sel(g)
		KEY_Z:
			if ctrl:
				undo(g)
		KEY_S:
			if ctrl:
				save(g)
		KEY_D:
			if ctrl:
				duplicate_sel(g)
		KEY_M:
			g.ed["mirror"] = not g.ed["mirror"]
			note(g, "Espelho " + ("ligado" if g.ed["mirror"] else "desligado"))
		KEY_G:
			g.ed["snap"] = not g.ed["snap"]
			note(g, "Grade " + ("ligada" if g.ed["snap"] else "desligada"))
		KEY_T:
			test(g)
		KEY_B:
			g.ed["bucket"] = not g.ed["bucket"]
		KEY_1, KEY_2, KEY_3, KEY_5:
			if g.ed["tab"] == "chao":
				g.ed["brush"] = {KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_5: 5}[ke.keycode]
				g.ed["bucket"] = false


static func left_click(g, sp: Vector2) -> void:
	for b in top_buttons(g):
		if b[0].has_point(sp):
			button(g, b[1])
			return
	for i in range(2):
		if tab_rect(i).has_point(sp):
			g.ed["tab"] = ["obj", "chao"][i]
			g.ed["tool"] = ""
			g.ed["mat"] = ""
			g.sfx.play("click", -4.0)
			return
	if import_rect().has_point(sp):
		import_png(g)
		g.sfx.play("click", -4.0)
		return
	if PAL.has_point(sp) and g.ed["tab"] == "chao":
		var lst := chao_list(g)
		for i in range(lst.size()):
			var r := chao_rect(i, g.ed["chao_scroll"])
			if chao_visible(r) and r.has_point(sp):
				g.ed["mat"] = "" if g.ed["mat"] == lst[i] else lst[i]
				g.ed["sel"] = -1
				g.sfx.play("click", -4.0, 1.3)
				return
		for b in chao_buttons(g):
			if b[0].has_point(sp):
				chao_button(g, b[1])
				g.sfx.play("click", -4.0)
				return
		return
	if PAL.has_point(sp):
		var pal := palette(g)
		for i in range(pal.size()):
			var r := pal_rect(i, g.ed["pal_scroll"])
			if r.position.y >= PAL.position.y + 20 and r.end.y + 14 <= import_rect().position.y and r.has_point(sp):
				g.ed["tool"] = "" if g.ed["tool"] == pal[i] else pal[i]
				g.ed["sel"] = -1
				g.sfx.play("click", -4.0, 1.3)
		return
	if g.ed["sel"] >= 0 and PROPS.has_point(sp):
		for b in prop_buttons(g):
			if b[0].has_point(sp):
				prop_click(g, b)
				return
		return
	if sp.y < 50.0:
		return
	var w := world_mouse(g)
	if g.ed["tab"] == "chao" and g.ed["mat"] != "":
		snapshot(g)
		g.ed["painting"] = true
		paint_at(g, w)
		return
	if g.ed["tool"] != "":
		place(g, g.ed["tool"], rel(g, w))
		return
	var i := hit(g, w)
	g.ed["sel"] = i
	if i >= 0:
		snapshot(g)
		g.ed["undo"].pop_back()
		g.ed["undo"].append(state_json(g))
		var o: Dictionary = g.ed["objs"][i]
		g.ed["drag"] = true
		g.ed["drag_off"] = g.CENTER + Vector2(float(o.get("x", 0)), float(o.get("y", 0))) - w
		g.sfx.play("click", -8.0, 1.4)


# ---------------------------------------------------------------- desenho
static func draw(g) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var z: float = g.ed["zoom"]
	# grade e área de andar
	g.draw_set_transform(g.CENTER, 0.0, Vector2(1.0, g.RAD.y / g.RAD.x))
	g.draw_arc(Vector2.ZERO, g.RAD.x, 0.0, TAU, 128, Color(0.4, 1.0, 0.6, 0.7), 3.0 / z)
	g.draw_arc(Vector2.ZERO, g.RAD.x * 0.96, 0.0, TAU, 128, Color(0.4, 1.0, 0.6, 0.2), 1.0 / z)
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if g.ed["snap"] and z > 0.35:
		var step := GRID * 5.0
		var col := Color(1, 1, 1, 0.06)
		var nx := int(g.RAD.x / step)
		var ny := int(g.RAD.y / step)
		for i in range(-nx, nx + 1):
			g.draw_line(g.CENTER + Vector2(i * step, -g.RAD.y), g.CENTER + Vector2(i * step, g.RAD.y), col, 1.0 / z)
		for j in range(-ny, ny + 1):
			g.draw_line(g.CENTER + Vector2(-g.RAD.x, j * step), g.CENTER + Vector2(g.RAD.x, j * step), col, 1.0 / z)
	g.draw_line(g.CENTER + Vector2(0, -g.RAD.y), g.CENTER + Vector2(0, g.RAD.y), Color(1, 0.85, 0.4, 0.25 if g.ed["mirror"] else 0.08), 2.0 / z)
	# pontos de nascer
	for s in spawns(g):
		g.draw_set_transform(s, 0.0, Vector2(1.0, 0.45))
		g.draw_circle(Vector2.ZERO, 22.0, Color(0.3, 0.7, 1.0, 0.25))
		g.draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 24, Color(0.4, 0.8, 1.0, 0.8), 2.0)
		g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# objetos (sombras primeiro, depois de trás para frente)
	var idx: Array = range(g.obs_draw.size())
	idx.sort_custom(func(a, b): return (-99999.0 if g.obs_draw[a].get("plano", false) else g.obs_draw[a]["r"].end.y) < (-99999.0 if g.obs_draw[b].get("plano", false) else g.obs_draw[b]["r"].end.y))
	if g.shadow_vp != null:
		g.draw_pix_shadows()
	else:
		for i in idx:
			if not g.obs_draw[i].get("plano", false):
				g.draw_obstacle(g.obs_draw[i], true)
	for i in idx:
		var bad := invalid(g, i)
		var ob: Dictionary = g.obs_draw[i]
		var tint := Color(1, 0.45, 0.45) if bad else Color.WHITE
		if not ob.get("solido", true):
			tint.a = 0.85
		g.draw_obstacle(ob, false, tint)
		var r: Rect2 = ob["r"]
		g.draw_rect(r, Color(1, 0.3, 0.3, 0.8) if bad else (Color(0.6, 1, 0.7, 0.35) if ob.get("solido", true) else Color(0.7, 0.7, 1, 0.3)), false, 1.5 / z)
	var sel: int = g.ed["sel"]
	if sel >= 0 and sel < g.obs_draw.size():
		var pr := pick_rect(g, sel)
		var pulse := 0.6 + 0.4 * sin(t * 6.0)
		g.draw_rect(pr, Color(1, 0.85, 0.3, pulse), false, 2.5 / z)
	# fantasma do item que vai ser colocado
	var sp: Vector2 = g.get_global_mouse_position()
	if g.ed["tool"] != "" and not over_ui(g, sp):
		var at := rel(g, world_mouse(g))
		var o := defaults(g, g.ed["tool"])
		o["x"] = at.x
		o["y"] = at.y
		var ghosts: Array = [o]
		if g.ed["mirror"] and absf(at.x) >= GRID:
			var m: Dictionary = o.duplicate()
			m["x"] = -at.x
			ghosts.append(m)
		for gh in ghosts:
			var l := float(gh["largura"])
			var a := float(gh["profundidade"])
			var gr := Rect2(g.CENTER.x + gh["x"] - l * 0.5, g.CENTER.y + gh["y"] - a * 0.5, l, a)
			var ok: bool = g.ellipse_u(gr.get_center().x, gr.end.y) <= 1.0
			g.draw_obstacle({"r": gr, "tipo": gh["tipo"], "escala": 1.0, "luz": ""}, false, Color(1, 1, 1, 0.55) if ok else Color(1, 0.4, 0.4, 0.55))
			g.draw_rect(gr, Color(1, 1, 1, 0.7) if ok else Color(1, 0.3, 0.3, 0.9), false, 1.5 / z)
	# quadradinhos que o pincel vai pintar
	if g.ed["tab"] == "chao" and g.ed["mat"] != "" and not over_ui(g, sp):
		var cs := CH.cell_size(g)
		var c := CH.cell_at(g, world_mouse(g))
		var n: int = 1 if g.ed["bucket"] else int(g.ed["brush"])
		var r0 := -int((n - 1) / 2)
		var col := Color(1, 0.4, 0.4, 0.9) if g.ed["mat"] == "vazio" else Color(1, 0.9, 0.4, 0.9)
		var at := CH.origin(g) + Vector2(c + Vector2i(r0, r0)) * cs
		g.draw_rect(Rect2(at, Vector2(n, n) * cs), col, false, 2.0 / z)
		if g.ed["mirror"]:
			var mc := Vector2i(g.floor_cols - 1 - c.x - (n - 1) - 2 * r0, c.y)
			g.draw_rect(Rect2(CH.origin(g) + Vector2(mc + Vector2i(r0, r0)) * cs, Vector2(n, n) * cs), Color(col, 0.45), false, 2.0 / z)
	# ---- interface (tela)
	g.draw_set_transform_matrix(g.transform.affine_inverse())
	draw_ui(g, sp)


static func draw_chao_pal(g, sp: Vector2) -> void:
	var lst := chao_list(g)
	for i in range(lst.size()):
		var r := chao_rect(i, g.ed["chao_scroll"])
		if not chao_visible(r):
			continue
		var on: bool = g.ed["mat"] == lst[i]
		g.draw_rect(r.grow(2), GOLD if on else (Color.WHITE if r.has_point(sp) else LINE), false, 2.0 if on else 1.0)
		if lst[i] == "vazio":
			g.draw_rect(r, Color(0.05, 0.05, 0.08))
			g.draw_line(r.position + Vector2(6, 6), r.end - Vector2(6, 6), Color(1, 0.4, 0.4), 2.0)
			g.draw_line(Vector2(r.end.x - 6, r.position.y + 6), Vector2(r.position.x + 6, r.end.y - 6), Color(1, 0.4, 0.4), 2.0)
		else:
			g.draw_texture_rect(CH.icon(g, lst[i]), r, false)
		var label: String = "vazio" if lst[i] == "vazio" else str(lst[i]).replace("_", " ")
		UI.text(g, label, Vector2(r.position.x - 4, r.end.y + 11), 8, Color(0.85, 0.87, 0.95), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 8)
	var rows := int(ceil(lst.size() / 3.0))
	if rows > 5:
		UI.text(g, "role para ver mais", Vector2(PAL.position.x, CHAO_END + 4), 8, Color(0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_CENTER, PAL.size.x)
	UI.text(g, "PINCEL", Vector2(PAL.position.x + 6, 399), 9, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	for b in chao_buttons(g):
		var r: Rect2 = b[0]
		var id: String = b[1]
		var on: bool = (id.begins_with("brush") and not g.ed["bucket"] and int(id.substr(5)) == int(g.ed["brush"])) or (id == "bucket" and g.ed["bucket"]) or (id == "forma" and g.floor_free)
		var hov := r.has_point(sp)
		UI.hov(g, r, hov)   # som de hover
		g.draw_rect(r, Color(0.25, 0.32, 0.75) if on else (Color(0.14, 0.16, 0.26) if hov else Color(0.08, 0.09, 0.15)))
		g.draw_rect(r, Color.WHITE if on or hov else LINE, false, 1.5)
		UI.text(g, b[2], Vector2(r.position.x, r.position.y + 16), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	if g.ed["mat"] == "agua":
		UI.text(g, "água bloqueia a passagem", Vector2(PAL.position.x, 530), 8, Color(0.6, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER, PAL.size.x)


static func draw_ui(g, sp: Vector2) -> void:
	g.draw_rect(Rect2(0, 0, 960, 50), INK)
	g.draw_line(Vector2(0, 50), Vector2(960, 50), GOLD, 2.0)
	UI.text(g, "EDITOR", Vector2(12, 32), 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	for b in top_buttons(g):
		var r: Rect2 = b[0]
		var on: bool = (b[1] == "mirror" and g.ed["mirror"]) or (b[1] == "snap" and g.ed["snap"])
		var hov := r.has_point(sp)
		UI.hov(g, r, hov)   # som de hover
		var main: bool = b[1] in ["save", "test"]
		g.draw_rect(r, Color(0.25, 0.32, 0.75) if on else (Color(0.2, 0.17, 0.08) if main else (Color(0.14, 0.16, 0.26) if hov else Color(0.08, 0.09, 0.15))))
		g.draw_rect(r, GOLD if main else (Color.WHITE if on or hov else LINE), false, 1.5)
		UI.text(g, b[2], Vector2(r.position.x, r.position.y + 20), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	# nome do mapa entre < e >
	var nm: String = g.ed["map"] + (" *" if g.ed["dirty"] else "")
	var bs: Array = top_buttons(g)
	var nx: float = bs[0][0].end.x + 2.0
	UI.text(g, nm, Vector2(nx, 26), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 114.0, true)
	UI.text(g, str(g.map_info.get("nome", "")), Vector2(nx, 40), 9, Color(0.7, 0.72, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 114.0)
	var sx: float = bs[3][0].position.x
	UI.text(g, "TAMANHO %.1fx" % g.map_scale, Vector2(sx - 72, 31), 10, Color(0.8, 0.82, 0.92), HORIZONTAL_ALIGNMENT_LEFT, 72.0)
	# paleta
	g.draw_rect(PAL, INK)
	g.draw_rect(PAL, LINE, false, 1.5)
	for i in range(2):
		var tr := tab_rect(i)
		var on_tab: bool = g.ed["tab"] == ["obj", "chao"][i]
		g.draw_rect(tr, Color(0.25, 0.32, 0.75) if on_tab else (Color(0.14, 0.16, 0.26) if tr.has_point(sp) else Color(0.08, 0.09, 0.15)))
		g.draw_rect(tr, Color.WHITE if on_tab else LINE, false, 1.5)
		UI.text(g, ["OBJETOS", "CHÃO"][i], Vector2(tr.position.x, tr.position.y + 16), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, true)
	if g.ed["tab"] == "chao":
		draw_chao_pal(g, sp)
	var pal := palette(g) if g.ed["tab"] == "obj" else []
	for i in range(pal.size()):
		var r := pal_rect(i, g.ed["pal_scroll"])
		if r.position.y < PAL.position.y + 20 or r.end.y + 14 > import_rect().position.y:
			continue
		var on: bool = g.ed["tool"] == pal[i]
		g.draw_rect(r, Color(0.2, 0.17, 0.08) if on else Color(0.1, 0.11, 0.17))
		g.draw_rect(r, GOLD if on else (Color.WHITE if r.has_point(sp) else LINE), false, 2.0 if on else 1.0)
		var tex: Texture2D = g.obstacle_tex(pal[i])
		if tex != null:
			var ts := tex.get_size()
			var k := minf((TILE - 10) / ts.x, (TILE - 10) / ts.y)
			var sz := ts * k
			g.draw_texture_rect(tex, Rect2(r.get_center() - sz * 0.5, sz), false)
		UI.text(g, pal[i].replace("_", " "), Vector2(r.position.x - 4, r.end.y + 12), 9, Color(0.85, 0.87, 0.95), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 8)
	var ir := import_rect()
	var ih := ir.has_point(sp)
	g.draw_rect(ir, Color(0.2, 0.17, 0.08) if ih else Color(0.12, 0.1, 0.05))
	g.draw_rect(ir, GOLD, false, 1.5)
	UI.text(g, "+ IMPORTAR PNG", Vector2(ir.position.x, ir.position.y + 18), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, ir.size.x, true)
	UI.text(g, "vai para assets/chao/" if g.ed["tab"] == "chao" else "vai para assets/props/", Vector2(PAL.position.x, PAL.end.y - 7), 8, Color(0.6, 0.62, 0.75), HORIZONTAL_ALIGNMENT_CENTER, PAL.size.x)
	# propriedades do selecionado
	var sel: int = g.ed["sel"]
	if sel >= 0 and sel < g.ed["objs"].size():
		var o: Dictionary = g.ed["objs"][sel]
		g.draw_rect(PROPS, INK)
		g.draw_rect(PROPS, GOLD, false, 1.5)
		var x := PROPS.position.x + 12
		UI.text(g, str(o.get("tipo", "")).replace("_", " ").to_upper(), Vector2(x, PROPS.position.y + 24), 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 176.0, true)
		UI.text(g, "x %d   y %d" % [int(o.get("x", 0)), int(o.get("y", 0))], Vector2(x, PROPS.position.y + 46), 11, Color(0.85, 0.87, 0.95))
		if invalid(g, sel):
			UI.text(g, "fora da área ou em cima de um nascer", Vector2(x, PROPS.position.y + 64), 9, Color(1, 0.5, 0.45), HORIZONTAL_ALIGNMENT_LEFT, 180.0)
		var vals := {"largura": str(int(o.get("largura", 40))), "profundidade": str(int(o.get("profundidade", 30))), "escala": "%.2f" % float(o.get("escala", 1.0))}
		var info: Dictionary = g.PROP_INFO.get(o.get("tipo", ""), {})
		var solid := bool(o.get("solido", info.get("solido", true)))
		var luz := str(o.get("luz", info.get("luz", "")))
		if not o.has("luz") and str(o.get("material", "")) != "" and luz != "":
			luz = g.MAT_LUZ.get(o["material"], luz)
		for b in prop_buttons(g):
			var r: Rect2 = b[0]
			var hov := r.has_point(sp)
			UI.hov(g, r, hov)   # som de hover
			if b[1] in ["dec", "inc"]:
				if b[1] == "dec":
					UI.text(g, b[2], Vector2(x, r.position.y + 15), 11, Color(0.8, 0.82, 0.92))
					UI.text(g, vals[b[2]], Vector2(r.end.x, r.position.y + 15), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 36.0, true)
				g.draw_rect(r, Color(0.14, 0.16, 0.26) if hov else Color(0.08, 0.09, 0.15))
				g.draw_rect(r, LINE, false, 1.0)
				UI.text(g, "-" if b[1] == "dec" else "+", Vector2(r.position.x, r.position.y + 15), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
				continue
			var mats: Array = g.MAT_SETS.get(g.PROP_MAT.get(o.get("tipo", ""), ""), [])
			var label: String = {"solido": "SÓLIDO" if solid else "ENFEITE", "luz": "LUZ: " + (luz.to_upper() if luz != "" else "NÃO"),
				"material": ("MATERIAL: " + str(o.get("material", mats[0])).to_upper()) if not mats.is_empty() else "SEM MATERIAIS",
				"espelhar": "ESPELHAR", "duplicar": "DUPLICAR", "apagar": "APAGAR (DEL)"}[b[1]]
			var bc := Color(0.08, 0.09, 0.15)
			if b[1] == "apagar":
				bc = Color(0.35, 0.08, 0.08) if hov else Color(0.2, 0.06, 0.06)
			elif b[1] == "luz" and luz != "":
				var lc: Color = g.LIGHT_COLS.get(luz, Color.WHITE)
				bc = Color(lc.r * 0.35, lc.g * 0.35, lc.b * 0.35)
			elif b[1] == "solido" and solid:
				bc = Color(0.1, 0.25, 0.14)
			elif hov:
				bc = Color(0.14, 0.16, 0.26)
			g.draw_rect(r, bc)
			g.draw_rect(r, Color.WHITE if hov else LINE, false, 1.0)
			UI.text(g, label, Vector2(r.position.x, r.position.y + 16), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	# ajuda e mensagens
	var help := "Clique no item e no chão para colocar · Clique e arraste para mover · Botão direito/WASD: câmera · Rodinha: zoom · DEL apaga · CTRL+Z desfaz · T testa"
	if g.ed["tab"] == "chao":
		help = "Escolha um material e pinte arrastando · VAZIO apaga · 1 2 3 5: pincel · B: balde · ESPELHO pinta dos dois lados · Botão direito/WASD: câmera · CTRL+Z desfaz"
	g.draw_rect(Rect2(168, 576, 784, 20), Color(0.05, 0.06, 0.1, 0.8))
	UI.text(g, help, Vector2(172, 590), 9, Color(0.8, 0.82, 0.92), HORIZONTAL_ALIGNMENT_LEFT, 780.0)
	UI.text(g, "%d objetos · %d luzes" % [g.ed["objs"].size(), g.map_lights.size()], Vector2(752, 566), 10, Color(0.8, 0.82, 0.92), HORIZONTAL_ALIGNMENT_RIGHT, 200.0, true)
	if g.ed["msg_t"] > 0.0:
		var a := minf(1.0, g.ed["msg_t"] * 2.0)
		g.draw_rect(Rect2(280, 62, 400, 28), Color(0.05, 0.06, 0.1, 0.85 * a))
		UI.text(g, g.ed["msg"], Vector2(280, 81), 12, Color(1, 0.9, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER, 400.0, true)
