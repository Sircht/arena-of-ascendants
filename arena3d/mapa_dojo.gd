extends "res://arena3d/mapa_base.gd"

# MAPA DO DOJO — mapa único e novo do treino (decisão de Christopher em 16/12/2026),
# no lugar da base limpa da Arena dos Anéis. Plataforma de madeira clara flutuando,
# tatame no meio, centro marcado, bordas baixas legíveis com colisão, biombo e
# estandartes ao fundo (norte), postes de canto com lanterna e postes de treino.
# Sem parede de mapa de partida, sem pilar, baú, meteoro, zona, carta ou evento.
#
# Números em data/dojo.json, bloco mapa. Texturas pintadas em arquivo, editáveis
# trocando o PNG: assets/arena3d/dojo_tatame.png, dojo_madeira.png, dojo_centro.png,
# dojo_biombo.png e dojo_estandarte.png. Sem o arquivo, a peça fica na cor de reserva.
# Cada peça é uma função separada: para mudar uma, mexa só nela.

const BUFFS := preload("res://arena3d/buffs_3d.gd")   # usa só o extrudar(), para o raio da carga suprema

var cfg: Dictionary = {}
var _mats_dojo := {}
var _ilhas_fundo: Array = []
var _nuvens_fundo: Array = []
var _tempo_fundo := 0.0
var _dojo: Dictionary = {}          # data/dojo.json inteiro (simulador e carga_suprema ficam fora do bloco mapa)
var _carga_nucleo: Node3D            # gema e anéis da carga suprema: somem durante a recarga
var _carga_disco: StandardMaterial3D
var _carga_luz: OmniLight3D
var _sim_holo: Node3D                # losango girando em cima do terminal
var _tempo_pecas := 0.0


func _init() -> void:
	cfg = _ler_mapa_dojo()
	larg = float(cfg.get("largura_m", 40.0))
	prof = float(cfg.get("profundidade_m", 28.0))
	# só as bordas baixas colidem, e a colisão é exatamente o retângulo desenhado
	solidos = _bordas_solidos()
	props = []
	pontos_loot = []
	pontos_spawn = [[-6.7, 0.0]]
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


func construir_async() -> void:
	construir()
	await get_tree().process_frame


# O Dojo não herda o cone gigante de rocha nem o mar de nuvens do mapa
# principal: era esse cone, com textura de pedra, que lia como chão de
# tijolo em volta da plataforma e tampava as ilhas. Céu e sol continuam
# os da casa, o fundo do Dojo é o _fundo_epico daqui.
func _nuvens_e_poeira() -> void:
	pass


# céu do Dojo mais claro que o fim de tarde do mapa principal, cores em
# data/dojo.json, mapa.fundo_ceu, para as ilhas lerem em volta da plataforma
func _ambiente() -> void:
	super._ambiente()
	var fundo: Dictionary = cfg.get("fundo_ceu", {})
	for filho in get_children():
		if filho is WorldEnvironment and filho.environment != null \
				and filho.environment.sky != null:
			var mat = filho.environment.sky.sky_material
			if mat is ProceduralSkyMaterial:
				mat.sky_top_color = _cor_fundo(fundo.get("ceu_topo", []), mat.sky_top_color)
				mat.sky_horizon_color = _cor_fundo(fundo.get("ceu_horizonte", []), mat.sky_horizon_color)
				mat.ground_bottom_color = _cor_fundo(fundo.get("ceu_chao", []), mat.ground_bottom_color)
				mat.ground_horizon_color = _cor_fundo(fundo.get("ceu_chao_horizonte", []), mat.ground_horizon_color)


func _cor_fundo(valor: Variant, reserva: Color) -> Color:
	if valor is Array and valor.size() >= 3:
		return Color(float(valor[0]), float(valor[1]), float(valor[2]))
	return reserva


func construir() -> void:
	_ambiente()   # céu e sol da casa, herdados de mapa_base.gd
	_plataforma()
	_tatame()
	_centro()
	_bordas()
	_postes_canto()
	_biombo_norte()
	_estandartes()
	_postes_treino()
	_terminal_simulador()
	_plataforma_simulador()
	_carga_suprema()
	_petalas()
	_fundo_epico()


# ------------------------------------------------------------------ peças
# plataforma de madeira clara com saia de rocha por baixo: o Dojo flutua igual a arena
func _plataforma() -> void:
	var alt := float(cfg.get("plataforma_altura_m", 1.0))
	_caixa_dojo(Vector3(larg, alt, prof), Vector3(0, -alt * 0.5, 0), "madeira", Vector2(6, 4))
	# friso dourado fino na quina da plataforma, leitura de borda a 60 graus
	_caixa_cor(Vector3(larg + 0.24, 0.14, prof + 0.24), Vector3(0, -0.1, 0),
		Color(0.72, 0.52, 0.22), 0.45, 0.4)
	var rocha := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = larg * 0.42
	cone.bottom_radius = 4.0
	cone.height = 13.0
	cone.radial_segments = 20
	rocha.mesh = cone
	rocha.material_override = _mat("rocha")
	rocha.position = Vector3(0, -alt - 6.2, 0)
	rocha.scale = Vector3(1.0, 1.0, prof / larg)
	rocha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rocha)


func _tatame() -> void:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	var tp := float(cfg.get("tatame_profundidade_m", 20.0))
	_plano_dojo(Vector2(tl, tp), Vector3(0, 0.03, 0), "tatame", false)


# centro marcado: anel dourado e estrela de quatro pontas pintados em PNG transparente
func _centro() -> void:
	var r := float(cfg.get("centro_raio_m", 3.5))
	_plano_dojo(Vector2(r * 2.0, r * 2.0), Vector3(0, 0.06, 0), "centro", true)


func _bordas() -> void:
	for s in solidos:
		var x := float(s[0])
		var z := float(s[1])
		var l := float(s[2])
		var p := float(s[3])
		var alt := float(s[4])
		_caixa_dojo(Vector3(l, alt, p), Vector3(x, alt * 0.5, z), "madeira", Vector2(4, 1))
		# tampo dourado: a borda lê de longe sem virar parede
		_caixa_cor(Vector3(l + 0.08, 0.09, p + 0.08), Vector3(x, alt + 0.045, z),
			Color(0.78, 0.56, 0.24), 0.5, 0.38)


func _postes_canto() -> void:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	var tp := float(cfg.get("tatame_profundidade_m", 20.0))
	var alt := float(cfg.get("poste_canto_altura_m", 1.15))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pos := Vector3(sx * (tl * 0.5 + 0.7), 0, sz * (tp * 0.5 + 0.7))
			_caixa_dojo(Vector3(0.34, alt, 0.34), pos + Vector3(0, alt * 0.5, 0),
				"madeira", Vector2(1, 1))
			_esfera(0.24, pos + Vector3(0, alt + 0.26, 0), "lampada")


# biombo de papel ao fundo (norte): identidade do Dojo sem esconder o treino
func _biombo_norte() -> void:
	var alt := float(cfg.get("biombo_altura_m", 2.0))
	var z := -prof * 0.5 + 1.1
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(larg * 0.72, alt)
	mi.mesh = quad
	mi.material_override = _mat_dojo("biombo", Vector2(3, 1), false)
	mi.position = Vector3(0, alt * 0.5, z)
	add_child(mi)
	# travessa de madeira em cima e embaixo do biombo
	_caixa_dojo(Vector3(larg * 0.74, 0.16, 0.18), Vector3(0, alt + 0.08, z), "madeira", Vector2(6, 1))
	_caixa_dojo(Vector3(larg * 0.74, 0.16, 0.18), Vector3(0, 0.08, z), "madeira", Vector2(6, 1))


func _estandartes() -> void:
	var z := -prof * 0.5 + 1.35
	for sx in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.7, 3.1)
		mi.mesh = quad
		mi.material_override = _mat_dojo("estandarte", Vector2.ONE, true)
		mi.position = Vector3(sx * larg * 0.3, 1.95, z)
		add_child(mi)
		_caixa_dojo(Vector3(2.0, 0.12, 0.12), Vector3(sx * larg * 0.3, 3.56, z),
			"madeira", Vector2(2, 1))


# postes de treino de palha no lado leste, fora do tatame: cenário, sem colisão
func _postes_treino() -> void:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	for i in range(3):
		var pos := Vector3(tl * 0.5 + 2.2, 0, -5.0 + i * 5.0)
		_caixa_dojo(Vector3(0.3, 1.5, 0.3), pos + Vector3(0, 0.75, 0), "madeira", Vector2(1, 1))
		var alvo := MeshInstance3D.new()
		var anel := TorusMesh.new()
		anel.inner_radius = 0.34
		anel.outer_radius = 0.52
		anel.rings = 20
		anel.ring_segments = 10
		alvo.mesh = anel
		alvo.material_override = _mat_cor(Color(0.82, 0.68, 0.4), 0.0, 0.95)
		alvo.position = pos + Vector3(0, 1.35, 0)
		alvo.rotation_degrees = Vector3(0, 90, 0)
		add_child(alvo)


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


# ------------------------------------------------------------------ simulador e carga suprema
# Posições em data/dojo.json (pixels da simulação, 24 = 1 m). A regra mora em nucleo/dojo.gd.
func _bloco_dojo(nome: String) -> Dictionary:
	if _dojo.is_empty() and FileAccess.file_exists("res://data/dojo.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
		_dojo = d if d is Dictionary else {}
	var b = _dojo.get(nome, {})
	return b if b is Dictionary else {}


func _pos_dojo(b: Dictionary, cx := "x", cy := "y") -> Vector3:
	return Vector3(float(b.get(cx, 0.0)) / 24.0, 0.0, float(b.get(cy, 0.0)) / 24.0)


# terminal atrás da borda norte: não precisa de colisão e não atrapalha tiro
func _terminal_simulador() -> void:
	var b := _bloco_dojo("simulador")
	if b.is_empty():
		return
	var no := Node3D.new()
	no.name = "TerminalSimulador"
	no.position = _pos_dojo(b)
	add_child(no)
	var azul := Color(0.16, 0.26, 0.58)
	var ouro := Color(0.82, 0.60, 0.26)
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


# plataforma onde o herói escolhido aparece: baixa, dá para andar por cima
func _plataforma_simulador() -> void:
	var b := _bloco_dojo("simulador")
	if b.is_empty():
		return
	var no := Node3D.new()
	no.name = "PlataformaSimulador"
	no.position = _pos_dojo(b, "plataforma_x", "plataforma_y")
	add_child(no)
	var r := float(b.get("plataforma_raio_m", 1.6))
	_cilindro_dojo(no, r, r + 0.08, 0.05, Vector3(0, 0.055, 0), _mat_cor(Color(0.82, 0.60, 0.26), 0.5, 0.38), 6)
	_cilindro_dojo(no, r - 0.14, r - 0.14, 0.05, Vector3(0, 0.065, 0), _mat_cor(Color(0.16, 0.26, 0.58), 0.2, 0.6), 6)
	_cilindro_dojo(no, r - 0.42, r - 0.42, 0.05, Vector3(0, 0.07, 0), _mat_luz(Color(0.10, 0.55, 0.95), 0.4), 6)
	_cilindro_dojo(no, r - 0.50, r - 0.50, 0.05, Vector3(0, 0.075, 0), _mat_cor(Color(0.30, 0.36, 0.58), 0.0, 0.9), 6)


# círculo que enche a ult: disco no chão com o raio real de coleta e raio dourado flutuando
func _carga_suprema() -> void:
	var b := _bloco_dojo("carga_suprema")
	if b.is_empty():
		return
	var no := Node3D.new()
	no.name = "CargaSuprema"
	no.position = _pos_dojo(b)
	add_child(no)
	var r := float(b.get("raio_px", 40.0)) / 24.0
	_cilindro_dojo(no, r, r + 0.08, 0.06, Vector3(0, 0.06, 0), _mat_cor(Color(0.30, 0.20, 0.52), 0.2, 0.55), 40)
	_cilindro_dojo(no, r - 0.18, r - 0.18, 0.06, Vector3(0, 0.07, 0), _mat_cor(Color(0.82, 0.60, 0.26), 0.5, 0.38), 40)
	_carga_disco = _mat_luz(Color(0.36, 0.20, 0.66), 0.5)   # fundo escuro: o raio dourado lê por cima
	_cilindro_dojo(no, r - 0.38, r - 0.38, 0.06, Vector3(0, 0.08, 0), _carga_disco, 40)
	_carga_nucleo = Node3D.new()
	_carga_nucleo.position = Vector3(0, 1.25, 0)
	no.add_child(_carga_nucleo)
	# raio extrudado, em cruz, para ler como raio de qualquer lado enquanto gira
	var contorno := PackedVector2Array()
	for p in [[0.10, 0.62], [-0.30, -0.06], [-0.04, -0.06], [-0.14, -0.62], [0.30, 0.12], [0.04, 0.12], [0.24, 0.62]]:
		contorno.append(Vector2(p[0], p[1]))
	var raio: ArrayMesh = BUFFS.extrudar(contorno, 0.16, 0.03)
	for giro in [0.0, 90.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = raio
		mi.material_override = _mat_luz(Color(1.0, 0.68, 0.12), 0.75)
		mi.rotation_degrees.y = giro
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_carga_nucleo.add_child(mi)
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
		_carga_nucleo.add_child(anel)
	_carga_luz = OmniLight3D.new()
	_carga_luz.light_color = Color(1.0, 0.82, 0.45)
	_carga_luz.light_energy = 0.5
	_carga_luz.omni_range = 4.0
	_carga_luz.position = Vector3(0, 1.3, 0)
	no.add_child(_carga_luz)


## Chamado a cada quadro por arena3d/jogo_base.gd: gira as peças e mostra se a carga está pronta.
func atualizar_dojo(sim, dt: float) -> void:
	_tempo_pecas += dt
	if _sim_holo != null:
		_sim_holo.rotation.y = _tempo_pecas * 1.4
		_sim_holo.position.y = 2.4 + sin(_tempo_pecas * 2.0) * 0.08
	if _carga_nucleo == null:
		return
	var total := maxf(0.05, float(_bloco_dojo("carga_suprema").get("recarga_s", 1.5)))
	var pronta: float = 1.0 - clampf(float(sim.dojo_carga_t) / total, 0.0, 1.0)
	_carga_nucleo.rotation.y = _tempo_pecas * 1.8
	_carga_nucleo.position.y = 1.25 + sin(_tempo_pecas * 2.4) * 0.10
	_carga_nucleo.scale = Vector3.ONE * maxf(0.01, pronta * pronta)
	_carga_disco.emission_energy_multiplier = 0.05 + 0.45 * pronta
	_carga_luz.light_energy = 0.5 * pronta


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
func _mat_dojo(nome: String, repete: Vector2, transparente: bool) -> StandardMaterial3D:
	var chave := nome + "|" + str(repete) + "|" + str(transparente)
	if _mats_dojo.has(chave):
		return _mats_dojo[chave]
	var m := StandardMaterial3D.new()
	var caminho := str(cfg.get("texturas", {}).get(nome, ""))
	if caminho != "" and ResourceLoader.exists(caminho):
		m.albedo_texture = load(caminho)
	else:
		m.albedo_color = _cor_reserva(nome)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_scale = Vector3(repete.x, repete.y, 1)
	m.roughness = 0.92
	if transparente:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.next_pass = _zona_superficie()
	_mats_dojo[chave] = m
	return m


func _cor_reserva(nome: String) -> Color:
	match nome:
		"tatame":
			return Color(0.72, 0.68, 0.45)
		"madeira":
			return Color(0.76, 0.58, 0.36)
		"centro":
			return Color(0.85, 0.64, 0.28)
		"biombo":
			return Color(0.93, 0.88, 0.76)
		"estandarte":
			return Color(0.12, 0.24, 0.62)
	return Color(1, 1, 1)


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


func _caixa_dojo(tam: Vector3, pos: Vector3, nome: String, repete: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat_dojo(nome, repete, false)
	mi.position = pos
	add_child(mi)


func _caixa_cor(tam: Vector3, pos: Vector3, cor: Color, metalico: float, rugosidade: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat_cor(cor, metalico, rugosidade)
	mi.position = pos
	add_child(mi)


func _plano_dojo(tam: Vector2, pos: Vector3, nome: String, transparente: bool) -> void:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = tam
	mi.mesh = plano
	mi.material_override = _mat_dojo(nome, Vector2.ONE, transparente)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# Céu e ilhas flutuantes em volta da plataforma, no lugar do chão em volta.
# A linguagem é a do fundo épico que já existia, rocha violeta e névoa
# violeta, mas as ilhas descem para camadas visíveis na câmera de 60 graus:
# ilha acima do nível da plataforma sai do quadro, um pouco abaixo aparece
# em volta sem competir com o treino. Só cenário, sem colisão, sem sombra
# pesada e sem fog de gameplay. Números em data/dojo.json, mapa.fundo_ceu.
func _fundo_epico() -> void:
	var fundo: Dictionary = cfg.get("fundo_ceu", {})
	var ilhas: Array = fundo.get("ilhas", [])
	var fase := 0.4
	for item in ilhas:
		if item is Array and item.size() >= 5:
			_ilha_fundo(Vector3(float(item[0]), float(item[1]), float(item[2])),
				float(item[3]), int(item[4]) == 1, fase)
			fase += 1.7
	# névoa violeta baixa, só cenário, sem esconder inimigo nem alvo
	var raio_nevoa := float(fundo.get("nevoa_raio_m", 48.0))
	for i in range(9):
		var ang := TAU * float(i) / 9.0
		_peca_fundo("esfera", Color(0.62, 0.45, 0.92, float(fundo.get("nevoa_opacidade", 0.13))),
			Vector3(cos(ang) * raio_nevoa, float(fundo.get("nevoa_altura_m", -9.0)), sin(ang) * raio_nevoa),
			Vector3(15.4, 3.5, 11.0), "nevoa_violeta")
	# nuvens baixas passando devagar por baixo das ilhas
	for i in range(10):
		var nuvem := Node3D.new()
		nuvem.name = "nuvem_baixa"
		nuvem.position = Vector3(-70.0 + float(i) * 15.0, -11.0 + float(i % 4) * 2.0,
			-20.0 - float(i % 3) * 10.0)
		add_child(nuvem)
		for j in range(3):
			var parte := _peca_fundo("esfera", Color(1, 1, 1, 0.82),
				Vector3(float(j - 1) * 2.6, 0, 0),
				Vector3(2.4 - float(abs(j - 1)) * 0.5, 1.0, 2.4 - float(abs(j - 1)) * 0.5) * 2.0,
				"nuvem", nuvem)
			parte.scale.y *= 0.42
		_nuvens_fundo.append(nuvem)


# uma ilha flutuante: cone de rocha violeta, topo de grama, borda de terra,
# árvores simples bem feitas, templo em algumas e cachoeira fina na borda
func _ilha_fundo(pos: Vector3, escala: float, com_templo: bool, fase: float) -> void:
	var raiz := Node3D.new()
	raiz.name = "ilha_flutuante"
	raiz.position = pos
	add_child(raiz)
	_peca_fundo("cone", Color(0.36, 0.27, 0.48), Vector3.ZERO,
		Vector3(8.4, 6.5, 8.4) * escala, "rocha", raiz)
	_peca_fundo("cilindro", Color(0.30, 0.62, 0.34), Vector3(0, 3.1 * escala, 0),
		Vector3(8.4, 0.7, 8.4) * escala, "topo_grama", raiz)
	_peca_fundo("cilindro", Color(0.55, 0.40, 0.30), Vector3(0, 2.65 * escala, 0),
		Vector3(9.0, 0.35, 9.0) * escala, "borda_terra", raiz)
	for i in range(3):
		var a := fase + float(i) * 2.1
		var pe := Vector3(cos(a) * 2.4 * escala, 3.45 * escala, sin(a) * 2.4 * escala)
		_peca_fundo("cilindro", Color(0.40, 0.27, 0.18), pe + Vector3(0, 0.5 * escala, 0),
			Vector3(0.34, 1.0, 0.34) * escala, "tronco", raiz)
		_peca_fundo("esfera", Color(0.22, 0.55, 0.30), pe + Vector3(0, 1.5 * escala, 0),
			Vector3(1.9, 1.7, 1.9) * escala, "copa", raiz)
	if com_templo:
		for sx in [-1.0, 1.0]:
			_peca_fundo("cilindro", Color(0.92, 0.88, 0.80),
				Vector3(sx * 1.3 * escala, 4.3 * escala, 0),
				Vector3(0.44, 1.8, 0.44) * escala, "pilar_templo", raiz)
		_peca_fundo("caixa", Color(0.16, 0.28, 0.62), Vector3(0, 5.45 * escala, 0),
			Vector3(3.6, 0.35, 1.6) * escala, "telhado_templo", raiz)
		_peca_fundo("caixa", Color(0.85, 0.65, 0.25), Vector3(0, 5.75 * escala, 0),
			Vector3(2.6, 0.3, 1.2) * escala, "cumeeira_templo", raiz)
	_peca_fundo("caixa", Color(0.65, 0.85, 1.0, 0.45), Vector3(3.4 * escala, -0.5 * escala, 0),
		Vector3(0.5, 6.0, 0.08) * escala, "cachoeira", raiz)
	_ilhas_fundo.append({"no": raiz, "y": pos.y, "fase": fase})


# peça do fundo com malha simples e material por cor, sem sombra e sem colisão
func _peca_fundo(tipo: String, cor: Color, pos: Vector3, tam: Vector3,
		nome: String, pai: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	match tipo:
		"cone":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.5
			cone.bottom_radius = 0.04
			cone.height = 1.0
			cone.radial_segments = 10
			mi.mesh = cone
		"cilindro":
			var cil := CylinderMesh.new()
			cil.top_radius = 0.5
			cil.bottom_radius = 0.5
			cil.height = 1.0
			cil.radial_segments = 12
			mi.mesh = cil
		"esfera":
			var esf := SphereMesh.new()
			esf.radius = 0.5
			esf.height = 1.0
			esf.radial_segments = 14
			esf.rings = 8
			mi.mesh = esf
		_:
			var caixa := BoxMesh.new()
			caixa.size = Vector3.ONE
			mi.mesh = caixa
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.9
	if cor.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = mat
	mi.position = pos
	mi.scale = tam
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(pai if pai != null else self).add_child(mi)
	return mi


# ilhas balançando leve e nuvens passando, só o fundo se mexe
func _process(delta: float) -> void:
	if _ilhas_fundo.is_empty() and _nuvens_fundo.is_empty():
		return
	var fundo: Dictionary = cfg.get("fundo_ceu", {})
	_tempo_fundo += delta
	var balanco := float(fundo.get("balanco_altura_m", 0.45))
	var velocidade := float(fundo.get("balanco_velocidade", 0.45))
	for item in _ilhas_fundo:
		var no: Node3D = item["no"]
		no.position.y = float(item["y"]) + sin(_tempo_fundo * velocidade + float(item["fase"])) * balanco
	var limite := float(fundo.get("nuvem_limite_x_m", 85.0))
	for nuvem in _nuvens_fundo:
		nuvem.position.x += delta * float(fundo.get("nuvem_velocidade_m_s", 1.1))
		if nuvem.position.x > limite:
			nuvem.position.x = -limite
