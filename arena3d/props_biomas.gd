extends Node3D
# PROPS DOS BIOMAS: desenha todas as peças "bioma": true do kit, mais a decoração (tufos, pedras da
# costa e das beiradas, ilhas ao longe), em MultiMesh com UM material (shaders/prop_bioma.gdshader).
#
#   modelos ... assets/arena3d/biomas/<bioma>.glb, um nó por peça e um "<peca>_lod1" mais leve
#   setores ... cada peça de cada bioma vira um MultiMesh por setor do mapa (SETOR_M): fora da tela, não custa
#   LOD ....... longe da câmera entra o modelo leve; e a sombra é SEMPRE desenhada com o leve
#
# Só desenho: colisão, moita e altura continuam no kit (data/mapas3d/kit_modular.json).

const PASTA := "res://assets/arena3d/biomas/"
const BIOMAS := ["jardim", "gelo", "deserto", "lava"]   # ordem dos canais de mapa_biomas.png; o resto é "centro"
const SETOR_M := 35.0      # lado do setor (m)
const LOD_M := 62.0        # daqui para longe, modelo leve (a câmera de jogo fica a ~40 m)
# luz em volta do cristal grande de cada bioma: cor e força (alfa); bioma fora da lista não brilha
const HALO := {"gelo": Color(0.45, 0.85, 1.0, 0.30), "lava": Color(1.0, 0.32, 0.10, 0.42), "centro": Color(0.40, 0.85, 1.0, 0.36)}
const HALO_RAIO_M := 3.4
const LADO_ATLAS := 2      # o atlas tem 2 x 2 pinceladas

var material: ShaderMaterial
var total_instancias := 0
var total_malhas := 0          # MultiMeshInstance3D criados
var _mapa
var _img_biomas: Image
var _malhas := {}              # "bioma/peca" -> Mesh
var _filas := {}               # chave do lote -> {bioma, peca, sombra, lista: [[Transform3D, alfa, dono]]}
var _onde := {}                # dono -> [[MultiMesh, índice]] (só peças que mudam de opacidade)


func preparar(mapa) -> void:
	_mapa = mapa
	_img_biomas = (load(PASTA + "mapa_biomas.png") as Texture2D).get_image()
	if _img_biomas.is_compressed():
		_img_biomas.decompress()
	material = ShaderMaterial.new()
	material.shader = load("res://shaders/prop_bioma.gdshader")
	material.set_shader_parameter("pinceladas", fatiar_pinceladas())


# fatia o atlas em camadas: assim cada pincelada repete sozinha, sem vazar na vizinha
static func fatiar_pinceladas() -> Texture2DArray:
	var atlas: Image = (load(PASTA + "atlas_props.png") as Texture2D).get_image()
	if atlas.is_compressed():
		atlas.decompress()
	atlas.convert(Image.FORMAT_L8)
	var lado := atlas.get_width() / LADO_ATLAS
	var camadas: Array[Image] = []
	for k in range(LADO_ATLAS * LADO_ATLAS):
		var im := atlas.get_region(Rect2i(k % LADO_ATLAS * lado, k / LADO_ATLAS * lado, lado, lado))
		im.generate_mipmaps()
		camadas.append(im)
	var t := Texture2DArray.new()
	t.create_from_images(camadas)
	return t


# bioma que manda no ponto (x, z), pelo mesmo mapa que pinta o chão
func bioma_em(x: float, z: float) -> String:
	if _mapa.has_method("bioma_do_ponto"):
		return _mapa.bioma_do_ponto(x, z)   # mapa que não usa a pintura da arena (mapa_runas.gd)
	var u := clampi(int((x / _mapa.larg + 0.5) * _img_biomas.get_width()), 0, _img_biomas.get_width() - 1)
	var w := clampi(int((z / _mapa.prof + 0.5) * _img_biomas.get_height()), 0, _img_biomas.get_height() - 1)
	var c := _img_biomas.get_pixel(u, w)
	var melhor := "centro"
	var peso := 1.0 - c.r - c.g - c.b - c.a
	for k in range(4):
		if c[k] > peso:
			peso = c[k]
			melhor = BIOMAS[k]
	return melhor


func malha(bioma: String, peca: String) -> Mesh:
	if not _malhas.has(bioma + "/" + peca):
		var cena := (load(PASTA + bioma + ".glb") as PackedScene).instantiate()
		for mi in cena.find_children("*", "MeshInstance3D", true, false):
			_malhas[bioma + "/" + str(mi.name)] = (mi as MeshInstance3D).mesh
		cena.free()
	return _malhas.get(bioma + "/" + peca)


# põe uma peça na fila. `dono` >= 0 guarda onde ela foi parar, para mudar a opacidade depois.
func por(bioma: String, peca: String, t: Transform3D, sombra := true, dono := -1) -> void:
	var s := Vector2i(floori(t.origin.x / SETOR_M + 0.5), floori(t.origin.z / SETOR_M + 0.5))
	var chave := "%s/%s/%d,%d/%s" % [bioma, peca, s.x, s.y, sombra]
	if not _filas.has(chave):
		_filas[chave] = {"bioma": bioma, "peca": peca, "sombra": sombra, "lista": []}
	_filas[chave]["lista"].append([t, dono])


# transforma as filas em MultiMesh
func montar() -> void:
	_halos()
	for f in _filas.values():
		var cheia := malha(f["bioma"], f["peca"])
		var leve := malha(f["bioma"], str(f["peca"]) + "_lod1")
		if cheia == null:
			push_error("Props: %s não existe em %s.glb" % [f["peca"], f["bioma"]])
			continue
		if leve == null:
			leve = cheia
		var perto := _lote(cheia, f["lista"])
		var longe := _lote(leve, f["lista"])
		_no(perto, 0.0, LOD_M, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var liga := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if f["sombra"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_no(longe, LOD_M, 0.0, liga)
		if f["sombra"]:
			_no(longe, 0.0, LOD_M, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		total_instancias += (f["lista"] as Array).size()
	_filas.clear()


func _halos() -> void:
	var lista := []
	for f in _filas.values():
		if f["peca"] == "cristal_g" and HALO.has(f["bioma"]):
			for item in f["lista"]:
				lista.append([(item[0] as Transform3D).origin + Vector3(0, 1.3, 0), HALO[f["bioma"]]])
	if lista.is_empty():
		return
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quadro
	mm.instance_count = lista.size()
	for k in range(lista.size()):
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * HALO_RAIO_M), lista[k][0]))
		mm.set_instance_color(k, lista[k][1])
	var no := MultiMeshInstance3D.new()
	no.name = "HaloCristais"
	no.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/halo_cristal.gdshader")
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	total_malhas += 1


func _lote(m: Mesh, lista: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true   # sem isto o renderizador de compatibilidade zera a cor do vértice
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = lista.size()
	for k in range(lista.size()):
		mm.set_instance_transform(k, lista[k][0])
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, Color(0, 0, 0, 1))
		var dono: int = lista[k][1]
		if dono >= 0:
			if not _onde.has(dono):
				_onde[dono] = []
			_onde[dono].append([mm, k])
	return mm


func _no(mm: MultiMesh, de: float, ate: float, sombra: int) -> void:
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = material
	no.cast_shadow = sombra
	no.visibility_range_begin = de
	no.visibility_range_end = ate
	add_child(no)
	total_malhas += 1


func opacidade(dono: int, alfa: float) -> void:
	for par in _onde.get(dono, []):
		(par[0] as MultiMesh).set_instance_custom_data(par[1], Color(0, 0, 0, alfa))


# ------------------------------------------------------------------ decoração (sem colisão)
# tufos e enfeites rasteiros do bioma, mais densos perto das peças e fora das trilhas
func decorar(ocupado: Array, trilha: Image, densidade: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1050
	var canteiro := FastNoiseLite.new()
	canteiro.seed = 24
	canteiro.frequency = 0.09
	var lado: float = _mapa.larg * 0.5 - 1.0
	for k in range(int(densidade * _mapa.larg * _mapa.prof)):
		var p := Vector2(rng.randf_range(-lado, lado), rng.randf_range(-lado, lado))
		var sorte := rng.randf()
		var giro := rng.randf() * TAU
		var tam := rng.randf_range(0.75, 1.3)
		var c: String = _mapa.celula(p.x, p.y)
		if c in [" ", "~", "="] or p.length() < 9.5:
			continue
		var px := trilha.get_pixel(int((p.x / _mapa.larg + 0.5) * (trilha.get_width() - 1)), int((p.y / _mapa.prof + 0.5) * (trilha.get_height() - 1)))
		if px.r > 0.25:
			continue
		var perto := 99.0
		for r: Rect2 in ocupado:
			var q := p.clamp(r.position, r.end)
			perto = minf(perto, q.distance_to(p))
		# colado na peça sempre entra; em chão aberto só um em cada cinco
		if perto < 0.35 or sorte > (0.95 if perto < 1.6 else 0.2):
			continue
		var bioma := bioma_em(p.x, p.y)
		# o mato nasce em grupos: canteiros cheios e clareiras limpas, em vez de salpicado por igual
		if perto >= 1.0 and canteiro.get_noise_2d(p.x, p.y) < 0.12:
			continue
		var peca := "enfeite" if rng.randf() < 0.16 else "tufo"
		por(bioma, peca, _pose(Vector3(p.x, _mapa.altura(p.x, p.y), p.y), giro, Vector3.ONE * tam), false)


# pedras que escondem a borda reta das células: costa (grandes, descendo no vazio) e beiradas do platô
func costa_e_beiradas(costa: Array, beiras: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1051
	for c in costa:
		var p: Vector2 = c[0]
		var n: Vector2 = c[1]
		var t := Vector2(-n.y, n.x)
		var bioma := bioma_em(p.x - n.x * 2.0, p.y - n.y * 2.0)
		# no sul as pedras são baixas: ficam entre a câmera e o herói
		var alto := 0.55 if n.y > 0.5 else 1.0
		var q := p + n * rng.randf_range(0.1, 0.5) + t * rng.randf_range(-0.4, 0.4)
		por(bioma, "rocha_p" if rng.randf() < 0.55 else "rocha_m",
			_pose(Vector3(q.x, -0.35, q.y), rng.randf() * TAU, Vector3(0.8, rng.randf_range(0.6, 1.0) * alto, 0.8) * rng.randf_range(0.7, 1.05)), true)
		if rng.randf() < 0.6:
			q = p + n * rng.randf_range(0.9, 1.6) + t * rng.randf_range(-0.7, 0.7)
			por(bioma, "rocha_g", _pose(Vector3(q.x, rng.randf_range(-3.4, -2.4), q.y), rng.randf() * TAU,
				Vector3(0.8, 0.95 * alto, 0.9) * rng.randf_range(0.8, 1.15)), false)
		if rng.randf() < 0.5:
			q = p + n * rng.randf_range(0.4, 1.3) + t * rng.randf_range(-0.7, 0.7)
			por(bioma, "rocha_g", _pose(Vector3(q.x, rng.randf_range(-8.0, -5.5), q.y), rng.randf() * TAU,
				Vector3(0.95, 1.4, 0.95) * rng.randf_range(0.9, 1.3)), false)
	for r: Rect2 in beiras:
		var em_pe := r.size.y > r.size.x
		var comp := maxf(r.size.x, r.size.y)
		var meio := r.get_center()
		var k := -comp * 0.5 + 0.4
		while k < comp * 0.5 - 0.1:
			var p := meio + (Vector2(0, k) if em_pe else Vector2(k, 0))
			var baixo := minf(_mapa.altura(p.x - 0.4, p.y), _mapa.altura(p.x + 0.4, p.y))
			baixo = minf(baixo, minf(_mapa.altura(p.x, p.y - 0.4), _mapa.altura(p.x, p.y + 0.4)))
			var topo := maxf(_mapa.altura(p.x - 0.4, p.y), _mapa.altura(p.x + 0.4, p.y))
			topo = maxf(topo, maxf(_mapa.altura(p.x, p.y - 0.4), _mapa.altura(p.x, p.y + 0.4)))
			# a pedra cobre o degrau e passa só um dedo do topo: quem está embaixo lê o paredão
			var alt := (topo - baixo + rng.randf_range(0.05, 0.35)) / 0.96
			por(bioma_em(p.x, p.y), "rocha_p", _pose(Vector3(p.x, baixo - 0.05, p.y),
				(PI * 0.5 if em_pe else 0.0) + rng.randf_range(-0.25, 0.25) + (PI if rng.randf() < 0.5 else 0.0),
				Vector3(rng.randf_range(0.6, 0.85), alt, rng.randf_range(0.6, 0.8))), true)
			k += rng.randf_range(0.7, 0.95)


# ilhas flutuantes ao longe: [x, y, z, raio]
func ilhas(lista: Array) -> void:
	for il in lista:
		var p := Vector3(float(il[0]), float(il[1]), float(il[2]))
		var b: String = ("jardim" if p.x < 0 else "gelo") if p.z < 0 else ("deserto" if p.x < 0 else "lava")
		por(b, "ilhota", _pose(p, p.x * 0.7 + p.z, Vector3.ONE * float(il[3])), false)


static func _pose(p: Vector3, giro: float, escala: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro) * Basis.from_scale(escala), p)
