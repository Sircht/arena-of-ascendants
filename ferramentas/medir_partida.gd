extends SceneTree
# Mede a entrada na partida e os engasgos da primeira luta, sempre com os mesmos heróis:
#   1) quanto tempo até a tela de loading aparecer e até a partida ficar jogável;
#   2) os primeiros segundos de luta;
#   3) cada skill de cada herói, primeira vez contra segunda vez. A diferença é o engasgo de
#      primeira exibição (shader compilando, imagem subindo para a placa).
# Uso (cache de shader vazio, como na primeira vez do jogador):
#   MESA_SHADER_CACHE_DISABLE=true XDG_DATA_HOME=/tmp/vazio godot --path . --resolution 480x270 \
#     -s res://ferramentas/medir_partida.gd -- <pasta> [rotulo]

const HEROIS := ["war", "atlas", "daiken", "ves"]
const SKILLS := ["b", "q", "e", "s", "r"]
const LIMITE_MS := 60.0       # quadro acima do normal que conta como travamento
const JANELA_S := 0.8          # quanto observa depois de cada skill
var pasta := "/tmp/medir-partida"
var rotulo := "medida"
var cena
var sim
var rel := {}
var _t0 := 0
var _ultimo := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: pasta = a[0]
	if a.size() > 1: rotulo = a[1]
	DirAccess.make_dir_recursive_absolute(pasta)
	Engine.max_fps = 0
	seed(7)
	_rodar()


func _quadro() -> float:
	await process_frame
	var agora := Time.get_ticks_usec()
	var ms := (agora - _ultimo) / 1000.0
	_ultimo = agora
	return ms


func _tela_visivel() -> bool:
	if cena.get("tela_loading") != null:
		return cena.tela_loading.is_visible_in_tree()
	return cena.sim != null and cena.sim.tela_versus != null and cena.sim.tela_versus.is_visible_in_tree()


func _foto(nome: String) -> void:
	root.get_texture().get_image().save_png(pasta.path_join("%s_%s.png" % [rotulo, nome]))


# ninguém morre, a zona não fecha e nenhuma carta cobre a tela durante a medida
func _segurar() -> void:
	sim.card_open = false
	sim.rodada_t = 0.0
	sim.zone_manager.tempo = 0.0
	for o in sim.P:
		o.hp = o.maxhp
		o.stun = 0.0


func _resumo(l: Array) -> Dictionary:
	var soma := 0.0
	var pior := 0.0
	for v in l:
		soma += v
		pior = maxf(pior, v)
	return {"quadros": l.size(), "media_ms": snappedf(soma / maxi(1, l.size()), 0.1), "fps_medio": snappedf(1000.0 * l.size() / maxf(1.0, soma), 0.1), "pior_ms": snappedf(pior, 0.1), "pior_fps": snappedf(1000.0 / maxf(1.0, pior), 0.1)}


func _rodar() -> void:
	# caminho de verdade: jogo aberto no menu, botão Jogar, partida (sem entrar em conta nenhuma)
	change_scene_to_file("res://main.tscn")
	for i in range(4):
		await process_frame
	var menu = current_scene
	menu.acc_name = "Saint"
	menu.f_name = "Saint"
	menu.my_cls = HEROIS[0]
	menu.enemy_cls = HEROIS[1]
	menu.foe_cls = HEROIS.slice(1)
	menu.ally_cls = []
	menu.ffa_n = HEROIS.size()
	menu.ffa_duplas = false
	menu.mode = "ffa"
	menu.match_vs = "bots"
	menu.diff = 1
	_t0 = Time.get_ticks_msec()
	_ultimo = Time.get_ticks_usec()
	menu.begin()
	menu = null
	while current_scene == null or not ("carregando" in current_scene):
		await process_frame
	cena = current_scene
	# placa de vídeo simulada (sem GPU): menos pontos 3D para o quadro normal não esconder o engasgo
	root.scaling_3d_scale = 0.25
	RenderingServer.directional_shadow_atlas_set_size(256, true)
	var fotos := 0
	var pior_loading := 0.0
	while true:
		pior_loading = maxf(pior_loading, await _quadro())
		var t := Time.get_ticks_msec() - _t0
		if not rel.has("tela_apareceu_ms") and _tela_visivel():
			rel["tela_apareceu_ms"] = t
		if t > fotos * 4000 and fotos < 12:
			fotos += 1
			_foto("loading_%02d" % fotos)
		if cena.sim != null and cena.sim.state == "play" and not cena.carregando and not _tela_visivel():
			rel["jogavel_ms"] = t
			break
		if t > 150000:
			push_error("medir_partida: a partida não começou")
			quit(1)
			return
	rel["pior_quadro_loading_ms"] = snappedf(pior_loading, 0.1)
	rel["etapas_ms"] = cena.tempos_loading
	sim = cena.sim
	var inicio: Array = []
	var fim := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < fim:
		_segurar()
		inicio.append(await _quadro())
	_foto("partida")
	print("PRIMEIROS ", _resumo(inicio), " quadros ", inicio.map(func(v): return int(v)))
	print("ETAPAS ", rel)
	print("CUSTO cpu ", Performance.get_monitor(Performance.TIME_PROCESS), " chamadas ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " primitivas ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " nós ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	rel["primeiros_5s"] = _resumo(inicio)
	var p0 = sim.P[0]
	for o in sim.P:
		o.bot = false
	# mapa escondido só nesta parte: sobra o custo dos heróis e das skills, que é o que se quer ver
	cena.mapa.visible = false
	for filho in cena.get_children():
		if filho is CanvasLayer or filho == cena.ambiente:
			filho.set("visible", false)
	var primeiras: Array = []
	var segundas: Array = []
	var travou: Array = []
	for i in range(sim.P.size()):
		var m = sim.P[i]
		for k in SKILLS:
			var pior := [0.0, 0.0]
			for vez in range(2):
				for o in sim.P:
					o.x = p0.x + 60.0 * cos(TAU * sim.P.find(o) / sim.P.size()) if o != p0 else p0.x
					o.y = p0.y + 60.0 * sin(TAU * sim.P.find(o) / sim.P.size()) if o != p0 else p0.y
				var alvo = sim.P[1] if i == 0 else p0
				m.ax = alvo.x
				m.ay = alvo.y
				m.f = Vector2(alvo.x - m.x, alvo.y - m.y).angle()
				for c in m.cd:
					m.cd[c] = 0.0
				m.ult = 100.0
				m.lock = 0.0
				for espera in range(3):
					_segurar()
					await _quadro()
				sim.queue_press(m, k)
				var ate := Time.get_ticks_msec() + int(JANELA_S * 1000.0)
				while Time.get_ticks_msec() < ate:
					_segurar()
					var ms: float = await _quadro()
					pior[vez] = maxf(pior[vez], ms)
					(primeiras if vez == 0 else segundas).append(ms)
			print("SKILL ", m.cls, ".", k, " ", pior)
			if pior[0] - pior[1] > LIMITE_MS:
				travou.append("%s.%s %d ms (2ª vez %d ms)" % [m.cls, k, int(pior[0]), int(pior[1])])
	rel["skills_primeira_vez"] = _resumo(primeiras)
	rel["skills_segunda_vez"] = _resumo(segundas)
	var normal: float = rel["skills_segunda_vez"]["media_ms"]
	rel["travamentos_primeira_vez"] = primeiras.filter(func(v): return v > normal + LIMITE_MS).size()
	rel["travamentos_segunda_vez"] = segundas.filter(func(v): return v > normal + LIMITE_MS).size()
	rel["tempo_travado_primeira_ms"] = int(primeiras.filter(func(v): return v > normal + LIMITE_MS).reduce(func(a, b): return a + b, 0.0))
	rel["skills_que_travaram"] = travou
	rel["memoria_mb"] = int(OS.get_static_memory_usage() / 1048576.0)
	rel["memoria_video_mb"] = int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	var f := FileAccess.open(pasta.path_join(rotulo + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(rel, "\t"))
	print("MEDIDA ", JSON.stringify(rel, "  "))
	quit()
