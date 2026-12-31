extends RefCounted
# Rework dos personagens: arte de apresentacao dos 6 herois no mesmo
# formato, com alfa, e modelos 3D com material toon e contorno.

static func rodar(_sim = null) -> Array:
	var problemas: Array = []
	for cls in ["war", "arc", "mag", "dk", "brom", "ves"]:
		var path := "res://assets/%s/selecao.png" % cls
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null or img.is_empty():
			problemas.append("Rework: arte nao carregou: " + path)
			continue
		if img.get_width() != 825 or img.get_height() != 1050:
			problemas.append("Rework: arte fora de 825x1050: %s %s" % [path, img.get_size()])
		if not img.detect_alpha():
			problemas.append("Rework: arte sem alfa: " + path)
		var usado := img.get_used_rect()
		if usado.size.y < 560:
			problemas.append("Rework: heroi pequeno demais na arte: %s %s" % [path, usado.size])
	var HeroiVisual3D = load("res://arena3d/heroi_visual_3d.gd")
	for cls in ["war", "brom", "dk", "ves"]:
		var visual = HeroiVisual3D.new()
		if not visual.configurar(cls):
			problemas.append("Rework: modelo 3D nao configurou: " + cls)
		else:
			var conferiu := false
			for mi in visual.malhas:
				var inst := mi as MeshInstance3D
				for i in range(inst.mesh.get_surface_count()):
					var mat = inst.get_surface_override_material(i)
					if mat is StandardMaterial3D:
						conferiu = true
						if mat.diffuse_mode != BaseMaterial3D.DIFFUSE_TOON:
							problemas.append("Rework: material sem toon: " + cls)
						if not mat.rim_enabled:
							problemas.append("Rework: material sem luz de borda: " + cls)
						if mat.next_pass == null:
							problemas.append("Rework: material sem contorno: " + cls)
			if not conferiu:
				problemas.append("Rework: nenhum material conferido: " + cls)
		visual.free()
	for cls in ["war", "arc", "mag", "dk", "brom", "ves"]:
		var splash := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s/splash_rework.jpg" % cls))
		if splash == null or splash.is_empty() or splash.get_width() < 700:
			problemas.append("Rework: splash faltando ou pequeno: " + cls)
		var quadros := ["atk_s0", "run_s0"] if cls == "ves" else ["idle", "run1"]
		for q in quadros:
			var fr := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s/%s.png" % [cls, q]))
			if fr == null or fr.is_empty() or not fr.detect_alpha():
				problemas.append("Rework: quadro sem alfa: %s/%s" % [cls, q])
	print("   rework personagens: 6 splash, 6 recortes, quadros idle/run, 4 modelos toon, ok = %s" % problemas.is_empty())
	return problemas
