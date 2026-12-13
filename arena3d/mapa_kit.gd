extends RefCounted
# KIT MODULAR DO MAPA: pecas reutilizaveis dirigidas por dados.
# Fonte unica: data/mapa_ilha_kit.json (pecas = subpartes caixa/cilindro/
# cone/esfera com material nomeado; instancias = peca + x/z + rot + escala).
# A montagem agrupa todas as subpartes por geometria+material em MultiMesh:
# 195 instancias viram ~20 desenhos, nao centenas de nos. Peca nova ou
# layout novo = editar o JSON (ou ferramentas/gerar_mapa_kit.py), sem codigo.
# O kit e so visual: colisao, visao e spawns continuam em mapa_ilha.gd.
# Excecao: as moitas (andaveis, escondem) tem posicao/tamanho lidos daqui.

const CAMINHO := "res://data/mapa_ilha_kit.json"
const GEOMETRIAS := ["caixa", "cilindro", "cone", "esfera", "anel"]


static func carregar(caminho: String = CAMINHO) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		push_warning("Mapa kit: %s nao encontrado, cenario modular desligado" % caminho)
		return {}
	var dados = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if typeof(dados) != TYPE_DICTIONARY:
		push_warning("Mapa kit: %s invalido, cenario modular desligado" % caminho)
		return {}
	return dados


# problemas de dados (peca/geometria desconhecida, campo faltando); vazio = ok
static func validar(dados: Dictionary) -> Array:
	var problemas: Array = []
	var pecas: Dictionary = dados.get("pecas", {})
	if pecas.is_empty():
		problemas.append("kit sem pecas")
	for nome in pecas:
		var subs: Array = pecas[nome].get("subpartes", [])
		if subs.is_empty() and str(pecas[nome].get("modelo", "")) == "":
			problemas.append("peca %s sem subpartes nem modelo" % nome)
		if str(pecas[nome].get("modelo", "")) != "" and not ResourceLoader.exists(str(pecas[nome]["modelo"])):
			problemas.append("peca %s: modelo %s nao existe" % [nome, pecas[nome]["modelo"]])
		for s in subs:
			if not GEOMETRIAS.has(str(s.get("geo", ""))):
				problemas.append("peca %s: geometria %s desconhecida" % [nome, s.get("geo", "?")])
			if str(s.get("mat", "")) == "":
				problemas.append("peca %s: subparte sem material" % nome)
	for inst in dados.get("instancias", []):
		if not pecas.has(str(inst.get("peca", ""))):
			problemas.append("instancia de peca desconhecida: %s" % inst.get("peca", "?"))
	return problemas


# moitas de gameplay a partir das instancias: [x, z, largura, profundidade]
static func moitas_de(dados: Dictionary) -> Array:
	var saida: Array = []
	for inst in dados.get("instancias", []):
		if str(inst.get("peca", "")) == "moita":
			var esc = inst.get("escala", 1.0)
			var l := 1.0
			var p := 1.0
			if typeof(esc) == TYPE_ARRAY and esc.size() >= 3:
				l = float(esc[0])
				p = float(esc[2])
			elif typeof(esc) == TYPE_FLOAT or typeof(esc) == TYPE_INT:
				l = float(esc)
				p = float(esc)
			saida.append([float(inst.get("x", 0.0)), float(inst.get("z", 0.0)), l, p])
	return saida


func _geometria(geo: String) -> Mesh:
	match geo:
		"cilindro":
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 14
			return c
		"cone":
			var c := CylinderMesh.new()
			c.top_radius = 0.02
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 12
			return c
		"anel":
			# anel plano de diametro 1 m (tam = [diametro, altura_relativa, diametro])
			var a := TorusMesh.new()
			a.inner_radius = 0.485
			a.outer_radius = 0.5
			a.rings = 64
			a.ring_segments = 8
			return a
		"esfera":
			var e := SphereMesh.new()
			e.radius = 0.5
			e.height = 1.0
			e.radial_segments = 14
			e.rings = 8
			return e
		_:
			var b := BoxMesh.new()
			b.size = Vector3.ONE
			return b


func _vec3(v, padrao: Vector3) -> Vector3:
	if typeof(v) == TYPE_ARRAY and v.size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return padrao


func _escala(v) -> Vector3:
	if typeof(v) == TYPE_ARRAY and v.size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
		return Vector3.ONE * float(v)
	return Vector3.ONE


# monta o kit como filho de `pai`; mat_fn(nome) -> Material (mapa_ilha._mat,
# para reusar texturas e o veu da zona). Retorna estatisticas p/ teste/print.
func construir(pai: Node3D, dados: Dictionary, mat_fn: Callable, veu: Material = null) -> Dictionary:
	var pecas: Dictionary = dados.get("pecas", {})
	var grupos := {}   # "geo|mat" -> Array[Transform3D]
	var modelos := {}  # peca com GLB -> Array[Transform3D]
	var por_peca := {}
	var total_sub := 0
	for inst in dados.get("instancias", []):
		var nome := str(inst.get("peca", ""))
		if not pecas.has(nome):
			continue
		por_peca[nome] = int(por_peca.get(nome, 0)) + 1
		var base := Transform3D(
			Basis(Vector3.UP, deg_to_rad(float(inst.get("rot", 0.0)))).scaled(_escala(inst.get("escala", 1.0))),
			Vector3(float(inst.get("x", 0.0)), float(inst.get("y", 0.0)), float(inst.get("z", 0.0))))
		if str(pecas[nome].get("modelo", "")) != "":
			if not modelos.has(nome):
				modelos[nome] = []
			modelos[nome].append(base)
			total_sub += 1
			continue
		for s in pecas[nome].get("subpartes", []):
			var rot := _vec3(s.get("rot", [0, 0, 0]), Vector3.ZERO)
			var local := Transform3D(
				Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
					.scaled(_vec3(s.get("tam", [1, 1, 1]), Vector3.ONE)),
				_vec3(s.get("pos", [0, 0, 0]), Vector3.ZERO))
			var chave := "%s|%s" % [str(s.get("geo", "caixa")), str(s.get("mat", ""))]
			if not grupos.has(chave):
				grupos[chave] = []
			grupos[chave].append(base * local)
			total_sub += 1
	var raiz := Node3D.new()
	raiz.name = "KitModular"
	pai.add_child(raiz)
	for chave in grupos:
		var partes: PackedStringArray = chave.split("|")
		var lista: Array = grupos[chave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _geometria(partes[0])
		mm.instance_count = lista.size()
		for i in range(lista.size()):
			mm.set_instance_transform(i, lista[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Kit_" + chave.replace("|", "_")
		mmi.multimesh = mm
		mmi.material_override = mat_fn.call(partes[1])
		# instancias espalhadas pela ilha inteira: sem caixa larga o Godot
		# cortaria o grupo inteiro quando a origem sai da tela
		mmi.custom_aabb = AABB(Vector3(-70, -6, -70), Vector3(140, 40, 140))
		raiz.add_child(mmi)
	var n_multimesh := grupos.size()
	for nome in modelos:
		n_multimesh += _montar_modelo(raiz, nome, str(pecas[nome]["modelo"]), modelos[nome], veu)
	return {"instancias": dados.get("instancias", []).size(),
		"subpartes": total_sub, "multimeshes": n_multimesh, "por_peca": por_peca}


# peca de modelo GLB (asset livre transformado, ver manifesto): um MultiMesh
# por superficie da malha, material proprio do GLB + veu da zona por cima
func _montar_modelo(raiz: Node3D, nome: String, caminho: String, lista: Array, veu: Material) -> int:
	var cena = load(caminho) as PackedScene
	if cena == null:
		push_warning("Mapa kit: modelo %s nao carregou" % caminho)
		return 0
	var inst = cena.instantiate()
	var achado := _achar_malha(inst, Transform3D.IDENTITY)
	if achado.is_empty():
		inst.free()
		push_warning("Mapa kit: modelo %s sem malha" % caminho)
		return 0
	var mi: MeshInstance3D = achado[0]
	var transf_no: Transform3D = achado[1]
	var malha: Mesh = mi.mesh
	var feitos := 0
	for sup in range(malha.get_surface_count()):
		var nova := ArrayMesh.new()
		nova.add_surface_from_arrays(malha.surface_get_primitive_type(sup),
			malha.surface_get_arrays(sup))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = nova
		mm.instance_count = lista.size()
		for i in range(lista.size()):
			mm.set_instance_transform(i, lista[i] * transf_no)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Kit_%s_%d" % [nome, sup]
		mmi.multimesh = mm
		var mat: Material = malha.surface_get_material(sup)
		if mat != null:
			mat = mat.duplicate()
			if veu != null:
				mat.next_pass = veu
			mmi.material_override = mat
		mmi.custom_aabb = AABB(Vector3(-70, -6, -70), Vector3(140, 40, 140))
		raiz.add_child(mmi)
		feitos += 1
	inst.free()
	return feitos


func _achar_malha(no: Node, acumulado: Transform3D) -> Array:
	var t := acumulado
	if no is Node3D:
		t = acumulado * (no as Node3D).transform
	if no is MeshInstance3D:
		return [no, t]
	for filho in no.get_children():
		var r := _achar_malha(filho, t)
		if not r.is_empty():
			return r
	return []
