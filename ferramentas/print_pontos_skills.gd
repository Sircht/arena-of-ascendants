extends SceneTree
# Prova visual da meta de pontos: placar com pontos e meta, eliminação
# fechando a meta e banner de vitória.
# Uso: xvfb-run godot --path . --resolution 1280x720 -s res://ferramentas/print_pontos_skills.gd -- <pasta>

var cena
var out := "user://prints-pontos-skills"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"acc_title": "", "my_cls": "war", "diff": 0, "ffa_n": 2, "mode": "ffa", "ffa_duplas": true})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await process_frame


func _rodar() -> void:
	var sim = null
	for i in range(3600):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_pontos_skills: partida nao comecou")
		quit(1)
		return
	for m in sim.P:
		m.bot = false
		m.hp = m.maxhp
	sim.pontos_time = [300, 200]
	sim.meta_pontos_partida = 1300
	sim.pontos_vencedor = -1
	sim.pontos_encerrada = false
	sim.fx.banners.clear()
	sim.somar_pontos_time(sim.P[0].team, 100, "ELIMINAÇÃO")
	await _esperar(18)
	sim.somar_pontos_time(sim.P[0].team, 150, "OBJETIVO")
	await _esperar(18)
	sim.somar_pontos_time(sim.P[0].team, 250, "ROUND")
	print("fila pontos hud: ", sim.fx.pontos_hud.size(), " banners: ", sim.fx.banners.size())
	for quadro in range(14):
		await _esperar(6)
		await _salvar("pontos_gif_%02d" % quadro)
	await _salvar("pontos_acima_skills")
	quit(0)
