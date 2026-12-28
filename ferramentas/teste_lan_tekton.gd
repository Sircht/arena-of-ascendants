extends SceneTree
# TEKTON EM REDE COM DUAS CÓPIAS DO JOGO no mesmo PC. Os dois escolhem o Tekton na seleção de verdade, um em cada
# time, com bots completando. O convidado usa todas as skills no PC dele; confere o que cada tela vê.
#
#   XDG_DATA_HOME=/tmp/r0 godot --headless --path . -s res://ferramentas/teste_lan_tekton.gd -- --papel 0
#   XDG_DATA_HOME=/tmp/r1 godot --headless --path . -s res://ferramentas/teste_lan_tekton.gd -- --papel 1
#
# Falha às vezes ("não vi: ..."): outro boneco fica entre o convidado e o alvo. Rode de novo; as duas telas têm de dar igual.
# Papel 0 = anfitrião. No fim sai "RESULTADO ok" ou "RESULTADO falhou" com a lista.

const TK := preload("res://herois/skills_tekton.gd")
const TEMPO_MAX := 60.0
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
var preso := Vector2.INF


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
		g.net.sel_confirmar("tekton")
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
	var eles: Array = sim.P.filter(func(m): return m.cls == "tekton")   # herói único por time: um de cada lado
	if not viu.has("inicio"):
		viu["inicio"] = true
		confere(sim.P[0].cls == "tekton", "quem joga aqui não ficou com o Tekton: " + str(sim.P[0].cls))
		print("VISTO [%d] elenco %s" % [papel, str(sim.P.map(func(m): return [m.cls, m.team, m.peer]))])
		confere(eles.size() == 2, "deviam ser dois Tektons de jogador, vieram %d" % eles.size())
		if eles.size() < 2:
			return fim()
	var eu = sim.P[0]
	var dele = eles.filter(func(m): return m != eu)[0]          # o Tekton da outra tela
	var conv = eu if papel == 1 else dele
	var amigo = sim.P.filter(func(m): return m.team == conv.team and m != conv)[0]
	var alvo = sim.P.filter(func(m): return m.team != conv.team and m.cls != "tekton")[0]
	if papel == 0 and passo == 1 and t_fase > 4.0:
		passo = 2
		for m in sim.P:
			if m != conv:
				m.bot = false
				m.fire = false
				m.mx = 0.0
				m.my = 0.0
				m.x = conv.x + (60.0 if m == amigo else 70.0 if m == alvo else 900.0)
				m.y = conv.y + (-40.0 if m == amigo else 20.0 if m == alvo else 0.0)
			m.inv = 0.0
			m.hp = m.maxhp * 0.5
		alvo.maxhp = 90000.0
		alvo.hp = 90000.0
		conv.ult = 100.0
	# o outro time bate de verdade: o convidado não cai nem fica atordoado no meio do roteiro, e o alvo fica à frente dele
	if papel == 0 and passo == 2:
		conv.hp = conv.maxhp
		conv.stun = 0.0
		conv.root = 0.0
		alvo.imm = 0.0
		if not viu.has("piramide"):
			conv.ult = 100.0
		if t_fase < 9.5:
			if not preso.is_finite():
				preso = _lado_livre(sim, Vector2(conv.x, conv.y), 110.0)
			alvo.x = preso.x
			alvo.y = preso.y
	# roteiro do convidado, no PC dele: dois obeliscos nos lados do alvo, acende a linha, prende e viaja
	if papel == 1:
		var ate := Vector2(alvo.x - conv.x, alvo.y - conv.y)
		var de_lado := ate.orthogonal().normalized() * 60.0
		var onde := Vector2(alvo.x, alvo.y) + (de_lado if t_fase < 6.3 else -de_lado if t_fase < 7.6 else Vector2.ZERO)
		sim.mira3d = func() -> Vector2: return onde
		if t_fase > 5.5:
			aperta(sim, "q")
		if t_fase > 6.6 and not feito.has("q2"):
			feito["q2"] = true
			feito.erase("q")
			aperta(sim, "q")
		if t_fase > 8.0:
			aperta(sim, "e")
		if t_fase > 9.6:
			aperta(sim, "r")
		if t_fase > 14.8:
			aperta(sim, "dash")
		if t_fase > 15.2 and t_fase < 16.4:
			bate(sim, true)
		elif feito.has("bate"):
			bate(sim, false)
	# o que as duas telas têm de ver
	if TK.de_pe(sim, conv).size() == 2:
		viu["obeliscos"] = true
	if TK.linhas(sim, conv).size() == 1:
		viu["linha"] = true
	if not conv.tekton_linha.is_empty():
		viu["acesa"] = true
		if alvo.root > 0.0:
			viu["preso"] = true
	if TK.na_ult(sim, conv) and conv.tekton_obes.size() == 3:
		viu["piramide"] = true
	if viu.has("piramide") and conv.tekton_pir.is_empty():
		viu["desabou"] = true
		if conv.tekton_obes.size() == 2:
			viu["viagem"] = true
	if sim.proj.any(func(p): return p["o"] == conv and str(p["src"]) == "b"):
		viu["tiro"] = true
	if t_fase < 17.5:
		return false
	for k in ["obeliscos", "linha", "acesa", "preso", "piramide", "desabou", "viagem", "tiro"]:
		confere(viu.has(k), "não vi: " + k)
	print("VISTO [%d] %s, posição %.0f %.0f, hora %.2f, obeliscos %s" % [papel, str(viu.keys()), conv.x, conv.y, sim.gtime, str(conv.tekton_obes)])
	return fim()


# ponto a essa distância sem parede no caminho: a onda precisa voar um pouco para o convidado ver
func _lado_livre(sim, de: Vector2, longe: float) -> Vector2:
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		if range(1, 13).all(func(k): return sim.obstacle_at(de.x + d.x * longe * k / 10.0, de.y + d.y * longe * k / 10.0) == null):
			return de + d * longe
	return de + Vector2(longe, 0.0)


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
