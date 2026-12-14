extends SceneTree
# Prints de QC do mapa modular, sem jogar: planta de cima e vistas na câmera do jogo em cada zona.
# Uso (precisa de tela, não roda em --headless):
#   godot --path . --resolution 1920x1080 -s res://ferramentas/print_mapa_modular.gd -- <pasta> [graus]
# graus = inclinação da câmera (padrão: a do data/camera.json). Use 60 só para comparar.
# Em cada vista há um boneco de 2,2 m (altura do herói) no ponto marcado; o fade das peças
# é calculado para ele, como no jogo. Saída: topo.png e <zona>.png na pasta.

const MAPA := preload("res://arena3d/mapa_modular.gd")

var out := "user://prints_mapa"
var graus := 0.0
var mapa
var cam: Camera3D
var boneco: MeshInstance3D
var vistas: Array = []
var passo := 0
var espera := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		graus = float(args[1])
	DirAccess.make_dir_recursive_absolute(out)
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/camera.json"))
	if graus <= 0.0:
		graus = float(cfg.get("inclinacao_graus", 50.0)) if cfg is Dictionary else 50.0
	var largura: float = float(cfg.get("largura_m", 26.0)) if cfg is Dictionary else 26.0
	mapa = MAPA.new()
	root.add_child(mapa)
	mapa._tan_camera = tan(deg_to_rad(graus))
	mapa.construir()
	mapa._tan_camera = tan(deg_to_rad(graus))
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.far = 220.0
	root.add_child(cam)
	boneco = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.45
	cap.height = 2.2
	boneco.mesh = cap
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.2, 0.55, 1.0)
	bm.emission_enabled = true
	bm.emission = Color(0.1, 0.3, 0.7)
	boneco.material_override = bm
	root.add_child(boneco)
	# [nome, x, z do boneco, largura da câmera, inclinação]
	vistas.append(["topo", 0.0, 0.0, 80.0, 90.0])
	vistas.append(["topo_cenario", 0.0, 0.0, 150.0, 90.0])
	vistas.append(["partida_planta", 0.0, 0.0, 96.0, graus])
	for z in mapa.layout["zonas"].keys():
		var r: Array = mapa.layout["zonas"][z]["rect"]
		var c := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).get_center()
		vistas.append([z, c.x, c.y, largura, graus])
	# pontos de QC: atrás de parede alta, sob o portão, ponte, spawn de time
	vistas.append(["atras_muro_oeste", -9.5, 0.0, largura, graus])
	vistas.append(["atras_casa_so", -28.0, 23.0, largura, graus])
	vistas.append(["atras_torre_mirante", 0.0, -27.5, largura, graus])
	vistas.append(["sob_portao_norte", 0.0, -16.0, largura, graus])
	vistas.append(["ponte_oeste", -22.0, 0.0, largura, graus])
	vistas.append(["ponte_sul", 0.0, 28.0, largura, graus])
	vistas.append(["borda_sul_cenario", 0.0, 34.0, largura, graus])
	vistas.append(["spawn_time_oeste", -31.0, 0.0, largura, graus])
	# público do anel de fora (KayKit, só visual)
	vistas.append(["publico_oeste", -41.0, 4.0, 22.0, graus])
	vistas.append(["publico_norte", 6.0, -42.0, 22.0, graus])
	# -- <pasta> [graus] --apenas a,b: só essas vistas
	var ia := args.find("--apenas")
	if ia >= 0 and ia + 1 < args.size():
		var so: PackedStringArray = args[ia + 1].split(",")
		vistas = vistas.filter(func(v): return str(v[0]) in so)


func _process(_dt: float) -> bool:
	if passo >= vistas.size():
		return true
	var v: Array = vistas[passo]
	if espera == 0:
		var alvo := Vector3(float(v[1]), 0.0, float(v[2]))
		boneco.position = alvo + Vector3(0, 1.1, 0)
		boneco.visible = str(v[0]) != "topo"
		cam.size = float(v[3])
		var pr := deg_to_rad(float(v[4]))
		if float(v[4]) >= 89.0:
			cam.position = alvo + Vector3(0, 80.0, 0.001)
			cam.look_at(alvo, Vector3(0, 0, -1))
		else:
			cam.position = alvo + Vector3(0, sin(pr) * 46.0, cos(pr) * 46.0)
			cam.look_at(alvo, Vector3.UP)
		# fade como no jogo, para o boneco (vários passos para assentar o lerp)
		for i in range(30):
			mapa.atualizar_fade(Vector2(float(v[1]), float(v[2])) if boneco.visible else Vector2(999, 999), 0.1)
	espera += 1
	if espera >= 4:
		var img: Image = root.get_texture().get_image()
		var nome := "%s.png" % v[0]
		img.save_png(out.path_join(nome))
		print("print: ", out.path_join(nome))
		espera = 0
		passo += 1
	return false
