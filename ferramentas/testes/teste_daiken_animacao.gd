extends SceneTree
# Regressao: Daiken subiu sem animacao (pose_position REST no Blender congelou
# todos os clipes no GLB) e gigante (altura_corpo_geo_m 1,8 com balde a 3,05).
# Este teste carrega o GLB de verdade e exige clipe com movimento e escala sã.
# Pernas nas oito direcoes (18/12/2026): so quadril e pernas do pacote RPG
# gratuito da Explosive, identidade ninja preservada. Trava clipes novos,
# configuracao (idle neutro, mortal no Shift, giro no E, tronco para a mira)
# e a regra do braco para tras so correndo para a frente rapido sem atacar.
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
			for nome in ["Guarda", "Corrida_Ninja", "A1_Reto", "A2_Reverso", "A3_Palma", "Q_Montanha", "Shift_Passo", "E_Onda", "R_Ativar", "Shift_Mortal", "E_Giro_Abaixado", "Pernas_Idle_Neutro", "Corrida_Ninja_Pernas_Frente", "Pernas_Andar_FrenteDireita", "Pernas_Andar_Direita", "Pernas_Andar_TrasDireita", "Pernas_Andar_Tras", "Pernas_Andar_TrasEsquerda", "Pernas_Andar_Esquerda", "Pernas_Andar_FrenteEsquerda", "Pernas_Basico_Andando_Frente", "Pernas_Basico_Andando_Direita", "Pernas_Q1_Badalada_Andando", "Pernas_Q2_Badalada_Andando", "Pernas_Q3_Badalada_Andando"]:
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

func _achar(n):
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r = _achar(c)
		if r != null:
			return r
	return null
