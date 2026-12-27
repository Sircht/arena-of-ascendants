extends Node3D
# BUFFS DO MAPA EM 3D (partida 3D, arena3d/jogo_base.gd).
# Só desenho: lê sim.buffs (tipo, ativo, tempo que falta) e sim.P. A regra de coleta,
# os tempos e os bônus continuam em main.gd + data/balance.json -> "buffs".
# Números de aparência (cor, altura, giro, sobe e desce, brilho, tamanho) em data/buffs_3d.json.
# Passo a passo para trocar: arena3d/COMO-TROCAR-BUFFS.md.
#
# Peças de cada ponto (nomes iguais aos nós, para achar no editor remoto):
#   PontoDeBuff_N
#     AnelDeColeta   anel de luz no chão no raio real de coleta (e arco de recarga)
#     SombraNoChao   mancha escura sob o objeto: ancora a altura
#     Luz            luz pontual suave da cor do buff (some longe da câmera)
#     Faiscas        partículas subindo
#     Flutuante      sobe e desce
#       Halo         brilho redondo atrás do símbolo
#       Fantasma     gema neutra translúcida enchendo durante a recarga
#       Simbolo_dano / Simbolo_vel / Simbolo_regen   a malha 3D girando

const DADOS := "res://data/buffs_3d.json"
const PPM := 24.0
const TIPOS := ["dano", "vel", "regen"]

# Contornos (unidades de desenho, y para baixo, 50 unidades = 1 m antes do "tamanho").
# Chama com ponta torta e língua lateral; miolo em gota. Vai em cruz (duas placas a 90 graus)
# para continuar lendo como chama de qualquer lado enquanto gira.
const CHAMA := [0,-24, 6,-15, 9,-8, 13,-13, 16,-3, 15,7, 10,14, 3,18, -5,18, -12,13, -16,5, -15,-5, -10,-12, -7,-5, -4,-13]
const MIOLO_CHAMA := [1,-9, 5,-1, 8,6, 5,12, 0,14, -5,12, -7,6, -4,0]
# Asa com três penas (lado direito; o esquerdo é espelho).
const ASA := [2,6, 4,-3, 10,-11, 20,-18, 34,-24, 29,-15, 36,-13, 28,-6, 33,-3, 25,1, 28,5, 18,7, 10,10]
const GEMA := [0,-9, 5,0, 0,9, -5,0]
# Cruz grossa (braço 12 de 36) e miolo menor que salta para fora.
const CRUZ := [-6,-18, 6,-18, 6,-6, 18,-6, 18,6, 6,6, 6,18, -6,18, -6,6, -18,6, -18,-6, -6,-6]
const MIOLO_CRUZ := [-3,-12, 3,-12, 3,-3, 12,-3, 12,3, 3,3, 3,12, -3,12, -3,3, -12,3, -12,-3, -3,-3]
const UNIDADE := 1.0 / 50.0

var cfg := {}
var raio_coleta_m := 40.0 / PPM
var mundo: Callable          # (x, y) da simulação -> Vector3 no chão
var pontos: Array = []       # um Dictionary por buff da simulação
var contagem := {}           # para teste e relatório: "coleta", "nasceu", "voo"
var _sh_simbolo: Shader
var _sh_fantasma: Shader
var _sh_anel: Shader
var _sh_sombra: Shader
var _sh_halo: Shader
var _malhas := {}            # tipo -> Array de [nome, ArrayMesh, cor do material, posição, giro Y]
var _malha_gema: ArrayMesh
var _t := 0.0


# ------------------------------------------------------------------ dados
static func ler_cfg() -> Dictionary:
	var f := FileAccess.open(DADOS, FileAccess.READ)
	if f == null:
		return {"geral": {}, "tipos": {}, "fantasma": {}, "coleta": {}}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {"geral": {}, "tipos": {}, "fantasma": {}, "coleta": {}}


## Valor de um tipo: o bloco do tipo vence, senão vale o "geral".
func valor(tipo: String, chave: String, reserva = 0.0):
	var t: Dictionary = cfg.get("tipos", {}).get(tipo, {})
	if t.has(chave):
		return t[chave]
	return cfg.get("geral", {}).get(chave, reserva)


func num(tipo: String, chave: String, reserva: float) -> float:
	return float(valor(tipo, chave, reserva))


func cor(tipo: String, chave := "cor") -> Color:
	return Color(str(valor(tipo, chave, "#ffffff")))


# ------------------------------------------------------------------ montagem
func preparar(funcao_mundo: Callable, raio_coleta_px: float) -> void:
	cfg = ler_cfg()
	mundo = funcao_mundo
	raio_coleta_m = raio_coleta_px / PPM
	_sh_simbolo = _shader(SHADER_SIMBOLO)
	_sh_fantasma = _shader(SHADER_FANTASMA)
	_sh_anel = _shader(SHADER_ANEL)
	_sh_sombra = _shader(SHADER_SOMBRA)
	_sh_halo = _shader(SHADER_HALO)
	for tipo in TIPOS:
		_malhas[tipo] = _pecas_do_tipo(tipo)
	_malha_gema = _gema()


func _shader(codigo: String) -> Shader:
	var s := Shader.new()
	s.code = codigo
	return s


static func _poli(lista: Array, escala: float, espelho := 1.0) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in range(0, lista.size(), 2):
		v.append(Vector2(float(lista[i]) * espelho, -float(lista[i + 1])) * escala)
	return v


# Peças de cada símbolo: [nome, malha, chave da cor, posição, giro Y em graus]
func _pecas_do_tipo(tipo: String) -> Array:
	var esc := UNIDADE * num(tipo, "tamanho", 1.0)
	var esp := num(tipo, "espessura_m", 0.16)
	var ch := num(tipo, "chanfro_m", 0.035)
	match tipo:
		"dano":
			var chama := extrudar(_poli(CHAMA, esc), esp, ch)
			var miolo := extrudar(_poli(MIOLO_CHAMA, esc), esp * 1.9, ch * 0.8)
			return [["Chama", chama, "cor", Vector3.ZERO, 0.0], ["ChamaCruzada", chama, "cor", Vector3.ZERO, 90.0],
				["MioloDaChama", miolo, "cor_miolo", Vector3.ZERO, 0.0], ["MioloCruzado", miolo, "cor_miolo", Vector3.ZERO, 90.0]]
		"vel":
			return [["AsaDireita", extrudar(_poli(ASA, esc), esp * 0.7, ch * 0.8), "cor", Vector3(0.02, 0, 0), -24.0],
				["AsaEsquerda", extrudar(_poli(ASA, esc, -1.0), esp * 0.7, ch * 0.8), "cor", Vector3(-0.02, 0, 0), 24.0],
				["GemaDoVento", extrudar(_poli(GEMA, esc), esp * 1.5, ch), "cor_miolo", Vector3.ZERO, 0.0]]
		_:
			return [["Cruz", extrudar(_poli(CRUZ, esc), esp, ch * 1.3), "cor", Vector3.ZERO, 0.0],
				["MioloDaCruz", extrudar(_poli(MIOLO_CRUZ, esc), esp * 1.45, ch), "cor_miolo", Vector3.ZERO, 0.0]]


func _gema() -> ArrayMesh:
	var t := float(cfg.get("fantasma", {}).get("tamanho", 0.85))
	return extrudar(_poli([0,-22, 12,-6, 9,14, 0,22, -9,14, -12,-6], UNIDADE * t), 0.2 * t, 0.06 * t)


## Extruda um contorno 2D (y para cima) com chanfro na frente e atrás. Normais retas
## (facetas) para o brilho correr pelas quinas quando gira.
static func extrudar(contorno: PackedVector2Array, esp: float, chanfro: float) -> ArrayMesh:
	var p := contorno.duplicate()
	if _area(p) < 0.0:
		p.reverse()
	var dentro := _recuar(p, chanfro)
	var tri := Geometry2D.triangulate_polygon(dentro)
	if tri.is_empty() or chanfro <= 0.0:
		dentro = p
		chanfro = 0.0
		tri = Geometry2D.triangulate_polygon(p)
	var zf := esp * 0.5
	var zm := esp * 0.5 - chanfro
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tri.size(), 3):
		var a := dentro[tri[i]]
		var b := dentro[tri[i + 1]]
		var c := dentro[tri[i + 2]]
		_tri(st, Vector3(a.x, a.y, zf), Vector3(b.x, b.y, zf), Vector3(c.x, c.y, zf), Vector3.BACK)
		_tri(st, Vector3(a.x, a.y, -zf), Vector3(b.x, b.y, -zf), Vector3(c.x, c.y, -zf), Vector3.FORWARD)
	var n := p.size()
	for i in range(n):
		var j := (i + 1) % n
		var e := p[j] - p[i]
		var fora := Vector2(e.y, -e.x).normalized()
		var lado := Vector3(fora.x, fora.y, 0.0)
		_quad(st, Vector3(p[i].x, p[i].y, -zm), Vector3(p[j].x, p[j].y, -zm), Vector3(p[j].x, p[j].y, zm), Vector3(p[i].x, p[i].y, zm), lado)
		if chanfro > 0.0:
			_quad(st, Vector3(p[i].x, p[i].y, zm), Vector3(p[j].x, p[j].y, zm), Vector3(dentro[j].x, dentro[j].y, zf), Vector3(dentro[i].x, dentro[i].y, zf), (lado + Vector3.BACK).normalized())
			_quad(st, Vector3(dentro[i].x, dentro[i].y, -zf), Vector3(dentro[j].x, dentro[j].y, -zf), Vector3(p[j].x, p[j].y, -zm), Vector3(p[i].x, p[i].y, -zm), (lado + Vector3.FORWARD).normalized())
	return st.commit()


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in range(p.size()):
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


# Recuo em esquadro (miter) para dentro, mesmo número de pontos do contorno.
static func _recuar(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	var n := p.size()
	for i in range(n):
		var e0 := (p[i] - p[(i - 1 + n) % n]).normalized()
		var e1 := (p[(i + 1) % n] - p[i]).normalized()
		var n0 := Vector2(-e0.y, e0.x)
		var n1 := Vector2(-e1.y, e1.x)
		var m := (n0 + n1) / maxf(0.2, 1.0 + n0.dot(n1))
		r.append(p[i] + m.limit_length(2.5) * d)
	return r


# Triângulo com a frente virada para "normal" (Godot: frente em sentido horário).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	if (b - a).cross(c - a).dot(normal) > 0.0:
		var x := b
		b = c
		c = x
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	_tri(st, a, b, c, normal)
	_tri(st, a, c, d, normal)


# ------------------------------------------------------------------ um ponto
func _criar_ponto(i: int) -> Dictionary:
	var raiz := Node3D.new()
	raiz.name = "PontoDeBuff_%d" % i
	add_child(raiz)
	var g: Dictionary = cfg.get("geral", {})
	# anel no chão com o raio real de coleta
	var anel := _plano("AnelDeColeta", raio_coleta_m * 2.0 / 0.9, _sh_anel)
	anel.position.y = 0.04
	raiz.add_child(anel)
	var sombra := _plano("SombraNoChao", float(g.get("sombra_tamanho_m", 1.1)), _sh_sombra)
	sombra.position.y = 0.03
	raiz.add_child(sombra)
	var luz: OmniLight3D = null
	if bool(g.get("luz_ligada", true)):
		luz = OmniLight3D.new()
		luz.name = "Luz"
		luz.shadow_enabled = false
		luz.omni_range = float(g.get("luz_alcance_m", 3.6))
		luz.omni_attenuation = 1.6
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = float(g.get("luz_some_longe_m", 24.0))
		luz.distance_fade_length = 4.0
		raiz.add_child(luz)
	var flut := Node3D.new()
	flut.name = "Flutuante"
	raiz.add_child(flut)
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	halo.mesh = q
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mh := ShaderMaterial.new()
	mh.shader = _sh_halo
	halo.material_override = mh
	flut.add_child(halo)
	var fantasma := MeshInstance3D.new()
	fantasma.name = "Fantasma"
	fantasma.mesh = _malha_gema
	fantasma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mf := ShaderMaterial.new()
	mf.shader = _sh_fantasma
	var fcfg: Dictionary = cfg.get("fantasma", {})
	mf.set_shader_parameter("cor", Color(str(fcfg.get("cor", "#fffae1"))))
	mf.set_shader_parameter("alfa_vazio", float(fcfg.get("alfa_vazio", 0.1)))
	mf.set_shader_parameter("alfa_cheio", float(fcfg.get("alfa_cheio", 0.55)))
	mf.set_shader_parameter("altura", 0.44 * float(fcfg.get("tamanho", 0.85)))
	fantasma.material_override = mf
	flut.add_child(fantasma)
	var simbolos := {}
	for tipo in TIPOS:
		var s := criar_simbolo(tipo)
		s.visible = false
		flut.add_child(s)
		simbolos[tipo] = s
	var faiscas := _faiscas()
	raiz.add_child(faiscas)
	return {"raiz": raiz, "anel": anel, "sombra": sombra, "luz": luz, "flut": flut, "halo": halo,
		"fantasma": fantasma, "simbolos": simbolos, "faiscas": faiscas,
		# fase fixa por ponto: variedade visual sem consumir o RNG da partida/teste
		"tipo": "", "ativo": false, "nascer": 1.0, "fase": float(i) * 2.399}


## O símbolo 3D de um tipo (também usado no voo da coleta e nos prints).
func criar_simbolo(tipo: String) -> Node3D:
	var s := Node3D.new()
	s.name = "Simbolo_" + tipo
	for peca in _malhas.get(tipo, []):
		var mi := MeshInstance3D.new()
		mi.name = peca[0]
		mi.mesh = peca[1]
		mi.position = peca[3]
		mi.rotation_degrees.y = peca[4]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = _sh_simbolo
		m.set_shader_parameter("cor", cor(tipo, peca[2]))
		m.set_shader_parameter("cor_borda", cor(tipo, "cor_borda"))
		m.set_shader_parameter("brilho", num(tipo, "brilho", 2.4))
		mi.material_override = m
		s.add_child(mi)
	return s


func _plano(nome: String, tamanho: float, sh: Shader) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var pm := PlaneMesh.new()
	pm.size = Vector2(tamanho, tamanho)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	return mi


func _faiscas() -> CPUParticles3D:
	var g: Dictionary = cfg.get("geral", {})
	var p := CPUParticles3D.new()
	p.name = "Faiscas"
	p.amount = maxi(1, int(g.get("faiscas_quantidade", 10)))
	p.lifetime = 1.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.55
	p.emission_ring_inner_radius = 0.15
	p.emission_ring_height = 0.1
	p.position.y = 0.15
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	var alto := float(g.get("faiscas_altura_m", 1.9))
	p.initial_velocity_min = alto / 1.7 * 0.7
	p.initial_velocity_max = alto / 1.7 * 1.1
	p.tangential_accel_min = -0.3
	p.tangential_accel_max = 0.3
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.2))
	curva.add_point(Vector2(0.2, 1))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0))
	rampa.set_color(1, Color(1, 1, 1, 0))
	rampa.add_point(0.15, Color(1, 1, 1, 1))
	rampa.add_point(0.7, Color(1, 1, 1, 0.8))
	p.color_ramp = rampa
	var q := QuadMesh.new()
	var t := float(g.get("faiscas_tamanho_m", 0.05))
	q.size = Vector2(t, t * 2.4)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	q.material = m
	p.mesh = q
	p.emitting = false
	return p


# ------------------------------------------------------------------ a cada quadro
## sim: main.gd (buffs, P, buffs_cfg). dt em segundos.
func atualizar(sim, dt: float) -> void:
	_t += dt
	var buffs: Array = sim.buffs
	while pontos.size() < buffs.size():
		pontos.append(_criar_ponto(pontos.size()))
	var bc: Dictionary = sim.buffs_cfg()
	var respawn := float(bc.get("respawn", 25.0))
	var primeiro := float(bc.get("primeiro_spawn", 10.0))
	for i in range(pontos.size()):
		var pt: Dictionary = pontos[i]
		var raiz: Node3D = pt["raiz"]
		if i >= buffs.size():
			raiz.visible = false
			continue
		var b: Dictionary = buffs[i]
		raiz.visible = true
		raiz.position = mundo.call(float(b["x"]), float(b["y"]))
		(pt["anel"] as MeshInstance3D).scale = Vector3.ONE * float(b.get("raio_px", raio_coleta_m * PPM)) / (raio_coleta_m * PPM)   # Dojo usa círculo menor
		var tipo := str(b.get("tipo", ""))
		var ativo: bool = bool(b.get("ativo", false)) and tipo in TIPOS
		if ativo != bool(pt["ativo"]) or (ativo and tipo != str(pt["tipo"])):
			if ativo:
				_nascer(pt, tipo)
			elif bool(pt["ativo"]):
				_coletado(pt, sim)
		pt["ativo"] = ativo
		pt["tipo"] = tipo if ativo else str(pt["tipo"])
		var carga := 1.0
		if not ativo:
			var dur := float(b.get("volta_s", respawn)) if tipo != "" else primeiro
			carga = clampf(1.0 - float(b.get("t", 0.0)) / maxf(0.01, dur), 0.0, 1.0)
		_animar(pt, ativo, tipo if ativo else "", carga, dt)
		if b.get("fixo", false):
			_pose_fixa(pt, tipo, ativo, carga)


## Buff de lugar fixo (Dojo): símbolo menor, centrado no círculo e virado para a câmera, que balança
## em vez de girar (de perfil não dava para ler). Voltando, ele cresce no lugar da gema neutra.
func _pose_fixa(pt: Dictionary, tipo: String, ativo: bool, carga: float) -> void:
	var g: Dictionary = cfg.get("fixo", {})
	var flut: Node3D = pt["flut"]
	flut.position.y = float(g.get("altura_m", 0.75)) + sin(_t * 1.7) * 0.05
	flut.position.z = float(g.get("para_camera_m", 0.42))
	(pt["fantasma"] as Node3D).visible = false
	(pt["halo"] as Node3D).visible = ativo
	for k in pt["simbolos"]:
		(pt["simbolos"][k] as Node3D).visible = k == tipo
	if not tipo in TIPOS:
		return
	var s: Node3D = pt["simbolos"][tipo]
	s.rotation = Vector3(deg_to_rad(float(g.get("inclina_graus", -48.0))), sin(_t * 1.3) * deg_to_rad(float(g.get("balanco_graus", 14.0))), 0.0)
	var cheio := s.scale.x if ativo else 0.15 + 0.45 * carga
	s.scale = Vector3.ONE * cheio * float(g.get("escala", 0.80))


func _nascer(pt: Dictionary, tipo: String) -> void:
	_conta("nasceu")
	pt["nascer"] = 0.0
	for k in pt["simbolos"]:
		(pt["simbolos"][k] as Node3D).visible = k == tipo
	var fa: CPUParticles3D = pt["faiscas"]
	((fa.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = cor(tipo).lerp(cor(tipo, "cor_miolo"), 0.35)
	(pt["faiscas"] as CPUParticles3D).emitting = true
	var luz: OmniLight3D = pt["luz"]
	if luz != null:
		luz.light_color = cor(tipo)
	var flut: Node3D = pt["flut"]
	_estouro(flut.global_position, cor(tipo).lightened(0.3), 14, 2.0, 0.5)


# Pega o herói vivo mais perto do ponto (o mesmo que a simulação acabou de premiar).
func _coletado(pt: Dictionary, sim) -> void:
	_conta("coleta")
	var tipo := str(pt["tipo"])
	var raiz: Node3D = pt["raiz"]
	var flut: Node3D = pt["flut"]
	var origem := flut.global_position
	var c := cor(tipo)
	var col: Dictionary = cfg.get("coleta", {})
	_estouro(origem, c.lightened(0.2), int(col.get("particulas", 26)), float(col.get("velocidade_particulas", 4.0)), 0.6)
	_flash(origem, c, float(col.get("clarao_forca", 2.0)))
	(pt["faiscas"] as CPUParticles3D).emitting = false
	for k in pt["simbolos"]:
		(pt["simbolos"][k] as Node3D).visible = false
	var quem = null
	var melhor := INF
	var base := Vector2(raiz.position.x, raiz.position.z)
	for m in sim.P:
		if float(m.hp) <= 0.0:
			continue
		var pe: Vector3 = mundo.call(float(m.x), float(m.y))
		var d := base.distance_to(Vector2(pe.x, pe.z))
		if d < melhor:
			melhor = d
			quem = m
	if quem == null or melhor > raio_coleta_m * 2.5:
		return
	_voar(tipo, pt["simbolos"][tipo], origem, quem)


# O símbolo voa num arco até o peito do herói, encolhe e some num brilho.
func _voar(tipo: String, modelo: Node3D, origem: Vector3, quem) -> void:
	_conta("voo")
	var col: Dictionary = cfg.get("coleta", {})
	var s := criar_simbolo(tipo)
	s.name = "VooDoBuff_" + tipo
	add_child(s)
	s.global_transform = modelo.global_transform
	var dur := float(col.get("duracao_voo_s", 0.45))
	var peito := float(col.get("altura_peito_m", 1.1))
	var fim_esc := float(col.get("escala_final", 0.3))
	var voo := {"s": s, "quem": quem, "origem": origem, "peito": peito, "esc0": s.scale, "fim": fim_esc}
	var tw := s.create_tween()
	tw.tween_method(_passo_voo.bind(voo), 0.0, 1.0, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_fim_voo.bind(s, tipo))


func _passo_voo(f: float, voo: Dictionary) -> void:
	var s: Node3D = voo["s"]
	if not is_instance_valid(s):
		return
	var quem = voo["quem"]
	var origem: Vector3 = voo["origem"]
	var alvo: Vector3 = mundo.call(float(quem.x), float(quem.y)) + Vector3.UP * float(voo["peito"])
	var meio := origem.lerp(alvo, 0.5) + Vector3.UP * 0.9
	s.global_position = origem.lerp(meio, f).lerp(meio.lerp(alvo, f), f)
	s.scale = (voo["esc0"] as Vector3).lerp(Vector3.ONE * float(voo["fim"]), f * f)
	s.rotation.y += 0.25


func _fim_voo(s: Node3D, tipo: String) -> void:
	if is_instance_valid(s):
		_estouro(s.global_position, cor(tipo).lightened(0.4), 10, 1.6, 0.35)
		s.queue_free()


func _animar(pt: Dictionary, ativo: bool, tipo: String, carga: float, dt: float) -> void:
	var g: Dictionary = cfg.get("geral", {})
	var fcfg: Dictionary = cfg.get("fantasma", {})
	var tq := tipo if ativo else ""
	var fase: float = float(pt["fase"]) + _t
	var altura := num(tq, "altura_flutuacao_m", 1.25)
	var bob := sin(fase * num(tq, "sobe_desce_velocidade", 1.7)) * num(tq, "sobe_desce_m", 0.14)
	var flut: Node3D = pt["flut"]
	flut.position.y = altura + bob
	var giro := deg_to_rad(num(tq, "giro_graus_por_s", 50.0))
	var pulso := sin(fase * num(tq, "pulso_velocidade", 1.5)) * num(tq, "pulso_brilho", 0.16)
	var c := cor(tipo) if ativo else Color(str(fcfg.get("cor", "#fffae1")))
	# nascer: cresce de 60% a 100% com leve passada do ponto
	pt["nascer"] = minf(1.0, float(pt["nascer"]) + dt / maxf(0.01, float(cfg.get("coleta", {}).get("nascer_s", 0.35))))
	var n := float(pt["nascer"])
	var pop := 0.6 + 0.4 * n + sin(n * PI) * 0.18
	var fantasma: MeshInstance3D = pt["fantasma"]
	fantasma.visible = not ativo
	if ativo:
		var s: Node3D = pt["simbolos"][tipo]
		s.rotation.y = fmod(s.rotation.y + giro * dt, TAU)
		s.scale = Vector3.ONE * pop
		for mi in s.get_children():
			((mi as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("pulso", pulso + (1.0 - n) * 0.8)
	else:
		fantasma.rotation.y = fmod(fantasma.rotation.y + giro * 0.6 * dt, TAU)
		(fantasma.material_override as ShaderMaterial).set_shader_parameter("carga", carga)
	# halo
	var halo: MeshInstance3D = pt["halo"]
	var hs := num(tq, "halo_tamanho_m", 1.9) * (1.0 + pulso * 0.5) * (1.0 if ativo else 0.55 + 0.25 * carga)
	halo.scale = Vector3.ONE * hs
	var mh := halo.material_override as ShaderMaterial
	mh.set_shader_parameter("cor", c)
	mh.set_shader_parameter("forca", num(tq, "halo_forca", 0.55) * (1.0 + pulso) * (1.0 if ativo else 0.25 + 0.35 * carga))
	# anel de coleta no chão
	var ma := (pt["anel"] as MeshInstance3D).material_override as ShaderMaterial
	ma.set_shader_parameter("cor", c)
	ma.set_shader_parameter("forca", num(tq, "anel_forca", 0.85) * (1.0 + pulso * 0.5) if ativo else float(fcfg.get("anel_forca", 0.35)))
	ma.set_shader_parameter("espessura", num(tq, "anel_espessura", 0.045))
	ma.set_shader_parameter("giro", fase * deg_to_rad(num(tq, "anel_giro_graus_por_s", 38.0)))
	ma.set_shader_parameter("carga", 1.0 if ativo else carga)
	ma.set_shader_parameter("ativo", 1.0 if ativo else 0.0)
	ma.set_shader_parameter("reflexo", num(tq, "reflexo_chao_forca", 0.3) * (1.0 + pulso) * (1.0 if ativo else 0.3 * carga))
	# sombra: mais forte e menor quando o objeto está mais baixo
	var ms := (pt["sombra"] as MeshInstance3D).material_override as ShaderMaterial
	var perto := clampf(1.0 - (flut.position.y - altura + 0.2) / 0.6, 0.4, 1.0)
	ms.set_shader_parameter("forca", float(g.get("sombra_forca", 0.5)) * perto * (1.0 if ativo else 0.4))
	(pt["sombra"] as MeshInstance3D).scale = Vector3.ONE * (1.15 - 0.15 * perto)
	# luz suave
	var luz: OmniLight3D = pt["luz"]
	if luz != null:
		luz.visible = ativo or carga > 0.75
		luz.light_color = c
		luz.light_energy = num(tq, "luz_energia", 1.1) * (1.0 + pulso) * (1.0 if ativo else (carga - 0.75) * 1.2)
		luz.position.y = flut.position.y


# ------------------------------------------------------------------ efeitos curtos
var _mat_vivo: Material   # guardado: sem ninguém usando o material, o Godot joga fora o shader e refaz no próximo


func _estouro(pos: Vector3, c: Color, n: int, vel: float, vida: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(1, n)
	p.lifetime = vida
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = vel * 0.45
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, 1.2, 0)
	p.damping_min = vel * 1.1
	p.damping_max = vel * 1.8
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = c
	if _mat_vivo == null:
		_mat_vivo = m
	q.material = m
	p.mesh = q
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(vida + 0.3).timeout.connect(p.queue_free)


# Clarão da coleta: disco de luz no chão que abre e apaga (sem OmniLight: a luz pontual
# acende o piso em quadrados no renderizador Compatibility).
func _flash(pos: Vector3, c: Color, forca: float) -> void:
	var d := _plano("ClaraoDaColeta", raio_coleta_m * 2.4, _sh_anel)
	add_child(d)
	d.global_position = Vector3(pos.x, 0.06, pos.z)
	var m := d.material_override as ShaderMaterial
	m.set_shader_parameter("cor", c)
	m.set_shader_parameter("ativo", 1.0)
	m.set_shader_parameter("espessura", 0.09)
	d.scale = Vector3.ONE * 0.3
	var tw := d.create_tween().set_parallel()
	tw.tween_property(d, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(_apagar_clarao.bind(m, forca), 1.0, 0.0, 0.45)
	tw.chain().tween_callback(d.queue_free)


func _apagar_clarao(v: float, m: ShaderMaterial, forca: float) -> void:
	m.set_shader_parameter("forca", v * forca * 0.5)
	m.set_shader_parameter("reflexo", v * forca * 0.3)


func _conta(k: String) -> void:
	contagem[k] = int(contagem.get(k, 0)) + 1


# ------------------------------------------------------------------ shaders
# Símbolo: cor cheia na face, quinas (chanfro) acendem para a cor de borda, brilho pulsa.
const SHADER_SIMBOLO := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 cor_borda : source_color = vec4(1.0);
uniform float brilho = 2.4;
uniform float pulso = 0.0;
varying float alt;
void vertex() { alt = VERTEX.y; }
void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	float topo = smoothstep(-0.4, 0.45, alt);
	vec3 base = mix(cor.rgb * 0.75, cor.rgb, topo);
	ALBEDO = base * 0.35;
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
	// face na cor cheia; só as quinas (chanfro) clareiam para a cor de borda
	EMISSION = (base + (cor_borda.rgb - base) * fres * 0.6) * brilho * (1.0 + pulso);
}
"""

# Fantasma: gema neutra translúcida que enche de baixo para cima (carga 0 -> 1).
const SHADER_FANTASMA := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;
uniform vec4 cor : source_color = vec4(1.0);
uniform float carga = 0.0;
uniform float alfa_vazio = 0.1;
uniform float alfa_cheio = 0.55;
uniform float altura = 0.4;
varying float alt;
void vertex() { alt = VERTEX.y; }
void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float nivel = mix(-altura, altura, carga);
	float cheio = step(alt, nivel);
	float linha = smoothstep(0.035, 0.0, abs(alt - nivel)) * step(carga, 0.999);
	ALBEDO = cor.rgb * (1.0 + linha * 0.6);
	ALPHA = clamp(mix(alfa_vazio, alfa_cheio, cheio) + fres * 0.35 + linha * 0.5, 0.0, 1.0);
}
"""

# Anel de coleta: linha no raio real, dois reflexos girando, miolo suave e anel menor
# sob o objeto. Na recarga vira arco de progresso neutro.
const SHADER_ANEL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform vec4 cor : source_color = vec4(1.0);
uniform float forca = 0.8;
uniform float espessura = 0.045;
uniform float giro = 0.0;
uniform float carga = 1.0;
uniform float ativo = 1.0;
uniform float reflexo = 0.3;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float linha = smoothstep(espessura, 0.0, abs(r - 0.9));
	float halo = smoothstep(0.22, 0.0, abs(r - 0.9)) * 0.25;
	float a01 = fract((ang + 1.5707963) / 6.2831853);
	float arco = mix(step(a01, carga), 1.0, ativo);
	float miolo = smoothstep(0.9, 0.0, r) * 0.1 * ativo;
	float base = smoothstep(0.03, 0.0, abs(r - 0.3)) * 0.6 + smoothstep(0.3, 0.0, r) * 0.18;
	float brilho_chao = pow(clamp(1.0 - r / 0.6, 0.0, 1.0), 2.0) * reflexo;   // luz do objeto no chão (sem OmniLight)
	float giram = pow(0.5 + 0.5 * cos(2.0 * (ang - giro)), 10.0);
	float a = (linha * (0.45 + 0.55 * giram * ativo) * mix(0.35, 1.0, arco) + halo + miolo + base) * forca + brilho_chao;
	ALBEDO = cor.rgb * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

const SHADER_SOMBRA := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform float forca = 0.5;
void fragment() {
	float r = length((UV - 0.5) * 2.0);
	ALBEDO = vec3(0.0);
	ALPHA = forca * pow(clamp(1.0 - r, 0.0, 1.0), 1.6);
}
"""

const SHADER_HALO := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform vec4 cor : source_color = vec4(1.0);
uniform float forca = 0.5;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	float r = length((UV - 0.5) * 2.0);
	float g = pow(clamp(1.0 - r, 0.0, 1.0), 2.4);
	ALBEDO = cor.rgb * g * forca * 1.6;
	ALPHA = clamp(g * forca, 0.0, 1.0);
}
"""
