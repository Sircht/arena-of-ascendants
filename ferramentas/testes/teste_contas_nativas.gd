extends RefCounted
# Obstáculos do mapa e balanço das roupas têm duas versões, C++ (nativo/src/mapa.cpp e pano.cpp) e GDScript (para
# quando a biblioteca não abre). As duas têm de dar a mesma resposta: a luta e o visual não podem depender de qual roda.

const CONTAS := preload("res://nucleo/contas.gd")
const BOT := preload("res://nucleo/bot.gd")
const HV := preload("res://arena3d/heroi_visual_3d.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	if CONTAS.mapa == null:
		if OS.get_name() in ["Windows", "Linux"]:
			problemas.append("Contas: a biblioteca nativa não abriu")
		return problemas
	_mapa(sim, problemas)
	_roupas(problemas)
	return problemas


static func _mapa(sim, problemas: Array) -> void:
	var salvo := {}
	for k in ["obstacles", "walls", "render3d", "HALF3D"]:
		salvo[k] = sim.get(k)
	var nativo = CONTAS.mapa
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var pecas: Array = []
	for i in range(70):
		pecas.append(Rect2(r.randf_range(0, 900), r.randf_range(0, 600), r.randf_range(4, 90), r.randf_range(4, 90)))
	sim.obstacles = pecas
	sim.walls = []
	sim.render3d = true
	sim.HALF3D = Vector2(520, 340) + (sim.CENTER - Vector2(450, 300)).abs()   # parte dos pontos cai na borda da arena
	var m = sim.Fighter.new()
	var rumos := [0, 0]
	var achou := {"perto": 0, "preso": 0, "empurrado": 0}
	for i in range(600):
		# metade dos pontos colada na borda de uma peça, onde um erro de conta apareceria
		var p := Vector2(r.randf_range(-20, 920), r.randf_range(-20, 620))
		if i % 2 == 0:
			var peca: Rect2 = pecas[i % pecas.size()]
			p = peca.position + Vector2(-[0.0, 10.0, 14.0, 18.0][i % 4], r.randf_range(0, peca.size.y))
		var q := p + Vector2(r.randf_range(-120, 120), r.randf_range(-120, 120))
		# de vez em quando uma parede de gelo no caminho
		sim.walls = [{"x": p.x + 30.0, "y": p.y + 8.0, "r": 20.0}] if i % 4 == 1 else []
		var respostas: Array = []
		for versao in [nativo, null]:
			CONTAS.mapa = versao
			m.x = p.x
			m.y = p.y
			m.okx = INF
			m.oky = INF
			sim.colidir_cenario(m)
			respostas.append([BOT.obs_perto(sim, p, q, 18.0), BOT.livre(sim, p.x, p.y, 18.0, false),
				BOT.livre(sim, p.x, p.y, 2.0, false), sim.corpo_apertado(p.x, p.y), Vector2(m.x, m.y), BOT.linha_livre(sim, p, q)])
			m.ai_lado = 1.0 if i % 3 else -1.0
			m.ai_path = PackedVector2Array([q]) if i % 5 == 0 else PackedVector2Array()
			var rumo := BOT._direcao_desvio(sim, m, (q - p).normalized(), p, BOT.obs_perto(sim, p - Vector2(70, 70), p + Vector2(70, 70), BOT.RAIO))
			respostas[-1].append_array([rumo.snapped(Vector2(0.0001, 0.0001)), m.ai_lado])
			rumos[int(rumo.is_equal_approx((q - p).normalized()))] += 1
		if respostas[0] != respostas[1]:
			problemas.append("Contas: em %s o mapa respondeu %s em C++ e %s no GDScript" % [p, respostas[0], respostas[1]])
			break
		achou["perto"] += int(respostas[0][0].size() > 1)
		achou["preso"] += int(respostas[0][3])
		achou["empurrado"] += int(respostas[0][4] != p)
	CONTAS.mapa = nativo
	if mini(rumos[0], rumos[1]) < 40:
		problemas.append("Contas: o desvio quase não foi testado (%s)" % [rumos])
	for k in achou:
		if achou[k] < 20:
			problemas.append("Contas: o teste do mapa quase não passou pelo caso '%s' (%d)" % [k, achou[k]])
	for k in salvo:
		sim.set(k, salvo[k])


static func _roupas(problemas: Array) -> void:
	var comparados := 0
	for classe in ["war", "ves", "mag", "aion", "vorana", "mori", "atlas"]:
		var a = HV.new()
		var b = HV.new()
		if a.configurar(classe) and b.configurar(classe) and a.esqueleto != null:
			b._tecido_alvos = b._achar_tecido()   # já achado e sem _pano: fica no GDScript
			b._tecido_pronto = true
			var pior := 0.0
			for i in range(90):
				var dt := 0.004 + 0.0005 * i   # de quadro curto a engasgo, que divide a conta em passos
				var vel := Vector2(sin(i * 0.3), cos(i * 0.17)) * 260.0
				for h in [a, b]:
					h._yaw = i * 0.05
					h.estado = "dash" if i % 30 > 22 else "correr"
					h._movimento_secundario(dt, vel)
				for osso in range(a.esqueleto.get_bone_count()):
					var dif: Quaternion = a.esqueleto.get_bone_pose_rotation(osso) - b.esqueleto.get_bone_pose_rotation(osso)
					pior = maxf(pior, dif.length())
			if pior > 0.0001:
				problemas.append("Contas: a roupa de %s balança diferente em C++ (%f)" % [classe, pior])
			comparados += int(a._pano != null)
		a.free()
		b.free()
	if comparados < 3:
		problemas.append("Contas: só %d heróis usaram a roupa em C++" % comparados)
