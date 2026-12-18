extends RefCounted
# SELO ARCANO (data/selo_arcano.json, shaders/selo_arcano.gdshader,
# arena3d/selo_arcano.gd): quad do tamanho exato do raio, ult com 12 marcas
# e modo completo, bolha simples com 8 ticks, inimigo marcado no shader,
# revelação na canalização, colapso no fim e limpeza quando a área some.

const SELO := preload("res://arena3d/selo_arcano.gd")


class DonoFake:
	var team := 0


class SimFake:
	var areas: Array = []
	var ponto_visivel := true
	func visao_time() -> int:
		return 0
	func ponto_visto_por(_time: int, _x: float, _y: float) -> bool:
		return ponto_visivel


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Selo arcano: " + s)
	var no = SELO.new()
	sim.add_child(no)
	if no.cfg.is_empty():
		falha.call("data/selo_arcano.json não carregou")
	var fake := SimFake.new()
	var aliado := DonoFake.new()
	var inimigo := DonoFake.new()
	inimigo.team = 1
	var mundo := func(x: float, y: float) -> Vector3: return Vector3(x / 24.0, 0, y / 24.0)
	# ult aliada ativa, bolha inimiga ativa, aviso em canalização
	fake.areas = [
		{"o": aliado, "x": 468.0, "y": 334.0, "r": 150.0, "t": 1.0, "delay": 0.0, "dur": 2.0, "aion_ult": true},
		{"o": inimigo, "x": 600.0, "y": 334.0, "r": 120.0, "t": 2.9, "delay": 0.0, "dur": 3.0, "aion_bolha": true},
		{"o": aliado, "x": 300.0, "y": 334.0, "r": 150.0, "t": 0.5, "delay": 1.0, "dur": 0.0, "aion_aviso": true},
		{"o": aliado, "x": 0.0, "y": 0.0, "r": 50.0, "t": 0.0, "delay": 0.0, "dur": 1.0},
	]
	no.atualizar(fake, mundo)
	if no._quads.size() != 3:
		falha.call("esperava 3 quads (ult, bolha, aviso), veio %d" % no._quads.size())
	var quads: Array = no._quads.values()
	if quads.size() == 3:
		var ult_q: Dictionary = quads[0]
		var mi := ult_q["mi"] as MeshInstance3D
		if absf(mi.scale.x - 150.0 / 24.0 * 2.0) > 0.001:
			falha.call("quad da ult fora do raio exato: escala %s" % str(mi.scale.x))
		var mat := ult_q["mat"] as ShaderMaterial
		if float(mat.get_shader_parameter("marcas")) != 12.0:
			falha.call("ult sem 12 marcas horárias")
		if float(mat.get_shader_parameter("modo")) != 0.0:
			falha.call("ult fora do modo completo")
		if float(mat.get_shader_parameter("inimigo")) != 0.0:
			falha.call("ult aliada marcada como inimiga")
		if absf(float(mat.get_shader_parameter("restante")) - 0.5) > 0.01:
			falha.call("agulha sem metade do tempo restante")
		var bolha_mat := quads[1]["mat"] as ShaderMaterial
		if float(bolha_mat.get_shader_parameter("marcas")) != 8.0:
			falha.call("bolha sem 8 ticks")
		if float(bolha_mat.get_shader_parameter("modo")) != 1.0:
			falha.call("bolha fora do modo simples")
		if float(bolha_mat.get_shader_parameter("inimigo")) != 1.0:
			falha.call("bolha inimiga sem cor de perigo")
		if float(bolha_mat.get_shader_parameter("colapso")) <= 0.0:
			falha.call("bolha no fim sem colapso")
		var aviso_mat := quads[2]["mat"] as ShaderMaterial
		if absf(float(aviso_mat.get_shader_parameter("revelacao")) - 0.5) > 0.01:
			falha.call("canalização sem revelação angular na metade")
	# selo inimigo fora da fog de quem assiste não vaza para o espectador
	fake.ponto_visivel = false
	fake.areas = [
		{"o": inimigo, "x": 600.0, "y": 334.0, "r": 120.0, "t": 1.0, "delay": 0.0, "dur": 3.0, "aion_bolha": true},
	]
	no.atualizar(fake, mundo)
	if not no._quads.is_empty():
		falha.call("selo inimigo fora da fog vazou para o espectador")
	fake.ponto_visivel = true
	# área some, quad limpa
	fake.areas = []
	no.atualizar(fake, mundo)
	if not no._quads.is_empty():
		falha.call("quad ficou depois que a área acabou")
	sim.remove_child(no)
	no.free()
	return problemas
