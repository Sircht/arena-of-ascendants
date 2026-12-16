extends SceneTree
# Prova das 22 texturas ativas do lote ue_fonte no jogo: as 30 skills do atlas lado a lado (6 heróis x 5)
# mais os efeitos genéricos, e a contagem de quantas texturas do lote entraram.
# xvfb-run godot --path . -s res://ferramentas/print_ue_fonte.gd -- <pasta>
const VFX := preload("res://arena3d/vfx_piloto_3d.gd")
const FX := preload("res://mundo/fx.gd")
var pasta := "/tmp/ue"
var v
var f := 0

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
	amb.environment.background_color = Color(0.09, 0.1, 0.13)
	mundo.add_child(amb)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 60)
	chao.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.22, 0.24, 0.2)
	chao.material_override = m
	mundo.add_child(chao)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-60, 20, 0)
	mundo.add_child(luz)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 30, 25)
	cam.rotation_degrees = Vector3(-50, 0, 0)
	cam.fov = 55
	mundo.add_child(cam)
	cam.current = true
	v = VFX.new()
	mundo.add_child(v)
	_disparar()

func _disparar():
	var chaves: Array = FX.ATLAS.keys()
	for i in chaves.size():
		var at: Array = FX.ATLAS[chaves[i]]
		var col := i / 5
		var lin := i % 5
		var pos := Vector3(-17.5 + col * 7.0, 0, -12.0 + lin * 6.0)
		v.atlas(str(at[0]), pos, 0.0, clampf(float(at[1]), 3.0, 6.0), 1.2)
	v.slash_valeron(Vector3(-20, 0, 14), 0.0, true)
	v.shockwave_brom(Vector3(-10, 0, 14), 3.0)
	v.rugido_brom(Vector3(0, 0, 14), 3.0)
	v.avalanche_brom(Vector3(10, 0, 14), 0.0)
	v.explosao(Vector3(20, 0, 14), Color(1, 0.4, 0.1), 2.5)

func _process(_dt: float) -> bool:
	f += 1
	if f % 2 == 0 and f <= 60:
		root.get_viewport().get_texture().get_image().save_png("%s/quadros/%04d.png" % [pasta, f])
	if f == 14:
		root.get_viewport().get_texture().get_image().save_png(pasta + "/ue_fonte_skills.png")
	if f == 62:
		var usadas: Array = v.uso_ue.keys()
		usadas.sort()
		var todas: Array = []
		for arq in DirAccess.get_files_at("res://assets/vfx/ue_fonte/"):
			if arq.ends_with(".png"):
				todas.append(arq.get_basename())
		var aposentadas := ["FB_VFX_Corte_Arco", "FB_VFX_Fumaca_Puff", "FB_VFX_Impacto_Estouro",
			"FB_VFX_Onda_Choque_Chao", "T_VFX_Faixa_Rastro", "T_VFX_Mascara_Anel"]
		var faltam: Array = todas.filter(func(t): return not t in usadas and not t in aposentadas)
		print("UE_FONTE usadas %d de %d: %s" % [usadas.size(), todas.size(), str(usadas)])
		print("UE_FONTE faltam: ", faltam)
		return true
	return false
