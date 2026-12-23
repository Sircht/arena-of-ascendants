extends SceneTree
# Prints do draft de cartas de verdade, uma carta nova por vez no meio de duas antigas.
# Uso (precisa de tela; rode uma vez em cada resolução):
#   godot --path . --resolution 1280x720  -s res://ferramentas/print_draft_cartas.gd -- relatorios/draft
#   godot --path . --resolution 1920x1080 -s res://ferramentas/print_draft_cartas.gd -- relatorios/draft
# Opcional: --cartas=id1,id2 (padrão: lista "novas" de data/cartas_arte.json).
# --sem-3d: fundo vazio, para PC sem placa de vídeo.
# --ctrl: como fica com o jogador segurando CTRL (o que a carta muda no herói).
# --ja=id1,id2: cartas que o herói já tem (aparecem na conta).
# Gera <pasta>/draft_<id>_<altura>.png. As companheiras vêm de "companheiras_no_draft".

const ARTE := preload("res://interface/cartas_arte.gd")

var cena
var out := "user://prints"
var fila: Array = []
var ja: Array = []
var opcoes: Array = []
var sufixo := ""
var atual := ""
var espera := 0
var frames := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--cartas="):
			fila = Array(a.trim_prefix("--cartas=").split(",", false))
		elif a.begins_with("--ja="):
			ja = Array(a.trim_prefix("--ja=").split(",", false))
		elif a == "--sem-3d":
			root.disable_3d = true   # só as cartas, sem a arena atrás: bem mais rápido sem placa de vídeo
		elif a == "--ctrl":
			load("res://interface/conta_skill.gd").forcar_detalhe = true
			sufixo = "_ctrl"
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
	if sim == null or not sim.card_open:
		return false
	if espera > 0:
		espera -= 1
		sim.card_opts = opcoes   # PC lento: o tempo da escolha não pode acabar no meio do print
		sim.card_t = 2.0
		if espera == 0:
			var img := root.get_texture().get_image()
			var nome := out.path_join("draft_%s%s_%d.png" % [atual, sufixo, img.get_height()])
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
	opcoes = [sim.card_by_id(str(comp[0])), nova, sim.card_by_id(str(comp[1]))]
	sim.card_opts = opcoes
	if not ja.is_empty():
		sim.P[0].cards = ja.duplicate()
		sim.CARTAS.recalcular(sim, sim.P[0])
	sim.card_t = 0.0
	sim.card_focus = -1
	sim.card_anim = 0.0
	espera = 90   # deixa a animação de entrada terminar
	return false
