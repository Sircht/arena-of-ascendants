extends SceneTree
# Regressao: Daiken subiu sem animacao (pose_position REST no Blender congelou
# todos os clipes no GLB) e gigante (altura_corpo_geo_m 1,8 com balde a 3,05).
# Este teste carrega o GLB de verdade e exige clipe com movimento e escala sã.
# Pernas nas oito direcoes (18/12/2026): so quadril e pernas do pacote RPG
# gratuito da Explosive, identidade ninja preservada. Trava clipes novos,
# configuracao (idle neutro, mortal no Shift, giro no E, tronco para a mira)
# e a regra do braco para tras so correndo para a frente rapido sem atacar.
# Corpo e clipes novos (22/12/2026): ferramentas/daiken/gerar.py. Trava tambem
# Q1, Q2 e Q3 com clipe e pose diferentes, pe sem afundar no chao e tecido vivo.
const OITO := ["Frente", "FrenteDireita", "Direita", "TrasDireita", "Tras", "TrasEsquerda", "Esquerda", "FrenteEsquerda"]


func _init() -> void:
	var falhas: Array = []
	var h3 = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))
	var cfg: Dictionary = h3.get("daiken", {})
	if float(cfg.get("altura_m", 0.0)) > 2.2:
		falhas.append("Daiken altura_m grande demais perto do Atlas")
	if float(cfg.get("altura_corpo_geo_m", 0.0)) < 2.8:
		falhas.append("Daiken altura_corpo_geo_m nao bate com o topo do balde (3,05)")
	var cena = load(str(cfg.get("modelo", "")))
	if cena == null:
		falhas.append("GLB do Daiken nao carrega")
	else:
		var inst = cena.instantiate()
		root.add_child(inst)
		var ap = _achar(inst)
		if ap == null:
			falhas.append("Daiken sem AnimationPlayer")
		else:
			var nomes: Array = ["Pernas_Idle_Neutro", "Trote_Frente", "A1_Reto", "A2_Reverso", "A3_Palma", "R_A1_Reto", "R_A2_Reverso", "R_A3_Palma", "Q1_Badalada", "Q2_Badalada", "Q3_Badalada", "R_Q1_Badalada", "R_Q2_Badalada", "R_Q_Montanha", "E_Giro_Abaixado", "R_Ativar", "R_Onda_Cone", "Shift_Mortal", "Pouso", "Parada", "Giro_Esquerda", "Giro_Direita", "Dano", "Atordoado", "Morte"]
			for d in OITO:
				nomes.append("Corrida_" + d)
				nomes.append("Basico_Andando_" + d)
			_conferir_movimento(inst, ap, cfg, falhas)
			for nome in nomes:
				if not ap.has_animation(nome):
					falhas.append("Daiken sem clipe " + nome)
					continue
				var an = ap.get_animation(nome)
				var move := false
				for t in an.get_track_count():
					if an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
						continue
					var q0: Quaternion = an.track_get_key_value(t, 0)
					for k in an.track_get_key_count(t):
						if q0.angle_to(an.track_get_key_value(t, k)) > 0.02:
							move = true
							break
					if move:
						break
				if not move:
					falhas.append("Clipe congelado (sem rotacao): " + nome)

	# configuracao ligada: mortal no Shift, giro no E, idle neutro, tronco na mira
	var clipes: Dictionary = cfg.get("clipes", {})
	if str(clipes.get("dash", "")) != "Shift_Mortal":
		falhas.append("Daiken dash nao e o mortal aprovado")
	if str(clipes.get("idle", "")) != "Pernas_Idle_Neutro":
		falhas.append("Daiken idle nao e o neutro em pe aprovado")
	if str(cfg.get("golpes", {}).get("e", {}).get("clipe", "")) != "E_Giro_Abaixado":
		falhas.append("Daiken E nao e o giro abaixado aprovado")
	if str(cfg.get("virar_para", "")) != "mira":
		falhas.append("Daiken tronco nao fica para a mira (pernas nas oito direcoes)")
	# arquivo modular das pernas: oito direcoes com clipe existente e limiares
	var pernas = JSON.parse_string(FileAccess.get_file_as_string("res://data/daiken_pernas.json"))
	if not (pernas is Dictionary) or pernas.get("direcoes", []).size() != 8:
		falhas.append("data/daiken_pernas.json sem as oito direcoes")
	else:
		var pn: Dictionary = pernas.get("pose_ninja", {})
		var visual = load("res://arena3d/heroi_visual_3d.gd")
		if visual.peso_pose_ninja(0.0, 5.0, false, pn) < 0.99:
			falhas.append("pose ninja nao e total correndo para a frente rapido")
		if visual.peso_pose_ninja(90.0, 5.0, false, pn) > 0.01:
			falhas.append("braco para tras vazou para o ladinho")
		if visual.peso_pose_ninja(180.0, 5.0, false, pn) > 0.01:
			falhas.append("braco para tras vazou para o recuo")
		if visual.peso_pose_ninja(0.0, 5.0, true, pn) > 0.01:
			falhas.append("pose ninja nao zera atacando")
		if visual.peso_pose_ninja(0.0, 1.0, false, pn) > 0.01:
			falhas.append("pose ninja nao zera andando devagar para a frente")
		var diag: float = visual.peso_pose_ninja(45.0, 5.0, false, pn)
		if diag <= 0.05 or diag >= 0.95:
			falhas.append("diagonal da frente nao fica parcial descendo para a guarda")
	if not FileAccess.file_exists("res://assets/daiken/3d/LICENCA-PERNAS-RPG.md"):
		falhas.append("sem nota de licenca e credito da Explosive junto do asset")
	if falhas.is_empty():
		print("TESTE DAIKEN ANIMACAO OK")
	else:
		for f in falhas:
			push_error(f)
	quit(0 if falhas.is_empty() else 1)

# Poses de verdade, com o esqueleto: cada badalada no seu impacto e os pes durante a corrida.
func _conferir_movimento(inst, ap: AnimationPlayer, cfg: Dictionary, falhas: Array) -> void:
	var esq: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var golpes: Dictionary = cfg.get("golpes", {})
	if not bool(cfg.get("golpe_exato", false)):
		falhas.append("sem golpe_exato o Q2, o Q3 e a onda do R tocam o clipe errado")
	var maos := {}
	for q in ["q1", "q2", "q3"]:
		var g: Dictionary = golpes.get(q, {})
		_pose(ap, esq, str(g.get("clipe", "")), float(g.get("impacto", 0.0)))
		maos[q] = [_osso(esq, "Palma.L"), _osso(esq, "Palma.R"), _osso(esq, "Quadril"), _osso(esq, "FX_Palma.R")]
	for par in [["q1", "q2"], ["q2", "q3"], ["q1", "q3"]]:
		if golpes[par[0]]["clipe"] == golpes[par[1]]["clipe"]:
			falhas.append("%s e %s com o mesmo clipe" % par)
		var soma := 0.0
		for i in range(3):
			soma += (maos[par[0]][i] as Vector3).distance_to(maos[par[1]][i])
		if soma < 1.0:
			falhas.append("%s e %s quase iguais no impacto (%.2f m somados)" % [par[0], par[1], soma])
	if maos["q3"][3].y > 0.68:
		falhas.append("a palma do Q3 nao chega ao chao (%.2f m)" % maos["q3"][3].y)
	# corrida: os dois pes trocam de lugar, nenhum afunda, e a bandana balanca
	var troca := 0
	var antes := 0.0
	var ponta: Array = []
	for i in range(17):
		_pose(ap, esq, "Corrida_Frente", ap.get_animation("Corrida_Frente").length * i / 16.0)
		var pe := _osso(esq, "DedosPe.L")
		var pd := _osso(esq, "DedosPe.R")
		if minf(pe.y, pd.y) < -0.05:
			falhas.append("pe afunda no chao na corrida")
			break
		if signf(pe.z - pd.z) != antes:
			troca += 1
			antes = signf(pe.z - pd.z)
		ponta.append(_osso(esq, "cape_bandana_a_3"))
	if troca < 3:
		falhas.append("a corrida nao alterna as pernas")
	var anda := 0.0
	for p in ponta:
		anda = maxf(anda, (p as Vector3).distance_to(ponta[0]))
	if anda < 0.04:
		falhas.append("a bandana corre dura")


# pose do clipe montada na mao, osso por osso (o teste roda antes de a arvore comecar a andar)
var _pose_atual := {}
func _pose(ap: AnimationPlayer, esq: Skeleton3D, clipe: String, t: float) -> void:
	_pose_atual.clear()
	var an := ap.get_animation(clipe)
	for i in range(an.get_track_count()):
		var osso := str(an.track_get_path(i).get_concatenated_subnames())
		var d: Dictionary = _pose_atual.get_or_add(osso, {})
		match an.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				d["r"] = an.rotation_track_interpolate(i, t)
			Animation.TYPE_POSITION_3D:
				d["p"] = an.position_track_interpolate(i, t)


func _osso(esq: Skeleton3D, nome: String) -> Vector3:
	var x := Transform3D()
	var i := esq.find_bone(nome)
	while i >= 0:
		var r := esq.get_bone_rest(i)
		var d: Dictionary = _pose_atual.get(esq.get_bone_name(i), {})
		x = Transform3D(Basis(d.get("r", r.basis.get_rotation_quaternion())), d.get("p", r.origin)) * x
		i = esq.get_bone_parent(i)
	return x.origin


func _achar(n):
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r = _achar(c)
		if r != null:
			return r
	return null
