extends SceneTree
# Prova visual do só 3D: hub com 1x1, 3x3 e Ascensão (sem Caos 2D, sem treino
# e sem editor) e partida 1x1 entrando direto na cena 3D.
# Uso: godot --path . -s res://ferramentas/print_so_3d.gd -- <pasta>

var out := "user://prints"
var frames := 0
var etapa := 0
var espera := 0
var quadro_gif := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://main.tscn")


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _process(_dt: float) -> bool:
	frames += 1
	var cena = current_scene
	if cena == null:
		return false
	espera += 1
	match etapa:
		0:
			if espera >= 90 and cena.has_method("go_hub"):
				cena.acc_name = "Christopher"
				cena.f_name = "Christopher"
				cena.mode = "1x1"
				cena.modo3d = true
				cena.go_hub()
				cena.hub_tab = "jogar"
				etapa = 1
				espera = 0
		1:
			cena.queue_redraw()
			if espera >= 60:
				_salvar("01_hub_so_3d.png")
				cena.pick_teams()
				cena.begin()
				etapa = 2
				espera = 0
		2:
			# cena trocou para arena3d/jogo_base.tscn e está carregando a partida 1x1
			if espera % 120 == 0:
				print("etapa2 cena=", cena.name, " sim=", cena.get("sim") != null,
					" carregando=", cena.get("carregando"))
				_salvar("02_carregando_3d.png")
			if cena.get("sim") != null and not cena.carregando:
				etapa = 3
				espera = 0
		3:
			if frames % 5 == 0 and quadro_gif < 40:
				_salvar("gif_%03d.png" % quadro_gif)
				quadro_gif += 1
			if espera >= 30 and not cena.sim.P.is_empty():
				_salvar("02_partida_1x1_3d.png")
				print("modo: ", cena.sim.mode, " render3d: ", cena.sim.render3d,
					" lutadores: ", cena.sim.P.size())
				return true
	return false
