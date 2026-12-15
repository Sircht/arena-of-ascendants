extends SceneTree
# Prova do selo arcano procedural: ult aliada, ult inimiga e Bolha de Duração
# em quad no chão, câmera a 60 graus, quadros da revelação ao colapso p/ GIF.
# Uso: XDG_DATA_HOME=/tmp/fh xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_selo_arcano.gd -- <pasta>
var out := "/tmp/selo_arcano"
var mats: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	_rodar()


func _chao() -> void:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 40)
	mi.mesh = plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.20, 0.16)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	root.add_child(mi)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-55, -30, 0)
	root.add_child(luz)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 24.0, 13.9)   # 60 graus acima do horizonte
	cam.fov = 44.0
	root.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0, -0.5))
	cam.current = true


func _selo(pos: Vector3, raio: float, ult: bool, inimigo: bool, rotulo: String) -> void:
	var no = load("res://arena3d/selo_arcano.gd").new()
	root.add_child(no)
	await process_frame
	var q: Dictionary = no._criar(ult)
	var mi := q["mi"] as MeshInstance3D
	mi.position = pos + Vector3(0, 0.06, 0)
	mi.scale = Vector3(raio * 2.0, 1, raio * 2.0)
	(q["mat"] as ShaderMaterial).set_shader_parameter("inimigo", 1.0 if inimigo else 0.0)
	mats.append(q["mat"])
	var lab := Label3D.new()
	lab.text = rotulo
	lab.font_size = 96
	lab.pixel_size = 0.008
	lab.modulate = Color.WHITE
	lab.outline_size = 16
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position = pos + Vector3(0, 0.4, raio + 1.1)
	root.add_child(lab)


func _quadro(nome: String) -> void:
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _rodar() -> void:
	_chao()
	await _selo(Vector3(-7.0, 0, 1.5), 6.25, true, false, "ULT ALIADA")
	await _selo(Vector3(7.0, 0, 1.5), 6.25, true, true, "ULT INIMIGA")
	await _selo(Vector3(0, 0, -7.6), 3.4, false, false, "BOLHA DE DURACAO")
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
