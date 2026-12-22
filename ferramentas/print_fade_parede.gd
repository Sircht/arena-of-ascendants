extends SceneTree
# Prova do recorte de parede: câmera a 60 graus, herói andando atrás da pedra
# grande, janela suave seguindo ele, resto sólido. Quadros para GIF.
# Uso: xvfb-run godot --path . --resolution 960x720 -s res://ferramentas/print_fade_parede.gd -- <pasta>

var mapa
var cam: Camera3D
var anel: MeshInstance3D
var corpo: MeshInstance3D
var nome: Label
var barra: ColorRect
var frames := 0
var out := "user://prints-fade"

func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	mapa = load("res://arena3d/mapa_modular.gd").new()
	root.add_child(mapa)
	mapa.construir()
	cam = Camera3D.new()
	cam.fov = 42.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(28, 19, 23.5), Vector3(28, 0, 10.5), Vector3.UP)
	cam.current = true
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -30, 0)
	sol.light_energy = 1.1
	root.add_child(sol)
	# herói marcador atrás da pedra (28, 9.3), anel nos pés
	anel = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.42
	toro.outer_radius = 0.55
	anel.mesh = toro
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.9, 1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	anel.material_override = mat
	anel.position = Vector3(28, 0.08, 9.3)
	root.add_child(anel)
	corpo = MeshInstance3D.new()
	var capsula := CapsuleMesh.new()
	capsula.radius = 0.34
	capsula.height = 1.7
	corpo.mesh = capsula
	var mat2 := StandardMaterial3D.new()
	mat2.albedo_color = Color(0.45, 0.3, 0.85)
	corpo.material_override = mat2
	corpo.position = Vector3(28, 0.9, 9.3)
	root.add_child(corpo)
	# nome e barra 2D por cima de tudo, como no jogo
	var camada := CanvasLayer.new()
	root.add_child(camada)
	nome = Label.new()
	nome.text = "Saint"
	nome.add_theme_font_size_override("font_size", 30)
	nome.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45))
	nome.add_theme_color_override("font_shadow_color", Color.BLACK)
	nome.position = Vector2(448, 175)
	camada.add_child(nome)
	barra = ColorRect.new()
	barra.color = Color(0.35, 0.9, 1.0)
	barra.position = Vector2(425, 212)
	barra.size = Vector2(110, 14)
	camada.add_child(barra)

func _process(_dt: float) -> bool:
	frames += 1
	# herói entra atrás da pedra, atravessa atrás dela e sai: a janela acompanha
	var t := clampf(float(frames - 10) / 85.0, 0.0, 1.0)
	var hx := lerpf(22.5, 33.5, t)
	var hz := 9.3
	anel.position = Vector3(hx, 0.08, hz)
	corpo.position = Vector3(hx, 0.9, hz)
	mapa.atualizar_fade(Vector2(hx, hz), 1.0 / 30.0)
	var tela := cam.unproject_position(Vector3(hx, 2.1, hz))
	nome.position = tela + Vector2(-34, -34)
	barra.position = tela + Vector2(-55, 2)
	if frames % 3 == 0 and frames <= 105:
		root.get_texture().get_image().save_png(out.path_join("quadros/q_%03d.png" % (frames / 3)))
	if frames == 58:
		root.get_texture().get_image().save_png(out.path_join("print-fade-parede.png"))
		print("FADE PRINT OK")
	if frames > 108:
		return true
	return false
