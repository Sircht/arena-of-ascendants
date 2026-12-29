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
	func na_tela(lista: Array) -> Array:
		return lista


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
	# ult do Ponteiro (chuva de lanças): mesmo selo completo da outra forma
	fake.areas = [
		{"o": aliado, "x": 468.0, "y": 334.0, "r": 120.0, "t": 1.0, "delay": 0.0, "dur": 2.0, "aion_lancas": true},
	]
	no.atualizar(fake, mundo)
	if no._quads.size() != 1:
		falha.call("chuva de lanças do Ponteiro sem selo no chão")
	elif fake.areas[0].has("_selo_id"):
		falha.call("o desenho escreveu dentro da área da simulação")
	# área some, quad limpa
	fake.areas = []
	no.atualizar(fake, mundo)
	if not no._quads.is_empty():
		falha.call("quad ficou depois que a área acabou")
	sim.remove_child(no)
	no.free()
	# a cena da partida precisa criar e atualizar o selo: main.gd não desenha
	# essas áreas no 3D e conta com ele (sem isto o E e a ult ficam invisíveis)
	var jogo := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	for trecho in ["SELO_ARCANO.new()", "add_child(selo_arcano)", "selo_arcano.atualizar(sim, _mundo)"]:
		if not jogo.contains(trecho):
			falha.call("arena3d/jogo_base.gd não liga o selo (falta %s): E e ult do Aion ficam invisíveis" % trecho)
	# toda receita aion/* pedida pelo código existe, e as cenas dela abrem
	var receitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/aion.json"))["skills"]
	var busca := RegEx.create_from_string("\"aion/([a-z0-9_]+)\"")
	for achado in busca.search_all(FileAccess.get_file_as_string("res://herois/skills_aion.gd")):
		if not receitas.has(achado.get_string(1)):
			falha.call("receita aion/%s não existe em data/efeitos_skill/aion.json" % achado.get_string(1))
	var cenas := RegEx.create_from_string("res://[^\"]+\\.tscn")
	for achado in cenas.search_all(JSON.stringify(receitas).replace("\\/", "/")):
		var pacote = load(achado.get_string()) if ResourceLoader.exists(achado.get_string()) else null
		if pacote == null:
			falha.call("cena de efeito não abre: " + achado.get_string())
			continue
		var peca: Node = pacote.instantiate()
		if not peca.has_method("andar"):
			falha.call("cena de efeito sem andar(): " + achado.get_string())
		peca.free()
	return problemas
