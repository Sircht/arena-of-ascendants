extends SceneTree
# Repete o teste dos 60 bots com várias sementes (cada uma é uma luta diferente), para achar bot preso
# que uma semente só não mostra.
# Uso: godot --headless --path . -s res://ferramentas/testar_sementes.gd -- 1 10   (da semente 1 à 10)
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
	var teste = load("res://ferramentas/testes/teste_travessia_60_bots.gd")
	var a := OS.get_cmdline_user_args()
	var ruins := 0
	for s in range(int(a[0]), int(a[1]) + 1):
		teste.semente = s
		var p: Array = teste.rodar(sim)
		ruins += int(not p.is_empty())
		for x in p:
			print("semente %d PROBLEMA: %s" % [s, x])
	print("FIM: %d de %d sementes com problema" % [ruins, int(a[1]) - int(a[0]) + 1])
	quit(0 if ruins == 0 else 1)
	return true
