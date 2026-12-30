extends SceneTree
# Isola a atualização da lista de efeitos, sem custo de desenho ou shader.
class Camadas extends "res://arena3d/vfx_camadas_3d.gd":
	func _andar(_e: Dictionary, _k: float, _dt: float) -> void:
		pass

func _initialize() -> void:
	var cena := {"sim": {"state": "play", "DT": 0.01,
		"fx": {"render3d": true, "skills": {"fila_visual": [], "niveis": {}}}}}
	var fx := Camadas.new()
	for quantidade in [0, 64]:
		for i in range(quantidade):
			fx._vivos.append({"t": 0.0, "vida": 10000.0})
		var tempos: Array[int] = []
		for lote in range(11):
			var inicio := Time.get_ticks_usec()
			for i in range(1000):
				fx.atualizar(cena, 0.01)
			tempos.append(Time.get_ticks_usec() - inicio)
		tempos.sort()
		print(quantidade, " efeitos, mediana us por 1000 atualizações = ", tempos[5])
	fx._vivos.clear()
	for i in range(5):
		var no := Node3D.new()
		fx.add_child(no)
		fx._vivos.append({"no": no, "tipo": "quad", "reserva": "quad", "t": 0.0,
			"vida": 0.01 if i != 3 else 0.02, "resto": 0.01 if i == 1 else 0.0, "id": i})
	fx.atualizar(cena, 0.01)
	var ids := fx._vivos.map(func(e): return e.id)
	fx.atualizar(cena, 0.01)
	var ok: bool = ids == [1, 3] and fx.vivos() == 0 and fx._livres.quad.size() == 5
	fx.free()
	print("Ordem, expiração e reserva: ", ok)
	quit(0 if ok else 1)
