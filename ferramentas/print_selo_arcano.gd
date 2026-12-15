extends SceneTree
# Prova do selo arcano do Aion sobre o mapa real (Arena dos Anéis modular),
# câmera ortográfica a 60 graus na largura de partida: ult aliada, ult
# inimiga e Bolha de Duração, quadros da revelação ao colapso para GIF.
# Uso: XDG_DATA_HOME=/tmp/fh xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_selo_arcano.gd -- <pasta>
const MAPA := preload("res://arena3d/mapa_modular.gd")
const AMBIENTE := preload("res://arena3d/ambiente_arena.gd")

var out := "/tmp/selo_arcano"
var mats: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	_rodar()


func _cena() -> void:
	var mapa = MAPA.new()
	root.add_child(mapa)
	mapa._tan_camera = tan(deg_to_rad(60.0))
	mapa.construir()
	mapa._tan_camera = tan(deg_to_rad(60.0))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 37.0
	cam.far = 220.0
	root.add_child(cam)
	var alvo := Vector3(0, 0, 0.5)
	var pr := deg_to_rad(60.0)
	cam.position = alvo + Vector3(0, sin(pr) * 46.0, cos(pr) * 46.0)
	cam.look_at_from_position(cam.position, alvo, Vector3.UP)
	cam.current = true
	var ambiente = AMBIENTE.new()
	root.add_child(ambiente)
	ambiente.montar(mapa, cam)


func _selo(pos: Vector3, raio: float, ult: bool, inimigo: bool, rotulo: String) -> void:
	var no = load("res://arena3d/selo_arcano.gd").new()
	root.add_child(no)
	await process_frame
	var q: Dictionary = no._criar(ult)
	var mi := q["mi"] as MeshInstance3D
	mi.position = pos + Vector3(0, 0.08, 0)
	mi.scale = Vector3(raio * 2.0, 1, raio * 2.0)
	(q["mat"] as ShaderMaterial).set_shader_parameter("inimigo", 1.0 if inimigo else 0.0)
	mats.append(q["mat"])
	var lab := Label3D.new()
	lab.text = rotulo
	lab.font_size = 80
	lab.pixel_size = 0.0075
	lab.modulate = Color.WHITE
	lab.outline_size = 14
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position = pos + Vector3(0, 0.4, raio + 1.0)
	root.add_child(lab)


func _quadro(nome: String) -> void:
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _rodar() -> void:
	_cena()
	await _selo(Vector3(-9.5, 0, 6.0), 6.25, true, false, "ULT ALIADA")
	await _selo(Vector3(9.5, 0, 6.0), 6.25, true, true, "ULT INIMIGA")
	await _selo(Vector3(0, 0, -8.0), 3.4, false, false, "BOLHA DE DURACAO")
	# revelação angular, vida com agulha varrendo e colapso no fim
	for i in range(24):
		var f := float(i) / 23.0
		for mat in mats:
			mat.set_shader_parameter("revelacao", clampf(f / 0.3, 0.0, 1.0))
			mat.set_shader_parameter("restante", clampf(1.0 - f, 0.0, 1.0))
			mat.set_shader_parameter("colapso", clampf((f - 0.85) / 0.15, 0.0, 1.0))
		await _quadro("quadro_%02d" % i)
	for mat in mats:
		mat.set_shader_parameter("revelacao", 1.0)
		mat.set_shader_parameter("restante", 0.55)
		mat.set_shader_parameter("colapso", 0.0)
	await _quadro("print_selo_arcano")
	quit()
