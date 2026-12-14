extends SceneTree
# Prova do alinhamento hitbox / origem das skills / eixo do modelo na Ascensão 3D, com o debug F4
# ligado: para cada herói, anda e mira nas 8 direções, faz o dash e atira o básico e o Q.
# Imprime os desvios (px de tela) e salva quadros para GIF em <pasta>/quadros.
#   xvfb-run godot --path . --resolution 1600x900 -s res://ferramentas/print_alinhamento.gd -- <pasta> [herois]
const DIRS := 8
var pasta := "/tmp/alinhamento"
var herois: Array = ["war", "arc", "mag", "dk", "brom", "ves"]
var cena
var f := 0
var hi := 0
var passo := 0
var t_passo := 0
var pior := {"erro_2d_px": 0.0, "erro_2d_300px": 0.0, "raiz_m": 0.0, "tronco_m": 0.0, "erro_2d_antigo_px": 0.0, "erro_area_300px": 0.0}
var n_quadro := 0
var alvo_mira := Vector2.ZERO
const CTRL := preload("res://nucleo/controles.gd")

func _mira() -> Vector2:
	return alvo_mira

func _teclas(d: Vector2, atirar: bool) -> void:
	for par in [["esq", d.x < -0.3], ["dir", d.x > 0.3], ["cima", d.y < -0.3], ["baixo", d.y > 0.3], ["ataque", atirar]]:
		if par[1]:
			Input.action_press(CTRL.A(par[0]))
		else:
			Input.action_release(CTRL.A(par[0]))

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	if a.size() > 1:
		herois = a[1].split(",")
	DirAccess.make_dir_recursive_absolute(pasta + "/quadros")
	_abrir(herois[0])

func _abrir(c: String) -> void:
	Engine.set_meta("arena3d_partida", {"acc_name": "", "f_name": "Teste", "my_cls": c, "diff": 0, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	passo = 0
	t_passo = 0

func _process(_dt: float) -> bool:
	f += 1
	if cena.sim != null and cena.sim.card_opts.size() > 0:
		cena.sim.choose_card(0)   # a escolha de carta tapa a arena: pega a primeira
	if cena.carregando or cena.sim == null or cena.sim.state != "play" or cena.sim.P.size() < 2:
		return false
	var sim = cena.sim
	var m = sim.P[0]
	if cena._debug_alinhamento == null:
		cena.ligar_debug_alinhamento(true)
		sim.mira3d = Callable(self, "_mira")
		# longe do canto (0, 0) do mapa: era ali que o desenho 2D ficava certo
		m.x = sim.CENTER.x - 40.0
		m.y = sim.CENTER.y - 20.0
		var b = sim.P[1]
		b.x = m.x + 200.0
		b.y = m.y
		b.ai_pausa = 999.0
	var b = sim.P[1]
	b.hp = b.maxhp
	m.hp = m.maxhp
	t_passo += 1
	var etapa := passo
	if etapa < DIRS:
		var ang := TAU * etapa / DIRS
		var d := Vector2(cos(ang), sin(ang))
		alvo_mira = Vector2(m.x, m.y) + d * 200.0
		_teclas(d if t_passo < 14 else Vector2.ZERO, t_passo >= 18 and t_passo < 22)
		if t_passo == 10:
			sim.queue_press(m, "s")   # dash nesta direção
	elif etapa == DIRS:
		_teclas(Vector2.ZERO, false)
		alvo_mira = Vector2(b.x, b.y)
		if t_passo == 4:
			sim.queue_press(m, "q")
	var r: Dictionary = cena._debug_alinhamento.medir(cena, m)
	if OS.has_environment("ALIN_DEBUG") and f % 3 == 0:
		print("f%d passo%d t%d pos(%.0f,%.0f) e2d=%.1f raiz=%.2f tronco=%.2f" % [f, passo, t_passo, m.x, m.y, r["erro_2d_px"], r.get("raiz_m", -1.0), r.get("tronco_m", -1.0)])
	# o 1º quadro depois do teletransporte ainda tem o corpo 3D na posição antiga: não conta
	var assentado: bool = not (passo == 0 and t_passo < 3)
	for k in ["erro_2d_px", "erro_2d_300px", "erro_area_300px", "raiz_m", "tronco_m"]:
		if assentado and r.has(k):
			pior[k] = maxf(pior[k], float(r[k]))
	# como era antes: aproximação linear no canto (0, 0) do mapa
	var proj := func(x: float, y: float) -> Vector2:
		return cena.cam.unproject_position(cena._mundo(x, y))
	var antigo: Transform2D = Transform2D(
		(proj.call(100.0, 0.0) - proj.call(0.0, 0.0)) / 100.0, (proj.call(0.0, 100.0) - proj.call(0.0, 0.0)) / 100.0, proj.call(0.0, 0.0))
	pior["erro_2d_antigo_px"] = maxf(pior["erro_2d_antigo_px"], (antigo * Vector2(m.x, m.y)).distance_to(r["chao"]))
	if f % 2 == 0:
		n_quadro += 1
		root.get_texture().get_image().save_png("%s/quadros/%s_%04d.png" % [pasta, herois[hi], n_quadro])
	if t_passo == 24 and passo < DIRS:
		root.get_texture().get_image().save_png("%s/%s_dir%d.png" % [pasta, herois[hi], passo])
	if (passo < DIRS and t_passo >= 26) or (passo == DIRS and t_passo >= 30):
		passo += 1
		t_passo = 0
	if passo > DIRS:
		print("ALINHAMENTO %s: %s" % [herois[hi], JSON.stringify(pior)])
		hi += 1
		cena.queue_free()
		if hi >= herois.size():
			return true
		pior = {"erro_2d_px": 0.0, "erro_2d_300px": 0.0, "raiz_m": 0.0, "tronco_m": 0.0, "erro_2d_antigo_px": 0.0, "erro_area_300px": 0.0}
		_abrir(herois[hi])
	return false
