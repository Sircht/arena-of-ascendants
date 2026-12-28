extends SceneTree
# SOLENNE EM REDE COM DUAS CÓPIAS DO JOGO no mesmo PC. Os dois escolhem a Solenne na seleção de verdade, um em cada
# time, com bots completando. O convidado usa todas as skills no PC dele; confere o que cada tela vê.
#
#   XDG_DATA_HOME=/tmp/r0 godot --headless --path . -s res://ferramentas/teste_lan_solenne.gd -- --papel 0
#   XDG_DATA_HOME=/tmp/r1 godot --headless --path . -s res://ferramentas/teste_lan_solenne.gd -- --papel 1
#
# Falha às vezes ("não vi: ..."): outro boneco fica entre o convidado e o alvo. Rode de novo; as duas telas têm de dar igual.
# Papel 0 = anfitrião. No fim sai "RESULTADO ok" ou "RESULTADO falhou" com a lista.

const SO := preload("res://herois/skills_solenne.gd")
const TEMPO_MAX := 75.0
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
var confirmou := false
var feito := {}
var soltar := ""
var lugar := Vector2.INF
var rumo := Vector2.RIGHT
var vida_amigo := INF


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
	# seleção de verdade: ela abre enquanto o convidado ainda está na fase "sala"
	if is_instance_valid(g) and not confirmou and not g.net.sel_estado.is_empty():
		confirmou = true
		g.net.sel_confirmar("solenne")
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
	var erro: String = g.net.start()
	if erro != "":
		falhas.append(erro)
	muda("carrega")


func cena():
	return current_scene if current_scene != null and current_scene.name == "JogoBase" else null


func confere(ok: bool, texto: String) -> void:
	if not ok and not falhas.has(texto):
		falhas.append(texto)


func aperta(sim, id: String) -> void:
	if feito.has(id):
		return
	feito[id] = true
	sim.play_press(id, true, false)
	soltar = id


func luta(c) -> bool:
	if c == null or c.sim == null:
		falhas.append("a partida fechou antes da hora")
		return fim()
	var sim = c.sim
	if soltar != "":
		sim.play_press(soltar, false, false)
		soltar = ""
	var eles: Array = sim.P.filter(func(m): return m.cls == "solenne")   # herói único por time: um de cada lado
	if not viu.has("inicio"):
		viu["inicio"] = true
		confere(sim.P[0].cls == "solenne", "quem joga aqui não ficou com a Solenne: " + str(sim.P[0].cls))
		print("VISTO [%d] elenco %s" % [papel, str(sim.P.map(func(m): return [m.cls, m.team, m.peer]))])
		confere(eles.size() == 2, "deviam ser duas Solenne de jogador, vieram %d" % eles.size())
		if eles.size() < 2:
			return fim()
	var eu = sim.P[0]
	var dele = eles.filter(func(m): return m != eu)[0]          # a Solenne da outra tela
	var conv = eu if papel == 1 else dele
	var amigo = sim.P.filter(func(m): return m.team == conv.team and m != conv)[0]
	var alvo = sim.P.filter(func(m): return m.team != conv.team and m.cls != "solenne")[0]
	if papel == 0 and passo == 1 and t_fase > 4.0:
		passo = 2
		for m in sim.P:
			if m != conv:
				m.bot = false
				m.fire = false
				m.mx = 0.0
				m.my = 0.0
		alvo.maxhp = 90000.0
		conv.ult = 100.0
	# convidado, amigo ferido e alvo em fila no meio do mapa; o resto longe. O anfitrião segura todo mundo no lugar
	if papel == 0 and passo == 2:
		if not lugar.is_finite():
			lugar = Vector2(sim.CENTER.x, sim.CENTER.y)
			rumo = _lado_livre(sim, lugar, 130.0)
		for m in sim.P:
			m.stun = 0.0
			m.root = 0.0
			m.imm = 0.0
			m.inv = 0.0
			if m == conv:
				m.hp = m.maxhp * 0.6
				if m.duelo_com == null and not SO.carregando(m) and m.cd["s"] <= 0.0:
					m.x = lugar.x
					m.y = lugar.y
				continue
			var longe := 45.0 if m == amigo else 110.0 if m == alvo else 900.0
			m.x = lugar.x + rumo.x * longe
			m.y = lugar.y + rumo.y * longe
			if m == alvo:
				m.hp = m.maxhp
			elif m == amigo and m.hp > m.maxhp * 0.7:
				m.hp = m.maxhp * 0.4
	# roteiro do convidado, no PC dele
	if papel == 1:
		sim.mira3d = func() -> Vector2: return Vector2(alvo.x, alvo.y)
		if t_fase > 5.5 and t_fase < 8.0:
			bate(sim, true)
		elif feito.has("bate"):
			bate(sim, false)
		if t_fase > 8.3:
			aperta(sim, "q")
		if t_fase > 9.5:
			aperta(sim, "e")
		if t_fase > 12.0:
			aperta(sim, "r")
		if t_fase > 14.5:
			aperta(sim, "dash")
	# o que as duas telas têm de ver
	if sim.proj.any(func(p): return p["o"] == conv and p.get("solenne", false)):
		viu["fragmentos"] = true
	if SO.canos(sim, conv) < SO.canos_max(sim, conv):
		viu["cano vazio"] = true
	if conv.cd["q"] > 0.0:
		viu["raio"] = true
	if amigo.hp > vida_amigo + amigo.maxhp * 0.01:
		viu["cura"] = true
	vida_amigo = amigo.hp
	if SO.tempo(conv, "sl_voo") > 0.0:
		viu["frasco no ar"] = true
	if SO.tempo(conv, "sl_luz") > 0.0:
		viu["luz"] = true
	if amigo.luz_cura_t > 0.0:
		viu["amigo na luz"] = true
	if SO.carregando(conv):
		viu["carga"] = true
	elif viu.has("carga"):
		viu["disparo"] = true
	if conv.cd["s"] > 0.0:
		viu["coice"] = true
	if t_fase < 17.0:
		return false
	for k in ["fragmentos", "cano vazio", "raio", "cura", "frasco no ar", "luz", "amigo na luz", "carga", "disparo", "coice"]:
		confere(viu.has(k), "não vi: " + k)
	print("VISTO [%d] %s, posição %.0f %.0f" % [papel, str(viu.keys()), conv.x, conv.y])
	return fim()


# rumo sem parede no caminho até essa distância
func _lado_livre(sim, de: Vector2, longe: float) -> Vector2:
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		if range(1, 13).all(func(k): return sim.obstacle_at(de.x + d.x * longe * k / 10.0, de.y + d.y * longe * k / 10.0) == null):
			return d
	return Vector2.RIGHT


func bate(sim, aperta_botao: bool) -> void:
	if feito.get("bate", false) == aperta_botao:
		return
	feito["bate"] = aperta_botao
	var acao: StringName = sim.CTRL.A("ataque")
	if aperta_botao:
		Input.action_press(acao)
	else:
		Input.action_release(acao)


func fim() -> bool:
	print("RESULTADO [%d] %s %s" % [papel, "ok" if falhas.is_empty() else "falhou", str(falhas)])
	OS.delay_msec(1500 if papel == 0 else 0)   # o anfitrião sai por último
	quit(0 if falhas.is_empty() else 1)
	return true
