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
var estatuas_m: Array = []       # Vector2 da estátua de cada time
var _mat_selo: ShaderMaterial
var _mat_chao: ShaderMaterial
var nascer_m: Array = []         # [time][vaga] -> Vector2


func _init(caminho := LAYOUT) -> void:
	super(caminho, KIT_PADRAO)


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
	# a estátua de cada time é sólida: o pedestal para corpo e tiro. Ela não tapa a visão,
	# porque atrás dela só tem céu, e a névoa a deixaria apagada
	var e: Array = layout.get("metade_estatua", [])
	if not e.is_empty():
		for s in [1.0, -1.0]:
			var c := Vector2(float(e[0]) * s, float(e[1]))
			estatuas_m.append(c)
			solidos.append([c.x, c.y, float(e[2]), float(e[2]), 6.0, "estatua"])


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


# máscara do chão: o Dojo usa a dele (arena3d/cenario_dojo.gd)
func _pintura() -> String:
	return PASTA_RUNAS + "pintura_runas.png"


func minimapa() -> Texture2D:
	return load(PASTA_RUNAS + "minimapa.png")


# ------------------------------------------------------------------ construção (desenho)
func construir() -> void:
	_ambiente()
	_tan_camera = tan(deg_to_rad(_inclinacao_camera()))
	_chao()
	props_biomas = PropsBiomas.new()
	props_biomas.name = "PropsBiomas"
	add_child(props_biomas)
	props_biomas.preparar(self)
	_carregar_pecas()
	for i in range(pontes.size()):
		_ponte(i)
	for i in range(instancias.size()):
		_peca_de_bioma(i)
	_beirada()
	_tufos()
	props_biomas.montar()
	custo_malhas += props_biomas.total_malhas
	for c in runas_m:
		_circulo_no_chao(c, 7.2)
	for c in bases_m:
		_circulo_no_chao(c, 3.4)
	for il in ilhas_m:
		if il["id"] == "mirante":
			_circulo_no_chao((il["caixa"] as Rect2).get_center(), 3.5)


# Embaixo fica o que a história conta (data/lore.json): o mar de nuvens e as outras Ilhas dos Ascendentes, com
# Pedraluz, os templos e os cristais que seguram tudo no céu. Lugar e tamanho de cada uma em "cenario" no JSON.
# Barato de propósito: um plano opaco e uma malha por ilha, sem luz, sem sombra e sem névoa transparente.
func _nuvens_e_poeira() -> void:
	for filho in get_children():
		if filho is WorldEnvironment and filho.environment != null:
			var env: Environment = filho.environment
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("35588a")
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.67, 0.66, 0.90)
			env.ambient_light_energy = 0.55
			env.fog_light_color = Color(0.32, 0.42, 0.62)
	var cenario: Dictionary = layout.get("cenario", {})
	var mar := PlaneMesh.new()
	mar.size = Vector2(520.0, 420.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/mar_nuvens.gdshader")
	mat.set_shader_parameter("pintura", load(PASTA_RUNAS + "mar_nuvens.png"))
	_fundo("MarDeNuvens", mar, mat, Vector3(0, -float(cenario.get("nuvens_m", 44.0)), -40.0))
	var cena := (load(PASTA_RUNAS + "ilhas_ascendentes.glb") as PackedScene).instantiate()
	var malhas := {}
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		malhas[str(mi.name)] = (mi as MeshInstance3D).mesh
	cena.free()
	var pintada := ShaderMaterial.new()
	pintada.shader = load("res://shaders/ilha_distante.gdshader")
	var girando := pintada.duplicate() as ShaderMaterial
	girando.set_shader_parameter("giro", 0.5)
	for il in cenario.get("ilhas", []):
		# x e z dizem onde a ilha APARECE na tela, no nível do chão; quanto mais funda, mais para o sul ela fica
		var fundo := float(il[3])
		var no := _fundo("Ilha_" + str(il[0]), malhas[il[0]], girando if il[0] == "aros" else pintada,
			Vector3(float(il[1]), -fundo, float(il[2]) - fundo / tan(deg_to_rad(_inclinacao_camera()))))
		no.scale = Vector3.ONE * float(il[4])
		no.rotation_degrees.y = float(il[5])


func _fundo(nome: String, malha: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	custo_malhas += 1
	return mi


# Todas as ilhas numa malha só: o tampo reto, a grama que dobra na beirada e o penhasco em degraus, que afina
# até sumir na névoa.
func _chao() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/piso_runas.gdshader")
	mat.set_shader_parameter("grama", load(PropsBiomas.PASTA + "piso_jardim.png"))
	mat.set_shader_parameter("ruina", load(PropsBiomas.PASTA + "piso_deserto.png"))
	mat.set_shader_parameter("gelo", load(PropsBiomas.PASTA + "piso_gelo.png"))
	mat.set_shader_parameter("lava", load(PropsBiomas.PASTA + "piso_lava.png"))
	mat.set_shader_parameter("pedra", load(PropsBiomas.PASTA + "piso_caminho.png"))
	mat.set_shader_parameter("pintura", load(_pintura()))
	mat.set_shader_parameter("tamanho_m", Vector2(larg, prof))
	_mat_chao = mat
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
	# Da linha por onde se anda para fora: o chão dobra, a pedra desce em blocos e faz dois degraus.
	# vermelho = 0 no chão e 1 na pedra (o shader recorta a grama no meio); fora do contorno ninguém pisa.
	var colunas := _colunas(pts, il)
	var meio: Vector2 = (il["caixa"] as Rect2).get_center()
	var fundo := float(il["fundura"])
	var n := colunas.size()
	var antes: Array[Vector3] = []
	var cor_antes := Color()
	for k in range(11):
		var anel: Array[Vector3] = []
		for i in range(n):
			var c: Dictionary = colunas[i]
			var bloco := _hash2(int(c["bloco"]), k / 2, 91)          # blocos largos: o paredão tem quina e reentrância
			var ruga := _hash2(i, k, 37) - 0.5
			var degrau: float = c["livre"] * (0.35 + 1.25 * _hash2(int(c["bloco"]), 5, 12))
			var medida: Array = [[0.0, 0.0], [0.34, -0.05], [0.72 + ruga * 0.3, -0.30], [0.86 + ruga * 0.35, -0.78],
				[0.62 + bloco * 0.45, -1.9 - bloco * 0.5], [0.95 + degrau, -2.15 - bloco * 0.5], [0.85 + degrau + ruga * 0.3, -3.9 - bloco],
				[1.0 + degrau * 1.5, -4.2 - bloco], [0.6 + degrau * 1.2 + ruga * 0.5, -0.62 * fundo], [0.0, -0.82 * fundo], [0.0, -fundo * 1.05]][k]
			var fora: float = medida[0] if k < 2 else float(medida[0]) * lerpf(0.55, 1.0, c["livre"])
			var q: Vector2 = c["p"] + (c["fora"] as Vector2) * fora
			q = q.lerp(meio, [0, 0, 0, 0, 0, 0, 0, 0, 0.12, 0.45, 0.86][k] + (ruga * 0.08 if k > 8 else 0.0))
			anel.append(Vector3(q.x, float(medida[1]), q.y))
		var cor := Color([0, 0, 0.12, 0.52, 1, 1, 1, 1, 1, 1, 1][k], pedra, terra)
		if k > 0:
			for i in range(n):
				var o := (i + 1) % n
				for v in [[antes[i], cor_antes], [anel[i], cor], [antes[o], cor_antes], [antes[o], cor_antes], [anel[i], cor], [anel[o], cor]]:
					st.set_color(v[1])
					st.add_vertex(v[0])
		antes = anel
		cor_antes = cor


# contorno cortado em passos parecidos: {p, fora, bloco (número do bloco de pedra), livre (0 a 1: espaço até a ilha vizinha)}
func _colunas(pts: PackedVector2Array, il: Dictionary) -> Array:
	var out: Array = []
	var n := pts.size()
	var bloco := 0
	var falta := 2
	for i in range(n):
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var na := (b - pts[posmod(i - 1, n)]).orthogonal().normalized()
		var nb := (pts[(i + 2) % n] - a).orthogonal().normalized()
		var partes := maxi(1, int(round(a.distance_to(b) / 1.1)))
		for k in range(partes):
			var p := a.lerp(b, float(k) / partes)
			out.append({"p": p, "fora": na.lerp(nb, float(k) / partes).normalized(), "bloco": bloco,
				"livre": clampf((_ate_outra_ilha(p, il) - 2.0) / 5.0, 0.0, 1.0)})
			falta -= 1
			if falta <= 0:
				bloco += 1
				falta = 1 + int(_hash2(bloco, 3, 55) * 3.0)
	return out


func _ate_outra_ilha(p: Vector2, il: Dictionary) -> float:
	var d := 99.0
	for outra in ilhas_m:
		if outra == il or p.distance_to(p.clamp((outra["caixa"] as Rect2).position, (outra["caixa"] as Rect2).end)) > d:
			continue
		var q: PackedVector2Array = outra["pontos"]
		for i in range(q.size()):
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, q[i], q[(i + 1) % q.size()])))
	return d


# Véu do fora de visão (arena3d/jogo_base.gd) só em cima das ilhas e pontes, sumindo num palmo depois da beira.
# O céu fica sempre limpo, e a placa de vídeo não gasta o véu onde não tem chão.
func manto_visao(y: float) -> Mesh:
	const PASSO := 1.5
	var nx := int(ceil(larg / PASSO))
	var nz := int(ceil(prof / PASSO))
	var peso := PackedFloat32Array()
	for j in range(nz + 1):
		for i in range(nx + 1):
			var p := Vector2(-larg * 0.5 + i * PASSO, -prof * 0.5 + j * PASSO)
			var chao := anda(celula(p.x, p.y))
			for k in range(8):
				var q := p + Vector2.from_angle(TAU * k / 8.0) * 1.1
				chao = chao or anda(celula(q.x, q.y))
			peso.append(1.0 if chao else 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(nz):
		for i in range(nx):
			var cantos := [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
			if cantos.all(func(c: Vector2i) -> bool: return peso[c.y * (nx + 1) + c.x] == 0.0):
				continue
			for k in [0, 1, 2, 0, 2, 3]:
				var c: Vector2i = cantos[k]
				var p := Vector2(-larg * 0.5 + c.x * PASSO, -prof * 0.5 + c.y * PASSO)
				st.set_color(Color(1, 1, 1, peso[c.y * (nx + 1) + c.x]))
				st.set_uv(Vector2(p.x / larg + 0.5, p.y / prof + 0.5))
				st.add_vertex(Vector3(p.x, y, p.y))
	st.index()
	return st.commit()


# Pontes e o que pende da beirada (ferramentas/blender/pecas_runas.py) entram na mesma fila das pedras e árvores:
# mesmo material, mesma luz, e o que se repete vira um lote só.
func _carregar_pecas() -> void:
	props_biomas.material.set_shader_parameter("some_na_nevoa", true)
	_mat_chao.set_shader_parameter("pinceladas", props_biomas.material.get_shader_parameter("pinceladas"))
	var cena := (load(PASTA_RUNAS + "pecas_runas.glb") as PackedScene).instantiate()
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		var nome := str(mi.name)
		if nome.begins_with("ponte"):
			props_biomas._malhas["runas/" + nome] = mi.mesh
		else:
			var chave := nome.replace("_", "/")
			props_biomas._malhas[chave] = mi.mesh
			props_biomas._malhas[chave + "_lod1"] = mi.mesh
	cena.free()
	# pedra que mora no degrau ou no meio do grupo usa sempre a versão leve: de cima não dá para ver diferença
	for b in PropsBiomas.BIOMAS:
		for peca in ["rocha_p", "rocha_m"]:
			var leve: Mesh = props_biomas.malha(b, peca + "_lod1")
			props_biomas._malhas["%s/%s_leve" % [b, peca]] = leve
			props_biomas._malhas["%s/%s_leve_lod1" % [b, peca]] = leve


# O tabuleiro cobre exatamente onde dá para andar; mourões, corda e as pedras que seguram a ponte ficam de fora.
func _ponte(i: int) -> void:
	var r: Rect2 = pontes[i]["r"]
	var em_x: bool = pontes[i]["eixo"] == "x"
	var c := r.get_center()
	props_biomas.por("runas", "ponte_%d" % (i / 2), PropsBiomas._pose(Vector3(c.x, 0, c.y), 0.0 if em_x else PI * 0.5, Vector3.ONE))
	var anda_x := Vector2(1, 0) if em_x else Vector2(0, 1)
	var lado_z := Vector2(0, 1) if em_x else Vector2(1, 0)
	var comp := r.size.dot(anda_x)
	var larg_p := r.size.dot(lado_z)
	for ponta in [-1.0, 1.0]:
		for lado in [-1.0, 1.0]:
			# do canto para o meio do vão, até achar onde ninguém pisa
			for k in range(8):
				var p: Vector2 = c + anda_x * ponta * (comp * 0.5 + 0.6 - k * 0.3) + lado_z * lado * (larg_p * 0.5 + 1.15)
				if [Vector2.ZERO, Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)].any(func(o): return anda(celula(p.x + o.x, p.y + o.y))):
					continue
				var b := bioma_do_ponto(p.x, p.y)
				var h := _hash2(int(p.x * 3.0), int(p.y * 3.0), 8)
				props_biomas.por(b, "rocha_m", PropsBiomas._pose(Vector3(p.x, -1.0, p.y), h * TAU, Vector3(0.72, 0.78, 0.72)))
				props_biomas.por(b, "rocha_p", PropsBiomas._pose(Vector3(p.x, -0.9, p.y) + Vector3(lado_z.x, 0, lado_z.y) * lado * 0.9, h * 9.0, Vector3(0.8, 0.7, 0.8)))
				break


# Limite natural das ilhas: pedras em grupos, mato, raízes e o que escorre da beirada, com respiro entre eles.
# Árvore e ruína só do lado norte e nos lados, onde não ficam entre a câmera e o herói. Tudo fora de onde se anda.
func _beirada() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412
	for il in ilhas_m:
		var pts: PackedVector2Array = il["pontos"]
		if Geometry2D.is_polygon_clockwise(pts):
			pts = pts.duplicate()
			pts.reverse()
		var b: String = BIOMA_DO_TIPO[il["tipo"]]
		var colunas := _colunas(pts, il)
		var n := colunas.size()
		var grupo := rng.randi_range(1, 3)      # colunas até o próximo grupo de pedras
		var alto := 2                           # colunas até a próxima árvore ou ruína
		for i in range(n):
			var c: Dictionary = colunas[i]
			var p: Vector2 = c["p"]
			var fora: Vector2 = c["fora"]
			if pontes.any(func(o): return (o["r"] as Rect2).grow(1.3).has_point(p)):
				continue
			var sul := fora.y > 0.25
			var giro := atan2(fora.x, fora.y)
			var livre: float = c["livre"]
			grupo -= 1
			alto -= 1
			if alto <= 0 and fora.y < 0.05 and livre > 0.7 and not pontes.any(func(o): return (o["r"] as Rect2).grow(4.2).has_point(p)):
				alto = rng.randi_range(6, 11)
				grupo = maxi(grupo, 2)
				if rng.randf() < 0.62:
					_na_borda(b, "arvore_g", p, fora, 1.7, -0.95, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.72, 1.0))
					_na_borda(b, "arbusto", p, fora, 1.0, -0.3, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.8, 1.1), false)
				else:
					_na_borda(b, ["ruina_alta_4", "coluna", "ruina_baixa_4"][rng.randi() % 3], p, fora, 1.05, rng.randf_range(-0.9, -0.5), giro + rng.randf_range(-0.12, 0.12), Vector3(1, 0.9, 1))
				continue
			if grupo <= 0:
				grupo = rng.randi_range(4, 8)
				var t := fora.orthogonal()
				# a pedra grande sobe do degrau; no sul só o topo aparece acima do chão
				if livre > 0.45:
					var s := rng.randf_range(0.55, 0.85)
					_na_borda(b, "rocha_g", p, fora, 1.55, (0.15 if sul else 0.95) - 3.0 * s, rng.randf() * TAU, Vector3.ONE * s)
				for k in range(rng.randi_range(2, 4)):
					var s := rng.randf_range(0.5, 0.95)
					_na_borda(b, "rocha_m_leve" if rng.randf() < 0.55 else "rocha_p_leve", p + t * rng.randf_range(-2.0, 2.0), fora, rng.randf_range(0.75, 1.3),
						(-0.05 if sul else 0.45) - 1.5 * s, rng.randf() * TAU, Vector3(s, s * 0.95, s), k == 0)
				if livre > 0.45:
					_na_borda(b, "rocha_m_leve", p + t * rng.randf_range(-1.6, 1.6), fora, 2.1, -3.4, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.7, 1.1), false)
				continue
			var sorte := rng.randf()
			if sorte < (0.3 if b == "lava" else 0.62):
				_na_borda(b, "pende", p, fora, 0.12, 0.0, giro + rng.randf_range(-0.15, 0.15), Vector3.ONE * rng.randf_range(0.8, 1.15), false)
			if sorte > 0.92:
				_na_borda(b, "raizes", p, fora, 0.05, 0.0, giro, Vector3.ONE * rng.randf_range(0.95, 1.35), false)
			elif sorte > 0.5 and livre > 0.3:
				_na_borda(b, "arbusto", p, fora, 1.0, -0.55 if sul else -0.3, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.6, 1.05), false)


# para fora da linha por onde se anda; se cair em cima de outra ilha ou de ponte, não entra
func _na_borda(b: String, peca: String, p: Vector2, fora: Vector2, dist: float, y: float, giro: float, escala: Vector3, sombra := true) -> void:
	var q := p + fora * dist
	if dist > 0.5 and (anda(celula(q.x, q.y)) or anda(celula(q.x + fora.x * 0.5, q.y + fora.y * 0.5))):
		return
	if pontes.any(func(o): return (o["r"] as Rect2).grow(0.8).has_point(q)):
		return
	props_biomas.por(b, peca, PropsBiomas._pose(Vector3(q.x, y, q.y), giro, escala), sombra)


func _tufos() -> void:
	var ocupado: Array = []
	for inst in instancias:
		ocupado.append_array(inst["rects"])
	for c: Vector2 in runas_m + bases_m:
		ocupado.append(Rect2(c, Vector2.ZERO))
	for p in pontes:
		ocupado.append(p["r"])
	var pintura: Image = (load(_pintura()) as Texture2D).get_image()
	if pintura.is_compressed():
		pintura.decompress()
	props_biomas.decorar(ocupado, pintura, 0.55)


# praça redonda de pedra, a mesma pintura do centro do mapa normal: em volta das runas, nos mirantes e nas bases
func _circulo_no_chao(centro: Vector2, raio: float) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * raio * 2.0 / 0.955
	if _mat_selo == null:
		_mat_selo = ShaderMaterial.new()
		_mat_selo.shader = load("res://shaders/selo_pintado.gdshader")
		_mat_selo.set_shader_parameter("pintura", load(PropsBiomas.PASTA + "selo_centro.png"))
	_fundo("Praca", plano, _mat_selo, Vector3(centro.x, 0.03, centro.y))
