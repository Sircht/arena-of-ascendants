extends SceneTree
# Prova das animações do KayKit nos heróis: os 6 lado a lado tocando kaykit/die e kaykit/hurt.
# xvfb-run godot --path . -s res://ferramentas/print_kaykit.gd -- <pasta>
const HV := preload("res://arena3d/heroi_visual_3d.gd")
const CLS := ["war", "brom", "dk", "ves", "arc", "mag"]
var pasta := "/tmp/kaykit"
var hs: Array = []
var f := 0
var fase := "hurt"
var t := 0.0

func _initialize():
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta + "/quadros")
	var mundo := Node3D.new()
	root.add_child(mundo)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.16, 0.18, 0.22)
	amb.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	mundo.add_child(amb)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, 30, 0)
	mundo.add_child(luz)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 6)
	chao.mesh = pm
	mundo.add_child(chao)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.6, 7.5)
	cam.rotation_degrees = Vector3(-14, 0, 0)
	cam.fov = 50
	mundo.add_child(cam)
	cam.current = true
	for i in CLS.size():
		var h := HV.new()
		mundo.add_child(h)
		h.position = Vector3(-6.25 + i * 2.5, 0, 0)
		var ok: bool = h.configurar(CLS[i])
		print("KAYKIT ", CLS[i], " ok=", ok, " anims=", h.ap.get_animation_list() if ok else [])
		hs.append(h)
	_tocar("hurt")

func _tocar(n: String):
	fase = n
	t = 0.0
	for h in hs:
		if h.ap != null and h.ap.has_animation("kaykit/" + n):
			h.ap.play("kaykit/" + n, 0.0, 1.0)

func _process(dt: float) -> bool:
	f += 1
	var passo := 1.0 / 30.0
	t += passo
	for h in hs:
		if h.ap != null:
			h.ap.advance(passo)
	if f > 3 and f % 2 == 0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("%s/quadros/%04d.png" % [pasta, f])
		if (fase == "hurt" and abs(t - 0.3) < 0.02) or (fase == "die" and abs(t - 1.5) < 0.02):
			img.save_png("%s/kaykit_%s.png" % [pasta, fase])
	if fase == "hurt" and t > 1.0:
		_tocar("die")
	elif fase == "die" and t > 2.2:
		return true
	return false
