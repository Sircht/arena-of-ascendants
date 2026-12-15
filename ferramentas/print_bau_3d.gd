extends SceneTree
# Prints e quadros do GIF do baú de cartas 3D (arena3d/bau_3d.gd) na partida real.
# Uso: godot --path . --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/print_bau_3d.gd -- <pasta>
# Gera bau_fechado.png, bau_abrindo.png, bau_aberto.png e gif/quadro_NNN.png
# (baú cai, herói fica em cima, tampa abre, estouro de moedas).

var cena
var out := "user://prints-bau3d"
var frames := 0
var encenado := false
var passo := 0
var espera := 0
var quadro := 0
const PPM := 24.0
const CENTRO := Vector2(468, 334)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("gif"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 2, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _encenar() -> void:
	var sim = cena.sim
	sim.set_process(false)
	cena.set_process(false)
	sim.state = "play"
	sim.mode = "ffa"
	sim.card_open = false
	sim.card_opts = []
	for i in range(sim.P.size()):
		var m = sim.P[i]
		m.hp = m.maxhp
		m.x = CENTRO.x + (2.2 * PPM if i == 0 else 3000.0)
		m.y = CENTRO.y + (1.2 * PPM if i == 0 else 3000.0)
		m.ax = m.x - 200.0
		m.ay = m.y
	sim.fx.banners.clear()
	cena._passo_fog()
	cena._suavizar_fog(1.0)
	sim.bau = {"x": CENTRO.x, "y": CENTRO.y, "cai": 0.0, "abre": 0.0, "quem": null}
	var m0 = sim.P[0]
	cena.largura_override = 13.0
	cena.cam_alvo = Vector3(0.6, 0, 0.4)
	cena._atualizar_camera(1.0)
	cena.cam_alvo = Vector3(0.6, 0, 0.4)
	cena._atualizar_camera(1.0)


func _corpos(dt: float) -> void:
	var sim = cena.sim
	for i in range(cena.corpos.size()):
		var ve: bool = i < sim.P.size() and sim.P[i].hp > 0.0 and absf(sim.P[i].x - CENTRO.x) < 2000.0
		cena.corpos[i].visible = ve
		if ve:
			cena._sincronizar_corpo(cena.corpos[i], sim.P[i], dt)


func _salvar(nome: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _process(dt: float) -> bool:
	frames += 1
	if not encenado:
		if cena.carregando or cena.sim == null or cena.sim.P.size() < 2 or cena.bau3d == null:
			return false
		_encenar()
		encenado = true
		return false
	var sim = cena.sim
	sim.set_process(false)
	cena.set_process(false)
	espera += 1
	# roteiro: cai (0-30), fechado (foto), abre (40-100, foto no meio), estouro (110-150)
	if passo <= 110:
		var cai := clampf(passo / 30.0, 0.0, 1.0)
		var abre: float = clampf((passo - 40) / 60.0, 0.0, 1.0) * sim.ccfg("bau_segundos_para_abrir", 2.5)
		sim.bau = {"x": CENTRO.x, "y": CENTRO.y, "cai": cai, "abre": abre, "quem": sim.P[0] if abre > 0.0 else null}
	elif passo == 111:
		sim.bau = {}
	cena.bau3d.atualizar(sim, dt)
	_corpos(dt)
	if passo >= 36 and passo < 42:
		_salvar("bau_fechado.png")
	if passo >= 84 and passo < 90:
		_salvar("bau_abrindo.png")
	if passo >= 120 and passo < 126:
		_salvar("bau_aberto.png")
	if passo >= 8 and passo % 2 == 0:
		_salvar("gif/quadro_%03d.png" % quadro)
		quadro += 1
	passo += 3
	if passo > 152:
		print("prints do bau prontos em ", out)
		return true
	return false
