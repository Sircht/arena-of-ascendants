extends RefCounted
# PEÇAS DO TEMPO (Aion): a lâmina-ponteiro em 3D e as cores que as cenas desta pasta dividem.
# Só desenho. Quem usa: cupula_tempo.gd (E do Tecelão), relogio_eras.gd (R) e lanca_ponteiro.gd (R do Ponteiro).

# --- mude aqui --- cor do time do jogador e cor de perigo (Aion inimigo)
const OURO := Color("ffcb68")
const OURO_ESCURO := Color("9a531d")
const AMETISTA := Color("8062e5")
const PERIGO := Color("ff5a3c")
const PERIGO_ESCURO := Color("7a1420")
const BRASA := Color("ffd08a")

static var _laminas := {}


# lâmina-ponteiro em pé, ponta em y = 0 e pomo em y = 1. Uma malha por time, reaproveitada.
static func lamina(inimigo: bool) -> ArrayMesh:
	if _laminas.has(inimigo):
		return _laminas[inimigo]
	var claro := PERIGO if inimigo else OURO
	var escuro := PERIGO_ESCURO if inimigo else OURO_ESCURO
	var gema := BRASA if inimigo else AMETISTA
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# cada linha: [altura, meia largura, meia espessura]
	_torre(st, [[0.0, 0.0, 0.0], [0.16, 0.065, 0.03], [0.53, 0.026, 0.025], [0.7, 0.045, 0.025]], claro, escuro)
	_torre(st, [[0.68, 0.0, 0.0], [0.72, 0.135, 0.045], [0.76, 0.0, 0.0]], claro.lightened(0.25), escuro)
	_torre(st, [[0.74, 0.025, 0.025], [0.9, 0.025, 0.025]], escuro.lightened(0.15), escuro)
	_torre(st, [[0.88, 0.0, 0.0], [0.94, 0.078, 0.045], [1.0, 0.0, 0.0]], claro, escuro)
	_torre(st, [[0.655, 0.0, 0.0], [0.72, 0.05, 0.075], [0.785, 0.0, 0.0]], gema.lightened(0.4), gema)
	_torre(st, [[0.08, 0.0, 0.0], [0.22, 0.018, 0.042], [0.62, 0.012, 0.034], [0.64, 0.0, 0.0]], gema.lightened(0.55), gema)
	_torre(st, [[0.48,0.0,0.0],[0.64,0.082,0.044],[0.71,0.0,0.0]], claro.lightened(0.45), escuro)
	_torre(st, [[0.53,0.0,0.0],[0.64,0.042,0.062],[0.69,0.0,0.0]], gema.lightened(0.62), gema)
	var malha := st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, mat)
	_laminas[inimigo] = malha
	return malha


static func _torre(st: SurfaceTool, linhas: Array, claro: Color, escuro: Color) -> void:
	for i in range(linhas.size() - 1):
		var a := _losango(linhas[i])
		var b := _losango(linhas[i + 1])
		for k in range(4):
			st.set_color([claro, claro.lerp(escuro, 0.45), escuro, claro.lerp(escuro, 0.2)][k])   # quatro tons: metal pintado
			var n := (k + 1) % 4
			for v in [a[k], b[k], b[n], a[k], b[n], a[n]]:
				st.add_vertex(v)


static func _losango(l: Array) -> Array:
	return [Vector3(-l[1], l[0], 0), Vector3(0, l[0], l[2]), Vector3(l[1], l[0], 0), Vector3(0, l[0], -l[2])]


# várias cópias da mesma malha num desenho só
static func varios(dono: Node3D, malha: Mesh, quantos: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = quantos
	mm.custom_aabb = AABB(Vector3(-1.4, -0.2, -1.4), Vector3(2.8, 2.4, 2.8))
	for i in range(quantos):   # nada aparece antes do primeiro andar()
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dono.add_child(no)
	return mm


static func grao(inimigo: bool, lado := 1.0) -> Mesh:
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE * lado
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = BRASA if inimigo else Color("ffe9a8")
	caixa.material = mat
	return caixa


# passa um pouco do ponto e assenta (0 a 1)
static func salto(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)


# Uma superfície para as peças que giram juntas. Os ponteiros móveis ficam separados.
static func _faceta(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	st.set_color(cor)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _cristal(st: SurfaceTool, base: Vector3, eixo: Vector3, comp: float, largura: float, ouro: Color) -> void:
	var lado := Vector3(eixo.y, -eixo.x, 0.0) * largura
	var meio := base + eixo * comp * 0.32
	var alto := meio + Vector3.BACK * largura * 0.65
	var baixo := meio - Vector3.BACK * largura * 0.65
	var faixa := [meio - lado, alto, meio + lado, baixo]
	var tons := [ouro.lightened(0.58), ouro, OURO_ESCURO, ouro.darkened(0.23)]
	for i in 4:
		var j := (i + 1) % 4
		_faceta(st, faixa[i], faixa[j], base + eixo * comp, tons[i])
		_faceta(st, faixa[j], faixa[i], base, tons[j])


static func _montar(st: SurfaceTool, pai: Node3D, energia: float, sobrepor := false) -> MeshInstance3D:
	st.generate_normals()
	var no := MeshInstance3D.new()
	no.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color.WHITE * (1.0 + energia)
	mat.albedo_color.a = 1.0
	mat.no_depth_test = sobrepor
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	return no


static func orbita(pai: Node3D, cfg: Dictionary, aneis: Array, ouro: Color, violeta: Color, mao: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in aneis.size():
		var inclina := Basis(Vector3.RIGHT, (0.82 if i == 0 else -0.72) if mao else 0.0)
		var raios: Array = aneis[i]
		for k in 48:
			var ang := TAU * k / 48.0
			var prox := TAU * (k + 1) / 48.0
			var a := inclina * Vector3(cos(ang), sin(ang), 0)
			var b := inclina * Vector3(cos(prox), sin(prox), 0)
			var cor := ouro.lerp(ouro.lightened(0.72), 0.5 + 0.5 * cos(ang * 3.0)) if mao or i == 0 else violeta
			_faceta(st, a * raios[0], b * raios[0], a * raios[1], cor)
			_faceta(st, b * raios[0], b * raios[1], a * raios[1], cor)
	var n := int(cfg.get("marcas" if mao else "marcas_horas", 12))
	var r := float(cfg.get("raio_marcas_m" if mao else "raio_marcas", 0.2))
	for i in n:
		var ang := TAU * i / n
		var dir := Vector3(cos(ang), sin(ang), 0)
		var comp := r * (0.54 if i % 3 == 0 else 0.22)
		_cristal(st, dir * (r - comp * 0.35), dir, comp, r * 0.065, ouro)
	if mao:
		var qtd := int(cfg.get("quantidade", 6))
		for i in qtd:
			var ang := TAU * i / qtd + 0.26
			var dir := Vector3(cos(ang), sin(ang), 0)
			var pos := dir * r * 0.76 + Vector3.BACK * r * 0.6 * sin(ang)
			_cristal(st, pos - Vector3.UP * 0.036, Vector3.UP, 0.084, 0.022, ouro)
	_montar(st, pai, float(cfg.get("brilho", 0.12)), bool(cfg.get("sem_profundidade", false)))


static func leque(pai: Node3D, cfg: Dictionary, ouro: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var qtd := int(cfg.get("lancas_quantidade", 7))
	var arco := deg_to_rad(float(cfg.get("lancas_abertura_graus", 132.0)))
	for i in qtd:
		var f := float(i) / maxi(1, qtd - 1) - 0.5
		var dir := Vector3(sin(arco * f), cos(arco * f), 0.0)
		var comp := float(cfg.get("lancas_comprimento", 0.74)) * (1.0 - 0.53 * absf(f))
		var larg := float(cfg.get("lancas_largura", 0.063))
		_cristal(st, dir * 0.18, dir, comp, larg, ouro)
		_cristal(st, dir * (0.22 + comp), dir, larg * 1.6, larg * 0.45, ouro)
	_montar(st, pai, 0.06)
