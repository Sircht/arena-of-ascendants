extends SceneTree
# Teste isolado de preenchimento do formulário, sem registrar contas.
func _initialize() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	print("NOME ", g.f_name, " ESTADO ", g.state)
	quit(0 if g.f_name == "Lyra_62" and g.state == "login" and g.acc_name == "" else 1)
