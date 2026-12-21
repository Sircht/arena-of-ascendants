extends SceneTree
# Prints do checkpoint P0 da zona na câmera de 50 graus e 26 m.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_zona.gd -- <pasta> [largura altura]
# Etapas: aberta, fechando, fronteira perto, fora com skill, final e fim de rodada.

var cena
var out := "user://prints-zona"
var frames := 0
var etapa := 0
var encenado := false
var frame_encena := -1
const CLASSES := ["war", "brom", "dk", "ves", "arc", "mag"]
# nome, tempo da rodada em segundos, posição do jogador em metros
const ETAPAS := [	["mapa_inteiro", 5.0, Vector2(0.0, 0.0)],	["quadrante_jardim", 5.0, Vector2(-26.0, -26.0)],	["quadrante_gelo", 5.0, Vector2(26.0, -26.0)],	["quadrante_deserto", 5.0, Vector2(-26.0, 26.0)],	["quadrante_lava", 5.0, Vector2(26.0, 26.0)],	["centro_anel_marco", 20.0, Vector2(0.0, 0.0)],]
const POSICOES := [Vector2(0, 3), Vector2(3, 1), Vector2(-3, 2), Vector2(6, -2), Vector2(-6, -3), Vector2(9, 4)]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	if args.size() > 2:
		var res := Vector2i(int(args[1]), int(args[2]))
		root.size = res
		root.content_scale_size = res
		DisplayServer.window_set_size(res)
	DirAccess.make_dir_recursive_absolute(out)
	Engine.max_fps = 0
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _encenar() -> void:
	var sim = cena.sim
	sim.set_process(false)
	sim.state = "play"
	sim.card_open = false
	sim.card_opts = []
	var centro := Vector2(468, 334)
	for i in range(sim.P.size()):
		var m = sim.P[i]
		if i < CLASSES.size():
			m.cls = CLASSES[i]
			m.team = i
			m.hp = m.maxhp
			m.x = centro.x + POSICOES[i].x * 24.0
			m.y = centro.y + POSICOES[i].y * 24.0
			m.ax = m.x + 240.0
			m.ay = m.y
			m.f = 0.0
			m.vx = 0.0
			m.vy = 0.0
			m.seq = []
			m.seq_left = 0.0
		else:
			m.hp = 0.0
			m.x = centro.x + 2000.0
			m.y = centro.y + 2000.0
	cena._passo_fog()
	cena._suavizar_fog(1.0)
	cena.set_process(false)


func _aplicar_etapa() -> void:
	var sim = cena.sim
	var centro := Vector2(468, 334)
	var nome: String = ETAPAS[etapa][0]
	var tempo: float = ETAPAS[etapa][1]
	sim.state = "over" if nome == "t90" else "play"
	sim.reiniciar_zona()
	sim.rodada_t = tempo
	sim.zone_manager.tempo = tempo
	sim.zone_manager.raio_atual_px = sim.zone_manager.raio_em(tempo)
	sim._sincronizar_zona_legado()
	for i in range(CLASSES.size()):
		var m = sim.P[i]
		m.hp = m.maxhp
		m.x = centro.x + POSICOES[i].x * 24.0
		m.y = centro.y + POSICOES[i].y * 24.0
		m.ax = m.x + 240.0
		m.ay = m.y
	var pos: Vector2 = ETAPAS[etapa][2]
	sim.P[0].x = centro.x + pos.x * 24.0
	sim.P[0].y = centro.y + pos.y * 24.0
	sim.P[0].ax = sim.P[0].x + 240.0
	sim.P[0].ay = sim.P[0].y
	# Skill visível fora da zona: muralha de gelo 3D ao lado do jogador.
	sim.walls = []
	if nome == "fora_skill":
		sim.walls = [{"x": sim.P[0].x + 2.2 * 24.0, "y": sim.P[0].y - 1.2 * 24.0, "r": 15.0, "t": 5.0, "hp": 500.0}, {"x": sim.P[0].x + 2.2 * 24.0, "y": sim.P[0].y, "r": 15.0, "t": 5.0, "hp": 500.0}, {"x": sim.P[0].x + 2.2 * 24.0, "y": sim.P[0].y + 1.2 * 24.0, "r": 15.0, "t": 5.0, "hp": 500.0}]
		sim.P[1].x = sim.P[0].x - 3.0 * 24.0
		sim.P[1].y = sim.P[0].y + 1.0 * 24.0
	if nome == "t90":
		for i in range(1, CLASSES.size()):
			sim.P[i].hp = 0.0
		sim.round_winner = sim.P[0]
		sim.round_end_t = 4.0
	cena.inclinacao_override = 60.0
	cena.largura_override = 150.0 if str(ETAPAS[etapa][0]) == "mapa_inteiro" else 38.0
	cena.cam_alvo = Vector3(ETAPAS[etapa][2].x, 0.0, ETAPAS[etapa][2].y)
	cena._atualizar_camera(1.0)
	cena.cam_alvo = Vector3(ETAPAS[etapa][2].x, 0.0, ETAPAS[etapa][2].y)
	cena._atualizar_camera(1.0)
	cena._atualizar_zona()
	cena._sincronizar_gelo()
	for i in range(CLASSES.size()):
		cena.corpos[i].visible = sim.P[i].hp > 0.0
		if cena.corpos[i].visible:
			cena._sincronizar_corpo(cena.corpos[i], sim.P[i], 0.016)
	sim.queue_redraw()


func _process(_dt: float) -> bool:
	frames += 1
	if not encenado:
		if cena.sim == null or cena.sim.P.size() < 6:
			return false
		_encenar()
		encenado = true
		frame_encena = frames
		return false
	var f := frames - frame_encena
	if f >= 5 and (f - 5) % 14 == 0:
		if etapa >= ETAPAS.size():
			print("prints da zona gerados em ", out)
			return true
		_aplicar_etapa()
	if f >= 13 and (f - 13) % 14 == 0 and etapa < ETAPAS.size():
		var res := root.get_texture().get_size()
		var nome := "zona_%s_%dx%d.png" % [ETAPAS[etapa][0], res.x, res.y]
		root.get_texture().get_image().save_png(out.path_join(nome))
		print("print: ", out.path_join(nome), " tempo: ", ETAPAS[etapa][1], " raio m: ", cena.sim.zona_raio_px() / 24.0)
		etapa += 1
	return false
