extends SceneTree
# AURELIA EM REDE COM DUAS CÓPIAS DO JOGO no mesmo PC. Os dois escolhem a Aurelia na seleção de verdade, um em cada
# time, com bots completando. O convidado usa todas as skills no PC dele; confere o que cada tela vê.
#
#   XDG_DATA_HOME=/tmp/r0 godot --headless --path . -s res://ferramentas/teste_lan_aurelia.gd -- --papel 0
#   XDG_DATA_HOME=/tmp/r1 godot --headless --path . -s res://ferramentas/teste_lan_aurelia.gd -- --papel 1
#
# Papel 0 = anfitrião. No fim sai "RESULTADO ok" ou "RESULTADO falhou" com a lista.

const SA := preload("res://herois/skills_aurelia.gd")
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
var vida_amigo := 0.0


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
		g.net.sel_confirmar("aurelia")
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
	var auras: Array = sim.P.filter(func(m): return m.cls == "aurelia")   # herói único por time: uma de cada lado
	if not viu.has("inicio"):
		viu["inicio"] = true
		confere(sim.P[0].cls == "aurelia", "quem joga aqui não ficou com a Aurelia: " + str(sim.P[0].cls))
		print("VISTO [%d] elenco %s" % [papel, str(sim.P.map(func(m): return [m.cls, m.team, m.peer]))])
		confere(auras.size() == 2, "deviam ser duas Aurelias de jogador, vieram %d" % auras.size())
		if auras.size() < 2:
			return fim()
	var eu = sim.P[0]
	var dela = auras.filter(func(m): return m != eu)[0]          # a Aurelia da outra tela
	var conv = eu if papel == 1 else dela
	var amigo = sim.P.filter(func(m): return m.team == conv.team and m != conv)[0]
	var alvo = sim.P.filter(func(m): return m.team != conv.team and m.cls != "aurelia")[0]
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
		vida_amigo = amigo.hp
		alvo.maxhp = 90000.0
		alvo.hp = 90000.0
		conv.ult = 100.0
	# roteiro do convidado, no PC dele
	if papel == 1:
		if t_fase > 6.0:
			sim.mira3d = func() -> Vector2: return Vector2(amigo.x, amigo.y)
			aperta(sim, "e")
		if t_fase > 7.5:
			aperta(sim, "q")
		if t_fase > 9.0:
			sim.mira3d = func() -> Vector2: return Vector2(alvo.x, alvo.y)
			aperta(sim, "r")
		if t_fase > 15.0:
			aperta(sim, "dash")
		if t_fase > 12.0 and not feito.has("r2"):
			feito["r2"] = true
			feito.erase("r")
			aperta(sim, "r")
	# o que as duas telas têm de ver
	if SA.com_egide(conv) and conv.escudo > 0.0 and amigo.escudo > 0.0:
		viu["egide"] = true
	if conv.cd["q"] > 0.0:
		viu["q"] = true
	if SA.na_ult(conv):
		viu["ult"] = true
		if SA.tempo(conv, "au_ac") > 0.0 and SA.em_volta(sim, conv).has(alvo):
			viu["drena"] = true
	elif viu.has("ult"):
		viu["ult_fim"] = true
	if conv.cd["s"] > 0.0 and viu.has("ult_fim"):
		viu["salto"] = true
	if vida_amigo > 0.0 and amigo.hp > vida_amigo + 1.0:
		viu["curou"] = true
	if t_fase < 18.0:
		return false
	for k in ["egide", "q", "ult", "drena", "ult_fim", "salto"] + (["curou"] if papel == 0 else []):
		confere(viu.has(k), "não vi: " + k)
	print("VISTO [%d] %s, posição %.0f %.0f, vida %.0f, amigo %.0f" % [papel, str(viu.keys()), conv.x, conv.y, conv.hp, amigo.hp])
	return fim()


func fim() -> bool:
	print("RESULTADO [%d] %s %s" % [papel, "ok" if falhas.is_empty() else "falhou", str(falhas)])
	OS.delay_msec(1500 if papel == 0 else 0)   # o anfitrião sai por último
	quit(0 if falhas.is_empty() else 1)
	return true
