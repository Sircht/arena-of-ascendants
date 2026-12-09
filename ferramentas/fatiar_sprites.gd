extends SceneTree
# Fatiador de sprites SEM IA: pega uma folha (sprite sheet) gerada no ChatGPT / Leonardo,
# corta em quadros, apaga o fundo, alinha todos pelo mesmo recorte e salva em assets/<classe>/<nome>.png.
# Uso fácil: arraste a imagem em cima de ferramentas\fatiar_sprites.bat
# Linha de comando:
#   godot --headless --path . --script res://ferramentas/fatiar_sprites.gd -- --img C:\folha.png --colunas 4 --linhas 2
#         --classe war --nomes idle,run1,run2,run3,run4,atk1,atk2,atk3 [--fundo auto|nenhum|#ffffff] [--tolerancia 0.12]

var o := {"img": "", "colunas": "4", "linhas": "1", "classe": "novo", "nomes": "", "fundo": "auto", "tolerancia": "0.12", "margem": "2"}


func _initialize() -> void:
	var ua := OS.get_cmdline_user_args()
	var i := 0
	while i < ua.size():
		if ua[i].begins_with("--") and i + 1 < ua.size():
			o[ua[i].substr(2)] = ua[i + 1]
			i += 1
		i += 1
	var err := run()
	if err != "":
		print("ERRO: ", err)
	quit(0 if err == "" else 1)


func color_dist(a: Color, b: Color) -> float:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))


func run() -> String:
	var path: String = o["img"]
	if path == "" or not FileAccess.file_exists(path):
		return "imagem não encontrada: '%s'" % path
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return "não consegui abrir a imagem"
	img.convert(Image.FORMAT_RGBA8)
	var cols := maxi(1, int(o["colunas"]))
	var rows := maxi(1, int(o["linhas"]))
	var cw := img.get_width() / cols
	var ch := img.get_height() / rows
	var tol := float(o["tolerancia"])
	var names: PackedStringArray = o["nomes"].split(",", false) if o["nomes"] != "" else PackedStringArray()
	var cells: Array = []
	for r in range(rows):
		for c in range(cols):
			cells.append(img.get_region(Rect2i(c * cw, r * ch, cw, ch)))
	# fundo: cor dos cantos (ou a informada), apagada por "balde de tinta" a partir das bordas
	for cell in cells:
		var bg := Color(0, 0, 0, 0)
		var key := true
		if o["fundo"] == "nenhum":
			key = false
		elif o["fundo"] == "auto":
			var corners := [cell.get_pixel(0, 0), cell.get_pixel(cw - 1, 0), cell.get_pixel(0, ch - 1), cell.get_pixel(cw - 1, ch - 1)]
			if corners[0].a < 0.1:
				key = false
			bg = corners[0]
		else:
			bg = Color.html(o["fundo"])
		if key:
			flood_clear(cell, bg, tol)
	# recorte comum: a menor caixa que contém o personagem em TODOS os quadros (mantém o alinhamento dos pés)
	var x0 := cw
	var y0 := ch
	var x1 := 0
	var y1 := 0
	for cell in cells:
		var u: Rect2i = cell.get_used_rect()
		if u.size.x == 0:
			continue
		x0 = mini(x0, u.position.x)
		y0 = mini(y0, u.position.y)
		x1 = maxi(x1, u.end.x)
		y1 = maxi(y1, u.end.y)
	if x1 <= x0:
		return "todos os quadros ficaram vazios: aumente --tolerancia ou use --fundo nenhum"
	var m := int(o["margem"])
	var crop := Rect2i(maxi(0, x0 - m), maxi(0, y0 - m), mini(cw, x1 + m) - maxi(0, x0 - m), mini(ch, y1 + m) - maxi(0, y0 - m))
	var out_dir := ProjectSettings.globalize_path("res://assets/%s" % o["classe"])
	DirAccess.make_dir_recursive_absolute(out_dir)
	var saved: Array = []
	for k in range(cells.size()):
		var cell: Image = cells[k]
		if cell.get_used_rect().size.x == 0:
			continue
		var nm: String = names[k] if k < names.size() else "frame%d" % (k + 1)
		var piece := cell.get_region(crop)
		piece.save_png(out_dir + "/" + nm + ".png")
		saved.append(nm)
	print("Salvos %d quadros em %s:" % [saved.size(), out_dir])
	print("  " + ", ".join(saved))
	print("Tamanho de cada quadro: %d x %d px" % [crop.size.x, crop.size.y])
	print("Dica: para o personagem ficar do tamanho certo no jogo, use a altura %d como referência" % crop.size.y)
	print("      (herois/herois.gd -> ALTURA_REF, ex.: \"%s\": %d.0) e abra o Godot para ele importar os PNGs." % [o["classe"], crop.size.y])
	return ""


func flood_clear(cell: Image, bg: Color, tol: float) -> void:
	var w := cell.get_width()
	var h := cell.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array()
	for x in range(w):
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in range(h):
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while stack.size() > 0:
		var p := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if seen[p] == 1:
			continue
		seen[p] = 1
		var x := p % w
		var y := p / w
		var c := cell.get_pixel(x, y)
		var d := color_dist(c, bg)
		if d > tol * 1.6:
			continue
		# borda suave: perto da cor do fundo some de vez, um pouco mais longe fica semitransparente
		if d <= tol:
			cell.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
		else:
			cell.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * clampf((d - tol) / (tol * 0.6), 0.0, 1.0)))
			continue
		if x > 0:
			stack.append(p - 1)
		if x < w - 1:
			stack.append(p + 1)
		if y > 0:
			stack.append(p - w)
		if y < h - 1:
			stack.append(p + w)
