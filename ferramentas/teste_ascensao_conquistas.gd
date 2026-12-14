extends SceneTree
# Conquistas no modo ASCENSÃO 3D, de ponta a ponta e com a cena real (arena3d/jogo_base.tscn):
# cria uma conta de teste, entra na Ascensão, abate os bots pelo caminho normal de morte
# (main.gd on_death -> track_kill), deixa a partida acabar sozinha e confere, depois de voltar
# para a cena principal: estatísticas gravadas no perfil, conquistas desbloqueadas e o aviso
# "Novo título" no hub. Depois testa o fluxo pós-partida inteiro: painel "OURO DA PARTIDA"
# (parcelas, total, saldo), pagamento único (gravar a mesma partida de novo não paga), botão
# FECHAR, "jogar outra vez" (segunda Ascensão a partir do hub) e o regresso, sem repetir
# conquistas. Grava quadros em <pasta>/quadros para o GIF. Rode com uma pasta de dados própria, para não mexer nas suas contas:
#   XDG_DATA_HOME=/tmp/asc xvfb-run godot --path . -s res://ferramentas/teste_ascensao_conquistas.gd -- <pasta>
const CONTA := "TesteAsc"
const UICOL := preload("res://interface/ui_colecao.gd")
var pasta := "/tmp/asc_conquistas"
var cena
var f := 0
var fase := "carregando"
var falhas: Array = []
var partida := 1
var ouro_antes := 0
var ouro_1 := 0
var nq := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	var acc = load("res://nucleo/accounts.gd").new()
	if not acc.exists(CONTA):
		var e: String = acc.register(CONTA, "senha12345", "senha12345")
		print("CONTA criada: '%s'" % e)
	var p: Dictionary = acc.get_profile(CONTA)
	ouro_antes = int(p.get("gold", 0))
	DirAccess.make_dir_recursive_absolute(pasta + "/quadros")
	print("ANTES desbloqueadas: ", load("res://nucleo/progress.gd").unlocked_ids(p))
	Engine.set_meta("arena3d_partida", {"acc_name": CONTA, "f_name": CONTA, "my_cls": "war", "diff": 0, "ffa_n": 4})
	Engine.time_scale = 4.0
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena

func _process(_dt: float) -> bool:
	f += 1
	if f > 20000 or (fase == "esperando" and f > 2000):
		print("PROBLEMA: tempo esgotado na fase ", fase)
		print("FIM 1")
		return true
	var atual = current_scene
	if f % 200 == 0:
		print("  [f%d fase %s cena %s]" % [f, fase, str(atual.name) if atual != null else "-"])
	if fase == "carregando" or fase == "lutando":
		if atual == null or not is_instance_valid(cena) or atual != cena:
			fase = "hub" if partida == 1 else "hub2"
			f = 19000
			return false
		if cena.carregando or cena.sim == null:
			return false
		var sim = cena.sim
		fase = "lutando"
		if sim.state == "play" and sim.P.size() > 1:
			if not sim.has_meta("teste_dur"):
				# os abates do teste são instantâneos: recua o início para a partida valer 6 min
				# (abaixo de 45 s ela não paga ouro, como manda o anti-farm)
				sim.set_meta("teste_dur", true)
				sim.match_t0 = sim.gtime - 360.0
			var me = sim.P[0]
			me.hp = me.maxhp
			for o in sim.P:
				if o != me and o.hp > 0.0 and o.team != me.team:
					sim.last_hit = {"src": "b"}
					o.hp = 0.0
					sim.on_death(o, me)
					break   # um por quadro: o feed e a sequência veem cada abate
		if f % 300 == 0:
			print("  quadro %d estado %s rodada %s pontos %s" % [f, sim.state, str(sim.get("rodada")), str(sim.P[0].pts)])
		return false
	if fase == "hub" or fase == "hub2":
		if f % 3 == 0:
			nq += 1
			root.get_texture().get_image().save_png("%s/quadros/pos_%04d.png" % [pasta, nq])
	if fase == "hub2":
		return _hub2()
	if fase == "hub":
		if f < 19060:
			return false
		var m = current_scene
		root.get_texture().get_image().save_png(pasta + "/pos_partida_ouro.png")
		var acc = load("res://nucleo/accounts.gd").new()
		var p: Dictionary = acc.get_profile(CONTA)
		var ids: Array = load("res://nucleo/progress.gd").unlocked_ids(p)
		print("DEPOIS desbloqueadas: ", ids)
		print("stats: ", p.get("stats", {}))
		print("modos: ", p.get("modes", {}))
		print("aviso no hub: ", m.get("unlocks"))
		for id in ["primeira", "asc_1", "ffa_1", "ffa_imortal", "sangue_1", "impecavel"]:
			if not id in ids:
				falhas.append("conquista %s não desbloqueou na Ascensão" % id)
		var u: Array = m.get("unlocks") if m.get("unlocks") != null else []
		if not u.any(func(t): return "Ascendido" in str(t)):
			falhas.append("o hub não mostrou 'Novo título: Ascendido' depois da Ascensão")
		# ---- pós-partida: ouro ----
		var rec: Dictionary = m.last_rec if m.last_rec is Dictionary else {}
		var det: Dictionary = rec.get("ouro_det", {})
		ouro_1 = int(p.get("gold", 0))
		print("ouro: antes %d depois %d detalhe %s" % [ouro_antes, ouro_1, JSON.stringify(det)])
		if det.is_empty() or int(det.get("total", 0)) <= 0:
			falhas.append("a partida da Ascensão não pagou ouro com detalhe")
		elif ouro_1 - ouro_antes < int(det["total"]):
			falhas.append("saldo subiu %d mas o detalhe diz %d" % [ouro_1 - ouro_antes, int(det["total"])])
		if not UICOL.painel_ouro:
			falhas.append("o painel OURO DA PARTIDA não abriu no fim")
		# pagamento único: gravar a mesma partida outra vez (fim duplicado / reconexão) não paga
		var acc2 = load("res://nucleo/accounts.gd").new()
		var rep: Dictionary = rec.duplicate(true)
		rep.erase("ouro_det")
		acc2.record_match(CONTA, rep)
		var ouro_rep := int(acc2.get_profile(CONTA).get("gold", 0))
		print("ouro depois de gravar a mesma partida de novo: %d" % ouro_rep)
		if ouro_rep != ouro_1:
			falhas.append("a mesma partida pagou duas vezes (%d -> %d)" % [ouro_1, ouro_rep])
		fase = "fechar"
		f = 19100
		return false
	if fase == "fechar":
		if f % 3 == 0:
			nq += 1
			root.get_texture().get_image().save_png("%s/quadros/pos_%04d.png" % [pasta, nq])
		var m = current_scene
		if f == 19130:
			# botão FECHAR do painel (coordenadas de desenho do hub)
			UICOL.click_painel_ouro(m, UICOL.painel_botao(2).get_center())
			if UICOL.painel_ouro:
				falhas.append("FECHAR não fechou o painel de ouro")
		if f == 19160:
			root.get_texture().get_image().save_png(pasta + "/hub_depois_da_ascensao.png")
			# jogar outra vez: o mesmo caminho do botão JOGAR com a Ascensão escolhida
			partida = 2
			fase = "carregando"
			f = 0
			m.modo3d = true
			m.render3d = false
			m.begin()
			_esperar_cena()
		return false
	if fase == "esperando":
		if current_scene != null and current_scene.get("carregando") != null:
			cena = current_scene
			fase = "carregando"
		return false
	return false


func _esperar_cena() -> void:
	fase = "esperando"


func _hub2() -> bool:
	if f < 19060:
		return false
	var m = current_scene
	root.get_texture().get_image().save_png(pasta + "/pos_partida_2.png")
	var acc = load("res://nucleo/accounts.gd").new()
	var p: Dictionary = acc.get_profile(CONTA)
	var ouro_2 := int(p.get("gold", 0))
	var det: Dictionary = m.last_rec.get("ouro_det", {}) if m.last_rec is Dictionary else {}
	print("2ª partida: ouro %d -> %d detalhe %s" % [ouro_1, ouro_2, JSON.stringify(det)])
	print("2ª partida: avisos no hub ", m.get("unlocks"))
	if ouro_2 <= ouro_1:
		falhas.append("a segunda partida (jogar outra vez) não pagou ouro")
	var u: Array = m.get("unlocks") if m.get("unlocks") != null else []
	if u.any(func(t): return "Ascendido" in str(t)):
		falhas.append("'Ascendido' desbloqueou de novo na segunda partida")
	var s: Dictionary = p.get("stats", {})
	if int(s.get("ascensao_partidas", 0)) != 2:
		falhas.append("ascensao_partidas devia ser 2, está %s" % str(s.get("ascensao_partidas")))
	for x in falhas:
		print("PROBLEMA: ", x)
	print("FIM %d" % falhas.size())
	return true
