extends "res://arena3d/mapa_base.gd"

# MAPA DO DOJO: mapa único do treino, organizado em três faixas de cima para baixo:
#   1. altar do herói simulado, com o terminal ao lado
#   2. quadra de pedra com três raias de treino e o sol de pedra no meio
#   3. faixa dos buffs, todos na mesma linha, com a carga suprema no meio
# Em volta: mureta baixa com colisão, muro com estandartes ao fundo e a ilha de jardim no mar de nuvens.
# Sem pilar, baú, meteoro, zona, carta ou evento de partida.
#
# Aqui ficam a colisão, o terminal, o altar e os círculos (data/dojo.json). O cenário é desenhado por
# arena3d/cenario_dojo.gd, com as peças e tintas dos outros mapas.

const BUFFS := preload("res://arena3d/buffs_3d.gd")   # usa só o extrudar(), para o raio da carga suprema

const CENARIO := preload("res://arena3d/cenario_dojo.gd")
const OURO := Color(0.66, 0.50, 0.27)
const AZUL := Color(0.30, 0.29, 0.33)   # ardósia do sol de pedra: aro dos círculos, altar e terminal

var cfg: Dictionary = {}
var _mats_dojo := {}
var _dojo: Dictionary = {}          # data/dojo.json inteiro (simulador e carga_suprema ficam fora do bloco mapa)
var _circulos: Array = []            # círculos de buff: {no, disco, luz, forca, fonte, total}
var _sim_holo: Node3D                # losango girando em cima do terminal
var _tempo_pecas := 0.0


func _init() -> void:
	cfg = _ler_mapa_dojo()
	larg = float(cfg.get("largura_m", 40.0))
	prof = float(cfg.get("profundidade_m", 28.0))
	# só as bordas baixas colidem, e a colisão é exatamente o retângulo desenhado
	solidos = _bordas_solidos()
	solidos.append_array(_terminal_solido())
	props = []
	pontos_loot = []
	pontos_spawn = [[0.0, 5.96]]
	moitas = []
	altos = []   # nada aqui bloqueia visão: borda e biombo ficam abaixo de ALTURA_VISAO


static func _ler_mapa_dojo() -> Dictionary:
	if not FileAccess.file_exists("res://data/dojo.json"):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
	if d is Dictionary:
		var m = d.get("mapa", {})
		return m if m is Dictionary else {}
	return {}


# bordas baixas nos quatro lados do tatame: [x, z, largura, profundidade, altura, tipo]
func _bordas_solidos() -> Array:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	var tp := float(cfg.get("tatame_profundidade_m", 20.0))
	var alt := float(cfg.get("borda_altura_m", 0.55))
	var esp := float(cfg.get("borda_espessura_m", 0.45))
	var x := tl * 0.5 + esp * 0.5
	var z := tp * 0.5 + esp * 0.5
	return [
		[0.0, -z, tl + esp * 2.0, esp, alt, "borda_dojo"],
		[0.0, z, tl + esp * 2.0, esp, alt, "borda_dojo"],
		[-x, 0.0, esp, tp, alt, "borda_dojo"],
		[x, 0.0, esp, tp, alt, "borda_dojo"],
	]


# base do terminal: única peça do meio do Dojo com colisão (a mesma conta de main.gd, _dojo_bordas)
func _terminal_solido() -> Array:
	var b := _bloco_dojo("simulador")
	if b.is_empty():
		return []
	var lado := float(b.get("terminal_lado_px", 26.0)) / 24.0
	var pos := _pos_dojo(b)
	return [[pos.x, pos.z, lado, lado, 1.3, "terminal_dojo"]]


func construir_async() -> void:
	construir()
	await get_tree().process_frame


# O Dojo não herda o cone gigante de rocha nem o mar de nuvens do mapa
# principal: era esse cone, com textura de pedra, que lia como chão de
# tijolo em volta da plataforma e tampava as ilhas. Céu e sol continuam
# os da casa, o fundo do Dojo é o _fundo_epico daqui.
# céu do Dojo mais claro que o fim de tarde do mapa principal, cores em
# data/dojo.json, mapa.fundo_ceu, para as ilhas lerem em volta da plataforma
func construir() -> void:
	_cenario()
	_terminal_simulador()
	_plataforma_simulador()
	_faixa_de_buffs()
	_petalas()


# ilha, muros, árvores, luz e mar de nuvens. A luz e o ambiente passam para cá: arena3d/ambiente_arena.gd
# procura os dois entre os filhos diretos do mapa.
func _cenario() -> void:
	var c := CENARIO.new()
	c.name = "Cenario"
	add_child(c)
	c.construir()
	for filho in c.get_children():
		if filho is WorldEnvironment or filho is DirectionalLight3D:
			c.remove_child(filho)
			add_child(filho)


# ------------------------------------------------------------------ peças
# plataforma de madeira escura com saia de rocha por baixo: o Dojo flutua igual a arena
# chão pintado numa imagem só: pátio, altar, raias dos dummies e faixa dos buffs
# parede do fundo: painéis azuis com a estrela da casa, colunas claras e cumeeira dourada
# dois estandartes marcando o altar
# vasos com cipreste fora da borda, em pares iguais dos dois lados: cenário, sem colisão
func _petalas() -> void:
	var poeira := GPUParticles3D.new()
	poeira.amount = 70
	poeira.lifetime = 8.0
	poeira.preprocess = 8.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(larg * 0.45, 0.4, prof * 0.45)
	pm.direction = Vector3(0.25, -1, 0.1)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.color = Color(1.0, 0.78, 0.84, 0.8)
	poeira.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.09)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(1.0, 0.8, 0.86, 0.85)
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = qm
	poeira.draw_pass_1 = quad
	poeira.position = Vector3(0, 5.5, 0)
	poeira.visibility_aabb = AABB(Vector3(-larg * 0.6, -6, -prof * 0.6),
		Vector3(larg * 1.2, 14, prof * 1.2))
	add_child(poeira)


# ------------------------------------------------------------------ simulador e buffs
# Posições em data/dojo.json (pixels da simulação, 24 = 1 m). A regra mora em nucleo/dojo.gd.
func _bloco_dojo(nome: String) -> Dictionary:
	if _dojo.is_empty() and FileAccess.file_exists("res://data/dojo.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
		_dojo = d if d is Dictionary else {}
	var b = _dojo.get(nome, {})
	return b if b is Dictionary else {}


func _pos_dojo(b: Dictionary, cx := "x", cy := "y") -> Vector3:
	return Vector3(float(b.get(cx, 0.0)) / 24.0, 0.0, float(b.get(cy, 0.0)) / 24.0)


# terminal ao lado do altar; a colisão é a de _terminal_solido
func _terminal_simulador() -> void:
	var b := _bloco_dojo("simulador")
	if b.is_empty():
		return
	var no := Node3D.new()
	no.name = "TerminalSimulador"
	no.position = _pos_dojo(b)
	add_child(no)
	var azul := AZUL
	var ouro := OURO
	_cilindro_dojo(no, 0.62, 0.72, 0.22, Vector3(0, 0.11, 0), _mat_cor(ouro, 0.5, 0.38), 6)
	_cilindro_dojo(no, 0.34, 0.46, 1.05, Vector3(0, 0.74, 0), _mat_cor(azul, 0.2, 0.6), 6)
	_cilindro_dojo(no, 0.48, 0.36, 0.14, Vector3(0, 1.32, 0), _mat_cor(ouro, 0.5, 0.38), 6)
	# tela inclinada para a câmera
	var moldura := _cilindro_dojo(no, 0.66, 0.66, 0.10, Vector3(0, 1.72, 0.05), _mat_cor(ouro, 0.5, 0.38), 6)
	moldura.rotation_degrees = Vector3(55, 0, 0)
	var tela := _cilindro_dojo(no, 0.54, 0.54, 0.12, Vector3(0, 1.725, 0.06), _mat_luz(Color(0.10, 0.55, 0.95), 0.6), 6)
	tela.rotation_degrees = Vector3(55, 0, 0)
	_sim_holo = Node3D.new()
	_sim_holo.position = Vector3(0, 2.4, 0)
	no.add_child(_sim_holo)
	_cilindro_dojo(_sim_holo, 0.0, 0.17, 0.24, Vector3(0, 0.12, 0), _mat_luz(Color(1.0, 0.68, 0.12), 0.7), 4)
	_cilindro_dojo(_sim_holo, 0.17, 0.0, 0.24, Vector3(0, -0.12, 0), _mat_luz(Color(1.0, 0.68, 0.12), 0.7), 4)


# altar onde o herói escolhido aparece: dois degraus baixos, sem colisão
func _plataforma_simulador() -> void:
	var b := _bloco_dojo("simulador")
	if b.is_empty():
		return
	var no := Node3D.new()
	no.name = "PlataformaSimulador"
	no.position = _pos_dojo(b, "plataforma_x", "plataforma_y")
	add_child(no)
	var r := float(b.get("plataforma_raio_m", 1.6))
	_cilindro_dojo(no, r + 0.10, r + 0.20, 0.06, Vector3(0, 0.05, 0), _mat_cor(OURO, 0.5, 0.38), 6)
	_cilindro_dojo(no, r - 0.06, r - 0.02, 0.06, Vector3(0, 0.07, 0), _mat_cor(AZUL, 0.2, 0.6), 6)
	_cilindro_dojo(no, r - 0.36, r - 0.36, 0.06, Vector3(0, 0.08, 0), _mat_luz(Color(0.10, 0.55, 0.95), 0.4), 6)
	_cilindro_dojo(no, r - 0.46, r - 0.46, 0.06, Vector3(0, 0.085, 0), _mat_cor(Color(0.20, 0.27, 0.50), 0.0, 0.9), 6)
	for i in range(6):   # pedras acesas nas pontas do altar
		var a := TAU * float(i) / 6.0
		_cilindro_dojo(no, 0.0, 0.13, 0.34, Vector3(sin(a) * (r + 0.02), 0.26, cos(a) * (r + 0.02)), _mat_luz(Color(0.10, 0.55, 0.95), 0.6), 4)


# faixa dos buffs: todos na mesma linha e com a mesma base; muda a cor e o símbolo.
# Os três buffs de partida (dano, vel, regen) têm o símbolo desenhado por arena3d/buffs_3d.gd.
func _faixa_de_buffs() -> void:
	var CORES := {"dano": Color(0.90, 0.30, 0.10), "vel": Color(0.10, 0.62, 0.85), "regen": Color(0.16, 0.66, 0.30)}
	var B := _bloco_dojo("buffs")
	var pontos: Array = B.get("pontos", [])
	for i in range(pontos.size()):
		_circulo(pontos[i], float(B.get("raio_px", 28.0)), CORES.get(str(pontos[i].get("tipo", "")), OURO), i, float(B.get("volta_s", 3.0)), null)
	var C := _bloco_dojo("carga_suprema")
	if not C.is_empty():
		_circulo(C, float(C.get("raio_px", 34.0)), Color(0.42, 0.20, 0.80), "carga", float(C.get("recarga_s", 1.5)), _simbolo_carga())
	var R := _bloco_dojo("recarga")
	if not R.is_empty():
		_circulo(R, float(R.get("raio_px", 28.0)), Color(0.20, 0.34, 0.90), "recarga", float(R.get("recarga_s", 1.5)), _simbolo_recarga())


# um círculo de buff. fonte = de onde vem o tempo até voltar: número do buff em sim.buffs, "carga" ou "recarga"
func _circulo(b: Dictionary, raio_px: float, cor: Color, fonte, total: float, simbolo: Node3D) -> void:
	var no := Node3D.new()
	no.name = "Circulo_" + str(fonte)
	no.position = _pos_dojo(b)
	add_child(no)
	var r := raio_px / 24.0
	_cilindro_dojo(no, r, r + 0.10, 0.08, Vector3(0, 0.06, 0), _mat_cor(AZUL, 0.2, 0.6), 40)
	_cilindro_dojo(no, r - 0.10, r - 0.10, 0.08, Vector3(0, 0.07, 0), _mat_cor(OURO, 0.5, 0.38), 40)
	var disco := _mat_luz(cor.darkened(0.25), 0.45)
	_cilindro_dojo(no, r - 0.24, r - 0.24, 0.08, Vector3(0, 0.08, 0), disco, 40)
	_cilindro_dojo(no, r - 0.44, r - 0.44, 0.08, Vector3(0, 0.085, 0), _mat_cor(cor.darkened(0.62), 0.0, 0.9), 40)
	var luz: OmniLight3D = null
	if simbolo != null:
		simbolo.position.z = 0.42   # compensa a altura: parece no meio do círculo
		no.add_child(simbolo)
		luz = OmniLight3D.new()
		luz.light_color = cor.lightened(0.3)
		luz.omni_range = 3.5
		luz.position.y = 1.3
		no.add_child(luz)
	_circulos.append({"no": simbolo, "disco": disco, "luz": luz, "fonte": fonte, "total": maxf(0.05, total)})


# raio dourado com dois anéis roxos: enche a ult
func _simbolo_carga() -> Node3D:
	var no := _simbolo_plano([[0.10, 0.62], [-0.30, -0.06], [-0.04, -0.06], [-0.14, -0.62], [0.30, 0.12], [0.04, 0.12], [0.24, 0.62]],
		Color(1.0, 0.68, 0.12))
	for i in range(2):
		var anel := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.62 + i * 0.10
		tor.outer_radius = 0.66 + i * 0.10
		tor.rings = 36
		tor.ring_segments = 6
		anel.mesh = tor
		anel.material_override = _mat_luz(Color(0.62, 0.36, 1.0), 0.7)
		anel.rotation_degrees = Vector3(24.0 - i * 52.0, 0, 18.0)
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(anel)
	return no


# ampulheta: zera a recarga das habilidades
func _simbolo_recarga() -> Node3D:
	var no := Node3D.new()
	var azul := _mat_luz(Color(0.25, 0.60, 1.0), 0.8)
	_cilindro_dojo(no, 0.27, 0.04, 0.36, Vector3(0, 0.19, 0), azul, 12)
	_cilindro_dojo(no, 0.04, 0.27, 0.36, Vector3(0, -0.19, 0), azul, 12)
	for y in [-0.41, 0.41]:
		_cilindro_dojo(no, 0.33, 0.33, 0.09, Vector3(0, y, 0), _mat_luz(Color(1.0, 0.68, 0.12), 0.6), 12)
	for i in range(3):
		var a := TAU * float(i) / 3.0
		_cilindro_dojo(no, 0.03, 0.03, 0.80, Vector3(cos(a) * 0.29, 0, sin(a) * 0.29), _mat_luz(Color(1.0, 0.68, 0.12), 0.6), 6)
	return no


# contorno extrudado numa placa só, que fica virada para a câmera
func _simbolo_plano(pontos: Array, cor: Color) -> Node3D:
	var no := Node3D.new()
	var contorno := PackedVector2Array()
	for p in pontos:
		contorno.append(Vector2(p[0], p[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = BUFFS.extrudar(contorno, 0.16, 0.03)
	mi.material_override = _mat_luz(cor, 0.75)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)
	return no


## Chamado a cada quadro por arena3d/jogo_base.gd: gira as peças e apaga o círculo que está voltando.
func atualizar_dojo(sim, dt: float) -> void:
	_tempo_pecas += dt
	if _sim_holo != null:
		_sim_holo.rotation.y = _tempo_pecas * 1.4
		_sim_holo.position.y = 2.4 + sin(_tempo_pecas * 2.0) * 0.08
	for c in _circulos:
		var falta := 0.0
		if c["fonte"] is int:
			if c["fonte"] < sim.buffs.size() and not sim.buffs[c["fonte"]]["ativo"]:
				falta = float(sim.buffs[c["fonte"]]["t"])
		else:
			falta = float(sim.dojo_carga_t if c["fonte"] == "carga" else sim.dojo_recarga_t)
		var pronta: float = 1.0 - clampf(falta / float(c["total"]), 0.0, 1.0)
		(c["disco"] as StandardMaterial3D).emission_energy_multiplier = 0.05 + 0.45 * pronta
		if c["no"] != null:
			# virado para a câmera, balançando de leve; cresce enquanto recarrega
			c["no"].rotation = Vector3(deg_to_rad(-48.0), sin(_tempo_pecas * 1.3) * deg_to_rad(14.0), 0.0)
			c["no"].position.y = 0.75 + sin(_tempo_pecas * 1.7) * 0.05
			c["no"].scale = Vector3.ONE * (0.15 + 0.45 * pronta if pronta < 1.0 else 1.0)
			c["luz"].light_energy = 0.5 * pronta


func _mat_luz(cor: Color, forca: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor.darkened(0.25)
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = forca
	m.roughness = 0.5
	return m


func _cilindro_dojo(pai: Node3D, topo: float, base: float, alt: float, pos: Vector3, mat: Material, lados: int) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = topo
	c.bottom_radius = base
	c.height = alt
	c.radial_segments = lados
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


# ------------------------------------------------------------------ materiais próprios
func _mat_cor(cor: Color, metalico: float, rugosidade: float) -> StandardMaterial3D:
	var chave := "cor|" + str(cor)
	if _mats_dojo.has(chave):
		return _mats_dojo[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metalico
	m.roughness = rugosidade
	m.next_pass = _zona_superficie()
	_mats_dojo[chave] = m
	return m


# Céu e ilhas flutuantes em volta da plataforma, no lugar do chão em volta.
# A linguagem é a do fundo épico que já existia, rocha violeta e névoa
# violeta, mas as ilhas descem para camadas visíveis na câmera de 60 graus:
# ilha acima do nível da plataforma sai do quadro, um pouco abaixo aparece
# em volta sem competir com o treino. Só cenário, sem colisão, sem sombra
# pesada e sem fog de gameplay. Números em data/dojo.json, mapa.fundo_ceu.
# uma ilha flutuante: cone de rocha violeta, topo de grama, borda de terra,
# árvores simples bem feitas, templo em algumas e cachoeira fina na borda
# peça do fundo com malha simples e material por cor, sem sombra e sem colisão
# ilhas balançando leve e nuvens passando, só o fundo se mexe
