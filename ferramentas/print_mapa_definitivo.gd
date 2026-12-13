extends SceneTree
# Prints do mapa definitivo (parte 1) na camera decidida: ortografica, 75
# graus, 20 m de largura, como em jogo. Uso:
#   godot --path . -s res://ferramentas/print_mapa_definitivo.gd -- <pasta>
# Precisa de tela (xvfb serve, nao roda em --headless).

const MAPA := preload("res://arena3d/mapa_ilha.gd")
# [nome, centro x, centro z, largura ortografica m]
const VISTAS := [
	["mapa_centro_praca_solar", 0.0, 0.0, 20.0],
	["mapa_ponte_oeste_radial", -13.8, -3.1, 20.0],
	["mapa_distrito_sudeste", 24.0, 16.0, 20.0],
	["mapa_borda_nordeste_templo", 26.0, -24.0, 20.0],
	["mapa_geral_75graus", 0.0, 0.0, 92.0],
]

var out := "user://prints"
var frames := 0
var vista := 0
var cam: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var mapa = MAPA.new()
	root.add_child(mapa)
	mapa.construir()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.far = 300.0
	root.add_child(cam)
	_apontar()


func _apontar() -> void:
	var v: Array = VISTAS[vista]
	cam.size = float(v[3])
	var centro := Vector3(float(v[1]), 0.0, float(v[2]))
	# 75 graus acima do horizonte, camera ao sul olhando para o norte
	var dir := Vector3(0.0, sin(deg_to_rad(75.0)), cos(deg_to_rad(75.0)))
	cam.look_at_from_position(centro + dir * 80.0, centro, Vector3.UP)


func _process(_dt: float) -> bool:
	frames += 1
	if frames % 25 != 0:
		return false
	var v: Array = VISTAS[vista]
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(str(v[0]) + ".png"))
	print("print: ", out.path_join(str(v[0]) + ".png"))
	vista += 1
	if vista >= VISTAS.size():
		return true
	_apontar()
	return false
