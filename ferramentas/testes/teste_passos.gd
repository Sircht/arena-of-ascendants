extends SceneTree
const Passos = preload("res://mundo/passos.gd")
func _init() -> void:
	var falhas := 0
	var centro := Vector2(1000, 1000)
	var casos := [[Vector2(400, 400), "grama"], [Vector2(1600, 400), "gelo"], [Vector2(400, 1600), "areia"], [Vector2(1600, 1600), "lava"], [centro, "pedra"]]
	for c in casos:
		if Passos.superficie_em("ilha", c[0], centro, 24.0) != c[1]:
			falhas += 1; printerr("superficie errada ", c)
	if Passos.superficie_em("dojo", Vector2.ZERO, centro, 24.0) != "madeira": falhas += 1; printerr("dojo")
	if absf(Passos.intervalo_s(6.5) - 0.5) > 0.01: falhas += 1; printerr("cadencia")
	var perto := Passos.audibilidade(3.0, false)
	var longe := Passos.audibilidade(12.0, false)
	if not (float(longe["corte_hz"]) < float(perto["corte_hz"]) and float(longe["vol_db"]) < float(perto["vol_db"])): falhas += 1; printerr("audibilidade")
	if float(Passos.audibilidade(0.0, true)["vol_db"]) < -30.0: falhas += 1; printerr("proprio")
	if Passos.pan_de(Vector2(-8, 0)) >= 0.0 or Passos.pan_de(Vector2(8, 0)) <= 0.0: falhas += 1; printerr("pan")
	for sup in Passos.SUPERFICIES:
		var a := Passos.gerar(sup, 0, 12000.0, 0.0)
		var b := Passos.gerar(sup, 1, 12000.0, 0.0)
		var m := Passos.medir(a)
		print(sup, " dur=", m["dur_s"], " pico=", m["pico"], " rms=", m["rms"])
		if float(m["dur_s"]) > 0.22 or float(m["pico"]) > 0.8 or float(m["rms"]) < 0.005 or a.data == b.data: falhas += 1; printerr("som ", sup)
	# Caminho de pedra: laje_pedra do kit real fora do raio do centro
	# tem de soar pedra (antes caia no quadrante grama/gelo/areia/lava),
	# e laje de grama/terra nao pode virar pedra.
	var achou_pedra := false
	var achou_grama := false
	for inst in Passos.instancias_kit():
		if typeof(inst) != TYPE_DICTIONARY: continue
		var peca := String(inst.get("peca", ""))
		var pos: Array = inst.get("pos", [])
		if pos.size() < 3: continue
		var p := Vector2(float(pos[0]), float(pos[2]))
		if p.length() <= 10.0: continue
		var sup := Passos.superficie_em("ilha", centro + p * 24.0, centro, 24.0)
		if peca == "laje_pedra" and not achou_pedra:
			achou_pedra = true
			print("caminho pedra em ", p, " -> ", sup)
			if sup != "pedra": falhas += 1; printerr("caminho de pedra soou ", sup)
		if peca == "laje_grama" and not achou_grama:
			achou_grama = true
			print("laje grama em ", p, " -> ", sup)
			if sup != "grama": falhas += 1; printerr("laje grama soou ", sup)
	if not achou_pedra or not achou_grama: falhas += 1; printerr("kit sem laje pedra/grama fora do centro")
	var mp := Passos.medir(Passos.gerar("pedra", 0, 12000.0, 0.0))
	print("pedra nova dur=", mp["dur_s"], " pico=", mp["pico"], " rms=", mp["rms"])
	if float(mp["dur_s"]) > 0.10 or float(mp["pico"]) > 0.45: falhas += 1; printerr("pedra nao curta/discreta")
	var ui := FileAccess.get_file_as_string("res://data/audio.json")
	if not ui.contains("\"passos\""): falhas += 1; printerr("audio.json sem passos")
	print("TESTE_PASSOS falhas=", falhas)
	quit(1 if falhas > 0 else 0)
