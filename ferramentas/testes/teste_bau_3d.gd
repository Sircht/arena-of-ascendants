extends RefCounted
# Testes do baú de cartas 3D (arena3d/bau_3d.gd) sem abrir a cena da partida:
# dados em data/bau_3d.json, peças montam com malha, tampa abre com o progresso
# da regra, anel no raio real de abrir e estouro final quando a regra abre.
# A regra (cair, disputar, carta surpresa) continua em teste_cartas.gd.

const BAU_3D := preload("res://arena3d/bau_3d.gd")
const CENTRO := Vector2(468, 334)


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Baú 3D: " + s)
	var cfg: Dictionary = BAU_3D.ler_cfg()
	for chave in ["largura_m", "cor_madeira", "cor_azul_royal", "cor_dourado", "cor_gema", "tampa_abre_graus"]:
		if not cfg.has(chave):
			falha.call("falta %s em data/bau_3d.json" % chave)
	if not FileAccess.file_exists("res://arena3d/COMO-TROCAR-BAU.md"):
		falha.call("falta arena3d/COMO-TROCAR-BAU.md")
	var bau3d = BAU_3D.new()
	sim.add_child(bau3d)
	var mundo := func(x: float, y: float) -> Vector3:
		return Vector3((x - CENTRO.x) / 24.0, 0.0, (y - CENTRO.y) / 24.0)
	bau3d.preparar(mundo, sim.ccfg("bau_raio", 34.0), sim.ccfg("bau_segundos_para_abrir", 2.5))
	if absf(bau3d.raio_m - sim.ccfg("bau_raio", 34.0) / 24.0) > 0.001:
		falha.call("anel fora do bau_raio das cartas")
	var malhas := 0
	var pilha: Array = [bau3d]
	while not pilha.is_empty():
		var n = pilha.pop_back()
		if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0:
			malhas += 1
		pilha.append_array(n.get_children())
	if malhas < 30:
		falha.call("baú com poucas peças 3D: %d" % malhas)
	# fechado, abrindo e aberto pela regra
	sim.bau = {"x": CENTRO.x, "y": CENTRO.y, "cai": 1.0, "abre": 0.0, "quem": null}
	bau3d.atualizar(sim, 0.016)
	if not bau3d.visible:
		falha.call("baú invisível com baú na simulação")
	var tampa = bau3d.get_node("Corpo/Tampa")
	if absf(tampa.rotation_degrees.x) > 3.0:
		falha.call("tampa aberta sem ninguém abrindo: %.1f graus" % tampa.rotation_degrees.x)
	sim.bau = {"x": CENTRO.x, "y": CENTRO.y, "cai": 1.0, "abre": sim.ccfg("bau_segundos_para_abrir", 2.5) * 0.8, "quem": null}
	bau3d.atualizar(sim, 0.016)
	if tampa.rotation_degrees.x > -25.0:
		falha.call("tampa não abriu com o progresso: %.1f graus" % tampa.rotation_degrees.x)
	sim.bau = {}
	bau3d.atualizar(sim, 0.5)
	if not bau3d.visible or tampa.rotation_degrees.x > -60.0:
		falha.call("sem estouro final ao abrir de verdade")
	bau3d.atualizar(sim, 2.0)
	if bau3d.visible:
		falha.call("baú continuou visível depois do estouro")
	bau3d.free()
	return problemas
