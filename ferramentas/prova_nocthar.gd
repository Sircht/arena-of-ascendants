extends SceneTree
# Prova visual do Nocthar fora da partida, com o mesmo material do jogo (heroi_visual_3d.gd).
# Uso: xvfb-run godot --path . --rendering-driver opengl3 -s res://ferramentas/prova_nocthar.gd -- <pasta> <modo> [clipes] [quadros] [vista]
#   modo "vistas":  frente, costas, lado e costas a 60 graus, em idle
#   modo "vistas" também grava a mão de perto (nocthar_mao_*.png)
#   modo "folha":   N quadros (0 = 15 por segundo, para GIF) de cada clipe na vista pedida (frente, costas60, lado, tres)
const HV := preload("res://arena3d/heroi_visual_3d.gd")
const VISTAS := {"frente": [0.0, 6.0], "costas": [180.0, 6.0], "lado": [90.0, 6.0], "costas60": [180.0, 60.0], "frente60": [0.0, 60.0], "tres": [35.0, 18.0], "tresc": [215.0, 28.0]}
var vp: SubViewport
var cam: Camera3D
var hv


func _initialize() -> void:
	_rodar.call_deferred()


func _mirar(vista: String, alvo: Vector3, tam: float) -> void:
	var az := deg_to_rad(float(VISTAS[vista][0]))
	var el := deg_to_rad(float(VISTAS[vista][1]))
	cam.size = tam
	cam.position = alvo + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * 8.0
	cam.look_at(alvo)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(nome)


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0]
	var modo: String = a[1]
	DirAccess.make_dir_recursive_absolute(pasta)
	vp = SubViewport.new()
	vp.size = Vector2i(720, 900) if modo == "vistas" else Vector2i(300, 330)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	# mesma receita de luz da arena (arena3d/mapa_base.gd), com fundo liso
	var e := we.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.34, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.70, 0.85)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.94
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.12
	e.adjustment_brightness = 0.96
	vp.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, -38, 0)
	sol.light_color = Color(1.0, 0.76, 0.48)
	sol.light_energy = 1.12
	sol.shadow_enabled = true
	vp.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.42, 0.38, 0.36)
	chao.material_override = mc
	vp.add_child(chao)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	hv = HV.new()
	vp.add_child(hv)
	if not hv.configurar("dk"):
		push_error("nao carregou")
		quit(1)
		return
	if modo == "vistas":
		hv.ap.play("idle", 0.0)
		hv.ap.seek(0.4, true)
		for v in ["frente", "costas", "lado", "costas60", "tres"]:
			_mirar(v, Vector3(0, 1.02, 0), 2.5)
			await _foto(pasta.path_join("nocthar_%s.png" % v))
		# pegada de perto
		var mao: Vector3 = hv.esqueleto.global_transform * hv.esqueleto.get_bone_global_pose(hv.esqueleto.find_bone("hand.L")).origin
		for v in ["frente", "tres", "costas"]:
			_mirar(v, mao + Vector3(0, 0.06, 0), 0.75)
			await _foto(pasta.path_join("nocthar_mao_%s.png" % v))
	else:
		var pedidos := int(a[3])
		var vista: String = a[4]
		for clipe in a[2].split(","):
			hv.ap.play(clipe, 0.0)
			var dur: float = hv.ap.get_animation(clipe).length
			var n := pedidos if pedidos > 0 else maxi(2, int(round(dur * 15.0)) + 1)
			for i in n:
				hv.ap.seek(dur * float(i) / float(n - 1), true)
				_mirar(vista, Vector3(0, 0.98, 0.05), 2.75)
				await _foto(pasta.path_join("%s_%s_%02d.png" % [clipe, vista, i]))
	hv.free()
	HV.limpar_cache()
	quit()
