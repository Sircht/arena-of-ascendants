extends SceneTree
# GRAVION EM REDE COM DUAS CÓPIAS DO JOGO no mesmo PC. Os dois escolhem o Gravion na seleção de verdade, um em cada
# time, com bots completando. O convidado usa todas as skills no PC dele; confere o que cada tela vê.
#
#   XDG_DATA_HOME=/tmp/r0 godot --headless --path . -s res://ferramentas/teste_lan_gravion.gd -- --papel 0
#   XDG_DATA_HOME=/tmp/r1 godot --headless --path . -s res://ferramentas/teste_lan_gravion.gd -- --papel 1
#
# Falha às vezes ("não vi: ..."): outro boneco fica entre o convidado e o alvo. Rode de novo; as duas telas têm de dar igual.
# Papel 0 = anfitrião. No fim sai "RESULTADO ok" ou "RESULTADO falhou" com a lista.

const SG := preload("res://herois/skills_gravion.gd")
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
var preso_ate := 8.6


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
		g.net.sel_confirmar("gravion")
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
	var eles: Array = sim.P.filter(func(m): return m.cls == "gravion")   # herói único por time: um de cada lado
	if not viu.has("inicio"):
		viu["inicio"] = true
		confere(sim.P[0].cls == "gravion", "quem joga aqui não ficou com o Gravion: " + str(sim.P[0].cls))
		print("VISTO [%d] elenco %s" % [papel, str(sim.P.map(func(m): return [m.cls, m.team, m.peer]))])
		confere(eles.size() == 2, "deviam ser dois Gravions de jogador, vieram %d" % eles.size())
		if eles.size() < 2:
			return fim()
	var eu = sim.P[0]
	var dele = eles.filter(func(m): return m != eu)[0]          # o Gravion da outra tela
	var conv = eu if papel == 1 else dele
	var amigo = sim.P.filter(func(m): return m.team == conv.team and m != conv)[0]
	var alvo = sim.P.filter(func(m): return m.team != conv.team and m.cls != "gravion")[0]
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
	# o outro time bate de verdade: o convidado não cai nem fica atordoado no meio do roteiro
	if papel == 0 and passo == 2:
		conv.hp = conv.maxhp
		conv.stun = 0.0
		conv.root = 0.0
		if not viu.has("onda"):
			conv.ult = 100.0
	# os bots empurram o alvo durante a luta: ele fica parado no caminho das lâminas (Retorno) e na frente dele (ult)
	if papel == 0 and passo == 2:
		if t_fase > 7.65 and t_fase < 8.5 and SG.cravadas(conv).size() >= 2:
			var la: Array = SG.cravadas(conv)[-1]
			preso = Vector2(lerpf(conv.x, la[0], 0.5), lerpf(conv.y, la[1], 0.5))
		elif t_fase > 10.2 and preso_ate < 9.0:
			preso = _lado_livre(sim, Vector2(conv.x, conv.y), 150.0)
			preso_ate = 10.9
		elif t_fase > 12.8 and preso_ate < 11.0:
			preso = _lado_livre(sim, Vector2(conv.x, conv.y), 150.0)
			preso_ate = 14.2
		if t_fase > 7.65 and t_fase < preso_ate and preso.is_finite():
			alvo.x = preso.x
			alvo.y = preso.y
			alvo.imm = 0.0
	# roteiro do convidado, no PC dele
	if papel == 1:
		sim.mira3d = func() -> Vector2: return Vector2(alvo.x, alvo.y)
		if t_fase > 5.5 and t_fase < 7.5:
			bate(sim, true)
		elif feito.has("bate"):
			bate(sim, false)
		if t_fase > 7.8:
			aperta(sim, "e")
		if t_fase > 9.0:
			aperta(sim, "dash")
		if t_fase > 10.5:
			aperta(sim, "q")
		if t_fase > 13.0:
			aperta(sim, "r")
	# o que as duas telas têm de ver
	if SG.cravadas(conv).size() >= 3:
		viu["laminas"] = true
	if SG.marcado(sim, conv, alvo):
		viu["marca"] = true
	if conv.cd["e"] > 0.0:
		viu["volta"] = true
	if conv.cd["s"] > 0.0 or conv.dash > 0.0:
		viu["puxao"] = true
	if SG.esfera(sim, conv) != null:
		viu["esfera"] = true
	if sim.proj.any(func(p): return p["o"] == conv and str(p["src"]) == "r"):
		viu["onda"] = true
	if viu.has("onda") and alvo.jump > 0.0:
		viu["ergueu"] = true
	if viu.has("ergueu") and SG.cravadas(conv).size() == 6:
		viu["seis"] = true
	if t_fase < 17.0:
		return false
	for k in ["laminas", "marca", "volta", "puxao", "esfera", "onda", "ergueu", "seis"]:
		confere(viu.has(k), "não vi: " + k)
	print("VISTO [%d] %s, posição %.0f %.0f" % [papel, str(viu.keys()), conv.x, conv.y])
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
