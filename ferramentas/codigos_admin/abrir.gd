extends SceneTree
# Abre a janela da ferramenta admin: ferramentas/codigos_promocionais.bat

func _initialize() -> void:
	root.mode = Window.MODE_WINDOWED
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 720)
	root.min_size = Vector2i(1100, 640)
	root.title = "Arena of Ascendants: códigos promocionais"
	root.move_to_center()
	root.add_child(load("res://ferramentas/codigos_admin/janela.gd").new())
