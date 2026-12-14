extends SceneTree
# QC de uma peça do kit modular, sem jogar: peça isolada e encaixada nas vizinhas, de cima,
# na câmera do jogo (50 graus, do sul), em 3/4 e em arame, com a colisão em vermelho no chão.
# Uso (precisa de tela, não roda em --headless):
#   godot --path . --resolution 1280x720 -s res://ferramentas/print_peca_kit.gd -- <pasta> <peca> [prefixo]
# Saída: <prefixo>_<vista>.png (isolada_topo, isolada_50, isolada_34, arame_50, encaixe_topo, encaixe_50).
# Vitrine (prefixo "vitrine"): uma vista só, 3/4 a 35 graus, fundo neutro e chão cinza, a mesma
# câmera para todas as peças; peca "muro_alto_4@b" mostra a variante b.

const MAPA := preload("res://arena3d/mapa_modular.gd")

# vizinhas de encaixe por peça: [id, x, z, rot] em volta da peça em (0, 0)
const ENCAIXE := {
	"muro_alto_4": [["pilar", -2.5, 0, 0], ["muro_alto_4", 4.5, 0, 0], ["muro_alto_2", -0.5, 4.5, 90]],
	"muro_alto_2": [["pilar", -1.5, 0, 0], ["muro_alto_2", 2.0, 0, 0], ["muro_alto_4", -1.5, 3.0, 90]],
	"muro_baixo_4": [["pilar", -2.5, 0, 0], ["muro_baixo_4", 4.0, 0, 0], ["muro_baixo_2", 7.0, 0, 0]],
	"muro_baixo_2": [["muro_baixo_2", -2.0, 0, 0], ["muro_baixo_2", 2.0, 0, 0], ["pilar", 3.5, 0, 0]],
	"pilar": [["muro_alto_4", 2.5, 0, 0], ["muro_baixo_4", -2.5, 0, 0], ["muro_alto_2", 0, 1.5, 90]],
	"arco_portao": [["muro_baixo_4", -5, 0, 0], ["muro_baixo_4", 5, 0, 0], ["degraus", 0, 1.0, 0]],
	"pedestal": [["muro_baixo_2", 0, -1.5, 0], ["pedestal", 2, 0, 0]],
	"altar_selo": [["pedestal", -3, -3, 0], ["pedestal", 3, 3, 0]],
	"caixote": [["caixote", 1, 0, 0], ["barris", 0.5, 1.0, 0]],
	"barris": [["caixote", 1.5, 0, 0], ["barris", 0, 1.0, 0]],
	"casa_pequena": [["moita", 3.5, 1, 0], ["arvore", -3, 1.5, 0]],
	"casa_grande": [["casa_pequena", 5, 0, 0], ["lanterna", -3.5, -2.0, 0]],
	"torre_mirante": [["placa_mirante", 0, 0, 0], ["lanterna", -2.5, -4, 0], ["muro_baixo_2", 4, -4, 0]],
	"comporta": [["alavanca", 0, -3, 0], ["barris", 5, -1.5, 0]],
	"alavanca": [["comporta", 0, 3, 0]],
	"arvore": [["moita", 2.5, 0.5, 0], ["arvore", -2.5, 1, 0]],
	"moita": [["arvore", 2.5, -1, 0], ["muro_baixo_2", 0, 2.5, 0]],
	"lanterna": [["muro_baixo_2", 1.5, 0, 0], ["pedestal", -1.5, 0, 0]],
	"degraus": [["arco_portao", 0, -1, 0]],
	"placa_mirante": [["torre_mirante", 0, 0, 0]],
}

var out := "user://kit_qc"
var peca := "muro_alto_4"
var prefixo := ""
var vistas: Array = []
var passo := 0
var espera := 0
var cam: Camera3D
var mapa_atual
var montagem := ""
var vitrine := false
var alt_vitrine := 1.6
var variante := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		peca = args[1]
	prefixo = args[2] if args.size() > 2 else peca
	if prefixo == "vitrine":
		vitrine = true
		var partes := peca.split("@")
		peca = partes[0]
		variante = partes[1] if partes.size() > 1 else ""
		prefixo = peca + ("_" + variante if variante != "" else "")
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.far = 200.0
	root.add_child(cam)
	var t: Array = _kit()["pecas"][peca]["tam"]
	var tam := maxf(6.0, maxf(float(t[0]), float(t[2])) * 2.2)
	# [nome, montagem, inclinação, giro (graus em volta de Y), largura, arame]
	vistas = [["isolada_topo", "isolada", 90.0, 0.0, tam, false],
		["isolada_50", "isolada", 50.0, 0.0, tam, false],
		["isolada_34", "isolada", 35.0, 35.0, tam, false],
		["arame_50", "isolada", 50.0, 0.0, tam, true],
		["encaixe_topo", "encaixe", 90.0, 0.0, tam * 1.9, false],
		["encaixe_50", "encaixe", 50.0, 0.0, tam * 1.9, false]]
	if vitrine:
		# enquadra pela caixa do modelo (relatorio_kit.json, Blender: z para cima)
		var rel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/arena3d/kit/relatorio_kit.json"))
		var cx: Array = rel.get(peca, {}).get("caixa", [-1, -1, 0, 1, 1, 2])
		alt_vitrine = float(cx[5])
		var lado := maxf(float(cx[3]) - float(cx[0]), float(cx[4]) - float(cx[1]))
		vistas = [["vitrine", "isolada", 35.0, 35.0, maxf(2.6, maxf(lado * 1.5, alt_vitrine * 1.45)), false]]


func _kit() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas3d/kit_modular.json"))


func _montar(tipo: String) -> void:
	if mapa_atual != null:
		mapa_atual.queue_free()
	var pecas: Array = [[peca, 0, 0, 0]]
	if tipo == "encaixe":
		pecas.append_array(ENCAIXE.get(peca, []))
	var linhas: Array = []
	for j in range(10):
		linhas.append("..........")
	var lay := {"terreno": linhas, "pecas": pecas, "spawns_ffa": [], "spawns_times": [], "loot": [],
		"zona_centro_m": [99, 99], "zonas": {}, "ligacoes": [], "mecanicas": {}}
	var f := FileAccess.open("user://qc_layout.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(lay))
	f.close()
	var kit_path := "res://data/mapas3d/kit_modular.json"
	if variante != "":
		var k := _kit()
		var pc: Dictionary = k["pecas"][peca]
		pc["modelo"] = str(pc["modelo"]).replace(".glb", "_%s.glb" % variante)
		pc.erase("variantes")
		var fk := FileAccess.open("user://qc_kit.json", FileAccess.WRITE)
		fk.store_string(JSON.stringify(k))
		fk.close()
		kit_path = "user://qc_kit.json"
	mapa_atual = MAPA.new("user://qc_layout.json", kit_path)
	root.add_child(mapa_atual)
	mapa_atual.construir()
	if vitrine:
		_fundo_neutro()
		montagem = tipo
		return
	# colisão em vermelho translúcido, rente ao chão
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(1.0, 0.1, 0.1, 0.45)
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# com teste de profundidade: o vermelho só aparece onde a colisão NÃO tem desenho por cima
	for inst in mapa_atual.instancias:
		for r in inst["rects"]:
			var rr: Rect2 = r
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(rr.size.x, 0.02, rr.size.y)
			mi.mesh = bm
			mi.material_override = vm
			mi.position = Vector3(rr.get_center().x, 0.02, rr.get_center().y)
			mapa_atual.add_child(mi)
	montagem = tipo


# vitrine: só a peça, chão cinza liso e fundo neutro (sem céu, névoa, terreno ou nuvens)
func _fundo_neutro() -> void:
	var pilha: Array = [mapa_atual]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		pilha.append_array(n.get_children())
		if n is WorldEnvironment:
			var env: Environment = (n as WorldEnvironment).environment
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.8, 0.79, 0.77)
			env.fog_enabled = false
			env.volumetric_fog_enabled = false
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.8, 0.8, 0.8)
			env.ambient_light_energy = 0.55
	for c in mapa_atual.get_children():
		if c is GeometryInstance3D or (c is Node3D and not str(c.name).begins_with(peca + "_") and not (c is Light3D) and not (c is WorldEnvironment)):
			if c is Node3D and not (c is Light3D):
				(c as Node3D).visible = false
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.6, 0.6, 0.6)
	mc.roughness = 1.0
	chao.material_override = mc
	chao.position.y = -0.002
	mapa_atual.add_child(chao)


# arame de verdade (o modo de depuração em arame não existe no renderer Compatibility):
# linhas pretas por cima de cada triângulo das malhas da peça
var _arame: Array = []


func _mostrar_arame(ligar: bool) -> void:
	for a in _arame:
		a.queue_free()
	_arame.clear()
	if not ligar:
		return
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(0.05, 0.05, 0.08)
	lm.no_depth_test = true   # mostra também as arestas de trás (inspeção da malha)
	var pilha: Array = [mapa_atual]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		pilha.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree() or mi.mesh is PlaneMesh:
			continue
		if mi.get_parent() == mapa_atual:
			continue   # chão e caixas soltas do terreno
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_LINES, lm)
		var f := mi.mesh.get_faces()
		for k in range(0, f.size(), 3):
			for e in [[0, 1], [1, 2], [2, 0]]:
				im.surface_add_vertex(f[k + e[0]])
				im.surface_add_vertex(f[k + e[1]])
		im.surface_end()
		var li := MeshInstance3D.new()
		li.mesh = im
		mi.add_child(li)
		li.position = Vector3(0, 0, 0.0)
		_arame.append(li)


func _process(_dt: float) -> bool:
	if passo >= vistas.size():
		return true
	var v: Array = vistas[passo]
	if espera == 0:
		if montagem != str(v[1]):
			_montar(str(v[1]))
		_mostrar_arame(bool(v[5]))
		var alvo := Vector3(1.5 if str(v[1]) == "encaixe" else 0.0, 0.8, 0.0)
		if vitrine:
			alvo.y = alt_vitrine * 0.45
		cam.size = float(v[4])
		var pr := deg_to_rad(float(v[2]))
		var giro := deg_to_rad(float(v[3]))
		if float(v[2]) >= 89.0:
			cam.position = alvo + Vector3(0, 60.0, 0.001)
			cam.look_at(alvo, Vector3(0, 0, -1))
		else:
			var dir := Vector3(sin(giro) * cos(pr), sin(pr), cos(giro) * cos(pr))
			cam.position = alvo + dir * 46.0
			cam.look_at(alvo, Vector3.UP)
	espera += 1
	if espera >= 4:
		var img: Image = root.get_texture().get_image()
		img.save_png(out.path_join("%s_%s.png" % [prefixo, v[0]]))
		espera = 0
		passo += 1
	return false
