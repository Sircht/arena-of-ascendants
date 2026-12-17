extends SceneTree

func _init() -> void:
	var falhas: Array[String] = []
	var main := FileAccess.get_file_as_string("res://main.gd")
	var hub := FileAccess.get_file_as_string("res://interface/ui_hub.gd")
	var pausa := FileAccess.get_file_as_string("res://interface/ui_pause.gd")
	var cidade := FileAccess.get_file_as_string("res://interface/ui_city.gd")
	if not main.contains("Rect2(812, 56, 42, 32)"): falhas.append("engrenagem pequena/colada")
	if not hub.contains("logout_confirm = true"): falhas.append("sair da conta sem confirmacao")
	if hub.contains("KEY_ENTER"): falhas.append("Enter ainda aciona o hub")
	if pausa.contains("KEY_ENTER"): falhas.append("Enter ainda aciona o menu")
	if cidade.contains("KEY_ENTER"): falhas.append("Enter ainda abre chat na cidade")
	if not main.contains("if k == KEY_H"): falhas.append("Dojo sem trava de teclas")
	if main.contains("training_key(KEY_Y)") or main.contains("training_key(KEY_0)"): falhas.append("atalho escondido do Dojo")
	if falhas.is_empty():
		print("TESTE HUB DOJO TECLAS OK")
		quit(0)
	else:
		for f in falhas: push_error(f)
		quit(1)
