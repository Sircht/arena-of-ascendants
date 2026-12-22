extends SceneTree
# Estúdio do Valeron: mostra o GLB com o MESMO material, escala e lente do jogo (heroi_visual_3d.gd).
# Uso: xvfb-run godot --path . --rendering-driver opengl3 -s res://ferramentas/prova_valeron.gd -- <pasta> <glb ou "-"> <pedido> [pedido...]
#   skin=alpha                veste a skin (corpo, asas e halo de data/skins_valeron.json); use "-" no lugar do glb
#   vistas                    frente, lado, costas e a câmera do jogo (60 graus), parado
#   splash:<clipe>:<s>        arte da tela de seleção, fundo transparente
#   perto                     rosto e tronco de perto
#   clipe:<nome>:<vista>:<n>  n quadros do clipe; vista = jogo, frente, lado, costas ou diag
#   t:<nome>:<vista>:<s>,<s>  instantes escolhidos do clipe
const HV := preload("res://arena3d/heroi_visual_3d.gd")
var vp: SubViewport
var cam: Camera3D
var hv


func _initialize() -> void:
	_rodar.call_deferred()


func _camera(vista: String) -> void:
	var alvo := Vector3(0, 1.05, 0)
	cam.fov = 30.0
	var d := 7.2
	var dir: Vector3 = {"frente": Vector3(0, .06, 1), "lado": Vector3(1, .06, 0), "costas": Vector3(0, .06, -1), "diag": Vector3(.72, .45, .75),
		"jogo": Vector3(0, sin(deg_to_rad(60.0)), cos(deg_to_rad(60.0))), "rosto": Vector3(.25, .10, 1), "tronco": Vector3(.6, .35, .9), "nuca": Vector3(-.4, .5, -.9)}[vista]
	if vista in ["rosto", "tronco", "nuca"]:
		d = {"rosto": 1.6, "tronco": 2.6, "nuca": 3.2}[vista]
		alvo = Vector3(0, 1.95 if vista == "rosto" else 1.55, 0)
	cam.position = alvo + dir.normalized() * d
	cam.look_at(alvo)


func _foto(arq: String) -> void:
	# Um quadro de espera: as posições só chegam ao desenho no fim do quadro.
	await process_frame
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)
	vp.get_texture().get_image().save_png(arq)


## Figura solta para a tela de seleção: fundo transparente e câmera baixa. Sai em splash_<clipe>.png,
## para recortar em 768 x 1152.
func _splash(pasta: String, clipe: String, t: float, chao: Node3D, env: Environment) -> void:
	chao.visible = false
	env.background_mode = Environment.BG_CLEAR_COLOR
	vp.transparent_bg = true
	vp.size = Vector2i(2048, 2048)
	hv.ap.play(clipe, 0.0)
	hv.ap.seek(t, true)
	cam.fov = 30.0
	cam.position = Vector3(-1.1, .8, 6.6)
	cam.look_at(Vector3(0, 1.5, 0))
	await _foto(pasta.path_join("splash_%s.png" % clipe))


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	RenderingServer.render_loop_enabled = false
	vp = SubViewport.new()
	vp.size = Vector2i(420, 420)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	root.add_child(vp)
	cam = Camera3D.new()
	vp.add_child(cam)
	# luz copiada de mapa_ilha.gd (_ambiente) e do preenchimento frio de cenario_vivo.gd
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color(0.14, 0.28, 0.58)
	ceu.sky_horizon_color = Color(0.92, 0.74, 0.52)
	ceu.ground_bottom_color = Color(0.3, 0.28, 0.42)
	ceu.ground_horizon_color = Color(0.88, 0.7, 0.5)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6a6674")
	env.sky = Sky.new()
	env.sky.sky_material = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = .36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = .92
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.05
	env.adjustment_brightness = .98
	cam.environment = env
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.light_color = Color(1.0, .97, .92)
	sol.light_energy = 1.18
	sol.shadow_opacity = .62
	sol.shadow_enabled = true
	vp.add_child(sol)
	var frio := DirectionalLight3D.new()
	frio.rotation_degrees = Vector3(-52, 128, 0)
	frio.light_color = Color(.62, .74, 1.0)
	frio.light_energy = .32
	vp.add_child(frio)
	var chao := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(30, 30)
	chao.mesh = pl
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("6f7466")
	chao.material_override = mt
	vp.add_child(chao)
	hv = HV.new()
	vp.add_child(hv)
	var skin := ""
	for ped in a.slice(2):
		skin = ped.trim_prefix("skin=") if ped.begins_with("skin=") else skin
	if not hv.configurar("war", "" if a[1] == "-" else a[1], skin):
		push_error("o GLB não abriu")
		quit(1)
		return
	for ped in a.slice(2):
		var p: PackedStringArray = ped.split(":")
		if ped.begins_with("skin="):
			continue
		if p[0] in ["vistas", "perto"]:
			hv.ap.play("idle", 0.0)
			hv.ap.seek(0.0, true)
			for v in (["frente", "lado", "costas", "jogo"] if p[0] == "vistas" else ["rosto", "tronco", "nuca"]):
				_camera(v)
				await _foto(a[0].path_join("%s_%s.png" % [p[0], v]))
			continue
		if p[0] == "splash":
			await _splash(a[0], p[1] if p.size() > 1 else "idle", float(p[2]) if p.size() > 2 else 0.0, chao, env)
			continue
		_camera(p[2])
		var an: Animation = hv.ap.get_animation(p[1])
		var ts: Array = []
		if p[0] == "t":
			for s in p[3].split(","):
				ts.append(float(s))
		else:
			for i in int(p[3]):
				ts.append(an.length * i / float(p[3]))
		hv.ap.play(p[1], 0.0)
		for i in ts.size():
			hv.ap.seek(ts[i], true)
			await _foto(a[0].path_join("%s_%s_%03d.png" % [p[1].replace("/", "_"), p[2], i]))
	quit(0)
