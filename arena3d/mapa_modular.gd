extends "res://arena3d/mapa_ilha.gd"

# MAPA 3D MODULAR — monta o mapa só com peças de um kit reutilizável, lidas de dados.
#
#   data/mapas3d/kit_modular.json ...... catálogo de peças (tamanho, colisão, visão, fade, desenho)
#   data/mapas3d/arena_definitiva.json . layout: terreno em células de 2 m + lista de peças [id, x, z, rot]
#
# Nada de geometria única aqui: o chão sai do terreno (células), as pontes, guardas, margens
# e o penhasco saem do terreno, e todo o resto é instância de peça do kit. Para mudar o mapa,
# edite o JSON do layout; para mudar uma peça em todas as instâncias, edite o kit.
# A colisão da simulação é sempre retângulo alinhado: por isso a rotação é só de 90 em 90 graus
# e a colisão de cada peça é exatamente o retângulo que ela desenha (sem diferença visual x colisão).
# Herda os materiais, o céu e o vazio em volta da Ilha-Templo (mapa_ilha.gd).

# Texturas opcionais do kit (lista e prompts em arena3d/TEXTURAS.md). Cada uma só entra se o
# arquivo existir em assets/arena3d/; sem ele, o material fica como estava (cor lisa ou procedural).
# material: [arquivo, escala triplanar, tinta, metálico, rugosidade]
const TEX_OPCIONAIS := {
	"lona": ["duna_pintada", 0.6, Color("348a93"), 0.0, 1.0],
	"lona_clara": ["duna_pintada", 0.6, Color("ffdb99"), 0.0, 1.0],
	"degrau": ["laje_pintada", 0.17, Color("acacbe"), 0.0, 0.9],
	"barro": ["telha_ocre", 0.22, Color.WHITE, 0.0, 0.93],
	"telha_forja": ["ardosia", 0.20, Color("9992ac"), 0.08, 0.80],
	"cobre": ["bronze", 0.42, Color("ff9358"), 0.32, 0.55],
	"pedra_musgo": ["laje_pintada", 0.19, Color("8caa75"), 0.0, 0.99],
	"pedra_glacial": ["laje_pintada", 0.16, Color("9ad7f5"), 0.0, 0.62],
	"embasamento_quente": ["laje_pintada", 0.14, Color("85575a"), 0.0, 0.97],
	"embasamento_areia": ["laje_pintada", 0.14, Color("c39d73"), 0.0, 0.97],
	"madeira": ["carvalho", 0.36, Color(1, 1, 1), 0.0, 0.88],
	"bronze": ["bronze", 0.55, Color(1, 1, 1), 0.55, 0.42],
	"basalto": ["basalto", 0.18, Color(1, 1, 1), 0.0, 0.88],
	"moita": ["moita_pintada", 0.285, Color(0.82, 0.86, 0.82), 0.0, 0.95],
	"moita_clara": ["moita_pintada", 0.285, Color(1, 1, 1), 0.0, 0.95],
	"copa_ilha": ["copa_pintada", 0.225, Color(1, 1, 1), 0.0, 0.92],
	"arenito": ["arenito", 0.18, Color(1, 1, 1), 0.0, 0.88],
	"barril": ["barril_pintado", 0.55, Color(1, 1, 1), 0.0, 0.9],
	# lote do Chat (14/12): telhados azuis em todo o mapa; fachada e templo no anel externo;
	# vegetação gelada no quadrante de gelo (NE)
	"telha_ilha": ["ardosia", 0.24, Color(0.79, 0.81, 0.83), 0.0, 0.92],
	"fachada_kit": ["fachada", 0.2, Color(1, 1, 1), 0.0, 0.85],
	"templo_kit": ["templo", 0.2, Color(1, 1, 1), 0.1, 0.7],
	"moita_gelo": ["folhas_geada", 0.31, Color(0.75, 0.94, 1.0), 0.0, 0.6],
	"copa_gelo": ["folhas_geada", 0.21, Color(0.93, 0.99, 1.0), 0.0, 0.6],
	"tronco_kit": ["carvalho", 0.44, Color(0.79, 0.74, 0.71), 0.0, 0.92],
	"comporta": ["ferro", 0.45, Color(1, 1, 1), 0.6, 0.55],        # comportas de ferro rebitado
	"altar_selo": ["cristal", 0.6, Color(1, 1, 1), 0.0, 0.25],     # cristal do Selo Solar
	"tecido_kit": ["tecido", 0.5, Color(1, 1, 1), 0.0, 0.95],       # estandartes do anel externo
	"abismo": ["ceu", 0.03, Color(0.6, 0.64, 0.8), 0.0, 1.0],   # céu lá embaixo: ilhas acima das nuvens
}
# Lote 2: texturas do terreno (células do layout e saia do penhasco). Sem o arquivo, o material
# volta ao de antes (reserva) e a célula mantém a cor do kit; com ele, a célula usa a cor
# "com textura" (quase branca), porque o desenho e a cor já vêm da imagem.
# material: [arquivo, escala triplanar, material de reserva, cor da célula com textura]
const TEX_TERRENO := {
	"lajes_kit": ["praca", 0.125, "marmore_ilha", Color(0.8, 0.77, 0.73)],
	"ronda_kit": ["caminho_pedra", 0.15, "marmore_ilha", Color(0.95, 0.93, 0.88)],   # caminhos e corredores
	"grama_kit": ["grama", 0.25, "copa_ilha", Color(1, 1, 1)],
	"penhasco_kit": ["rocha_penhasco", 0.25, "pedra_mural_escura", Color(1, 1, 1)],
	"agua_kit": ["agua", 0.25, "", Color(1, 1, 1)],
	# quadrantes temáticos (mesma geometria espelhada; só muda o chão e a vegetação):
	# jardim NO = grama, gelo NE, deserto/casario SO = areia, lava SE (chão de rocha com veios)
	"gelo_kit": ["gelo", 0.25, "marmore_ilha", Color(1, 1, 1)],
	"areia_kit": ["areia", 0.25, "marmore_ilha", Color(1, 1, 1)],
	"lava_kit": ["lava", 0.25, "pedra_mural_escura", Color(1, 1, 1)],
	"terra_kit": ["terra", 0.25, "pedra_mural_escura", Color(1, 1, 1)],   # chão de terra (anel externo)
}
const MODO_VIVO := {"lava_kit": 1, "gelo_kit": 2}   # terreno_vivo.gdshader
const KIT_PADRAO := "res://data/mapas3d/kit_modular.json"
const LAYOUT_PADRAO := "res://data/mapas3d/arena_definitiva.json"
var CELULA := 2.0          # metros por célula de terreno (igual ao kit, conferido no teste)

var kit: Dictionary = {}
var layout: Dictionary = {}
var terreno: PackedStringArray = PackedStringArray()
var n_col := 0
var n_lin := 0
var spawns_times: Array = []    # [x, z] dos 2 times (1x1/3x3)
var zona_centro_m := Vector2.ZERO
var instancias: Array = []      # {id, x, z, rot, rects: Array[Rect2], alt}
var custo_malhas := 0           # malhas desenhadas pelo mapa (relatório de desempenho)
var _fade_kit: Array = []       # {nos: Array[GeometryInstance3D], rect: Rect2, alt: float, alfa: float}
var _tan_camera := tan(deg_to_rad(50.0))
var erro := ""                  # texto do problema ao ler os dados (vazio = ok)


func _init(caminho_layout: String = LAYOUT_PADRAO, caminho_kit: String = KIT_PADRAO) -> void:
	kit = _ler_json(caminho_kit)
	layout = _ler_json(caminho_layout)
	if kit.is_empty() or layout.is_empty():
		erro = "faltam os dados do mapa modular (%s, %s)" % [caminho_kit, caminho_layout]
		push_error("Mapa modular: " + erro)
		return
	for linha in layout.get("terreno", []):
		terreno.append(str(linha))
	CELULA = float(layout.get("celula_m", 2.0))
	n_lin = terreno.size()
	n_col = terreno[0].length() if n_lin > 0 else 0
	larg = n_col * CELULA
	prof = n_lin * CELULA
	pontos_spawn = layout.get("spawns_ffa", [])
	pontos_loot = layout.get("loot", [])
	spawns_times = layout.get("spawns_times", [])
	var zc: Array = layout.get("zona_centro_m", [0, 0])
	zona_centro_m = Vector2(float(zc[0]), float(zc[1]))
	props = []
	moitas = []
	solidos = []
	pontes_m = []
	trechos_canal = []
	_montar_dados()


static func _ler_json(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var dados = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	return dados if dados is Dictionary else {}


# ------------------------------------------------------------------ dados (sem desenho)
# caractere do terreno na posição (metros); fora da grade = vazio
func celula(x: float, z: float) -> String:
	var i := floori((x + larg * 0.5) / CELULA)
	var j := floori((z + prof * 0.5) / CELULA)
	if i < 0 or j < 0 or i >= n_col or j >= n_lin:
		return " "
	return terreno[j][i]


func anda(c: String) -> bool:
	var t: Dictionary = kit["terreno"].get(c, {})
	return bool(t.get("anda", false))


func centro_celula(i: int, j: int) -> Vector2:
	return Vector2(-larg * 0.5 + (i + 0.5) * CELULA, -prof * 0.5 + (j + 0.5) * CELULA)


# retângulo local [cx, cz, l, p] girado de 90 em 90 graus (sentido horário visto de cima)
static func girar_rect(r: Array, rot: int) -> Array:
	var cx := float(r[0])
	var cz := float(r[1])
	var l := float(r[2])
	var p := float(r[3])
	match posmod(rot, 360):
		90:
			return [-cz, cx, p, l]
		180:
			return [-cx, -cz, l, p]
		270:
			return [cz, -cx, p, l]
	return [cx, cz, l, p]


# ponto local (x, z) girado igual a girar_rect
static func girar_ponto(x: float, z: float, rot: int) -> Vector2:
	match posmod(rot, 360):
		90:
			return Vector2(-z, x)
		180:
			return Vector2(-x, -z)
		270:
			return Vector2(z, -x)
	return Vector2(x, z)


func _montar_dados() -> void:
	# 1) terreno que não se anda (vazio e água) vira sólido, juntando células em retângulos
	for tipo in [" ", "~"]:
		for r in _retangulos_do_terreno(tipo):
			var rr: Rect2 = r
			var c := rr.get_center()
			if tipo == " ":
				solidos.append([c.x, c.y, rr.size.x, rr.size.y, 0.4, "vazio"])
			else:
				solidos.append([c.x, c.y, rr.size.x, rr.size.y, 0.5, "canal"])
				trechos_canal.append(rr)
	# 2) peças do kit: colisão = retângulos do kit girados
	for p in layout.get("pecas", []):
		var id := str(p[0])
		var peca: Dictionary = kit["pecas"].get(id, {})
		if peca.is_empty():
			erro = "peça desconhecida no layout: %s" % id
			push_error("Mapa modular: " + erro)
			continue
		var x := float(p[1])
		var z := float(p[2])
		var rot := int(p[3])
		var alt := float(peca.get("altura", 0.0))
		var rects: Array = []
		for c in peca.get("colisao", []):
			var g := girar_rect(c, rot)
			var rr := Rect2(x + float(g[0]) - float(g[2]) * 0.5, z + float(g[1]) - float(g[3]) * 0.5,
				float(g[2]), float(g[3]))
			rects.append(rr)
			solidos.append([rr.get_center().x, rr.get_center().y, rr.size.x, rr.size.y, alt, "kit:" + id])
			if alt >= ALTURA_VISAO:
				altos.append(rr)
		if peca.has("moita"):
			var g := girar_rect(peca["moita"], rot)
			moitas.append([x + float(g[0]), z + float(g[1]), float(g[2]), float(g[3])])
		instancias.append({"id": id, "x": x, "z": z, "rot": rot, "rects": rects, "alt": alt})


# junta as células de um tipo em retângulos (faixas por linha, depois funde linhas iguais)
func _retangulos_do_terreno(tipo: String) -> Array:
	var abertos := {}   # "i0,i1" -> Rect2 que ainda pode crescer para baixo
	var saida: Array = []
	for j in range(n_lin):
		var faixas: Array = []
		var i := 0
		while i < n_col:
			if terreno[j][i] == tipo:
				var i0 := i
				while i < n_col and terreno[j][i] == tipo:
					i += 1
				faixas.append(Vector2i(i0, i))
			else:
				i += 1
		var novos := {}
		for f in faixas:
			var chave := "%d,%d" % [f.x, f.y]
			if abertos.has(chave):
				var r: Rect2 = abertos[chave]
				r.size.y += CELULA
				novos[chave] = r
				abertos.erase(chave)
			else:
				novos[chave] = Rect2(-larg * 0.5 + f.x * CELULA, -prof * 0.5 + j * CELULA,
					(f.y - f.x) * CELULA, CELULA)
		for r in abertos.values():
			saida.append(r)
		abertos = novos
	for r in abertos.values():
		saida.append(r)
	return saida


func spawns_de_time() -> Array:
	return spawns_times


# MECÂNICA DO MIRANTE: quem está na área do Mirante enxerga inimigos até raio_m, mesmo atrás
# de parede (vale para o fog e para seen_by, pelo gancho de jogo_base._time_enxerga).
# Números em data/mapas3d/<mapa>.json, bloco mecanicas.mirante (ativo, area, raio_m).
func revela_mirante(de: Vector2, alvo: Vector2) -> bool:
	var mir: Dictionary = layout.get("mecanicas", {}).get("mirante", {})
	if not bool(mir.get("ativo", false)):
		return false
	var a: Array = mir.get("area", [0, 0, 0, 0])
	if not Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3])).has_point(de):
		return false
	return de.distance_to(alvo) <= float(mir.get("raio_m", 0.0))


# ------------------------------------------------------------------ construção (desenho)
# o jogo_base do main monta o mapa com construir_async quando ele existe: sem isto a
# Arena dos Anéis herdaria o da Ilha e montaria a ilha por cima
func construir_async() -> void:
	construir()
	await get_tree().process_frame


func construir() -> void:
	_ambiente()
	_tan_camera = tan(deg_to_rad(_inclinacao_camera()))
	_terreno_visual()
	for inst in instancias:
		_desenhar_peca(inst)
	_troca = {}
	_sombras_contato()
	_detalhes_biomas()
	_falesias()
	# itens 1, 2, 3, 6 e 7: luz, falésias blending, biomas, astrolábio (só desenho)
	cenario_vivo = load("res://arena3d/cenario_vivo.gd").new()
	add_child(cenario_vivo)
	cenario_vivo.montar(self)
	_cenario()


static func _inclinacao_camera() -> float:
	var cam := _ler_json("res://data/camera.json")
	return float(cam.get("inclinacao_graus", 50.0))


# chão, água, pontes, margens e penhasco, tudo a partir das células do terreno.
# Um MultiMesh por tipo de chão: 900 células custam poucas chamadas de desenho.
var piso_pintado: ShaderMaterial
var cenario_vivo  # arena3d/cenario_vivo.gd, itens 1, 2, 3, 6 e 7 (teste/print)


# Os nomes no JSON correspondem aos parâmetros do piso. Nenhum deles rege a navegação.
func _aplicar_biomas() -> void:
	var dados := _ler_json("res://data/mapas3d/biomas_piso.json")
	for grupo in ["paleta", "frentes", "caminhos"]:
		for nome in dados[grupo]:
			var valor = dados[grupo][nome]
			if valor is Array:
				if valor.size() == 3:
					valor = Vector3(valor[0], valor[1], valor[2])
				else:
					valor = Vector2(valor[0], valor[1])
			piso_pintado.set_shader_parameter(nome, valor)


func _terreno_visual() -> void:
	var trilha := Image.create(n_col, n_lin, false, Image.FORMAT_R8)
	for j in range(n_lin):
		for i in range(n_col):
			if terreno[j][i] == ":":
				trilha.set_pixel(i, j, Color.WHITE)
	piso_pintado = ShaderMaterial.new()
	piso_pintado.shader = load("res://shaders/piso_pintado.gdshader")
	piso_pintado.set_shader_parameter("pedra", load("res://assets/arena3d/laje_pintada.png"))
	piso_pintado.set_shader_parameter("capim", load("res://assets/arena3d/relva_pintada.png"))
	piso_pintado.set_shader_parameter("dunas", load("res://assets/arena3d/duna_pintada.png"))
	piso_pintado.set_shader_parameter("terra", load("res://assets/arena3d/terra.png"))
	piso_pintado.set_shader_parameter("trilha", ImageTexture.create_from_image(trilha))
	piso_pintado.set_shader_parameter("tamanho", Vector2(larg, prof))
	piso_pintado.set_shader_parameter("sombra_copas", _mapa_copas())
	piso_pintado.set_shader_parameter("campo", load("res://assets/arena3d/campo_nebulosa.png"))
	_aplicar_biomas()
	piso_pintado.next_pass = _zona_superficie()
	var por_tipo := {}
	for j in range(n_lin):
		for i in range(n_col):
			var c := terreno[j][i]
			if c == " ":
				continue
			var chave := c + "|" + _mat_celula(c, centro_celula(i, j))
			if not por_tipo.has(chave):
				por_tipo[chave] = []
			por_tipo[chave].append(Vector2i(i, j))
	var saia: Array = []
	for chave in por_tipo.keys():
		var c: String = str(chave).get_slice("|", 0)
		var mat_c: String = str(chave).get_slice("|", 1)
		var t: Dictionary = kit["terreno"][c]
		for cel in por_tipo[chave]:
			saia.append(cel)
		if c == "~" or c == "=":
			# água também passa por baixo das pontes
			var ca: Array = kit["terreno"]["~"].get("cor", [0.07, 0.26, 0.38])
			_multimesh(por_tipo[chave], Vector3(CELULA, 0.12, CELULA), -0.55,
				str(kit["terreno"]["~"].get("mat", "agua_kit")), Color(float(ca[0]), float(ca[1]), float(ca[2])), 0.03)
		if c == "~":
			continue
		var cor: Array = t.get("cor", [1, 1, 1])
		var y := -0.06 if c != "=" else -0.04
		_multimesh(por_tipo[chave], Vector3(CELULA, 0.12, CELULA), y, mat_c,
			Color(float(cor[0]), float(cor[1]), float(cor[2])), 0.06)
	# penhasco: saia de rocha sob cada célula (a borda lê como queda); sob a água fica mais baixa
	_multimesh(saia, Vector3(CELULA, 2.6, CELULA), -1.4, "penhasco_kit", Color(0.34, 0.31, 0.33), 0.03)
	# margens de pedra e guardas de ponte: lado de célula que encosta na água
	var margens: Array = []   # [x, z, l, p]
	var guardas: Array = []
	for j in range(n_lin):
		for i in range(n_col):
			var c := terreno[j][i]
			if c == " " or c == "~":
				continue
			var cc := centro_celula(i, j)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var ni: int = i + d.x
				var nj: int = j + d.y
				if ni < 0 or nj < 0 or ni >= n_col or nj >= n_lin or terreno[nj][ni] != "~":
					continue
				# borda da célula na direção da água; a peça fica toda sobre a água
				var borda := cc + Vector2(d) * CELULA * 0.5
				var esp := 0.3
				var centro := borda + Vector2(d) * esp * 0.5
				var tam := Vector2(esp, CELULA) if d.x != 0 else Vector2(CELULA, esp)
				if c == "=":
					guardas.append([centro.x, centro.y, tam.x, tam.y])
				else:
					margens.append([centro.x, centro.y, tam.x, tam.y])
	_margens_de_pedra(margens)
	for g in guardas:
		_caixa_kit(Vector3(g[2], 0.6, g[3]), Vector3(g[0], 0.24, g[1]), "pedra_mural")
		_caixa_kit(Vector3(g[2] + 0.06, 0.08, g[3] + 0.06), Vector3(g[0], 0.58, g[1]), "bronze")
	_selo_solar()
	_patamares()


# Mancha suave embaixo de cada copa, deslocada na direção da luz.
func _mapa_copas() -> ImageTexture:
	var mapa := Image.create(n_col * 8, n_lin * 8, false, Image.FORMAT_R8)
	for inst in instancias:
		if inst.id not in ["arvore", "moita"]:
			continue
		var arvore: bool = inst.id == "arvore"
		var centro := Vector2(inst.x + larg * 0.5, inst.z + prof * 0.5) * 4.0
		centro += Vector2(2.6, 3.4) if arvore else Vector2(0.4, 1.0)
		var raio := 13 if arvore else 8
		for y in range(maxi(0, int(centro.y)-raio), mini(mapa.get_height(), int(centro.y)+raio+1)):
			for x in range(maxi(0, int(centro.x)-raio), mini(mapa.get_width(), int(centro.x)+raio+1)):
				var d := centro.distance_to(Vector2(x + 0.5, y + 0.5))
				var peso := 1.0 - smoothstep(raio * 0.24, raio, d)
				mapa.set_pixel(x, y, Color(maxf(peso, mapa.get_pixel(x,y).r), 0, 0))
	return ImageTexture.create_from_image(mapa)


# Mede até a margem real, inclusive quando o canal passa sob a ponte.
func _distancia_margem(cel: Vector2i, passo: Vector2i) -> float:
	var d := CELULA * 0.5
	var vizinha := cel + passo
	while Rect2i(0, 0, n_col, n_lin).has_point(vizinha) and terreno[vizinha.y][vizinha.x] in ["~", "="]:
		d += CELULA
		vizinha += passo
	return d


func _agua_canal() -> ShaderMaterial:
	if not materiais_vivos.has("agua_kit"):
		var agua := ShaderMaterial.new()
		agua.shader = load("res://shaders/agua_pintada.gdshader")
		agua.set_shader_parameter("leito", load("res://assets/arena3d/laje_pintada.png"))
		agua.set_shader_parameter("ruido", load("res://assets/arena3d/campo_nebulosa.png"))
		agua.next_pass = _zona_superficie()
		materiais_vivos["agua_kit"] = agua
	return materiais_vivos["agua_kit"]


func _multimesh(celulas: Array, tam: Vector3, y: float, mat: String, cor: Color, variacao: float) -> void:
	if celulas.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = mat == "agua_kit"
	var bm := BoxMesh.new()
	bm.size = tam
	mm.mesh = bm
	mm.instance_count = celulas.size()
	if _tem_textura_terreno(mat):
		cor = TEX_TERRENO[mat][3]
	for k in range(celulas.size()):
		var cel: Vector2i = celulas[k]
		var c := centro_celula(cel.x, cel.y)
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(c.x, y - tam.y * 0.5 + 0.06, c.y)))
		if mat == "agua_kit":
			mm.set_instance_custom_data(k, Color(
				_distancia_margem(cel, Vector2i.LEFT), _distancia_margem(cel, Vector2i.UP),
				_distancia_margem(cel, Vector2i.RIGHT), _distancia_margem(cel, Vector2i.DOWN)))
		# variação de tom por célula (determinística) para o chão não ler como grade chapada
		var v := (_hash2(cel.x, cel.y, 7) - 0.5) * variacao
		mm.set_instance_color(k, Color(clampf(cor.r + v, 0, 1), clampf(cor.g + v, 0, 1), clampf(cor.b + v, 0, 1)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat == "agua_kit":
		mi.material_override = _agua_canal()
		add_child(mi)
		custo_malhas += 1
		return
	if mat in ["lajes_kit", "ronda_kit", "marmore_ilha", "grama_kit", "lava_kit", "gelo_kit", "areia_kit"]:
		mi.material_override = piso_pintado
		add_child(mi)
		custo_malhas += 1
		return
	var m := (_mat(mat) as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1, 1, 1)   # a cor vem da célula (kit), a textura dá o desenho
	mi.material_override = m
	add_child(mi)
	custo_malhas += 1


# Uma malha para todos os blocos. O fundo escuro fica visível nas juntas.
# A fileira fica sobre o leito. Nenhuma pedra cria obstáculo na margem.
func _margens_de_pedra(margens: Array) -> void:
	if margens.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 612
	for m in margens:
		var eixo := Vector3.RIGHT if m[2] > m[3] else Vector3.BACK
		var centro := Vector3(m[0], -0.56, m[1])
		var blocos := rng.randi_range(3, 5)
		var passo := CELULA / blocos
		for i in range(blocos):
			var pos := centro + eixo * ((i + 0.5) * passo - CELULA * 0.5)
			var dir := eixo.rotated(Vector3.UP, rng.randf_range(-0.5, 0.5))
			var topo := Color("728380").lerp(Color("ada889"), rng.randf())
			_fragmento(st, pos, dir, passo * rng.randf_range(0.69, 0.95), rng.randf_range(0.56, 0.74), 0.5, Color("34464a"), topo)
	st.generate_normals()
	var margem := MeshInstance3D.new()
	margem.mesh = st.commit()
	var mat := _mat_textura("laje_pintada", 0.26, Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.next_pass = _zona_superficie()
	margem.material_override = mat
	add_child(margem)
	custo_malhas += 1


func _selo_solar() -> void:
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	malha.set_smooth_group(-1)
	_anel(malha, 0.02, 5.87, 1, 0.012, Color("394050"))
	_anel(malha, 0.05, 2.12, 12, 0.05, Color("788294"))
	_anel(malha, 2.16, 2.35, 12, 0.082, Color("dcb577"))
	_anel(malha, 2.39, 3.95, 16, 0.095, Color("8392ad"), true)
	_anel(malha, 4.00, 4.19, 24, 0.088, Color("eac68a"))
	_anel(malha, 4.24, 5.54, 24, 0.075, Color("919cae"))
	_anel(malha, 5.58, 5.84, 32, 0.048, Color("687784"))
	malha.generate_normals()
	var selo := MeshInstance3D.new()
	selo.mesh = malha.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/selo_pintado.gdshader")
	material.set_shader_parameter("laje", piso_pintado.get_shader_parameter("pedra"))
	material.set_shader_parameter("desgaste", piso_pintado.get_shader_parameter("campo"))
	material.next_pass = _zona_superficie()
	selo.material_override = material
	selo.position = Vector3(zona_centro_m.x, 0, zona_centro_m.y)
	add_child(selo)
	custo_malhas += 1
	_cristal_centro()


func _anel(st: SurfaceTool, interno: float, externo: float, blocos: int, altura: float, cor: Color, raios := false) -> void:
	var passos := maxi(6, 144 / blocos)
	var arco := TAU / blocos
	var folga := 0.0 if blocos == 1 else 0.016 / externo
	for bloco in range(blocos):
		var tom := cor.darkened(0.09 * _hash2(bloco, blocos, 51))
		var anterior: Array[Vector3] = []
		for i in range(passos + 1):
			var t := float(i) / passos
			var ang := bloco * arco + lerpf(folga, arco - folga, t)
			var dir := Vector3(cos(ang), 0, sin(ang))
			var ponta := 1.0 - absf(2.0 * t - 1.0)
			var raio := externo - (0.63 * (1.0 - ponta) if raios else 0.0)
			var topo := Vector3.UP * altura
			var linha: Array[Vector3] = [
				dir * interno, dir * (interno + 0.055) + topo,
				dir * (raio - 0.055) + topo, dir * raio]
			if i > 0:
				for j in range(3):
					st.set_color(tom if j == 1 else tom.darkened(0.24))
					for v in [anterior[j], anterior[j+1], linha[j], linha[j], anterior[j+1], linha[j+1]]:
						st.add_vertex(v)
			anterior = linha


func _caixa_kit(tam: Vector3, pos: Vector3, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = _mat(str(_troca.get(mat, mat)))
	mi.position = pos
	add_child(mi)
	custo_malhas += 1
	return mi


# desenha uma instância: cada parte do kit girada em volta do pivô (centro da base)
# Giro de meia volta conserva o retângulo da simulação. Só a altura varia na arena.
func _variar_construcao(raiz: Node3D, id: String, externa := false) -> void:
	if id not in ["casa_grande", "casa_pequena", "torre_mirante"]:
		return
	var x := roundi(raiz.position.x * 2)
	var z := roundi(raiz.position.z * 2)
	var altura := lerpf(0.86, 1.12, _hash2(x, z, 31))
	var base := lerpf(0.86, 1.13, _hash2(x, z, 43)) if externa else 1.0
	raiz.scale *= Vector3(base, altura, base)
	if externa:
		raiz.rotation_degrees.y += lerpf(-13.0, 13.0, _hash2(x, z, 21))
	elif _hash2(x, z, 22) > 0.5 and id != "torre_mirante":
		raiz.rotation_degrees.y += 180.0


# Os acessórios seguem a rotação, a escala e a transparência da casa.
func _fachada(raiz: Node3D, grande: bool, fade: Array) -> void:
	if raiz.position.x > 0:
		var x := 1.72 if grande else 1.08
		var topo := 4.9 if grande else 4.5
		_acessorio(raiz, fade, Vector3(x, topo-0.99, -0.83), Vector3(0.76,1.86,0.76), "basalto")
		for y in [topo-0.44, topo-0.13]:
			_acessorio(raiz, fade, Vector3(x,y,-0.83), Vector3(0.88,0.11,0.88), "cobre")
		_acessorio(raiz, fade, Vector3(x,topo-0.05,-0.83), Vector3(0.55,0.03,0.55), "embasamento_quente")
	else:
		var n := 7 if grande else 5
		for i in range(n):
			var x := (i - (n-1)*0.5) * 0.41
			var tecido := "lona" if i % 2 == 0 else "lona_clara"
			var toldo := _acessorio(raiz, fade, Vector3(x,2.31,2.39), Vector3(0.415,0.09,0.98), tecido)
			toldo.rotation.x = 0.32
			_acessorio(raiz, fade, Vector3(x,2.07,2.84), Vector3(0.413,0.19,0.08), tecido)


func _acessorio(raiz: Node3D, fade: Array, pos: Vector3, tam: Vector3, tipo: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tam
	mi.mesh = caixa
	mi.position = pos
	mi.material_override = _mat(tipo)
	raiz.add_child(mi)
	fade.append(mi)
	custo_malhas += 1
	return mi


func _desenhar_peca(inst: Dictionary) -> void:
	_troca = _troca_tema(float(inst["x"]), float(inst["z"]))
	if inst["id"] in ["casa_pequena", "casa_grande"]:
		_troca["pedra_mural_escura"] = "embasamento_quente" if inst["x"] > 0 else "embasamento_areia"
	if inst["id"] == "arvore":
		_troca["madeira"] = "tronco_kit"
	var peca: Dictionary = kit["pecas"][inst["id"]]
	var raiz := Node3D.new()
	raiz.name = "%s_%d" % [inst["id"], get_child_count()]
	raiz.position = Vector3(float(inst["x"]), 0.0, float(inst["z"]))
	# rotação de 90 em 90 graus em volta de Y; girar_ponto usa o mesmo sentido
	raiz.rotation_degrees.y = -float(inst["rot"])
	_variar_construcao(raiz, inst["id"])
	# classe de altura: estica só o desenho na vertical (marco 4 a 8x o herói);
	# a colisão continua sendo a base do kit, sem mudar rota nem spawn
	raiz.scale.y *= float(peca.get("escala_altura_visual", 1.0))
	add_child(raiz)
	var com_fade: Array = []
	if inst["id"] == "altar_selo":
		pass  # cristal facetado desenhado em _cristal_centro, sem pirâmide em caixa
	elif peca.has("modelo"):
		# peça modelada (GLB do ferramentas/blender/kit_modular.py): uma malha só, materiais
		# trocados pelos do mapa pelo nome; variante escolhida pela posição (sempre a mesma)
		var caminho := str(peca["modelo"])
		var vars: Array = peca.get("variantes", [])
		if not vars.is_empty():
			var k := int(absf(float(inst["x"]) * 7.0 + float(inst["z"]) * 13.0)) % (vars.size() + 1)
			if k > 0:
				caminho = str(vars[k - 1])
		for mi in _instanciar_modelo(caminho, raiz):
			if bool(peca.get("fade_modelo", false)):
				com_fade.append(mi)
	for parte in peca.get("partes", []):
		for no in _parte(parte, raiz):
			if bool(parte.get("fade", false)):
				com_fade.append(no)
	if inst.id in ["casa_grande", "casa_pequena"]:
		_fachada(raiz, inst.id == "casa_grande", com_fade)
	if not com_fade.is_empty():
		var rect := Rect2()
		for k in range(inst["rects"].size()):
			rect = inst["rects"][k] if k == 0 else rect.merge(inst["rects"][k])
		if inst["rects"].is_empty():
			rect = Rect2(float(inst["x"]) - 0.5, float(inst["z"]) - 0.5, 1.0, 1.0)
		var so_dentro := peca.has("moita")
		if so_dentro:
			# moita: fica translúcida só para quem está DENTRO dela (você se vê escondido);
			# o quanto vem de "fade_alfa" da peça em data/mapas3d/kit_modular.json
			var g := girar_rect(peca["moita"], int(inst["rot"]))
			rect = Rect2(float(inst["x"]) + float(g[0]) - float(g[2]) * 0.5, float(inst["z"]) + float(g[1]) - float(g[3]) * 0.5, float(g[2]), float(g[3]))
		var alt_vis := float((peca["tam"] as Array)[1])
		if inst.id in ["casa_grande", "casa_pequena"] and inst.x > 0:
			alt_vis += 0.44
		_fade_kit.append({"nos": com_fade, "rect": rect, "alt": alt_vis * raiz.scale.y, "alfa": 1.0,
			"alfa_min": float(peca.get("fade_alfa", float((kit.get("fade_parede", {}) as Dictionary).get("opacidade", 0.35)))), "so_dentro": so_dentro})


var _cenas := {}


func _instanciar_modelo(caminho: String, raiz: Node3D) -> Array:
	if not _cenas.has(caminho):
		_cenas[caminho] = load(caminho) if ResourceLoader.exists(caminho) else null
	var cena: PackedScene = _cenas[caminho]
	if cena == null:
		push_error("Mapa modular: modelo não encontrado: " + caminho)
		return []
	var no := cena.instantiate()
	raiz.add_child(no)
	var malhas: Array = []
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		pilha.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var orig := mi.mesh.surface_get_material(i)
			var nome := orig.resource_name if orig != null else ""
			if nome != "":
				mi.set_surface_override_material(i, _mat(str(_troca.get(nome, nome))))
		malhas.append(mi)
	custo_malhas += malhas.size()
	return malhas


func _parte(parte: Dictionary, raiz: Node3D) -> Array:
	var forma := str(parte.get("forma", "caixa"))
	var pos_a: Array = parte.get("pos", [0, 0, 0])
	var pos := Vector3(float(pos_a[0]), float(pos_a[1]), float(pos_a[2]))
	var mat := str(parte.get("mat", "pedra_mural"))
	var nos: Array = []
	match forma:
		"caixa":
			var t: Array = parte["tam"]
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(float(t[0]), float(t[1]), float(t[2]))
			mi.mesh = bm
			mi.material_override = _mat(str(_troca.get(mat, mat)))
			mi.position = pos
			raiz.add_child(mi)
			nos.append(mi)
		"cilindro":
			var r: Array = parte["raio"]
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.bottom_radius = float(r[0])
			cm.top_radius = float(r[1])
			cm.height = float(parte["alt"])
			cm.radial_segments = int(parte.get("lados", 10))
			mi.mesh = cm
			mi.material_override = _mat(str(_troca.get(mat, mat)))
			mi.position = pos
			raiz.add_child(mi)
			nos.append(mi)
		"telhado":
			var t: Array = parte["tam"]
			var lx := float(t[0])
			var lz := float(t[1])
			var base_y := float(parte["base_y"])
			var ang := deg_to_rad(30.0)
			var meia := lz * 0.5
			var subida := tan(ang) * meia
			var laje := meia / cos(ang) + 0.4
			for lado in [-1.0, 1.0]:
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(lx + 0.6, 0.18, laje)
				mi.mesh = bm
				mi.material_override = _mat(str(_troca.get(mat, mat)))
				mi.position = Vector3(0, base_y + subida * 0.5, lado * meia * 0.5)
				mi.rotation_degrees.x = lado * 30.0
				raiz.add_child(mi)
				nos.append(mi)
			var cume := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(lx + 0.7, 0.2, 0.34)
			cume.mesh = cb
			cume.material_override = _mat("bronze")
			cume.position = Vector3(0, base_y + subida + 0.05, 0)
			raiz.add_child(cume)
			nos.append(cume)
		"copa":
			var raio := float(parte.get("raio", 1.7))
			for k in range(4):
				var a := k * 1.7
				var mi := MeshInstance3D.new()
				var sm := SphereMesh.new()
				var rr := raio * (0.72 if k == 0 else 0.52)
				sm.radius = rr
				sm.height = rr * 2.0
				sm.radial_segments = 12
				sm.rings = 7
				mi.mesh = sm
				mi.material_override = _mat(str(_troca.get(mat, mat)))
				mi.position = pos + Vector3(cos(a) * raio * 0.42, 0.35 if k == 0 else 0.0, sin(a) * raio * 0.42)
				mi.scale = Vector3(1.12, 0.74, 1.12)
				raiz.add_child(mi)
				nos.append(mi)
		"moita":
			var t: Array = parte["tam"]
			var l := float(t[0])
			var p := float(t[1])
			for k in range(7):
				var a := k * 0.95
				var raio := minf(l, p) * (0.34 + 0.1 * sin(k * 2.7))
				var mi := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = raio
				sm.height = raio * 1.25
				sm.radial_segments = 10
				sm.rings = 5
				mi.mesh = sm
				mi.material_override = _mat("moita_clara" if k % 3 == 0 else "moita")
				mi.position = Vector3(cos(a) * l * 0.26, 0.42 + 0.08 * sin(k * 1.9), sin(a) * p * 0.24)
				mi.scale = Vector3(1.15, 0.78, 1.15)
				raiz.add_child(mi)
				nos.append(mi)
		"chama":
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.22
			cm.height = 0.7
			cm.radial_segments = 8
			mi.mesh = cm
			mi.material_override = _mat("lampada")
			mi.position = pos
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raiz.add_child(mi)
			nos.append(mi)
		"estandarte":
			var mi := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(0.72, 1.4)
			mi.mesh = quad
			mi.material_override = _mat("estandarte_ilha")
			mi.position = pos - Vector3(0, 0.72, 0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raiz.add_child(mi)
			nos.append(mi)
		_:
			push_warning("Mapa modular: forma desconhecida '%s'" % forma)
	custo_malhas += nos.size()
	return nos


# materiais próprios do kit (o resto vem da Ilha)
func _mat(kind: String) -> StandardMaterial3D:
	if TEX_TERRENO.has(kind) and not _mats.has(kind):
		var tt: Array = TEX_TERRENO[kind]
		if _tem_textura_terreno(kind):
			var mt := _mat_textura(tt[0], tt[1], Color(1, 1, 1))
			mt.next_pass = _zona_superficie()
			if MODO_VIVO.has(kind):
				# ambiência: passe somado (água, lava, gelo) antes da cor da zona
				var vivo := ShaderMaterial.new()
				vivo.shader = load("res://shaders/terreno_vivo.gdshader")
				vivo.set_shader_parameter("tex", load("res://assets/arena3d/%s.png" % tt[0]))
				vivo.set_shader_parameter("escala", float(tt[1]))
				vivo.set_shader_parameter("modo", int(MODO_VIVO[kind]))
				vivo.next_pass = _zona_superficie()
				mt.next_pass = vivo
				materiais_vivos[kind] = vivo
			_mats[kind] = mt
		elif tt[2] != "":
			return super._mat(tt[2])   # sem o arquivo: material de antes
	if kind == "agua_kit" and not _mats.has(kind):
		# água de canal legível de cima: azul-esverdeado médio, contraste claro com a pedra
		# e com o abismo (que é quase preto); brilho baixo para não virar cor de interface
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.06, 0.24, 0.36)
		m.roughness = 0.85
		m.metallic = 0.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.emission_enabled = true
		m.emission = Color(0.05, 0.16, 0.22)
		m.next_pass = _zona_superficie()
		_mats[kind] = m
	if TEX_OPCIONAIS.has(kind):
		# cache próprio ("tex_<material>"): o material liso de reserva (ex.: copa_ilha da grama
		# sem textura) não pode tapar a versão com textura
		var ck := "tex_" + kind
		var t: Array = TEX_OPCIONAIS[kind]
		if not _mats.has(ck) and ResourceLoader.exists("res://assets/arena3d/%s.png" % t[0]):
			var mm := _mat_textura(t[0], t[1], t[2])
			if kind in ["telha_ilha", "madeira", "barro", "telha_forja"]:
				mm.uv1_world_triplanar = false
			mm.metallic = t[3]
			mm.roughness = t[4]
			if kind in ["moita", "moita_clara", "copa_ilha", "moita_gelo", "copa_gelo"]:
				# mesma paleta pintada da vegetacao nova, blocos maiores (data)
				var pal := _paleta_vegetacao()
				var tinta := {"moita": "moita_tinta", "moita_clara": "moita_clara_tinta",
					"copa_ilha": "copa_tinta", "moita_gelo": "gelo_base", "copa_gelo": "gelo_luz"}
				mm.albedo_color = Color(str(pal.get(tinta[kind], "ffffff")))
				var escala := float(pal.get("escala_copa" if kind.begins_with("copa") else "escala_moita", 0.16))
				mm.uv1_scale = Vector3(escala, escala, escala)
				mm.roughness = 0.95
				mm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mm.next_pass = _zona_superficie()
			if kind in ["telha_ilha", "madeira", "barro", "telha_forja"]:
				var borda := ShaderMaterial.new()
				borda.shader = load("res://shaders/contorno_construcao.gdshader")
				borda.next_pass = mm.next_pass
				mm.next_pass = borda
			_mats[ck] = mm
		if _mats.has(ck):
			return _mats[ck]
	var mat := super._mat(kind)
	if kind in ["moita", "moita_clara", "copa_ilha", "moita_gelo", "copa_gelo"] and mat is StandardMaterial3D:
		# vegetacao do kit na mesma paleta pintada da vegetacao nova (data)
		var pal := _paleta_vegetacao()
		var tinta := {"moita": "moita_tinta", "moita_clara": "moita_clara_tinta",
			"copa_ilha": "copa_tinta", "moita_gelo": "gelo_base", "copa_gelo": "gelo_luz"}
		mat.albedo_color = Color(str(pal.get(tinta[kind], "ffffff")))
		var escala := float(pal.get("escala_copa" if kind.begins_with("copa") else "escala_moita", 0.16))
		mat.uv1_scale = Vector3(escala, escala, escala)
		mat.roughness = 0.95
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


# Cidade distante e três planos animados sob a ilha, sem alterar a visão do jogo.
func _nuvens_e_poeira() -> void:
	var cfg := {}
	if FileAccess.file_exists("res://data/ceu_arena.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/ceu_arena.json"))
		if d is Dictionary:
			cfg = d
	var caminho := str(cfg.get("arquivo", "res://assets/arena3d/vale_distante.jpg"))
	var campo := load(str(cfg.get("campo", "res://assets/arena3d/campo_nebulosa.png")))
	if not ResourceLoader.exists(caminho):
		# reserva antiga: abismo e veu de nuvem, se a arte sumir
		_caixa(Vector3(400.0, 0.2, 400.0), Vector3(0.0, -12.0, 0.0), "abismo")
		return
	var mi := MeshInstance3D.new()
	mi.name = "CeuAbaixoArena"
	var plano := PlaneMesh.new()
	plano.size = Vector2(float(cfg.get("tamanho_m", 620.0)), float(cfg.get("profundidade_m", 460.0)))
	mi.mesh = plano
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ceu_abaixo.gdshader")
	mat.set_shader_parameter("arte", load(caminho))
	mat.set_shader_parameter("campo", campo)
	mat.set_shader_parameter("deriva", float(cfg.get("deriva", 0.0016)))
	mat.set_shader_parameter("brilho", float(cfg.get("brilho", 1.0)))
	mat.set_shader_parameter("desvanecer_borda", float(cfg.get("desvanecer_borda", 0.85)))
	var cor: Array = cfg.get("cor_horizonte", [0.98, 0.76, 0.45])
	if cor.size() >= 3:
		mat.set_shader_parameter("cor_horizonte", Color(float(cor[0]), float(cor[1]), float(cor[2])))
	mi.material_override = mat
	mi.rotation_degrees = Vector3.ZERO
	mi.position = Vector3(0.0, float(cfg.get("altura_m", -13.0)), -30.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Luz ambiente fria para separar a ilha do vale.
	for filho in get_children():
		if filho is WorldEnvironment and filho.environment != null:
			filho.environment.background_mode = Environment.BG_COLOR
			filho.environment.background_color = Color(0.07, 0.06, 0.18)
			filho.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			filho.environment.ambient_light_color = Color(0.55, 0.5, 0.85)
			filho.environment.ambient_light_energy = 0.32
			filho.environment.fog_light_color = Color(0.32, 0.26, 0.55)
	# veus de fog em camadas subindo pelas bordas da ilha, parallax ao mexer
	# a camera. Ficam abaixo do chao jogavel, entao nao tampam o combate.
	var veus: Array = cfg.get("veus", [])
	var indice := 0
	for v in veus:
		if not (v is Dictionary):
			continue
		indice += 1
		var veu := MeshInstance3D.new()
		veu.name = "VeuNevoaCeu%d" % indice
		var plano_veu := PlaneMesh.new()
		var tam := float(v.get("tamanho_m", 340.0))
		plano_veu.size = Vector2(tam, tam * 0.78)
		plano_veu.subdivide_width = 80
		plano_veu.subdivide_depth = 64
		veu.mesh = plano_veu
		var nm := ShaderMaterial.new()
		nm.shader = preload("res://shaders/nevoa_celeste.gdshader")
		nm.set_shader_parameter("campo", campo)
		nm.set_shader_parameter("deriva", float(cfg.get("deriva", 0.0022)))
		nm.set_shader_parameter("camada", float(indice))
		nm.set_shader_parameter("densidade", float(v.get("alfa", 0.3)))
		veu.material_override = nm
		veu.position = Vector3(0.0, float(v.get("altura_m", -2.0)), 0.0)
		veu.rotation_degrees = Vector3(0.0, float(indice) * 37.0, 0.0)
		veu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(veu)


# ------------------------------------------------------------------ fade por peça
# A peça some quando tapa o herói visto da câmera (ao sul, inclinada): o herói em z_h fica
# escondido se a face sul da peça (z1) estiver ao sul dele e a peça for alta o bastante:
# z1 - z_h < altura / tan(inclinação).
# Como resolve (leitura BAPBAP): a construção não vira vidro inteiro. O shader
# recorte_parede usa opacidade por distância ao herói (vídeo de parede
# 2I0FyEbu7hE): gradiente largo, perto translúcido com textura legível,
# longe sólido, parede baixa sempre sólida. Números em kit_modular.json.
func atualizar_fade(pos: Vector2, dt: float) -> void:
	super.atualizar_fade(pos, dt)
	var cfg: Dictionary = kit.get("fade_parede", {})
	for f in _fade_kit:
		var recorte := not bool(f.get("so_dentro", false))
		# construção alta: forca 0 sólido, 1 janela de recorte aberta no herói.
		# moita (so_dentro): alfa da peça inteira, como antes.
		var alvo := 1.0 if tapa(f, pos) else 0.0
		if not recorte:
			alvo = float(f.get("alfa_min", 0.35)) if tapa(f, pos) else 1.0
		var atual := float(f.get("forca", 0.0)) if recorte else float(f["alfa"])
		var novo := lerpf(atual, alvo, minf(1.0, dt * float(cfg.get("velocidade", 5.0))))
		if recorte and novo < 0.004:
			novo = 0.0
		if not recorte and novo > 0.985:
			novo = 1.0
		if recorte:
			f["forca"] = novo
		else:
			f["alfa"] = novo
		# aplica sempre que ativo: a janela acompanha o herói andando atrás
		if novo == atual and (not recorte or novo == 0.0):
			continue
		for no in f["nos"]:
			_aplicar_fade(no as MeshInstance3D, f, pos)


func _aplicar_fade(mi: MeshInstance3D, f: Dictionary, pos: Vector2) -> void:
	# guarda os materiais opacos e troca pela versão de recorte/translúcida
	# enquanto a peça tapa o herói; volta aos opacos quando ele sai de trás
	var recorte := not bool(f.get("so_dentro", false))
	var forca := float(f.get("forca", 0.0))
	var alfa := float(f["alfa"])
	var n_sup := mi.mesh.get_surface_count() if mi.mesh != null else 0
	if (recorte and forca <= 0.0) or (not recorte and alfa >= 1.0):
		if mi.has_meta("mat_opaco"):
			var op: Array = mi.get_meta("mat_opaco")
			mi.material_override = op[0]
			for i in range(n_sup):
				mi.set_surface_override_material(i, op[i + 1])
			mi.remove_meta("mat_opaco")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		return
	if not mi.has_meta("mat_opaco"):
		# material efetivo: override do nó, da superfície ou da própria malha
		# (sem isso o telhado do GLB ficava opaco e tapava o herói)
		var op: Array = [mi.material_override]
		for i in range(n_sup):
			var efetivo: Material = mi.get_surface_override_material(i)
			if efetivo == null and mi.mesh != null:
				efetivo = mi.mesh.surface_get_material(i)
			op.append(efetivo)
		mi.set_meta("mat_opaco", op)
		if not mi.has_meta("mat_fade"):
			var tr: Array = []
			for m in op:
				tr.append(_material_recorte(m) if recorte else _copia_transparente(m))
			mi.set_meta("mat_fade", tr)
		var tr2: Array = mi.get_meta("mat_fade")
		mi.material_override = tr2[0]
		for i in range(n_sup):
			mi.set_surface_override_material(i, tr2[i + 1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cfg: Dictionary = kit.get("fade_parede", {})
	for m in mi.get_meta("mat_fade"):
		if m is ShaderMaterial:
			var sh := m as ShaderMaterial
			sh.set_shader_parameter("centro_heroi", pos)
			sh.set_shader_parameter("forca_recorte", forca)
			sh.set_shader_parameter("raio_x", float(cfg.get("raio_x_m", 2.2)))
			sh.set_shader_parameter("raio_z", float(cfg.get("raio_z_m", 4.6)))
			sh.set_shader_parameter("desloca_sul", float(cfg.get("desloca_sul_m", 1.8)))
			sh.set_shader_parameter("altura_corte", float(cfg.get("altura_corte_m", 1.0)))
			sh.set_shader_parameter("opacidade_dentro", float(cfg.get("opacidade_dentro", 0.14)))
			sh.set_shader_parameter("suavidade", float(cfg.get("suavidade_m", cfg.get("suavidade", 0.7))))
			sh.set_shader_parameter("altura_teto", float(cfg.get("altura_teto_m", 2.2)))
			sh.set_shader_parameter("alfa_fade", 1.0 - forca * 0.85)
		elif m is StandardMaterial3D:
			(m as StandardMaterial3D).albedo_color.a = alfa
		var passe: Material = (m as Material).next_pass if m != null else null
		while passe != null:
			if passe is ShaderMaterial:
				var ps := passe as ShaderMaterial
				ps.set_shader_parameter("centro_heroi", pos)
				ps.set_shader_parameter("forca_recorte", forca)
				ps.set_shader_parameter("raio_x", float(cfg.get("raio_x_m", 2.2)))
				ps.set_shader_parameter("raio_z", float(cfg.get("raio_z_m", 4.6)))
				ps.set_shader_parameter("desloca_sul", float(cfg.get("desloca_sul_m", 1.8)))
				ps.set_shader_parameter("altura_corte", float(cfg.get("altura_corte_m", 1.0)))
				ps.set_shader_parameter("suavidade", float(cfg.get("suavidade_m", cfg.get("suavidade", 0.7))))
				ps.set_shader_parameter("altura_teto", float(cfg.get("altura_teto_m", 2.2)))
				ps.set_shader_parameter("alfa_contorno", 1.0)
				ps.set_shader_parameter("alfa_fade", 1.0 - forca * 0.85)
			passe = passe.next_pass


# Converte o material da peça para o shader de recorte, mantendo cor, textura
# (triplanar do mundo ou UV), cor de vértice e a cadeia de passes (contorno, zona).
func _material_recorte(m: Material) -> Material:
	if m == null:
		return null
	if m is ShaderMaterial:
		var copia := (m as ShaderMaterial).duplicate() as ShaderMaterial
		if copia.next_pass != null:
			copia.next_pass = _duplicar_passes(copia.next_pass)
		return copia
	var sm := m as StandardMaterial3D
	if sm == null:
		return m
	var sh := ShaderMaterial.new()
	sh.shader = preload("res://shaders/recorte_parede.gdshader")
	sh.set_shader_parameter("cor_base", sm.albedo_color)
	if sm.albedo_texture != null:
		sh.set_shader_parameter("tex_albedo", sm.albedo_texture)
		sh.set_shader_parameter("usa_textura", 1.0)
		sh.set_shader_parameter("usa_triplanar", 1.0 if sm.uv1_world_triplanar else 0.0)
		sh.set_shader_parameter("escala_textura", sm.uv1_scale.x)
	sh.set_shader_parameter("usa_cor_vertice", 1.0 if sm.vertex_color_use_as_albedo else 0.0)
	sh.set_shader_parameter("rugosidade", sm.roughness)
	sh.set_shader_parameter("metalico", sm.metallic)
	if sm.emission_enabled:
		sh.set_shader_parameter("emissao", sm.emission * sm.emission_energy_multiplier)
	if sm.next_pass != null:
		sh.next_pass = _duplicar_passes(sm.next_pass)
	return sh


func _copia_transparente(m: Material) -> Material:
	var sm := m as StandardMaterial3D
	if sm == null:
		return m
	var t := sm.duplicate() as StandardMaterial3D
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if t.next_pass != null:
		t.next_pass = _duplicar_passes(t.next_pass)
	return t


func _duplicar_passes(m: Material) -> Material:
	var copia := m.duplicate() as Material
	if copia.next_pass != null:
		copia.next_pass = _duplicar_passes(copia.next_pass)
	return copia


func alfa_de(no: Node) -> float:
	var mi := no as MeshInstance3D
	if mi == null or not mi.has_meta("mat_fade") or not mi.has_meta("mat_opaco"):
		return 1.0
	for m in mi.get_meta("mat_fade"):
		if m is StandardMaterial3D:
			return (m as StandardMaterial3D).albedo_color.a
		if m is ShaderMaterial:
			var forca := float((m as ShaderMaterial).get_shader_parameter("forca_recorte"))
			return lerpf(1.0, float((kit.get("fade_parede", {}) as Dictionary).get("opacidade_dentro", 0.08)), forca)
	return 1.0


func tapa(f: Dictionary, pos: Vector2) -> bool:
	var r: Rect2 = f["rect"]
	if bool(f.get("so_dentro", false)):
		return r.grow(6.0 / 24.0).has_point(pos)   # mesmo retângulo e margem de main.gd bush_at (geral.moita_margem_px)
	if pos.x < r.position.x - 0.9 or pos.x > r.end.x + 0.9:
		return false
	if r.grow(0.6).has_point(pos):
		return true
	var sombra: float = float(f["alt"]) / maxf(0.2, _tan_camera)
	return pos.y < r.position.y and r.position.y - pos.y < sombra + 0.6


func fade_kit() -> Array:
	return _fade_kit


# true se a textura do lote 2 desse material de terreno existe em assets/arena3d/
func _tem_textura_terreno(kind: String) -> bool:
	return TEX_TERRENO.has(kind) and ResourceLoader.exists("res://assets/arena3d/%s.png" % TEX_TERRENO[kind][0])


# ------------------------------------------------------------------ quadrantes temáticos
# A geometria continua espelhada em x (justiça entre os times); o tema muda só o desenho.
func _mat_celula(c: String, p: Vector2) -> String:
	var base := str(kit["terreno"][c].get("mat", "marmore_ilha"))
	if c == ",":
		return "gelo_kit" if p.x > 0.0 else base
	if c == ";":
		return "lava_kit" if p.x > 0.0 else "areia_kit"
	return base


var _troca: Dictionary = {}
var materiais_vivos := {}        # agua_kit / lava_kit / gelo_kit -> ShaderMaterial (ambiente_arena.gd)
var mat_contato: ShaderMaterial  # sombras de contato das peças (ambiente_arena.gd)


func _troca_tema(x: float, z: float) -> Dictionary:
	if absf(x) < 16.5 or absf(z) < 16.5:
		return {}
	if z < 0:
		var pedra := "pedra_glacial" if x > 0 else "pedra_musgo"
		var tema := {"pedra_mural": pedra, "arenito": pedra, "basalto": pedra, "marmore_ilha": pedra}
		if x > 0:
			tema.merge({"moita": "moita_gelo", "moita_clara": "moita_gelo", "copa_ilha": "copa_gelo"})
		return tema
	if x > 0:
		return {"arenito": "basalto", "telha_ilha": "telha_forja", "bronze": "cobre"}
	return {"telha_ilha": "barro", "pedra_mural": "arenito"}


# ------------------------------------------------------------------ anel externo (só desenho)
# Plataformas mais baixas em volta da ilha, construções do kit em escala maior, ilhas
# flutuantes e cachoeiras. Nada disto entra em sólidos, instâncias, fade nem sombra:
# não muda colisão, spawns nem rotas, e o sul é baixo para não tapar o combate.
func _cenario() -> void:
	var cen: Dictionary = layout.get("cenario", {})
	if cen.is_empty():
		return
	for p in cen.get("plataformas", []):
		var y := float(p[4])
		var topo := _caixa_kit(Vector3(float(p[2]), 0.4, float(p[3])), Vector3(float(p[0]), y - 0.2, float(p[1])), str(p[5]))
		var rocha := _caixa_kit(Vector3(float(p[2]) - 0.6, 7.0, float(p[3]) - 0.6), Vector3(float(p[0]), y - 3.9, float(p[1])), "penhasco_kit")
		for mi in [topo, rocha]:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d in cen.get("pecas", []):
		var id := str(d[0])
		var peca: Dictionary = kit["pecas"].get(id, {})
		if peca.is_empty():
			continue
		_troca = _troca_cenario(id)
		if id == "arvore":
			_troca["madeira"] = "tronco_kit"
		var raiz := Node3D.new()
		raiz.position = Vector3(float(d[1]), float(d[4]), float(d[2]))
		raiz.rotation_degrees.y = -float(d[3])
		raiz.scale = Vector3.ONE * float(d[5])
		# borda alta: cenário fora da ilha sobe mais e fecha o horizonte (só desenho)
		raiz.scale.y *= float(peca.get("escala_altura_borda", 1.0))
		_variar_construcao(raiz, id, true)
		add_child(raiz)
		var nos: Array = []
		if peca.has("modelo"):
			nos.append_array(_instanciar_modelo(str(peca["modelo"]), raiz))
		for parte in peca.get("partes", []):
			nos.append_array(_parte(parte, raiz))
		for no in nos:
			if no is GeometryInstance3D:
				(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_troca = {}
	for il in cen.get("ilhas", []):
		_ilha_flutuante(float(il[0]), float(il[1]), float(il[2]), float(il[3]))
	for c in cen.get("cachoeiras", []):
		_cachoeira(float(c[0]), float(c[1]), float(c[2]), float(c[3]), float(c[4]), float(c[5]))
	if not "--sem-publico" in OS.get_cmdline_user_args():
		_publico(cen)
	if not "--sem-quaternius" in OS.get_cmdline_user_args():
		_natureza_quaternius(cen)


# PÚBLICO no anel de fora (só visual): aventureiros do KayKit Adventurers 2.0 FREE (CC0,
# Kay Lousberg; ver assets/arena3d/publico_kaykit/LEIA-ME.md) na beira das plataformas,
# virados para a arena, com as animações de parado/interagir do próprio pack (Rig_Medium).
const PUBLICO_DIR := "res://assets/arena3d/publico_kaykit/"
const PUBLICO_MODELOS := ["knight", "barbarian", "mage", "ranger", "rogue", "rogue_hooded"]
const PUBLICO_CLIPES := ["Idle_A", "Idle_B", "Interact", "Idle_A", "Use_Item", "Idle_B"]
const PUBLICO_ALTURA_M := 1.9
var publico: Array = []   # teste/print: os aventureiros criados


func _publico(cen: Dictionary) -> void:
	var anim_cena = load(PUBLICO_DIR + "anim_geral.glb") if ResourceLoader.exists(PUBLICO_DIR + "anim_geral.glb") else null
	var lib: AnimationLibrary = null
	if anim_cena != null:
		var tmp: Node = anim_cena.instantiate()
		var ap0 := tmp.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap0 != null:
			lib = ap0.get_animation_library("")
		tmp.free()
	var cenas := {}
	for m in PUBLICO_MODELOS:
		if ResourceLoader.exists(PUBLICO_DIR + m + ".glb"):
			cenas[m] = load(PUBLICO_DIR + m + ".glb")
	if cenas.is_empty():
		return
	# lugares: a beira de dentro de cada plataforma, a cada ~6 m, longe das peças do cenário
	var ocupado: Array = []
	for d in cen.get("pecas", []):
		ocupado.append(Vector2(float(d[1]), float(d[2])))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var n := 0
	_arquibancada(cen)
	for p in cen.get("plataformas", []):
		var c := Vector2(float(p[0]), float(p[1]))
		var tam := Vector2(float(p[2]), float(p[3]))
		var y := float(p[4])
		var horizontal := tam.x > tam.y
		var comp := minf(tam.x if horizontal else tam.y, 70.0)
		var passo := 6.0
		var k := -comp * 0.5 + 3.0
		while k <= comp * 0.5 - 3.0:
			var pos := Vector2.ZERO
			if horizontal:
				pos = Vector2(c.x + k, c.y - signf(c.y) * (tam.y * 0.5 - 1.4))
			else:
				pos = Vector2(c.x - signf(c.x) * (tam.x * 0.5 - 1.4), c.y + k)
			pos += Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.4, 0.4))
			k += passo
			var livre := true
			for o in ocupado:
				if (o as Vector2).distance_to(pos) < 2.6:
					livre = false
					break
			if not livre:
				continue
			var m: String = PUBLICO_MODELOS[n % PUBLICO_MODELOS.size()]
			if not cenas.has(m):
				continue
			var boneco: Node3D = cenas[m].instantiate()
			boneco.name = "publico_%d" % n
			boneco.scale = Vector3.ONE * (PUBLICO_ALTURA_M / 2.55)
			boneco.position = Vector3(pos.x, y + 0.38, pos.y)
			boneco.rotation.y = atan2(-pos.x, -pos.y)   # +Z do modelo olha para o centro da arena
			add_child(boneco)
			for mi in boneco.find_children("*", "GeometryInstance3D", true, false):
				(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if lib != null:
				var ap := AnimationPlayer.new()
				boneco.add_child(ap)
				ap.add_animation_library("", lib)
				var clipe: String = PUBLICO_CLIPES[(n * 7 + 3) % PUBLICO_CLIPES.size()]
				if ap.has_animation(clipe):
					ap.get_animation(clipe).loop_mode = Animation.LOOP_LINEAR
					ap.play(clipe, -1.0, rng.randf_range(0.85, 1.1))
					ap.seek(rng.randf_range(0.0, ap.current_animation_length), true)
			publico.append(boneco)
			n += 1


# NATUREZA E ADEREÇOS DO QUATERNIUS (CC0; ver assets/arena3d/quaternius/LEIA-ME.md). Só desenho:
# sem colisão, sem sombra, fora das rotas. Tufos baixos (até 0,5 m) nos jardins de grama da
# área de luta; árvores, rochas e arbustos nas ilhas flutuantes; cercas, trepadeiras, arbustos
# e flores na beira de fora das plataformas (atrás do público); carroça e caixotes nos cantos.
const QUAT_DIR := "res://assets/arena3d/quaternius/"
const QUAT_ALTURA := {   # altura alvo em metros (o modelo é medido e escalado para ela)
	"natureza/pecas/maple_tree_1.tscn": 6.5, "natureza/pecas/normal_tree_2.tscn": 6.0, "natureza/pecas/birch_tree_2.tscn": 7.0,
	"natureza/pecas/bush.tscn": 1.1, "natureza/pecas/bush_flowers.tscn": 1.1, "natureza/pecas/bush_large_flowers.tscn": 1.6,
	"natureza/pecas/bush_small_flowers.tscn": 0.7, "natureza/pecas/flower_3_clump.tscn": 0.45, "natureza/pecas/flower_4_clump.tscn": 0.45,
	"natureza/pecas/grass_large.tscn": 0.5, "natureza/pecas/grass_small.tscn": 0.3, "natureza/pecas/rock_1.tscn": 1.2,
	"natureza/pecas/rock_2.tscn": 0.9, "natureza/pecas/rock_3.tscn": 1.5, "natureza/pecas/plant_1.tscn": 0.6,
	"natureza/pecas/plant_flowers.tscn": 0.6, "vila/Prop_Crate.gltf": 0.9, "vila/Prop_Wagon.gltf": 2.0,
	"vila/Prop_WoodenFence_Single.gltf": 1.1, "vila/Prop_WoodenFence_Extension1.gltf": 1.1,
	"vila/Prop_MetalFence_Ornament.gltf": 1.4, "vila/Prop_ExteriorBorder_Straight1.gltf": 0.5,
	"vila/Prop_Vine2.gltf": 2.2, "vila/Prop_Vine5.gltf": 2.2,
}
const QUAT_TUFOS := ["natureza/pecas/grass_large.tscn", "natureza/pecas/grass_small.tscn", "natureza/pecas/flower_3_clump.tscn", "natureza/pecas/flower_4_clump.tscn", "natureza/pecas/plant_flowers.tscn", "natureza/pecas/grass_small.tscn"]
const QUAT_ARVORES := ["natureza/pecas/maple_tree_1.tscn", "natureza/pecas/normal_tree_2.tscn", "natureza/pecas/birch_tree_2.tscn"]
const QUAT_ROCHAS := ["natureza/pecas/rock_1.tscn", "natureza/pecas/rock_2.tscn", "natureza/pecas/rock_3.tscn"]
const QUAT_ARBUSTOS := ["natureza/pecas/bush.tscn", "natureza/pecas/bush_flowers.tscn", "natureza/pecas/bush_large_flowers.tscn", "natureza/pecas/bush_small_flowers.tscn", "natureza/pecas/plant_1.tscn"]
var quaternius: Array = []   # teste/print: as peças criadas [caminho, Node3D]
var _quat_cenas := {}
var _quat_escala := {}
var _paleta_veg: Dictionary = {}
var _mats_veg := {}


# Paleta da vegetacao pintada: data/mapa_visual.json, bloco vegetacao_pintada.
func _paleta_vegetacao() -> Dictionary:
	if _paleta_veg.is_empty():
		var dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapa_visual.json"))
		if dados is Dictionary:
			_paleta_veg = dados.get("vegetacao_pintada", {})
	return _paleta_veg


# Material pintado da vegetacao nova: recorte original, cor em blocos grandes.
# Classe pelo nome do material do pack: folha, grama, flor ou tronco.
func _mat_vegetacao(orig: Material) -> Material:
	if orig == null:
		return orig
	var caminho := orig.resource_path
	if not caminho.contains("quaternius/natureza/materiais/"):
		return orig
	if _mats_veg.has(caminho):
		return _mats_veg[caminho]
	var nome := caminho.get_file().get_basename()
	var pal := _paleta_vegetacao()
	var classe := "folha"
	if nome.contains("Bark"):
		classe = "tronco"
	elif nome in ["Grass"]:
		classe = "grama"
	elif nome in ["Flowers"]:
		classe = "flor"
	elif nome in ["Rocks"]:
		return orig
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/vegetacao_pintada.gdshader")
	var sm := orig as StandardMaterial3D
	if sm != null and sm.albedo_texture != null:
		m.set_shader_parameter("tex_recorte", sm.albedo_texture)
	m.set_shader_parameter("tex_pintada", load("res://assets/arena3d/moita_pintada.png"))
	var prefixo := classe if classe != "flor" else "folha"
	m.set_shader_parameter("cor_sombra", Color(str(pal.get(prefixo + "_sombra", "123b24"))))
	m.set_shader_parameter("cor_base", Color(str(pal.get(prefixo + "_base", "2e7a35"))))
	m.set_shader_parameter("cor_luz", Color(str(pal.get(prefixo + "_luz", "8fc74d"))))
	m.set_shader_parameter("escala_bloco", float(pal.get("escala_bloco", 0.32)))
	m.set_shader_parameter("usa_recorte", 0.0 if classe in ["tronco", "grama"] else 1.0)
	m.set_shader_parameter("mantem_cor", 1.0 if classe == "flor" else 0.0)
	m.next_pass = _zona_superficie()
	_mats_veg[caminho] = m
	return m


func _quat(caminho: String, pos: Vector3, giro: float, var_escala := 1.0) -> Node3D:
	var full := QUAT_DIR + caminho
	if not _quat_cenas.has(full):
		_quat_cenas[full] = load(full) if ResourceLoader.exists(full) else null
	var cena: PackedScene = _quat_cenas[full]
	if cena == null:
		return null
	var no: Node3D = cena.instantiate()
	add_child(no)
	if not _quat_escala.has(full):
		var alto := 0.0
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh != null:
				# A montagem também ocorre antes de entrar na árvore.
				var local := m.transform
				var pai := m.get_parent_node_3d()
				while pai != null and pai != no:
					local = pai.transform * local
					pai = pai.get_parent_node_3d()
				var ab: AABB = local * m.mesh.get_aabb()
				alto = maxf(alto, ab.end.y)
		_quat_escala[full] = float(QUAT_ALTURA.get(caminho, 1.0)) / maxf(0.01, alto)
	no.scale = Vector3.ONE * float(_quat_escala[full]) * var_escala
	no.position = pos
	no.rotation.y = giro
	var variacao := sin(pos.x * 12.9898 + pos.z * 78.233) * 0.06
	for gi in no.find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mi := gi as MeshInstance3D
		if mi != null and mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var orig := mi.get_surface_override_material(i)
				if orig == null:
					orig = mi.mesh.surface_get_material(i)
				var pintado := _mat_vegetacao(orig)
				if pintado != orig:
					mi.set_surface_override_material(i, pintado)
			mi.set_instance_shader_parameter("variacao", variacao)
	quaternius.append([caminho, no])
	return no


func _natureza_quaternius(cen: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	# 1) tufos nos jardins (células "," do terreno), longe das peças e das bordas de água
	var ocupado: Array = []
	for d in layout.get("pecas", []):
		ocupado.append(Vector2(float(d[1]), float(d[2])))
	var linhas: Array = layout.get("terreno", [])
	var meia := linhas.size()   # 38 células de 2 m: x e z de -38 a +38
	for r in range(linhas.size()):
		var linha := str(linhas[r])
		for c in range(linha.length()):
			if linha[c] != ",":
				continue
			if rng.randf() > 0.45:
				continue
			var pos := Vector2(-meia + c * 2.0 + 1.0 + rng.randf_range(-0.6, 0.6), -meia + r * 2.0 + 1.0 + rng.randf_range(-0.6, 0.6))
			var livre := true
			for o in ocupado:
				if (o as Vector2).distance_to(pos) < 1.8:
					livre = false
					break
			if livre and pos.x < 0.0:
				_quat(QUAT_TUFOS[rng.randi() % QUAT_TUFOS.size()], Vector3(pos.x, 0.0, pos.y), rng.randf() * TAU, rng.randf_range(0.8, 1.2))
	# 2) ilhas flutuantes: uma árvore, rochas e arbustos em cima de cada
	for il in cen.get("ilhas", []):
		var c3 := Vector3(float(il[0]), float(il[1]) + 0.35, float(il[2]))
		var r := float(il[3])
		_quat(QUAT_ARVORES[rng.randi() % QUAT_ARVORES.size()], c3 + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)) * r, rng.randf() * TAU, rng.randf_range(0.85, 1.15))
		for k in range(3):
			var a := rng.randf() * TAU
			var lista: Array = QUAT_ROCHAS if k == 0 else QUAT_ARBUSTOS
			_quat(lista[rng.randi() % lista.size()], c3 + Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.45, 0.75), rng.randf() * TAU)
	# 3) beira de fora das plataformas: cerca e trepadeira alternadas, com arbusto e flores entre elas
	for p in cen.get("plataformas", []):
		var c := Vector2(float(p[0]), float(p[1]))
		var tam := Vector2(float(p[2]), float(p[3]))
		var y := float(p[4])
		var horizontal := tam.x > tam.y
		var comp := minf(tam.x if horizontal else tam.y, 70.0)
		var k := -comp * 0.5 + 2.0
		var i := 0
		while k <= comp * 0.5 - 2.0:
			var pos := Vector2(c.x + k, c.y + signf(c.y) * (tam.y * 0.5 - 0.8)) if horizontal else Vector2(c.x + signf(c.x) * (tam.x * 0.5 - 0.8), c.y + k)
			var giro := 0.0 if horizontal else PI * 0.5
			var peca := "vila/Prop_WoodenFence_Single.gltf" if i % 3 != 2 else ("vila/Prop_Vine2.gltf" if i % 2 == 0 else "vila/Prop_Vine5.gltf")
			if p[5] == "lajes_kit":
				peca = "vila/Prop_MetalFence_Ornament.gltf" if i % 3 != 2 else "vila/Prop_ExteriorBorder_Straight1.gltf"
			_quat(peca, Vector3(pos.x, y, pos.y), giro)
			var dentro := Vector2(0, -signf(c.y)) if horizontal else Vector2(-signf(c.x), 0)
			var p2 := pos + dentro * 1.2 + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 0.6
			var deco: Array = QUAT_ARBUSTOS if i % 2 == 0 else QUAT_TUFOS
			_quat(deco[rng.randi() % deco.size()], Vector3(p2.x, y, p2.y), rng.randf() * TAU)
			k += 4.0
			i += 1
		# cantos de cada plataforma: carroça e caixotes
		var canto := c + (Vector2(tam.x * 0.5 - 3.0, 0) if horizontal else Vector2(0, tam.y * 0.5 - 3.0))
		_quat("vila/Prop_Wagon.gltf", Vector3(canto.x, y, canto.y), rng.randf() * TAU)
		for q in range(2):
			_quat("vila/Prop_Crate.gltf", Vector3(canto.x + rng.randf_range(-2.0, 2.0), y, canto.y + rng.randf_range(1.2, 2.2) * (1 if q == 0 else -1)), rng.randf() * TAU)


func _troca_cenario(id: String) -> Dictionary:
	if id in ["casa_grande", "torre_mirante", "arco_portao", "pilar", "muro_alto_4"]:
		return {"arenito": "templo_kit", "pedra_mural": "templo_kit", "pedra_mural_escura": "templo_kit", "torre_mirante": "templo_kit", "estandarte_ilha": "tecido_kit"}
	if id == "casa_pequena":
		return {"arenito": "fachada_kit"}
	return {}


func _ilha_flutuante(x: float, y: float, z: float, r: float) -> void:
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r * 0.15
	cm.height = r * 1.4
	cm.radial_segments = 9
	cone.mesh = cm
	cone.material_override = _mat("penhasco_kit")
	cone.position = Vector3(x, y - r * 0.7, z)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)
	var topo := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = r * 0.98
	tm.bottom_radius = r
	tm.height = 0.35
	tm.radial_segments = 9
	topo.mesh = tm
	topo.material_override = _mat("grama_kit")
	topo.position = Vector3(x, y + 0.17, z)
	topo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(topo)
	custo_malhas += 2
	# uma árvore ou um pilar em cima, para ler como ruína habitada
	var id := "arvore" if int(absf(x * 3.0 + z)) % 3 != 0 else "pilar"
	var raiz := Node3D.new()
	raiz.position = Vector3(x + r * 0.2, y + 0.3, z - r * 0.15)
	raiz.scale = Vector3.ONE * clampf(r / 4.0, 1.0, 2.0)
	add_child(raiz)
	_troca = {"madeira": "tronco_kit"}
	for mi in _instanciar_modelo(str(kit["pecas"][id]["modelo"]), raiz):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_troca = {}


func _cachoeira(x: float, y_topo: float, z: float, largura: float, altura: float, rot_y: float) -> void:
	if not _mats.has("cascata"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/cascata_pintada.gdshader")
		_mats["cascata"] = m
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(largura, altura)
	mi.mesh = q
	mi.material_override = _mats["cascata"]
	# Projeta a queda até a face da plataforma voltada para a arena.
	for plataforma in layout.get("cenario", {}).get("plataformas", []):
		var centro := Vector2(plataforma[0], plataforma[1])
		var metade := Vector2(plataforma[2], plataforma[3]) * 0.5
		if Rect2(centro - metade, metade * 2.0).has_point(Vector2(x, z)):
			if is_zero_approx(rot_y):
				z = centro.y - signf(centro.y) * (metade.y + 0.08)
			else:
				x = centro.x - signf(centro.x) * (metade.x + 0.08)
			break
	mi.position = Vector3(x, y_topo - altura * 0.5, z)
	mi.rotation_degrees.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	custo_malhas += 1


# sombra de contato falsa: um quadrado macio sob cada peça que tem corpo (ambiência)
func _sombras_contato() -> void:
	var rects: Array = []
	for inst in instancias:
		if float(inst["alt"]) < 0.3:
			continue
		for r in inst["rects"]:
			rects.append((r as Rect2).grow(0.45))
	if rects.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	mm.mesh = pm
	mm.instance_count = rects.size()
	for k in range(rects.size()):
		var r: Rect2 = rects[k]
		var c := r.get_center()
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(r.size.x, 1, r.size.y)), Vector3(c.x, 0.025, c.y)))
		mm.set_instance_custom_data(k, Color(r.size.x, r.size.y, 0, 0))
	mat_contato = ShaderMaterial.new()
	mat_contato.shader = load("res://shaders/contato_kit.gdshader")
	var mi := MultiMeshInstance3D.new()
	mi.name = "SombrasContato"
	mi.multimesh = mm
	mi.material_override = mat_contato
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	custo_malhas += 1


# Tabuleiros elevados nas pontes novas. Os degraus não alteram a navegação.
func _patamares() -> void:
	for lado in [-1, 1]:
		var x: float = 22.0 * lado
		if celula(x, 8.0) != "=":
			continue
		for k in range(3):
			var esp := 0.034
			var y := 0.022 + (k + 0.5) * esp
			var largura := 6.4 - k * 1.2
			_caixa_kit(Vector3(largura, esp, 3.96), Vector3(x, y, 8.0), "pedra_mural" if k == 0 else "degrau")
			for ponta in [-1, 1]:
				var px: float = x + ponta * (largura * 0.5 - 0.055)
				_caixa_kit(Vector3(0.09, 0.012, 3.94), Vector3(px, y + esp * 0.5, 8.0), "bronze")


# Raízes afiladas, pedras e rosetas baixas, todas na malha decorativa.
func _sub_bosque(st: SurfaceTool, centro: Vector3, arvore: bool, rng: RandomNumberGenerator) -> void:
	var frio := centro.x > 16.5 and centro.z < -16.5
	var base := Color("30454d") if frio else Color("344338")
	var folha := Color("93dce5") if frio else Color("a7bd52")
	var flor := Color("e3faff") if frio else Color("ffbf69")
	for i in range(7):
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 7.0 + rng.randf_range(-0.21,0.21))
		var lado := dir.cross(Vector3.UP)
		var pe := centro + dir * rng.randf_range(1.13,1.57)
		if arvore:
			var meio := centro + dir * 0.68 + lado * 0.16
			var ponta := centro + dir * 0.22 + Vector3.UP * 0.58
			var a := meio - lado * 0.17
			var b := meio + lado * 0.17
			var crista := meio + Vector3.UP * 0.21
			st.set_color(Color("684438"))
			for v in [ponta, a, crista, crista, a, pe, ponta, crista, b, crista, pe, b]:
				st.add_vertex(v)
		if i % 2 == 0:
			_fragmento(st, pe, dir, rng.randf_range(0.19,0.36), 0.24, 0.65, base, Color("879393"))
			continue
		for j in range(6):
			var eixo := dir.rotated(Vector3.UP, j * 2.4)
			var altura := rng.randf_range(0.21,0.49)
			_fragmento(st, pe + eixo * 0.19, eixo, 0.135, altura, 0.09, base, folha)
		if i == 3 or i == 5:
			for j in range(5):
				var petala := dir.rotated(Vector3.UP, j * TAU / 5.0)
				_fragmento(st, pe + petala * 0.074, petala, 0.073, 0.37, 0.74, base, flor)


# Pequenos afloramentos junto às bases existentes. Uma só malha, sem colisão.
func _detalhes_biomas() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8304
	var grupos := 0
	var plantas := RandomNumberGenerator.new()
	plantas.seed = 401
	for inst in instancias:
		if inst.id in ["arvore", "moita"]:
			_sub_bosque(st, Vector3(inst.x, 0, inst.z), inst.id == "arvore", plantas)
			grupos += 1
		if absf(inst.x) < 16 or absf(inst.z) < 16:
			continue
		if inst.id not in ["muro_baixo_4", "muro_alto_4", "muro_alto_2", "arvore", "casa_grande", "casa_pequena", "lanterna"]:
			continue
		for rect: Rect2 in inst.rects:
			var canto := rect.end if inst.x < 0 else Vector2(rect.position.x, rect.end.y)
			var origem := Vector3(canto.x, 0, canto.y)
			var norte: bool = inst.z < 0
			var leste: bool = inst.x > 0
			var base := Color("426381") if norte else Color("9f6844")
			var topo := Color("b5edf4") if norte else Color("e4bb78")
			if norte and not leste:
				base = Color("405440")
				topo = Color("93aa57")
			elif leste and not norte:
				base = Color("37283b")
				topo = Color("635565")
			var cristais := norte and leste
			for i in range(rng.randi_range(7, 11) if cristais else rng.randi_range(4, 8)):
				var dir := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
				var pos := origem + dir * rng.randf_range(0.1, 0.68)
				var raio := rng.randf_range(0.13, 0.34) if i > 0 else 0.39
				var altura := raio * rng.randf_range(0.65, 1.42)
				var ponta := 0.72
				if norte and leste: # cristais de gelo
					altura *= 3.6
					ponta = 0.015
				elif leste: # colunas de basalto com brasas entre elas
					altura *= 1.65
					if i in [2, 4]:
						topo = Color("ff823d")
						altura *= 0.48
				elif norte and i > 2: # folhas entre rochas cobertas de musgo
					ponta = 0.04
					altura *= 1.9
					raio *= 0.42
				_fragmento(st, pos, dir, raio, altura, ponta, base, topo)
			grupos += 1
			break
	# Agulhas maiores só do lado de fora da rota. Usam a mesma malha de detalhes.
	for costa in layout.get("cristais_borda", []):
		var origem := Vector3(costa[0], 0.0, costa[1])
		for i in range(6):
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
			var altura := rng.randf_range(1.45, 2.9) if i > 0 else 3.5
			_fragmento(st, origem + dir * 0.64, dir, 0.66, altura, 0.025, Color("2d80a7"), Color("b3f8ff"))
		grupos += 1
	if grupos == 0:
		return
	st.generate_normals()
	var detalhes := MeshInstance3D.new()
	detalhes.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.next_pass = _zona_superficie()
	detalhes.material_override = mat
	add_child(detalhes)
	custo_malhas += 1


func _fragmento(st: SurfaceTool, origem: Vector3, dir: Vector3, raio: float, altura: float, ponta: float, base: Color, topo: Color) -> void:
	var pico := origem + Vector3.UP * altura
	var anterior: Array[Vector3] = []
	for i in range(7):
		var lado := dir.rotated(Vector3.UP, TAU * i / 6.0) * raio
		var atual: Array[Vector3] = [
			origem + lado, origem.lerp(pico, 0.68) + lado * 0.80, pico + lado * minf(ponta, 0.5)]
		if i > 0:
			for j in range(2):
				st.set_color(base if j == 0 else base.lerp(topo, 0.69))
				for v in [anterior[j], anterior[j+1], atual[j], atual[j], anterior[j+1], atual[j+1]]:
					st.add_vertex(v)
			st.set_color(topo)
			for v in [pico, atual[2], anterior[2]]:
				st.add_vertex(v)
		anterior = atual


# Faixa rochosa além da última célula. Os blocos baixos encobrem os degraus
# da grade e os maiores ficam no lado do abismo, sem alterar a colisão.
var _cores_pedras: Dictionary = {}

func _falesias() -> void:
	var dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapa_visual.json"))
	if dados is Dictionary:
		_cores_pedras = dados.get("pedras_contorno_bioma", {})
	var st := SurfaceTool.new()
	var veios := SurfaceTool.new()
	veios.begin(Mesh.PRIMITIVE_TRIANGLES)
	veios.set_smooth_group(-1)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6127
	var limites := Rect2i(0, 0, n_col, n_lin)
	for j in range(n_lin):
		for i in range(n_col):
			if terreno[j][i] == " ":
				continue
			for lado: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var vizinho := Vector2i(i, j) + lado
				if limites.has_point(vizinho) and terreno[vizinho.y][vizinho.x] != " ":
					continue
				var centro := centro_celula(i, j)
				var normal := Vector3(lado.x, 0, lado.y)
				var costa := Vector3(centro.x, 0, centro.y) + normal * CELULA * 0.5
				_rochas_costa(st, veios, rng, costa, normal)
	var rochas := MeshInstance3D.new()
	st.generate_normals()
	rochas.mesh = st.commit()
	var mat := _mat_textura("laje_pintada", 0.085, Color(0.83, 0.84, 0.91))
	mat.vertex_color_use_as_albedo = true
	mat.next_pass = _zona_superficie()
	rochas.material_override = mat
	add_child(rochas)
	custo_malhas += 1
	# veios de lava incandescentes: malha propria emissiva, so no quadrante SE
	veios.generate_normals()
	var malha_veios := MeshInstance3D.new()
	malha_veios.name = "VeiosLavaContorno"
	malha_veios.mesh = veios.commit()
	var mat_veio := StandardMaterial3D.new()
	mat_veio.vertex_color_use_as_albedo = true
	mat_veio.emission_enabled = true
	mat_veio.emission = Color("ff6a1a")
	mat_veio.emission_energy_multiplier = 2.2
	mat_veio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha_veios.material_override = mat_veio
	malha_veios.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malha_veios)
	custo_malhas += 1


func _cor_pedra(bioma: String, parte: String, reserva: String) -> Color:
	var bloco: Dictionary = _cores_pedras.get(bioma, {})
	return Color(str(bloco.get(parte, reserva)))


# Pedra do contorno modelada por bioma, referencia de Christopher 15/12/2026:
# lava basalto escuro com veio incandescente, deserto camadas vermelha e
# arenito amarelo, jardim cinza com musgo no topo, gelo cristal azul facetado.
func _pedra_bioma(st: SurfaceTool, veios: SurfaceTool, rng: RandomNumberGenerator,
		pos: Vector3, dir: Vector3, raio: float, altura: float, bioma: String,
		extremo: float, normal: Vector3) -> void:
	var neutro_base := _cor_pedra("neutro", "base", "393349")
	var neutro_topo := _cor_pedra("neutro", "topo", "9294a5")
	var base := neutro_base.lerp(_cor_pedra(bioma, "base", "393349"), extremo)
	var topo := neutro_topo.lerp(_cor_pedra(bioma, "topo", "9294a5"), extremo)
	match bioma:
		"lava":
			_fragmento(st, pos, dir, raio, altura, 0.38, base, topo)
			# veios finos na face de dentro, subindo em zigzag, nunca pendurados
			if extremo > 0.35:
				var tangente := normal.cross(Vector3.UP)
				for v in range(3):
					var pe := pos + Vector3.UP * 1.62 - normal * raio * 0.48 + tangente * rng.randf_range(-0.5, 0.5) * raio
					var atual := pe
					for seg in range(3):
						var prox := atual + Vector3.UP * altura * 0.22 + tangente * rng.randf_range(-0.22, 0.22) + normal * raio * 0.13
						var larg := 0.10
						veios.set_color(_cor_pedra("lava", "veio", "ff6a1a"))
						for vert in [atual - tangente * larg, atual + tangente * larg, prox,
								atual + tangente * larg, prox + tangente * larg, prox]:
							veios.add_vertex(vert)
						atual = prox
		"deserto":
			# camadas achatadas alternando vermelho e arenito amarelo
			var camada := neutro_topo.lerp(_cor_pedra("deserto", "camada", "e8a83e"), extremo)
			var cores := [base, camada, topo]
			for camada_i in range(3):
				var fracao := 1.0 - camada_i * 0.24
				_fragmento(st, pos + Vector3.UP * altura * camada_i * 0.30,
					dir.rotated(Vector3.UP, camada_i * 0.5), raio * fracao,
					altura * 0.42, 0.92, cores[camada_i].darkened(0.18), cores[camada_i])
		"jardim":
			_fragmento(st, pos, dir, raio, altura, 0.72, base, topo)
			var musgo := neutro_topo.lerp(_cor_pedra("jardim", "musgo", "5da244"), extremo)
			_fragmento(st, pos + Vector3.UP * altura * 0.86, dir, raio * 0.62,
				altura * 0.20, 0.95, musgo.darkened(0.25), musgo)
		"gelo":
			_fragmento(st, pos, dir, raio * 0.82, altura * 1.35, 0.04, base, topo)
			_fragmento(st, pos + dir * raio * 0.55, dir, raio * 0.45, altura * 0.8, 0.04, base, topo.lightened(0.15))
		_:
			_fragmento(st, pos, dir, raio, altura, 0.7, base, topo)


func _rochas_costa(st: SurfaceTool, veios: SurfaceTool, rng: RandomNumberGenerator, costa: Vector3, normal: Vector3) -> void:
	var tangente := normal.cross(Vector3.UP)
	var extremo := smoothstep(10.0, 23.0, minf(absf(costa.x), absf(costa.z)))
	var norte := costa.z < 0
	var leste := costa.x > 0
	var tom := Color("96a887") if norte else Color("d7ab78")
	if leste:
		tom = Color("b2e5fc") if norte else Color("776279")
	var cor := Color("9294a5").lerp(tom, extremo)
	var sombra := Color("393349").lerp(cor, 0.22)
	var bioma := "jardim" if norte and not leste else "gelo" if norte else "deserto" if not leste else "lava"
	var onda := sin(costa.x * 0.49 + costa.z * 0.67)
	for k in range(4):
		var longe := k == 0
		var raio := rng.randf_range(1.38, 2.15) if longe else rng.randf_range(0.56, 0.97)
		var recuo := raio + 0.26 * onda if longe else raio * 0.62
		var pos := costa + normal * recuo + tangente * rng.randf_range(-0.86, 0.86)
		var altura := rng.randf_range(0.36, 1.54) + onda * 0.46 if longe else rng.randf_range(0.12, 0.53)
		if costa.z > 20.0:
			altura *= 0.62
		_pedra_bioma(st, veios, rng, pos + Vector3.DOWN * 1.6,
			normal.rotated(Vector3.UP, rng.randf_range(-1.3, 1.3)),
			raio, 1.6 + altura, bioma, extremo, normal)
		if longe and norte and extremo > 0.6 and rng.randf() < 0.5:
			for h in range(4):
				var dir := normal.rotated(Vector3.UP, rng.randf_range(-1.8, 1.8))
				_pedra_bioma(st, veios, rng, pos + dir * 0.47, dir, rng.randf_range(0.29, 0.58),
					altura + rng.randf_range(0.32, 1.18), bioma, extremo, normal)
	# Lascas baixas quebram a linha reta entre o piso e os blocos altos.
	for k in range(5):
		var avanco := 0.06 + 0.18 * sin(costa.x * 2.6 + costa.z * 1.7 + k)
		var pe := costa + tangente * (0.42 * k - 0.84) + normal * avanco
		var tamanho := rng.randf_range(0.18, 0.49)
		var direcao := normal.rotated(Vector3.UP, rng.randf_range(-1.9, 1.9))
		_pedra_bioma(st, veios, rng, pe - Vector3.UP * 0.34, direcao, tamanho,
			0.38 + tamanho * 0.54, bioma, extremo, normal)


# Cristal do centro facetado e pintado, com brilho interno e base esculpida.
# Só desenho, a colisão do altar continua a do kit (2x2 m).
func _cristal_centro() -> void:
	var centro := Vector3(zona_centro_m.x, 0, zona_centro_m.y)
	# base esculpida: patamar octogonal de pedra, anel dourado e pétalas
	for dados in [[1.15, 0.30, 0.15, "marmore_ilha"], [0.92, 0.34, 0.42, "pedra_mural"], [0.98, 0.10, 0.62, "bronze"]]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = float(dados[0]) * 0.92
		cm.bottom_radius = float(dados[0])
		cm.height = float(dados[1])
		cm.radial_segments = 8
		mi.mesh = cm
		mi.material_override = _mat(str(dados[3]))
		mi.position = centro + Vector3(0, float(dados[2]), 0)
		mi.rotation.y = PI / 8.0
		add_child(mi)
		custo_malhas += 1
	for i in range(8):
		var a := TAU * i / 8.0
		var petala := _caixa_kit(Vector3(0.34, 0.16, 0.62), centro + Vector3(cos(a) * 0.78, 0.66, sin(a) * 0.78), "bronze")
		petala.rotation.y = -a + PI * 0.5
		petala.rotation.x = 0.35
	# lascas facetadas: prisma hexagonal afunilado com ponta, tons por face
	var lascas := [[0.0, 0.0, 0.34, 1.85, 0.0], [0.34, 0.18, 0.20, 1.05, 0.38], [-0.36, 0.14, 0.17, 0.88, -0.42],
		[0.16, -0.34, 0.15, 0.72, 0.30], [-0.20, -0.30, 0.13, 0.60, -0.34]]
	for l in lascas:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var r := float(l[2])
		var h := float(l[3])
		var tons := [Color("bdf3ff"), Color("5fd8f2"), Color("2aa8d8"), Color("7fe6fa"), Color("1f8fc4"), Color("a5ecff")]
		for f in range(6):
			var a0 := TAU * f / 6.0
			var a1 := TAU * (f + 1) / 6.0
			var b0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
			var b1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
			var m0 := Vector3(cos(a0) * r * 0.72, h * 0.72, sin(a0) * r * 0.72)
			var m1 := Vector3(cos(a1) * r * 0.72, h * 0.72, sin(a1) * r * 0.72)
			var ponta := Vector3(0, h, 0)
			st.set_color(tons[f].darkened(0.18))
			for v in [b0, b1, m0, b1, m1, m0]:
				st.add_vertex(v)
			st.set_color(tons[f].lightened(0.12))
			for v in [m0, m1, ponta]:
				st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.18
		mat.metallic = 0.1
		mat.emission_enabled = true
		mat.emission = Color("35c8ee")
		mat.emission_energy_multiplier = 0.85
		mi.material_override = mat
		mi.position = centro + Vector3(float(l[0]), 0.62, float(l[1]))
		mi.rotation.z = float(l[4]) * 0.35
		mi.rotation.y = float(l[0]) * 3.0
		add_child(mi)
		custo_malhas += 1
	# brilho interno suave no miolo
	var luz := OmniLight3D.new()
	luz.light_color = Color("6fe0f5")
	luz.light_energy = 0.7
	luz.omni_range = 5.0
	luz.position = centro + Vector3(0, 1.6, 0)
	add_child(luz)


# Arquibancada da plateia: três degraus de pedra com banco de madeira na beira
# de dentro de cada plataforma, caminho pintado atrás e bandeiras nos cantos.
# Só desenho, fora da área de luta, sem colisão nova.
func _arquibancada(cen: Dictionary) -> void:
	for p in cen.get("plataformas", []):
		var c := Vector2(float(p[0]), float(p[1]))
		var tam := Vector2(float(p[2]), float(p[3]))
		var y := float(p[4])
		var horizontal := tam.x > tam.y
		var comp := minf(tam.x if horizontal else tam.y, 70.0)
		var dentro := Vector2(0, -signf(c.y)) if horizontal else Vector2(-signf(c.x), 0)
		var beira := c + dentro * ((tam.y if horizontal else tam.x) * 0.5 - 1.4)
		for degrau in range(3):
			var afast := float(degrau) * 1.15
			var alt := 0.38 + float(degrau) * 0.34
			var centro := beira - dentro * afast
			var tam3 := Vector3(comp, alt, 1.15) if horizontal else Vector3(1.15, alt, comp)
			var pedra := _caixa_kit(tam3, Vector3(centro.x, y + alt * 0.5, centro.y), "marmore_ilha")
			pedra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var banco_tam := Vector3(comp, 0.09, 0.55) if horizontal else Vector3(0.55, 0.09, comp)
			var banco_pos := centro - dentro * 0.22
			var banco := _caixa_kit(banco_tam, Vector3(banco_pos.x, y + alt + 0.045, banco_pos.y), "tronco_kit")
			banco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# caminho pintado atrás da arquibancada, ligando os cantos
		var cam_centro := beira - dentro * 4.6
		var cam_tam := Vector3(comp + 6.0, 0.06, 2.2) if horizontal else Vector3(2.2, 0.06, comp + 6.0)
		var caminho := _caixa_kit(cam_tam, Vector3(cam_centro.x, y + 0.03, cam_centro.y), "ronda_kit")
		caminho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# bandeiras azul royal e carmesim a cada 14 m atrás da plateia
		var k := -comp * 0.5 + 4.0
		var i := 0
		while k <= comp * 0.5 - 4.0:
			var pos := Vector2(c.x + k, cam_centro.y) if horizontal else Vector2(cam_centro.x, c.y + k)
			var mastro := _caixa_kit(Vector3(0.09, 3.4, 0.09), Vector3(pos.x, y + 1.7, pos.y), "tronco_kit")
			mastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var pano_pos := pos + (Vector2(0.55, 0) if horizontal else Vector2(0, 0.55))
			var pano_tam := Vector3(1.1, 0.72, 0.05) if horizontal else Vector3(0.05, 0.72, 1.1)
			var pano := _caixa_kit(pano_tam, Vector3(pano_pos.x, y + 2.95, pano_pos.y), "tecido_kit")
			pano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			k += 14.0
			i += 1
