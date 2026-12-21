extends SceneTree
# Provas estáticas da régua. Executar com Godot 4.7+ na raiz do projeto:
# godot --path . -s res://ferramentas/prova_regua_albion.gd -- <pasta_saida>
# Gera lineup_elenco_60deg.png e comparacao_valeron_60deg.png.
# Não substitui captura no Dojo nem prova em partida real.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const ELENCO := ["war", "daiken", "atlas", "aion", "ves", "arc", "mag", "brom"]
const COMPARACAO := ["war", "daiken", "atlas", "aion", "ves"]
const NOMES := {
	"war": "Valeron", "daiken": "Daiken", "atlas": "Atlas", "aion": "Aion",
	"ves": "Vesper", "arc": "Lyra", "mag": "Thalion", "brom": "Brom"
}
var out := "user://provas-valeron-albion"

func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = str(args[0])
	DirAccess.make_dir_recursive_absolute(out)
	await _capturar(ELENCO, "lineup_elenco_60deg.png", 16.0)
	await _capturar(COMPARACAO, "comparacao_valeron_60deg.png", 12.0)
	HV.limpar_cache()
	print("PROVAS ESTATICAS: ", out)
	quit()

func _capturar(classes: Array, nome: String, largura: float) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var mundo := Node3D.new()
	vp.add_child(mundo)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("777b88")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	mundo.add_child(env)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-48.0, -25.0, 0.0)
	luz.light_energy = 1.4
	mundo.add_child(luz)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(largura, 5.0)
	chao.mesh = plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("555966")
	mat.roughness = 0.9
	chao.material_override = mat
	mundo.add_child(chao)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = largura
	cam.position = Vector3(0.0, 10.3923, 6.0) # 60 graus acima do plano
	cam.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	mundo.add_child(cam)
	var espacamento := largura / float(classes.size() + 1)
	for i in range(classes.size()):
		var cls := str(classes[i])
		var hv := HV.new()
		hv.name = "Prova_" + cls
		mundo.add_child(hv)
		if not hv.configurar(cls):
			push_error("Não carregou GLB de " + cls)
			continue
		hv.position = Vector3((float(i) - (float(classes.size()) - 1.0) * 0.5) * espacamento, 0.0, 0.0)
		hv.ap.play(hv._nome_clipe("idle"))
		hv.ap.seek(0.0, true)
		var label := Label3D.new()
		label.text = NOMES.get(cls, cls)
		label.font_size = 48
		label.pixel_size = 0.004
		label.position = Vector3(0.0, 2.65, 0.0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		hv.add_child(label)
		# Régua vertical de 0 a 3 m, marcas de 0,5 m, no mesmo plano do boneco.
		var regua := Node3D.new()
		regua.position = Vector3(-0.72, 0.0, 0.02)
		hv.add_child(regua)
		for m in range(7):
			var marca := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.32 if m % 2 == 0 else 0.18, 0.012, 0.012)
			marca.mesh = box
			marca.position = Vector3(-0.12, float(m) * 0.5, 0.0)
			marca.material_override = mat
			regua.add_child(marca)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var imagem := vp.get_texture().get_image()
	var caminho := out.path_join(nome)
	var erro := imagem.save_png(caminho)
	print("print ", caminho, " erro=", erro)
	vp.queue_free()
	await process_frame
