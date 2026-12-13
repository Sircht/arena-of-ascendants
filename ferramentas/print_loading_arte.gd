extends SceneTree
# Prints e quadros da arte de loading sem abrir partida.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_loading_arte.gd -- <arquivo.png>
# GIF: acrescente --gif <pasta> para salvar 36 quadros com as etapas avançando.

var _saida := "/tmp/loading-arte.png"
var _pasta_gif := ""
var _loading: CanvasLayer
var _frame := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	if args.size() > 1 and args[1] == "--gif" and args.size() > 2:
		_pasta_gif = args[2]
		DirAccess.make_dir_recursive_absolute(_pasta_gif)
	_loading = load("res://interface/loading_ascensao.gd").new()
	root.add_child(_loading)
	_loading.definir("Preparando os heróis", 5, 7)


func _salvar(caminho: String) -> void:
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(caminho)
		print("[loading-arte] ", caminho, " ", img.get_size())


func _process(_dt: float) -> bool:
	_frame += 1
	if _pasta_gif != "":
		var etapa := mini(7, 1 + int(float(_frame - 1) / 5.0))
		var nomes := ["Preparando o mapa", "Preparando a simulação", "Preparando a partida",
			"Preparando os heróis", "Preparando o áudio", "Aquecendo os efeitos",
			"Preparando a entrada"]
		_loading.definir(nomes[etapa - 1], etapa, 7)
		if _frame >= 3:
			_salvar(_pasta_gif.path_join("quadro_%02d.png" % (_frame - 3)))
		return _frame >= 38
	if _frame >= 45:
		_salvar(_saida)
		return true
	return false
