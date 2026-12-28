extends "res://ferramentas/prova_efeitos.gd"
# Receitas soltas, várias na mesma rodada: "heroi/skill:raio:impacto:fim:t1+t2+t3" (t depois do começo)
# "trilha_vorana" e "trilha_dk" soltam o Shift de verdade; "zona_arc", "zona_mori" e "zona_dk", a área que fica;
# "trilhainimigo_vorana", a de um inimigo; "anel", o anel de efeito solto (fx.ring).
func _cena(pasta: String, nome: String) -> void:
	var v := nome.split(":")
	var o := {"x": m.x + 45.0, "y": m.y + 25.0, "raio_px": float(v[1]) if v.size() > 1 else 90.0}
	o["impacto"] = float(v[2])
	if float(v[3]) > 0.0:
		o["saida"] = float(v[3])
	outro.x = m.x + 500.0
	var t := 0.0
	if v[0].begins_with("trilha") or v[0].begins_with("zona"):
		var h := v[0].get_slice("_", 1)
		var dono = m
		if v[0].contains("inimigo"):
			dono = sim.P.filter(func(o): return o.team != m.team)[0]
		if v[0].begins_with("trilha"):
			var sx: float = dono.x
			var sy: float = dono.y
			dono.x = m.x
			dono.y = m.y
			dono.dash_preciso = true
			dono.dash_destino_x = m.x + 120.0
			dono.dash_destino_y = m.y + 40.0
			sim.SK[h].shift(sim, dono, atan2(40.0, 120.0))
			dono.dash = 0.0
			dono.x = sx
			dono.y = sy
		else:
			sim.SK[h].call({"arc": "r_rain", "mori": "q_jazigo", "dk": "r_eclipse"}[h], sim, dono)
	elif v[0] == "anel":
		sim.fx.ring(m.x + 40.0, m.y + 20.0, float(v[1]), Color(1, 0.8, 0.4), 0.5, 6.0)
	else:
		sim.fx.skill(v[0], m, o)
	var n := 0
	for alvo in v[4].split("+"):
		while t < float(alvo) - 0.001:
			await process_frame
			_segurar()
			t += 1.0 / FPS
		await process_frame
		_segurar()
		t += 1.0 / FPS
		_foto()
		var img: Image = olho.get_texture().get_image() if OS.get_environment("PROVA_RAIZ") != "1" else root.get_texture().get_image()
		img.save_jpg(pasta.path_join("%s_%d.jpg" % [v[0].replace("/", "-"), n]), 0.92)
		n += 1
