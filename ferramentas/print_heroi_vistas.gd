extends SceneTree
# QC de herói GLB: vistas de frente, lado, costas, três quartos e da câmera do jogo (50 graus),
# em várias poses (clipe:segundo), ao lado de um herói de referência na mesma escala.
# Uso: godot --path . --resolution 1600x900 -s res://ferramentas/print_heroi_vistas.gd -- \
#        <pasta> <classe> [glb] [ref=war] [poses=idle:0,run:0.2,...]
# A escala vem de data/herois_3d.json (altura_m e altura_corpo_geo_m), igual ao jogo.
# Gera <classe>_<pose>.png (5 vistas) e <classe>_lado_a_lado.png.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const VISTAS := [["frente", 0.0, 8.0], ["lado", 90.0, 8.0], ["costas", 180.0, 8.0], ["tres_quartos", 35.0, 22.0], ["camera_50", 0.0, 50.0]]

var out := ""
var classe := ""
var ref := "war"
var poses: Array = []
var cfg_todos := {}
var vp: SubViewport
var cam: Camera3D
var heroi: Node3D
var vizinho: Node3D
var passo := 0
var fila: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	classe = a[1]
	var glb: String = a[2] if a.size() > 2 and a[2] != "-" else ""
	ref = a[3] if a.size() > 3 else "war"
	var p_txt: String = a[4] if a.size() > 4 else "idle:0,walk:0.25,run:0.17,dash:0.33,attack:0.3,charge:0.5,trap:0.4,ult:0.45"
	for p in p_txt.split(","):
		var kv := p.split(":")
		poses.append([kv[0], float(kv[1])])
	DirAccess.make_dir_recursive_absolute(out)
	var f := FileAccess.open("res://data/herois_3d.json", FileAccess.READ)
	cfg_todos = JSON.parse_string(f.get_as_text())
	if glb != "":
		cfg_todos[classe] = cfg_todos.get(classe, {}).duplicate()
		cfg_todos[classe]["modelo"] = glb
	vp = SubViewport.new()
	vp.size = Vector2i(420, 560)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var mundo := Node3D.new()
	vp.add_child(mundo)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.74, 0.71, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.62, 0.66)
	env.environment.ambient_light_energy = 0.7
	mundo.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -35, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.66, 0.62, 0.56)
	chao.material_override = mc
	mundo.add_child(chao)
	heroi = _carregar(classe)
	mundo.add_child(heroi)
	vizinho = _carregar(ref)
	if vizinho != null:
		mundo.add_child(vizinho)
		vizinho.visible = false
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.0
	mundo.add_child(cam)
	for p in poses:
		for v in VISTAS:
			fila.append({"pose": p, "vista": v})
	fila.append({"lado_a_lado": true})


func _carregar(c: String) -> Node3D:
	var cfg: Dictionary = cfg_todos.get(c, {})
	var cena: PackedScene = load(str(cfg.get("modelo", "")))
	if cena == null:
		push_error("sem modelo para " + c)
		return null
	var raiz := Node3D.new()
	var mod: Node3D = cena.instantiate()
	raiz.add_child(mod)
	# mesma normalização do jogo: altura_m sobre altura_corpo_geo_m, pés no chão
	var caixa := AABB()
	var primeiro := true
	for mi in mod.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).mesh.get_aabb() if mi.is_inside_tree() else _caixa_local(mi, mod)
		caixa = b if primeiro else caixa.merge(b)
		primeiro = false
	var k := float(cfg.get("altura_m", 1.95)) / float(cfg.get("altura_corpo_geo_m", caixa.size.y))
	mod.scale = Vector3.ONE * k
	mod.position.y = -caixa.position.y * k
	mod.rotation_degrees.y = float(cfg.get("giro_graus", 0.0))
	raiz.set_meta("ap", mod.find_children("*", "AnimationPlayer", true, false)[0])
	return raiz


func _caixa_local(mi: MeshInstance3D, topo: Node) -> AABB:
	var t := Transform3D.IDENTITY
	var p: Node = mi
	while p != null and p != topo:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t * mi.mesh.get_aabb()


func _posar(h: Node3D, clipe: String, t: float) -> void:
	var ap: AnimationPlayer = h.get_meta("ap")
	if not ap.has_animation(clipe):
		clipe = "idle"
	ap.play(clipe)
	ap.seek(t, true)
	ap.pause()


func _process(_dt: float) -> bool:
	passo += 1
	if passo < 3:
		return false
	if passo % 3 != 0:
		return false
	if fila.is_empty():
		return true
	var item: Dictionary = fila[0]
	if item.has("_pronto"):
		_salvar(item)
		fila.pop_front()
		return false
	if item.has("lado_a_lado"):
		vp.size = Vector2i(900, 560)
		heroi.position = Vector3(-0.6, 0, 0)
		_posar(heroi, "idle", 0.0)
		if vizinho != null:
			vizinho.visible = true
			vizinho.position = Vector3(0.6, 0, 0)
			_posar(vizinho, "idle", 0.0)
		cam.size = 3.2
		cam.rotation_degrees = Vector3(-8, 0, 0)
		cam.position = Vector3(0, 1.1, 0) + cam.basis.z * 10.0
	else:
		var pose: Array = item["pose"]
		var v: Array = item["vista"]
		_posar(heroi, pose[0], pose[1])
		var giro := deg_to_rad(float(v[1]))
		var alto := deg_to_rad(float(v[2]))
		cam.size = 2.9
		var dirc := Vector3(sin(giro) * cos(alto), sin(alto), cos(giro) * cos(alto))
		cam.position = Vector3(0, 1.05, 0) + dirc * 10.0
		cam.look_at(Vector3(0, 1.05, 0), Vector3.UP)
	item["_pronto"] = true
	return false


var _imgs := {}


func _salvar(item: Dictionary) -> void:
	var img := vp.get_texture().get_image()
	if item.has("lado_a_lado"):
		img.save_png(out.path_join("%s_lado_a_lado.png" % classe))
		return
	var pose: Array = item["pose"]
	var chave := "%s" % pose[0]
	if not _imgs.has(chave):
		_imgs[chave] = []
	_imgs[chave].append(img)
	if _imgs[chave].size() == VISTAS.size():
		var w := img.get_width()
		var tira := Image.create(w * VISTAS.size(), img.get_height(), false, img.get_format())
		for i in VISTAS.size():
			tira.blit_rect(_imgs[chave][i], Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * w, 0))
		tira.save_png(out.path_join("%s_%s.png" % [classe, chave]))
