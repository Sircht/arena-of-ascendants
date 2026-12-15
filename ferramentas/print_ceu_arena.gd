extends SceneTree
# Prova do ceu abaixo da arena: monta so o mapa modular (Arena dos Aneis),
# camera de partida inclinada, e salva prints com a camera deslizando.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_ceu_arena.gd -- <pasta>

var out := "user://prints_ceu"
var frames := 0
var cam: Camera3D
var pronto := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _process(_dt: float) -> bool:
	if not pronto:
		var mapa = load("res://arena3d/mapa_modular.gd").new()
		root.add_child(mapa)
		mapa.construir()
		cam = Camera3D.new()
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 42.0
		cam.far = 900.0
		root.add_child(cam)
		cam.current = true
		pronto = true
		return false
	frames += 1
	# deslize lateral lento sobre a borda sul: o ceu aparece abaixo e ao redor
	var t := clampf(float(frames) / 18.0, 0.0, 1.0)
	var x := lerpf(-16.0, 16.0, t)
	cam.position = Vector3(x + 14.0, 19.0, 50.0)
	cam.look_at(Vector3(x * 0.4, -3.0, -2.0), Vector3.UP)
	if frames == 3:
		_salvar("ceu_partida_1.png")
	elif frames in [6, 9, 12, 15]:
		_salvar("ceu_quadro_%d.png" % frames)
	elif frames == 18:
		_salvar("ceu_partida_2.png")
		return true
	return false
