extends RefCounted
# Testes da câmera e do fog por linha de visão, sem render.
# Christopher decidiu 60 graus em 14/12/2026, com 32 m e escala visual 1,0 (antes: 75, 20 m, 1,35).
# Confere também o look-ahead dinâmico com clamp.

const JOGO := preload("res://arena3d/jogo_base.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Câmera e fog: " + s)
	_testar_ancora(_sim, falha)
	if JOGO.INCLINACAO != 60.0:
		falha.call("inclinação %.1f, esperado 60 graus" % JOGO.INCLINACAO)
	if JOGO.LARGURA_CAMERA != 32.0:
		falha.call("largura %.1f m, esperado 32 m" % JOGO.LARGURA_CAMERA)
	if JOGO.ESCALA_HEROI != 1.0 or JOGO.escala_heroi() != 1.0:
		falha.call("escala visual do herói diverge de 1,0")
	# o JSON manda no jogo, a constante é só reserva: os dois têm de concordar
	if JOGO._cam_num("inclinacao_graus", -1.0) != JOGO.INCLINACAO:
		falha.call("data/camera.json diverge da inclinação do código")
	if JOGO._cam_num("largura_m", -1.0) != JOGO.LARGURA_CAMERA:
		falha.call("data/camera.json diverge da largura do código")
	if JOGO.ZOOM_FAIXA != 0.10:
		falha.call("faixa de zoom %.2f, esperado 0,10" % JOGO.ZOOM_FAIXA)
	# visão cortada 15 por cento em 13/12/2026: 15,5 m -> 13,2 m (316 px). Simulação e tela juntas.
	if JOGO.RAIO_VISAO != 13.2:
		falha.call("raio de visão reserva %.1f m, esperado 13,2 m" % JOGO.RAIO_VISAO)
	if _sim != null and absf(_sim.gv("visao_raio", 0.0) - 316.0) > 0.01:
		falha.call("geral.visao_raio %.0f px, esperado 316 (13,2 m)" % _sim.gv("visao_raio", 0.0))
	# herói de referência projetado em 16:9, corpo visual de 2,2 m a 60 graus e 32 m: menor que antes (6,8%)
	var altura_tela_m := JOGO.LARGURA_CAMERA * 9.0 / 16.0
	var projetado := 2.2 * JOGO.ESCALA_HEROI * cos(deg_to_rad(JOGO.INCLINACAO)) / altura_tela_m
	if projetado < 0.055 or projetado > 0.065:
		falha.call("herói projetado em %.1f por cento da tela, fora de 5,5 a 6,5" % (projetado * 100.0))
	# sprite billboard casa com o achatamento do 3D em qualquer ângulo
	for ang in [50.0, 60.0, 70.0, 75.0]:
		var sprite := JOGO.altura_sprite(ang) * JOGO.ESCALA_HEROI / altura_tela_m
		var corpo := 2.2 * JOGO.ESCALA_HEROI * cos(deg_to_rad(ang)) / altura_tela_m
		if absf(sprite - corpo) / corpo > 0.45:   # billboard lê corpo inteiro, 3D achata
			falha.call("sprite a %.0f graus %.1f%% da tela, 3D %.1f%%, elenco desencontrado" % [ang, sprite * 100.0, corpo * 100.0])
	# sem aproximar e escalar, 75 graus a 26 m derrubaria o herói abaixo de 5 por cento
	var projetado75 := 2.2 * cos(deg_to_rad(75.0)) / (26.0 * 9.0 / 16.0)
	if projetado75 > 0.05:
		falha.call("premissa do comparativo mudou: 75 graus sem compensação projetaria %.1f%%" % (projetado75 * 100.0))	# look-ahead: mira perto desloca pouco, mira longe fica entre 1,5 e 2 m
	var lutador := {"x": 0.0, "y": 0.0, "ax": 24.0, "ay": 0.0}
	var perto: Vector3 = JOGO.olhar_mira(_como_lutador(lutador))
	if perto.length() > 0.5:
		falha.call("look-ahead de mira perto deslocou %.2f m" % perto.length())
	lutador["ax"] = 24.0 * 20.0
	var longe: Vector3 = JOGO.olhar_mira(_como_lutador(lutador))
	if longe.length() < 1.5 or longe.length() > 2.0:
		falha.call("look-ahead de mira longe em %.2f m, fora de 1,5 a 2" % longe.length())
	# fog com fade tipo BAPBAP (18/12/2026): célula fina, véu claro e
	# dessaturado, borda suavizada em raio largo, sem círculo duro. Os números
	# de data/visao.json mandam e as constantes do código são só reserva igual.
	if JOGO.CELULA_FOG != 0.75 or JOGO._vis_num("celula_m", -1.0) != 0.75:
		falha.call("célula do fog diverge de 0,75 m em data/visao.json")
	if JOGO.alfa_nunca() != JOGO._vis_num("alfa_nunca", -1.0) or JOGO.alfa_explorado() != JOGO._vis_num("alfa_explorado", -1.0):
		falha.call("alfa do fog não vem de data/visao.json")
	if JOGO.ALFA_NUNCA != JOGO.alfa_nunca() or JOGO.ALFA_EXPLORADO != JOGO.alfa_explorado():
		falha.call("reserva do alfa do fog diverge de data/visao.json")
	if JOGO.alfa_nunca() < 0.45 or JOGO.alfa_nunca() > 0.65:
		falha.call("fog escuro demais ou claro demais: nunca %.2f, esperado 0,45 a 0,65" % JOGO.alfa_nunca())
	if JOGO.alfa_explorado() < 0.22 or JOGO.alfa_explorado() > 0.42 or JOGO.alfa_explorado() >= JOGO.alfa_nunca():
		falha.call("explorado fora da faixa legível: %.2f" % JOGO.alfa_explorado())
	if JOGO._vis_num("escurecer", 9.0) > 0.5 or JOGO._vis_num("tirar_cor", 9.0) > 0.55:
		falha.call("véu do fog pesado demais em data/visao.json, terreno tem que ler")
	if JOGO._vis_num("ondula", -1.0) != 0.0:
		falha.call("ondula do fog ligada em data/visao.json, borda tem que ficar quieta")
	var suave: float = JOGO._vis_num("suave_celulas", -1.0)
	if suave < 1.0 or suave > 2.4:
		falha.call("suave_celulas %.2f fora da faixa do fade macio, esperado 1,0 a 2,4" % suave)
	# fade da borda tipo BAPBAP (15/12/2026): degradê de distância, sem círculo duro.
	# Dentro claro, fora força cheia, meio do caminho meio escuro, sempre crescendo.
	var fade_m: float = JOGO._vis_num("fade_borda_m", -1.0)
	if fade_m < 3.0 or fade_m > 7.0:
		falha.call("fade_borda_m %.1f m fora da faixa legível de 3 a 7" % fade_m)
	var raio: float = JOGO.RAIO_VISAO
	if JOGO.forca_fog(raio - fade_m, raio, fade_m) != 0.0:
		falha.call("fog já escurece bem dentro do raio de visão")
	if JOGO.forca_fog(raio + fade_m, raio, fade_m) != 1.0:
		falha.call("fog não fecha a força bem fora do raio de visão")
	var meio: float = JOGO.forca_fog(raio, raio, fade_m)
	if meio < 0.4 or meio > 0.6:
		falha.call("meio do fade em %.2f, esperado perto de 0,5" % meio)
	var anterior := -1.0
	for passo in range(21):
		var f: float = JOGO.forca_fog(raio - fade_m + fade_m * float(passo) / 10.0, raio, fade_m)
		if f < anterior:
			falha.call("fade do fog não é crescente com a distância")
			break
		anterior = f
	var mapa = preload("res://arena3d/mapa_base.gd").new()
	mapa.altos = [Rect2(2.0, -3.0, 1.0, 6.0)]   # parede vertical em x de 2 a 3
	if mapa.linha_visao_livre(Vector2(0, 0), Vector2(6, 0)):
		falha.call("linha de visão atravessou a parede")
	if mapa.linha_visao_livre(Vector2(0, 0), Vector2(6, 3.4)):
		falha.call("linha de visão vazou pelo canto da parede")
	if not mapa.linha_visao_livre(Vector2(0, 0), Vector2(6, 10)):
		falha.call("linha de visão livre ao lado da parede foi bloqueada")
	if not mapa.linha_visao_livre(Vector2(0, 0), Vector2(1.5, 0)):
		falha.call("linha de visão antes da parede foi bloqueada")
	mapa.free()
	print("   camera e fog: 60 graus, 32 m, escala 1,0, heroi projetado %.1f%%, look-ahead longe %.2f m, ok = %s" % [projetado * 100.0, longe.length(), problemas.is_empty()])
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
	var anterior := [sim.render3d, sim.proj3d, sim.scr_off, sim.ancora_pose, sim.centro_pose]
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
	# Pose animada manda na barra e no eixo da seta quando a cena 3D fornece.
	sim.ancora_pose = func(_m): return Vector2(321.0, 123.0)
	sim.centro_pose = func(_m): return Vector2(456.0, 234.0)
	if sim.ancora_vida(m) != Vector2(321.0, 123.0):
		falha.call("barra ignorou a âncora da pose animada")
	if sim.centro_visual(m) != Vector2(456.0, 234.0):
		falha.call("seta ignorou o eixo da pose animada")
	sim.render3d = anterior[0]
	sim.proj3d = anterior[1]
	sim.scr_off = anterior[2]
	sim.ancora_pose = anterior[3]
	sim.centro_pose = anterior[4]
	janela.free()
	if erro > 0.5:
		falha.call("desvio horizontal da barra de %.3f px" % erro)
	print("   ancoragem: %d casos, erro horizontal máximo %.4f px" % [total, erro])
