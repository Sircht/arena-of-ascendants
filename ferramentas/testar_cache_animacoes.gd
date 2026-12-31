extends SceneTree
# Rodar com --headless --verbose para conferir também os recursos na saída.
const BIBLIOTECA := preload("res://arena3d/kaykit_retarget.gd")
const TESTE := preload("res://ferramentas/testes/teste_kaykit_herois.gd")

func _initialize() -> void:
	call_deferred("conferir")

func conferir() -> void:
	var antes := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var falhas := TESTE.rodar(root)
	var clipes := BIBLIOTECA._feitas.duplicate()
	falhas.append_array(TESTE.rodar(root))
	for chave in clipes:
		if BIBLIOTECA._feitas.get(chave) != clipes[chave]:
			falhas.append("Clipe recriado em cache: " + chave)
	var depois := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if depois > antes:
		falhas.append("Nós órfãos adicionais: %d" % (depois - antes))
	print("Clipes: ", clipes.size(), " | falhas: ", falhas)
	quit(int(not falhas.is_empty()))
