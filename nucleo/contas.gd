extends RefCounted
# Porta para as contas em C++ (nativo/, ver nativo/LEIA-ME.md). Quem usa precisa ter o mesmo caminho em GDScript,
# para quando a biblioteca não abre: criar() devolve null nesse caso.

static var mapa = criar(&"MapaNativo")   # perguntas aos obstáculos; não guarda nada, um serve para o jogo todo
static var nevoa = criar(&"NevoaNativa")   # névoa de guerra, célula por célula; também sem memória


static func criar(classe: StringName):
	return ClassDB.instantiate(classe) if ClassDB.class_exists(classe) else null
