extends Node3D
# LANTERNA E FIO DE LUZ DO MORI. Só desenho: a regra é de herois/skills_mori.gd e o estado vem de m.chg_t e m.mori_elo.
# A lanterna plantada no chão é a mesma do cinto dele, recortada do próprio modelo: mesma malha, mesma pintura.
# O fio liga o Mori ao aliado do Elo ou à lanterna no chão. Medidas em metros.

const SM := preload("res://herois/skills_mori.gd")
const Brilho := preload("res://arena3d/brilho_heroi.gd")
const FIO := preload("res://shaders/runa_fio.gdshader")
const LUZ := Color(1.0, 0.72, 0.34)
const NASCE_S := 0.22

static var _malha: ArrayMesh      # lanterna recortada do modelo, base no zero
static var _pintura: Material

var _conjuntos: Array = []        # um por Mori na partida


## Triângulos presos só ao osso da lanterna, com a base no chão. Feito uma vez.
static func _recortar() -> void:
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["mori"]
	var cena := (load(str(H["modelo"])) as PackedScene).instantiate()
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		var pele: Skin = mi.skin
		var osso := -1
		for i in pele.get_bind_count():
			if str(pele.get_bind_name(i)) == "lanterna_1":
				osso = i
		var a: Array = mi.mesh.surface_get_arrays(0)
		var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var ossos: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if osso < 0 or pos.is_empty():
			continue
		var por := ossos.size() / pos.size()
		var novo := {}
		var fora: Array = []
		fora.resize(Mesh.ARRAY_MAX)
		var np := PackedVector3Array()
		var nn := PackedVector3Array()
		var nu := PackedVector2Array()
		var ni := PackedInt32Array()
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var dela := true
			for k in 3:
				var v := idx[t + k]
				var soma := 0.0
				for w in por:
					if ossos[v * por + w] == osso:
						soma += pesos[v * por + w]
				dela = dela and soma > 0.99
			if not dela:
				continue
			for k in 3:
				var v := idx[t + k]
				if not novo.has(v):
					novo[v] = np.size()
					np.append(pos[v])
					nn.append((a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[v])
					nu.append((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[v])
				ni.append(novo[v])
		if np.is_empty():
			continue
		var caixa := AABB(np[0], Vector3.ZERO)
		for p in np:
			caixa = caixa.expand(p)
		var base := Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
		for i in np.size():
			np[i] -= base
		fora[Mesh.ARRAY_VERTEX] = np
		fora[Mesh.ARRAY_NORMAL] = nn
		fora[Mesh.ARRAY_TEX_UV] = nu
		fora[Mesh.ARRAY_INDEX] = ni
		_malha = ArrayMesh.new()
		_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fora)
		_pintura = mi.mesh.surface_get_material(0)
		break
	cena.free()


func _montar() -> Dictionary:
	if _malha == null:
		_recortar()
	var lanterna := Node3D.new()
	add_child(lanterna)
	var corpo := MeshInstance3D.new()
	corpo.mesh = _malha
	corpo.material_override = _pintura
	corpo.scale = Vector3.ONE * 2.1      # no cinto é miudeza; no chão tem de ler de longe
	lanterna.add_child(corpo)
	var halo := Brilho.criar(Color(LUZ, 0.85), 1.25, 0.14)
	halo.position.y = 0.42
	lanterna.add_child(halo)
	var poca := MeshInstance3D.new()     # a luz que ela derrama no chão
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * 3.4
	poca.mesh = disco
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	luz.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	luz.albedo_texture = _degrade()
	luz.albedo_color = Color(LUZ, 0.38)
	poca.material_override = luz
	poca.position.y = 0.05
	poca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lanterna.add_child(poca)
	var fita := QuadMesh.new()           # a posição de verdade sai do shader
	fita.size = Vector2.ONE
	fita.subdivide_width = 12
	var fio := MeshInstance3D.new()
	fio.mesh = fita
	var mat := ShaderMaterial.new()
	mat.shader = FIO
	mat.set_shader_parameter("cor", LUZ)
	mat.set_shader_parameter("largura", 0.34)
	fio.material_override = mat
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fio.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 20, 80))
	add_child(fio)
	return {"lanterna": lanterna, "halo": halo.material_override, "fio": fio, "mat": mat, "idade": 0.0, "a": 0.0}


static var _tex: GradientTexture2D
static func _degrade() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 64
		_tex.height = 64
	return _tex


## Uma vez por quadro. `ve` diz se o corpo do lutador aparece nesta tela: o fio não entrega quem está escondido.
func atualizar(sim, mundo: Callable, ve: Callable, dt: float) -> void:
	var n := 0
	for m in sim.P:
		if m.cls != "mori":
			continue
		if n >= _conjuntos.size():
			_conjuntos.append(_montar())
		var c: Dictionary = _conjuntos[n]
		n += 1
		var no: Node3D = c["lanterna"]
		var plantada: bool = SM.tem_lanterna(m)
		c["idade"] = c["idade"] + dt if plantada else 0.0
		no.visible = plantada
		var ate := Vector3.INF
		if plantada:
			no.position = mundo.call(SM.tempo(m, "ml_x"), SM.tempo(m, "ml_y"))
			var k := clampf(c["idade"] / NASCE_S, 0.0, 1.0)
			no.scale = Vector3.ONE * (k * (1.0 + 0.35 * sin(k * PI)))
			var vida := clampf(SM.tempo(m, "ml_v") / maxf(1.0, m.maxhp * float(sim.sk(m, "e").get("vida_lanterna", 0.08))), 0.0, 1.0)
			(c["halo"] as ShaderMaterial).set_shader_parameter("forca", 0.45 + 0.55 * vida)   # quase quebrando, quase apagada
			ate = no.position + Vector3(0, 0.45, 0)
		elif m.mori_elo != null and ve.call(m.mori_elo):
			ate = mundo.call(m.mori_elo.x, m.mori_elo.y) + Vector3(0, 1.15, 0)
		var liga: bool = ate != Vector3.INF and ve.call(m)
		c["a"] = move_toward(c["a"], 1.0 if liga else 0.0, dt * 6.0)
		var fio: MeshInstance3D = c["fio"]
		fio.visible = c["a"] > 0.01 and (liga or fio.visible)
		if fio.visible:
			var mat: ShaderMaterial = c["mat"]
			mat.set_shader_parameter("ativo", c["a"] * 0.8)
			if liga:
				mat.set_shader_parameter("de", mundo.call(m.x, m.y) + Vector3(0, 0.95, 0))
				mat.set_shader_parameter("ate", ate)
	for i in range(n, _conjuntos.size()):
		(_conjuntos[i]["lanterna"] as Node3D).visible = false
		(_conjuntos[i]["fio"] as Node3D).visible = false
