extends Node3D
# RUNAS E SANTUÁRIOS EM 3D (Disputa das Runas). Só desenho: lê sim.runas; a regra é de nucleo/modo_runas.gd.
# Cada runa é uma laje de pedra rachada com um símbolo próprio que acende na cor do dono (azul do seu
# time, vermelho do inimigo, cinza sem dono). Com o cursor em cima ela acende: é nela que se clica.
# Enquanto alguém captura, o anel no chão enche e um fio de luz liga o herói à pedra.
# O santuário marca onde cada time nasce. Medidas em metros.

const CORES := preload("res://interface/cores_leitura.gd")
const REGRA := preload("res://nucleo/modo_runas.gd")
const HUD := preload("res://interface/hud_runas.gd")
const NEUTRO := Color(0.86, 0.88, 0.95)

# símbolo de cada runa: traços em volta de (0, 0), y para cima
const SIMBOLOS := [
	[[0, 0.62, 0.42, 0], [0.42, 0, 0, -0.62], [0, -0.62, -0.42, 0], [-0.42, 0, 0, 0.62], [0, 0.3, 0, -0.3]],
	[[-0.34, 0.55, 0.34, 0.2], [0.34, 0.2, -0.34, -0.15], [-0.34, -0.15, 0.34, -0.5]],
	[[0, 0.62, 0, -0.62], [0, 0.35, 0.4, 0.62], [0, 0.35, -0.4, 0.62], [0, -0.1, 0.36, -0.4], [0, -0.1, -0.36, -0.4]],
]

var _runas: Array = []         # {brilho, anel, luz, flutua, cor, forca}
var _bases: Array = []         # {brilho, luz}
var _t := 0.0


func preparar(mapa) -> void:
	for i in range(mapa.runas_m.size()):
		_criar_runa(mapa.runas_m[i], i)
	for b: Vector2 in mapa.bases_m:
		_criar_santuario(b)


static func _luz(forca: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = NEUTRO
	m.emission_enabled = true
	m.emission = NEUTRO
	m.emission_energy_multiplier = forca
	return m


static func _pedra(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/arena3d/laje_pintada.png")
	m.albedo_color = cor
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.3
	m.roughness = 0.95
	return m


static func _peca(pai: Node3D, malha: Mesh, pos: Vector3, mat: Material, sombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.position = pos
	mi.material_override = mat
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


static func _tronco(cima: float, baixo: float, alto: float, lados: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = cima
	c.bottom_radius = baixo
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	return c


# anel aberto de 0 a k, deitado no chão: a área de captura e o quanto falta
static func _malha_anel(de: float, ate: float, k: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var passos := maxi(1, int(ceil(64.0 * k)))
	for i in range(passos):
		var a := Vector2.from_angle(-PI * 0.5 + TAU * k * i / passos)
		var b := Vector2.from_angle(-PI * 0.5 + TAU * k * (i + 1) / passos)
		for p: Vector2 in [a * de, a * ate, b * ate, a * de, b * ate, b * de]:
			st.add_vertex(Vector3(p.x, 0, p.y))
	return st.commit()


static func _chao() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# branco que some para cima; a metade de cima da textura do cilindro é a lateral dele
static func _degrade() -> GradientTexture2D:
	var cores := Gradient.new()
	cores.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1)])
	var t := GradientTexture2D.new()
	t.gradient = cores
	t.width = 4
	t.height = 64
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 0.5)
	return t


func _criar_runa(centro: Vector2, i: int) -> void:
	var no := Node3D.new()
	no.name = "Runa_%d" % i
	no.position = Vector3(centro.x, 0, centro.y)
	add_child(no)
	var pedra := _pedra(Color("8d94a8"))
	_peca(no, _tronco(0.78, 0.98, 0.34, 8), Vector3(0, 0.17, 0), _pedra(Color("6d7288")))
	_peca(no, _tronco(0.60, 0.72, 0.16, 8), Vector3(0, 0.42, 0), _pedra(Color("d5ac66")))
	# a laje flutua um palmo acima do pedestal, de frente para a câmera
	var laje := Node3D.new()
	laje.position = Vector3(0, 0.78, 0)
	laje.rotation_degrees.x = -14.0
	no.add_child(laje)
	var corpo := _peca(laje, _tronco(0.40, 0.72, 1.75, 6), Vector3(0, 0.88, 0), pedra)
	corpo.scale.z = 0.48
	corpo.rotation.y = PI / 6.0
	var ponta := _peca(laje, _tronco(0.0, 0.40, 0.42, 6), Vector3(0, 1.96, 0), pedra)
	ponta.scale.z = 0.48
	ponta.rotation.y = PI / 6.0
	var brilho := _luz(1.6)
	var simbolo := Node3D.new()
	simbolo.position = Vector3(0, 0.98, 0.30)
	simbolo.rotation_degrees.x = -5.0
	laje.add_child(simbolo)
	for t in SIMBOLOS[i % SIMBOLOS.size()]:
		var a := Vector3(t[0], t[1], 0) * 0.82
		var b := Vector3(t[2], t[3], 0) * 0.82
		var traco := BoxMesh.new()
		traco.size = Vector3(a.distance_to(b) + 0.07, 0.10, 0.10)
		_peca(simbolo, traco, (a + b) * 0.5, brilho, false).rotation.z = (b - a).angle_to(Vector3.RIGHT) * (1.0 if b.y >= a.y else -1.0)
	for k in range(3):
		var lasca := _peca(no, _tronco(0.0, 0.11, 0.30, 4), Vector3.ZERO, brilho, false)
		lasca.name = "Lasca_%d" % k
	var chao := _chao()
	var raio := REGRA.n("raio_m", 3.2)
	var borda := _peca(no, _malha_anel(raio - 0.10, raio, 1.0), Vector3(0, 0.13, 0), chao, false)
	var cheio := chao.duplicate() as StandardMaterial3D
	var anel := _peca(no, _malha_anel(raio - 0.42, raio - 0.12, 0.01), Vector3(0, 0.14, 0), cheio, false)
	borda.name = "Borda"
	var fio_mat := _chao()
	fio_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var fio := _peca(no, _tronco(0.05, 0.05, 1.0, 6), Vector3.ZERO, fio_mat, false)
	fio.visible = false
	var luz := OmniLight3D.new()
	luz.omni_range = 6.0
	luz.light_energy = 0.8
	luz.shadow_enabled = false
	luz.position = Vector3(0, 1.9, 0.9)
	no.add_child(luz)
	_runas.append({"no": no, "laje": laje, "brilho": brilho, "borda": chao, "anel": anel, "anel_mat": cheio, "luz": luz,
		"fio": fio, "fio_mat": fio_mat, "foco": 0.0, "cor": NEUTRO, "k": -1.0, "dono": -1, "pulso": 0.0})


# santuário: tambor baixo com seis colunas e um cristal na cor do time. Fica fora do caminho dos heróis:
# é desenho, sem colisão, e eles nascem em volta.
func _criar_santuario(centro: Vector2) -> void:
	var no := Node3D.new()
	no.position = Vector3(centro.x, 0, centro.y)
	add_child(no)
	_peca(no, _tronco(1.75, 1.95, 0.10, 12), Vector3(0, 0.05, 0), _pedra(Color("7d849a")))
	var ouro := _pedra(Color("d5ac66"))
	var brilho := _luz(1.2)
	for i in range(6):
		var d := Vector2.from_angle(TAU * (i + 0.5) / 6.0) * 1.55
		_peca(no, _tronco(0.10, 0.15, 0.72, 6), Vector3(d.x, 0.42, d.y), _pedra(Color("a3a9bb")))
		_peca(no, _tronco(0.0, 0.13, 0.24, 4), Vector3(d.x, 0.92, d.y), brilho, false)
	_peca(no, _tronco(0.42, 0.62, 0.40, 8), Vector3(0, 0.28, 0), ouro)
	var cristal := Node3D.new()
	cristal.position = Vector3(0, 1.45, 0)
	no.add_child(cristal)
	_peca(cristal, _tronco(0.0, 0.36, 0.95, 6), Vector3(0, 0.42, 0), brilho, false)
	_peca(cristal, _tronco(0.36, 0.0, 0.55, 6), Vector3(0, -0.33, 0), brilho, false)
	var luz := OmniLight3D.new()
	luz.omni_range = 8.0
	luz.light_energy = 1.0
	luz.shadow_enabled = false
	luz.position = Vector3(0, 2.2, 0)
	no.add_child(luz)
	# limite da base: faixa no chão e véu baixo de luz, para ninguém entrar sem perceber
	var raio := REGRA.base("raio_m", 6.5)
	var faixa := _chao()
	_peca(no, _malha_anel(raio - 0.22, raio, 1.0), Vector3(0, 0.12, 0), faixa, false)
	var campo := _chao()
	_peca(no, _malha_anel(0.0, raio - 0.22, 1.0), Vector3(0, 0.10, 0), campo, false)
	var veu := _chao()
	veu.albedo_texture = _degrade()
	var parede := CylinderMesh.new()
	parede.top_radius = raio
	parede.bottom_radius = raio
	parede.height = 1.1
	parede.radial_segments = 64
	parede.cap_top = false
	parede.cap_bottom = false
	_peca(no, parede, Vector3(0, 0.65, 0), veu, false)
	_bases.append({"brilho": brilho, "luz": luz, "cristal": cristal, "faixa": faixa, "campo": campo, "veu": veu})


func _cor(sim, time: int) -> Color:
	return NEUTRO if time < 0 else CORES.cor_relacao("aliado" if time == sim.visao_time() else "inimigo")


func atualizar(sim, dt: float) -> void:
	_t += dt
	for i in range(_bases.size()):
		var b: Dictionary = _bases[i]
		var c := _cor(sim, i)
		(b["brilho"] as StandardMaterial3D).albedo_color = c
		(b["brilho"] as StandardMaterial3D).emission = c
		(b["luz"] as OmniLight3D).light_color = c
		(b["faixa"] as StandardMaterial3D).albedo_color = Color(c, 0.8)
		(b["campo"] as StandardMaterial3D).albedo_color = Color(c, 0.09 + 0.03 * sin(_t * 1.8))
		(b["veu"] as StandardMaterial3D).albedo_color = Color(c, 0.38)
		(b["cristal"] as Node3D).rotation.y = _t * 0.7
		(b["cristal"] as Node3D).position.y = 1.45 + 0.08 * sin(_t * 1.6)
	var lista: Array = sim.runas.get("lista", [])
	var cursor: int = HUD.no_cursor(sim)
	for i in range(mini(_runas.size(), lista.size())):
		var v: Dictionary = _runas[i]
		var r: Dictionary = lista[i]
		var dono := int(r["dono"])
		if dono != int(v["dono"]):
			v["dono"] = dono
			v["pulso"] = 1.0
		v["pulso"] = maxf(0.0, float(v["pulso"]) - dt * 1.4)
		var quem = r["quem"]
		var k := clampf(float(r["t"]) / REGRA.n("capturar_s", 4.0), 0.0, 1.0) if quem != null else 0.0
		var alvo := _cor(sim, dono)
		v["cor"] = (v["cor"] as Color).lerp(alvo, minf(1.0, dt * 6.0))
		var cor: Color = v["cor"]
		var forca := (0.7 if dono < 0 else 1.9) + 2.5 * float(v["pulso"]) + (0.8 * (0.5 + 0.5 * sin(_t * 12.0)) if quem != null else 0.0)
		var foco: bool = cursor == i and dono != sim.visao_time()
		v["foco"] = move_toward(float(v["foco"]), 1.0 if foco else 0.0, dt * 7.0)
		forca += 1.6 * float(v["foco"])
		var m: StandardMaterial3D = v["brilho"]
		m.albedo_color = cor
		m.emission = cor
		m.emission_energy_multiplier = forca
		(v["luz"] as OmniLight3D).light_color = cor
		(v["luz"] as OmniLight3D).light_energy = 0.4 + forca * 0.45
		(v["borda"] as StandardMaterial3D).albedo_color = Color(cor.lerp(Color.WHITE, 0.5 * float(v["foco"])), 0.75 + 0.25 * float(v["foco"]))
		(v["laje"] as Node3D).position.y = 0.78 + 0.05 * sin(_t * 1.3 + i) + 0.18 * float(v["pulso"])
		for j in range(3):
			var ang := _t * 0.9 + TAU * j / 3.0
			var lasca := (v["no"] as Node3D).get_node("Lasca_%d" % j) as Node3D
			lasca.position = Vector3(cos(ang) * 1.05, 1.5 + 0.25 * sin(_t * 1.7 + j * 2.0), sin(ang) * 1.05)
		var anel: MeshInstance3D = v["anel"]
		anel.visible = quem != null
		_fio(v, quem, sim)
		if quem != null and absf(k - float(v["k"])) > 0.012:
			v["k"] = k
			anel.mesh = _malha_anel(REGRA.n("raio_m", 3.2) - 0.42, REGRA.n("raio_m", 3.2) - 0.12, maxf(k, 0.01))
			(v["anel_mat"] as StandardMaterial3D).albedo_color = Color(_cor(sim, quem.team).lightened(0.15), 0.9)


# fio de luz da mão de quem canaliza até a pedra (some para quem não o está vendo)
func _fio(v: Dictionary, quem, sim) -> void:
	var fio: MeshInstance3D = v["fio"]
	fio.visible = quem != null and sim.seen_by(sim.visao_time(), quem)
	if not fio.visible:
		return
	var pedra := Vector3(0, 1.75, 0.1)
	var no: Node3D = v["no"]
	var mao := Vector3((quem.x - sim.CENTER.x) / REGRA.PPM - no.position.x, 1.25, (quem.y - sim.CENTER.y) / REGRA.PPM - no.position.z)
	var d := pedra - mao
	var grosso := 1.0 + 0.35 * sin(_t * 17.0)
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	fio.transform = Transform3D(Basis(x * grosso, d, x.cross(y) * grosso), mao + d * 0.5)
	(v["fio_mat"] as StandardMaterial3D).albedo_color = Color(_cor(sim, quem.team).lightened(0.25), 0.85)
