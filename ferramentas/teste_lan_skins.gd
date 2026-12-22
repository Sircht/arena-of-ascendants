extends SceneTree
# SKINS EM REDE COM TRÊS CÓPIAS DO JOGO no mesmo PC. Cada uma confere o corpo 3D, a cor dos golpes
# e os pilares de TODOS os lutadores. Abra as três ao mesmo tempo, cada uma com a sua pasta:
#
#   XDG_DATA_HOME=/tmp/s0 godot --headless --path . -s res://ferramentas/teste_lan_skins.gd -- --papel 0
#   XDG_DATA_HOME=/tmp/s1 godot --headless --path . -s res://ferramentas/teste_lan_skins.gd -- --papel 1
#   XDG_DATA_HOME=/tmp/s2 godot --headless --path . -s res://ferramentas/teste_lan_skins.gd -- --papel 2
#
# Papel 0 = anfitrião. --print arquivo.png salva a tela no meio da partida (sem --headless).
# No fim sai "RESULTADO ok" ou "RESULTADO falhou" com a lista.

const ATLAS := preload("res://herois/skills_atlas.gd")
const VALERON := preload("res://herois/skills_war.gd")
const TEMPO_MAX := 150.0
# o que cada jogador tem equipado e o herói que vai jogar
const JOGADORES := [
	{"n": "Beta", "cls": "atlas", "skin": "beta", "equip": {"skin": "skin_atlas_beta"}},
	{"n": "Alpha", "cls": "atlas", "skin": "alpha", "equip": {"skin": "skin_atlas_alpha"}},
	{"n": "Valeron", "cls": "war", "skin": "alpha", "equip": {"skin_war": "skin_valeron_alpha"}},
]
var papel := 0
var arq_print := ""
var tirou := false
var segundos := 9.0      # quanto a luta dura; --segundos 40 dá tempo ao PC que desenha a tela
var g
var fase := "inicio"
var t := 0.0
var t_fase := 0.0
var falhas: Array = []
var segundo := -1
var dei_pronto := false
var pilares := {}      # skin -> true, dos pilares desenhados
var golpes := {}       # nome -> variante dos efeitos vistos neste PC


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--papel"):
		papel = int(a[a.find("--papel") + 1])
	if a.has("--print"):
		arq_print = a[a.find("--print") + 1]
	if a.has("--segundos"):
		segundos = float(a[a.find("--segundos") + 1])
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
			if c != null and c.sim != null and c.sim.net.in_match and c.sim.state == "play" and t_fase > 2.0:
				# conta real: quem olha também tem a skin dele equipada, e ela não pode vestir os outros
				c.sim.prof["equip"] = JOGADORES[papel]["equip"].duplicate()
				muda("luta")
		"luta":
			return luta(cena())
	return false


func entrar() -> void:
	g.acc_name = JOGADORES[papel]["n"]
	g.f_name = g.acc_name
	g.go_hub()
	g.prof["equip"] = JOGADORES[papel]["equip"].duplicate()
	var erro: String = g.net.host("Skins") if papel == 0 else g.net.join("127.0.0.1")
	if erro != "":
		falhas.append(erro)
	if papel == 0:
		g.net.host_set_cfg({"modo": "ascensao", "capacidade": 3, "cores": "unicas"})
	muda("sala")


func na_sala() -> void:
	if papel > 0:
		if current_scene != g:
			muda("carrega")
		elif not dei_pronto and g.net.role == "client" and g.net.players.size() == JOGADORES.size():
			dei_pronto = true   # só depois de todos entrarem: entrada nova zera os prontos
			g.net.sala_pronto(true)
		return
	if g.net.order.size() < JOGADORES.size():
		return
	g.net.sala_pronto(true)
	if g.net.can_start() != "":
		return
	# heróis já decididos, como se a seleção tivesse acabado
	for id in g.net.players:
		var j: Dictionary = JOGADORES.filter(func(x): return x["n"] == g.net.players[id]["n"])[0]
		g.net._herois_sala[int(g.net.players[id]["vaga"])] = j["cls"]
	g.net._sel_pronta = true
	var erro: String = g.net.start()
	if erro != "":
		falhas.append(erro)
	muda("carrega")


func cena():
	return current_scene if current_scene != null and current_scene.name == "JogoBase" else null


func luta(c) -> bool:
	if c == null or c.sim == null:
		falhas.append("a partida fechou antes da hora")
		return fim()
	var sim = c.sim
	# anfitrião junta os três e faz cada um atacar, um golpe por segundo (os efeitos vão pela rede)
	if sim.card_open and sim.card_pick < 0:
		sim.choose_card(0)
	if papel == 0:
		var golpear := int(t_fase) != segundo
		segundo = int(t_fase)
		for i in range(sim.P.size()):
			var m = sim.P[i]
			m.x = sim.CENTER.x + (i - 1) * 130.0
			m.y = sim.CENTER.y + 60.0
			m.hp = m.maxhp
			m.ax = m.x
			m.ay = m.y - 170.0
			m.f = -PI * 0.5
			if golpear and m.cls == "atlas" and segundo % 5 == 1:
				ATLAS.e_pilares(sim, m)
			elif golpear and m.cls == "atlas":
				ATLAS.basico(sim, m)
			elif golpear:
				VALERON.basic_combo(sim, m)
	for ev in sim.fx.skills.eventos:
		if ev["m"] != null:
			golpes[str(ev["m"].pname)] = str(ev["o"].get("variante", ""))
	for no in c.pilar_pool:
		if no.visible:
			pilares[str(no.get_meta("skin", ""))] = true
	if arq_print != "" and not tirou and pilares.size() == 2 and t_fase > 2.0:
		tirou = true
		root.get_texture().get_image().save_png(arq_print)
	if t_fase < segundos:
		return false
	print("VISTO [%d] estado %s, carta aberta %s, estados recebidos %d" % [papel, sim.state, sim.card_open, sim.net.snaps_rx])
	for i in range(sim.P.size()):
		var m = sim.P[i]
		var certo: String = JOGADORES.filter(func(x): return x["n"] == m.pname)[0]["skin"]
		var corpo: String = c.corpos[i].get_node("Modelo3D")._skin_atual
		print("VISTO [%d] %s (%s): corpo '%s', golpes '%s'" % [papel, m.pname, m.cls, corpo, golpes.get(m.pname, "nenhum")])
		if corpo != certo:
			falhas.append("corpo de %s com '%s', devia ser '%s'" % [m.pname, corpo, certo])
		if golpes.get(m.pname, "nenhum") != certo:
			falhas.append("golpes de %s com '%s', deviam ser '%s'" % [m.pname, golpes.get(m.pname, "nenhum"), certo])
	print("VISTO [%d] pilares %s (na simulação agora: %d)" % [papel, str(pilares.keys()), sim.walls.size()])
	if pilares.size() != 2 or not pilares.has("alpha") or not pilares.has("beta"):
		falhas.append("pilares %s, deviam ser alpha e beta" % str(pilares.keys()))
	if arq_print != "" and not tirou:
		root.get_texture().get_image().save_png(arq_print)
	return fim()


func fim() -> bool:
	print("RESULTADO [%d] %s %s" % [papel, "ok" if falhas.is_empty() else "falhou", str(falhas)])
	OS.delay_msec(1500 if papel == 0 else 0)   # o anfitrião sai por último
	quit(0 if falhas.is_empty() else 1)
	return true
