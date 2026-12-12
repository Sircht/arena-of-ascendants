extends RefCounted
# Testes da câmera do consenso e do fog por linha de visão, sem render.
# Confere os números fechados pelo conselho e o look-ahead dinâmico com clamp.

const JOGO := preload("res://arena3d/jogo_base.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Câmera e fog: " + s)
	if JOGO.INCLINACAO != 50.0:
		falha.call("inclinação %.1f, esperado 50 graus" % JOGO.INCLINACAO)
	if JOGO.LARGURA_CAMERA != 26.0:
		falha.call("largura %.1f m, esperado 26 m" % JOGO.LARGURA_CAMERA)
	if JOGO.ZOOM_FAIXA != 0.10:
		falha.call("faixa de zoom %.2f, esperado 0,10" % JOGO.ZOOM_FAIXA)
	if JOGO.RAIO_VISAO != 15.5:
		falha.call("raio de visão %.1f m, esperado 15,5 m" % JOGO.RAIO_VISAO)
	# herói de referência projetado em 16:9, corpo de 2,2 m a 50 graus
	var altura_tela_m := JOGO.LARGURA_CAMERA * 9.0 / 16.0
	var projetado := 2.2 * cos(deg_to_rad(JOGO.INCLINACAO)) / altura_tela_m
	if projetado < 0.095 or projetado > 0.105:
		falha.call("herói projetado em %.1f por cento da tela, fora de 9,5 a 10,5" % (projetado * 100.0))
	# look-ahead: mira perto desloca pouco, mira longe fica entre 1,5 e 2 m
	var lutador := {"x": 0.0, "y": 0.0, "ax": 24.0, "ay": 0.0}
	var perto: Vector3 = JOGO.olhar_mira(_como_lutador(lutador))
	if perto.length() > 0.5:
		falha.call("look-ahead de mira perto deslocou %.2f m" % perto.length())
	lutador["ax"] = 24.0 * 20.0
	var longe: Vector3 = JOGO.olhar_mira(_como_lutador(lutador))
	if longe.length() < 1.5 or longe.length() > 2.0:
		falha.call("look-ahead de mira longe em %.2f m, fora de 1,5 a 2" % longe.length())
	print("   camera e fog: 50 graus, 26 m, heroi projetado %.1f%%, look-ahead longe %.2f m, ok = %s" % [projetado * 100.0, longe.length(), problemas.is_empty()])
	return problemas


static func _como_lutador(d: Dictionary):
	var o := LutadorFalso.new()
	o.x = d["x"]
	o.y = d["y"]
	o.ax = d["ax"]
	o.ay = d["ay"]
	return o


class LutadorFalso:
	extends RefCounted
	var x := 0.0
	var y := 0.0
	var ax := 0.0
	var ay := 0.0
