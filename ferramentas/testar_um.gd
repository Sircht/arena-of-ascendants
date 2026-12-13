extends SceneTree
# Roda um teste só: godot --headless --path . -s res://ferramentas/testar_um.gd -- teste_mapa_modular
var sim
var feito := false
func _initialize() -> void:
	sim = load("res://main.gd").new()
	sim.headless = true
	sim.auto_play = true
	sim.acc_name = "Teste"
	root.add_child(sim)
func _process(_dt: float) -> bool:
	if feito:
		return true
	feito = true
	sim.set_process(false)
	var p: Array = load("res://ferramentas/testes/" + OS.get_cmdline_user_args()[0] + ".gd").rodar(sim)
	for x in p:
		print("PROBLEMA: ", x)
	print("FIM ", p.size())
	return true
