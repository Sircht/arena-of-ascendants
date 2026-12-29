extends Node3D
# LÂMINAS DO GRAVION fora do corpo dele: voando, cravadas, voltando e caindo na ult; a esfera do Q, a onda da ult e a
# marca. Só desenho: a regra é de herois/skills_gravion.gd. Todas as lâminas da partida são uma chamada de desenho
# (MultiMesh), com a malha recortada do próprio modelo. Medidas em metros.

const SG := preload("res://herois/skills_gravion.gd")
const ESFERA := preload("res://shaders/gravion_esfera.gdshader")
const MAX := 72
const ALIADO := Color(0.30, 0.62, 1.0, 0.55)
const INIMIGO := Color(1.0, 0.27, 0.22, 0.60)
const DE_FRENTE := Vector3(0, 0.35, 1.0)   # a chapa das cravadas olha para a câmera: de lado ela some
const ORIGEM := Vector3(2.0, 1.0, 0.0)     # onde a lam_1 fica no molde (ferramentas/gravion/modelo.py)

static var _malha: ArrayMesh
static var _pintura: Material

var _laminas: MultiMesh
var _discos: MultiMesh      # luz no chão sob cada lâmina cravada: azul do time, vermelha do inimigo
var _esferas: Array = []
var _marcas: Array = []
var _n := 0
var _d := 0


## Triângulos presos só ao osso da primeira lâmina. Feito uma vez.
static func _recortar() -> void:
	var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["gravion"]
	var cena := (load(str(H["modelo"])) as PackedScene).instantiate()
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).contains("Laminas"):
			continue
		var a: Array = mi.mesh.surface_get_arrays(0)
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in range(0, idx.size(), 3):
			if absf(pos[idx[t]].x - ORIGEM.x) > 0.29:   # as outras cinco ficam 60 cm ao lado
				continue
			for k in 3:
				var v := idx[t + k]
				st.set_normal(nor[v])
				st.set_uv(uv[v])
				st.add_vertex(pos[v] - ORIGEM)
		st.index()
		_malha = st.commit()
		_pintura = mi.mesh.surface_get_material(0).duplicate()
		_pintura.albedo_color = Color(0.60, 0.60, 0.68)   # o sol da arena estoura o aço solto
		break
	cena.free()


func _init() -> void:
	if _malha == null:
		_recortar()
	_laminas = _multi(_malha, _pintura)
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * 1.5
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	luz.vertex_color_use_as_albedo = true
	luz.albedo_texture = _anel()
	_discos = _multi(disco, luz, true)


func _multi(malha: Mesh, mat: Material, cores := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cores
	mm.mesh = malha
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-120, -10, -120), Vector3(240, 40, 240))
	add_child(no)
	return mm


static func _anel() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.30, 0.36, 0.42, 0.5])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Lâmina com a ponta para `dir`; `chapa` = para onde a parte larga olha.
func _por(pos: Vector3, dir: Vector3, chapa: Vector3, escala: float) -> void:
	if _n >= MAX:
		return
	var z := dir.normalized()
	var x := chapa.cross(z)
	x = x.normalized() if x.length() > 0.01 else z.cross(Vector3.RIGHT).normalized()
	_laminas.set_instance_transform(_n, Transform3D(Basis(x, z.cross(x), z).scaled_local(Vector3.ONE * escala), pos))
	_n += 1


func _luz_no_chao(pe: Vector3, cor: Color, escala: float) -> void:
	if _d >= MAX:
		return
	_discos.set_instance_transform(_d, Transform3D(Basis.IDENTITY.scaled(Vector3(escala, 1, escala)), pe + Vector3(0, 0.06, 0)))
	_discos.set_instance_color(_d, cor)
	_d += 1


func _no_da_lista(lista: Array, i: int, criar: Callable) -> MeshInstance3D:
	if i >= lista.size():
		var no: MeshInstance3D = criar.call()
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
		lista.append(no)
	lista[i].visible = true
	return lista[i]


func _nova_esfera() -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radial_segments = 20
	bola.rings = 10
	bola.radius = 0.5
	bola.height = 1.0
	no.mesh = bola
	var mat := ShaderMaterial.new()
	mat.shader = ESFERA
	no.material_override = mat
	return no


func _nova_marca() -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var gema := SphereMesh.new()      # quatro lados e um anel: um losango
	gema.radial_segments = 4
	gema.rings = 1
	gema.radius = 0.20
	gema.height = 0.62
	no.mesh = gema
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.72, 0.28)
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.32, 1.0)
	mat.emission_energy_multiplier = 0.9
	no.material_override = mat
	return no


## Uma vez por quadro. `ve` diz se o corpo do lutador aparece nesta tela.
func atualizar(sim, mundo: Callable, ve: Callable) -> void:
	_n = 0
	_d = 0
	var agora: float = sim.gtime
	var eu = sim.P[0] if not sim.P.is_empty() else null
	var meu: int = sim.visao_time()
	for m in sim.P:
		if m.cls != "gravion" or m.gravion_laminas.is_empty() or sim.fora_da_tela(m):
			continue
		var mira: Array = SG.lamina_do_shift(sim, m) if m == eu else []
		for l in m.gravion_laminas:
			if l.size() > 5:
				var p := SG.na_volta(l, m, agora - l[5])
				var onde: Vector3 = mundo.call(p.x, p.y) + Vector3(0, 1.0, 0)
				var para: Vector3 = mundo.call(m.x, m.y) + Vector3(0, 1.01, 0.01) - onde
				_por(onde, para, Vector3.UP, 1.35)
				continue
			if m.team != meu and not sim.ponto_visto_por(meu, l[0], l[1]):
				continue
			var pe: Vector3 = mundo.call(l[0], l[1])
			var idade := agora - float(l[3])
			if idade < 0.0:   # lançada pelo Shift, ainda no ar: sai da mão e desce até o ponto
				var ida := clampf(1.0 + idade / maxf(0.05, float(sim.sk(m, "s").get("voo_lamina", 0.2))), 0.0, 1.0)
				var mao: Vector3 = mundo.call(m.x, m.y) + Vector3(0, 1.3, 0)
				var rumo: Vector3 = pe - mao
				_por(mao + rumo * ida, rumo, DE_FRENTE, 1.45)
				continue
			var resta := float(l[4]) - agora
			var k := clampf(idade / 0.10, 0.0, 1.0)
			var some := clampf(resta / 0.30, 0.0, 1.0)
			var deita := Vector3(cos(l[2]), 0, sin(l[2]))
			var treme := sin(agora * 60.0) * 0.10 * clampf(1.0 - idade / 0.25, 0.0, 1.0)
			var dir := Vector3.DOWN + deita * (0.26 + treme)
			var destaque: bool = not mira.is_empty() and mira[3] == l[3]
			_por(pe - dir.normalized() * (1.15 + (1.0 - k) * 1.2), dir, DE_FRENTE, (1.75 if destaque else 1.55) * maxf(0.05, some))
			var cor := ALIADO if m.team == meu else INIMIGO
			if destaque:
				cor = Color(1.0, 0.84, 0.36, 0.95)
			_luz_no_chao(pe, Color(cor, cor.a * some * k), 1.25 if destaque else 0.85)
	var e := 0
	for p in sim.na_tela(sim.proj):
		if not p is Dictionary or p.get("o") == null or p["o"].cls != "gravion":
			continue
		if p["o"].team != meu and not sim.ponto_visto_por(meu, p["x"], p["y"]):
			continue
		var onde: Vector3 = mundo.call(p["x"], p["y"])
		var dir := Vector3(p["vx"], 0, p["vy"])
		match str(p["src"]):
			"b":
				var gira := agora * 22.0 + float(p["id"])
				_por(onde + Vector3(0, 1.15, 0), dir, Vector3(0, cos(gira), 0) + dir.normalized().cross(Vector3.UP) * sin(gira), 1.35)
			"q", "r":
				var no := _no_da_lista(_esferas, e, _nova_esfera)
				e += 1
				var tam := (1.05 if str(p["src"]) == "q" else 1.9) * float(p.get("tam_carta", 1.0))
				no.position = onde + Vector3(0, 1.0, 0)
				no.scale = Vector3(tam, tam * (1.0 if str(p["src"]) == "q" else 0.7), tam)
	for a in sim.na_tela(sim.areas):
		if a.get("o") != null and str(a.get("efx", "")) == "gravion/r_queda" and not bool(a.get("done", false)):
			_cair(a, mundo, ve)
	var q := 0
	for t in sim.P:
		if t.hp > 0.0 and agora < t.gravion_marca_ate and ve.call(t):
			var no := _no_da_lista(_marcas, q, _nova_marca)
			q += 1
			no.position = mundo.call(t.x, t.y) + Vector3(0, 3.05 + sin(agora * 5.0) * 0.06, 0)
			no.rotation.y = agora * 3.0
	_laminas.visible_instance_count = _n
	_discos.visible_instance_count = _d
	for i in range(e, _esferas.size()):
		_esferas[i].visible = false
	for i in range(q, _marcas.size()):
		_marcas[i].visible = false


# as seis lâminas rodam no alto e caem juntas no fim da Suspensão
func _cair(a: Dictionary, mundo: Callable, _ve: Callable) -> void:
	var dura := maxf(0.1, float(a["delay"]))
	var t := float(a["t"])
	var cai := clampf((t - dura + 0.13) / 0.13, 0.0, 1.0)
	var sobe := clampf(t / 0.3, 0.0, 1.0)
	var centro: Vector3 = mundo.call(a["x"], a["y"])
	var raio: float = (mundo.call(a["x"] + float(a["r"]) * 0.62, a["y"]) - centro).length()
	var giro := (1.0 - t / dura) * 5.0
	for i in 6:
		var ang := TAU * i / 6.0 + giro
		var fora := Vector3(cos(ang), 0, sin(ang))
		_por(centro + fora * raio + Vector3(0, lerpf(1.0 + 3.4 * sobe, 1.1, cai * cai), 0), Vector3.DOWN - fora * 0.30, DE_FRENTE, 1.6 * maxf(0.2, sobe))
