extends SceneTree
# Comparativo de camera na MESMA cena: 50, 60 e 75 graus a 26 m, mais o
# candidato implementado (75 graus e 20 m, escala visual 1,35). Seis herois espalhados, fonte runica alta no meio (parede que
# bloqueia visao) e zona ja fechando (t=70 s), para julgar
# leitura de personagem, oclusao de parede e forma da zona.
# Uso: godot --path . --resolution 1920x1080 -s res://ferramentas/print_camera_50_60_75.gd -- <pasta>

var cena
var out := "user://prints-camera"
var frames := 0
var etapa := 0
var encenado := false
var frame_encena := -1
const VISTAS := [[75.0, 20.0]]
const CLASSES := ["war", "arc", "mag", "dk", "brom", "ves"]
# posicoes em metros a partir do centro; fileira de tras encosta na muralha
const POSICOES := [Vector2(0.0, 2.5), Vector2(-6.0, 3.0), Vector2(-3.0, -1.0),
	Vector2(3.0, -1.0), Vector2(6.0, 3.0), Vector2(0.0, -4.5)]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out)
	Engine.max_fps = 0
	Engine.set_meta("arena3d_partida", {"acc_name": "Christopher", "f_name": "Christopher",
		"my_cls": "war", "diff": 0, "ffa_n": 6, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _encenar() -> void:
	var sim = cena.sim
	sim.set_process(false)
	sim.state = "play"
	sim.card_open = false
	sim.card_opts = []
	sim.settings["idioma"] = "pt"
	sim.UI.IDIOMA.definir("pt")
	sim.settings["chat_fade_tempo"] = 1
	sim.settings["chat_fade_opacidade"] = 0.0
	sim.chat_ultima_atividade = -999.0
	sim.fx.banners.clear()
	sim.areas.clear()
	sim.proj.clear()
	var centro := Vector2(468, 334)
	for i in range(sim.P.size()):
		var m = sim.P[i]
		if i < CLASSES.size():
			m.cls = CLASSES[i]
			m.team = 0
			m.bot = false
			m.hp = m.maxhp * [1.0, 0.72, 0.45, 0.88, 0.3, 0.6][i]
			m.pts = [12, 9, 7, 5, 3, 1][i]
			m.ult = 0.0
			m.x = centro.x + POSICOES[i].x * 24.0
			m.y = centro.y + POSICOES[i].y * 24.0
			m.ax = m.x + 24.0
			m.ay = m.y
			m.f = 0.0
			m.vx = 0.0
			m.vy = 0.0
			m.seq = []
			m.seq_left = 0.0
			m.flash = 0.0
		else:
			m.hp = 0.0
			m.x = centro.x + 2000.0
			m.y = centro.y + 2000.0
	# zona fechando: fronteira visivel em volta do grupo
	sim.reiniciar_zona()
	sim.rodada = 2
	sim.rodada_t = 48.0
	sim.zone_manager.tempo = 48.0
	sim.zone_manager.raio_atual_px = sim.zone_manager.raio_em(48.0)
	sim._sincronizar_zona_legado()
	sim.walls = []
	cena._passo_fog()
	cena._suavizar_fog(1.0)
	cena.set_process(false)


func _aplicar_angulo() -> void:
	var sim = cena.sim
	cena.inclinacao_override = VISTAS[etapa][0]
	cena.largura_override = VISTAS[etapa][1]
	cena.cam_alvo = Vector3.ZERO
	cena._atualizar_camera(1.0)
	cena.cam_alvo = Vector3.ZERO
	cena._atualizar_camera(1.0)
	cena._atualizar_zona()
	cena._sincronizar_gelo()
	for i in range(CLASSES.size()):
		cena.corpos[i].visible = true
		cena._sincronizar_corpo(cena.corpos[i], sim.P[i], 0.016)
	sim.queue_redraw()


func _process(_dt: float) -> bool:
	frames += 1
	if not encenado:
		if cena.sim == null or cena.sim.P.size() < 6 or cena.carregando:
			return false
		_encenar()
		encenado = true
		frame_encena = frames
		return false
	var f := frames - frame_encena
	if f >= 5 and (f - 5) % 20 == 0:
		if etapa >= VISTAS.size():
			print("prints de camera gerados em ", out)
			return true
		_aplicar_angulo()
	if f >= 17 and (f - 17) % 20 == 0 and etapa < VISTAS.size():
		var res := root.get_texture().get_size()
		var nome := "hud_topo_simples_75deg_%dx%d.png" % [res.x, res.y]
		root.get_texture().get_image().save_png(out.path_join(nome))
		print("print: ", out.path_join(nome))
		etapa += 1
	return false
