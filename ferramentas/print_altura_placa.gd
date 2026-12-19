extends SceneTree
# Prova da altura da placa por tamanho do personagem: compacto, médio,
# alto e Colosso lado a lado no mesmo enquadramento, mais quadros do Brom
# virando Colosso e voltando e do Aion trocando de forma.
# Uso: xvfb-run godot --path . --resolution 1600x900 \
#   -s res://ferramentas/print_altura_placa.gd -- <pasta>

var cena
var so_gif := false
var out := "/tmp/altura-placa"
const LINHA := ["atlas", "daiken", "ves", "arc", "dk", "brom"]
const DESLOC := [0.0, -150.0, -90.0, -30.0, 42.0, 112.0]
const NOMES := {"daiken": "Daiken", "ves": "Vesper", "arc": "Lyra", "dk": "Nocthar",
	"atlas": "Atlas", "brom": "Brom", "aion": "Aion"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	so_gif = args.size() > 1 and args[1] == "gif"
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "O Eterno", "my_cls": "atlas", "diff": 1, "ffa_n": 6})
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


func _salvar(nome: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _arrumar(sim, classes: Array) -> void:
	var base: Vector2 = cena.CENTRO + Vector2(0.0, 40.0)
	for i in range(sim.P.size()):
		var m = sim.P[i]
		m.bot = false
		m.team = sim.P[0].team
		m.ai_pausa = 999.0
		m.stun = 0.0
		m.root = 0.0
		m.seq = []
		m.seq_left = 0.0
		m.mx = 0.0
		m.my = 0.0
		m.vx = 0.0
		m.vy = 0.0
		m.fire = false
		if i < classes.size():
			m.cls = classes[i]
			m.pname = NOMES.get(classes[i], classes[i])
			m.title = "O Eterno" if i == 0 else ""
			m.x = base.x + DESLOC[i]
			m.y = base.y + (18.0 if i % 2 == 1 else 0.0)
			m.f = PI * 0.5
			m.hp = m.maxhp * (0.55 + 0.07 * float(i))
			m.ghost_hp = m.hp
			m.escudo = m.maxhp * 0.18 if classes[i] == "daiken" else 0.0
			m.escudo_t = 99.0 if classes[i] == "daiken" else 0.0
		else:
			m.x = cena.CENTRO.x + 900.0
			m.y = cena.CENTRO.y + 600.0
	cena.cam_alvo = cena._mundo(base.x, base.y)
	sim.adm_zoom_livre = true
	sim.view_zoom = 1.45
	sim.view_zoom_target = 1.45
	sim.rodada_t = 0.0
	sim.fx.banners.clear()
	sim.txt.clear()
	if sim.zone_manager != null:
		sim.zone_manager.tempo = 0.0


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
		push_error("print_altura_placa: partida não começou")
		quit(1)
		return
	if so_gif:
		await _gif(sim)
		quit(0)
		return
	# linha de tamanhos: compacto, médio, alto e Brom normal
	for q in range(18):
		_arrumar(sim, LINHA)
		await process_frame
	await RenderingServer.frame_post_draw
	_salvar("print-altura-placa-linha.png")
	# Brom Colosso na mesma linha
	for q in range(18):
		_arrumar(sim, LINHA)
		sim.P[5].rage_t = 8.0
		await process_frame
	await RenderingServer.frame_post_draw
	_salvar("print-altura-placa-colosso.png")
	await _gif(sim)
	quit(0)


func _gif(sim) -> void:
	# GIF: Brom vira Colosso, volta, e o Aion troca de forma ao lado
	var classes2 := ["atlas", "brom", "aion", "daiken"]
	for q in range(120):
		_arrumar(sim, classes2)
		var brom = sim.P[1]
		var aion = sim.P[2]
		brom.rage_t = 8.0 if q >= 20 and q < 70 else 0.0
		aion.aion_forma = 1 if q >= 82 else 0
		# andar devagar para provar placa estável em movimento
		for i in range(4):
			sim.P[i].x += sin(float(q) * 0.05 + float(i)) * 0.35
		await process_frame
		if q % 2 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			img.save_png(out.path_join("quadros/q%03d.png" % (q / 2)))
	print("quadros salvos em ", out.path_join("quadros"))
