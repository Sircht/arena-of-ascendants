extends SceneTree

const UIH := preload("res://interface/ui_hub.gd")

func _init() -> void:
	var falhas: Array[String] = []
	var main := FileAccess.get_file_as_string("res://main.gd")
	var hub := FileAccess.get_file_as_string("res://interface/ui_hub.gd")
	var pausa := FileAccess.get_file_as_string("res://interface/ui_pause.gd")
	var cidade := FileAccess.get_file_as_string("res://interface/ui_city.gd")
	var gr := UIH.gear_rect()
	var lr := UIH.logout_rect()
	if not gr.has_area() or gr.size.x > 28.0 or gr.size.y > 28.0: falhas.append("engrenagem maior que 28x28")
	if gr.intersects(lr) or lr.position.x - gr.end.x < 16.0: falhas.append("engrenagem colada ao sair")
	if not hub.contains("logout_confirm = true"): falhas.append("sair da conta sem confirmacao")
	if hub.contains("KEY_ENTER"): falhas.append("Enter ainda aciona o hub")
	if pausa.contains("KEY_ENTER"): falhas.append("Enter ainda aciona o menu")
	if cidade.contains("KEY_ENTER"): falhas.append("Enter ainda abre chat na cidade")
	if not main.contains("code == KEY_H"): falhas.append("Dojo sem trava de teclas")
	if main.contains("training_key(KEY_Y)") or main.contains("training_key(KEY_0)"): falhas.append("atalho escondido do Dojo")
	if falhas.is_empty():
		print("TESTE HUB DOJO TECLAS OK")
		quit(0)
	else:
		for f in falhas: push_error(f)
		quit(1)
