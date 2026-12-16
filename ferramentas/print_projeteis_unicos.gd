extends "res://ferramentas/print_buffs_3d.gd"
# Prova de leitura: projéteis reais da simulação, no mapa e câmera real 60°.
# Vesper, Valeron e Atlas são amostras de arte (kits melee não ganham tiros).
const CLASSES := ["arc", "mag", "dk", "dk", "war", "ves", "aion", "atlas"]
const SKILLS := ["b", "b", "b", "q", "b", "b", "b", "b"]
const NOMES := ["Lyra", "Thalion", "Nyxar", "Nyxar Q", "Valeron", "Vesper", "Aion", "Atlas"]
var ids: Array = []
var etiquetas: CanvasLayer

func _process(dt: float) -> bool:
	frames += 1
	if frames > 600:
		print("Tempo limite na prova visual")
		quit(2)
		return true
	if not encenado:
		if cena.carregando or cena.sim == null or cena.sim.P.size() < 2 or cena.buffs3d == null:
			return false
		_encenar()
		encenado = true
		passo = 0
		espera = 0
		return false
	var sim = cena.sim
	espera += 1
	if espera == 1:
		sim.proj.clear()
		sim.proj_visual.limpar()
		sim.areas.clear()
		sim.buffs.clear()
		sim.fx = sim.FX.new()
		# Dois biomas no ângulo aprovado: jardim e lava.
		var foco := Vector2(-24,-24) if passo < 3 else Vector2(24,24)
		_camera(foco, 32.0, 60.0, Vector2(0.1,0.0))
		cena._passo_fog()
		cena._suavizar_fog(1.0)
		cena._atualizar_zona()
		_corpos(dt)
		sim.transform = cena.transformacao_chao(func(x: float,y: float) -> Vector2:
			return cena.cam.unproject_position(cena._mundo(x,y)), sim.scr_off, _px(foco))
		if is_instance_valid(etiquetas):
			etiquetas.queue_free()
		etiquetas = CanvasLayer.new()
		etiquetas.layer = 80
		root.add_child(etiquetas)
		ids.clear()
		for i in range(CLASSES.size()):
			var m = sim.make_fighter(CLASSES[i], sim.CENTER.x, false)
			m.team = sim.P[0].team if passo % 3 != 1 else sim.P[0].team + 1
			var lugar := foco + Vector2(-9.0 + float(i % 4)*5.9, -5.0 + float(i / 4)*6.0)
			var p := _px(lugar)
			m.x = p.x
			m.y = p.y
			m.ax = p.x + 180
			m.ay = p.y
			var a := 0.0 if i % 2 == 0 else -0.32
			m.f = a
			m.mira_f = a
			m.mods = {}
			match i:
				0: sim.SK["arc"]._disparar(sim, m, 0.0)
				1: sim.SK["mag"].basic_shard(sim, m)
				2: sim.SK["dk"].basic_orbs(sim, m)
				3: sim.SK["dk"].q_chain(sim, m)
				6: sim.SK["aion"].basico(sim, m)
				_: sim.spawn_proj(m, a, 650.0, 300.0, 8.0, 0.0, {"src": SKILLS[i]})
			# Centraliza apenas para comparar o desenho e mantém as dimensões reais.
			sim.proj.back()["x"] = p.x
			sim.proj.back()["y"] = p.y
			# Reentrada real: segundo pedido de spawn no mesmo passo não nasce.
			sim.spawn_proj(m, a, 650.0, 300.0, 8.0, 0.0, {"src": SKILLS[i],"origem_x":p.x,"origem_y":p.y})
			ids.append(sim.proj.back()["id"])
			var screen: Vector2 = cena.cam.unproject_position(cena._mundo(p.x, p.y)+Vector3.UP*sim.altura_tiro_m)
			var l := Label.new()
			l.text = NOMES[i] + (" (arte)" if CLASSES[i] in ["war", "ves", "atlas"] else "")
			l.position = screen + Vector2(-60,26)
			l.add_theme_color_override("font_shadow_color", Color.BLACK)
			l.add_theme_constant_override("shadow_offset_x", 2)
			l.add_theme_constant_override("shadow_offset_y", 2)
			etiquetas.add_child(l)
		sim.proj_visual.atualizar(sim.proj,0.0,0.18)
		if passo % 3 == 2:
			for p in sim.proj:
				sim.proj_visual.encerrar(p)
			sim.proj.clear()
			sim.proj_visual.atualizar([],0.09,0.18)
		var titulo := Label.new()
		titulo.text = "60 graus | " + ["ALIADO", "INIMIGO", "EROSAO"][passo % 3] + " | " + str(sim.proj.size()) + " projeteis / " + str(sim.proj_visual.visuais().size()) + " VFX (8 disparos distintos)"
		titulo.position = Vector2(35,100)
		titulo.add_theme_font_size_override("font_size",22)
		titulo.add_theme_color_override("font_shadow_color",Color.BLACK)
		titulo.add_theme_constant_override("shadow_offset_x",2)
		titulo.add_theme_constant_override("shadow_offset_y",2)
		etiquetas.add_child(titulo)
		print("PROVA: ", titulo.text, " IDS ", ids)
	sim.queue_redraw()
	if espera == 4:
		_salvar(("jardim" if passo < 3 else "lava") + "_" + ["aliado","inimigo","erosao"][passo % 3] + ".png")
		passo += 1
		espera = 0
		if passo == 6:
			quit()
			return true
	return false
