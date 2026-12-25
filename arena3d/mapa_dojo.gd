extends "res://arena3d/mapa_base.gd"

# MAPA DO DOJO — mapa único do treino, organizado em três faixas de cima para baixo:
#   1. altar do herói simulado, com o terminal ao lado
#   2. pátio de pedra clara (linguagem do mapa principal) com três raias de treino
#   3. faixa dos buffs, todos na mesma linha, com a carga suprema no meio
# Em volta: borda baixa com colisão, parede azul ao fundo com colunas e estandartes, e vasos.
# Sem pilar, baú, meteoro, zona, carta ou evento de partida.
#
# Posições e números: data/dojo.json. Chão, madeira e parede são pintados por
# ferramentas/pintar_dojo.py (assets/arena3d/dojo_piso.png, dojo_deck.png e dojo_parede.png);
# mudou altar, dummies ou buffs de lugar, rode o script de novo para o desenho acompanhar.
# Cada peça é uma função separada: para mudar uma, mexa só nela.

const BUFFS := preload("res://arena3d/buffs_3d.gd")   # usa só o extrudar(), para o raio da carga suprema

const OURO := Color(0.66, 0.55, 0.38)  # tom do mapa principal, sem saturação de quadra
const AZUL := Color(0.38, 0.50, 0.68)  # tom do mapa principal, sem saturação de quadra
const PEDRA := Color(0.62, 0.55, 0.44)

var cfg: Dictionary = {}
var _mats_dojo := {}
var _ilhas_fundo: Array = []
var _nuvens_fundo: Array = []
var _tempo_fundo := 0.0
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
	_piso()
	_bordas()
	_postes_canto()
	_parede_norte()
	_estandartes()
	_vasos()
	_terminal_simulador()
	_plataforma_simulador()
	_faixa_de_buffs()
	_petalas()
	_fundo_epico()


# ------------------------------------------------------------------ peças
# plataforma de madeira escura com saia de rocha por baixo: o Dojo flutua igual a arena
func _plataforma() -> void:
	var alt := float(cfg.get("plataforma_altura_m", 1.0))
	_caixa_dojo(Vector3(larg, alt, prof), Vector3(0, -alt * 0.5, 0), "deck", Vector2(9, 6))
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


# chão pintado numa imagem só: pátio, altar, raias dos dummies e faixa dos buffs
func _piso() -> void:
	var tl := float(cfg.get("tatame_largura_m", 32.0))
	var tp := float(cfg.get("tatame_profundidade_m", 20.0))
	_plano_dojo(Vector2(tl, tp), Vector3(0, 0.03, 0), "piso", false)


func _bordas() -> void:
	for s in solidos:
		if str(s[5]) != "borda_dojo":
			continue   # o terminal tem desenho próprio
		var x := float(s[0])
		var z := float(s[1])
		var l := float(s[2])
		var p := float(s[3])
		var alt := float(s[4])
		_caixa_dojo(Vector3(l, alt, p), Vector3(x, alt * 0.5, z), "deck", Vector2(maxf(1.0, l / 4.0), maxf(1.0, p / 4.0)))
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
				"deck", Vector2(1, 1))
			_esfera(0.24, pos + Vector3(0, alt + 0.26, 0), "lampada")


# parede do fundo: painéis azuis com a estrela da casa, colunas claras e cumeeira dourada
func _parede_norte() -> void:
	var alt := float(cfg.get("parede_altura_m", 2.6))
	var z := -prof * 0.5 + 0.9
	var comp := larg - 2.0
	var vaos := 8
	_caixa_dojo(Vector3(comp, alt, 0.5), Vector3(0, alt * 0.5, z), "deck", Vector2(9, 1))
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(comp, alt)
	mi.mesh = quad
	mi.material_override = _mat_dojo("parede", Vector2(vaos * 0.5, 1), false)
	mi.position = Vector3(0, alt * 0.5, z + 0.26)
	add_child(mi)
	_caixa_cor(Vector3(comp + 0.5, 0.16, 0.8), Vector3(0, alt + 0.08, z), Color(0.80, 0.76, 0.68), 0.5, 0.38)
	_caixa_cor(Vector3(comp + 0.2, 0.22, 0.6), Vector3(0, alt + 0.26, z), AZUL, 0.2, 0.6)
	for i in range(vaos + 1):
		var x := -comp * 0.5 + comp * float(i) / float(vaos)
		_cilindro_dojo(self, 0.30, 0.34, alt + 0.3, Vector3(x, (alt + 0.3) * 0.5, z + 0.3), _mat_cor(PEDRA, 0.0, 0.85), 12)
		_cilindro_dojo(self, 0.44, 0.48, 0.28, Vector3(x, 0.14, z + 0.3), _mat_cor(OURO, 0.5, 0.38), 12)
		_cilindro_dojo(self, 0.48, 0.34, 0.24, Vector3(x, alt + 0.4, z + 0.3), _mat_cor(OURO, 0.5, 0.38), 12)


# dois estandartes marcando o altar
func _estandartes() -> void:
	var z := -prof * 0.5 + 1.75
	for sx in [-1.0, 1.0]:
		var x: float = sx * 7.1
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.7, 3.1)
		mi.mesh = quad
		mi.material_override = _mat_dojo("estandarte", Vector2.ONE, true)
		mi.position = Vector3(x, 1.95, z)
		add_child(mi)
		_caixa_cor(Vector3(2.0, 0.12, 0.12), Vector3(x, 3.56, z), OURO, 0.5, 0.38)


# vasos com cipreste fora da borda, em pares iguais dos dois lados: cenário, sem colisão
func _vasos() -> void:
	var lx := float(cfg.get("tatame_largura_m", 32.0)) * 0.5 + 2.1
	for sx in [-1.0, 1.0]:
		for z in [-7.5, -2.5, 2.5, 7.5]:
			_vaso(Vector3(sx * lx, 0, z), 1.0)
		for x in [4.6, 11.8]:
			_vaso(Vector3(sx * x, 0, -prof * 0.5 + 2.4), 0.85)


func _vaso(pos: Vector3, escala: float) -> void:
	var no := Node3D.new()
	no.position = pos
	no.scale = Vector3.ONE * escala
	add_child(no)
	_cilindro_dojo(no, 0.52, 0.36, 0.55, Vector3(0, 0.28, 0), _mat_cor(PEDRA, 0.0, 0.85), 10)
	_cilindro_dojo(no, 0.58, 0.58, 0.10, Vector3(0, 0.55, 0), _mat_cor(OURO, 0.5, 0.38), 10)
	var folhas := [Color(0.10, 0.28, 0.16), Color(0.14, 0.36, 0.19), Color(0.20, 0.44, 0.22)]
	for i in range(3):
		_cilindro_dojo(no, 0.10 if i == 2 else 0.30 - i * 0.05, 0.56 - i * 0.12, 0.62, Vector3(0, 0.88 + i * 0.46, 0),
			_mat_cor(folhas[i], 0.0, 0.95), 9)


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
		"piso":
			return Color(0.24, 0.29, 0.44)
		"deck":
			return Color(0.44, 0.27, 0.16)
		"parede":
			return Color(0.16, 0.23, 0.48)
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
