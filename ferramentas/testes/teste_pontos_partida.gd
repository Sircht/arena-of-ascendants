extends RefCounted
# Meta de pontos: soma por time, meta atingida, empate e slider da sala.


static func rodar(g) -> Array:
	var PONTOS = load("res://nucleo/pontos_partida.gd")
	var SALA = load("res://rede/sala_personalizada.gd")
	var problemas: Array = []

	if PONTOS.meta_limpa(1000) != 1000 or PONTOS.meta_limpa(50) != PONTOS.valor("meta_minima", 300):
		problemas.append("meta deveria respeitar o mínimo do slider")
	if PONTOS.meta_limpa(99999) != PONTOS.valor("meta_maxima", 3000):
		problemas.append("meta deveria respeitar o máximo do slider")
	if PONTOS.meta_limpa("xpto") != PONTOS.meta_limpa(PONTOS.valor("meta_padrao", 1000)):
		problemas.append("meta inválida deveria cair no padrão")

	var r: Dictionary = PONTOS.somar([900, 700], 0, 100, 1000)
	if int(r["pontos"][0]) != 1000 or int(r["vencedor"]) != 0:
		problemas.append("eliminação fechando a meta deveria dar vitória ao time: %s" % str(r))
	r = PONTOS.somar([750, 750], 1, 250, 1000)
	if int(r["vencedor"]) != 1:
		problemas.append("round vencido fechando a meta deveria dar vitória: %s" % str(r))
	if PONTOS.vencedor([1000, 1000], 1000) != -2:
		problemas.append("dois times na meta com o mesmo placar é empate")
	if PONTOS.vencedor_por_pontos([600, 600]) != -2 or PONTOS.vencedor_por_pontos([700, 600]) != 0:
		problemas.append("fim pelo limite: mais pontos vence, igual empata")

	var cfg: Dictionary = SALA.padrao("Christopher")
	if int(cfg.get("meta_pontos", 0)) != PONTOS.meta_limpa(PONTOS.valor("meta_padrao", 1000)):
		problemas.append("sala deveria nascer com a meta padrão")
	var limpa: Dictionary = SALA.limpar_cfg({"meta_pontos": 1500}, [], cfg)
	if int(limpa["meta_pontos"]) != 1500:
		problemas.append("slider da sala deveria mudar a meta: %s" % str(limpa))
	limpa = SALA.limpar_cfg({"meta_pontos": 99999}, [], cfg)
	if int(limpa["meta_pontos"]) != PONTOS.valor("meta_maxima", 3000):
		problemas.append("meta da rede deveria ser limitada pelo anfitrião")

	# simulação: somar pelo main marca o vencedor e o placar lê igual
	var antes_pontos: Array = g.pontos_time.duplicate()
	var antes_meta: int = g.meta_pontos_partida
	var antes_venc: int = g.pontos_vencedor
	g.pontos_time = [950, 100]
	g.meta_pontos_partida = 1000
	g.pontos_vencedor = -1
	g.pontos_encerrada = false
	var modo_antes: String = g.mode
	g.mode = "3x3"
	g.somar_pontos_time(0, 100, "")
	if g.pontos_vencedor != 0 or g.placar_pontos_texto() != "1050 x 100":
		problemas.append("main deveria marcar vencedor ao atingir a meta: %s" % g.placar_pontos_texto())
	g.mode = modo_antes
	g.pontos_time = antes_pontos
	g.meta_pontos_partida = antes_meta
	g.pontos_vencedor = antes_venc
	g.pontos_encerrada = false

	var tela := FileAccess.get_file_as_string("res://interface/ui_lan.gd")
	if not tela.contains("meta_slider_rect") or not tela.contains("META DE PONTOS"):
		problemas.append("slider da meta fora da tela da sala")
	return problemas
