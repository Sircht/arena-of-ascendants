extends Node3D
# SOLENNE fora do corpo dela: fragmentos da espingarda, raio do Q, frasco no ar, luz no chão e a mira da ult enchendo.
# Só desenho: a regra é de herois/skills_solenne.gd e o estado vem de sim.proj e m.chg_t. Verde-menta e ouro são do seu
# time; a luz e a mira do inimigo puxam para o vermelho, como todo perigo no chão. Os nós são guardados e reaproveitados.

const SS := preload("res://herois/skills_solenne.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const PLUMAS := preload("res://arena3d/solenne_fenix_3d.gd")
const LUZ := preload("res://shaders/solenne_luz.gdshader")
const FENIX := preload("res://shaders/solenne_fenix.gdshader")
const RISCO := preload("res://shaders/solenne_risco.gdshader")
const PPM := 24.0
const ALTO := 1.15                    # altura do cano, em metros
const MAX_FRAG := 80
const CACOS := 9
const VOO_FENIX := 0.60               # segundos do voo da fênix da skin no disparo da ult
const SOME_RAIO := 0.22               # segundos que o raio do Q leva para se desmanchar

static var _malha_frag: ArrayMesh
static var _malha_fita: ArrayMesh
static var _malha_caco: ArrayMesh

var _frag: MultiMeshInstance3D
var _raios: Array = []                # {no, mat, t, de, ate}
var _plumas: Node3D = null            # penas, asas do tiro e morte: só com a skin Arauto da Fênix na partida
var _por_dona := {}                   # lutador -> {luz, frasco, cacos, mira, a, giro}


## Fita deitada de x = -1 a 0 (a ponta fica no zero), 1 de largura. `cruz` põe outra em pé, para ler de qualquer lado.
static func _fita(cruz: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for lado in ([Vector3(0, 0, 0.5), Vector3(0, 0.5, 0)] if cruz else [Vector3(0, 0, 0.5)]):
		for i in 2:
			for s in [-1.0, 1.0]:
				st.set_uv(Vector2(i, 0.5 + s * 0.5))
				st.set_color(Color.WHITE)
				st.add_vertex(Vector3(i - 1.0, 0, 0) + lado * s)
		for k in [0, 1, 2, 1, 3, 2]:
			st.add_index(n + k)
		n += 4
	return st.commit()


## Lasca de vidro em pé: pirâmide fina e torta de três lados.
static func _caco() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := [Vector3(-0.5, 0, -0.12), Vector3(0.5, 0, -0.16), Vector3(0.05, 0, 0.30)]
	for i in 3:
		st.set_color([Color(0.85, 1.0, 0.94), Color(0.52, 0.94, 0.76), Color(1.0, 0.93, 0.70)][i])
		for v in [b[i], Vector3(0.12, 1.0, 0), b[(i + 1) % 3]]:
			st.add_vertex(v)
	return st.commit()


func _init() -> void:
	if _malha_frag == null:
		_malha_frag = _fita(true)
		_malha_fita = _fita(false)
		_malha_caco = _caco()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _malha_frag
	mm.instance_count = MAX_FRAG
	mm.visible_instance_count = 0
	_frag = MultiMeshInstance3D.new()
	_frag.multimesh = mm
	_frag.material_override = _material(RISCO, {})
	_frag.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	_sem_sombra(_frag)


func _material(sh: Shader, valores: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for k in valores:
		mat.set_shader_parameter(k, valores[k])
	return mat


func _sem_sombra(no: GeometryInstance3D) -> void:
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


## Uma vez por quadro. `ve` diz se o corpo do lutador aparece nesta tela.
func atualizar(sim, mundo: Callable, ve: Callable, dt: float) -> void:
	_passo_plumas(sim, mundo, ve, dt)
	_passo_tiros(sim, mundo, dt)
	for m in _por_dona.keys():
		if not m in sim.P:
			for k in ["luz", "frasco", "cacos", "mira"]:
				(_por_dona[m][k] as Node).queue_free()
			if _por_dona[m]["ave"] != null:
				_por_dona[m]["ave"].queue_free()
			_por_dona.erase(m)
			if _plumas != null:
				_plumas.esquecer(m)
	for m in sim.P:
		if m.cls == "solenne":
			_passo_dona(sim, m, mundo, ve, dt)


## Impacto da skin Arauto da Fênix (camada "penas" de data/efeitos_skill/solenne.json).
func penas(onde: Vector3, quantas: int) -> void:
	if _plumas != null:
		_plumas.estouro(onde, quantas)


func _passo_plumas(sim, mundo: Callable, ve: Callable, dt: float) -> void:
	for m in sim.P:
		if m.cls != "solenne":
			continue
		var arte := _cor_skin(sim, m, "ult")
		if arte == "":
			continue
		if _plumas == null:
			_plumas = PLUMAS.new(load(arte))
			add_child(_plumas)
		var recuando: bool = m.dash > 0.0 or (not m.seq.is_empty() and m.seq_left > 0.0 and str(m.seq[0]) == "recuo")
		_plumas.passo_dona(m, mundo.call(m.x, m.y), ve.call(m) and not sim.fora_da_tela(m), recuando, dt)
	if _plumas != null:
		_plumas.passo_penas(dt)


# ---------------------------------------------------------------- fragmentos e raio
func _passo_tiros(sim, mundo: Callable, dt: float) -> void:
	var meu: int = sim.visao_time()
	var mm := _frag.multimesh
	var n := 0
	var vivos := {}
	if _plumas != null:
		_plumas.comeca_tiros()
	for p in sim.na_tela(sim.proj):
		if not p is Dictionary or not p.get("solenne", false) or p.get("o") == null:
			continue
		if p["o"].team != meu and not sim.ponto_visto_por(meu, p["x"], p["y"]):
			continue
		var dir := Vector3(p["vx"], 0, p["vy"]).normalized()
		var aqui: Vector3 = mundo.call(p["x"], p["y"]) + Vector3(0, ALTO, 0)
		var andou := float(p.get("dist", 0.0)) / PPM
		var forte: bool = p.get("sl_forte", false)
		if str(p["src"]) == "q":
			vivos[int(p["sl_id"]) * 100 + sim.P.find(p["o"])] = [aqui + dir * 0.4, aqui - dir * minf(andou, 14.0), _cor_skin(sim, p["o"], "tiro"), _q_fogo(sim, p["o"])]
			if _plumas != null and _cor_skin(sim, p["o"], "ult") != "":
				_plumas.ave(aqui + dir * 0.5, dir, clampf(andou, 0.8, 2.8))
		elif n < MAX_FRAG:
			var comp := clampf(andou, 0.35, 1.7) * (1.25 if forte else 1.0)
			var base := Basis(dir * comp, Vector3.UP * 0.42, dir.cross(Vector3.UP) * (0.62 if forte else 0.42))
			mm.set_instance_transform(n, Transform3D(base, aqui))
			var cor := Color(1.0, 1.0, 0.94) if forte else Color(1.0, 0.92, 0.84)
			var tiro := _cor_skin(sim, p["o"], "tiro")
			if tiro != "":
				cor.a = 0.0
				if _plumas != null and _cor_skin(sim, p["o"], "ult") != "":
					_plumas.ave(aqui + dir * 0.25, dir, clampf(andou * 0.7, 0.4, 1.35 if forte else 1.1))
				(_frag.material_override as ShaderMaterial).set_shader_parameter("cor_skin", Color(tiro))
			mm.set_instance_color(n, cor)
			n += 1
	mm.visible_instance_count = n
	if _plumas != null:
		_plumas.acaba_tiros()
	for id in vivos:
		_raio_de(id, vivos[id][0], vivos[id][1], vivos[id][2], vivos[id][3], dt)
	for r in _raios:
		if vivos.has(r["id"]):
			continue
		r["t"] = r["t"] + dt / float(r.get("some_s", SOME_RAIO))
		(r["no"] as Node3D).visible = r["t"] < 1.0
		if r["t"] < 1.0:
			(r["mat"] as ShaderMaterial).set_shader_parameter("some", r["t"])
		if r.has("lugar"):                # a fênix da ponta se desfaz junto com o raio
			if r["ave"] == null:
				r["ave"] = _plumas.nova_ave(0.0)
				r["ave"].transform = r["lugar"]
			r["ave"].visible = r["t"] < 1.0
			(r["ave"].material_override as ShaderMaterial).set_shader_parameter("voo", lerpf(0.45, 1.0, minf(1.0, r["t"])))


func _raio_de(id: int, ponta: Vector3, cauda: Vector3, tiro: String, q_fogo: Dictionary = {}, dt: float = 0.0) -> void:
	var livre = null
	for r in _raios:
		if r["id"] == id:
			livre = r
			break
		if r["t"] >= 1.0:
			livre = r
	if livre == null:
		var no := MeshInstance3D.new()
		no.mesh = _malha_frag
		var mat := _material(RISCO, {})
		no.material_override = mat
		_sem_sombra(no)
		livre = {"no": no, "mat": mat, "ave": null}
		_raios.append(livre)
	if int(livre.get("id", -1)) != id:
		livre["idade"] = 0.0
	else:
		livre["idade"] = float(livre.get("idade", 0.0)) + dt
	livre["id"] = id
	livre["t"] = 0.0
	var d := ponta - cauda
	var dir := Vector3(d.x, 0, d.z).normalized()
	livre["no"].visible = true
	livre.erase("lugar")
	if _plumas != null and not q_fogo.is_empty():
		livre["lugar"] = PLUMAS.lugar_ave(ponta + dir * 0.1, dir, clampf(d.length(), 0.8, 2.8))
	if livre["ave"] != null:
		livre["ave"].visible = false
		if livre.has("lugar"):
			livre["ave"].transform = livre["lugar"]
	var grossura := float((q_fogo.get("dissolve", {}) as Dictionary).get("grossura", 1.0))
	livre["no"].transform = Transform3D(Basis(dir * maxf(0.4, d.length()), Vector3.UP * 0.8 * (1.0 + (grossura - 1.0) * 0.5), dir.cross(Vector3.UP) * 1.25 * grossura), ponta)
	livre["mat"].set_shader_parameter("some", 0.0)
	livre["mat"].set_shader_parameter("cor", Color(str(q_fogo.get("cor", tiro))) if tiro != "" or not q_fogo.is_empty() else Color(1.0, 0.66, 0.16))
	# skin com q_fogo (Arauto da Fênix): raio em fogo, sem a beira verde-menta da normal; sem q_fogo, volta tudo ao de sempre
	livre["mat"].set_shader_parameter("fogo", 1.0 if not q_fogo.is_empty() else 0.0)
	livre["mat"].set_shader_parameter("fundo", Color(str(q_fogo.get("fundo", "8A1408"))))
	livre["mat"].set_shader_parameter("beira", Color(str(q_fogo.get("beira", ""))) if q_fogo.has("beira") else Color(0.40, 0.97, 0.70))
	livre["mat"].set_shader_parameter("nucleo", Color(str(q_fogo.get("nucleo", ""))) if q_fogo.has("nucleo") else Color(1.0, 0.98, 0.86))
	livre["mat"].set_shader_parameter("comprido", d.length())
	# dissolve de borda queimando do Q em fogo (q_fogo.dissolve): nasce revelando e some consumindo, sem forma dura
	var diss: Dictionary = q_fogo.get("dissolve", {})
	var nasce_s := maxf(0.01, float(diss.get("nasce_s", 0.14)))
	livre["some_s"] = maxf(0.01, float(diss.get("some_s", SOME_RAIO))) if not diss.is_empty() else SOME_RAIO
	livre["mat"].set_shader_parameter("dissolve", float(diss.get("forca", 0.0)))
	livre["mat"].set_shader_parameter("borda_queimando", float(diss.get("borda", 0.16)))
	livre["mat"].set_shader_parameter("cinza", Color(str(diss.get("cinza", "2A1710"))))
	livre["mat"].set_shader_parameter("nasce", clampf(float(livre["idade"]) / nasce_s, 0.0, 1.0) if not diss.is_empty() else 1.0)


# ---------------------------------------------------------------- frasco, luz no chão e mira da ult
## Paleta de fogo do Q da skin (data/skins_solenne.json, q_fogo); vazio = Q da Solenne normal.
func _q_fogo(sim, m) -> Dictionary:
	return SKINS.dados("solenne", SKINS.na_luta(sim, m)).get("q_fogo", {})


## O que a skin da dona troca no tiro, no frasco e na ult (data/skins_solenne.json); vazio = o de sempre.
func _cor_skin(sim, m, campo: String) -> String:
	return str(SKINS.dados("solenne", SKINS.na_luta(sim, m)).get(campo, ""))


func _nova_dona(cor_frasco := "", arte_ult := "") -> Dictionary:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 2.0
	var luz := MeshInstance3D.new()
	luz.mesh = plano
	luz.material_override = _material(LUZ, {"modo": 0, "semente": randf() * 40.0})
	_sem_sombra(luz)
	var mira := MeshInstance3D.new()
	mira.mesh = plano
	mira.material_override = _material(LUZ, {"modo": 1, "semente": randf() * 40.0})
	_sem_sombra(mira)
	var ave: MeshInstance3D = null
	if arte_ult != "":                    # skin com desenho próprio no cone, e o mesmo desenho batendo asa no disparo
		mira.material_override = _material(FENIX, {"desenho": load(arte_ult), "voando": false})
		ave = MeshInstance3D.new()
		var folha := PlaneMesh.new()
		folha.size = Vector2.ONE * 2.0
		folha.subdivide_width = 7
		folha.subdivide_depth = 15
		ave.mesh = folha
		ave.material_override = _material(FENIX, {"desenho": load(arte_ult), "voando": true})
		ave.visible = false
		_sem_sombra(ave)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _malha_caco
	mm.instance_count = CACOS
	for i in CACOS:                       # cacos fincados e tortos, espalhados sem formar roda
		var a := i * 2.4 + 0.7
		var r := 0.16 + 0.62 * sqrt(fposmod(i * 0.618, 1.0))
		var b := Basis(Vector3.UP, a * 3.1) * Basis(Vector3.RIGHT, 0.55 * sin(i * 2.1)) * Basis(Vector3.BACK, 0.5 * cos(i * 1.7))
		var t := 0.13 + 0.13 * fposmod(i * 0.37, 1.0)
		mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(t * 0.45, t * 0.9, t * 0.45)), Vector3(cos(a) * r, 0, sin(a) * r)))
	var cacos := MultiMeshInstance3D.new()
	cacos.multimesh = mm
	var vidro := StandardMaterial3D.new()
	vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vidro.vertex_color_use_as_albedo = true
	vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	cacos.material_override = vidro
	_sem_sombra(cacos)
	var frasco := Node3D.new()
	add_child(frasco)
	for parte in [[SphereMesh, 0.26, Color(cor_frasco) if cor_frasco != "" else Color(0.62, 1.0, 0.80), 0.0], [CylinderMesh, 0.10, Color(0.95, 0.68, 0.24), 0.30]]:
		var no := MeshInstance3D.new()
		var malha: PrimitiveMesh = parte[0].new()
		if malha is SphereMesh:
			malha.radius = parte[1]
			malha.height = parte[1] * 2.0
			malha.radial_segments = 10
			malha.rings = 5
		else:
			malha.top_radius = parte[1] * 1.25
			malha.bottom_radius = parte[1]
			malha.height = 0.22
			malha.radial_segments = 8
			malha.rings = 0
		no.mesh = malha
		no.position.y = parte[3]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = parte[2]
		no.material_override = mat
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frasco.add_child(no)
	return {"ave": ave, "voo_ave": 0.0, "luz": luz, "mira": mira, "cacos": cacos, "frasco": frasco, "a": 0.0, "carga": false, "clarao": 0.0, "f": 0.0}


func _pintar(mat: ShaderMaterial, inimiga: bool, ouro: bool) -> void:
	mat.set_shader_parameter("fundo", Color(0.52, 0.12, 0.07) if inimiga else (Color(0.62, 0.34, 0.06) if ouro else Color(0.10, 0.46, 0.34)))
	mat.set_shader_parameter("cor", Color(1.0, 0.36, 0.16) if inimiga else (Color(1.0, 0.70, 0.20) if ouro else Color(0.40, 0.97, 0.70)))
	mat.set_shader_parameter("nucleo", Color(1.0, 0.84, 0.56) if inimiga else Color(1.0, 0.97, 0.80))


func _pintar_fenix(mat: ShaderMaterial, inimiga: bool) -> void:
	mat.set_shader_parameter("fundo", Color(0.34, 0.0, 0.05) if inimiga else Color(0.42, 0.05, 0.03))
	mat.set_shader_parameter("cor", Color(0.92, 0.10, 0.10) if inimiga else Color(1.0, 0.42, 0.07))
	mat.set_shader_parameter("nucleo", Color(1.0, 0.66, 0.52) if inimiga else Color(1.0, 0.92, 0.58))


## A fênix sai da arma, bate asa até o fim do cone e se desfaz em brasa.
func _passo_ave(sim, m, c: Dictionary, inimiga: bool, mundo: Callable, visivel: bool, dt: float) -> void:
	var ave: MeshInstance3D = c["ave"]
	c["voo_ave"] = maxf(0.0, c["voo_ave"] - dt / VOO_FENIX)
	ave.visible = c["voo_ave"] > 0.0 and visivel
	if not ave.visible:
		return
	var t: float = 1.0 - c["voo_ave"]
	var r: float = float(sim.sk(m, "r").get("raio", 264.0)) * sim.CARTAS.mult_alcance_mira(sim, m, "r") / PPM
	var anda := 1.0 - pow(1.0 - t, 2.2)
	var tam := r * lerpf(0.50, 0.92, anda)
	var dir := Vector3(cos(float(c["f"])), 0, sin(float(c["f"])))
	var mat: ShaderMaterial = ave.material_override
	_pintar_fenix(mat, inimiga)
	mat.set_shader_parameter("voo", t)
	ave.transform = Transform3D(Basis(Vector3.UP, -float(c["f"])).scaled(Vector3(tam, tam, tam)), mundo.call(m.x, m.y) + dir * r * 0.22 * anda + Vector3(0, 0.9 + 0.7 * anda, 0))


func _passo_dona(sim, m, mundo: Callable, ve: Callable, dt: float) -> void:
	if not _por_dona.has(m):
		if SS.tempo(m, "sl_voo") <= 0.0 and SS.tempo(m, "sl_luz") <= 0.0 and SS.tempo(m, "sl_r") <= 0.0:
			return
		_por_dona[m] = _nova_dona(_cor_skin(sim, m, "frasco"), _cor_skin(sim, m, "ult"))
	var c: Dictionary = _por_dona[m]
	if sim.fora_da_tela(m):
		c["a"] = 0.0
		for k in ["luz", "frasco", "cacos", "mira"]:
			(c[k] as Node3D).visible = false
		if c["ave"] != null:
			c["voo_ave"] = 0.0
			c["ave"].visible = false
		return
	var meu: int = sim.visao_time()
	var inimiga: bool = m.team != meu
	var ox := SS.tempo(m, "sl_x")
	var oy := SS.tempo(m, "sl_y")
	var onde: Vector3 = mundo.call(ox, oy)
	var S: Dictionary = sim.sk(m, "e")
	# frasco no ar: arco da mão até o ponto
	var voo := SS.tempo(m, "sl_voo")
	var frasco: Node3D = c["frasco"]
	frasco.visible = voo > 0.0 and (not inimiga or sim.ponto_visto_por(meu, ox, oy) or ve.call(m))
	if frasco.visible:
		var t := 1.0 - clampf(voo / maxf(0.05, float(S.get("voo", 0.4))), 0.0, 1.0)
		var de: Vector3 = mundo.call(SS.tempo(m, "sl_ox"), SS.tempo(m, "sl_oy")) + Vector3(0, 1.5, 0)
		frasco.position = de.lerp(onde + Vector3(0, 0.15, 0), t) + Vector3(0, 1.7 * sin(PI * t), 0)
		var lado := (onde - de).cross(Vector3.UP)
		frasco.basis = Basis(lado.normalized() if lado.length() > 0.01 else Vector3.RIGHT, -t * 9.0)
	# luz no chão
	var falta := SS.tempo(m, "sl_luz")
	var acesa: bool = falta > 0.0 and (not inimiga or sim.ponto_visto_por(meu, ox, oy))
	c["a"] = move_toward(c["a"], minf(1.0, 0.25 + falta * 1.6) if acesa else 0.0, dt * 6.0)
	var luz: MeshInstance3D = c["luz"]
	var cacos: MultiMeshInstance3D = c["cacos"]
	luz.visible = c["a"] > 0.01
	cacos.visible = luz.visible
	if luz.visible:
		var r := float(S.get("raio", 84.0)) / PPM
		var mat: ShaderMaterial = luz.material_override
		_pintar(mat, inimiga, false)
		mat.set_shader_parameter("forca", c["a"])
		mat.set_shader_parameter("raio_m", r)
		if acesa:
			luz.position = onde + Vector3(0, 0.07, 0)
			cacos.position = onde + Vector3(0, 0.02, 0)
		luz.scale = Vector3(r * 1.12, 1, r * 1.12)
		cacos.scale = Vector3(r, r * c["a"], r)
	# mira do Nascer do Sol
	var carga := SS.tempo(m, "sl_r")
	var mira: MeshInstance3D = c["mira"]
	if carga > 0.0:
		c["carga"] = true
		c["f"] = m.f
	elif c["carga"]:                      # saiu (cancelada, metade da barra volta): o cone inteiro acende e some
		c["carga"] = false
		c["clarao"] = 1.0 if m.hp > 0.0 and m.ult < 50.0 else 0.0
		c["voo_ave"] = c["clarao"]
	c["clarao"] = maxf(0.0, c["clarao"] - dt / 0.38)
	mira.visible = (carga > 0.0 or c["clarao"] > 0.0) and m.hp > 0.0 and ve.call(m)
	if mira.visible:
		var R: Dictionary = sim.sk(m, "r")
		var r: float = float(R.get("raio", 264.0)) * sim.CARTAS.mult_alcance_mira(sim, m, "r") / PPM
		var mat: ShaderMaterial = mira.material_override
		_pintar(mat, inimiga, true)
		if c["ave"] != null:
			_pintar_fenix(mat, inimiga)
			mat.set_shader_parameter("presenca", 0.75 if inimiga else 0.55)   # o aviso do inimigo não pode sumir no chão
		mat.set_shader_parameter("forca", 1.0 - clampf(carga / maxf(0.05, float(R.get("carga", 0.9))), 0.0, 0.98))
		mat.set_shader_parameter("clarao", c["clarao"])
		mat.set_shader_parameter("raio_m", r)
		mat.set_shader_parameter("meio_arco", deg_to_rad(float(R.get("arco", 70.0))) * 0.5)
		mira.transform = Transform3D(Basis(Vector3.UP, -float(c["f"])).scaled(Vector3(r, 1, r)), mundo.call(m.x, m.y) + Vector3(0, 0.08, 0))
	if c["ave"] != null:
		_passo_ave(sim, m, c, inimiga, mundo, m.hp > 0.0 and ve.call(m), dt)
