extends SceneTree
# Prova em partida da fila de regras: HUD com poção na tecla 1, cura ao eliminar
# com número verde subindo e placar por cor com herói repetido entre cores.
# Uso: xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_fila_regras_partida.gd -- <pasta>

var cena
var out := "user://prints-fila-regras"
var gif_n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "war", "diff": 1, "ffa_n": 6, "ffa_duplas": true,
		"mode": "ffa", "match_vs": "bots", "ally_cls": ["ves"],
		"foe_cls": ["ves", "dk", "mag", "arc"], "enemy_cls": "ves", "my_pocao": "cura"})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


func _apertar(tecla: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = true
	root.push_input(ev)
	var solta := ev.duplicate()
	solta.pressed = false
	root.push_input(solta)


func salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(nome))
	print("print: ", nome)


func quadro_gif() -> void:
	gif_n += 1
	salvar("gif_partida_%02d.png" % gif_n)


func _rodar() -> void:
	var sim = null
	for i in range(1800):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 6:
			break
	if sim == null or sim.P.size() < 6:
		push_error("print_fila_regras_partida: partida não começou")
		quit(1)
		return
	# formato 2x2x2 por cor, Vesper repetida em duas cores diferentes
	var cores := [0, 0, 1, 2, 2, 1]
	var nomes := ["Christopher", "Aliada", "Amigo", "Rival Um", "Rival Dois", "Amiga"]
	var classes := ["war", "ves", "ves", "dk", "mag", "arc"]
	sim.equipes_partida = [0, 1, 2]
	sim.ffa_duplas = true
	for i in range(sim.P.size()):
		var m = sim.P[i]
		m.team = cores[i]
		m.slot = cores.slice(0, i).count(cores[i])
		m.cls = classes[i]
		m.pname = nomes[i]
		m.bot = false
		m.hp = m.maxhp * [0.42, 0.8, 0.65, 0.9, 0.55, 0.75][i]
		m.ghost_hp = m.hp
		sim.place_at_spawn(m)
	sim.pontos_time[0] = 420
	sim.pontos_time[1] = 380
	sim.pontos_time[2] = 510
	for i in range(20):
		await process_frame
	salvar("02_hud_pocao_tecla_1.png")
	quadro_gif()
	# cura ao eliminar: 12% da vida máxima, número verde subindo
	var m = sim.P[0]
	var cura: float = m.maxhp * 0.12
	m.hp = minf(m.maxhp, m.hp + cura)
	load("res://combate/impacto.gd").cura(sim, m, cura)
	print("cura ao eliminar: +", int(round(cura)), " de ", int(m.maxhp))
	for passo in range(4):
		for i in range(8):
			await process_frame
		quadro_gif()
		if passo == 1:
			salvar("03_cura_ao_eliminar.png")
	sim.force_board = true
	for i in range(15):
		await process_frame
	salvar("04_placar_por_cor.png")
	quadro_gif()
	quit(0)
