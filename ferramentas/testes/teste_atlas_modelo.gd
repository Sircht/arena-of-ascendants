extends RefCounted
# Modelo novo do Atlas (ferramentas/atlas/gerar.py): as três skins têm o mesmo rig e os mesmos clipes,
# todo clipe tem trilha para todo osso, os pés não afundam, a corrida pisa no lugar certo para a
# velocidade declarada e o bloco de peso (arena3d/peso_corpo.gd) avisa cada passo. Devolve problemas.

const SKINS := ["atlas", "atlas_alpha", "atlas_beta"]
const CLIPES := ["idle", "run", "attack_dir", "attack_esq", "attack_marretada", "q", "e", "ult", "dash", "dash_fim", "parar", "hurt", "stun", "die"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Atlas modelo: " + s)
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["atlas"]
	for g in cfg["golpes"].values():
		if not g["clipe"] in CLIPES:
			falha.call("golpe aponta para clipe desconhecido " + str(g["clipe"]))
	for nome in SKINS:
		var cena: PackedScene = load("res://assets/atlas/3d/%s.glb" % nome)
		if cena == null:
			falha.call(nome + " não carrega")
			continue
		var inst: Node = cena.instantiate()
		sim.add_child(inst)   # o esqueleto só calcula a pose dentro da árvore
		var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
		var esq: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
		for osso in ["raiz", "torso", "suporte", "esfera", "ombro_dir", "ombro_esq", "punho_dir", "punho_esq", "pe_dir", "pe_esq", "capeC_3", "tunica_2"]:
			if esq.find_bone(osso) < 0:
				falha.call("%s sem o osso %s" % [nome, osso])
		for c in CLIPES:
			if not ap.has_animation(c):
				falha.call("%s sem o clipe %s" % [nome, c])
			elif ap.get_animation(c).get_track_count() < esq.get_bone_count() * 2:
				# osso sem trilha acumula o giro do globo e o balanço do tecido quadro a quadro
				falha.call("%s: clipe %s sem trilha para todos os ossos" % [nome, c])
		if nome == "atlas" and problemas.is_empty():
			_corrida(cfg, ap, esq, falha)
		inst.free()
	return problemas


static func _pose(anim: Animation, esq: Skeleton3D, t: float) -> void:
	for i in range(anim.get_track_count()):
		var b := esq.find_bone(str(anim.track_get_path(i).get_concatenated_subnames()))
		if b < 0:
			continue
		match anim.track_get_type(i):
			Animation.TYPE_POSITION_3D:
				esq.set_bone_pose_position(b, anim.position_track_interpolate(i, t))
			Animation.TYPE_ROTATION_3D:
				esq.set_bone_pose_rotation(b, anim.rotation_track_interpolate(i, t))


static func _corrida(cfg: Dictionary, ap: AnimationPlayer, esq: Skeleton3D, falha: Callable) -> void:
	var anim := ap.get_animation("run")
	var pe := esq.find_bone("pe_esq")
	var peso = load("res://arena3d/peso_corpo.gd").new()
	peso.montar(cfg["locomocao"], esq)
	var passos := [0]
	peso.pisou.connect(func(_p, _f, _e): passos[0] += 1)
	var n := 48
	var vel: Array = []
	var ant := 0.0
	for i in range(n * 2 + 1):
		_pose(anim, esq, fmod(anim.length * i / float(n), anim.length))
		esq.force_update_all_bone_transforms()
		var p := esq.get_bone_global_pose(pe).origin
		if i > 0 and i < n and p.y < 0.236 and p.z < ant:
			vel.append((ant - p.z) / (anim.length / n))
		ant = p.z
		peso.passo(0.001, "run", Vector2(0, 3), 0.0)
	# dois ciclos, dois pés: quatro contatos (o primeiro pode começar já apoiado)
	if passos[0] < 3 or passos[0] > 4:
		falha.call("a corrida avisou %d passos em dois ciclos, esperado 4" % passos[0])
	vel.sort()
	var no_chao: float = vel[vel.size() / 2] if not vel.is_empty() else 0.0
	var pedida: float = float(cfg["vel_ref"]) / 24.0 / (float(cfg["altura_m"]) / float(cfg["altura_corpo_geo_m"]))
	if absf(no_chao - pedida) > pedida * 0.12:
		falha.call("pé desliza: apoio anda a %.2f m/s e vel_ref pede %.2f" % [no_chao, pedida])
