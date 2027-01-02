extends Node3D
# OBELISCOS DO TEKTON no chão e caindo, as linhas entre eles, o tiro de luz e a Pirâmide Celeste. Só desenho: a regra é de
# herois/skills_tekton.gd. Toda a luz (linhas, cortinas, faces) é uma chamada de desenho e os obeliscos são outra, com a
# malha recortada do próprio modelo. Azul e ouro são do time, vermelho é do inimigo. Medidas em metros.
# Skin Grand Circus (campo "malabares" em data/skins_tekton.json): malabares no lugar dos obeliscos e do tiro, cordão de
# lâmpadas, cortina listrada e lona de circo no lugar das linhas e da pirâmide. Mesmos lugares e mesmos tempos.

const ST := preload("res://herois/skills_tekton.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const LUZ := preload("res://shaders/tekton_luz.gdshader")
const MAX := 48
const MAX_LUZ := 160
const ORIGEM := Vector3(2.0, 1.0, 0.0)     # onde o obe_1 fica no molde (ferramentas/tekton/modelo.py)
const TAMANHO := 4.6                       # o das costas tem 0,5 m; o do chão, 2,3 m
const MEIO := 1.35                         # altura do meio do obelisco parado no ar
const QUEDA_S := 0.22
const ALTO_PIRAMIDE := 4.6
const ALIADO := Color(0.36, 0.66, 1.0)
const INIMIGO := Color(1.0, 0.26, 0.20)
const OURO := Color(1.0, 0.76, 0.32)
const TOM_CLAVA := Color(0.90, 0.80, 0.70)   # o sol da arena clareia demais o creme e o ouro vistos de cima
const AZUL_LONA := Color(0.16, 0.30, 0.95)   # lona do seu time na skin; a do inimigo é vermelha

static var _malha: ArrayMesh
static var _pintura: Material
static var _malha_clava: ArrayMesh
static var _pintura_clava: Material
static var _placa: QuadMesh
static var _mat_luz: ShaderMaterial
static var _raio: SphereMesh
static var _mat_raio: StandardMaterial3D

var _pedras: MultiMesh
var _luz: MultiMesh
var _clavas: MultiMesh
var _circo := false      # o Tekton que está sendo desenhado agora usa a skin Grand Circus
var _c := 0
var _tiros: MultiMesh
var _n := 0
var _l := 0
var _r := 0
var _golpes := {}        # obelisco -> [golpes que tinha, quando levou o último nesta tela]
var _acende := {}        # Tekton -> quanto as linhas dele estão acesas (0 a 1)


## Triângulos presos só ao primeiro obelisco (ou malabar) do modelo. Devolve [malha, pintura]. Feito uma vez por modelo.
static func _recortar(modelo: String) -> Array:
	var out := [null, null]
	var cena := (load(modelo) as PackedScene).instantiate()
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).contains("Obelisco"):
			continue
		var a: Array = mi.mesh.surface_get_arrays(0)
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in range(0, idx.size(), 3):
			if absf(pos[idx[t]].x - ORIGEM.x) > 0.35:   # os outros dois ficam 80 cm ao lado
				continue
			for k in 3:
				var v := idx[t + k]
				st.set_normal(nor[v])
				st.set_uv(uv[v])
				st.add_vertex(pos[v] - ORIGEM)
		st.index()
		out[0] = st.commit()
		out[1] = mi.mesh.surface_get_material(0).duplicate()
		out[1].vertex_color_use_as_albedo = true
		break
	cena.free()
	return out


## A malha do malabar só é lida quando entra alguém com a skin.
func _clava(onde: Vector3, base: Basis, escala: float, cor: Color) -> void:
	if _clavas == null:
		if _malha_clava == null:
			var par := _recortar(str(SKINS.dados("tekton", "circo")["modelo"]))
			_malha_clava = par[0]
			_pintura_clava = par[1]
		_clavas = _multi(_malha_clava, _pintura_clava, MAX_LUZ, false)
	if _c >= MAX_LUZ:
		return
	_clavas.set_instance_transform(_c, Transform3D(base.scaled(Vector3.ONE * escala), onde))
	_clavas.set_instance_color(_c, cor)
	_c += 1


static func tem_malabares(sim, m) -> bool:
	return bool(SKINS.dados("tekton", SKINS.na_luta(sim, m)).get("malabares", false))


func _init() -> void:
	if _malha == null:
		var H: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))["tekton"]
		var par := _recortar(str(H["modelo"]))
		_malha = par[0]
		_pintura = par[1]
		_placa = QuadMesh.new()
		_mat_luz = ShaderMaterial.new()
		_mat_luz.shader = LUZ
		_raio = SphereMesh.new()      # quatro lados e um anel: um cristal comprido
		_raio.radial_segments = 4
		_raio.rings = 1
		_raio.radius = 0.5
		_raio.height = 1.0
		_mat_raio = StandardMaterial3D.new()
		_mat_raio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_raio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_raio.vertex_color_use_as_albedo = true
	_pedras = _multi(_malha, _pintura, MAX, false)
	_luz = _multi(_placa, _mat_luz, MAX_LUZ, true)
	_tiros = _multi(_raio, _mat_raio, MAX_LUZ, false)


func _multi(malha: Mesh, mat: Material, quantos: int, dados: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = dados
	mm.mesh = malha
	mm.instance_count = quantos
	mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if malha == _malha or malha == _malha_clava else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(-120, -10, -120), Vector3(240, 40, 240))
	add_child(no)
	return mm


## Placa de luz: `x` e `y` são os lados inteiros, em metros; UV.x corre em `x`, UV.y desce em `y`.
func _por_luz(meio: Vector3, x: Vector3, y: Vector3, cor: Color, dados: Color) -> void:
	if _l >= MAX_LUZ:
		return
	_luz.set_instance_transform(_l, Transform3D(Basis(x, y, x.cross(y).normalized()), meio))
	_luz.set_instance_color(_l, cor)
	if _circo:
		dados.b += 10.0                    # o shader troca o desenho da placa
	_luz.set_instance_custom_data(_l, dados)
	_l += 1


func _linha(a: Vector3, b: Vector3, cor: Color, acesa: float, ativa: bool) -> void:
	var x := b - a
	var comp := x.length()
	if comp < 0.05:
		return
	var lado := x.normalized().cross(Vector3.UP)
	_por_luz((a + b) * 0.5 + Vector3(0, 0.07, 0), x, lado * lerpf(0.55, 1.5, acesa), cor, Color(acesa, comp, 0.0, 0.0))
	if ativa and acesa > 0.02:
		var alto := 1.7 * acesa
		_por_luz((a + b) * 0.5 + Vector3(0, alto * 0.5, 0), x, Vector3(0, alto, 0), cor, Color(acesa, comp, 1.0, 0.0))


func _cor(sim, m) -> Color:
	return ALIADO if m.team == sim.visao_time() else INIMIGO


## Uma vez por quadro.
func atualizar(sim, mundo: Callable, dt: float) -> void:
	_n = 0
	_l = 0
	_r = 0
	_c = 0
	var agora: float = sim.gtime
	var meu: int = sim.visao_time()
	var eu = sim.P[0] if not sim.P.is_empty() else null
	for m in sim.P:
		if m.cls != "tekton" or sim.fora_da_tela(m):
			continue
		_circo = tem_malabares(sim, m)
		_mirar(sim, m, m == eu, mundo)
		if m.tekton_obes.is_empty() and m.tekton_pir.is_empty():
			continue
		var cor := _cor(sim, m)
		var mira: Array = ST.obelisco_do_shift(sim, m) if m == eu and float(m.cd.get("s", 0.0)) <= 0.0 else []
		for o in m.tekton_obes:
			if m.team == meu or sim.ponto_visto_por(meu, o[0], o[1]):
				_obelisco(o, mundo.call(o[0], o[1]), agora, cor, not mira.is_empty() and mira[2] == o[2])
		var acesa: bool = not m.tekton_linha.is_empty() and agora < float(m.tekton_linha[1])
		var alvo := 0.0
		if acesa:   # no preparo ela já clareia, mas só sobe quando pode ferir
			alvo = 1.0 if agora >= float(m.tekton_linha[0]) else 0.25
		_acende[m] = move_toward(float(_acende.get(m, 0.0)), alvo, dt * 9.0)
		var ls: Array = ST.linhas_do_e(sim, m) if acesa else ST.linhas(sim, m)
		var na_ult: bool = not m.tekton_pir.is_empty()
		for l in ls:
			if m.team != meu and not (sim.ponto_visto_por(meu, l[0].x, l[0].y) or sim.ponto_visto_por(meu, l[1].x, l[1].y)):
				continue
			if na_ult and (not acesa or agora >= float(m.tekton_pir[6])) and _mesma_beira(m.tekton_pir, l):
				continue   # a pirâmide já desenha essas beiras
			_linha(mundo.call(l[0].x, l[0].y), mundo.call(l[1].x, l[1].y), cor, float(_acende[m]), acesa and agora >= float(m.tekton_linha[0]))
		if na_ult:
			_piramide(sim, m.tekton_pir, cor, agora, m.team == meu, mundo)
	for p in sim.na_tela(sim.proj):
		if p is Dictionary and p.get("o") != null and p["o"].cls == "tekton" and str(p.get("src", "")) == "b":
			if p["o"].team == meu or sim.ponto_visto_por(meu, p["x"], p["y"]):
				_circo = tem_malabares(sim, p["o"])
				_tiro(p, mundo.call(p["x"], p["y"]), agora, _cor(sim, p["o"]))
	_pedras.visible_instance_count = _n
	_luz.visible_instance_count = _l
	_tiros.visible_instance_count = _r
	if _clavas != null:
		_clavas.visible_instance_count = _c


func _obelisco(o: Array, pe: Vector3, agora: float, cor: Color, destaque: bool) -> void:
	if _n >= MAX or _c >= MAX:
		return
	var idade := agora - float(o[2])
	var viu: Array = _golpes.get(o[2], [int(o[3]), -9.0])
	if int(o[3]) > int(viu[0]):
		viu = [int(o[3]), agora]
	_golpes[o[2]] = viu
	if _golpes.size() > 40:
		_golpes.erase(_golpes.keys()[0])
	var alto := MEIO
	var tam := TAMANHO
	if idade < 0.0:
		if idade < -QUEDA_S:
			return   # ainda é só o aviso no chão
		var k := -idade / QUEDA_S
		alto += 9.0 * k * k
	else:
		var bate := clampf(1.0 - idade / 0.18, 0.0, 1.0)
		alto += -0.18 * bate + 0.06 * sin(agora * 2.1 + float(o[2])) * clampf(idade * 2.0, 0.0, 1.0)
		tam *= 1.0 + 0.10 * bate
	var treme := clampf(1.0 - (agora - float(viu[1])) / 0.22, 0.0, 1.0)
	var gasto := float(o[3]) / 8.0
	var giro := Basis(Vector3.UP, 0.62) * Basis(Vector3.BACK, sin(agora * 70.0) * 0.10 * treme + gasto * 0.16 * (1.0 if fmod(float(o[2]) * 10.0, 2.0) < 1.0 else -1.0))
	var tom := lerpf(1.0, 0.62, gasto) + 0.9 * treme
	if _circo:   # cai dando cambalhota, pousa com um quique e fica girando de pé
		var quique := absf(sin(clampf(idade / 0.45, 0.0, 1.0) * PI * 2.0)) * 0.30 * clampf(1.0 - idade / 0.45, 0.0, 1.0) if idade >= 0.0 else 0.0
		var vira := Basis(Vector3.RIGHT, minf(idade, 0.0) / QUEDA_S * TAU) * Basis(Vector3.UP, agora * 1.6 + float(o[2]))
		_clava(pe + Vector3(0, alto + quique, 0), giro * vira, tam * 1.06, TOM_CLAVA * tom)
	else:
		_pedras.set_instance_transform(_n, Transform3D(giro.scaled(Vector3.ONE * tam), pe + Vector3(0, alto, 0)))
		_pedras.set_instance_color(_n, Color(tom * 0.92, tom * 0.84, tom * 0.80))
		_n += 1
	if idade >= 0.0:
		var chao := OURO if destaque else cor
		var lado := 2.6 if destaque else 2.1
		_por_luz(pe + Vector3(0, 0.05, 0), Vector3(lado, 0, 0), Vector3(0, 0, lado), Color(chao, 0.85), Color(1.0, 1.0, 2.0, 0.0))


static func _mesma_beira(q: Array, linha: Array) -> bool:
	for i in 3:
		if not ST.parede(q, i):
			continue
		var a := ST.canto(q, i)
		var b := ST.canto(q, (i + 1) % 3)
		if (a == linha[0] and b == linha[1]) or (b == linha[0] and a == linha[1]):
			return true
	return false


static func aviso_desabamento(q: Array, agora: float) -> float:
	if int(q[8]) != 0 or agora < float(q[6]):
		return 0.0
	return smoothstep(0.0, 1.0, 1.0 - (float(q[7]) - agora) / 0.65)


## Três faces que sobem dos cantos e se fecham no alto; parede aberta não é desenhada.
func _piramide(sim, q: Array, cor: Color, agora: float, meu_time: bool, mundo: Callable) -> void:
	var visto: bool = meu_time
	for i in 3:
		visto = visto or sim.ponto_visto_por(sim.visao_time(), q[i * 2], q[i * 2 + 1])
	if not visto:
		return
	var preparo := float(sim.BAL["tekton"]["skills"]["r"].get("atraso", 0.6))
	var sobe := clampf(1.0 - (float(q[6]) - agora) / preparo, 0.0, 1.0)
	var aviso := aviso_desabamento(q, agora)
	var resta := 1.0 - smoothstep(0.65, 1.0, aviso)
	var pe: Array = []
	for i in 3:
		pe.append(mundo.call(q[i * 2], q[i * 2 + 1]))
	var ponta: Vector3 = (pe[0] + pe[1] + pe[2]) / 3.0 + Vector3(0, ALTO_PIRAMIDE * (0.35 + 0.65 * resta), 0)
	var tinta := (AZUL_LONA if _circo else Color(0.34, 0.30, 0.95)) if meu_time else INIMIGO
	if _circo and sobe >= 1.0:   # um malabar gira no alto da lona
		_clava(ponta + Vector3(0, 0.55, 0), Basis(Vector3.UP, agora * 3.0), 2.6, TOM_CLAVA)
	for i in 3:
		if not ST.parede(q, i):
			continue
		var a: Vector3 = pe[i]
		var b: Vector3 = pe[(i + 1) % 3]
		_linha(a, b, cor, 0.35 + 0.65 * float(sobe >= 1.0), agora >= float(q[6]))
		var meio := (a + b) * 0.5
		# a placa vai do meio da beira até a ponta; o shader a fecha em triângulo
		_por_luz((meio + ponta) * 0.5, b - a, meio - ponta, Color(tinta, 0.95), Color(aviso, a.distance_to(b), 3.0, sobe))


static func cor_prisma(cor: Color, dobrou: bool) -> Color:
	return OURO if dobrou else cor


## Cristal de luz com cauda. Dobrado num obelisco, vira ouro e cresce.
func _tiro(p: Dictionary, onde: Vector3, agora: float, cor: Color) -> void:
	var dir := Vector3(p["vx"], 0, p["vy"]).normalized()
	if dir.length() < 0.5:
		return
	var dobrou: bool = bool(p.get("tk_dobrou", false))
	var tam := (1.45 if dobrou else 1.0) * float(p.get("tam_carta", 1.0))
	var lado := dir.cross(Vector3.UP)
	var base := Basis(lado, dir, lado.cross(dir)) * Basis(Vector3.UP, agora * 14.0)
	var p0 := onde + Vector3(0, 1.15, 0)
	var forte := cor_prisma(cor, dobrou)
	if _circo:   # malabar arremessado, rodando no ar, com rastro de pó de ouro na beira da cor do time
		_clava(p0, Basis(lado, agora * 22.0) * Basis(lado, dir, lado.cross(dir)), 2.0 * tam, Color(1.25, 1.25, 1.25))
		for i in 7:
			var q := i / 7.0
			var torce := lado * sin(agora * 16.0 - i * 1.1) * 0.20 + Vector3.UP * cos(agora * 16.0 - i * 1.1) * 0.20
			_por_cristal(p0 - dir * (0.25 + 0.36 * i) * tam + torce * tam, base, Vector3(0.24, 0.52, 0.24) * tam * (1.0 - q), Color(cor if i % 2 == 0 and not dobrou else OURO, 0.85 * (1.0 - q)))
		return
	_por_cristal(p0, base, Vector3(0.34, 0.85, 0.34) * tam, forte)
	_por_cristal(p0, base, Vector3(0.17, 0.58, 0.17) * tam, Color(1.0, 0.98, 0.88))
	for i in range(1, 6):
		var k := i / 6.0
		_por_cristal(p0 - dir * (0.42 * i * tam), base, Vector3(0.30, 0.70, 0.30) * tam * (1.0 - k), Color(forte if dobrou and cor == ALIADO else cor, 0.70 * (1.0 - k)))


func _por_cristal(pos: Vector3, base: Basis, escala: Vector3, cor: Color) -> void:
	if _r >= MAX_LUZ:
		return
	_tiros.set_instance_transform(_r, Transform3D(base.scaled_local(escala), pos))
	_tiros.set_instance_color(_r, cor)
	_r += 1


## Só na tela de quem joga com ele: segurando o R, mostra onde a pirâmide vai ficar.
func _mirar(sim, m, sou_eu: bool, mundo: Callable) -> void:
	if not sou_eu or str(m.aim) != "r" or m.hp <= 0.0:
		return
	var cs: Array = ST.cantos(sim, m)
	for i in 3:
		var a: Vector2 = cs[i][0]
		var b: Vector2 = cs[(i + 1) % 3][0]
		_linha(mundo.call(a.x, a.y), mundo.call(b.x, b.y), OURO, 0.0, false)
