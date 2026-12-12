extends SceneTree
# CUSTO DO IK PROCEDURAL — mede quanto o IK em tempo real custa por quadro com N heróis animados.
#
# Rode:  godot --headless --path . -s res://ferramentas/medir_custo_ik.gd -- --glb=C:/caminho/Valeron_anim.glb
# Opções: --herois=8  --quadros=600  --clipe=run
#
# Fases (mesmos heróis, mesma animação tocando):
#   A  só animação
#   B  animação + TwoBoneIK3D nos 4 membros (pernas e braços), alvos mexendo todo quadro
#   C  B + LookAtModifier3D no peito (mira do tronco)
# Custo do IK = tempo de processo de B (ou C) menos o de A. Teto do laboratório: 0,5 ms por quadro
# com 8 heróis (ver relatório do conselho). Render não entra: em headless não há GPU.
#
# Onde mudar: nomes dos ossos em MEMBROS e PEITO (padrão do Valeron atual).

const MEMBROS := [["thigh.L", "shin.L", "foot.L"], ["thigh.R", "shin.R", "foot.R"],
	["upper_arm.L", "forearm.L", "hand.L"], ["upper_arm.R", "forearm.R", "hand.R"]]
const PEITO := "chest"
const TETO_MS := 0.5

var glb := ""
var n_herois := 8
var n_quadros := 600
var clipe := "run"
var herois: Array = []        # [{raiz, esqueleto, ik, olhar, alvos}]
var fase := ""
var quadro := 0
var amostras := {}
var _t0 := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--glb="): glb = a.substr(6)
		elif a.begins_with("--herois="): n_herois = int(a.substr(9))
		elif a.begins_with("--quadros="): n_quadros = int(a.substr(10))
		elif a.begins_with("--clipe="): clipe = a.substr(8)
	if glb == "":
		print("use --glb=<arquivo .glb animado>"); quit(1); return


func _montar() -> bool:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	OS.low_processor_usage_mode_sleep_usec = 0   # headless dorme 6,9 ms por quadro por padrão
	for i in n_herois:
		var h := _criar_heroi(i)
		if h.is_empty():
			return false
		herois.append(h)
	_fase("A")
	return true


func _criar_heroi(i: int) -> Dictionary:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(glb, st) != OK:
		print("não abriu ", glb); return {}
	var raiz: Node3D = doc.generate_scene(st)
	raiz.position = Vector3((i % 4) * 3.0, 0, (i / 4) * 3.0)
	root.add_child(raiz)
	var sk: Skeleton3D = _achar(raiz, "Skeleton3D")
	var ap: AnimationPlayer = _achar(raiz, "AnimationPlayer")
	if sk == null or ap == null or not ap.has_animation(clipe):
		print("sem esqueleto, AnimationPlayer ou clipe ", clipe); return {}
	ap.get_animation(clipe).loop_mode = Animation.LOOP_LINEAR
	# relógio manual: a ferramenta chama a animação e o esqueleto e cronometra só o que interessa
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.play(clipe)
	ap.seek(randf() * ap.get_animation(clipe).length, true)
	# alvos de IK: um nó por membro, perto da ponta do membro
	var alvos: Array = []
	var ik := TwoBoneIK3D.new()
	ik.active = false
	sk.add_child(ik)
	ik.setting_count = MEMBROS.size()
	for k in MEMBROS.size():
		var m: Array = MEMBROS[k]
		var alvo := Node3D.new()
		raiz.add_child(alvo)
		var b := sk.find_bone(m[2])
		alvo.global_position = sk.global_transform * sk.get_bone_global_pose(b).origin
		alvos.append([alvo, alvo.position])
		ik.set_root_bone_name(k, m[0]); ik.set_middle_bone_name(k, m[1]); ik.set_end_bone_name(k, m[2])
		ik.set_target_node(k, ik.get_path_to(alvo))
		# polo: diz para onde dobra joelho/cotovelo. Obrigatório quando o membro está reto no descanso
		# (sem polo o TwoBoneIK3D não acha o plano da dobra e não faz nada). Frente do GLB = +Z.
		var polo := Node3D.new()
		raiz.add_child(polo)
		var meio := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(m[1])).origin
		polo.global_position = meio + Vector3(0, 0, 1.0 if k < 2 else -1.0)
		ik.set_pole_node(k, ik.get_path_to(polo))
	var olhar := LookAtModifier3D.new()
	olhar.active = false
	sk.add_child(olhar)
	olhar.bone_name = PEITO
	var mira := Node3D.new()
	raiz.add_child(mira)
	mira.position = Vector3(0, 1.2, -3.0)
	olhar.target_node = olhar.get_path_to(mira)
	return {"raiz": raiz, "sk": sk, "ap": ap, "ik": ik, "olhar": olhar, "alvos": alvos, "mira": mira}


# ordem das fases: alterna A, B, C várias vezes para o ruído da máquina cair igual nas três
const ORDEM := ["A", "B", "C", "A", "B", "C", "A", "B", "C"]
var _passo := 0


func _fase(f: String) -> void:
	fase = f
	quadro = 0
	if not amostras.has(f):
		amostras[f] = []
	for h in herois:
		h.ik.active = f in ["B", "C"]
		h.olhar.active = f == "C"


func _process(_dt: float) -> bool:
	if herois.is_empty():
		if not _montar():
			quit(1)
		return false
	# mexe os alvos todo quadro (o IK tem trabalho de verdade)
	var t := Time.get_ticks_msec() / 1000.0
	for h in herois:
		for a in h.alvos:
			(a[0] as Node3D).position = a[1] + Vector3(sin(t * 3.0) * 0.08, absf(sin(t * 6.0)) * 0.06, cos(t * 3.0) * 0.08)
		(h.mira as Node3D).position = Vector3(sin(t) * 3.0, 1.2, -3.0)
	if fase == "B" and quadro == n_quadros / 3 - 2 and erro_ik_cm < 0.0:
		# o pose modificado pelo IK só existe logo depois do modificador rodar
		(herois[0].ik as SkeletonModifier3D).modification_processed.connect(_conferir_ik, CONNECT_ONE_SHOT)
	# animação avança com passo fixo (mesma carga nas três fases)
	for h in herois:
		(h.ap as AnimationPlayer).advance(1.0 / 60.0)
	# headless sem espera entre quadros: o intervalo entre dois quadros = custo do quadro inteiro
	# (inclui a atualização do esqueleto com os modificadores, que o Godot roda depois do _process)
	var agora := Time.get_ticks_usec()
	if quadro > 30 and _t0 > 0:
		amostras[fase].append((agora - _t0) / 1000.0)
	_t0 = agora
	quadro += 1
	if quadro >= n_quadros / 3:
		_passo += 1
		if _passo < ORDEM.size():
			_fase(ORDEM[_passo])
		else:
			_relatorio()
			return true
	return false


func _media(v: Array) -> float:
	var s := 0.0
	for x in v: s += x
	return s / maxf(1.0, v.size())


func _mediana(v: Array) -> float:
	var c := v.duplicate(); c.sort()
	return c[c.size() / 2] if c.size() > 0 else 0.0


func _relatorio() -> void:
	var a := _mediana(amostras["A"]); var b := _mediana(amostras["B"]); var c := _mediana(amostras["C"])
	print("== custo do IK, %d heróis, clipe %s, %d quadros por fase (mediana do tempo de quadro, headless, sem render)" % [n_herois, clipe, n_quadros])
	print("A só animação (esqueleto sem modificador)          %.3f ms/quadro" % a)
	print("B + IK 4 membros        %.3f ms/quadro  (IK: %+.3f ms, %.1f µs por membro)" % [b, b - a, (b - a) * 1000.0 / (n_herois * 4)])
	print("C + IK + mira do tronco %.3f ms/quadro  (IK+mira: %+.3f ms)" % [c, c - a])
	print("IK agindo: ponta do membro a %.1f cm do alvo, em média (fase B)" % erro_ik_cm)
	print("teto %.2f ms: %s" % [TETO_MS, "DENTRO" if c - a <= TETO_MS else "ACIMA"])


func _achar(n: Node, tipo: String) -> Node:
	if n.is_class(tipo):
		return n
	for ch in n.get_children():
		var r := _achar(ch, tipo)
		if r != null:
			return r
	return null


# prova de que o IK está agindo: distância média entre a ponta do membro e o alvo (deve ficar perto de 0)
var erro_ik_cm := -1.0
func _conferir_ik() -> void:
	var soma := 0.0; var n := 0
	for h in [herois[0]]:
		var sk: Skeleton3D = h.sk
		for k in MEMBROS.size():
			var b := sk.find_bone(MEMBROS[k][2])
			var p := sk.global_transform * sk.get_bone_global_pose(b).origin
			soma += p.distance_to((h.alvos[k][0] as Node3D).global_position); n += 1
	erro_ik_cm = soma / maxf(1, n) * 100.0
