extends SceneTree
# Prova visual da Lyra fora da partida, com o MESMO material toon e contorno do jogo.
# Uso: xvfb-run -a godot --path . -s res://ferramentas/prova_lyra.gd -- <pasta> vistas [glb]
#      xvfb-run -a godot --path . -s res://ferramentas/prova_lyra.gd -- <pasta> folha <clipe> <quadros> <vista> [glb]
#      xvfb-run -a godot --path . -s res://ferramentas/prova_lyra.gd -- <pasta> gif <clipe> <fps> <vista> [glb]
# vistas: frente, costas, lado, lado2, tres, jogo (costas a 60 graus), jogo_frente, jogo_lado
const HV := preload("res://arena3d/heroi_visual_3d.gd")
const VISTAS := {"frente": [0, 6], "tres": [35, 8], "lado": [90, 6], "lado2": [-90, 6], "costas": [180, 6],
	"tres_costas": [145, 14], "jogo": [180, 60], "jogo_frente": [0, 60], "jogo_lado": [100, 60]}
var vp: SubViewport
var cam: Camera3D
var v


func _initialize() -> void:
	_rodar.call_deferred()


func _camera(nome: String, tam: float, alvo: Vector3) -> void:
	var a := deg_to_rad(float(VISTAS[nome][0]))
	var e := deg_to_rad(float(VISTAS[nome][1]))
	cam.size = tam
	cam.position = alvo + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * 8.0
	cam.look_at(alvo)


func _foto() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	vp = SubViewport.new()
	vp.size = Vector2i(720, 800)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("5c5a68")
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("c9cdf0")
	cam.environment.ambient_light_energy = 0.55
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, 150 if "costas" in args or "jogo" in args else -35, 0)
	sol.light_color = Color("fff0d2")
	sol.light_energy = 0.95
	sol.shadow_enabled = true
	vp.add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(30, 30)
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color("6d6a78")
	chao.material_override = mc
	vp.add_child(chao)
	v = HV.new()
	vp.add_child(v)
	var ultimo: String = args[args.size() - 1]
	if not v.configurar("arc", ultimo if ultimo.ends_with(".glb") else ""):
		print("PROVA LYRA: modelo nao carregou")
		quit(1)
		return
	if args[1] == "vistas":
		if v.ap.has_animation("idle"):
			v.ap.play("idle")
			v.ap.seek(0.0, true)
		for nome in VISTAS:
			sol.rotation_degrees.y = 150 if "costas" in nome or nome == "jogo" else -35
			_camera(nome, 2.75, Vector3(0, 1.05, 0))
			(await _foto()).save_png(pasta.path_join(nome + ".png"))
		sol.rotation_degrees.y = -35
		_camera("tres", 1.0, Vector3(0, 1.62, 0))
		(await _foto()).save_png(pasta.path_join("rosto.png"))
	else:
		var clipe: String = args[2]
		var n := int(args[3])
		var an: Animation = v.ap.get_animation(clipe)
		_camera(args[4], 3.4, Vector3(0, 1.05, 0))
		var total := n if args[1] == "folha" else int(round(an.length * n))
		for i in range(total):
			v.ap.play(clipe)
			v.ap.seek(an.length * i / maxf(1.0, total - (0 if an.loop_mode else 1)), true)
			v.ap.pause()
			(await _foto()).save_png(pasta.path_join("%s_%s_%03d.png" % [clipe, args[4], i]))
	for mi in v.malhas:
		(mi as MeshInstance3D).material_overlay = null
	v.free()
	HV.limpar_cache()
	quit()
