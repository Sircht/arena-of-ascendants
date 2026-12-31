extends Node3D
# LÂMINAS DO GRAVION fora do corpo dele: voando, cravadas, voltando e caindo na ult; a Estilete guiada do Q, a onda da ult e a
# marca. Só desenho: a regra é de herois/skills_gravion.gd. Todas as lâminas da partida são uma chamada de desenho
# (MultiMesh), com a mesma Estilete do leque. Medidas em metros.

const SG := preload("res://herois/skills_gravion.gd")
const GUMES := preload("res://shaders/gravion_gumes.gdshader")
enum Desenho { RASTRO, ENCAIXE, ONDA, TRACAO, SUSPENSAO, CONTROLE, IMBUIR }
const MAX := 72
const ALIADO := Color(0.30, 0.62, 1.0, 0.55)
const INIMIGO := Color(1.0, 0.27, 0.22, 0.60)
const DE_FRENTE := Vector3(0, 0.35, 1.0)   # a chapa das cravadas olha para a câmera: de lado ela some

static var _malha: ArrayMesh
static var _pintura: Material

var _laminas: MultiMesh
var _gumes: MultiMesh
var _marcas: Array = []
var _n := 0
var _d := 0


static func estilete() -> ArrayMesh:
	if _malha == null:
		_malha = preload("res://assets/gravion/efeitos/estilete.gd").new().criar()
		_pintura = _malha.surface_get_material(0)
	return _malha


## Mantém o Skin e os seis ossos originais. As lâminas usam uma só superfície.
static func equipar(skel: Skeleton3D) -> void:
	var mi := skel.get_node_or_null("Gravion_Laminas") as MeshInstance3D
	if mi == null or mi.skin == null:
		return
	var a := estilete().surface_get_arrays(0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var osso := skel.find_bone("lam_"+str(i+1))
		if osso < 0:
			return
		var bind := -1
		for j in mi.skin.get_bind_count():
			if mi.skin.get_bind_bone(j)==osso or mi.skin.get_bind_name(j)==skel.get_bone_name(osso):
				bind=j
				break
		if bind < 0:
			push_error("Sem bind para lam_"+str(i+1))
			return
		var pose := mi.skin.get_bind_pose(bind).affine_inverse()
		for v in a[Mesh.ARRAY_INDEX]:
			st.set_bones(PackedInt32Array([bind,0,0,0]))
			st.set_weights(PackedFloat32Array([1,0,0,0]))
			st.set_color(a[Mesh.ARRAY_COLOR][v])
			st.set_normal(pose.basis*a[Mesh.ARRAY_NORMAL][v])
			st.add_vertex(pose*a[Mesh.ARRAY_VERTEX][v])
	st.index()
	mi.mesh = st.commit()
	mi.mesh.surface_set_material(0, _pintura)
	mi.set_surface_override_material(0, null)


func _init() -> void:
	if _malha == null:
		estilete()
	_laminas = _multi(_malha, _pintura)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = GUMES
	_gumes = _multi(plano, mat, true)


func _multi(malha: Mesh, mat: Material, cores := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cores
	mm.use_custom_data = cores
	mm.mesh = malha
	mm.instance_count = MAX * 2 if cores else MAX
	mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-120, -10, -120), Vector3(240, 40, 240))
	add_child(no)
	return mm


func _efeito(tipo: Desenho, pos: Vector3, dir: Vector3, comprimento: float, largura: float, cor: Color, fase := 0.0, forca := 1.0) -> void:
	if _d >= _gumes.instance_count or comprimento < 0.01 or forca <= 0.0:
		return
	var x := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.RIGHT
	var z := x.cross(Vector3.UP)
	if z.length_squared() < 0.001:
		z = Vector3.RIGHT
	z = z.normalized()
	var base := Basis(x * comprimento, z.cross(x), z * largura)
	_gumes.set_instance_transform(_d, Transform3D(base, pos))
	_gumes.set_instance_color(_d, cor)
	_gumes.set_instance_custom_data(_d, Color(float(tipo), fase, forca, 1.0))
	_d += 1


func _rastro(pos: Vector3, dir: Vector3, comprimento: float, largura: float, cor: Color) -> void:
	_efeito(Desenho.RASTRO, pos - dir.normalized() * comprimento * 0.5, dir, comprimento, largura, cor)


## Lâmina com a ponta para `dir`; `chapa` = para onde a parte larga olha.
func _por(pos: Vector3, dir: Vector3, chapa: Vector3, escala: float) -> void:
	if _n >= MAX:
		return
	var z := dir.normalized()
	var x := chapa.cross(z)
	x = x.normalized() if x.length() > 0.01 else z.cross(Vector3.RIGHT).normalized()
	_laminas.set_instance_transform(_n, Transform3D(Basis(x, z.cross(x), z).scaled_local(Vector3.ONE * escala), pos))
	_n += 1


func _no_da_lista(lista: Array, i: int, criar: Callable) -> MeshInstance3D:
	if i >= lista.size():
		var no: MeshInstance3D = criar.call()
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
		lista.append(no)
	lista[i].visible = true
	return lista[i]


func _nova_marca() -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var gema := SphereMesh.new()      # quatro lados e um anel: um losango
	gema.radial_segments = 4
	gema.rings = 1
	gema.radius = 0.20
	gema.height = 0.62
	no.mesh = gema
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.87, 0.44, 0.065)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.49, 0.07)
	mat.emission_energy_multiplier = 0.48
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
		var equipe := ALIADO if m.team == meu else INIMIGO
		if m.dash > 0.0 and ve.call(m):
			var inicio: Vector3 = mundo.call(m.x, m.y)
			var fim: Vector3 = mundo.call(m.x + m.dvx * m.dash, m.y + m.dvy * m.dash)
			var eixo := fim - inicio
			_efeito(Desenho.TRACAO, (inicio+fim)*0.5 + Vector3.UP*0.7, eixo, eixo.length(), 1.1, equipe, agora*9.0)
			_rastro(inicio + Vector3.UP, eixo, 2.1, 1.3, equipe)
		var mira: Array = SG.lamina_do_shift(sim, m) if m == eu else []
		for l in m.gravion_laminas:
			if l.size() > 5:
				var p := SG.na_volta(l, m, agora - l[5])
				var onde: Vector3 = mundo.call(p.x, p.y) + Vector3(0, 1.0, 0)
				var para: Vector3 = mundo.call(m.x, m.y) + Vector3(0, 1.01, 0.01) - onde
				var anterior := SG.na_volta(l, m, agora - l[5] - 0.085)
				var cauda: Vector3 = mundo.call(anterior.x, anterior.y) + Vector3.UP
				_rastro(onde, onde - cauda, onde.distance_to(cauda), 0.76, equipe)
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
				_rastro(mao + rumo * ida, rumo, minf(ida*rumo.length(), 1.7), 0.62, equipe)
				_por(mao + rumo * ida, rumo, DE_FRENTE, 1.45)
				continue
			var resta := float(l[4]) - agora
			var k := clampf(idade / 0.07, 0.0, 1.0)
			var some := clampf(resta / 0.30, 0.0, 1.0)
			var deita := Vector3(cos(l[2]), 0, sin(l[2]))
			var treme := sin(agora * 60.0) * 0.10 * clampf(1.0 - idade / 0.25, 0.0, 1.0)
			var dir := Vector3.DOWN + deita * (0.26 + treme)
			var destaque: bool = not mira.is_empty() and mira[3] == l[3]
			_por(pe - dir.normalized() * (1.15 + (1.0 - k) * 0.28), dir, DE_FRENTE, (1.75 if destaque else 1.55) * maxf(0.05, some))
			var cor := ALIADO if m.team == meu else INIMIGO
			if destaque:
				cor = Color(1.0, 0.84, 0.36, 0.95)
			var diametro := 1.9 if destaque else 1.3
			_efeito(Desenho.ENCAIXE, pe + Vector3.UP*0.06, Vector3.RIGHT, diametro, diametro, cor, float(destaque), some*k)
	for p in sim.na_tela(sim.proj):
		if not p is Dictionary or p.get("o") == null or p["o"].cls != "gravion":
			continue
		if p["o"].team != meu and not sim.ponto_visto_por(meu, p["x"], p["y"]):
			continue
		var onde: Vector3 = mundo.call(p["x"], p["y"])
		var dir := Vector3(p["vx"], 0, p["vy"])
		var equipe := ALIADO if p["o"].team == meu else INIMIGO
		match str(p["src"]):
			"b":
				_rastro(onde + Vector3.UP*1.15, dir, minf(2.4, float(p.get("dist", 60.0))/24.0), 0.66, equipe)
				var gira := agora * 22.0 + float(p["id"])
				_por(onde + Vector3(0, 1.15, 0), dir, Vector3(0, cos(gira), 0) + dir.normalized().cross(Vector3.UP) * sin(gira), 1.35)
			"r":
				var tam := 1.9 * float(p.get("tam_carta", 1.0))
				_efeito(Desenho.ONDA, onde + Vector3.UP, dir, tam, tam*1.16, equipe)
			"q":
				var tam := float(p.get("tam_carta", 1.0))
				var dobrou := bool(p.get("gv_dobrou", false))
				var z := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.RIGHT
				var pos := onde + Vector3.UP
				var guarda := pos - z * 0.38 * tam
				_por(guarda, z, Vector3.UP, 1.12 * tam)
				var fio := Color("ffbe4c") if dobrou and p["o"].team == meu else equipe
				_efeito(Desenho.IMBUIR, pos + Vector3.UP*0.025, z, 2.28*tam, 1.28*tam, fio, agora*17.0, 1.0 if dobrou else 0.82)
				# Só conecta ao dono visível. A linha não é uma trajetória de dano.
				var dono = p["o"]
				if dono.hp > 0 and not sim.fora_da_tela(dono) and ve.call(dono):
					var origem: Vector3 = mundo.call(dono.x, dono.y) + Vector3.UP*1.18
					var elo := guarda - origem
					if elo.length() > 0.75:
						var inicio := origem + elo.normalized()*0.53
						_efeito(Desenho.CONTROLE, (inicio+guarda)*0.5, elo, inicio.distance_to(guarda), 0.82, fio, agora*11.0, 0.83)
	for a in sim.na_tela(sim.areas):
		if a.get("o") != null and str(a.get("efx", "")) == "gravion/r_queda" and not bool(a.get("done", false)):
			_cair(a, mundo, ALIADO if a["o"].team == meu else INIMIGO)
	var q := 0
	for t in sim.P:
		if t.hp > 0.0 and agora < t.gravion_marca_ate and ve.call(t):
			var no := _no_da_lista(_marcas, q, _nova_marca)
			q += 1
			no.position = mundo.call(t.x, t.y) + Vector3(0, 3.05 + sin(agora * 5.0) * 0.06, 0)
			no.rotation.y = agora * 3.0
	_laminas.visible_instance_count = _n
	_gumes.visible_instance_count = _d
	for i in range(q, _marcas.size()):
		_marcas[i].visible = false


# as seis lâminas rodam no alto e caem juntas no fim da Suspensão
func _cair(a: Dictionary, mundo: Callable, cor: Color) -> void:
	var dura := maxf(0.1, float(a["delay"]))
	var t := float(a["t"])
	var cai := clampf((t - dura + 0.13) / 0.13, 0.0, 1.0)
	var sobe := clampf(t / 0.3, 0.0, 1.0)
	var centro: Vector3 = mundo.call(a["x"], a["y"])
	var raio: float = (mundo.call(a["x"] + float(a["r"]) * 0.62, a["y"]) - centro).length()
	var giro := 5.0 * pow(maxf(0.0, 1.0 - t / dura), 1.55)
	var diametro := 2.0 * raio / 0.62
	_efeito(Desenho.SUSPENSAO, centro + Vector3.UP*0.09, Vector3.RIGHT, diametro, diametro, cor, giro, sobe)
	for i in 6:
		var ang := TAU * i / 6.0 + giro
		var fora := Vector3(cos(ang), 0, sin(ang))
		var pos := centro + fora * raio + Vector3.UP * lerpf(1.0 + 3.4 * sobe, 1.1, cai * cai)
		if cai <= 0.0:
			var curva := fora.cross(Vector3.UP)
			_rastro(pos - Vector3.UP*0.16, -curva, 1.35*sobe*(1.0-t/dura), 0.42, cor)
		if cai > 0.0:
			_rastro(pos, Vector3.DOWN, 3.3*cai*cai, 0.8, cor)
		_por(pos, Vector3.DOWN - fora * 0.30, DE_FRENTE, 1.6 * maxf(0.2, sobe))
