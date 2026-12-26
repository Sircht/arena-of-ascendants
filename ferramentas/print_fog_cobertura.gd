extends SceneTree
## Prova visual: fog com cobertura total (sem borda reta revelando fora do
## mapa) e sem foguinhos ambientes vazando em area nunca vista.
## Uso: godot --path . -s ferramentas/print_fog_cobertura.gd -- antes|depois
var cena: Node
var t := 0
var depois := false
var pronto := false

func _initialize() -> void:
	depois = OS.get_cmdline_user_args().has("depois")
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher", "my_cls": "war", "diff": 1, "ffa_n": 3, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.size = Vector2i(960, 540)
	root.add_child(cena)

func _process(_delta: float) -> bool:
	if cena == null or cena.get("sim") == null:
		return false
	var sim = cena.sim
	if str(sim.get("state")) != "play":
		if sim.has_method("start_match"):
			sim.start_match()
		return false
	t += 1; sim.card_open = false
	if t == 5:
		var mapa = cena.mapa
		var eu_m := Vector2(-float(mapa.larg) / 2.0 + 7.0, float(mapa.prof) / 2.0 - 7.0)
		sim.P[0].pos = Vector2(468, 334) + eu_m * 24.0
		for i in range(1, sim.P.size()):
			sim.P[i].pos = Vector2(468, 334) + Vector2(float(mapa.larg) / 2.0 - 8.0, -float(mapa.prof) / 2.0 + 8.0) * 24.0
		cena._mover_heroi_visual(0)
		cena._camera_seguir(0.0, true)
	if t == 90 and not pronto:
		pronto = true
		var img := root.get_texture().get_image()
		var nome := "depois" if depois else "antes"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/provas"))
		img.save_png("res://docs/provas/fog-cobertura-%s.png" % nome)
		print("PRINT_FOG_COBERTURA ", nome, " ", img.get_size())
		if depois:
			var mi: MeshInstance3D = cena.get_children().filter(func(c): return c is MeshInstance3D and c.material_override == cena._fog_mat)[0]
			var pm := mi.mesh as PlaneMesh
			var mat := mi.material_override as ShaderMaterial
			print("FOG_MESH ", pm.size if pm else Vector2.ZERO, " prioridade=", mat.render_priority, " alfa_fora=", mat.get_shader_parameter("alfa_fora"))
			assert(pm != null and pm.size.x >= 1000.0)
			assert(mat.render_priority >= 6)
			assert(float(mat.get_shader_parameter("alfa_fora")) > 0.99)
			var ocultas := 0
			for p in cena._fog_particulas:
				print("PARTICULA ", p.name, " visivel=", p.visible, " pos=", p.global_position)
				if not p.visible:
					ocultas += 1
			print("PARTICULAS_OCULTAS_FOG ", ocultas, "/", cena._fog_particulas.size())
			assert(ocultas > 0)
			sim.mode = "treino"
			cena._passo_fog()
			print("DOJO_ALFA_FORA ", mat.get_shader_parameter("alfa_fora"))
			assert(float(mat.get_shader_parameter("alfa_fora")) < 0.01)
			sim.mode = "ffa"
			cena._passo_fog()
			assert(float(mat.get_shader_parameter("alfa_fora")) > 0.99)
			print("FOG_COBERTURA_OK")
		quit(0)
		return true
	return false
