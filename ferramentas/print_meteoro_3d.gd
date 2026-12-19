extends SceneTree
# Prints e quadros do GIF do meteoro 3D (arena3d/meteoro_3d.gd) caindo na partida.
# Uso: godot --path . --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/print_meteoro_3d.gd -- <pasta>
# Gera meteoro_aviso.png, meteoro_caindo.png, meteoro_impacto.png e gif/quadro_NNN.png
# (aviso enchendo, pedra descendo com rastro, impacto e cratera).

var cena
var out := "user://prints-meteoro3d"
var encenado := false
var quadro := 0
const PPM := 24.0
const CENTRO := Vector2(468, 334)
const ALVO := Vector2(0.4, 3.2)     # metros, perto do altar
const HEROI := Vector2(-2.4, 6.0)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else out
	DirAccess.make_dir_recursive_absolute(out.path_join("gif"))
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 2, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _px(m: Vector2) -> Vector2:
	return CENTRO + m * PPM


func _salvar(nome: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _process(dt: float) -> bool:
	if not encenado:
		if cena.carregando or cena.sim == null or cena.sim.P.size() < 2 or cena.meteoro3d == null:
			return false
		var sim = cena.sim
		sim.set_process(false)
		cena.set_process(false)
		sim.state = "play"
		sim.card_open = false
		sim.card_opts = []
		for i in range(sim.P.size()):
			var m = sim.P[i]
			m.hp = m.maxhp
			m.x = _px(HEROI).x if i == 0 else CENTRO.x + 3000.0
			m.y = _px(HEROI).y if i == 0 else CENTRO.y + 3000.0
			m.ax = m.x + 100.0
			m.ay = m.y
		sim.fx.banners.clear()
		cena._passo_fog()
		cena._suavizar_fog(1.0)
		cena.largura_override = 13.5
		cena.cam_alvo = Vector3(0, 0, 4.2)
		cena._atualizar_camera(1.0)
		cena.cam_alvo = Vector3(0, 0, 4.2)
		cena._atualizar_camera(1.0)
		encenado = true
		return false
	var sim = cena.sim
	sim.set_process(false)
	cena.set_process(false)
	var aviso: float = sim.ccfg("meteoro_aviso", 1.3)
	# linha do tempo: 0..39 queda (1,3s a 30fps), 40 impacto, depois cratera
	if quadro <= 39:
		sim.meteoros = [{"x": _px(ALVO).x, "y": _px(ALVO).y, "t": aviso * quadro / 39.0}]
	else:
		sim.meteoros = []
	cena.meteoro3d.visible = true
	cena.meteoro3d.atualizar(sim, dt)
	sim.fx.banners.clear()   # sem faixa de abertura na frente do meteoro
	sim.queue_redraw()       # o desenho 2D só sai da tela redesenhando
	for i in range(cena.corpos.size()):
		var ve: bool = i < sim.P.size() and i == 0
		cena.corpos[i].visible = ve
		if ve:
			cena._sincronizar_corpo(cena.corpos[i], sim.P[i], dt)
	_salvar("gif/quadro_%03d.png" % quadro)
	if quadro == 14:
		_salvar("meteoro_aviso.png")
	elif quadro == 33:
		_salvar("meteoro_caindo.png")
	elif quadro == 44:
		_salvar("meteoro_impacto.png")
	quadro += 1
	return quadro > 70
