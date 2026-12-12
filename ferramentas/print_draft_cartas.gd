extends SceneTree
# Prints do draft de cartas de verdade, uma carta nova por vez no meio de duas antigas.
# Uso (precisa de tela; rode uma vez em cada resolução):
#   godot --path . --resolution 1280x720  -s res://ferramentas/print_draft_cartas.gd -- relatorios/draft
#   godot --path . --resolution 1920x1080 -s res://ferramentas/print_draft_cartas.gd -- relatorios/draft
# Opcional: --cartas=id1,id2 (padrão: lista "novas" de data/cartas_arte.json).
# Gera <pasta>/draft_<id>_<altura>.png. As companheiras vêm de "companheiras_no_draft".

const ARTE := preload("res://interface/cartas_arte.gd")

var cena
var out := "user://prints"
var fila: Array = []
var atual := ""
var espera := 0
var frames := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--cartas="):
			fila = Array(a.trim_prefix("--cartas=").split(",", false))
		elif not a.begins_with("--"):
			out = a
	if fila.is_empty():
		fila = ARTE.cfg().get("novas", []).duplicate()
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _process(_dt: float) -> bool:
	frames += 1
	var sim = cena.sim
	if frames > 3000:
		print("print_draft_cartas: o draft não abriu")
		return true
	if not sim.card_open:
		return false
	if espera > 0:
		espera -= 1
		if espera == 0:
			var img := root.get_texture().get_image()
			var nome := out.path_join("draft_%s_%d.png" % [atual, img.get_height()])
			img.save_png(nome)
			print("print: ", nome)
		return false
	if fila.is_empty():
		return true
	atual = str(fila.pop_front())
	var comp: Array = ARTE.cfg().get("companheiras_no_draft", ["ampulheta", "broquel"])
	var nova: Dictionary = sim.card_by_id(atual)
	if nova.is_empty():
		print("print_draft_cartas: carta desconhecida ", atual)
		return false
	sim.card_opts = [sim.card_by_id(str(comp[0])), nova, sim.card_by_id(str(comp[1]))]
	sim.card_t = 0.0
	sim.card_focus = -1
	sim.card_anim = 0.0
	espera = 90   # deixa a animação de entrada terminar
	return false
