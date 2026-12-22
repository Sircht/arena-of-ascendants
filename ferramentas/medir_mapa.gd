extends SceneTree
# Mede o peso do mapa numa partida de verdade (jogo_base, 8 lutadores): FPS, draw calls,
# triângulos, objetos e nós. Serve para comparar antes/depois de mexer no mapa.
# Uso (precisa de tela; não roda em --headless):
#   godot --path . --resolution 1280x720 -s res://ferramentas/medir_mapa.gd -- --saida /pasta/medida.json
# Com --fotos /pasta grava também um PNG de cada vista, na câmera real, com HUD e fog.
# --rapido usa poucos quadros (só para olhar as fotos; não serve para comparar tempo).
# A simulação fica parada e a câmera visita o centro, os 4 quadrantes e os 2 spawns de time,
# sempre nas mesmas posições relativas, para o resultado não depender da luta.

var quadros := 12          # quadros medidos em cada vista
var assentar := 8         # quadros descartados depois de trocar de vista
var vistas := {"centro": Vector2(0, 0.02), "jardim": Vector2(-0.62, -0.62), "gelo": Vector2(0.62, -0.62),
	"deserto": Vector2(-0.62, 0.62), "lava": Vector2(0.62, 0.62), "norte": Vector2(0, -0.62), "oeste": Vector2(-0.8, 0)}

var cena
var fila: Array = vistas.keys()
var quadro := 0
var t0 := 0
var soma := {}
var saida := ""
var fotos := ""
var medidas := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--saida")
	if i >= 0 and i + 1 < args.size():
		saida = args[i + 1]
	i = args.find("--fotos")
	if i >= 0 and i + 1 < args.size():
		fotos = args[i + 1]
	i = args.find("--vistas")   # outros lugares, em metros: --vistas claustro:-12:-24,cais:-10:41
	if i >= 0 and i + 1 < args.size():
		vistas = {}
		for v in args[i + 1].split(","):
			var q := v.split(":")
			vistas[q[0]] = Vector2(float(q[1]), float(q[2])) / 52.5
		fila = vistas.keys()
	if "--rapido" in args:
		quadros = 1
		assentar = 4
	seed(77)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false, "foe_cls": ["war", "arc", "mag", "dk", "brom", "ves", "atlas"]})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _process(_dt: float) -> bool:
	if cena.carregando:
		return false
	if fila.is_empty():
		_relatorio()
		return true
	var agora := Time.get_ticks_usec()
	if quadro == 0:
		cena.sim.set_process(false)
		if cena.sim.P.is_empty():
			cena.sim.start_round()   # pula versus e cartas
		cena.sim.card_open = false
		cena.sim.state = "play"
		cena.sim.sync_telas()   # fecha a tela de versus
		var v: Vector2 = vistas[fila[0]]
		var p = cena.sim.P[0]
		p.x = cena.CENTRO.x + v.x * cena.mapa.larg * 0.5 * cena.PPM
		p.y = cena.CENTRO.y + v.y * cena.mapa.prof * 0.5 * cena.PPM
		p.ax = p.x
		p.ay = p.y
		cena.cam_alvo = cena._mundo(p.x, p.y)
		cena._atualizar_camera(1.0)
		soma = {"ms": 0.0, "draw": 0.0, "tri": 0.0, "obj": 0.0}
	elif quadro > assentar:
		soma["ms"] += (agora - t0) / 1000.0
		soma["draw"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		soma["tri"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		soma["obj"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	cena.sim.fx.banners.clear()          # letreiro e legenda não tapam a foto
	cena.sim.legenda_helmy = ""
	cena.sim.queue_redraw()   # HUD e mira acompanham a câmera mesmo com a simulação parada
	t0 = agora
	quadro += 1
	if quadro > assentar + quadros:
		for k in soma:
			soma[k] /= quadros
		if fotos != "":
			root.get_texture().get_image().save_png("%s/%s.png" % [fotos, fila[0]])
		medidas[fila.pop_front()] = soma
		quadro = 0
	return false


func _relatorio() -> void:
	var malhas := 0
	var multi := 0
	var instancias := 0
	var pilha: Array = [cena.mapa]
	var nos := 0
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		pilha.append_array(n.get_children())
		nos += 1
		if n is MultiMeshInstance3D:
			multi += 1
			instancias += (n as MultiMeshInstance3D).multimesh.instance_count
		elif n is MeshInstance3D:
			malhas += 1
	var t := Time.get_ticks_usec()
	for i in range(60):   # 5 passos oscilavam 50% de uma vez para outra
		cena._passo_fog()
		cena._suavizar_fog(0.1)
	var fog_ms := (Time.get_ticks_usec() - t) / 60000.0
	var r := {"mapa_m": [cena.mapa.larg, cena.mapa.prof], "placa": RenderingServer.get_video_adapter_name(),
		"nos_do_mapa": nos, "malhas_soltas": malhas, "multimesh": multi, "instancias_multimesh": instancias,
		"colisoes": cena.sim.obstacles.size(), "fog_ms_por_passo": fog_ms,
		"vram_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		"vistas": medidas}
	print("%-9s %8s %7s %8s %10s %8s" % ["vista", "ms", "FPS", "draw", "triângulos", "objetos"])
	for v in medidas:
		var m: Dictionary = medidas[v]
		print("%-9s %8.1f %7.1f %8.0f %10.0f %8.0f" % [v, m["ms"], 1000.0 / m["ms"], m["draw"], m["tri"], m["obj"]])
	print("nós %d, malhas soltas %d, multimesh %d (%d instâncias), colisões %d, fog %.2f ms, VRAM %.0f MB, placa %s" % [
		nos, malhas, multi, instancias, r["colisoes"], fog_ms, r["vram_mb"], r["placa"]])
	if saida != "":
		var f := FileAccess.open(saida, FileAccess.WRITE)
		f.store_string(JSON.stringify(r, " "))
