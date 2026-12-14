extends SceneTree
# Prints e quadros do GIF dos buffs 3D (arena3d/buffs_3d.gd).
# Uso: godot --path . --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/print_buffs_3d.gd -- <pasta>
# Gera: buffs_tres.png (os 3 tipos lado a lado na câmera do jogo), buffs_perto_<tipo>.png,
# buffs_fantasma_<carga>.png, buffs_mapa.png (pontos reais do mapa, câmera aberta)
# e gif/quadro_NNN.png (buff flutuando, herói pega, símbolo voa, fantasma volta).
# A coleta do GIF passa pela regra real (main.gd step_buffs).

var cena
var out := "user://prints-buffs3d"
var frames := 0
var encenado := false
var passo := 0
var espera := 0
var quadro := 0
const PPM := 24.0
const CENTRO := Vector2(468, 334)
const PERTO := [Vector2(-2.0, 7.0), Vector2(0.6, 7.0), Vector2(3.2, 7.0)]   # entre os braseiros e o muro baixo
const LOOT := Vector2(0.0, 3.0)   # ponto de loot real ao lado do altar do Selo Solar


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


func _encenar() -> void:
	var sim = cena.sim
	sim.set_process(false)
	cena.set_process(false)
	sim.state = "play"
	sim.card_open = false
	sim.card_opts = []
	for i in range(sim.P.size()):
		var m = sim.P[i]
		m.hp = m.maxhp   # o rival fica vivo e longe: sem faixa de fim de rodada
		m.x = CENTRO.x + (0.0 if i == 0 else 3000.0)
		m.y = CENTRO.y + (3.5 * PPM if i == 0 else 3000.0)
		m.ax = m.x + 200.0
		m.ay = m.y
		m.buff_dano_t = 0.0
		m.buff_vel_t = 0.0
		m.regen_t = 0.0
	sim.fx.banners.clear()   # sem faixa de "ROUND 1/6" na frente dos buffs
	cena._passo_fog()
	cena._suavizar_fog(1.0)


func _por_buffs(lista: Array) -> void:
	# lista: [[tipo, ativo, t, Vector2 metros]]
	var sim = cena.sim
	sim.buffs.clear()
	for e in lista:
		var q := _px(e[3])
		sim.buffs.append({"tipo": e[0], "x": q.x, "y": q.y, "t": e[2], "ativo": e[1]})


# A câmera do jogo segue o herói (e a mira): o print posiciona o herói, não a câmera.
func _camera(heroi_m: Vector2, largura: float, incl := -1.0, mira_m := Vector2(4, 0)) -> void:
	var m = cena.sim.P[0]
	m.x = _px(heroi_m).x
	m.y = _px(heroi_m).y
	m.ax = m.x + mira_m.x * PPM
	m.ay = m.y + mira_m.y * PPM
	var alvo_m := heroi_m
	cena.largura_override = largura
	cena.inclinacao_override = incl
	cena.cam_alvo = Vector3(alvo_m.x, 0, alvo_m.y)
	cena._atualizar_camera(1.0)
	cena.cam_alvo = Vector3(alvo_m.x, 0, alvo_m.y)
	cena._atualizar_camera(1.0)


func _corpos(dt: float) -> void:
	var sim = cena.sim
	for i in range(cena.corpos.size()):
		var ve: bool = i < sim.P.size() and sim.P[i].hp > 0.0 and absf(sim.P[i].x - CENTRO.x) < 2000.0
		cena.corpos[i].visible = ve
		if ve:
			cena._sincronizar_corpo(cena.corpos[i], sim.P[i], dt)


# Gira os símbolos acesos para a câmera no quadro da foto. Sem isso a foto
# pode pegar asas e cruz de perfil, finas, e não prova o desenho.
func _de_frente(angulo: float) -> void:
	for pt in cena.buffs3d.pontos:
		for k in pt["simbolos"]:
			(pt["simbolos"][k] as Node3D).rotation.y = angulo


func _salvar(nome: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(nome))
	print("print: ", out.path_join(nome))


func _process(dt: float) -> bool:
	frames += 1
	if not encenado:
		if cena.carregando or cena.sim == null or cena.sim.P.size() < 2 or cena.buffs3d == null:
			return false
		_encenar()
		encenado = true
		passo = 0
		espera = 0
		return false
	var sim = cena.sim
	var b3 = cena.buffs3d
	b3.visible = true   # o _process da cena (que liga os buffs) está parado no print
	sim.set_process(false)   # a simulação só anda pelo que o print chama
	cena.set_process(false)
	espera += 1
	match passo:
		0:   # os 3 tipos lado a lado, câmera do jogo
			if espera == 1:
				_por_buffs([["dano", true, 0.0, PERTO[0]], ["vel", true, 0.0, PERTO[1]], ["regen", true, 0.0, PERTO[2]]])
				_camera(Vector2(0.6, 10.8), 15.0, -1.0, Vector2(0, -5))
			_corpos(dt)
			b3.atualizar(sim, dt)
			if espera == 39:
				_de_frente(0.35)
			sim.queue_redraw()
			if espera == 40:
				_salvar("buffs_tres.png")
				passo = 1
				espera = 0
		1, 2, 3:   # de perto
			if espera == 1 and passo == 1 and "--sem-gif" in OS.get_cmdline_user_args():
				pass
			var tipo: String = ["dano", "vel", "regen"][passo - 1]
			if espera == 1:
				_por_buffs([[tipo, true, 0.0, LOOT]])
				_camera(LOOT + Vector2(2.2, -0.4), 7.0, -1.0, Vector2(-4, 0.3))
			_corpos(dt)
			b3.atualizar(sim, dt)
			if espera == 24:
				_de_frente(0.3)
			sim.queue_redraw()
			if espera == 25:
				_salvar("buffs_perto_%s.png" % tipo)
				passo += 1
				espera = 0
		4, 5:   # fantasma da recarga (sem tipo à mostra)
			var carga: float = [0.3, 0.8][passo - 4]
			if espera == 1:
				_por_buffs([["regen", false, 25.0 * (1.0 - carga), LOOT]])
				_camera(LOOT + Vector2(2.2, -0.4), 7.0, -1.0, Vector2(-4, 0.3))
			_corpos(dt)
			b3.atualizar(sim, dt)
			sim.queue_redraw()
			if espera == 20:
				_salvar("buffs_fantasma_%d.png" % int(carga * 100))
				passo += 1
				espera = 0
		6:   # pontos reais do mapa, câmera aberta
			if espera == 1:
				var lista := []
				var pts: Array = cena.mapa.loot()
				for i in range(pts.size()):
					lista.append([["dano", "vel", "regen"][i % 3], i % 4 != 3, 12.0, Vector2(float(pts[i][0]), float(pts[i][1]))])
				_por_buffs(lista)
				_camera(Vector2(0, 1.5), 80.0, -1.0, Vector2(0.1, 0))
			_corpos(dt)
			b3.atualizar(sim, dt)
			sim.queue_redraw()
			if espera == 25:
				_salvar("buffs_mapa.png")
				passo = 7
				espera = 0
				if "--sem-gif" in OS.get_cmdline_user_args():
					return true
		7:   # GIF: flutua 1,3 s, herói anda até ele, coleta, voo, fantasma volta
			if espera == 1:
				_por_buffs([["dano", true, 0.0, LOOT]])
				sim.P[0].buff_dano_t = 0.0
				sim.fx.banners.clear()
				_camera(LOOT + Vector2(-4.2, 1.0), 11.0, -1.0, Vector2(6, 0))
			var m = sim.P[0]
			if espera > 38 and espera < 80:
				m.x += 2.6 * PPM * dt   # corre devagar até o ponto
				m.ax = m.x + 6.0 * PPM
				m.vx = 2.6 * PPM
			else:
				m.vx = 0.0
			sim.step_buffs()   # regra real: raio_coleta do balance.json
			if m.buff_dano_t > 0.0:
				m.buff_dano_t -= dt
			_corpos(dt)
			b3.atualizar(sim, dt)
			sim.gtime += dt
			sim.queue_redraw()
			if espera > 2 and espera % 2 == 0:
				_salvar("gif/quadro_%03d.png" % quadro)
				quadro += 1
			if espera >= 150:
				print("coleta: ", b3.contagem)
				print("prints dos buffs 3D em ", out)
				return true
	return false
