extends Node3D
# LANTERNA E RAMO DE LÍRIOS DO MORI. Só desenho: a regra é de herois/skills_mori.gd e o estado vem de m.chg_t.
# A lanterna plantada no chão é a mesma do cinto dele, recortada do próprio modelo: mesma malha, mesma pintura.
# Skin com modelo próprio leva a lanterna dela; na Grand Circus o ramo vira cordão de lâmpadas (circo no shader).
# Um ramo de lírios sai da lanterna, no cinto ou no chão, até cada um que está no Elo. Medidas em metros.

const SM := preload("res://herois/skills_mori.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const Brilho := preload("res://arena3d/brilho_heroi.gd")
const FIO := preload("res://shaders/mori_elo.gdshader")
const LUZ := Color(1.0, 0.72, 0.34)
const NASCE_S := 0.22

static var _pecas := {}            # modelo -> [lanterna recortada com a base no zero, pintura]

var _conjuntos: Array = []        # um por Mori na partida


## Triângulos presos só ao osso da lanterna, com a base no chão. Devolve [malha, pintura]. Feito uma vez por modelo.
static func lanterna_de(skin: String) -> Array:
	var modelo := str(SKINS.dados("mori", skin).get("modelo", ""))
	if modelo == "":
		modelo = str(JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["mori"]["modelo"])
	if not _pecas.has(modelo):
		_pecas[modelo] = _recortar(modelo)
	return _pecas[modelo]


static func _recortar(modelo: String) -> Array:
	var out := [null, null]
	var cena := (load(modelo) as PackedScene).instantiate()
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
		out[0] = ArrayMesh.new()
		out[0].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fora)
		out[1] = mi.mesh.surface_get_material(0)
		break
	cena.free()
	return out


func _montar() -> Dictionary:
	var lanterna := Node3D.new()
	add_child(lanterna)
	var corpo := MeshInstance3D.new()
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
	var area := MeshInstance3D.new()     # até onde a luz alcança o Mori: véu leve com a beira acesa
	area.mesh = PlaneMesh.new()
	var veu := StandardMaterial3D.new()
	veu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veu.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veu.albedo_texture = _beira()
	veu.albedo_color = Color(LUZ, 0.0)
	area.material_override = veu
	area.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(area)
	return {"lanterna": lanterna, "corpo": corpo, "skin": "?", "halo": halo.material_override, "area": area, "fios": [], "idade": 0.0}


func _novo_fio() -> Dictionary:
	var fita := QuadMesh.new()           # a posição de verdade sai do shader
	fita.size = Vector2.ONE
	fita.subdivide_width = 12
	var fio := MeshInstance3D.new()
	fio.mesh = fita
	var mat := ShaderMaterial.new()
	mat.shader = FIO
	mat.set_shader_parameter("cor", LUZ)
	fio.material_override = mat
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fio.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 20, 80))
	add_child(fio)
	return {"no": fio, "mat": mat, "de": null, "a": 0.0}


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


static var _tex_beira: GradientTexture2D
static func _beira() -> GradientTexture2D:
	if _tex_beira == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.93, 0.96, 0.98, 1.0])
		_tex_beira = GradientTexture2D.new()
		_tex_beira.gradient = g
		_tex_beira.fill = GradientTexture2D.FILL_RADIAL
		_tex_beira.fill_from = Vector2(0.5, 0.5)
		_tex_beira.fill_to = Vector2(1.0, 0.5)
		_tex_beira.width = 512
		_tex_beira.height = 512
	return _tex_beira


## Uma vez por quadro. `ve` diz se o corpo do lutador aparece nesta tela: o fio não entrega quem está escondido.
func atualizar(sim, mundo: Callable, ve: Callable, dt: float) -> void:
	var n := 0
	for m in sim.P:
		if m.cls != "mori" or sim.fora_da_tela(m):
			continue
		if n >= _conjuntos.size():
			_conjuntos.append(_montar())
		var c: Dictionary = _conjuntos[n]
		n += 1
		var skin: String = SKINS.na_luta(sim, m)
		if c["skin"] != skin:
			c["skin"] = skin
			var peca := lanterna_de(skin)
			(c["corpo"] as MeshInstance3D).mesh = peca[0]
			(c["corpo"] as MeshInstance3D).material_override = peca[1]
		var no: Node3D = c["lanterna"]
		var area: MeshInstance3D = c["area"]
		var plantada: bool = SM.tem_lanterna(m)
		c["idade"] = c["idade"] + dt if plantada else 0.0
		no.visible = plantada
		area.visible = plantada
		var ligados: Array = []
		var luz := no.position + Vector3(0, 0.45, 0)
		if plantada:
			var S: Dictionary = sim.sk(m, "e")
			var x := SM.tempo(m, "ml_x")
			var y := SM.tempo(m, "ml_y")
			no.position = mundo.call(x, y)
			var k := clampf(c["idade"] / NASCE_S, 0.0, 1.0)
			no.scale = Vector3.ONE * (k * (1.0 + 0.35 * sin(k * PI)))
			var vida := clampf(SM.tempo(m, "ml_v") / maxf(1.0, m.maxhp * float(S.get("vida_lanterna", 0.2))), 0.0, 1.0)
			(c["halo"] as ShaderMaterial).set_shader_parameter("forca", 0.45 + 0.55 * vida)   # quase quebrando, quase apagada
			var raio_m := no.position.distance_to(mundo.call(x + float(S.get("raio", 200.0)), y))
			(area.mesh as PlaneMesh).size = Vector2.ONE * raio_m * 2.0
			area.scale = Vector3.ONE * (0.4 + 0.6 * k)
			area.position = no.position + Vector3(0, 0.06, 0)
			var some := clampf(SM.tempo(m, "ml") / 0.3, 0.0, 1.0)
			(area.material_override as StandardMaterial3D).albedo_color.a = 0.75 * k * some
			luz = no.position + Vector3(0, 0.45, 0)
			ligados = SM.ligados(sim, m).filter(func(o): return ve.call(o))
		elif SM.elo_aceso(m) and ve.call(m):
			luz = mundo.call(m.x, m.y) + Vector3(0, 0.95, 0)
			ligados = SM.ligados(sim, m).filter(func(o): return o != m and ve.call(o))
		_fios(c, ligados, luz, mundo, dt)
	for i in range(n, _conjuntos.size()):
		(_conjuntos[i]["lanterna"] as Node3D).visible = false
		(_conjuntos[i]["area"] as Node3D).visible = false
		_fios(_conjuntos[i], [], Vector3.ZERO, mundo, dt)


# um fio da lanterna até cada ligado; some aos poucos quando o elo quebra
func _fios(c: Dictionary, ligados: Array, luz: Vector3, mundo: Callable, dt: float) -> void:
	var fios: Array = c["fios"]
	for o in ligados:
		if not fios.any(func(f): return f["de"] == o):
			var livre: Array = fios.filter(func(f): return f["de"] == null)
			var f: Dictionary = livre[0] if not livre.is_empty() else _novo_fio()
			if livre.is_empty():
				fios.append(f)
			f["de"] = o
	for f in fios:
		var ligado: bool = f["de"] != null and ligados.has(f["de"])
		f["a"] = move_toward(f["a"], 1.0 if ligado else 0.0, dt * 6.0)
		(f["no"] as Node3D).visible = f["a"] > 0.01
		if ligado:
			f["mat"].set_shader_parameter("de", mundo.call(f["de"].x, f["de"].y) + Vector3(0, 1.0, 0))
			f["mat"].set_shader_parameter("ate", luz)
		elif f["a"] <= 0.01:
			f["de"] = null
		f["mat"].set_shader_parameter("circo", 1.0 if c["skin"] == "circo" else 0.0)
		f["mat"].set_shader_parameter("ativo", f["a"])
