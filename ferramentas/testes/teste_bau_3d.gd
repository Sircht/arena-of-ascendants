extends RefCounted
# Testes da arca de cartas 3D (arena3d/bau_3d.gd) sem abrir a cena da partida: modelo, ligação com a cena,
# tampa que abre com o progresso, brilho discreto fechada e na cor da raridade depois de aberta.
# A regra (cair, disputar, abrir) fica em teste_cartas.gd e o conteúdo em teste_bau_loot.gd.

const BAU_3D := preload("res://arena3d/bau_3d.gd")
const CENTRO := Vector2(468, 334)


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Baú 3D: " + s)
	var salvo_bau = sim.bau
	var salvo_fim = sim.bau_fim
	var cfg: Dictionary = BAU_3D.ler_cfg()
	for chave in ["dobradica_m", "tampa_abre_graus", "tampa_abre_total_graus", "brilho_fechado", "brilho_aberto", "raridades"]:
		if not cfg.has(chave):
			falha.call("falta %s em data/bau_3d.json" % chave)
	for r in ["comum", "rara", "lendaria", "maldita"]:
		if not cfg.get("raridades", {}).get(r, {}).has("cor"):
			falha.call("falta a luz da raridade %s em data/bau_3d.json" % r)
	if not FileAccess.file_exists("res://arena3d/COMO-TROCAR-BAU.md"):
		falha.call("falta arena3d/COMO-TROCAR-BAU.md")
	# a partida precisa criar a arca E atualizar todo quadro: sem isso ela cai e ninguém vê
	var cena := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	if not cena.contains("bau3d.atualizar(sim, dt)") or not cena.contains("bau3d.preparar(Callable(self, \"_mundo\")"):
		falha.call("a partida 3D não desenha a arca (arena3d/jogo_base.gd)")

	var bau3d = BAU_3D.new()
	sim.add_child(bau3d)
	var mundo := func(x: float, y: float) -> Vector3:
		return Vector3((x - CENTRO.x) / 24.0, 0.0, (y - CENTRO.y) / 24.0)
	bau3d.preparar(mundo, sim.ccfg("bau_raio", 34.0), sim.ccfg("bau_segundos_para_abrir", 2.5))
	if absf(bau3d.raio_m - sim.ccfg("bau_raio", 34.0) / 24.0) > 0.001:
		falha.call("anel fora do bau_raio das cartas")
	var malhas := 0
	for n in bau3d.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or n.mesh.get_surface_count() == 0:
			falha.call("peça sem malha: %s" % n.name)
		malhas += 1
	if malhas > 12:
		falha.call("peças demais para desenhar: %d" % malhas)

	var abrir: float = sim.ccfg("bau_segundos_para_abrir", 2.5)
	var tampa = bau3d.get_node("Corpo/Tampa")
	var mat: ShaderMaterial = bau3d.get_node("Corpo/Madeira").material_override
	sim.bau_fim = {"rar": "comum", "n": 7}      # baú de antes: não pode reabrir sozinho
	sim.bau = {}
	bau3d.atualizar(sim, 0.016)
	if bau3d.visible:
		falha.call("arca visível sem baú na partida")
	sim.bau = {"x": CENTRO.x, "y": CENTRO.y, "cai": 1.0, "abre": 0.0, "quem": null, "qual": "rara"}
	bau3d.atualizar(sim, 0.016)
	if not bau3d.visible:
		falha.call("arca invisível com baú na simulação")
	if absf(tampa.rotation_degrees.x) > 1.0:
		falha.call("tampa aberta sem ninguém abrindo: %.1f graus" % tampa.rotation_degrees.x)
	var fechado: float = mat.get_shader_parameter("forca_brilho")
	if mat.get_shader_parameter("cor_brilho") != bau3d.cor_de("rara"):
		falha.call("a pista da qualidade não está na cor dela")
	sim.bau["abre"] = abrir * 0.8
	bau3d.atualizar(sim, 0.016)
	if tampa.rotation_degrees.x > -8.0:
		falha.call("tampa não abriu com o progresso: %.1f graus" % tampa.rotation_degrees.x)
	# abriu com lendária dentro: a cor é a do que veio, mais forte que fechada
	sim.bau = {}
	sim.bau_fim = {"rar": "lendaria", "n": 8}
	bau3d.atualizar(sim, 0.016)
	bau3d.atualizar(sim, 0.6)
	if not bau3d.visible or tampa.rotation_degrees.x > -70.0:
		falha.call("a arca não escancarou ao abrir de verdade")
	if mat.get_shader_parameter("cor_brilho") != bau3d.cor_de("lendaria") or float(mat.get_shader_parameter("forca_brilho")) <= fechado:
		falha.call("a arca aberta não acendeu na cor da raridade do que veio")
	if not bau3d.get_node("Corpo/Carta").visible:
		falha.call("a carta não subiu")
	bau3d.atualizar(sim, 9.0)
	if bau3d.visible:
		falha.call("arca continuou visível depois de mostrar a carta")
	# o round acabou com o baú fechado: some sem fingir que abriu
	sim.bau = {"x": CENTRO.x, "y": CENTRO.y, "cai": 1.0, "abre": abrir * 0.9, "quem": null, "qual": "comum"}
	bau3d.atualizar(sim, 0.016)
	sim.bau = {}
	bau3d.atualizar(sim, 0.016)
	if bau3d.visible:
		falha.call("arca abriu sem ninguém ter aberto")
	bau3d.free()
	sim.bau = salvo_bau
	sim.bau_fim = salvo_fim
	return problemas
