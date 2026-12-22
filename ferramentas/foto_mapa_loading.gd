extends SceneTree
# Tira a foto do mapa usada no fundo da tela de loading (data/versus_layout.json -> fundo).
# Mudou o mapa? Rode de novo:
#   godot --path . --resolution 1280x720 -s res://ferramentas/foto_mapa_loading.gd -- arena
#   godot --path . --resolution 1280x720 -s res://ferramentas/foto_mapa_loading.gd -- dojo

const DESTINO := "res://assets/interface/versus/mapa-%s.jpg"
const CENTRO := {"arena": Vector3(0, 0, 2), "dojo": Vector3.ZERO}
const DISTANCIA := {"arena": 62.0, "dojo": 34.0}


func _initialize() -> void:
	_rodar()


func _rodar() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var qual := str(a[0]) if a.size() > 0 else "arena"
	var mapa = load("res://arena3d/mapa_dojo.gd").new() if qual == "dojo" else load("res://arena3d/mapa_modular.gd").new()
	root.add_child(mapa)
	mapa.construir()
	var cam := Camera3D.new()
	cam.far = 260.0
	cam.fov = 40.0
	root.add_child(cam)
	var ambiente = load("res://arena3d/ambiente_arena.gd").new()
	root.add_child(ambiente)
	ambiente.montar(mapa, cam)
	var d: float = DISTANCIA[qual]
	cam.position = CENTRO[qual] + Vector3(0, d * 0.78, d * 0.62)
	cam.look_at(CENTRO[qual], Vector3.UP)
	cam.current = true
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_jpg(DESTINO % qual, 0.88)
	print("FOTO ", DESTINO % qual)
	quit()
