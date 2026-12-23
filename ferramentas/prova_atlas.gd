extends SceneTree
# Prova do Atlas DENTRO da partida: câmera real (60 graus), luz do mapa e as skills de verdade,
# acionadas pelo mesmo caminho do teclado (play_press). Grava quadros PNG por cena.
# Uso: godot --path . --fixed-fps 30 --resolution 960x540 -s res://ferramentas/prova_atlas.gd -- <pasta> <cenas>
#   cenas separadas por vírgula: idle,corrida,giro,basico,q,e,r,shift,dano,stun,morte,luta
#   tela = um print do quadro inteiro, com interface (use --resolution 1280x720)
#   skin=alpha ou skin=beta troca a skin; largura=18 muda o zoom (metros na largura da tela);
#   dojo = no Dojo; sessenta = partida com 60; filme = usar com --write-movie arquivo.avi, sai com som;
#   mira=180 = vira o boneco (180 mostra as costas); poses = grava a pose de cada quadro em poses.json,
#   para ferramentas/atlas/medir_pecas.py conferir asas e halo no que apareceu de verdade na tela;
#   recorte=0.36 = fração da altura do quadro que entra na foto.

const CTRL := preload("res://nucleo/controles.gd")
var cena
var sim
var m
var outro
var base := Vector2.ZERO
var olho: SubViewport
var aquecido := false   # a câmera da partida começa num passeio pelo mapa: espera assentar
var cam: Camera3D
var dojo := false       # argumento dojo: grava no Dojo
var sessenta := false   # argumento sessenta: partida com 60, bots de verdade lutando
var filme := false      # argumento filme: não salva PNG, o --write-movie grava a tela com o som
var cena_atual := ""
var girando := false    # na marcha a mira roda em volta
var volta := 0.0
var virada := 0.0       # argumento mira=graus
var poses = null        # argumento poses: lista de quadros com os ossos do corpo e das peças
var recorte := 0.36   # fração da altura do quadro da partida que entra na foto


func _initialize() -> void:
	seed(7)
	var ua := OS.get_cmdline_user_args()
	var cfg := {"acc_name": "Atlas", "f_name": "Alvo", "acc_title": "", "my_cls": "atlas", "diff": 1, "ffa_n": 2}
	if "dojo" in ua:
		cfg["mode"] = "treino"
		dojo = true
	if "sessenta" in ua:
		cfg["ffa_n"] = 60
		sessenta = true
	filme = "filme" in ua
	Engine.set_meta("arena3d_partida", cfg)
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	_rodar()


# segunda câmera colada na câmera da partida (mesmo mundo, ângulo e lente), sem a interface por
# cima e com imagem menor: grava rápido e mostra o que o jogador vê
func _montar_olho() -> void:
	olho = SubViewport.new()
	olho.size = Vector2i(540, 440)
	olho.msaa_3d = Viewport.MSAA_4X
	olho.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(olho)
	olho.world_3d = root.world_3d
	cam = Camera3D.new()
	olho.add_child(cam)
	root.disable_3d = true
	# o passeio de abertura da câmera só anda com quadro desenhado: passa por ele antes de gravar
	for i in range(40):
		await process_frame
		_segurar()
		if filme:
			continue
		if i == 0:
			_foto()   # o primeiro quadro da segunda câmera sai velho: descarta
			await process_frame
		if i % 2 == 0:
			_foto()


func _foto() -> void:
	var c: Camera3D = cena.cam
	cam.global_transform = c.global_transform
	cam.global_position += cena._mundo(m.x, m.y) + Vector3(0, 1.0, 0) - cena.cam_alvo   # boneco no centro
	cam.near = c.near
	cam.far = c.far
	cam.environment = c.environment
	cam.attributes = c.attributes
	# recorte central do quadro real: a lente fecha na proporção do recorte
	var meia := tan(deg_to_rad(c.fov) * 0.5) * recorte
	cam.fov = rad_to_deg(2.0 * atan(meia if c.keep_aspect == Camera3D.KEEP_HEIGHT else meia * 9.0 / 16.0))
	olho.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)


func _andar(x: float, y: float) -> void:
	for par in [["dir", x > 0.0], ["esq", x < 0.0], ["baixo", y > 0.0], ["cima", y < 0.0]]:
		if par[1]:
			Input.action_press(CTRL.A(par[0]))
		else:
			Input.action_release(CTRL.A(par[0]))


func _tecla(id: String) -> void:
	sim.play_press(id, true, false)
	await process_frame
	sim.play_press(id, false, false)


func _preparar() -> void:
	_andar(0, 0)
	Input.action_release(CTRL.A("ataque"))
	m.hp = m.maxhp
	m.x = base.x
	m.y = base.y
	m.vx = 0.0
	m.vy = 0.0
	m.f = PI * 0.25 + virada
	m.combo_t = 0.0
	m.stun = 0.0
	for k in m.cd:
		m.cd[k] = 0.0
	outro.hp = outro.maxhp
	# alvo na linha da mira, para o acerto aparecer; longe quando a cena é só do corpo
	var longe: float = {"basico": 0.5, "q": 1.25, "e": 1.3, "r": 1.1}.get(cena_atual, 3.2)
	outro.x = base.x + 110.0 * longe
	outro.y = base.y + 90.0 * longe
	outro.vx = 0.0
	outro.vy = 0.0
	for i in range(600):
		await process_frame
		_segurar()
		if i > (75 if aquecido else 240) and _visual() != null and cena.cam_alvo.distance_to(cena._mundo(m.x, m.y)) < 4.0:
			aquecido = true
			break


# mantém a zona, o cronômetro e o alvo quietos durante a prova
func _segurar() -> void:
	sim.card_open = false   # sem cartas: os números são os do balance.json
	sim.rodada_t = 0.0
	sim.zone_manager.tempo = 0.0
	if sessenta:
		for o in sim.P:   # todos de pé até o fim: a prova é a tela cheia, não quem ganha
			if o.hp > 0.0:
				o.hp = o.maxhp
		m.inv = 9.0   # e o Atlas não é interrompido, para todas as skills dele aparecerem
		m.stun = 0.0
		m.frz = 0.0
		m.root = 0.0
		return
	outro.stun = 0.0
	outro.root = 9.0
	outro.lock = 9.0


func _gravar(pasta: String, nome: String, seg: float) -> void:
	DirAccess.make_dir_recursive_absolute(pasta.path_join(nome))
	var n := DirAccess.get_files_at(pasta.path_join(nome)).size()
	for i in range(int(seg * 30.0)):
		await process_frame
		if OS.has_environment("DEPURA") and i % 4 == 0:
			print("prova: ", nome, " ", i, " st ", sim.state, " seq ", m.seq, " lock ", m.lock, " ult ", m.ult, " cd ", m.cd, " bot ", m.bot, " pick ", sim.pick_open, " fim ", sim.round_end_t, " x ", m.x, " vis ", _visual().estado if _visual() else "-", " P0 ", sim.P[0].cls, " ", m == sim.P[0], " card ", sim.card_open)
			continue
		_segurar()
		if filme:
			continue
		if i == 0:
			_foto()   # o primeiro quadro da segunda câmera sai velho: descarta
			await process_frame
		if poses != null:
			_guardar_pose(nome, i)
		if i % 2 == 0:
			_foto()
			olho.get_texture().get_image().save_png(pasta.path_join(nome).path_join("%03d.png" % n))
			n += 1


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0]
	RenderingServer.render_loop_enabled = filme   # só desenha os quadros gravados: bem mais rápido
	for i in range(6000):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if i % 400 == 0:
			print("prova: esperando ", sim.state, " ", sim.card_open, " ", Time.get_ticks_msec() / 1000.0)
		if sim.state == "vs" and i > 150 and cena.mapa != null:
			sim.start_round()   # a prova não espera a tela de versus carregar os outros heróis
		if sim.card_open and i % 15 == 0:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			root.push_input(ev)
		if sim.state == "play" and sim.P.size() >= 2:
			break
	print("prova: partida pronta em ", Time.get_ticks_msec() / 1000.0, " s")
	m = sim.P[0]
	outro = sim.P[1]
	outro.bot = false
	base = cena.CENTRO + Vector2(-60.0, 90.0)
	if not filme:
		await _montar_olho()
	base = cena.CENTRO + Vector2(-60.0, 90.0)
	for a in args:
		if a.begins_with("largura="):
			cena.largura_override = float(a.trim_prefix("largura="))
		if a.begins_with("recorte="):
			recorte = float(a.trim_prefix("recorte="))
		if a.begins_with("mira="):
			virada = deg_to_rad(float(a.trim_prefix("mira=")))
		if a == "poses":
			poses = []
	# mira fixa para baixo e para a direita da tela: mostra frente e lado do boneco
	# (na marcha a mira roda em volta dele, para a corrida fazer uma curva dentro da praça)
	sim.mira3d = func() -> Vector2:
		if girando:
			volta += 0.038
		else:
			volta = 0.0
		return Vector2(m.x, m.y) + Vector2(110.0, 90.0).rotated(virada - volta)
	for a in args:
		if a.begins_with("skin="):
			# equipa de verdade (perfil em memória, nada é salvo): vale para corpo, pilares e efeitos
			if not (sim.prof is Dictionary):
				sim.prof = {}
			sim.prof["equip"] = sim.prof.get("equip", {})
			sim.prof["equip"]["skin"] = "skin_atlas_" + a.trim_prefix("skin=")
	for c in args[1].split(","):
		cena_atual = c
		await _preparar()
		print("prova: ", c, " quadro ", Engine.get_frames_drawn() if filme else 0)
		match c:
			"idle":
				await _gravar(pasta, c, 4.0)
			"corrida":
				for d in [[-1, 0, 0.9], [0, -1, 0.8], [1, 0, 0.9], [0, 1, 0.8]]:
					_andar(d[0], d[1])
					await _gravar(pasta, c, d[2])
			"basico":
				Input.action_press(CTRL.A("ataque"))
				await _gravar(pasta, c, 1.3)
				Input.action_release(CTRL.A("ataque"))
				await _gravar(pasta, c, 1.4)
			"q", "e":
				await _tecla(c)
				await _gravar(pasta, c, 1.7)
			"r":
				m.ult = 100.0
				await _tecla("r")
				await _gravar(pasta, c, 2.4)
			"shift":
				# marcha do Colosso: 2,4 s de corrida que acelera e segue a mira
				girando = true
				await _tecla("dash")
				await _gravar(pasta, c, 3.4)
				girando = false
			"stun":
				m.stun = 2.2
				await _gravar(pasta, c, 2.6)
			"dano":
				sim.dmg(m, 90.0, outro)
				await _gravar(pasta, c, 0.9)
			"morte":
				m.hp = 1.0
				m.armor = 0.0
				sim.dmg(m, 9000.0, outro)
				await _gravar(pasta, c, 2.0)
				if sim.state != "play":
					break
			"giro":
				for d in [[1, 0, 0.55], [-1, 0, 0.55], [0, 1, 0.5], [0, -1, 0.5], [1, 1, 0.5], [0, 0, 0.8]]:
					_andar(d[0], d[1])
					await _gravar(pasta, c, d[2])
			"luta":
				# partida cheia: os bots lutam de verdade em volta e o Atlas usa tudo em sequência
				var raio := 130.0
				for j in range(1, sim.P.size()):
					var o = sim.P[j]
					o.bot = true
					o.x = m.x + cos(j * 2.4) * (raio + j * 8.0)
					o.y = m.y + sin(j * 2.4) * (raio + j * 8.0)
				for id in ["q", "e", "b", "r", "dash"]:
					m.cd = m.cd.duplicate()
					for k in m.cd:
						m.cd[k] = 0.0
					m.ult = 100.0
					if id == "b":
						Input.action_press(CTRL.A("ataque"))
						await _gravar(pasta, c, 1.6)
						Input.action_release(CTRL.A("ataque"))
					else:
						m.lock = 0.0
						await _tecla(id)
						await _gravar(pasta, c, 2.8 if id == "dash" else 1.7)
						print("prova: ", id, " última skill ", m.last_cast, " recarga ", m.cd, " ult ", m.ult)
				print("prova: vivos ", sim.P.filter(func(o): return o.hp > 0.0).size(), " de ", sim.P.size())
			"tela":
				# quadro inteiro da partida, com interface e o zoom de verdade
				root.disable_3d = false
				for i in range(8):
					await process_frame
					_segurar()
					RenderingServer.force_draw(true)
				DirAccess.make_dir_recursive_absolute(pasta)
				root.get_texture().get_image().save_png(pasta.path_join(c + ".png"))
				root.disable_3d = true
		print("prova: ", c, " estado ", _visual().estado if _visual() != null else "?")
	if poses != null:
		var arq := FileAccess.open(pasta.path_join("poses.json"), FileAccess.WRITE)
		arq.store_string(JSON.stringify(poses))
	quit(0)


func _guardar_pose(nome: String, i: int) -> void:
	var v = _visual()
	if v == null or v._pecas_atlas == null:
		return
	var ossos := func(e: Skeleton3D) -> Dictionary:
		var d := {}
		for b in range(e.get_bone_count()):
			d[e.get_bone_name(b)] = _lista(e.get_bone_global_pose(b))
		return d
	poses.append({"cena": nome, "quadro": i, "estado": v.estado, "corpo": ossos.call(v.esqueleto),
		"asas": ossos.call(v._pecas_atlas._esq), "halo": _lista(v._pecas_atlas._halo.transform)})


func _lista(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z]


func _visual():
	for n in cena.find_children("*", "Node3D", true, false):
		if n.get("cls") == "atlas" and n.get("ap") != null:
			return n
	return null
