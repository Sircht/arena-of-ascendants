extends SceneTree
# Prova da altura da placa por tamanho do personagem: compacto, médio,
# alto e Colosso lado a lado no mesmo enquadramento, mais quadros do Brom
# virando Colosso e voltando e do Aion trocando de forma.
# Uso: xvfb-run godot --path . --resolution 1600x900 \
#   -s res://ferramentas/print_altura_placa.gd -- <pasta>

var cena
var so_gif := false
var so_elenco := false  # "elenco": uma foto com os 10 heróis juntos
var so_barra := false   # "barra" no 2º argumento: só as fotos da barra de vida, todos os heróis
var out := "/tmp/altura-placa"
const LINHA := ["atlas", "daiken", "ves", "arc", "dk", "brom"]
const DESLOC := [0.0, -150.0, -90.0, -30.0, 42.0, 112.0]
const NOMES := {"daiken": "Daiken", "ves": "Vesper", "arc": "Lyra", "dk": "Nocthar",
	"atlas": "Atlas", "brom": "Brom", "aion": "Aion",
	"war": "Valeron", "mag": "Boreas", "vorana": "Vorana", "mori": "Mori"}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	so_barra = args.size() > 1 and args[1] == "barra"
	so_elenco = args.size() > 1 and args[1] == "elenco"
	so_gif = args.size() > 1 and args[1] == "gif"
	DirAccess.make_dir_recursive_absolute(out.path_join("quadros"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "O Eterno", "my_cls": "atlas", "diff": 1, "ffa_n": 10 if so_elenco else 6})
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
	if so_elenco:
		await _elenco(sim)
		quit(0)
		return
	if so_barra:
		await _barra(sim)
		quit(0)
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


# Todos os heróis com a barra: parados de frente, de lado e de costas, passivas enchendo, buffs,
# escudo, frio e o Colosso.
func _barra(sim) -> void:
	var fotos := [
		["1-frente", LINHA, PI * 0.5, false], ["2-passivas", ["mag", "aion", "war", "vorana", "atlas", "brom"], PI * 0.5, false],
		["3-lado", LINHA, 0.0, true], ["4-costas", LINHA, -PI * 0.5, false]]
	for f in fotos:
		for q in range(24):
			_arrumar(sim, f[1])
			for i in range(6):
				var m = sim.P[i]
				m.f = f[2]
				m.ax = m.x + cos(m.f) * 60.0
				m.ay = m.y + sin(m.f) * 60.0
				m.team = 0 if i < 3 else 1
				m.rage_t = 8.0 if f[3] and m.cls == "brom" else 0.0
				m.boreas_ritmo = 3
				m.boreas_ritmo_t = 1.0
				m.aion_areia = 5
				m.atlas_placas = 2
				m.ghost_hp = m.hp + m.maxhp * (0.12 if i == 3 else 0.0)
				m.cold = 2.0 if i == 1 else 0.0
				m.buff_dano_t = 5.0 if i == 2 else 0.0
				m.buff_vel_t = 5.0 if i == 2 else 0.0
			await process_frame
		await RenderingServer.frame_post_draw
		_salvar("print-barra-%s.png" % f[0])


# Os 10 heróis em duas filas, sem luta: você (verde), aliados (azul) e inimigos (vermelho).
const ELENCO := ["aion", "mag", "atlas", "brom", "war", "ves", "arc", "daiken", "dk", "vorana", "mori"]


func _elenco(sim) -> void:
	for q in range(150):   # tempo para os efeitos do começo da luta sumirem
		sim.areas.clear()
		sim.proj.clear()
		sim.txt.clear()
		sim.fx.banners.clear()
		sim.rodada_t = 0.0
		if sim.zone_manager != null:
			sim.zone_manager.tempo = 0.0
		for i in range(mini(10, sim.P.size())):
			var m = sim.P[i]
			for campo in ["stun", "root", "slow", "frz", "cold", "dash", "seq_left", "mx", "my", "vx", "vy", "kx", "ky",
					"aion_marcado_t", "ves_marcado_t", "lyra_marca_t", "buff_dano_t", "buff_vel_t", "regen_t", "invis_t", "rage_t", "reveal_t"]:
				m.set(campo, 0.0)
			m.bot = false
			for tecla in ["fire", "eh", "pq", "pe", "pr", "pf", "ps"]:
				m.set(tecla, false)
			m.ai_pausa = 999.0
			m.atlas_corrida_t = -1.0
			m.atlas_parado_t = 0.0
			m.buf = {} if m.buf is Dictionary else m.buf
			m.lock = 0.5
			m.seq = []
			m.cls = ELENCO[i]
			m.pname = NOMES[ELENCO[i]]
			m.title = ""
			m.team = 0 if i < 5 else 1
			# a câmera segue o primeiro: ele fica no meio da fila da frente
			m.x = cena.CENTRO.x + [0.0, -1.0, 1.0, -2.0, 2.0][i % 5] * 90.0
			m.y = cena.CENTRO.y + (104.0 if i < 5 else -4.0)
			m.f = PI * 0.5
			m.ax = m.x
			m.ay = m.y + 60.0
			m.hp = m.maxhp * [0.8, 0.64, 0.9, 0.45, 1.0, 0.7, 0.35, 0.55, 0.85, 0.6][i]
			m.ghost_hp = m.hp + (m.maxhp * 0.12 if i == 6 else 0.0)
			m.escudo = m.maxhp * 0.2 if i == 7 else 0.0
			m.escudo_t = 9.0 if i == 7 else 0.0
			m.aion_areia = 4
			m.boreas_ritmo = 3
			m.boreas_ritmo_t = 1.0
			m.atlas_placas = 2
		sim.adm_zoom_livre = true
		sim.view_zoom = 1.05
		sim.view_zoom_target = 1.05
		cena.cam_alvo = cena._mundo(cena.CENTRO.x, cena.CENTRO.y + 35.0)
		await process_frame
	await RenderingServer.frame_post_draw
	_salvar("print-barra-elenco.png")
