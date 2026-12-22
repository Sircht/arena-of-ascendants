extends SceneTree
# PROVA DO BOREAS NO JOGO: abre o jogo de verdade (jogo_base), usa cada skill real do Boreas pelas
# mesmas entradas do jogador e salva os quadros em JPG. Não muda regra nenhuma.
# Uso (passo fixo, então a máquina lenta não muda o ritmo):
#   godot --path . --resolution 960x540 --fixed-fps 30 -s res://ferramentas/prova_boreas.gd
#     -- <pasta> <treino ou ffa> <largura em metros: 32 = câmera real, 12 = perto> <cenas ou "todas">
# Cenas: parado, basico, q, e, r, shift, corrida, corrida_costas, dano, morte (separe por vírgula).

const CTRL := preload("res://nucleo/controles.gd")
const PULO := 2          # salva 1 a cada 2 quadros: 15 por segundo

var cena
var sim
var mira := Vector2.ZERO
var pasta := "user://prova-boreas"
var pedidas: PackedStringArray = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var modo := "treino"
	var largura := 32.0
	if args.size() > 0: pasta = args[0]
	if args.size() > 1: modo = args[1]
	if args.size() > 2: largura = float(args[2])
	if args.size() > 3 and args[3] != "todas": pedidas = args[3].split(",")
	Engine.set_meta("arena3d_partida", {"acc_name": "Boreas", "f_name": "Boreas", "my_cls": "mag", "diff": 1,
		"mode": modo, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	if absf(largura - 32.0) > 0.1:
		cena.largura_override = largura
	_rodar()


# Espera sem desenhar (rápido) ou salvando os quadros da cena.
func _esperar(seg: float, nome := "") -> void:
	RenderingServer.render_loop_enabled = nome != ""
	for i in range(int(round(seg * 30.0))):
		await process_frame
		if nome != "" and i % PULO == 0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_jpg(pasta.path_join("%s_%03d.jpg" % [nome, i / PULO]), 0.93)
	RenderingServer.render_loop_enabled = false


# Coloca o Boreas e o alvo nos lugares e limpa recargas, para cada cena começar igual.
func _arrumar(alvo_em: Vector2, olhar: Vector2) -> void:
	var m = sim.P[0]
	var o = sim.P[1]
	var base: Vector2 = cena.CENTRO + Vector2(-60.0, 90.0)
	sim.areas.clear()
	sim.walls.clear()
	for p in [m, o]:
		p.hp = p.maxhp
		p.vx = 0.0
		p.vy = 0.0
		for k in p.cd:
			p.cd[k] = 0.0
	m.x = base.x
	m.y = base.y
	o.x = base.x + alvo_em.x
	o.y = base.y + alvo_em.y
	m.ult = 100.0
	mira = base + olhar


func _cena(nome: String, seg: float, alvo_em: Vector2, olhar: Vector2, fazer: Callable) -> void:
	if not pedidas.is_empty() and nome not in pedidas:
		return
	_arrumar(alvo_em, olhar)
	await _esperar(1.6)
	fazer.call()
	await _esperar(seg, nome)
	for a in ["ataque", "dir", "esq", "cima", "baixo"]:
		Input.action_release(CTRL.A(a))
	print("CENA ", nome)


func _rodar() -> void:
	for i in range(1500):
		await process_frame
		sim = cena.sim
		if sim == null or cena.carregando:
			continue
		if sim.state == "vs" and sim.mode == "ffa":
			sim.start_round()
		if sim.card_open:
			sim.card_open = false
		if sim.state == "play" and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("prova_boreas: a partida não começou")
		quit(1)
		return
	var m = sim.P[0]
	var o = sim.P[1]
	DirAccess.make_dir_recursive_absolute(pasta)
	m.bot = false
	o.bot = false
	o.root = 999.0        # o alvo fica parado e não revida, para a cena mostrar só o Boreas
	o.lock = 999.0
	o.stun = 999.0
	sim.mira3d = func() -> Vector2: return mira
	await _esperar(3.0)
	if sim.zone_manager != null:
		sim.zone_manager.tempo = 0.0
	var longe := Vector2(135.0, 0.0)
	await _cena("parado", 2.4, longe, longe, func(): pass)
	await _cena("basico", 1.5, longe, longe, func(): Input.action_press(CTRL.A("ataque")))
	await _cena("q", 1.4, longe, longe, func(): sim.queue_press(m, "q"))
	await _cena("e", 1.6, longe, Vector2(75.0, 0.0), func(): sim.queue_press(m, "e"))
	await _cena("r", 2.6, longe, longe, func(): sim.queue_press(m, "r"))
	await _cena("shift", 1.0, longe, longe, func(): sim.queue_press(m, "s"))
	await _cena("corrida", 1.6, longe, longe, func(): Input.action_press(CTRL.A("dir")))
	await _cena("corrida_costas", 1.6, longe, Vector2(0, -150), func(): Input.action_press(CTRL.A("cima")))
	await _cena("dano", 1.0, longe, longe, func(): sim.dmg(m, 60.0, o))
	await _cena("morte", 2.4, longe, longe, func(): sim.dmg(m, 99999.0, o))
	quit(0)
