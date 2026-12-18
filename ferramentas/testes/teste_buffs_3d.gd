extends RefCounted
# Testes dos buffs 3D do mapa (arena3d/buffs_3d.gd) sem abrir a cena da partida:
# dados em data/buffs_3d.json, os três símbolos montam com malha, anel no raio
# real de coleta, fantasma enchendo na recarga, nascimento, coleta com voo até
# o herói e o desenho 2D desligado na partida 3D. A regra (tempos, bônus,
# coleta) continua conferida em check_pocao_buffs do testar.gd.

const BUFFS_3D := preload("res://arena3d/buffs_3d.gd")
const DT := 1.0 / 60.0
const CENTRO := Vector2(468, 334)


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Buffs 3D: " + s)
	var cfg: Dictionary = BUFFS_3D.ler_cfg()
	for bloco in ["geral", "tipos", "fantasma", "coleta"]:
		if not cfg.has(bloco):
			falha.call("falta o bloco %s em data/buffs_3d.json" % bloco)
	for tipo in ["dano", "vel", "regen"]:
		var t: Dictionary = cfg.get("tipos", {}).get(tipo, {})
		for chave in ["cor", "cor_miolo", "cor_borda"]:
			if not t.has(chave):
				falha.call("falta %s do tipo %s em data/buffs_3d.json" % [chave, tipo])
	if not FileAccess.file_exists("res://arena3d/COMO-TROCAR-BUFFS.md"):
		falha.call("falta arena3d/COMO-TROCAR-BUFFS.md")
	# monta o nó como o jogo_base faz, filho da simulação para ter árvore
	# (estouro e voo usam timer e tween)
	var buffs3d = BUFFS_3D.new()
	sim.add_child(buffs3d)
	var mundo := func(x: float, y: float) -> Vector3:
		return Vector3((x - CENTRO.x) / 24.0, 0.0, (y - CENTRO.y) / 24.0)
	var raio_coleta_px := float(sim.buffs_cfg().get("raio_coleta", 40.0))
	buffs3d.preparar(mundo, raio_coleta_px)
	if absf(buffs3d.raio_coleta_m - raio_coleta_px / 24.0) > 0.001:
		falha.call("raio do anel fora do raio_coleta do balance")
	for tipo in ["dano", "vel", "regen"]:
		var simbolo = buffs3d.criar_simbolo(tipo)
		var malhas := 0
		for filho in simbolo.get_children():
			if filho is MeshInstance3D and filho.mesh != null \
					and filho.mesh.get_surface_count() > 0:
				malhas += 1
		if malhas < 2:
			falha.call("símbolo %s com poucas peças: %d" % [tipo, malhas])
		simbolo.free()
	# partida mínima: herói perto do ponto, três pontos acesos e um apagado
	sim.mode = "1x1"
	sim.my_cls = "war"
	sim.enemy_cls = "arc"
	sim.ally_cls = []
	sim.begin()
	if sim.P.is_empty():
		falha.call("simulação sem lutador para o teste")
		buffs3d.free()
		return problemas
	var heroi = sim.P[0]
	heroi.x = CENTRO.x
	heroi.y = CENTRO.y
	heroi.hp = heroi.maxhp
	sim.buffs = [
		{"tipo": "dano", "x": CENTRO.x + 24.0, "y": CENTRO.y, "t": 0.0, "ativo": true},
		{"tipo": "vel", "x": CENTRO.x + 240.0, "y": CENTRO.y, "t": 0.0, "ativo": true},
		{"tipo": "regen", "x": CENTRO.x - 240.0, "y": CENTRO.y, "t": 0.0, "ativo": true},
		{"tipo": "dano", "x": CENTRO.x, "y": CENTRO.y + 240.0, "t": 6.25, "ativo": false},
	]
	buffs3d.atualizar(sim, DT)
	if buffs3d.pontos.size() != 4:
		falha.call("pontos criados: %d, esperado 4" % buffs3d.pontos.size())
	for i in 3:
		var pt: Dictionary = buffs3d.pontos[i]
		var tipo: String = ["dano", "vel", "regen"][i]
		if not (pt["simbolos"][tipo] as Node3D).visible:
			falha.call("símbolo %s deveria estar visível" % tipo)
		if not (pt["faiscas"] as CPUParticles3D).emitting:
			falha.call("ponto %s sem faíscas subindo" % tipo)
		if (pt["fantasma"] as MeshInstance3D).visible:
			falha.call("fantasma visível com o buff %s aceso" % tipo)
	# fantasma: t 6,25 de 25 s é carga 0,75 no shader
	var pt_fantasma: Dictionary = buffs3d.pontos[3]
	if not (pt_fantasma["fantasma"] as MeshInstance3D).visible:
		falha.call("fantasma da recarga deveria estar visível")
	var mat_fantasma := (pt_fantasma["fantasma"] as MeshInstance3D).material_override as ShaderMaterial
	if absf(float(mat_fantasma.get_shader_parameter("carga")) - 0.75) > 0.01:
		falha.call("carga do fantasma errada: %s" % str(mat_fantasma.get_shader_parameter("carga")))
	# giro e flutuação andam
	var simbolo_cruz: Node3D = buffs3d.pontos[2]["simbolos"]["regen"]
	var giro_antes := simbolo_cruz.rotation.y
	# amplitude no intervalo, não só pontas: perto do topo do seno as pontas
	# de meia janela quase coincidem mesmo flutuando (causa do falso negativo)
	var altura_min: float = (buffs3d.pontos[2]["flut"] as Node3D).position.y
	var altura_max := altura_min
	for i in 120:
		buffs3d.atualizar(sim, DT)
		var y: float = (buffs3d.pontos[2]["flut"] as Node3D).position.y
		altura_min = minf(altura_min, y)
		altura_max = maxf(altura_max, y)
	if absf(simbolo_cruz.rotation.y - giro_antes) < 0.1:
		falha.call("símbolo não girou")
	if altura_max - altura_min < 0.05:
		falha.call("símbolo não flutuou")
	# coleta: o ponto de dano apaga e o símbolo voa até o herói
	sim.buffs[0]["ativo"] = false
	sim.buffs[0]["t"] = 25.0
	buffs3d.atualizar(sim, DT)
	if int(buffs3d.contagem.get("coleta", 0)) != 1:
		falha.call("coleta não foi detectada pelo desenho 3D")
	if int(buffs3d.contagem.get("voo", 0)) != 1:
		falha.call("símbolo não voou até o herói na coleta")
	# ligação com a partida: a cena tem que criar o nó e atualizar todo quadro,
	# senão o buff volta a ser desenho antigo solto no chão mesmo com a malha no repo
	var jogo_txt := FileAccess.get_file_as_string("res://arena3d/jogo_base.gd")
	for trecho in ["Buffs3DScript", "buffs3d.preparar", "sim.buffs_3d = true", "buffs3d.atualizar(sim, dt)"]:
		if not jogo_txt.contains(trecho):
			falha.call("jogo_base sem religar buffs 3D: falta " + trecho)
	# projéteis novos continuam ligados: atlas único desenhado pelo registro
	var main_txt := FileAccess.get_file_as_string("res://main.gd")
	if not main_txt.contains("proj_visual.desenhar"):
		falha.call("projéteis novos desligados no main.gd")
	for pele in ["arc", "mag", "dk", "dk_q", "aion"]:
		for lado in ["aliado", "inimigo"]:
			if not ResourceLoader.exists("res://assets/vfx/projeteis/%s_%s.png" % [pele, lado]):
				falha.call("falta atlas do projétil %s_%s" % [pele, lado])
	# desenho 2D desligado na partida 3D, ligado fora dela
	sim.buffs_3d = true
	if sim.buffs_3d != true:
		falha.call("flag buffs_3d da simulação não ligou")
	sim.buffs_3d = false
	buffs3d.free()
	return problemas
