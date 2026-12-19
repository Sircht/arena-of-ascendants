extends RefCounted
# Testes do meteoro 3D (arena3d/meteoro_3d.gd) sem abrir a cena da partida:
# dados em data/meteoro_3d.json, rocha com malha e fendas, aviso no raio real
# do dano, sombra crescendo na queda e impacto quando o meteoro some da sim.
# A regra (aviso, raio, dano) continua em nucleo/cartas.gd + data/cartas.json.

const METEORO_3D := preload("res://arena3d/meteoro_3d.gd")
const CENTRO := Vector2(468, 334)


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Meteoro 3D: " + s)
	var cfg: Dictionary = METEORO_3D.ler_cfg()
	for chave in ["rocha_raio_m", "fenda_cor", "altura_queda_m", "chama_comprimento_m",
			"aviso_cor", "impacto_particulas", "cratera_segundos"]:
		if not cfg.has(chave):
			falha.call("falta %s em data/meteoro_3d.json" % chave)
	if not FileAccess.file_exists("res://arena3d/COMO-TROCAR-METEORO.md"):
		falha.call("falta arena3d/COMO-TROCAR-METEORO.md")
	# Trava de regressão: a rocha existia, mas a cena da partida parou de
	# criar o nó em um merge e o meteoro sumiu do jogo com a regra rodando.
	# A partida 3D precisa criar, preparar e atualizar o Meteoro3D.
	var jogo_base := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	for trecho in ["meteoro_3d.gd", "meteoro3d = Meteoro3DScript.new()",
			"meteoro3d.preparar(", "meteoro3d.atualizar(sim, dt)"]:
		if not jogo_base.contains(trecho):
			falha.call("arena3d/jogo_base.gd sem religar o meteoro: falta " + trecho)
	var meteoro3d = METEORO_3D.new()
	sim.add_child(meteoro3d)
	meteoro3d.preparar(func(x: float, y: float) -> Vector3:
		return Vector3((x - CENTRO.x) / 24.0, 0.0, (y - CENTRO.y) / 24.0))
	var pedra = meteoro3d._slots[0]["pedra"]
	if pedra.mesh == null or pedra.mesh.get_surface_count() == 0:
		falha.call("rocha sem malha")
	else:
		var arr: Array = pedra.mesh.surface_get_arrays(0)
		if arr[Mesh.ARRAY_VERTEX].size() < 500:
			falha.call("rocha com poucos vértices: %d" % arr[Mesh.ARRAY_VERTEX].size())
		var fendas := 0
		for c in arr[Mesh.ARRAY_COLOR]:
			if c.r > 0.5:
				fendas += 1
		if fendas == 0:
			falha.call("rocha sem fenda de lava")
	# queda completa: aviso enche, sombra cresce, some e impacta
	sim.meteoros = [{"x": CENTRO.x, "y": CENTRO.y, "t": 0.0}]
	meteoro3d.atualizar(sim, 0.016)
	var slot: Dictionary = meteoro3d._slots[0]
	if not slot["raiz"].visible:
		falha.call("meteoro não apareceu")
	var raio_real: float = sim.ccfg("meteoro_raio", 70.0) / 24.0
	if absf(slot["aviso"].scale.x - raio_real) > 0.01:
		falha.call("aviso fora do raio real do dano")
	var sombra_ini: float = slot["sombra"].scale.x
	var alt_ini: float = slot["corpo"].position.y
	sim.meteoros[0]["t"] = sim.ccfg("meteoro_aviso", 1.3) * 0.95
	meteoro3d.atualizar(sim, 0.016)
	if slot["sombra"].scale.x <= sombra_ini:
		falha.call("sombra não cresceu na queda")
	if slot["corpo"].position.y >= alt_ini:
		falha.call("pedra não desceu")
	sim.meteoros = []
	meteoro3d.atualizar(sim, 0.016)
	if int(meteoro3d.contagem.get("impacto", 0)) != 1:
		falha.call("impacto não disparou ao cair")
	if slot["raiz"].visible:
		falha.call("meteoro continuou visível depois do impacto")
	meteoro3d.free()
	return problemas
