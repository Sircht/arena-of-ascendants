extends RefCounted
# CHÃO DO MAPA: uma grade de quadradinhos pintados com materiais (mato, pedra, terra, areia, água...).
#
# Cada mapa pode ter um "chao" no JSON:
#   "forma": "ilha"   -> usa a ilha desenhada de sempre; o chão pintado fica por cima (enfeite, e a água bloqueia)
#   "forma": "livre"  -> a ilha pronta some: só dá para andar onde tem chão pintado (e as beiradas viram penhasco)
#   "materiais": lista de nomes, "grade": linhas de texto ('.' = vazio, 'a' = 1º material, 'b' = 2º...)
#
# Materiais prontos são desenhados aqui mesmo (pixel art gerada). Qualquer PNG em assets/chao/ vira um
# material novo com o nome do arquivo (o editor tem o botão + IMPORTAR PNG para isso).

const COLS := 56
const ROWS := 22
const PX := 32                 # pixels de cada quadradinho na textura do chão
const CELL := 32.0             # tamanho no mundo em escala 1
const CLIFF := 3               # quantos quadradinhos o penhasco desce
const DIR := "res://assets/chao"
const BUILTIN := ["mato", "mato_florido", "terra", "pedra", "piso_runico", "areia", "neve", "agua"]
const BLOCKS := ["agua"]       # materiais onde não dá para andar
const VARIANTS := 4


# ---------------------------------------------------------------- materiais
static func materials(g) -> Array:
	var out: Array = BUILTIN.duplicate()
	var extra: Array = g.mat_png.keys()
	extra.sort()
	for n in extra:
		if not out.has(n):
			out.append(n)
	return out


static func load_pngs(g) -> void:
	g.mat_png = {}
	var abs_dir := ProjectSettings.globalize_path(DIR)
	var d := DirAccess.open(abs_dir)
	if d == null:
		return
	for f in d.get_files():
		if not f.to_lower().ends_with(".png"):
			continue
		var img := Image.load_from_file(abs_dir.path_join(f))
		if img == null or img.is_empty():
			continue
		img.convert(Image.FORMAT_RGBA8)
		var n := f.get_basename()
		# PNG pequeno = um quadradinho; PNG grande = textura que se repete pelo chão (cada quadradinho pega um pedaço)
		var tw := clampi(roundi(img.get_width() / float(PX)), 1, 8) * PX
		var th := clampi(roundi(img.get_height() / float(PX)), 1, 8) * PX
		if img.get_width() != tw or img.get_height() != th:
			var exact: bool = (tw % img.get_width() == 0 and th % img.get_height() == 0) or (img.get_width() % tw == 0 and img.get_height() % th == 0)
			img.resize(tw, th, Image.INTERPOLATE_NEAREST if exact else Image.INTERPOLATE_LANCZOS)
		g.mat_png[n] = img
		for k in g.mat_cache.keys():
			if str(k).begins_with(n + "#") or str(k) == "icon:" + n:
				g.mat_cache.erase(k)


static func tile(g, name: String, v: int) -> Image:
	var k := "%s#%d" % [name, v]
	if not g.mat_cache.has(k):
		if g.mat_png.has(name):
			var img: Image = g.mat_png[name]
			g.mat_cache[k] = img.get_region(Rect2i(0, 0, PX, PX)) if img.get_width() > PX or img.get_height() > PX else img
		else:
			g.mat_cache[k] = gen_tile(name, v)
	return g.mat_cache[k]


# o quadradinho (x, y) da grade: materiais prontos sorteiam uma variação, PNG grande repete a textura
static func tile_at(g, name: String, x: int, y: int) -> Image:
	if g.mat_png.has(name):
		var img: Image = g.mat_png[name]
		var nx := img.get_width() / PX
		var ny := img.get_height() / PX
		if nx > 1 or ny > 1:
			var k := "%s#%d_%d" % [name, x % nx, y % ny]
			if not g.mat_cache.has(k):
				g.mat_cache[k] = img.get_region(Rect2i((x % nx) * PX, (y % ny) * PX, PX, PX))
			return g.mat_cache[k]
	return tile(g, name, vh(x, y) % VARIANTS)


static func icon(g, name: String) -> Texture2D:
	var k := "icon:" + name
	if not g.mat_cache.has(k):
		g.mat_cache[k] = ImageTexture.create_from_image(tile(g, name, 0))
	return g.mat_cache[k]


static func pal_color(name: String) -> Array:
	# [base, escuro, claro]
	match name:
		"mato":
			return [Color(0.36, 0.62, 0.27), Color(0.26, 0.49, 0.22), Color(0.52, 0.76, 0.33)]
		"mato_florido":
			return [Color(0.38, 0.64, 0.28), Color(0.27, 0.5, 0.22), Color(0.54, 0.78, 0.35)]
		"terra":
			return [Color(0.55, 0.38, 0.24), Color(0.42, 0.28, 0.18), Color(0.66, 0.48, 0.31)]
		"pedra":
			return [Color(0.55, 0.56, 0.6), Color(0.3, 0.3, 0.36), Color(0.7, 0.71, 0.75)]
		"piso_runico":
			return [Color(0.5, 0.53, 0.62), Color(0.32, 0.34, 0.44), Color(0.64, 0.67, 0.76)]
		"areia":
			return [Color(0.87, 0.77, 0.52), Color(0.76, 0.64, 0.42), Color(0.95, 0.88, 0.66)]
		"neve":
			return [Color(0.9, 0.94, 1.0), Color(0.74, 0.8, 0.92), Color(1, 1, 1)]
		"agua":
			return [Color(0.2, 0.48, 0.78), Color(0.14, 0.36, 0.64), Color(0.5, 0.78, 0.96)]
	return [Color(0.5, 0.5, 0.5), Color(0.35, 0.35, 0.35), Color(0.65, 0.65, 0.65)]


# pixel art 16x16 gerada, aumentada para 32x32 (mesmo "tamanho de pixel" dos personagens)
static func gen_tile(name: String, v: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name) + v * 7919
	var c: Array = pal_color(name)
	var base: Color = c[0]
	var dk: Color = c[1]
	var lt: Color = c[2]
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var n := rng.randf()
			var col := base
			if n < 0.18:
				col = base.lerp(dk, 0.5)
			elif n > 0.9:
				col = base.lerp(lt, 0.5)
			img.set_pixel(x, y, col)
	match name:
		"mato", "mato_florido":
			for i in range(14):
				var x := rng.randi_range(0, 15)
				var y := rng.randi_range(1, 15)
				img.set_pixel(x, y, dk)
				img.set_pixel(x, y - 1, lt)
			if name == "mato_florido":
				var fl := [Color(1, 0.95, 0.6), Color(1, 0.6, 0.75), Color(0.95, 0.95, 1), Color(0.7, 0.75, 1)]
				for i in range(3):
					var x := rng.randi_range(1, 14)
					var y := rng.randi_range(1, 14)
					var fc: Color = fl[rng.randi_range(0, fl.size() - 1)]
					img.set_pixel(x, y, fc)
					img.set_pixel(x, y + 1, dk)
		"terra":
			for i in range(5):
				var x := rng.randi_range(0, 14)
				var y := rng.randi_range(0, 14)
				img.set_pixel(x, y, lt)
				img.set_pixel(x + 1, y + 1, dk)
		"pedra":
			# calçamento: pedras arredondadas com rejunte escuro
			img.fill(dk)
			var rows := [[0, 5], [5, 11], [11, 16]]
			for r in range(rows.size()):
				var y0: int = rows[r][0]
				var y1: int = rows[r][1]
				var x := -rng.randi_range(0, 4)
				while x < 16:
					var w := rng.randi_range(4, 7)
					var sc := base.lerp(lt if rng.randf() < 0.5 else dk, rng.randf_range(0.0, 0.35))
					for yy in range(y0, y1 - 1):
						for xx in range(maxi(0, x), mini(16, x + w - 1)):
							var corner := (yy == y0 or yy == y1 - 2) and (xx == x or xx == x + w - 2)
							if not corner:
								img.set_pixel(xx, yy, sc.lerp(lt, 0.3) if yy == y0 else sc)
					x += w
		"piso_runico":
			img.fill(dk)
			for sy in range(2):
				for sx in range(2):
					var sc := base.lerp(lt, rng.randf_range(0.0, 0.25))
					for yy in range(sy * 8, sy * 8 + 7):
						for xx in range(sx * 8, sx * 8 + 7):
							img.set_pixel(xx, yy, sc if rng.randf() > 0.12 else sc.lerp(dk, 0.4))
					for xx in range(sx * 8, sx * 8 + 7):
						img.set_pixel(xx, sy * 8, sc.lerp(lt, 0.5))
			if v == 0:
				# runa azul num dos ladrilhos
				var rc := Color(0.45, 0.8, 1.0)
				for p in [Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4), Vector2i(2, 3), Vector2i(4, 3), Vector2i(2, 5), Vector2i(4, 1)]:
					img.set_pixel(p.x, p.y, rc)
		"areia":
			for i in range(3):
				var y := rng.randi_range(2, 13)
				var x0 := rng.randi_range(0, 8)
				for xx in range(x0, mini(16, x0 + rng.randi_range(4, 7))):
					img.set_pixel(xx, y, lt)
					img.set_pixel(xx, y + 1, dk.lerp(base, 0.5))
		"neve":
			for i in range(6):
				img.set_pixel(rng.randi_range(0, 15), rng.randi_range(0, 15), Color(0.8, 0.88, 1.0))
		"agua":
			for i in range(4):
				var y := rng.randi_range(1, 14)
				var x0 := rng.randi_range(0, 10)
				for xx in range(x0, mini(16, x0 + rng.randi_range(3, 5))):
					img.set_pixel(xx, y, lt)
	img.resize(PX, PX, Image.INTERPOLATE_NEAREST)
	return img


# penhasco embaixo da beirada (32 x CLIFF*32), com o fundo recortado em pontas
static func cliff_tile(g, v: int) -> Image:
	var k := "cliff#%d" % v
	if g.mat_cache.has(k):
		return g.mat_cache[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + v * 131
	var h := CLIFF * 16
	var img := Image.create_empty(16, h, false, Image.FORMAT_RGBA8)
	var bottom := []
	for x in range(16):
		bottom.append(int(h * 0.55) + int(rng.randf() * h * 0.35) - (abs(x - 8) / 3))
	for x in range(16):
		var b: int = clampi(int((bottom[maxi(0, x - 1)] + bottom[x] + bottom[mini(15, x + 1)]) / 3.0), 10, h - 1)
		for y in range(b):
			var t := float(y) / float(h)
			var col := Color(0.42, 0.34, 0.3).lerp(Color(0.16, 0.15, 0.24), t)
			if y < 3:
				col = Color(0.3, 0.22, 0.16)
			elif (y + int(x / 5) * 2) % 7 == 0:
				col = col.darkened(0.25)
			elif rng.randf() < 0.12:
				col = col.lightened(0.12)
			if x == 0 or x == 15:
				col = col.darkened(0.08)
			if y >= b - 2:
				col = col.darkened(0.3)
			img.set_pixel(x, y, col)
	img.resize(PX, CLIFF * PX, Image.INTERPOLATE_NEAREST)
	g.mat_cache[k] = img
	return img


# ---------------------------------------------------------------- grade
static func clear(g) -> void:
	g.floor_cols = COLS
	g.floor_rows = ROWS
	g.floor_cells = PackedByteArray()
	g.floor_cells.resize(COLS * ROWS)
	g.floor_mats = []
	g.floor_free = false
	g.floor_on = false
	g.floor_img = null
	g.floor_tex = null


static func is_empty(g) -> bool:
	for i in g.floor_cells:
		if i != 0:
			return false
	return true


static func cell_size(g) -> float:
	return CELL * g.map_scale


static func origin(g) -> Vector2:
	return g.CENTER - Vector2(g.floor_cols, g.floor_rows) * cell_size(g) * 0.5


static func cell_at(g, p: Vector2) -> Vector2i:
	var q: Vector2 = (p - origin(g)) / cell_size(g)
	return Vector2i(floori(q.x), floori(q.y))


static func inside(g, c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < g.floor_cols and c.y < g.floor_rows


static func get_mat(g, c: Vector2i) -> String:
	if not inside(g, c):
		return ""
	var i: int = g.floor_cells[c.y * g.floor_cols + c.x]
	return "" if i == 0 or i > g.floor_mats.size() else str(g.floor_mats[i - 1])


static func mat_index(g, name: String) -> int:
	if name == "":
		return 0
	var i: int = g.floor_mats.find(name)
	if i < 0:
		g.floor_mats.append(name)
		i = g.floor_mats.size() - 1
	return i + 1


static func cell_center(g, c: Vector2i) -> Vector2:
	return origin(g) + (Vector2(c) + Vector2(0.5, 0.5)) * cell_size(g)


# tem chão (qualquer material, água inclusive) neste ponto?
static func has_floor(g, x: float, y: float) -> bool:
	return get_mat(g, cell_at(g, Vector2(x, y))) != ""


# dá para pisar aqui? (forma livre: só no chão pintado; nos dois modos a água bloqueia)
static func walk_ok(g, x: float, y: float) -> bool:
	var m := get_mat(g, cell_at(g, Vector2(x, y)))
	if g.floor_free and m == "":
		return false
	return not BLOCKS.has(m)


static func nearest_walkable(g, p: Vector2) -> Vector2:
	if walk_ok(g, p.x, p.y):
		return p
	var c := cell_at(g, p)
	for r in range(1, maxi(g.floor_cols, g.floor_rows)):
		var best := Vector2.INF
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var q := cell_center(g, c + Vector2i(dx, dy))
				if inside(g, c + Vector2i(dx, dy)) and walk_ok(g, q.x, q.y) and (best == Vector2.INF or q.distance_to(p) < best.distance_to(p)):
					best = q
		if best != Vector2.INF:
			return best
	return g.CENTER


# ---------------------------------------------------------------- JSON
static func load_from(g, info: Dictionary) -> void:
	clear(g)
	var ch = info.get("chao", null)
	if typeof(ch) != TYPE_DICTIONARY:
		return
	g.floor_free = str(ch.get("forma", "ilha")) == "livre"
	var mats: Array = ch.get("materiais", [])
	var rows: Array = ch.get("grade", [])
	if rows.size() > 0:
		g.floor_rows = rows.size()
		g.floor_cols = str(rows[0]).length()
		g.floor_cells = PackedByteArray()
		g.floor_cells.resize(g.floor_cols * g.floor_rows)
	for m in mats:
		g.floor_mats.append(str(m))
	for y in range(rows.size()):
		var s := str(rows[y])
		for x in range(mini(s.length(), g.floor_cols)):
			var ch_code := s.unicode_at(x)
			if ch_code >= 97 and ch_code - 96 <= g.floor_mats.size():
				g.floor_cells[y * g.floor_cols + x] = ch_code - 96
	g.floor_on = true
	after_scale(g)
	bake(g)


static func to_json(g):
	if not g.floor_on:
		return null
	# só guarda os materiais que estão em uso
	var used: Array = []
	for i in g.floor_cells:
		if i > 0 and not used.has(int(i)):
			used.append(int(i))
	if used.is_empty() and not g.floor_free:
		return null
	used.sort()
	var names: Array = []
	for i in used:
		names.append(g.floor_mats[i - 1])
	var rows: Array = []
	for y in range(g.floor_rows):
		var s := ""
		for x in range(g.floor_cols):
			var i: int = g.floor_cells[y * g.floor_cols + x]
			s += "." if i == 0 else String.chr(97 + used.find(i))
		rows.append(s)
	return {"forma": "livre" if g.floor_free else "ilha", "materiais": names, "grade": rows}


# na forma livre as luzes da ilha pronta (cristais e símbolo) não existem
static func after_scale(g) -> void:
	if g.floor_on and g.floor_free:
		g.map_lights.clear()


# ---------------------------------------------------------------- pintar
static func ensure(g) -> void:
	if not g.floor_on:
		var free: bool = g.floor_free
		clear(g)
		g.floor_free = free
		g.floor_on = true


static func paint(g, c: Vector2i, name: String, size: int, mirror: bool) -> bool:
	ensure(g)
	var idx := mat_index(g, name)
	var changed := false
	var cells: Array = []
	var r0 := -int((size - 1) / 2)
	for dy in range(size):
		for dx in range(size):
			cells.append(c + Vector2i(r0 + dx, r0 + dy))
	if mirror:
		var more: Array = []
		for q in cells:
			more.append(Vector2i(g.floor_cols - 1 - q.x, q.y))
		cells.append_array(more)
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-1, -1)
	for q in cells:
		if not inside(g, q):
			continue
		var k: int = q.y * g.floor_cols + q.x
		if g.floor_cells[k] != idx:
			g.floor_cells[k] = idx
			changed = true
			lo = Vector2i(mini(lo.x, q.x), mini(lo.y, q.y))
			hi = Vector2i(maxi(hi.x, q.x), maxi(hi.y, q.y))
	if changed:
		bake_region(g, lo, hi)
	return changed


# balde: pinta todos os quadradinhos ligados que têm o mesmo material
static func fill(g, c: Vector2i, name: String, mirror: bool) -> bool:
	ensure(g)
	if not inside(g, c):
		return false
	var idx := mat_index(g, name)
	var from: int = g.floor_cells[c.y * g.floor_cols + c.x]
	if from == idx:
		return false
	var todo: Array = [c]
	if mirror:
		todo.append(Vector2i(g.floor_cols - 1 - c.x, c.y))
	var n := 0
	while not todo.is_empty() and n < 20000:
		n += 1
		var q: Vector2i = todo.pop_back()
		if not inside(g, q):
			continue
		var k: int = q.y * g.floor_cols + q.x
		if g.floor_cells[k] != from:
			continue
		g.floor_cells[k] = idx
		todo.append(q + Vector2i(1, 0))
		todo.append(q + Vector2i(-1, 0))
		todo.append(q + Vector2i(0, 1))
		todo.append(q + Vector2i(0, -1))
	bake(g)
	return true


# enche a elipse de andar (a mesma da ilha pronta) com um material: bom ponto de partida para a forma livre
static func fill_ellipse(g, name: String) -> void:
	ensure(g)
	var idx := mat_index(g, name)
	for y in range(g.floor_rows):
		for x in range(g.floor_cols):
			var p := cell_center(g, Vector2i(x, y))
			var u := Vector2((p.x - g.CENTER.x) / g.RAD.x, (p.y - g.CENTER.y) / g.RAD.y).length()
			if u <= 1.0:
				g.floor_cells[y * g.floor_cols + x] = idx
	bake(g)


# ---------------------------------------------------------------- textura
static func bake(g) -> void:
	if not g.floor_on:
		g.floor_img = null
		g.floor_tex = null
		return
	g.floor_img = Image.create_empty(g.floor_cols * PX, (g.floor_rows + CLIFF) * PX, false, Image.FORMAT_RGBA8)
	bake_region(g, Vector2i(0, 0), Vector2i(g.floor_cols - 1, g.floor_rows - 1), false)
	g.floor_tex = ImageTexture.create_from_image(g.floor_img)


static func vh(x: int, y: int) -> int:
	return absi(hash(Vector2i(x, y)))


static func bake_region(g, lo: Vector2i, hi: Vector2i, upload: bool = true) -> void:
	if g.floor_img == null:
		bake(g)
		return
	var img: Image = g.floor_img
	# a mistura das bordas olha os vizinhos, e o penhasco desce CLIFF quadradinhos
	var c0 := maxi(0, lo.x - 1)
	var c1 := mini(g.floor_cols - 1, hi.x + 1)
	var r0 := maxi(0, lo.y - 1)
	var r1 := mini(g.floor_rows + CLIFF - 1, hi.y + 1 + CLIFF)
	var clip := Rect2i(c0 * PX, r0 * PX, (c1 - c0 + 1) * PX, (r1 - r0 + 1) * PX)
	img.fill_rect(clip, Color(0, 0, 0, 0))
	# 1) penhascos (só na forma livre), de quadradinhos acima que podem descer até aqui
	if g.floor_free:
		for y in range(maxi(0, r0 - CLIFF), mini(g.floor_rows - 1, r1) + 1):
			for x in range(c0, c1 + 1):
				if get_mat(g, Vector2i(x, y)) == "" or get_mat(g, Vector2i(x, y + 1)) != "":
					continue
				var ct := cliff_tile(g, vh(x, y) % VARIANTS)
				var dst := Vector2i(x * PX, (y + 1) * PX)
				var src := Rect2i(0, 0, PX, CLIFF * PX)
				# recorta para não pisar fora da região redesenhada
				var top := maxi(dst.y, clip.position.y)
				var bot := mini(dst.y + src.size.y, clip.end.y)
				if bot <= top:
					continue
				img.blend_rect(ct, Rect2i(0, top - dst.y, PX, bot - top), Vector2i(dst.x, top))
	# 2) quadradinhos de chão
	for y in range(r0, mini(g.floor_rows - 1, r1) + 1):
		for x in range(c0, c1 + 1):
			var m := get_mat(g, Vector2i(x, y))
			if m == "":
				continue
			var t := tile_at(g, m, x, y)
			img.blit_rect(t, Rect2i(0, 0, PX, PX), Vector2i(x * PX, y * PX))
	# 3) bordas: mistura entre materiais, contorno na beirada e grama caindo no penhasco
	for y in range(r0, mini(g.floor_rows - 1, r1) + 1):
		for x in range(c0, c1 + 1):
			var m := get_mat(g, Vector2i(x, y))
			if m == "":
				continue
			edges(g, img, x, y, m)
	if upload and g.floor_tex != null:
		g.floor_tex.update(img)


static func edges(g, img: Image, x: int, y: int, m: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = vh(x, y) + 17
	var px := x * PX
	var py := y * PX
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var cols: Array = pal_color(m)
	for d in dirs:
		var n := get_mat(g, Vector2i(x, y) + d)
		if n == m:
			continue
		if n == "":
			if g.floor_free:
				# contorno escuro na beirada da ilha
				var dark := Color(0.12, 0.1, 0.14)
				match dirs.find(d):
					0:
						img.fill_rect(Rect2i(px + PX - 2, py, 2, PX), dark)
					1:
						img.fill_rect(Rect2i(px, py, 2, PX), dark)
					3:
						img.fill_rect(Rect2i(px, py, PX, 2), dark)
					2:
						img.fill_rect(Rect2i(px, py + PX - 2, PX, 2), (cols[1] as Color).darkened(0.3))
						# pontinhas do material caindo por cima do penhasco
						if py + PX + 6 <= img.get_height():
							for i in range(3):
								var dx := rng.randi_range(0, PX - 4)
								img.fill_rect(Rect2i(px + dx, py + PX, 2, rng.randi_range(2, 6)), cols[1])
			else:
				# por cima da ilha pronta: borda irregular para não ficar quadrado
				for i in range(16):
					var a := rng.randi_range(0, PX / 2 - 1) * 2
					var b := int(pow(rng.randf(), 1.8) * 8.0) / 2 * 2
					var r := Rect2i()
					match dirs.find(d):
						0:
							r = Rect2i(px + PX - 2 - b, py + a, 2, 2)
						1:
							r = Rect2i(px + b, py + a, 2, 2)
						2:
							r = Rect2i(px + a, py + PX - 2 - b, 2, 2)
						_:
							r = Rect2i(px + a, py + b, 2, 2)
					img.fill_rect(r, Color(0, 0, 0, 0))
			continue
		# outro material: pega uns pixels do vizinho para a troca ficar suave
		var nt := tile_at(g, n, x + d.x, y + d.y)
		for i in range(10):
			var a := rng.randi_range(0, PX / 2 - 1) * 2
			var b := int(pow(rng.randf(), 1.6) * 6.0) / 2 * 2
			var p := Vector2i()
			match dirs.find(d):
				0:
					p = Vector2i(PX - 2 - b, a)
				1:
					p = Vector2i(b, a)
				2:
					p = Vector2i(a, PX - 2 - b)
				_:
					p = Vector2i(a, b)
			img.blit_rect(nt, Rect2i(p, Vector2i(2, 2)), Vector2i(px, py) + p)
		if n == "agua" or m == "agua":
			# espuma clarinha na margem
			if m != "agua":
				continue
			var foam := Color(0.75, 0.9, 1.0, 1.0)
			match dirs.find(d):
				0:
					img.fill_rect(Rect2i(px + PX - 2, py, 2, PX), foam)
				1:
					img.fill_rect(Rect2i(px, py, 2, PX), foam)
				2:
					img.fill_rect(Rect2i(px, py + PX - 2, PX, 2), foam)
				_:
					img.fill_rect(Rect2i(px, py, PX, 2), foam)


# ---------------------------------------------------------------- desenho no jogo
static func draw(g, cv: CanvasItem) -> void:
	if not g.floor_on or g.floor_tex == null:
		return
	var s := cell_size(g)
	var o := origin(g)
	cv.draw_texture_rect(g.floor_tex, Rect2(o, Vector2(g.floor_cols, g.floor_rows + CLIFF) * s), false)
	# brilho andando na água
	var t: float = Time.get_ticks_msec() / 1000.0
	var w := s / PX
	var ai: int = g.floor_mats.find("agua") + 1
	if ai <= 0:
		return
	for k in range(g.floor_cells.size()):
		if g.floor_cells[k] != ai:
			continue
		var x: int = k % g.floor_cols
		var y: int = int(k / g.floor_cols)
		var ph := float(vh(x, y) % 100) / 100.0
		var u := fposmod(t * 0.35 + ph, 1.0)
		var a := sin(u * PI) * 0.5
		var p := o + Vector2(x, y) * s + Vector2(fposmod(ph * 97.0, 20.0) + u * 8.0, fposmod(ph * 53.0, 24.0) + 4.0) * w
		cv.draw_rect(Rect2(p, Vector2(6, 2) * w), Color(0.85, 0.95, 1.0, a))
