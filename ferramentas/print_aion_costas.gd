extends SceneTree
# Prova das costas do Aion, modelo real do jogo de costas para a câmera:
# Tecelão com aura celestial de relógio, troca para Ponteiro com ponteiros
# lanças douradas irradiando, e volta. Sem nome de forma em tela nenhuma.
# Uso: xvfb-run godot --path . --resolution 960x720 -s res://ferramentas/print_aion_costas.gd -- <pasta>

const HV := preload("res://arena3d/heroi_visual_3d.gd")

var out := "user://prints-aion-costas"
var visual
var quadro_gif := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var mundo := Node3D.new()
	root.add_child(mundo)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(14, 14)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.16, 0.18, 0.30)
	chao.material_override = mat_chao
	mundo.add_child(chao)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, 28, 0)
	sol.light_energy = 1.25
	mundo.add_child(sol)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.12, 0.24)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.85)
	env.ambient_light_energy = 0.75
	ambiente.environment = env
	mundo.add_child(ambiente)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 3.1, 4.4)
	camera.rotation_degrees = Vector3(-25.0, 0.0, 0.0)
	camera.fov = 42.0
	mundo.add_child(camera)
	camera.current = true
	visual = HV.new()
	mundo.add_child(visual)
	if not visual.configurar("aion"):
		push_error("print_aion_costas: modelo do Aion nao carregou")
		quit(1)
		return
	visual.rotation.y = PI  # de costas para a câmera, como quem mira para cima da tela
	_rodar()


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _passos(forma: int, quadros: int, gravar := false) -> void:
	for i in range(quadros):
		visual._aion_arma(forma, 1.0 / 30.0)
		if visual.ap != null:
			visual.ap.advance(1.0 / 30.0)
		await process_frame
		if gravar and i % 3 == 0:
			await _salvar("gif_%02d" % quadro_gif)
			quadro_gif += 1


func _rodar() -> void:
	await _passos(0, 24, true)
	await _salvar("01_tecelao_aura_relogio_costas")
	print("aura visivel: ", visual._aion_aura_costas.visible, " lancas visiveis: ", visual._aion_lancas_costas.visible)
	await _passos(1, 30, true)
	await _salvar("02_ponteiro_lancas_costas")
	print("aura visivel: ", visual._aion_aura_costas.visible, " lancas visiveis: ", visual._aion_lancas_costas.visible)
	await _passos(0, 30, true)
	await _salvar("03_tecelao_aura_de_volta")
	print("aura visivel: ", visual._aion_aura_costas.visible, " lancas visiveis: ", visual._aion_lancas_costas.visible)
	quit(0)
