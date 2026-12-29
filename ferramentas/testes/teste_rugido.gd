extends RefCounted

static func _provar(g, m, ativo: bool, erros: Array) -> void:
	var lyra = g.P[1]
	var tekton = g.P[2]
	var aion = g.P[3]
	var atlas = g.P[4]
	var hp: float = m.hp
	g.traps = [{"o": lyra, "x": m.x, "y": m.y, "t": 1.0, "dead": false}]
	g.step_traps()
	if (m.root > 0) == ativo or m.hp >= hp:
		erros.append("Rugido: armadilha da Lyra, ativo=%s" % ativo)
	if not ativo:
		m.imm = 0.0
		m.root = 0.0
	tekton.tekton_obes = [[m.x - 20, m.y, 0], [m.x + 20, m.y, 0]]
	tekton.tekton_linha = [g.gtime, g.gtime + 1.0]
	tekton.set_meta("tk_presos", [])
	g.SK.tekton._passo_linhas(g, tekton)
	if (m.root > 0) == ativo:
		erros.append("Rugido: linha do Tekton, ativo=%s" % ativo)
	if not ativo:
		m.imm = 0.0
		m.root = 0.0
	g.lentidao(m, 1.0, lyra)
	g.add_cold(m, 1.0, aion)
	g.cc(m, "stun", 0.5, atlas)
	if (m.slow > 0) == ativo or (m.cold > 0) == ativo or (m.stun > 0) == ativo:
		erros.append("Rugido: lentidão, frio ou atordoamento, ativo=%s" % ativo)
	g.areas = [{"o": aion, "k": "c", "x": m.x, "y": m.y, "r": 50.0, "aion_ult": true, "t": 1.0, "delay": 0.0}]
	g.SK.aion._areas_temporais(g, aion, g.DT)
	if (m.frz > 0) == ativo:
		erros.append("Rugido: tempo parado, ativo=%s" % ativo)
	g.areas = []
	if ativo:
		g.cc(m, "frz", 0.5, aion)
		atlas.x = m.x - 20.0
		atlas.y = m.y
		atlas.atlas_corrida_t = 0.2
		hp = m.hp
		g.SK.atlas._corrida(g, atlas, g.DT)
		if atlas.atlas_rebocado != null or m.jump > 0 or m.frz > 0 or m.hp >= hp or m.kx != 0 or m.ky != 0:
			erros.append("Rugido: impacto do Atlas precisa causar só dano")

static func rodar(g) -> Array:
	var erros := []
	var antes := [g.P, g.proj, g.areas, g.traps, g.gtime, g.mode]
	g.mode = "3x3"
	g.P = []
	g.proj = []
	g.areas = []
	g.traps = []
	for cls in ["brom", "arc", "tekton", "aion", "atlas"]:
		var o = g.make_fighter(cls, g.CENTER.x + g.P.size() * 90, false)
		o.team = 0 if g.P.is_empty() else 1
		o.y = g.CENTER.y
		o.inv = 0.0
		o.imm = 0.0
		o.hp = 9000.0
		o.maxhp = o.hp
		g.P.append(o)
	var m = g.P[0]
	m.slow = 2.0
	m.root = 2.0
	m.cold = 2.0
	m.pe = true
	for bloqueio in ["stun", "frz"]:
		m.set(bloqueio, 1.0)
		g.upd(m, g.DT)
		if m.has_meta("rugido_ate"):
			erros.append("Rugido usado com " + bloqueio)
		m.set(bloqueio, 0.0)
	m.pe = true
	g.upd(m, g.DT)
	m.pe = false
	if not m.has_meta("rugido_ate"):
		erros.append("Rugido não ativou sob prisão e lentidão")
		g.SK.brom.e_roar(g, m)
	if m.slow > 0 or m.root > 0 or m.cold > 0:
		erros.append("Rugido: não soltou o Brom")
	g.do_shift(m)
	for i in ceili(0.4 / g.DT):
		g.gtime += g.DT
		g.upd(m, g.DT)
	_provar(g, m, true, erros)
	var fim := float(m.get_meta("rugido_ate"))
	for i in ceili((fim - g.gtime) / g.DT) + 1:
		g.gtime += g.DT
		g.upd(m, g.DT)
	_provar(g, m, false, erros)
	g.P = antes[0]
	g.proj = antes[1]
	g.areas = antes[2]
	g.traps = antes[3]
	g.gtime = antes[4]
	g.mode = antes[5]
	return erros
