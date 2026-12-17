extends SceneTree
# Regressao: Daiken subiu sem animacao (pose_position REST no Blender congelou
# todos os clipes no GLB) e gigante (altura_corpo_geo_m 1,8 com balde a 3,05).
# Este teste carrega o GLB de verdade e exige clipe com movimento e escala sã.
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
			for nome in ["Guarda", "Corrida_Ninja", "A1_Reto", "A2_Reverso", "A3_Palma", "Q_Montanha", "Shift_Passo", "E_Onda", "R_Ativar"]:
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
