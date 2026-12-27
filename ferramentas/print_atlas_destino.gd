extends SceneTree
# Evidencia do atlas das skills nascendo no centro/destino da skill, nao no heroi.
# Encena as skills reais: heroi a esquerda, mira/destino a direita, e imprime a
# posicao do pedido "atlas" na fila para conferir contra heroi e destino.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_atlas_destino.gd -- <pasta>

var cena
var out := "user://prints-atlas-destino"
var rotulo: Label


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": "war", "diff": 1, "ffa_n": 2})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	var camada := CanvasLayer.new()
	camada.layer = 100
	root.add_child(camada)
	rotulo = Label.new()
	rotulo.position = Vector2(28, 88)
	rotulo.add_theme_font_size_override("font_size", 30)
	rotulo.add_theme_color_override("font_color", Color(1, 0.9, 0.72))
	rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	rotulo.add_theme_constant_override("shadow_offset_x", 3)
	rotulo.add_theme_constant_override("shadow_offset_y", 3)
	camada.add_child(rotulo)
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
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(nome + ".png"))
	print("print: ", nome)


func _esperar(segundos: float) -> void:
	var fim := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fim:
		await process_frame


func _limpar(sim) -> void:
	sim.areas.clear()
	sim.traps.clear()
	sim.walls.clear()
	sim.proj.clear()
	sim.fx.vfx3d_fila.clear()
	sim.fx._atlas_ativos.clear()
	sim.fx.rings.clear()
	sim.fx.slashes.clear()
	sim.fx.limpar_partes()
	sim.fx.anims.clear()
	sim.fx.sprs.clear()
	sim.fx.ghosts.clear()
	sim.fx.lights.clear()
	sim.fx.banners.clear()
	if cena._vfx_piloto != null:
		for e in cena._vfx_piloto._efeitos:
			e["no"].queue_free()
		cena._vfx_piloto._efeitos.clear()
	sim.chat_open = false
	sim.rodada_t = 0.0
	sim.zone_manager.tempo = 0.0


func _preparar(sim, cls: String, origem: Vector2, destino: Vector2) -> void:
	var m = sim.P[0]
	var outro = sim.P[1]
	_limpar(sim)
	m.cls = cls
	m.bot = false
	m.hp = m.maxhp
	m.x = origem.x
	m.y = origem.y
	m.z = 0.0
	m.f = 0.0
	m.ax = destino.x
	m.ay = destino.y
	m.mx = 0.0
	m.my = 0.0
	m.ult = 100.0
	m.lock = 0.0
	m.root = 0.0
	m.stun = 0.0
	m.dash = 0.0
	m.inv = 0.0
	m.invis_t = 0.0
	m.mark_t = 0.0
	m.combo = 0
	m.combo_t = 0.0
	m.rage_t = 0.0
	m.blk = false
	m.fire = false
	m.pq = false
	m.pe = false
	m.pr = false
	m.ps = false
	for k in m.cd:
		m.cd[k] = 0.0
	outro.bot = false
	outro.stun = 99.0
	outro.root = 99.0
	outro.lock = 99.0
	outro.hp = outro.maxhp * 4.0
	outro.maxhp = outro.hp
	outro.x = destino.x
	outro.y = destino.y
	outro.f = PI
	cena.cam_alvo = cena._mundo((origem.x + destino.x) * 0.5, origem.y)


func _conferir_fila(sim, chave: String, origem: Vector2, destino: Vector2) -> void:
	for e in sim.fx.vfx3d_fila:
		if str(e.get("tipo", "")) == "atlas":
			print("atlas %s heroi=(%.0f,%.0f) destino=(%.0f,%.0f) fila=(%.0f,%.0f) nome=%s" % [
				chave, origem.x, origem.y, destino.x, destino.y,
				float(e["x"]), float(e["y"]), str(e.get("nome", ""))])
			return
	push_error("print_atlas_destino: sem atlas na fila para " + chave)


func _rodar() -> void:
	var sim = null
	for i in range(2400):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_atlas_destino: partida nao comecou")
		quit(1)
		return
	cena.largura_override = 30.0  # so no print: heroi e destino cabem na mesma foto
	# [classe, tecla, rotulo, espera_s, distancia_heroi_destino_px]
	var cenas := [
		["war", "r", "VALERON R QUEBRA-TERRA: atlas no destino do salto", 0.28, 220.0],
		["arc", "e", "LYRA E ARMADILHA: atlas na armadilha", 0.8, 220.0],
		["arc", "r", "LYRA R CHUVA DE FLECHAS: atlas no centro da area", 0.9, 220.0],
		["mag", "e", "THALION E MURALHA: atlas no centro da muralha", 0.55, 210.0],
		["mag", "r", "THALION R ZERO ABSOLUTO: atlas no centro da zona", 0.9, 220.0],
		["dk", "e", "NYXAR E MARCA: atlas na marca", 0.55, 220.0],
		["dk", "r", "NYXAR R ECLIPSE: atlas no centro do buraco negro", 0.95, 220.0],
		["ves", "e", "VESPER E MARCA DA MORTE: atlas no alvo", 0.55, 150.0],
		["ves", "r", "VESPER R DANCA: atlas no destino", 0.55, 144.0],
		["brom", "q", "BROM Q TERREMOTO: atlas no centro da area", 0.42, 24.0],
	]
	for item in cenas:
		var cls: String = item[0]
		var tecla: String = item[1]
		var distancia: float = item[4]
		var origem: Vector2 = cena.CENTRO + Vector2(-170.0, 60.0)
		var destino: Vector2 = origem + Vector2(distancia, 0.0)
		if cls == "brom":
			# centro da area: deslocamento vem do balance, nao fixar aqui
			sim.P[0].cls = cls
			destino = origem + Vector2(float(sim.sk(sim.P[0], "q").get("deslocamento", 24.0)), 0.0)
		_preparar(sim, cls, origem, destino)
		rotulo.text = item[2]
		await _esperar(0.25)
		var m = sim.P[0]
		m.x = origem.x
		m.y = origem.y
		m.kx = 0.0
		m.ky = 0.0
		m.dvx = 0.0
		m.dvy = 0.0
		# mira no destino encenado (para Brom a mira fica a frente; o centro e +24 px)
		m.ax = destino.x if cls != "brom" else origem.x + 300.0
		m.ay = origem.y
		m.f = 0.0
		m.pq = tecla == "q"
		m.pe = tecla == "e"
		m.pr = tecla == "r"
		sim.SK[cls].act(sim, m)
		m.pq = false
		m.pe = false
		m.pr = false
		_conferir_fila(sim, cls + "_" + tecla, origem, destino)
		await _esperar(float(item[3]))
		await _salvar("atlas_destino_%s_%s" % [cls, tecla])
	print("atlas destino: prints em ", out)
	quit(0)
