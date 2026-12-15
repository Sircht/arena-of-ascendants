extends Node3D
# BAÚ DE CARTAS EM 3D (partida 3D, arena3d/jogo_base.gd).
# Só desenho: lê sim.bau (x, y, cai, abre, quem). A regra de cair, disputar e
# abrir continua em nucleo/cartas.gd + data/cartas.json.
# Aparência (cores, tamanhos, ângulo da tampa, brilho) em data/bau_3d.json.
# Passo a passo para trocar: arena3d/COMO-TROCAR-BAU.md.
#
# Peças (nomes iguais aos nós, para achar no editor remoto):
#   Bau3D
#     AnelDeAbertura   anel dourado no chão, no raio real de abrir
#     ArcoDeProgresso  arco que enche enquanto alguém abre
#     ColunaDeLuz      feixe para achar o baú de longe
#     Corpo            sobe e desce de leve, cai do céu, treme abrindo
#       Base, PainelAzul, FaixasDouradas, Cantos, Pes, Fecho, GemaCiano
#       InteriorBrilhante + Moedas (aparecem quando a tampa abre)
#       Tampa (pivô na dobradiça de trás, gira para abrir)
#     Faiscas, Luz, Rotulo

const DADOS := "res://data/bau_3d.json"
const PPM := 24.0

var cfg := {}
var mundo: Callable          # (x, y) da simulação -> Vector3 no chão
var raio_m := 34.0 / PPM
var tempo_abrir := 2.5
var _corpo: Node3D
var _tampa: Node3D
var _anel: MeshInstance3D
var _arco: MeshInstance3D
var _coluna: MeshInstance3D
var _luz: OmniLight3D
var _faiscas: GPUParticles3D
var _rotulo: Label3D
var _interior: MeshInstance3D
var _moedas: Node3D
var _gema: MeshInstance3D
var _t := 0.0
var _estava := false
var _ultimo_abre := 0.0
var _ultima_pos := Vector3.ZERO
var _estouro := -1.0         # >= 0: animação final depois que a regra abriu o baú
var _mat_arco: StandardMaterial3D


static func ler_cfg() -> Dictionary:
	var f := FileAccess.open(DADOS, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func num(chave: String, reserva: float) -> float:
	return float(cfg.get(chave, reserva))


func cor(chave: String, reserva: String) -> Color:
	return Color(str(cfg.get(chave, reserva)))


func preparar(funcao_mundo: Callable, raio_px: float, segundos_abrir: float) -> void:
	cfg = ler_cfg()
	mundo = funcao_mundo
	raio_m = raio_px / PPM
	tempo_abrir = maxf(segundos_abrir, 0.1)
	_montar()
	visible = false


func _mat(c: Color, brilho := 0.0, alfa := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alfa)
	m.roughness = 0.55
	m.metallic = 0.25 if brilho > 0.0 else 0.0
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = brilho
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = false
	return m


func _caixa(pai: Node3D, nome: String, tam: Vector3, pos: Vector3, mat: Material, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var malha := BoxMesh.new()
	malha.size = tam
	malha.material = mat
	mi.mesh = malha
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


func _montar() -> void:
	var larg := num("largura_m", 1.5)
	var prof := num("profundidade_m", 1.0)
	var alt := num("altura_corpo_m", 0.72)
	var madeira := _mat(cor("cor_madeira", "#6b3a1e"))
	var madeira_clara := _mat(cor("cor_madeira_clara", "#8a5228"))
	var azul := _mat(cor("cor_azul_royal", "#1d3fae"), 0.25)
	var azul_fundo := _mat(cor("cor_azul_profundo", "#12266e"))
	var ouro := _mat(cor("cor_dourado", "#e8a91c"), 0.55)
	var ouro_claro := _mat(cor("cor_dourado_claro", "#ffd35c"), 0.9)

	# anel no chão no raio real de abrir + arco de progresso
	_anel = MeshInstance3D.new()
	_anel.name = "AnelDeAbertura"
	var toro := TorusMesh.new()
	toro.inner_radius = raio_m * 0.94
	toro.outer_radius = raio_m
	toro.rings = 48
	toro.ring_segments = 6
	toro.material = _mat(cor("cor_dourado_claro", "#ffd35c"), 1.4, num("anel_forca", 0.9))
	_anel.mesh = toro
	_anel.position.y = 0.03
	add_child(_anel)
	_arco = MeshInstance3D.new()
	_arco.name = "ArcoDeProgresso"
	var toro2 := TorusMesh.new()
	toro2.inner_radius = raio_m * 1.02
	toro2.outer_radius = raio_m * 1.10
	toro2.rings = 48
	toro2.ring_segments = 6
	_mat_arco = _mat(Color(1, 0.85, 0.4), 1.8, 0.95)
	toro2.material = _mat_arco
	_arco.mesh = toro2
	_arco.position.y = 0.04
	add_child(_arco)

	# coluna de luz para achar de longe
	_coluna = MeshInstance3D.new()
	_coluna.name = "ColunaDeLuz"
	var cil := CylinderMesh.new()
	cil.top_radius = 0.28
	cil.bottom_radius = 0.55
	cil.height = 6.0
	cil.radial_segments = 20
	cil.material = _mat(cor("cor_brilho_interior", "#ffe9a3"), 1.2, num("coluna_luz_forca", 0.16))
	_coluna.mesh = cil
	_coluna.position.y = 3.0
	add_child(_coluna)

	_corpo = Node3D.new()
	_corpo.name = "Corpo"
	add_child(_corpo)

	# pés e base de madeira em tábuas
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_caixa(_corpo, "Pe", Vector3(0.18, 0.14, 0.18), Vector3(sx * (larg / 2 - 0.14), 0.07, sz * (prof / 2 - 0.14)), ouro)
	for i in range(3):
		var y := 0.14 + alt / 3.0 * (i + 0.5)
		_caixa(_corpo, "Tabua%d" % i, Vector3(larg, alt / 3.0 - 0.015, prof), Vector3(0, y, 0), madeira if i % 2 == 0 else madeira_clara)
	# painéis azul royal na frente, atrás e lados, com moldura dourada fina
	_caixa(_corpo, "PainelAzulFrente", Vector3(larg * 0.72, alt * 0.62, 0.05), Vector3(0, 0.14 + alt / 2, prof / 2 + 0.01), azul)
	_caixa(_corpo, "PainelAzulTras", Vector3(larg * 0.72, alt * 0.62, 0.05), Vector3(0, 0.14 + alt / 2, -prof / 2 - 0.01), azul_fundo)
	for sx in [-1.0, 1.0]:
		_caixa(_corpo, "PainelAzulLado", Vector3(0.05, alt * 0.62, prof * 0.66), Vector3(sx * (larg / 2 + 0.01), 0.14 + alt / 2, 0), azul)
	# faixas douradas verticais e cantos
	for fx in [-0.36, 0.36]:
		_caixa(_corpo, "FaixaDourada", Vector3(0.13, alt + 0.04, prof + 0.06), Vector3(larg * fx, 0.14 + alt / 2, 0), ouro)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_caixa(_corpo, "CantoDourado", Vector3(0.13, alt + 0.10, 0.13), Vector3(sx * larg / 2, 0.14 + alt / 2, sz * prof / 2), ouro_claro)
	_caixa(_corpo, "CintaDourada", Vector3(larg + 0.08, 0.10, prof + 0.08), Vector3(0, 0.14 + alt - 0.02, 0), ouro)

	# interior brilhante e moedas, revelados quando a tampa abre
	_interior = _caixa(_corpo, "InteriorBrilhante", Vector3(larg * 0.86, 0.06, prof * 0.82), Vector3(0, 0.14 + alt + 0.01, 0), _mat(cor("cor_brilho_interior", "#ffe9a3"), 1.3))
	_moedas = Node3D.new()
	_moedas.name = "Moedas"
	_corpo.add_child(_moedas)
	var moeda_mat := _mat(cor("cor_dourado_claro", "#ffd35c"), 1.1)
	for i in range(14):
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.085
		cm.bottom_radius = 0.085
		cm.height = 0.03
		cm.radial_segments = 14
		cm.material = moeda_mat
		mi.mesh = cm
		var ang := i * 2.39996
		var r := 0.12 + 0.30 * fmod(i * 0.37, 1.0)
		mi.position = Vector3(cos(ang) * r * 1.5, 0.14 + alt + 0.05 + 0.035 * (i % 3), sin(ang) * r)
		mi.rotation_degrees = Vector3(8.0 * sin(i * 3.0), i * 27.0, 8.0 * cos(i * 2.0))
		_moedas.add_child(mi)

	# tampa curva em segmentos, pivô na dobradiça de trás
	_tampa = Node3D.new()
	_tampa.name = "Tampa"
	_tampa.position = Vector3(0, 0.14 + alt + 0.03, -prof / 2)
	_corpo.add_child(_tampa)
	var alt_tampa := num("altura_tampa_m", 0.42)
	var segs := 5
	for i in range(segs):
		var f := (i + 0.5) / float(segs)
		var ang := f * PI
		var z := prof / 2 - cos(ang) * prof / 2
		var y := sin(ang) * alt_tampa
		_caixa(_tampa, "TampaSeg%d" % i, Vector3(larg, 0.09, prof / segs + 0.06), Vector3(0, y, z), madeira_clara if i % 2 == 0 else madeira, Vector3(rad_to_deg(ang - PI / 2) * 0.82, 0, 0))
		for fx in [-0.36, 0.36]:
			_caixa(_tampa, "TampaFaixa", Vector3(0.13, 0.11, prof / segs + 0.07), Vector3(larg * fx, y + 0.015, z), ouro, Vector3(rad_to_deg(ang - PI / 2) * 0.82, 0, 0))
	# laterais da tampa em azul
	for sx in [-1.0, 1.0]:
		_caixa(_tampa, "TampaLateralAzul", Vector3(0.06, alt_tampa * 0.72, prof * 0.9), Vector3(sx * larg / 2, alt_tampa * 0.34, prof / 2), azul)
	# fecho dourado e gema ciano na frente (preso à tampa, sobe junto)
	_caixa(_tampa, "FechoDourado", Vector3(0.30, 0.38, 0.09), Vector3(0, -0.10, prof + 0.02), ouro_claro)
	_gema = MeshInstance3D.new()
	_gema.name = "GemaCiano"
	var esfera := SphereMesh.new()
	esfera.radius = 0.11
	esfera.height = 0.22
	esfera.radial_segments = 10
	esfera.rings = 6
	esfera.material = _mat(cor("cor_gema", "#22d3ee"), 2.6)
	_gema.mesh = esfera
	_gema.scale = Vector3(1, 1.35, 0.55)
	_gema.position = Vector3(0, -0.10, prof + 0.09)
	_tampa.add_child(_gema)

	# luz, faíscas douradas subindo e rótulo
	_luz = OmniLight3D.new()
	_luz.name = "Luz"
	_luz.light_color = cor("cor_brilho_interior", "#ffe9a3")
	_luz.light_energy = num("luz_energia", 2.2)
	_luz.omni_range = num("luz_alcance_m", 5.0)
	_luz.position.y = 1.4
	add_child(_luz)
	_faiscas = GPUParticles3D.new()
	_faiscas.name = "Faiscas"
	_faiscas.amount = int(num("faiscas_quantidade", 36))
	_faiscas.lifetime = 1.6
	_faiscas.position.y = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.35, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.55
	_faiscas.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = _mat(cor("cor_dourado_claro", "#ffd35c"), 2.0, 0.9)
	_faiscas.draw_pass_1 = quad
	add_child(_faiscas)
	_rotulo = Label3D.new()
	_rotulo.name = "Rotulo"
	_rotulo.text = str(cfg.get("rotulo", "BAÚ DE CARTAS"))
	_rotulo.font_size = 64
	_rotulo.pixel_size = 0.006
	_rotulo.modulate = Color(1, 0.88, 0.5)
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.05, 0.03, 0.1)
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.position.y = 2.15
	add_child(_rotulo)


## Chamado todo quadro pela partida 3D. Só lê o estado do baú na simulação.
func atualizar(sim, dt: float) -> void:
	_t += dt
	var b: Dictionary = sim.bau if sim != null else {}
	if b.is_empty():
		if _estava and _ultimo_abre > 0.35:
			_estouro = 0.0   # a regra abriu: tampa voa, moedas pulam, brilho estoura
		_estava = false
		if _estouro < 0.0:
			visible = false
			return
		_estouro += dt
		var k := clampf(_estouro / 1.4, 0.0, 1.0)
		visible = k < 1.0
		position = _ultima_pos
		_corpo.position.y = sin(k * PI) * 0.35
		_corpo.scale = Vector3.ONE * (1.0 + sin(k * PI) * 0.12)
		_tampa.rotation_degrees.x = -num("tampa_abre_total_graus", 102.0) * ease_out(k)
		_moedas.position.y = sin(k * PI) * 0.55
		_moedas.scale = Vector3.ONE * (1.0 + k * 0.7)
		_luz.light_energy = num("luz_energia", 2.2) * (1.0 + 3.0 * (1.0 - k))
		_anel.visible = false
		_arco.visible = false
		_coluna.visible = false
		_rotulo.visible = false
		if k >= 1.0:
			_estouro = -1.0
			visible = false
		return
	_estouro = -1.0
	_estava = true
	visible = true
	_anel.visible = true
	_coluna.visible = true
	_rotulo.visible = true
	_corpo.scale = Vector3.ONE
	_moedas.position.y = 0.0
	_moedas.scale = Vector3.ONE
	var cai := clampf(float(b.get("cai", 1.0)), 0.0, 1.0)
	var abre := clampf(float(b.get("abre", 0.0)) / tempo_abrir, 0.0, 1.0)
	_ultimo_abre = abre
	_ultima_pos = mundo.call(float(b["x"]), float(b["y"]))
	position = _ultima_pos
	# queda do céu com quique no pouso, flutuação leve e tremida abrindo
	var altura := num("queda_altura_m", 7.0) * pow(1.0 - cai, 2.0)
	var quique := 0.0
	if cai >= 1.0:
		quique = absf(sin(_t * 2.4)) * 0.045
	var treme := sin(_t * 42.0) * 0.02 * abre
	_corpo.position = Vector3(treme, altura + quique, 0)
	_corpo.rotation_degrees.y = sin(_t * 0.8) * 4.0
	_tampa.rotation_degrees.x = -num("tampa_abre_graus", 58.0) * ease_out(abre) + sin(_t * 30.0) * 1.6 * abre
	_interior.visible = abre > 0.02
	_moedas.visible = abre > 0.02
	_gema.scale = Vector3.ONE * Vector3(1, 1.35, 0.55) * (1.0 + 0.18 * sin(_t * 4.0) + 0.35 * abre)
	_luz.light_energy = num("luz_energia", 2.2) * (0.75 + 0.25 * sin(_t * 3.0) + 1.6 * abre) * cai
	_luz.position.y = 1.4 + altura
	_faiscas.position.y = 0.9 + altura
	_faiscas.amount_ratio = 0.35 + 0.65 * abre
	_coluna.scale = Vector3(1, 1, 1) * (0.85 + 0.15 * sin(_t * 3.0))
	(_coluna.mesh as CylinderMesh).material.albedo_color.a = num("coluna_luz_forca", 0.16) * cai
	_anel.scale = Vector3.ONE * (0.55 + 0.45 * cai)
	_arco.visible = abre > 0.0
	if abre > 0.0:
		_arco.scale = Vector3(abre, 1, abre)   # enche de dentro para fora, leitura clara
		var quem = b.get("quem")
		if quem != null and is_instance_valid(quem) and sim.has_method("team_col"):
			_mat_arco.albedo_color = Color(sim.team_col(quem), 0.95)
			_mat_arco.emission = sim.team_col(quem)
	_rotulo.text = str(cfg.get("rotulo_abrindo", "ABRINDO...")) if abre > 0.0 else str(cfg.get("rotulo", "BAÚ DE CARTAS"))
	_rotulo.position.y = 2.15 + altura + sin(_t * 2.5) * 0.06


static func ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
