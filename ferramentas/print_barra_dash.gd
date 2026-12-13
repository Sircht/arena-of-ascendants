extends SceneTree
# Evidência da barra e da seta durante o dash, nas 8 direções.
# Uso: godot --path . --resolution 1280x720 -s res://ferramentas/print_barra_dash.gd -- <pasta> [heroi]
# Para vídeo, acrescente --write-movie arquivo.avi --fixed-fps 30 antes do -s.
# Mede, quadro a quadro, barra contra eixo da pose e base da seta contra o tronco.

var cena
var out := "user://prints-barra-dash"
var cls := "war"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		cls = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.set_meta("arena3d_partida", {"acc_name": "Saint", "f_name": "Saint",
		"acc_title": "ADM", "my_cls": cls, "diff": 1, "ffa_n": 2})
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


func _rodar() -> void:
	var sim = null
	for i in range(1200):
		await process_frame
		sim = cena.sim
		if sim == null:
			continue
		if sim.card_open and i % 15 == 0:
			_apertar(KEY_1)
		if sim.state == "play" and not sim.card_open and sim.P.size() >= 2:
			break
	if sim == null or sim.P.size() < 2:
		push_error("print_barra_dash: partida não começou")
		quit(1)
		return
	var m = sim.P[0]
	m.bot = false
	m.pname = "Saint"
	m.title = "ADM"
	m.hp = m.maxhp * 0.72
	m.ghost_hp = m.maxhp * 0.84
	m.escudo = m.maxhp * 0.08
	m.escudo_t = 99.0
	sim.P[1].bot = false
	sim.P[1].x = cena.CENTRO.x + 620.0
	sim.P[1].y = cena.CENTRO.y + 360.0
	sim.P[1].mx = 0.0
	sim.P[1].my = 0.0
	var linhas: Array[String] = ["direcao,quadro,erro_barra_px,erro_seta_px,pose_menos_pivo_px"]
	var erro_barra_max := 0.0
	var erro_seta_max := 0.0
	var desloc_pose_max := 0.0
	var nomes := ["leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste", "norte", "nordeste"]
	var base: Vector2 = cena.CENTRO + Vector2(-300.0, 170.0)
	for d in range(8):
		var ang := TAU * d / 8.0
		var dir := Vector2(cos(ang), sin(ang))
		for q in range(18):
			if q == 0:
				var inicio: Vector2 = base - dir * 78.0
				m.x = inicio.x
				m.y = inicio.y
				m.dash = 0.30
				m.dvx = dir.x * 520.0
				m.dvy = dir.y * 520.0
			m.mx = dir.x
			m.my = dir.y
			m.ax = m.x + dir.x * 30.0
			m.ay = m.y + dir.y * 30.0
			m.f = ang
			m.hp = m.maxhp * 0.72
			m.ghost_hp = m.maxhp * 0.84
			m.escudo = m.maxhp * 0.08
			m.escudo_t = 99.0
			cena.cam_alvo = cena._mundo(base.x, base.y)
			sim.rodada_t = 0.0
			sim.fx.banners.clear()
			var outro = sim.P[1]
			outro.x = cena.CENTRO.x + 620.0
			outro.y = cena.CENTRO.y + 360.0
			outro.mx = 0.0
			outro.my = 0.0
			outro.fire = false
			outro.stun = 99.0
			outro.root = 99.0
			outro.lock = 99.0
			outro.seq = []
			outro.seq_left = 0.0
			outro.hp = outro.maxhp
			sim.zone_manager.tempo = 0.0
			if d == 0 and q == 7:
				sim.txt.clear()
				sim.ft(m, "459", Color.WHITE, 34, 0.9)
				sim.ft(m, "300", Color(1, 0.25, 0.3), 28, 0.9)
			await process_frame
			await RenderingServer.frame_post_draw
			var modelo = cena.corpos[0].get_node("Modelo3D")
			if not modelo.visible:
				continue
			var pose: Vector3 = modelo.centro_pose_global()
			var pose_tela: Vector2 = cena.cam.unproject_position(pose + Vector3.UP * 0.32) - sim.scr_off
			var barra: Vector2 = sim.ancora_vida(m)
			var pivo: Vector2 = sim.proj3d.call(m.x, m.y, 2.63) - sim.scr_off
			var seta: Vector2 = sim.transform * sim.centro_visual(m)
			var tronco_chao: Vector2 = cena.cam.unproject_position(Vector3(pose.x, 0.0, pose.z))
			var erro_barra := absf(barra.x - pose_tela.x)
			var erro_seta := absf(seta.x - tronco_chao.x)
			var desloc := pose_tela.x - pivo.x
			erro_barra_max = maxf(erro_barra_max, erro_barra)
			erro_seta_max = maxf(erro_seta_max, erro_seta)
			desloc_pose_max = maxf(desloc_pose_max, absf(desloc))
			linhas.append("%s,%d,%.3f,%.3f,%.3f" % [nomes[d], q, erro_barra, erro_seta, desloc])
			if q == 8:
				_salvar("%s_dash_%s.png" % [cls, nomes[d]])
		for q in range(12):
			m.dash = 0.0
			m.mx = 0.0
			m.my = 0.0
			await process_frame
	var f := FileAccess.open(out.path_join("medicao-%s.csv" % cls), FileAccess.WRITE)
	f.store_string("\n".join(linhas) + "\n")
	print("barra-dash %s: quadros %d, erro barra max %.3f px, erro seta max %.3f px, pose-pivo max %.3f px" % [
		cls, linhas.size() - 1, erro_barra_max, erro_seta_max, desloc_pose_max])
	quit(0 if erro_barra_max <= 1.0 and erro_seta_max <= 2.0 else 2)
