extends RefCounted
# Lyra e Aion: todo clipe citado em data/herois_3d.json existe e tem o impacto dentro dele, cada skill
# tem clipe próprio (no Aion, nas duas formas), a arma não sai da mão, o pé não afunda no chão, as pernas
# correm quando batem andando e o Aion alterna os cortes, troca de forma e volta do relógio com clipe próprio.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const DT := 1.0 / 60.0
# osso da arma preso ao osso da mão (a espada do Aion encolhe quando é arremessada, mas não sai do lugar)
const ARMA := {"aion": ["espada.R", "punho.R"]}


static func rodar(sim) -> Array:
	var problemas: Array = []
	for cls in ["arc", "aion"]:
		var falha := func(s: String): problemas.append("%s animação: %s" % [cls, s])
		var v = HV.new()
		sim.add_child(v)
		if not v.configurar(cls):
			falha.call("GLB não carregou")
			v.free()
			continue
		for grupo in ["clipes", "clipes_ponteiro"]:
			for k in v.cfg.get(grupo, {}):
				if not v.ap.has_animation(str(v.cfg[grupo][k])):
					falha.call("falta o clipe %s" % v.cfg[grupo][k])
		for grupo in ["golpes", "golpes_ponteiro"]:
			var donos := {}
			for k in v.cfg.get(grupo, {}):
				var g: Dictionary = v.cfg[grupo][k]
				for n in [str(g["clipe"])] + g.get("alternar", []):
					if not v.ap.has_animation(n) or float(g["impacto"]) >= v.ap.get_animation(n).length:
						falha.call("golpe %s sem clipe ou com impacto fora dele (%s)" % [k, n])
				if cls == "aion":
					if donos.has(g["clipe"]):
						falha.call("%s e %s usam o mesmo clipe" % [k, donos[g["clipe"]]])
					donos[g["clipe"]] = k
		_conferir_corpo(v, cls, falha)
		v._tocar("idle", "idle", true, 1.0, 0.0)
		_conferir_pernas(sim, v, cls, falha)
		if cls == "aion":
			_conferir_aion(sim, v, falha)
		v.free()
	return problemas


# pé acima do chão e arma parada na palma em todo quadro de todo clipe
static func _conferir_corpo(v, cls: String, falha: Callable) -> void:
	var esq: Skeleton3D = v.esqueleto
	for n in v.ap.get_animation_list():
		if str(n).contains("/") or str(n) == "RESET":
			continue
		v.ap.play(n, 0.0)
		for i in range(10):
			v.ap.seek(v.ap.get_animation(n).length * i / 10.0, true)
			for lado in ["R", "L"]:
				if esq.get_bone_global_pose(esq.find_bone("foot." + lado)).origin.y < 0.05:
					falha.call("%s: pé %s dentro do chão" % [n, lado])
			if ARMA.has(cls):
				var arma: Vector3 = esq.get_bone_global_pose(esq.find_bone(ARMA[cls][0])).origin
				var mao: Vector3 = esq.get_bone_global_pose(esq.find_bone(ARMA[cls][1])).origin
				if arma.distance_to(mao) > 0.12:
					falha.call("%s: arma longe da mão (%.2f m)" % [n, arma.distance_to(mao)])


# batendo e andando de lado: as pernas têm de se mexer (senão o boneco desliza)
static func _conferir_pernas(sim, v, cls: String, falha: Callable) -> void:
	var esq: Skeleton3D = v.esqueleto
	var m = sim.make_fighter(cls, sim.CENTER.x, false)
	m.f = PI * 0.5
	m.vx = 110.0
	var menor := INF
	var maior := -INF
	for volta in range(3):
		sim.set_sp(m, ["shot0"] if cls == "arc" else ["basico"], 0.4)
		for i in range(24):
			v.sincronizar(m, null, DT)
			m.seq_left = maxf(0.0, m.seq_left - DT)
			var d: float = esq.get_bone_global_pose(esq.find_bone("foot.R")).origin.distance_to(esq.get_bone_global_pose(esq.find_bone("foot.L")).origin)
			if volta > 0:
				menor = minf(menor, d)
				maior = maxf(maior, d)
	if maior - menor < 0.25:
		falha.call("bate andando com as pernas paradas (variação %.2f m)" % (maior - menor))


static func _conferir_aion(sim, v, falha: Callable) -> void:
	var m = sim.make_fighter("aion", sim.CENTER.x, false)
	m.aion_forma = 0
	for i in range(30):
		v.sincronizar(m, null, DT)
	m.aion_forma = 1
	v.sincronizar(m, null, DT)
	if v.ap.current_animation != "troca_ponteiro":
		falha.call("virou Ponteiro sem o clipe da troca (%s)" % v.ap.current_animation)
	for i in range(60):
		v.sincronizar(m, null, DT)
	m.x += 150.0
	v.sincronizar(m, null, DT)
	if v.ap.current_animation != "ponteiro_chegada":
		falha.call("voltou do relógio sem o clipe de chegada (%s)" % v.ap.current_animation)
	for par in [[1, "ponteiro_corte2"], [2, "ponteiro_corte1"]]:
		m.set_meta("aion_combo_ponteiro", par[0])
		for i in range(60):   # deixa o golpe anterior acabar
			m.seq_left = maxf(0.0, m.seq_left - DT)
			v.sincronizar(m, null, DT)
		sim.set_sp(m, ["atk1"], 0.18)
		v.sincronizar(m, null, DT)
		if v.ap.current_animation != par[1]:
			falha.call("acerto %d do combo tocou %s (esperado %s)" % [par[0], v.ap.current_animation, par[1]])
