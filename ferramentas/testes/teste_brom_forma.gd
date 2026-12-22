extends RefCounted
# Brom e Colosso no MESMO modelo: a ult transforma dentro do clipe, sem trocar de malha, e a forma
# volta sozinha. Confere: clipes das duas formas, morph sobe no R e zera no fim, corrida sem estalo,
# morte transformada e pés sem afundar no chão.

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const DT := 1.0 / 60.0


static func _forma(v) -> float:
	return float(v._malha_forma.get("blend_shapes/colosso_corpo")) if v._malha_forma != null else -1.0


# roda a simulação só do visual por `seg` segundos; devolve o maior salto do morph num quadro
static func _passar(v, m, seg: float) -> float:
	var salto := 0.0
	var antes := _forma(v)
	for i in range(int(seg / DT)):
		v.sincronizar(m, null, DT)
		m.seq_left = maxf(0.0, m.seq_left - DT)
		salto = maxf(salto, absf(_forma(v) - antes))
		antes = _forma(v)
	return salto


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Brom forma: " + s)
	var v = HV.new()
	sim.add_child(v)
	if not v.configurar("brom") or not v._colosso_no_glb():
		falha.call("GLB sem as duas formas")
		v.free()
		return problemas
	for bloco in ["clipes", "clipes_colosso"]:
		for k in v.cfg[bloco]:
			if not v.ap.has_animation(str(v.cfg[bloco][k])):
				falha.call("falta o clipe %s" % v.cfg[bloco][k])
	for bloco in ["golpes", "golpes_colosso"]:
		for k in v.cfg[bloco]:
			var g: Dictionary = v.cfg[bloco][k]
			if not v.ap.has_animation(str(g["clipe"])) or float(g["impacto"]) >= v.ap.get_animation(str(g["clipe"])).length:
				falha.call("golpe %s sem clipe ou com impacto fora dele" % k)
	# pé nunca afunda: sola 0,17 m abaixo do osso, medida com o pé plantado
	for n in ["idle", "run", "attack2", "q_terremoto", "colosso_idle", "colosso_run", "colosso_attack2", "colosso_q_terremoto", "ult_colosso"]:
		v.ap.play(n, 0.0)
		for i in range(12):
			v.ap.seek(v.ap.get_animation(n).length * i / 12.0, true)
			for lado in ["foot.R", "foot.L"]:
				var y: float = v.esqueleto.get_bone_global_pose(v.esqueleto.find_bone(lado)).origin.y
				if y < 0.15:
					falha.call("%s afunda o pé (%.2f m)" % [n, y])
	v._tocar("idle", "idle", true, 1.0, 0.0)   # solta a pose da medição
	var m = sim.make_fighter("brom", sim.CENTER.x, false)
	m.vx = 0.0
	m.vy = 0.0
	_passar(v, m, 0.3)
	var corpo = v.modelo
	if absf(_forma(v)) > 0.01:
		falha.call("Brom normal começou com corpo de Colosso (%.2f)" % _forma(v))
	# R: mesma sequência que herois/skills_brom.gd manda
	m.rage_t = 8.0
	m.seq = ["ult1", "ult2", "ult3", "ult4", "ult5"]
	m.seq_t = 0.6
	m.seq_left = 0.6
	m.seq_hit = 0.45
	m.last_cast = "r"
	var salto := _passar(v, m, 0.45)
	if v.clipe != "ult_colosso":
		falha.call("R não tocou a transformação (tocou %s)" % v.clipe)
	if _forma(v) < 0.8:
		falha.call("no impacto do R o corpo ainda não cresceu (%.2f)" % _forma(v))
	salto = maxf(salto, _passar(v, m, 2.2))
	if v.clipe != "colosso_idle" or absf(_forma(v) - 1.0) > 0.02:
		falha.call("Colosso parado em %s com forma %.2f" % [v.clipe, _forma(v)])
	m.vx = 130.0
	_passar(v, m, 0.4)
	if v.clipe != "colosso_run":
		falha.call("Colosso corre com %s" % v.clipe)
	m.vx = 0.0
	_passar(v, m, 0.4)
	# fim do R parado: murcha no clipe próprio
	m.rage_t = 0.0
	salto = maxf(salto, _passar(v, m, 0.2))
	if v.clipe != "colosso_volta":
		falha.call("fim do R não tocou a volta (tocou %s)" % v.clipe)
	salto = maxf(salto, _passar(v, m, 1.6))
	if v.clipe != "idle" or absf(_forma(v)) > 0.02:
		falha.call("Brom não voltou ao corpo normal (%s, forma %.2f)" % [v.clipe, _forma(v)])
	# fim do R correndo: a passada manda e a forma escorre na mistura
	m.vx = 114.0
	m.rage_t = 8.0
	_passar(v, m, 0.6)
	m.rage_t = 0.0
	salto = maxf(salto, _passar(v, m, 0.6))
	if v.clipe != "run" or absf(_forma(v)) > 0.02:
		falha.call("fim do R correndo ficou em %s, forma %.2f" % [v.clipe, _forma(v)])
	if salto > 0.25:
		falha.call("a troca de forma estala (%.2f do corpo num quadro)" % salto)
	# morte transformada: cai como Colosso e termina como Brom
	m.vx = 0.0
	m.rage_t = 8.0
	_passar(v, m, 0.8)
	m.hp = 0.0
	_passar(v, m, 2.2)
	if v.clipe != "colosso_die" or absf(_forma(v)) > 0.02:
		falha.call("morte transformada em %s, forma %.2f" % [v.clipe, _forma(v)])
	if v.modelo != corpo:
		falha.call("o modelo foi trocado durante a transformação")
	print("   brom forma: maior passo do corpo num quadro %.2f, mesmo modelo do começo ao fim" % salto)
	sim.remove_child(v)
	v.free()
	return problemas
