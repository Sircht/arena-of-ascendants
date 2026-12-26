extends "res://arena3d/mapa_runas.gd"

# CENÁRIO DO DOJO: uma ilha de jardim no mar de nuvens, com as mesmas peças, tintas e luz das Ilhas Partidas.
# Só desenho. Colisão, terminal, altar e círculos continuam em arena3d/mapa_dojo.gd.
#   data/mapas3d/dojo_ilha.json ... contorno da ilha, muros, árvores e o que aparece no fundo
#   ferramentas/pintar_dojo.py .... máscara do chão (onde é pedra, manchas de luz e sombra)


func _init() -> void:
	super("res://data/mapas3d/dojo_ilha.json")


func _pintura() -> String:
	return "res://assets/arena3d/dojo_pintura.png"


func construir() -> void:
	_ambiente()
	_chao()
	props_biomas = PropsBiomas.new()
	props_biomas.name = "PropsBiomas"
	add_child(props_biomas)
	props_biomas.preparar(self)
	_carregar_pecas()
	for e in layout.get("enfeites", []):
		var p := Vector2(float(e[2]), float(e[3]))
		instancias.append({"rects": [Rect2(p, Vector2.ZERO).grow(0.7)]})
		props_biomas.por(str(e[0]), str(e[1]), PropsBiomas._pose(Vector3(p.x, 0.0, p.y), deg_to_rad(float(e[4])),
			Vector3.ONE * float(e[5])))
	_beirada()
	_tufos()
	props_biomas.montar()
	_circulo_no_chao(Vector2(0, 1.04), 4.6)      # meio da quadra
