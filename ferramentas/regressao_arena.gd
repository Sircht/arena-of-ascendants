extends SceneTree

func _initialize() -> void:
	call_deferred("rodar")

func rodar() -> void:
	var sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	sim.acc_name = "Teste"
	root.add_child(sim)
	sim.set_process(false)
	seed(731)
	# Mesmo passo efetivo de tick(1.0 / 30.0) usado pelo smoke de testar.gd.
	sim.DT = 0.033
	var erros: Array = []
	sim.load_props()
	for nome in sim.list_maps():
		var falha: String = sim.load_arena(nome)
		if falha != "":
			erros.append(falha)
	for tipo in sim.prop_tex.keys():
		var tex: Texture2D = sim.textura_prop(tipo)
		if tex == null or tex != sim.textura_prop(tipo):
			erros.append("Textura inválida " + tipo)
	for caso in ["combate", "projeteis", "dash_preciso", "ancoragem_dash", "fluxo_mapa",
			"aion", "atlas", "gravion", "nocthar", "runas"]:
		var teste = load("res://ferramentas/testes/teste_%s.gd" % caso)
		var falhas: Array = teste.rodar(sim)
		print(caso, " ", falhas)
		erros.append_array(falhas)
	erros.append_array(load("res://ferramentas/testes/teste_rede.gd").rodar())
	conferir_previsao(sim.net, erros)
	print("Falhas ", erros)
	quit(int(not erros.is_empty()))


func conferir_previsao(net, erros: Array) -> void:
	var anterior: bool = net.previsao
	net.previsao = false
	net._hist = [[4], [5], [6]]
	for caso in [[3, 3], [4, 2], [4, 2], [2, 2], [6, 0]]:
		net._reconciliar(null, caso[0], Vector2.ZERO, true)
		if net._hist.size() != caso[1] or (caso[1] > 0 and net._hist.back()[0] != 6):
			erros.append("Histórico após confirmação %d" % caso[0])
	net.previsao = anterior
