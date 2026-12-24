extends "res://arena3d/mapa_modular.gd"

# ILHAS PARTIDAS — mapa do modo Disputa das Runas (5 x 5).
# Sete ilhas flutuantes num arco só: base, runa, runa do centro, runa, base. As três runas ficam numa linha
# reta, cada uma no meio de uma praça aberta onde cabe a luta inteira, ligadas por pontes largas. Cada base sai
# direto na praça mais perto ou, pelo lado, por um mirante redondo com buff. Os dois lados são espelhados.
#
#   data/mapas3d/ilhas_runas.json ......... contornos, pontes, runas, bases e peças (só metade; a outra é o espelho)
#   ferramentas/mapa/pintar_runas.py ...... pinta o chão e o minimapa a partir do mesmo arquivo
#   arena3d/runas_3d.gd ................... pedras de runa e santuários (mudam de cor com a partida)
#
# O contorno das ilhas é curvo. A colisão da simulação só aceita retângulo alinhado, então o vazio vira
# faixas de 0,75 m (celula_colisao_m). O vazio para o corpo, mas o tiro passa por cima.

const LAYOUT := "res://data/mapas3d/ilhas_runas.json"
const PASTA_RUNAS := "res://assets/arena3d/runas/"
const PARTES_CURVA := 8          # pontos por trecho da curva (igual a pintar_runas.py)

const BIOMA_DO_TIPO := {"jardim": "jardim", "ruina": "deserto", "gelo": "gelo", "lava": "lava"}

var ilhas_m: Array = []          # {id, tipo, pontos: PackedVector2Array, caixa: Rect2, fundura}
var pontes: Array = []           # {r: Rect2, eixo: "x" ou "z"}
var runas_m: Array = []          # Vector2 de cada runa, a do centro primeiro
var bases_m: Array = []          # Vector2 do santuário de cada time
var nascer_m: Array = []         # [time][vaga] -> Vector2


func _init() -> void:
	super(LAYOUT, KIT_PADRAO)


# ------------------------------------------------------------------ dados (sem desenho)
func _montar_dados() -> void:
	n_col = int(layout["celulas"][0])
	n_lin = int(layout["celulas"][1])
	larg = n_col * CELULA
	prof = n_lin * CELULA
	for il in layout.get("metade_ilhas", []):
		var c := contorno(il)
		_guardar_ilha(il, c)
		_guardar_ilha(il, _espelhado(c))
	for il in layout.get("ilhas_centrais", []):
		_guardar_ilha(il, contorno(il))
	for p in layout.get("metade_pontes", []):
		for s in [1.0, -1.0]:
			var tam := Vector2(float(p[2]), float(p[3]))
			pontes.append({"r": Rect2(Vector2(float(p[0]) * s, float(p[1])) - tam * 0.5, tam), "eixo": str(p[4])})
	for r in layout.get("runas", []):
		runas_m.append(Vector2(float(r[0]), float(r[1])))
	for b in layout.get("bases", []):
		bases_m.append(Vector2(float(b[0]), float(b[1])))
	nascer_m = [[], []]
	for v in layout.get("metade_nascer", []):
		nascer_m[0].append(Vector2(float(v[0]), float(v[1])))
		nascer_m[1].append(Vector2(-float(v[0]), float(v[1])))
	# metade das peças e dos buffs: a outra metade é a cópia no espelho
	var pecas: Array = []
	for p in layout.get("metade_pecas", []):
		pecas.append(p)
		pecas.append([p[0], -float(p[1]), float(p[2]), posmod(-int(p[3]), 360)])
	layout["pecas"] = pecas
	pontos_loot = []
	for l in layout.get("metade_loot", []):
		pontos_loot.append(l)
		pontos_loot.append([-float(l[0]), float(l[1])])
	pontos_spawn = []
	for time in nascer_m:
		for v: Vector2 in time:
			pontos_spawn.append([v.x, v.y])
	terreno = PackedStringArray()
	for j in range(n_lin):
		var linha := ""
		for i in range(n_col):
			var c := centro_celula(i, j)
			linha += celula(c.x, c.y)
		terreno.append(linha)
	relevo = Relevo.new([], {}, n_col, n_lin, CELULA)
	for r: Rect2 in _vazio_em_retangulos():
		var c := r.get_center()
		solidos.append([c.x, c.y, r.size.x, r.size.y, 0.4, "vazio"])
	_montar_pecas()


func _guardar_ilha(il: Dictionary, pontos: PackedVector2Array) -> void:
	var caixa := Rect2(pontos[0], Vector2.ZERO)
	for p in pontos:
		caixa = caixa.expand(p)
	ilhas_m.append({"id": str(il["id"]), "tipo": str(il["tipo"]), "pontos": pontos, "caixa": caixa,
		"fundura": float(il.get("fundura_m", 9.0))})


static func _espelhado(pontos: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pontos:
		out.append(Vector2(-p.x, p.y))
	return out


# contorno fechado da ilha: círculo, polígono reto ou curva que passa por todos os pontos
static func contorno(il: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if il.has("circulo"):
		var c: Array = il["circulo"]
		for i in range(48):
			out.append(Vector2(float(c[0]), float(c[1])) + Vector2.from_angle(TAU * i / 48.0) * float(c[2]))
		return out
	var p: Array = il["pontos"].map(func(q): return Vector2(float(q[0]), float(q[1])))
	if not bool(il.get("suave", false)):
		return PackedVector2Array(p)
	var n := p.size()
	for i in range(n):
		for k in range(PARTES_CURVA):
			out.append((p[i] as Vector2).cubic_interpolate(p[(i + 1) % n], p[posmod(i - 1, n)], p[(i + 2) % n], float(k) / PARTES_CURVA))
	return out


# "g" grama, "r" pedra, "=" ponte, " " vazio (a mesma ideia das letras do mapa modular)
func celula(x: float, z: float) -> String:
	var q := Vector2(x, z)
	for il in ilhas_m:
		if (il["caixa"] as Rect2).has_point(q) and Geometry2D.is_point_in_polygon(q, il["pontos"]):
			return "g" if il["tipo"] == "jardim" else "r"
	for p in pontes:
		if (p["r"] as Rect2).has_point(q):
			return "="
	return " "


func anda(c: String) -> bool:
	return c != " "


# grama nas bases, ruína do deserto nas praças de runa, lava no centro e gelo nos mirantes (arena3d/props_biomas.gd)
func bioma_do_ponto(x: float, z: float) -> String:
	var perto := "deserto"
	var melhor := INF
	for il in ilhas_m:
		var r: Rect2 = il["caixa"]
		var q := Vector2(x, z)
		if r.grow(1.0).has_point(q) and Geometry2D.is_point_in_polygon(q, il["pontos"]):
			return BIOMA_DO_TIPO[il["tipo"]]
		var d := q.distance_to(q.clamp(r.position, r.end))
		if d < melhor:
			melhor = d
			perto = BIOMA_DO_TIPO[il["tipo"]]
	return perto


# Vazio em poucos retângulos: pega sempre o maior que cabe a partir da primeira célula livre. O que
# encosta na borda do mapa cresce para fora, para ninguém ser empurrado para longe das ilhas.
func _vazio_em_retangulos() -> Array:
	var lado := float(layout.get("celula_colisao_m", 0.75))
	var nx := int(round(larg / lado))
	var nz := int(round(prof / lado))
	var livre := PackedByteArray()
	livre.resize(nx * nz)
	for j in range(nz):
		for i in range(nx):
			livre[j * nx + i] = 1 if celula(-larg * 0.5 + (i + 0.5) * lado, -prof * 0.5 + (j + 0.5) * lado) == " " else 0
	var saida: Array = []
	for j in range(nz):
		for i in range(nx):
			if livre[j * nx + i] == 0:
				continue
			var melhor := Vector2i.ZERO
			var largura := nx - i
			for h in range(1, nz - j + 1):
				var k := 0
				while k < largura and livre[(j + h - 1) * nx + i + k] == 1:
					k += 1
				if k == 0:
					break
				largura = k
				if largura * h > melhor.x * melhor.y:
					melhor = Vector2i(largura, h)
			for b in range(melhor.y):
				for a in range(melhor.x):
					livre[(j + b) * nx + i + a] = 0
			var r := Rect2(-larg * 0.5 + i * lado, -prof * 0.5 + j * lado, melhor.x * lado, melhor.y * lado)
			saida.append(r.grow_individual(14.0 if i == 0 else 0.0, 14.0 if j == 0 else 0.0,
				14.0 if i + melhor.x == nx else 0.0, 14.0 if j + melhor.y == nz else 0.0))
	return saida


# o tiro passa por cima do vazio entre as ilhas: só peça média ou alta para o tiro
func retangulos_tiro(ppm: float, centro: Vector2) -> Array:
	var todos := solidos
	solidos = todos.filter(func(s): return str(s[5]) != "vazio")
	var out := super(ppm, centro)
	solidos = todos
	return out


func minimapa() -> Texture2D:
	return load(PASTA_RUNAS + "minimapa.png")


# ------------------------------------------------------------------ construção (desenho)
func construir() -> void:
	_ambiente()
	_tan_camera = tan(deg_to_rad(_inclinacao_camera()))
	_chao()
	for p in pontes:
		_ponte(p["r"], p["eixo"] == "x")
	props_biomas = PropsBiomas.new()
	props_biomas.name = "PropsBiomas"
	add_child(props_biomas)
	props_biomas.preparar(self)
	for i in range(instancias.size()):
		_peca_de_bioma(i)
	_costa()
	_tufos()
	props_biomas.ilhas(layout.get("cenario", {}).get("ilhas", []))
	props_biomas.montar()
	custo_malhas += props_biomas.total_malhas
	for c in runas_m:
		_circulo_no_chao(c, 1.0, true)
	for il in ilhas_m:
		if il["id"] == "mirante":
			_circulo_no_chao((il["caixa"] as Rect2).get_center(), 1.0)


# Embaixo das ilhas fica o mesmo vale do mapa normal, visto do alto e com a mesma névoa (mapa_modular.gd),
# e por cima dele nuvens de desenho em 3D: três tons chapados, como as árvores e pedras do jogo.
func _nuvens_e_poeira() -> void:
	super()
	for nome in ["VeuNevoaCeu1", "VeuNevoaCeu2"]:   # só a névoa mais funda: as de cima lavariam a rocha das ilhas
		var veu := get_node_or_null(nome)
		if veu != null:
			veu.free()
	for filho in get_children():
		if filho is WorldEnvironment and filho.environment != null:
			filho.environment.ambient_light_energy = 0.40
	var rng := RandomNumberGenerator.new()
	rng.seed = 811
	var puffs: Array = []        # [posição, tamanho, cor]
	for c in range(46):
		var centro := Vector3(rng.randf_range(-95.0, 95.0), rng.randf_range(-27.0, -17.0), rng.randf_range(-75.0, 62.0))
		var grande := rng.randf_range(0.7, 1.5)
		var cor := Color(clampf((-17.0 - centro.y) / 10.0, 0.0, 1.0) * 0.45, rng.randf(), 0.0)
		var n := rng.randi_range(6, 9)
		for i in range(n):
			var k := (float(i) + 0.5) / n * 2.0 - 1.0       # fila comprida: gorda no meio, fina nas pontas
			var r := grande * (1.9 + 2.6 * (1.0 - k * k)) * rng.randf_range(0.8, 1.15)
			puffs.append([centro + Vector3(k * grande * 9.0, 0.25 * r, rng.randf_range(-2.4, 2.4) * grande), Vector3(r, r * 0.62, r * 0.86), cor])
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 20
	bola.rings = 10
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bola
	mm.instance_count = puffs.size()
	for i in range(puffs.size()):
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(puffs[i][1]), puffs[i][0]))
		mm.set_instance_color(i, puffs[i][2])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/nuvem_runas.gdshader")
	var mi := MultiMeshInstance3D.new()
	mi.name = "Nuvens"
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	custo_malhas += 1


# Todas as ilhas numa malha só: o tampo reto e o penhasco que afina até a ponta de baixo.
func _chao() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/piso_runas.gdshader")
	mat.set_shader_parameter("grama", load(PropsBiomas.PASTA + "piso_jardim.png"))
	mat.set_shader_parameter("ruina", load(PropsBiomas.PASTA + "piso_deserto.png"))
	mat.set_shader_parameter("gelo", load(PropsBiomas.PASTA + "piso_gelo.png"))
	mat.set_shader_parameter("lava", load(PropsBiomas.PASTA + "piso_lava.png"))
	mat.set_shader_parameter("pedra", load(PropsBiomas.PASTA + "piso_caminho.png"))
	mat.set_shader_parameter("pintura", load(PASTA_RUNAS + "pintura_runas.png"))
	mat.set_shader_parameter("tamanho_m", Vector2(larg, prof))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for il in ilhas_m:
		_malha_da_ilha(st, il)
	st.generate_normals()
	var chao := MeshInstance3D.new()
	chao.name = "Chao"
	chao.mesh = st.commit()
	chao.material_override = mat
	add_child(chao)
	custo_malhas += 1


func _malha_da_ilha(st: SurfaceTool, il: Dictionary) -> void:
	var pts: PackedVector2Array = il["pontos"]
	if Geometry2D.is_polygon_clockwise(pts):
		pts = pts.duplicate()
		pts.reverse()
	var pedra := 0.0 if il["tipo"] == "jardim" else 1.0
	var terra: float = {"gelo": 0.5, "lava": 1.0}.get(il["tipo"], 0.0)
	st.set_color(Color(0, pedra, terra))
	var tri := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tri.size(), 3):
		var a: Vector2 = pts[tri[k]]
		var b: Vector2 = pts[tri[k + 1]]
		var c: Vector2 = pts[tri[k + 2]]
		if (b - a).cross(c - a) < 0.0:   # visto de cima, no sentido do relógio
			var troca := b
			b = c
			c = troca
		for p: Vector2 in [a, b, c]:
			st.add_vertex(Vector3(p.x, 0, p.y))
	# penhasco: anéis descendo, cada um mais para dentro e com reentrâncias
	st.set_color(Color(1, pedra, terra))
	var meio: Vector2 = (il["caixa"] as Rect2).get_center()
	var fundo := float(il["fundura"])
	var aneis := [[0.0, 0.0, 0.0], [0.10, 0.0, -0.45], [0.0, 0.02, -1.3], [-0.25, 0.09, -0.24 * fundo], [-0.4, 0.26, -0.45 * fundo],
		[-0.5, 0.52, -0.70 * fundo], [-0.5, 0.86, -fundo]]
	var n := pts.size()
	var antes: Array[Vector3] = []
	for k in range(aneis.size()):
		var anel: Array[Vector3] = []
		for i in range(n):
			var p := pts[i]
			var fora := (pts[(i + 1) % n] - pts[posmod(i - 1, n)]).orthogonal().normalized()
			var ruga := (_hash2(i / 2, k, 91) - 0.5) * (0.0 if k < 2 else 1.0)
			var q := p.lerp(meio, float(aneis[k][1]) + ruga * 0.05) + fora * (float(aneis[k][0]) + ruga * 0.7)
			anel.append(Vector3(q.x, float(aneis[k][2]) * (1.0 + ruga * (0.0 if k < 3 else 0.35)), q.y))
		if k > 0:
			for i in range(n):
				var o := (i + 1) % n
				for v in [antes[i], anel[i], antes[o], antes[o], anel[i], anel[o]]:
					st.add_vertex(v)
		antes = anel


# Ponte de tábuas com guarda de pedra dos dois lados: o desenho cobre exatamente onde dá para andar.
func _ponte(r: Rect2, leste_oeste: bool) -> void:
	var comp := r.size.x if leste_oeste else r.size.y
	var larg_p := r.size.y if leste_oeste else r.size.x
	var raiz := Node3D.new()
	raiz.position = Vector3(r.get_center().x, 0, r.get_center().y)
	raiz.rotation.y = 0.0 if leste_oeste else PI * 0.5
	add_child(raiz)
	var n := int(comp / 0.62)
	var passo := comp / n
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var tabua := BoxMesh.new()
	tabua.size = Vector3(passo * 0.9, 0.22, larg_p - 0.25)
	mm.mesh = tabua
	mm.instance_count = n
	for i in range(n):
		var h := _hash2(i, int(raiz.position.x), 17)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, (h - 0.5) * 0.05), Vector3(-comp * 0.5 + (i + 0.5) * passo, -0.10 + h * 0.03, 0)))
		mm.set_instance_color(i, Color(0.86, 0.70, 0.54).darkened(h * 0.28))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := _mat_textura("carvalho", 0.36, Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	raiz.add_child(mi)
	custo_malhas += 1
	for lado in [-1.0, 1.0]:
		_bloco(raiz, Vector3(comp, 0.34, 0.26), Vector3(0, -0.16, lado * (larg_p * 0.5 - 0.02)), "madeira")
		for k in [-0.5, 0.0, 0.5]:
			var x: float = k * (comp - 1.4)
			_bloco(raiz, Vector3(0.38, 0.95, 0.38), Vector3(x, 0.30, lado * (larg_p * 0.5 + 0.12)), "arenito")
			_bloco(raiz, Vector3(0.50, 0.12, 0.50), Vector3(x, 0.82, lado * (larg_p * 0.5 + 0.12)), "bronze")
		_bloco(raiz, Vector3(comp - 1.4, 0.10, 0.10), Vector3(0, 0.55, lado * (larg_p * 0.5 + 0.12)), "madeira")


func _bloco(pai: Node3D, tam: Vector3, pos: Vector3, mat: String) -> void:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tam
	mi.mesh = caixa
	mi.material_override = _mat(mat)
	mi.position = pos
	pai.add_child(mi)
	custo_malhas += 1


# Pedras na beirada das ilhas, com vão onde tem ponte: dizem de longe onde o chão acaba.
func _costa() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412
	for il in ilhas_m:
		var pts: PackedVector2Array = il["pontos"]
		var n := pts.size()
		var falta := 0.0
		for i in range(n):
			var a := pts[i]
			var b := pts[(i + 1) % n]
			var fora := (b - a).orthogonal().normalized()
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + fora * 0.1, pts):
				fora = -fora
			var comp := a.distance_to(b)
			while falta < comp:
				var p := a.lerp(b, falta / comp) + fora * 0.35
				falta += rng.randf_range(1.5, 3.2)
				if pontes.any(func(o): return (o["r"] as Rect2).grow(0.9).has_point(p)):
					continue
				var baixa := 0.55 if fora.y > 0.3 else 1.0   # no sul a pedra é baixa: fica entre a câmera e o herói
				props_biomas.por(BIOMA_DO_TIPO[il["tipo"]], "rocha_p" if rng.randf() < 0.7 else "rocha_m",
					PropsBiomas._pose(Vector3(p.x, -0.45, p.y), rng.randf() * TAU,
						Vector3(0.75, rng.randf_range(0.6, 0.95) * baixa, 0.75) * rng.randf_range(0.6, 0.95)), true)
			falta -= comp


func _tufos() -> void:
	var ocupado: Array = []
	for inst in instancias:
		ocupado.append_array(inst["rects"])
	for c: Vector2 in runas_m + bases_m:
		ocupado.append(Rect2(c, Vector2.ZERO))
	var pintura: Image = (load(PASTA_RUNAS + "pintura_runas.png") as Texture2D).get_image()
	if pintura.is_compressed():
		pintura.decompress()
	props_biomas.decorar(ocupado, pintura, 0.55)


# mosaico redondo no meio dos mirantes e em volta das runas; nas runas ele cresce em anéis até a beira da praça
func _circulo_no_chao(centro: Vector2, escala: float, praca := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_anel(st, 0.02, 0.95, 8, 0.05, Color("5d6b7d"))
	_anel(st, 1.00, 1.16, 12, 0.07, Color("d9ad62"))
	_anel(st, 1.22, 2.36, 12, 0.055, Color("8f8a86"), true)
	_anel(st, 2.42, 2.62, 24, 0.07, Color("d9ad62"))
	_anel(st, 2.68, 3.50, 24, 0.045, Color("7b7f8c"))
	if praca:
		_anel(st, 5.60, 5.78, 40, 0.05, Color("d9ad62"))
		_anel(st, 5.84, 6.90, 40, 0.04, Color("8f8a86"), true)
		_anel(st, 6.96, 7.14, 40, 0.05, Color("d9ad62"))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/selo_pintado.gdshader")
	m.set_shader_parameter("laje", load("res://assets/arena3d/laje_pintada.png"))
	m.set_shader_parameter("desgaste", load("res://assets/arena3d/campo_nebulosa.png"))
	mi.material_override = m
	mi.position = Vector3(centro.x, 0, centro.y)
	mi.scale = Vector3(escala, 1.0, escala)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	custo_malhas += 1
