extends SceneTree
# Print do balão das skills: normal em cima, segurando CTRL embaixo, com cartas de verdade.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_conta_skill.gd -- <pasta> [heroi] [cartas separadas por vírgula]

const UI := preload("res://interface/ui.gd")
const CONTA := preload("res://interface/conta_skill.gd")
const CARTAS := preload("res://nucleo/cartas.gd")


class Tela:
	extends Control
	var sim
	var m
	# o que o balão lê do jogo vem do main.gd de verdade; só o tamanho da tela muda
	func _draw() -> void:
		if m == null:
			return
		draw_rect(Rect2(0, 0, 1060, 596), Color(0.09, 0.11, 0.13))
		for linha in range(2):
			CONTA.forcar_detalhe = linha == 1
			for i in range(3):
				UI.skill_tip(self, m.cls, [0, 1, 3][i], Vector2(180.0 + i * 350.0, 280.0 + linha * 300.0), m)
		CONTA.forcar_detalhe = false

	func screen_rect() -> Rect2:
		return Rect2(0, 0, 1060, 596)

	func _get(p: StringName):
		return sim.get(p) if sim != null and String(p) in ["BAL", "CLS", "CARD_INFO", "CARD_FAM", "CARD_CFG", "CARD_COMBOS", "ev_mods", "evento", "mode", "settings"] else null

	func card_by_id(id): return sim.card_by_id(id)
	func sk(a, b): return sim.sk(a, b)
	func ui_tex(c): return sim.ui_tex(c)
	func ccfg(k, d): return sim.ccfg(k, d)


var quadros := 0
var pasta := "user://prints"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0] if a.size() > 0 else pasta
	var sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	root.add_child(sim)
	sim.set_process(false)
	sim.visible = false
	var t := Tela.new()
	t.sim = sim
	sim.mode = "ffa"
	t.set_meta("heroi", a[1] if a.size() > 1 else "war")
	t.set_meta("cartas", Array(a[2].split(",")) if a.size() > 2 else ["lamina_afiada", "ampulheta"])
	var camada := CanvasLayer.new()
	camada.layer = 120   # por cima do login
	camada.add_child(t)
	root.add_child(camada)
	set_meta("t", t)


func _process(_dt: float) -> bool:
	quadros += 1
	var t: Tela = get_meta("t")
	if quadros == 2:
		t.scale = Vector2.ONE * (root.get_visible_rect().size.x / 1060.0)
		t.m = t.sim.make_fighter(str(t.get_meta("heroi")), 0.0, false)
		t.m.cards = t.get_meta("cartas")
		CARTAS.recalcular(t.sim, t.m)
		t.queue_redraw()
	if quadros < 8:
		return false
	DirAccess.make_dir_recursive_absolute(pasta)
	var nome := pasta.path_join("skills_%s.png" % t.m.cls)
	root.get_texture().get_image().save_png(nome)
	print("print: ", nome)
	return true
