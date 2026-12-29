extends Node3D
# Penas, asas do tiro e morte da skin Arauto da Fênix. Só existe quando há uma Solenne com essa skin na partida
# (campo "ult" em data/skins_solenne.json) e só desenha: nada aqui conta para o combate.
# Quantas penas saltam em cada impacto: variante "fenix" de data/efeitos_skill/solenne.json, camada "penas".

const FENIX := preload("res://shaders/solenne_fenix.gdshader")
const PENA := preload("res://shaders/solenne_pena.gdshader")
const DESENHO_PENA := preload("res://assets/solenne/pena.png")
const MAX_PENAS := 96                 # uma chamada de desenho para todas
const MAX_AVES := 40
const PASSO_M := 0.85                 # distância entre as penas do rastro
const SOBE_S := 1.5                   # a fênix que sai do corpo
const ESPERA_S := 0.35                # tempo do corpo cair antes de ela subir

var _penas: MultiMesh
var _aves: MultiMesh
var _vivas: Array = []                # {p, v, t, vida, giro, roda, tam, sorte, cinza}
var _n_aves := 0
var _de := {}                         # lutador -> {x: último lugar, hp, alma, onde, t}
var _arte: Texture2D


func _init(arte: Texture2D) -> void:
	_arte = arte
	var quadro := PlaneMesh.new()
	quadro.size = Vector2.ONE
	_penas = _lote(quadro, MAX_PENAS, _material(PENA, {"desenho": DESENHO_PENA}))
	_aves = _lote(_folha(3, 7), MAX_AVES, _material(FENIX, {"desenho": arte, "voando": true, "voo": 0.12, "bate": 26.0}))


func _folha(ao_longo: int, de_lado: int) -> PlaneMesh:
	var folha := PlaneMesh.new()
	folha.size = Vector2.ONE * 2.0
	folha.subdivide_width = ao_longo
	folha.subdivide_depth = de_lado
	return folha


func _material(sh: Shader, valores: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for k in valores:
		mat.set_shader_parameter(k, valores[k])
	return mat


func _lote(malha: Mesh, quantas: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = quantas
	mm.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = mat
	no.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return mm


# ---------------------------------------------------------------- asas do tiro
func comeca_tiros() -> void:
	_n_aves = 0


## Fênix pequena na ponta do tiro. `tam` = comprimento em metros, bico em `ponta`.
func ave(ponta: Vector3, dir: Vector3, tam: float) -> void:
	if _n_aves < MAX_AVES:
		_aves.set_instance_transform(_n_aves, lugar_ave(ponta, dir, tam))
		_n_aves += 1


static func lugar_ave(ponta: Vector3, dir: Vector3, tam: float) -> Transform3D:
	return Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)).scaled(Vector3.ONE * tam), ponta - dir * tam * 0.9)


## Fênix sozinha, para quem precisa controlar o voo dela (queda e fim do Q).
func nova_ave(bate: float) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = _folha(7, 15)
	no.material_override = _material(FENIX, {"desenho": _arte, "voando": true, "bate": bate})
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return no


func acaba_tiros() -> void:
	_aves.visible_instance_count = _n_aves


# ---------------------------------------------------------------- penas
func pena(p: Vector3, v: Vector3, vida: float, tam: float, cinza := 0.0) -> void:
	if _vivas.size() >= MAX_PENAS:
		_vivas.pop_front()
	_vivas.append({"p": p, "v": v, "t": 0.0, "vida": vida, "giro": randf() * TAU, "roda": randf_range(-4.0, 4.0), "tam": tam, "sorte": randf(), "cinza": cinza})


## Penas que saltam do corpo atingido (ou da dona, em cinzas, quando ela cai).
func estouro(onde: Vector3, quantas: int, cinzas := false) -> void:
	var a := randf() * TAU
	var peso := 0.62 if quantas == 1 else 1.0     # o básico acerta com vários fragmentos: uma pena menor e mais curta por um
	for i in quantas:
		a += 2.4
		var rumo := Vector3(cos(a), 0, sin(a))
		pena(onde + rumo * 0.3 + Vector3(0, randf_range(0.8, 1.6), 0), rumo * randf_range(1.4, 3.6) + Vector3(0, randf_range(1.6, 3.8), 0), randf_range(1.0, 1.7) * peso, randf_range(0.5, 0.75) * peso, 1.0 if cinzas and i % 3 else 0.0)


func passo_penas(dt: float) -> void:
	var n := 0
	for i in range(_vivas.size() - 1, -1, -1):
		_vivas[i]["t"] += dt
		if _vivas[i]["t"] >= _vivas[i]["vida"]:
			_vivas.remove_at(i)
	for e in _vivas:
		var p: Vector3 = e["p"]
		var v: Vector3 = e["v"]
		var chao: float = p.y <= 0.10 and v.y <= 0.0
		if chao:
			p.y = 0.10
			v = Vector3.ZERO
		else:                                 # cai planando, de um lado para o outro
			v.y = maxf(v.y - 7.0 * dt, -1.6)
			v.x *= 1.0 - 2.2 * dt
			v.z *= 1.0 - 2.2 * dt
			e["giro"] += e["roda"] * dt
			p += v * dt
		e["p"] = p
		e["v"] = v
		var tomba := 0.0 if chao else sin(e["t"] * 7.0 + e["sorte"] * TAU) * 0.7
		var b := Basis(Vector3.UP, e["giro"]) * Basis(Vector3.RIGHT, tomba)
		_penas.set_instance_transform(n, Transform3D(b.scaled(Vector3.ONE * float(e["tam"])), p))
		_penas.set_instance_custom_data(n, Color(e["t"] / e["vida"], e["sorte"], e["cinza"], 0.0))
		n += 1
	_penas.visible_instance_count = n


# ---------------------------------------------------------------- rastro do Shift e morte
func passo_dona(m, onde: Vector3, visivel: bool, no_shift: bool, dt: float) -> void:
	if not _de.has(m):
		_de[m] = {"x": onde, "hp": m.hp, "alma": null, "t": 9.0, "onde": onde}
	var c: Dictionary = _de[m]
	if no_shift and visivel and m.hp > 0.0:
		var d: Vector3 = onde - c["x"]
		if d.length() > 6.0:                  # teleporte, não corrida
			c["x"] = onde
		elif d.length() >= PASSO_M:
			var lado := d.normalized().cross(Vector3.UP)
			for i in int(d.length() / PASSO_M):
				var p: Vector3 = c["x"] + d.normalized() * PASSO_M * (i + 1)
				for s in [-1.0, 1.0]:
					pena(p + lado * s * randf_range(0.0, 0.8) + Vector3(0, randf_range(0.5, 1.5), 0), lado * s * randf_range(0.4, 2.6) - d.normalized() * randf_range(0.0, 2.0) + Vector3(0, randf_range(0.2, 1.6), 0), randf_range(1.0, 1.7), randf_range(0.45, 0.70))
			c["x"] = onde
	else:
		c["x"] = onde
	if c["hp"] > 0.0 and m.hp <= 0.0 and visivel:
		c["t"] = 0.0
		c["onde"] = onde
		estouro(onde, 16, true)
	elif m.hp > 0.0 and c["hp"] <= 0.0:
		c["t"] = 9.0                          # renasceu ou começou outro round
	c["hp"] = m.hp
	_passo_alma(c, dt)


## A fênix sobe do corpo de frente para a câmera, batendo asa, e se desfaz lá em cima.
func _passo_alma(c: Dictionary, dt: float) -> void:
	c["t"] += dt
	var t := clampf((c["t"] - ESPERA_S) / SOBE_S, 0.0, 1.0)
	var vai: bool = t > 0.0 and t < 1.0
	if vai and c["alma"] == null:
		c["alma"] = nova_ave(9.0)
	if c["alma"] == null:
		return
	c["alma"].visible = vai
	if not vai:
		return
	var cam := get_viewport().get_camera_3d()
	var alto := cam.global_basis.y if cam != null else Vector3.UP
	var frente := cam.global_basis.z if cam != null else Vector3.BACK
	var tam := lerpf(1.6, 4.2, 1.0 - pow(1.0 - t, 2.0))
	c["alma"].material_override.set_shader_parameter("voo", t)
	c["alma"].transform = Transform3D(Basis(alto, frente, alto.cross(frente)).scaled(Vector3.ONE * tam), c["onde"] + Vector3(0, 0.2, 0) + alto * 2.2 * t)


func esquecer(m) -> void:
	if _de.has(m):
		if _de[m]["alma"] != null:
			_de[m]["alma"].queue_free()
		_de.erase(m)
