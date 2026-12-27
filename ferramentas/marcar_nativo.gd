extends SceneTree
# Depois de compilar nativo/: guarda de qual código a biblioteca saiu (ver nativo/LEIA-ME.md).


func _init() -> void:
	var teste := load("res://ferramentas/testes/teste_faiscas_nativas.gd")
	var f := FileAccess.open(teste.MARCA, FileAccess.WRITE)
	f.store_string(teste.marca_das_fontes() + "\n")
	quit()
