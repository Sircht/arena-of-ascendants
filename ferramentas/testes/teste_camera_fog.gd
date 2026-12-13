extends RefCounted
# Testes da câmera do consenso e do fog por linha de visão, sem render.
# Confere os números fechados pelo conselho e o look-ahead dinâmico com clamp.

const JOGO := preload("res://arena3d/jogo_base.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Câmera e fog: " + s)
	_testar_ancora(_sim, falha)
	if JOGO.INCLINACAO != 50.0:
		falha.call("inclinação %.1f, esperado 50 graus" % JOGO.INCLINACAO)
	if JOGO.LARGURA_CAMERA != 26.0:
		falha.call("largura %.1f m, esperado 26 m" % JOGO.LARGURA_CAMERA)
	if JOGO.ZOOM_FAIXA != 0.10:
		falha.call("faixa de zoom %.2f, esperado 0,10" % JOGO.ZOOM_FAIXA)
	# visão cortada 15 por cento em 13/12/2026: 15,5 m -> 13,2 m (316 px). Simulação e tela juntas.
	if JOGO.RAIO_VISAO != 13.2:
		falha.call("raio de visão reserva %.1f m, esperado 13,2 m" % JOGO.RAIO_VISAO)
	if _sim != null and absf(_sim.gv("visao_raio", 0.0) - 316.0) > 0.01:
		falha.call("geral.visao_raio %.0f px, esperado 316 (13,2 m)" % _sim.gv("visao_raio", 0.0))
	# o jogo lê data/camera.json (_cam_num); as constantes são só reserva. Confere o que o jogo usa
	# de verdade, para que mudar o JSON não passe calado (QC 2026-12-13, CM2)
	var incl := JOGO._cam_num("inclinacao_graus", -1.0)
	var larg := JOGO._cam_num("largura_m", -1.0)
	if incl != JOGO.INCLINACAO:
		falha.call("camera.json inclinação %.1f diferente da reserva %.1f" % [incl, JOGO.INCLINACAO])
	if larg != JOGO.LARGURA_CAMERA:
		falha.call("camera.json largura %.1f m diferente da reserva %.1f m" % [larg, JOGO.LARGURA_CAMERA])
	# herói de referência projetado em 16:9, corpo de 2,2 m, com os números do camera.json
	var altura_tela_m := larg * 9.0 / 16.0
	var projetado := 2.2 * cos(deg_to_rad(incl)) / altura_tela_m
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
	print("   camera e fog: %.0f graus, %.0f m (camera.json), heroi projetado %.1f%%, look-ahead longe %.2f m, ok = %s" % [incl, larg, projetado * 100.0, longe.length(), problemas.is_empty()])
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

# A câmera retorna coordenadas do viewport. Só o desenho recebe a margem do canvas.
static func _testar_ancora(sim, falha: Callable) -> void:
	var anterior := [sim.render3d, sim.proj3d, sim.scr_off]
	var janela := SubViewport.new()
	sim.add_child(janela)
	var cam := Camera3D.new()
	janela.add_child(cam)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 35, 29)
	cam.look_at(Vector3.ZERO)
	cam.force_update_transform()
	var m := preload("res://nucleo/lutador.gd").new()
	sim.render3d = true
	sim.proj3d = func(x, y, h):
		return cam.unproject_position(Vector3(x / JOGO.PPM, h, y / JOGO.PPM))
	var total := 0
	var erro := 0.0
	for res in [Vector2i(960,600), Vector2i(1280,720), Vector2i(1920,1080), Vector2i(2560,1080), Vector2i(1024,768)]:
		var escala := minf(res.x / 960.0, res.y / 600.0)
		janela.size = Vector2i(Vector2(res) / escala)
		sim.scr_off = ((Vector2(janela.size) - Vector2(960,600)) * 0.5).floor()
		# chão: o que o main.gd desenha no chão (seta, mira, áreas) cai onde a câmera 3D projeta,
		# já contando o deslocamento do canvas (scr_off). Antes saía 53 px para a direita no 16:9.
		cam.size = JOGO.LARGURA_CAMERA
		cam.force_update_transform()
		var xf: Transform2D = JOGO.transformacao_chao(func(x, y): return sim.proj3d.call(x, y, 0.0), sim.scr_off)
		for p in [Vector2(0, 0), Vector2(240, -120), Vector2(-480, 300)]:
			var desenhado: Vector2 = Transform2D(0.0, sim.scr_off) * xf * p
			var e_chao: float = desenhado.distance_to(sim.proj3d.call(p.x, p.y, 0.0))
			if e_chao > 0.5:
				falha.call("chão desenhado %.1f px fora da projeção 3D em %s" % [e_chao, res])
		for zoom in [0.9, 1.0, 1.1]:
			cam.size = JOGO.LARGURA_CAMERA / zoom
			for classe in ["war", "brom", "dk", "ves", "arc", "mag"]:
				m.cls = classe
				for i in range(8):
					m.f = TAU * i / 8.0
					m.x = cos(m.f) * 100.0
					m.y = sin(m.f) * 100.0
					m.z = 24.0 if i % 2 else 0.0
					var pe := Vector3(m.x, m.z * 0.6, m.y) / JOGO.PPM
					var centro := cam.unproject_position(pe)
					var barra: Vector2 = sim.ancora_vida(m) + sim.scr_off
					erro = maxf(erro, absf(barra.x - centro.x) * escala)
					if not barra.is_finite() or barra.y >= centro.y:
						falha.call("barra sem projeção acima do corpo")
					total += 1
	sim.render3d = anterior[0]
	sim.proj3d = anterior[1]
	sim.scr_off = anterior[2]
	janela.free()
	if erro > 0.5:
		falha.call("desvio horizontal da barra de %.3f px" % erro)
	print("   ancoragem: %d casos, erro horizontal máximo %.4f px" % [total, erro])
