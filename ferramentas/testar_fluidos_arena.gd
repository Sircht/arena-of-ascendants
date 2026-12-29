extends SceneTree
# godot --headless -s ferramentas/testar_fluidos_arena.gd
func _init() -> void:
	var efeitos := preload("res://mundo/efeitos_arena.gd").new()
	var mat := ShaderMaterial.new()
	var tamanho := Vector2(512, 256)
	var emissores := [{"tipo": "brilho"}]
	for i in 10:
		emissores.append({"tipo": "cachoeira", "p": Vector2(i, 10), "w": 10.0, "h": 20.0, "cor": "lava"})
	efeitos.atualizar(mat, true, tamanho, emissores)
	if mat.get_shader_parameter("n_fluids") != 8 or mat.get_shader_parameter("fluids")[7] != Vector4(1, 4, 12, 32):
		falhar("Limite ou ordem das cachoeiras")
		return
	emissores.resize(2)
	efeitos.invalidar()
	efeitos.atualizar(mat, true, tamanho, emissores)
	if mat.get_shader_parameter("n_fluids") != 1 or mat.get_shader_parameter("fluids")[1] != Vector4.ZERO:
		falhar("Troca de mapa com a mesma escala")
		return
	efeitos.atualizar(mat, false, tamanho, emissores)
	if mat.get_shader_parameter("n_fluids") != 0:
		falhar("Saída da partida")
		return
	efeitos.atualizar(mat, true, tamanho, emissores)
	mat = ShaderMaterial.new()
	efeitos.atualizar(mat, true, tamanho, emissores)
	if mat.get_shader_parameter("n_fluids") != 1:
		falhar("Troca de material")
		return
	efeitos.atualizar(mat, true, tamanho * 2, emissores)
	if mat.get_shader_parameter("uv_per_px") != Vector2.ONE / (tamanho * 2):
		falhar("Mudança de escala")
		return
	print("Fluidos da arena OK")
	quit()


func falhar(motivo: String) -> void:
	push_error(motivo)
	quit(1)
