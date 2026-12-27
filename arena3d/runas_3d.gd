extends Node3D
# RUNAS E ESTÁTUAS EM 3D (Disputa das Runas). Só desenho: lê sim.runas; a regra é de nucleo/modo_runas.gd.
# Cada runa é uma mão de pedra que rasgou o chão, com a algema partida: segura uma esfera de luz com um símbolo
# próprio, e as rachaduras dela acendem na cor do dono (azul do seu time, vermelho do inimigo, cinza sem dono). Com o cursor em cima ela acende: é nela que se clica.
# Enquanto alguém captura, um feixe liga o herói à esfera, a cor dele sobe pelas rachaduras e pela esfera, e o trilho no chão
# enche; no fim, uma onda abre. Desenho nos shaders mao_runica, runa_esfera, runa_simbolo,
# runa_fio e runa_canal_chao; modelo em ferramentas/blender/mao_runica.py.
# Em cada base, uma estátua rúnica com o mesmo acabamento, acesa na cor do time (ferramentas/blender/estatua_runica.py). Medidas em metros.

const CORES := preload("res://interface/cores_leitura.gd")
const REGRA := preload("res://nucleo/modo_runas.gd")
const HUD := preload("res://interface/hud_runas.gd")
const NEUTRO := Color(0.86, 0.88, 0.95)

# símbolo de cada runa: traços em volta de (0, 0), y para cima. São inventados (gema, asas, coroa):
# não usar runa nórdica de verdade, porque algumas viraram símbolo de ódio
const SIMBOLOS := [
	[[0, 0.62, 0.42, 0], [0.42, 0, 0, -0.62], [0, -0.62, -0.42, 0], [-0.42, 0, 0, 0.62], [0, 0.3, 0, -0.3]],
	[[-0.44, 0.1, 0, 0.52], [0, 0.52, 0.44, 0.1], [-0.44, -0.38, 0, 0.04], [0, 0.04, 0.44, -0.38]],
	[[-0.46, 0.38, -0.36, -0.36], [-0.36, -0.36, 0.36, -0.36], [0.36, -0.36, 0.46, 0.38], [0.46, 0.38, 0, -0.04], [0, -0.04, -0.46, 0.38]],
]

const ESFERA := Vector3(-0.02, 3.34, -0.14)   # onde a luz flutua, entre a palma e os dedos
const ESFERA_R := 0.47
const PE_M := 0.1       # a captura sobe desta altura...
const TOPO_M := 3.9    # ...até esta

var _runas: Array = []         # um dicionário por runa, montado em _criar_runa
var _bases: Array = []         # {brilho, faixa, campo, veu}
var _t := 0.0


func preparar(mapa) -> void:
	for i in range(mapa.runas_m.size()):
		_criar_runa(mapa.runas_m[i], i)
	for b: Vector2 in mapa.bases_m:
		var perto: Array = mapa.estatuas_m.filter(func(e: Vector2) -> bool: return e.x * b.x > 0.0)
		_criar_base(b, perto[0])


static func _material(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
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


# círculo partido em arcos, com uma ponta para fora no fim de cada um, como um elo aberto
static func _malha_arcos(de: float, ate: float, quantos: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for q in range(quantos):
		for i in range(12):
			var a := Vector2.from_angle(TAU * (q + 0.05 + 0.90 * i / 12.0) / quantos)
			var b := Vector2.from_angle(TAU * (q + 0.05 + 0.90 * (i + 1) / 12.0) / quantos)
			var fa := ate + (0.12 if i == 0 else 0.0)
			var fb := ate + (0.12 if i == 11 else 0.0)
			for p: Vector2 in [a * de, a * fa, b * fb, a * de, b * fb, b * de]:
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
	var brilho_mao := _material("mao_runica")
	brilho_mao.set_shader_parameter("grao", load("res://assets/arena3d/laje_pintada.png"))
	brilho_mao.set_shader_parameter("pe_m", PE_M)
	brilho_mao.set_shader_parameter("topo_m", TOPO_M)
	var cena := (load("res://assets/arena3d/runas/mao_runica.glb") as PackedScene).instantiate()
	for par in [["mao", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF], ["mao_lod1", GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY]]:
		_peca(no, (cena.find_child(par[0], true, false) as MeshInstance3D).mesh, Vector3.ZERO, brilho_mao).cast_shadow = par[1]
	cena.free()
	# a esfera flutua na palma, com o símbolo da runa virado para a câmera
	var laje := Node3D.new()
	laje.position = ESFERA
	no.add_child(laje)
	var bola := SphereMesh.new()
	bola.radius = ESFERA_R
	bola.height = ESFERA_R * 2.0
	bola.radial_segments = 24
	bola.rings = 12
	var luz_bola := _material("runa_esfera")
	luz_bola.set_shader_parameter("pe_m", PE_M)
	luz_bola.set_shader_parameter("topo_m", TOPO_M)
	_peca(laje, bola, Vector3.ZERO, luz_bola, false)
	var brilho := _material("runa_simbolo")
	brilho.set_shader_parameter("pe_m", PE_M)
	brilho.set_shader_parameter("topo_m", TOPO_M)
	var simbolo := Node3D.new()
	simbolo.rotation_degrees.x = -50.0
	laje.add_child(simbolo)
	for t in SIMBOLOS[i % SIMBOLOS.size()]:
		var a := Vector3(t[0], t[1], 0) * 0.52
		var b := Vector3(t[2], t[3], 0) * 0.52
		var traco := BoxMesh.new()
		traco.size = Vector3(a.distance_to(b) + 0.03, 0.065, 0.03)
		_peca(simbolo, traco, (a + b) * 0.5 + Vector3(0, 0, ESFERA_R + 0.03), brilho, false).rotation.z = (b - a).angle_to(Vector3.RIGHT) * (1.0 if b.y >= a.y else -1.0)
	var lascas: Array[Node3D] = []
	for k in range(3):
		var lasca := _peca(no, _tronco(0.0, 0.06, 0.18, 4), Vector3.ZERO, brilho, false)
		lasca.name = "Lasca_%d" % k
		lascas.append(lasca)
	var chao := _chao()
	var raio := REGRA.n("raio_m", 3.2)
	var borda := _peca(no, _malha_arcos(raio - 0.10, raio, 6), Vector3(0, 0.13, 0), chao, false)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * raio * 2.0
	var anel := _peca(no, plano, Vector3(0, 0.14, 0), _material("runa_canal_chao"), false)
	anel.visible = false
	borda.name = "Borda"
	var fita := QuadMesh.new()   # a posição de verdade sai do shader; a caixa só serve para não ser cortada da tela
	fita.size = Vector2.ONE
	var fio := _peca(no, fita, Vector3.ZERO, _material("runa_fio"), false)
	fio.custom_aabb = AABB(Vector3(-raio, 0, -raio), Vector3(raio * 2.0, 3.0, raio * 2.0))
	fio.visible = false
	var luz := OmniLight3D.new()
	luz.omni_range = 6.0
	luz.light_energy = 0.8
	luz.shadow_enabled = false
	luz.position = ESFERA + Vector3(0, 0.1, 0.7)
	no.add_child(luz)
	_runas.append({"no": no, "lascas": lascas, "laje": laje, "brilho": brilho, "borda": chao, "anel": anel, "luz": luz, "mao": brilho_mao, "bola": luz_bola,
		"fio": fio, "fio_a": 0.0, "canal": 0.0, "k": 0.0, "foco": 0.0, "cor": NEUTRO, "cor_nova": NEUTRO, "dono": -1, "pulso": 0.0, "giro": 0.0})


# base: a estátua rúnica do time e o limite da área que cura. A cor é a do time (azul para o seu, vermelho para
# o outro). O clarão dela já vem pintado no modelo, então a base não gasta nenhuma luz da cena.
func _criar_base(centro: Vector2, estatua: Vector2) -> void:
	var no := Node3D.new()
	no.position = Vector3(centro.x, 0, centro.y)
	add_child(no)
	var brilho := _material("mao_runica")   # mesma pedra, bronze e rachadura da mão das runas
	brilho.set_shader_parameter("forca", 1.15)   # mais que isso o vermelho estoura em rosa
	brilho.set_shader_parameter("grao", load("res://assets/arena3d/laje_pintada.png"))
	var cena := (load("res://assets/arena3d/runas/estatua_runica.glb") as PackedScene).instantiate()
	for par in [["estatua", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF], ["estatua_lod1", GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY]]:
		var mi := _peca(no, (cena.find_child(par[0], true, false) as MeshInstance3D).mesh, Vector3(estatua.x - centro.x, 0, estatua.y - centro.y), brilho)
		mi.cast_shadow = par[1]
		mi.scale.x = signf(estatua.x)   # uma é o espelho da outra: as duas erguem a espada para fora
	cena.free()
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
	_bases.append({"brilho": brilho, "faixa": faixa, "campo": campo, "veu": veu})


func _cor(sim, time: int) -> Color:
	return NEUTRO if time < 0 else CORES.cor_relacao("aliado" if time == sim.visao_time() else "inimigo")


# mostra ou esconde o que só aparece na captura, para o loading desenhar uma vez (arena3d/preaquecimento.gd)
func ensaiar_captura(mostrar: bool) -> void:
	for v in _runas:
		(v["anel"] as MeshInstance3D).visible = mostrar
		(v["fio"] as MeshInstance3D).visible = mostrar


func atualizar(sim, dt: float) -> void:
	_t += dt
	for i in range(_bases.size()):
		var b: Dictionary = _bases[i]
		var c := _cor(sim, i)
		if b.get("cor") != c:   # a cor do time só muda ao trocar quem você assiste
			b["cor"] = c
			(b["brilho"] as ShaderMaterial).set_shader_parameter("cor", c)
			(b["faixa"] as StandardMaterial3D).albedo_color = Color(c, 0.8)
			(b["veu"] as StandardMaterial3D).albedo_color = Color(c, 0.38)
		(b["campo"] as StandardMaterial3D).albedo_color = Color(c, 0.09 + 0.03 * sin(_t * 1.8))
	var lista: Array = sim.runas.get("lista", [])
	var cursor: int = HUD.no_cursor(sim, true)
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
		v["cor"] = alvo if (v["cor"] as Color).is_equal_approx(alvo) else (v["cor"] as Color).lerp(alvo, minf(1.0, dt * 6.0))
		var cor: Color = v["cor"]
		var forca := (0.7 if dono < 0 else 1.9) + 2.5 * float(v["pulso"])
		var foco: bool = cursor == i and dono != sim.visao_time()
		v["foco"] = move_toward(float(v["foco"]), 1.0 if foco else 0.0, dt * 7.0)
		forca += 1.6 * float(v["foco"])
		# canalizando: a cor de quem captura sobe pelo símbolo e a luz da runa vai junto
		v["canal"] = move_toward(float(v["canal"]), 1.0 if quem != null else 0.0, dt * 5.0)
		if quem != null:
			v["cor_nova"] = _cor(sim, quem.team)
			v["k"] = k
		var canal := float(v["canal"])
		# runa parada (a maior parte da partida) não reenvia cor nem luz para a placa
		var pintura := [cor, v["cor_nova"], k, forca, canal, v["foco"]]
		if v.get("pintura") != pintura:
			v["pintura"] = pintura
			for m: ShaderMaterial in [v["brilho"], v["mao"], v["bola"]]:
				m.set_shader_parameter("cor", cor)
				m.set_shader_parameter("cor_nova", v["cor_nova"])
				m.set_shader_parameter("k", k)
				m.set_shader_parameter("forca", forca)
			(v["luz"] as OmniLight3D).light_color = cor.lerp(v["cor_nova"], canal)
			(v["luz"] as OmniLight3D).light_energy = 0.4 + forca * 0.45 + canal * (0.5 + 0.9 * k)
			(v["borda"] as StandardMaterial3D).albedo_color = Color(cor.lerp(Color.WHITE, 0.5 * float(v["foco"])), 0.75 + 0.25 * float(v["foco"]))
		(v["laje"] as Node3D).position.y = ESFERA.y + 0.05 * sin(_t * 1.3 + i) + 0.18 * float(v["pulso"])
		v["giro"] = float(v["giro"]) + dt * (0.9 + 4.0 * canal * float(v["k"]))   # as lascas aceleram e se juntam
		for j in range(3):
			var ang := float(v["giro"]) + TAU * j / 3.0
			var lasca: Node3D = v["lascas"][j]
			lasca.position = Vector3(cos(ang), 0, sin(ang)) * (0.62 - 0.16 * canal * float(v["k"])) + Vector3(ESFERA.x, ESFERA.y + 0.12 * sin(_t * 1.7 + j * 2.0), ESFERA.z)
		var anel: MeshInstance3D = v["anel"]
		anel.visible = canal > 0.0 or float(v["pulso"]) > 0.0
		if anel.visible:
			var chao: ShaderMaterial = anel.material_override
			chao.set_shader_parameter("cor", v["cor_nova"] if canal > 0.0 else cor)
			chao.set_shader_parameter("k", v["k"])
			chao.set_shader_parameter("ativo", canal)
			chao.set_shader_parameter("onda", v["pulso"])
		_fio(v, quem, sim, k, dt)


# feixe de luz da mão de quem canaliza até a pedra (some para quem não o está vendo)
func _fio(v: Dictionary, quem, sim, k: float, dt: float) -> void:
	var fio: MeshInstance3D = v["fio"]
	var mat: ShaderMaterial = fio.material_override
	var ve: bool = quem != null and sim.seen_by(sim.visao_time(), quem)
	v["fio_a"] = move_toward(float(v["fio_a"]), 1.0 if ve else 0.0, dt * 7.0)
	fio.visible = float(v["fio_a"]) > 0.0
	if not fio.visible:
		return
	mat.set_shader_parameter("ativo", v["fio_a"])
	if not ve:
		return
	var no: Node3D = v["no"]
	var pedra := no.position + ESFERA
	var corpo := Vector3((quem.x - sim.CENTER.x) / REGRA.PPM, 1.2, (quem.y - sim.CENTER.y) / REGRA.PPM)
	var rumo := pedra - corpo
	rumo.y = 0.0
	mat.set_shader_parameter("de", corpo + rumo.limit_length(0.45))
	mat.set_shader_parameter("ate", pedra)
	mat.set_shader_parameter("k", k)
	mat.set_shader_parameter("cor", _cor(sim, quem.team))
