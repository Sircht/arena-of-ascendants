extends SceneTree
# Abre a biblioteca em C++ e faz uma conta com ela, sem carregar o jogo. Quem chama:
# .github/workflows/contas-windows.yml, num projeto vazio só com a biblioteca.


func _init() -> void:
	if not ClassDB.class_exists(&"FaiscasNativas"):
		print("CONTAS FALHOU: a biblioteca não abriu em ", OS.get_name())
		quit(1)
		return
	var f = ClassDB.instantiate(&"FaiscasNativas")
	f.adicionar(1.0, 2.0, 10.0, 0.0, 1.0, Color.RED, 3.0, 0.0, false)
	f.passo(0.1)
	var e: PackedFloat64Array = f.estado()
	var certo: bool = e.size() == 5 and is_equal_approx(e[0], 2.0) and is_equal_approx(e[1], 2.0) and is_equal_approx(e[4], 0.1) and f.malha().size() == 12
	var mapa = ClassDB.instantiate(&"MapaNativo")
	var pecas := [Rect2(0, 0, 10, 10), Rect2(100, 0, 10, 10)]
	certo = certo and mapa.perto(pecas, Rect2(90, 0, 20, 20)) == [pecas[1]] and mapa.dentro(pecas, Vector2(105, 5), 0.0, 0) == 1
	certo = certo and mapa.apertado(pecas, Vector2(-5, 5), 10.0) and not mapa.apertado(pecas, Vector2(50, 5), 10.0)
	var esqueleto := Skeleton3D.new()
	esqueleto.add_bone("capa")
	var pano = ClassDB.instantiate(&"PanoNativo")
	pano.osso(0, 1.0, 1.0, 0.0, 1.0)
	pano.passo(esqueleto, 0.016, 0.0, 0.2, 0.0, 0.0, 58.0, 10.5, 0.5)
	var angulo: float = pano.estado()[0]
	certo = certo and angulo > 0.0 and is_equal_approx(esqueleto.get_bone_pose_rotation(0).x, sin(angulo * 0.5))
	esqueleto.free()
	print("CONTAS OK em " if certo else "CONTAS FALHOU em ", OS.get_name(), " ", e)
	quit(0 if certo else 1)
