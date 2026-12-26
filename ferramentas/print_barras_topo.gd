extends SceneTree
# Foto das barras de vida dos jogadores no topo da partida (interface/ui_board.gd), em vários estados:
# cheia, golpe recente, com escudo, quase caindo e eliminado.
# Uso: xvfb-run godot --path . --resolution 1920x1080 -s res://ferramentas/print_barras_topo.gd -- <arquivo.png> [matchpoint]

const CLASSES := ["war", "vorana", "arc", "mag", "dk", "brom"]
const VIDA := [0.82, 0.64, 1.0, 0.45, 0.22, 0.0]
const PONTOS := [820, 740, 610, 440, 260, 90]
var cena
var espera := 0


func _initialize() -> void:
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war", "diff": 0, "ffa_n": 6})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _process(_dt: float) -> bool:
	var sim = cena.sim
	if sim == null or sim.P.size() < 6 or cena.carregando:
		return false
	if espera == 0 and (sim.state != "play" or sim.card_open):
		if sim.card_open and Engine.get_process_frames() % 15 == 0:
			var ev := InputEventKey.new()   # escolhe a primeira carta para a luta começar
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		return false
	espera += 1
	var args := OS.get_cmdline_user_args()
	if espera == 1:
		sim.set_process(false)
		sim.settings["chat_fade_opacidade"] = 0.0
		sim.fx.banners.clear()
		sim.areas.clear()
		sim.proj.clear()
		for i in range(6):
			var m = sim.P[i]
			m.cls = CLASSES[i]
			m.bot = false
			sim.pontos_time[m.team] = PONTOS[i] + (600 if i < 2 and args.size() > 1 else 0)
			m.hp = m.maxhp * VIDA[i]
			m.ghost_hp = m.hp + (m.maxhp * 0.14 if i in [1, 3] else 0.0)
			m.escudo = m.maxhp * 0.18 if i == 0 else 0.0
			m.x = cena.CENTRO.x + (i - 2.5) * 60.0
			m.y = cena.CENTRO.y + 40.0
	sim.queue_redraw()
	if espera < 25:
		return false
	var destino: String = args[0]
	root.get_texture().get_image().save_png(destino)
	print("print: ", destino)
	return true
