extends SceneTree
# Usar com janela para medir a captura. Headless confere que não há leitura de tela.
func _initialize() -> void:
	call_deferred("rodar")

func rodar() -> void:
	var jogo = load("res://main.gd").new()
	jogo.headless = true
	root.add_child(jogo)
	jogo.set_process(false)
	if jogo.trans_img == null:
		jogo.setup_transition()
	jogo.settings["transicoes"] = 1.0
	await process_frame
	await process_frame
	jogo.last_screen = "outra"
	jogo.update_transition(0.0)
	var tela := DisplayServer.get_name() != "headless"
	var ok: bool = jogo.trans_img.visible == tela
	if tela and jogo.trans_img.texture != null:
		var imagem: Image = jogo.trans_img.texture.get_image()
		print("Captura em bytes ", imagem.get_data_size())
		jogo.update_transition(jogo.TRANS_DUR * 0.5)
		ok = ok and is_equal_approx(jogo.trans_img.modulate.a, 0.5)
	elif tela:
		ok = false
	jogo.update_transition(jogo.TRANS_DUR)
	print("Captura retida ", jogo.trans_img.texture != null)
	ok = ok and not jogo.trans_img.visible and jogo.trans_img.texture == null
	print("Transição OK ", ok)
	quit(0 if ok else 1)
