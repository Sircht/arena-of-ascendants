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
	print("CONTAS OK em " if certo else "CONTAS FALHOU em ", OS.get_name(), " ", e)
	quit(0 if certo else 1)
