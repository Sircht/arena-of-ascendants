extends SceneTree
# DISPUTA DAS RUNAS EM REDE COM DUAS CÓPIAS DO JOGO no mesmo PC, uma em cada time, com bots completando.
# Confere se o convidado vê os mesmos pontos, runas e relógio do anfitrião e recebe o fim certo.
#
#   XDG_DATA_HOME=/tmp/r0 godot --headless --path . -s res://ferramentas/teste_lan_runas.gd -- --papel 0
#   XDG_DATA_HOME=/tmp/r1 godot --headless --path . -s res://ferramentas/teste_lan_runas.gd -- --papel 1
#
# Papel 0 = anfitrião. No fim sai "RESULTADO ok" ou "RESULTADO falhou" com a lista.

const TEMPO_MAX := 100.0
const NOMES := ["Anfitriao", "Convidado"]
var papel := 0
var g
var fase := "inicio"
var t := 0.0
var t_fase := 0.0
var falhas: Array = []
var dei_pronto := false
var passo := 0
var viu := {}
var resultado := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--papel"):
		papel = int(a[a.find("--papel") + 1])
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g


func muda(f: String) -> void:
	fase = f
	t_fase = 0.0
	print("PASSO [%d] %.0fs %s" % [papel, t, f])


func _process(dt: float) -> bool:
	t += dt
	t_fase += dt
	if DisplayServer.get_name() == "headless":
		RenderingServer.frame_post_draw.emit()   # sem tela o aquecimento de shaders esperaria para sempre
	if t > TEMPO_MAX:
		falhas.append("tempo esgotado em " + fase)
		return fim()
	match fase:
		"inicio":
			if t_fase > 1.0 + papel * 1.5:
				entrar()
		"sala":
			na_sala()
		"carrega":
			var c = cena()
			if c != null and c.sim != null and c.sim.net.in_match and c.sim.state == "play" and not c.sim.runas.is_empty():
				muda("luta")
		"luta":
			return luta(cena())
	return false


func entrar() -> void:
	g.acc_name = NOMES[papel]
	g.f_name = g.acc_name
	g.go_hub()
	var erro: String = g.net.host("Runas") if papel == 0 else g.net.join("127.0.0.1")
	if erro != "":
		falhas.append(erro)
	if papel == 0:
		erro = g.net.host_set_cfg({"modo": "runas"})
		if erro != "" or g.net.sala_vagas.size() != 10:
			falhas.append("escolher runas deveria abrir 10 vagas: %s %d" % [erro, g.net.sala_vagas.size()])
	muda("sala")


func na_sala() -> void:
	if papel > 0:
		if current_scene != g:
			muda("carrega")
		elif not dei_pronto and g.net.role == "client" and g.net.players.size() == 2 and t_fase > 2.0:
			dei_pronto = true
			g.net.sala_pronto(true)
		return
	if g.net.order.size() < 2:
		return
	if passo == 0:
		passo = 1
		# convidado no outro time e bots no resto; cores trocadas de propósito (2 e 3, não 0 e 1)
		var SALA = load("res://rede/sala_personalizada.gd")
		var id: int = g.net.order.filter(func(x): return x != 1)[0]
		var de: int = SALA.vaga_do_peer(g.net.sala_vagas, id)
		var v = g.net.sala_vagas[de]
		g.net.sala_vagas[de] = g.net.sala_vagas[7]
		g.net.sala_vagas[7] = v
		for i in range(10):
			g.net.sala_vagas[i]["cor"] = 3 if i < 5 else 2
			if str(g.net.sala_vagas[i]["tipo"]) == "vazia":
				g.net.sala_vagas[i].merge({"tipo": "bot", "nome_bot": "Bot %d" % i, "dif": 1}, true)
		g.net._sincronizar_times()
		g.net.send_lobby()
	g.net.sala_pronto(true)
	if g.net.can_start() != "":
		return
	for i in range(10):
		g.net._herois_sala[i] = ["war", "arc", "mag", "brom", "ves"][i % 5]
	g.net._sel_pronta = true
	var erro: String = g.net.start()
	if erro != "":
		falhas.append(erro)
	muda("carrega")


func cena():
	return current_scene if current_scene != null and current_scene.name == "JogoBase" else null


func confere(ok: bool, texto: String) -> void:
	if not ok and not falhas.has(texto):
		falhas.append(texto)


func luta(c) -> bool:
	if c == null or c.sim == null:
		falhas.append("a partida fechou antes da hora")
		return fim()
	var sim = c.sim
	if not viu.has("inicio"):
		viu["inicio"] = true
		confere(sim.mode == "runas" and sim.P.size() == 10, "modo %s com %d lutadores" % [sim.mode, sim.P.size()])
		confere(sim.P.all(func(m): return m.team in [0, 1]), "os times da partida têm de ser 0 e 1")
		confere(sim.P.filter(func(m): return m.team == sim.P[0].team).size() == 5, "cinco por time")
		confere(c.runas3d != null, "as pedras das runas não foram montadas")
	if papel == 0 and t_fase > 4.0 and passo == 1:
		passo = 2
		for m in sim.P:
			m.bot = false
			m.fire = false
		sim.pontos_time = [88, 71]
		sim.runas["lista"][1]["dono"] = 0
		sim.runas["lista"][2]["dono"] = 1
		# o convidado fica ao lado da runa do centro; quem clica é ele, no PC dele
		for m in sim.P:
			if m.peer != 0:
				m.x = float(sim.runas["lista"][0]["x"]) + 40.0
				m.y = float(sim.runas["lista"][0]["y"])
	if papel == 0 and passo == 2 and sim.runas["lista"][0]["quem"] != null and sim.runas["lista"][0]["quem"].peer != 0:
		viu["canalizou"] = true
	if papel == 0 and t_fase > 9.0 and passo == 2:
		confere(viu.has("canalizou"), "o clique do convidado na runa não começou a canalizar no anfitrião")
		passo = 3
		sim.pontos_time[1] = 6
		sim.RUNAS.abate(sim, sim.P.filter(func(m): return m.team == 1)[0], sim.P[0])
	if papel == 1:
		if sim.pontos_time == [88, 71] and not viu.has("placar"):
			viu["placar"] = true
			var donos: Array = sim.runas["lista"].map(func(r): return int(r["dono"]))
			print("VISTO [1] pontos %s, donos %s, ciclo em %.0f s" % [str(sim.pontos_time), str(donos), sim.runas["ciclo_t"]])
			confere(donos.slice(1) == [0, 1], "donos das runas no convidado: %s" % str(donos))
			var r: Dictionary = sim.runas["lista"][0]
			sim.mira3d = func() -> Vector2: return Vector2(float(r["x"]), float(r["y"]))
			viu["clicou"] = sim.clicar_runa()
			confere(viu["clicou"], "o convidado está ao lado da runa e o clique não pegou")
			confere(float(sim.runas["ciclo_t"]) < 119.0, "o relógio do ciclo não chegou ao convidado")
		if sim.state == "over" or sim.net.in_match == false:
			viu["fim"] = true
	if sim.state == "over" and t_fase > 9.0:
		viu["fim"] = true
	if t_fase < 13.0:
		return false
	confere(viu.has("fim"), "a partida não terminou")
	if papel == 1:
		confere(viu.has("placar"), "o convidado não recebeu os pontos: %s" % str(sim.pontos_time))
	confere(sim.vencedor_pontos_final() == 0, "vencedor %d, devia ser o time 0" % sim.vencedor_pontos_final())
	return fim()


func fim() -> bool:
	print("RESULTADO [%d] %s %s" % [papel, "ok" if falhas.is_empty() else "falhou", str(falhas)])
	OS.delay_msec(1500 if papel == 0 else 0)   # o anfitrião sai por último
	quit(0 if falhas.is_empty() else 1)
	return true
