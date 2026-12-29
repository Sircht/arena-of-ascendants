extends Node3D
# EFEITOS PRÓPRIOS DO NOCTHAR NA PARTIDA 3D: corrente do Q e eclipse gigante do R.
#
# Só visual: lê o que a simulação já tem (projéteis, atordoamento, áreas) e não muda regra nenhuma.
# Lê apenas campos que vão no snapshot, então o convidado da partida em rede vê igual ao anfitrião.
#
# Corrente de Almas: o Q voa SEM corrente (arte em assets/vfx/projeteis/dk_q_*). A corrente só nasce
# quando o Q acerta: liga a mão do orbe ao alvo, estica e puxa, e o corpo toca o clipe "q_puxao".
# Eclipse: esfera negra com coroa sobre a área do R e disco escuro no chão do tamanho exato do raio.
#
# Quem chama: arena3d/jogo_base.gd, uma linha por quadro. Números em data/nocthar_visual.json.

const CONFIG := "res://data/nocthar_visual.json"
const PPM := 24.0
const CLIPE_PUXAO := "q_puxao"

var cfg := {}
var correntes: Array = []        # {de, para, t, malha, anel}
var eclipses := {}               # chave da área -> {no, esfera, coroa, chao, t, fim}
var _tiros := {}                 # id do projétil -> {o, x, y} do quadro anterior
var _stun := {}                  # lutador -> stun do quadro anterior
var _sumiram: Array = []         # Q que sumiu agora há pouco, esperando o atordoamento do alvo
var _atordoou: Array = []        # alvo que acabou de ser atordoado, esperando o Q sumir
var _mat_elo: StandardMaterial3D
var _elo: TorusMesh
var _sh_coroa: Shader
var _sh_chao: Shader


func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	cfg = d if d is Dictionary else {}
	_mat_elo = StandardMaterial3D.new()
	_mat_elo.albedo_color = _cor("corrente", "cor", "8f5be8")
	_mat_elo.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	_mat_elo.emission_enabled = true
	_mat_elo.emission = _mat_elo.albedo_color
	_mat_elo.emission_energy_multiplier = n("corrente", "brilho", 0.9)
	var contorno := StandardMaterial3D.new()
	contorno.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contorno.albedo_color = Color(0.05, 0.02, 0.12)
	contorno.cull_mode = BaseMaterial3D.CULL_FRONT
	contorno.grow = true
	contorno.grow_amount = 0.022
	_mat_elo.next_pass = contorno
	var passo := n("corrente", "elo_m", 0.30)
	var g := n("corrente", "grossura_m", 0.045)
	_elo = TorusMesh.new()
	_elo.inner_radius = passo * 0.60 - g * 2.0
	_elo.outer_radius = passo * 0.60
	_elo.rings = 12
	_elo.ring_segments = 6
	_elo.material = _mat_elo
	_sh_coroa = Shader.new()
	_sh_coroa.code = SHADER_COROA
	_sh_chao = Shader.new()
	_sh_chao.code = SHADER_CHAO


func n(bloco: String, chave: String, padrao: float) -> float:
	return float((cfg.get(bloco, {}) as Dictionary).get(chave, padrao))


func _cor(bloco: String, chave: String, padrao: String) -> Color:
	return Color.html(str((cfg.get(bloco, {}) as Dictionary).get(chave, padrao)))


## Uma vez por quadro. "corpos" são os nós dos lutadores (mesma ordem de sim.P) e "mundo" leva x, y da simulação para o 3D.
func atualizar(sim, corpos: Array, mundo: Callable, dt: float) -> void:
	for acerto in detectar(sim.P, sim.proj, dt):
		prender(acerto[0], acerto[1])
		var i: int = sim.P.find(acerto[0])
		if i >= 0 and i < corpos.size():
			tocar_puxao(corpos[i].get_node_or_null("Modelo3D"))
	_passo_correntes(sim, corpos, mundo, dt)
	_passo_eclipses(sim, mundo, dt)


# ------------------------------------------------------------------ Q: quem foi fisgado
## Pares [Nocthar, alvo] que se ligaram neste quadro: o Q dele sumiu e, junto, um inimigo perto ficou atordoado.
## Errou, bateu na parede ou foi bloqueado: não há atordoamento, então não há corrente.
func detectar(lutadores: Array, projeteis: Array, dt: float) -> Array:
	var janela := n("corrente", "acerto_janela_s", 0.15)
	var dist := n("corrente", "acerto_distancia_px", 90.0)
	var vivos := {}
	for p in projeteis:
		if p is Dictionary and str(p.get("src", "")) == "q" and p.get("o") != null and str(p["o"].cls) == "dk" and not p.get("dead", false):
			vivos[int(p.get("id", 0))] = {"o": p["o"], "x": float(p["x"]), "y": float(p["y"])}
	for id in _tiros:
		if not vivos.has(id):
			_sumiram.append({"q": _tiros[id], "t": 0.0})
	_tiros = vivos
	for m in lutadores:
		var antes := float(_stun.get(m, 0.0))
		if m.stun > antes + 0.05 and m.hp > 0.0:
			_atordoou.append({"m": m, "t": 0.0})
		_stun[m] = float(m.stun)
	var pares: Array = []
	for s in _sumiram:
		var melhor = null
		var melhor_d := dist
		for a in _atordoou:
			var d := Vector2(a["m"].x, a["m"].y).distance_to(Vector2(s["q"]["x"], s["q"]["y"]))
			if a["m"].team != s["q"]["o"].team and d < melhor_d:
				melhor = a
				melhor_d = d
		if melhor != null:
			pares.append([s["q"]["o"], melhor["m"]])
			_atordoou.erase(melhor)
			s["t"] = INF
	for lista in [_sumiram, _atordoou]:
		for e in lista:
			e["t"] += dt
	_sumiram = _sumiram.filter(func(e): return e["t"] <= janela)
	_atordoou = _atordoou.filter(func(e): return e["t"] <= janela)
	if _stun.size() > lutadores.size() + 8:
		_stun.clear()            # rodada nova recria os lutadores
	return pares


## O corpo crava os pés e puxa com o peso. Não toca por cima de outra skill, corrida, dash ou morte.
func tocar_puxao(modelo) -> void:
	if modelo == null or modelo.cls != "dk" or modelo.ap == null or not modelo.ap.has_animation(CLIPE_PUXAO):
		return
	if str(modelo.estado) in ["idle", "hurt"] or str(modelo.estado).begins_with("golpe:q"):
		modelo._tocar("golpe:q_puxao", CLIPE_PUXAO, true, 1.0, 0.06)


# ------------------------------------------------------------------ Q: a corrente
func prender(de, para) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _elo
	mm.instance_count = int(n("corrente", "elos_maximo", 60))
	mm.visible_instance_count = 0
	var malha := MultiMeshInstance3D.new()
	malha.multimesh = mm
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malha.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 20, 120))
	add_child(malha)
	var anel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	var r := n("corrente", "anel_alvo_m", 0.46)
	tm.inner_radius = r - 0.09
	tm.outer_radius = r
	tm.rings = 24
	tm.ring_segments = 6
	tm.material = _mat_elo
	anel.mesh = tm
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anel.visible = false
	add_child(anel)
	correntes.append({"de": de, "para": para, "t": 0.0, "malha": malha, "anel": anel})


func _mao(sim, corpos: Array, mundo: Callable, m) -> Vector3:
	var i: int = sim.P.find(m)
	if i >= 0 and i < corpos.size():
		var modelo = corpos[i].get_node_or_null("Modelo3D")
		if modelo != null and modelo.esqueleto != null:
			var osso: int = modelo.esqueleto.find_bone("orbe")
			if osso >= 0:
				return modelo.esqueleto.global_transform * modelo.esqueleto.get_bone_global_pose(osso).origin
	return mundo.call(m.x, m.y) + Vector3(0, 1.3, 0)


func _corpo_visivel(sim, corpos: Array, m) -> bool:
	var i: int = sim.P.find(m)
	return i >= 0 and i < corpos.size() and corpos[i].visible


func _passo_correntes(sim, corpos: Array, mundo: Callable, dt: float) -> void:
	var dura := n("corrente", "duracao_s", 0.62)
	var some := n("corrente", "sumir_s", 0.20)
	var restam: Array = []
	for c in correntes:
		c["t"] += dt
		var t: float = c["t"]
		# alguém caiu, saiu ou o Nocthar foi interrompido: a corrente solta na hora
		if t < dura and (c["de"].hp <= 0.0 or c["para"].hp <= 0.0 or not sim.P.has(c["de"]) or not sim.P.has(c["para"]) or c["de"].stun > 0.0):
			c["t"] = dura
			t = dura
		if t >= dura + some:
			c["malha"].queue_free()
			c["anel"].queue_free()
			continue
		restam.append(c)
		# na névoa a corrente não entrega ninguém escondido
		var ve: bool = _corpo_visivel(sim, corpos, c["de"]) and _corpo_visivel(sim, corpos, c["para"])
		c["malha"].visible = ve
		c["anel"].visible = ve
		if not ve:
			continue
		var a := _mao(sim, corpos, mundo, c["de"])
		var b: Vector3 = mundo.call(c["para"].x, c["para"].y) + Vector3(0, n("corrente", "altura_alvo_m", 1.05), 0)
		_desenhar(c, a, b, t, clampf((t - dura) / some, 0.0, 1.0))
	correntes = restam


## Elos alternados a 90 graus. Sai da mão, chega no alvo em "esticar_s", a folga some e fica reta enquanto puxa.
func _desenhar(c: Dictionary, a: Vector3, b: Vector3, t: float, sumindo: float) -> void:
	var estica := maxf(0.01, n("corrente", "esticar_s", 0.07))
	var ate := clampf(t / estica, 0.0, 1.0)
	var passo := n("corrente", "elo_m", 0.30)
	var reta := b - a
	var dist := reta.length()
	var mm: MultiMesh = c["malha"].multimesh
	var qtd := clampi(int(ceil(dist / passo)), 1, mm.instance_count)
	var folga := n("corrente", "folga_m", 0.42) * exp(-maxf(0.0, t - estica) * 14.0)
	var dir := reta / maxf(dist, 0.001)
	var lado := dir.cross(Vector3.UP)
	lado = lado.normalized() if lado.length() > 0.01 else Vector3.RIGHT
	var cima := lado.cross(dir)
	mm.visible_instance_count = int(ceil(qtd * ate))
	for i in qtd:
		var k := (i + 0.5) / float(qtd)
		var onda := sin(k * PI) * sin(k * TAU * 1.5 + t * 40.0) * folga
		var pos := a + reta * k + cima * onda + Vector3.DOWN * sumindo * sumindo * sin(k * PI) * 0.8
		var gira := PI * 0.5 * float(i % 2) + PI * 0.25
		var plano := lado * cos(gira) + cima * sin(gira)
		var normal := dir.cross(plano)
		var s := 1.0 - sumindo
		# elo comprido no sentido da corrente
		mm.set_instance_transform(i, Transform3D(Basis(dir * 1.12 * s, -normal * s, plano * 0.66 * s), pos))
	var anel: MeshInstance3D = c["anel"]
	anel.visible = ate >= 1.0
	anel.position = b
	anel.basis = Basis(Vector3.UP, t * 9.0) * Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * maxf(0.01, (1.0 + 0.6 * exp(-t * 16.0)) * (1.0 - sumindo)))


# ------------------------------------------------------------------ R: o eclipse
func _passo_eclipses(sim, mundo: Callable, dt: float) -> void:
	var vistos := {}
	for a in sim.na_tela(sim.areas):
		if not (a is Dictionary) or str(a.get("src", "")) != "r" or a.get("o") == null or str(a["o"].cls) != "dk":
			continue
		var chave := "%d:%d:%d" % [sim.P.find(a["o"]), roundi(float(a["x"])), roundi(float(a["y"]))]
		vistos[chave] = true
		if not eclipses.has(chave):
			eclipses[chave] = _criar_eclipse(mundo.call(a["x"], a["y"]), float(a["r"]) / PPM)
		var e: Dictionary = eclipses[chave]
		e["t"] = float(a.get("t", 0.0))
		e["fim"] = -1.0
		var espera := maxf(0.01, float(a.get("delay", 0.6)))
		var k := clampf(e["t"] / espera, 0.0, 1.0)
		_por_eclipse(e, k * k * (3.0 - 2.0 * k), 1.0 if e["t"] >= espera else 0.0, 0.0, dt)
	var fechar := maxf(0.01, n("eclipse", "fechar_s", 0.22))
	for chave in eclipses.keys():
		if vistos.has(chave):
			continue
		var e: Dictionary = eclipses[chave]
		e["fim"] = maxf(0.0, float(e["fim"])) + dt
		if e["fim"] >= fechar:
			e["no"].queue_free()
			eclipses.erase(chave)
		else:
			_por_eclipse(e, 1.0, 1.0, e["fim"] / fechar, dt)


var _mat_vivo: Material   # guardado: sem ninguém usando o material, o Godot joga fora o shader e refaz no próximo


func _criar_eclipse(pos: Vector3, raio_m: float) -> Dictionary:
	var no := Node3D.new()
	no.position = pos
	add_child(no)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * raio_m * 2.0
	chao.mesh = pm
	chao.position.y = 0.07
	chao.material_override = _material(_sh_chao)
	chao.material_override.render_priority = 19
	chao.material_override.set_shader_parameter("alfa", n("eclipse", "chao_alfa", 0.62))
	var esfera := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = n("eclipse", "esfera_raio_m", 1.25)
	sm.height = sm.radius * 2.0
	sm.radial_segments = 32
	sm.rings = 16
	var preto := StandardMaterial3D.new()
	preto.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preto.albedo_color = Color(0.018, 0.008, 0.045)
	# por cima do atlas pintado do chão, que é translúcido e não testa profundidade
	preto.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preto.render_priority = 20
	if _mat_vivo == null:
		_mat_vivo = preto
	sm.material = preto
	esfera.mesh = sm
	esfera.position.y = n("eclipse", "altura_m", 4.2)
	var coroa := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * n("eclipse", "coroa_m", 5.4)
	coroa.mesh = q
	coroa.material_override = _material(_sh_coroa)
	coroa.material_override.set_shader_parameter("raio_esfera", sm.radius / q.size.x * 2.0)
	coroa.position.y = esfera.position.y
	coroa.material_override.render_priority = 21
	for x in [chao, esfera, coroa]:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(x)
	return {"no": no, "esfera": esfera, "coroa": coroa, "chao": chao, "t": 0.0, "fim": -1.0, "giro": 0.0}


func _material(sh: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("cor", _cor("eclipse", "cor", "a657ff"))
	m.set_shader_parameter("ouro", _cor("eclipse", "ouro", "ffcf73"))
	return m


## abre: 0 a 1 durante o aviso. ativo: 1 enquanto suga. fecha: 0 a 1 depois que a área acaba.
func _por_eclipse(e: Dictionary, abre: float, ativo: float, fecha: float, dt: float) -> void:
	e["giro"] = float(e["giro"]) + deg_to_rad(n("eclipse", "giro_graus_s", 40.0)) * dt * (1.0 + ativo)
	var pulso := 1.0 + 0.035 * sin(float(e["t"]) * 11.0) * ativo
	var s := maxf(0.01, abre * pulso * (1.0 - fecha * fecha))
	e["esfera"].scale = Vector3.ONE * s
	e["coroa"].scale = Vector3.ONE * maxf(0.01, abre * pulso * (1.0 + fecha * 0.9))
	for x in [e["coroa"], e["chao"]]:
		var m: ShaderMaterial = x.material_override
		m.set_shader_parameter("abre", abre)
		m.set_shader_parameter("ativo", ativo)
		m.set_shader_parameter("fecha", fecha)
		m.set_shader_parameter("giro", e["giro"])


func _exit_tree() -> void:
	correntes.clear()
	eclipses.clear()


# coroa do eclipse: anel fino e quente colado na esfera, raios largos e poucos, sempre de frente para a câmera
const SHADER_COROA := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color;
uniform vec4 ouro : source_color;
uniform float raio_esfera = 0.46;
uniform float abre = 1.0;
uniform float ativo = 0.0;
uniform float fecha = 0.0;
uniform float giro = 0.0;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + giro;
	float fora = max(0.0, r - raio_esfera);
	float raio = 0.5 + 0.5 * cos(a * 8.0);
	float longo = 0.5 + 0.5 * cos(a * 4.0);
	float alcance = mix(0.10, 0.40, pow(raio, 3.0) * (0.45 + 0.55 * longo)) * (0.6 + 0.4 * ativo);
	float chama = 1.0 - smoothstep(alcance * 0.55, alcance, fora);
	float anel = 1.0 - smoothstep(0.035, 0.065, fora);
	vec3 c = mix(cor.rgb, ouro.rgb, anel);
	float borda = 1.0 - smoothstep(0.9, 1.0, r);
	ALBEDO = c;
	ALPHA = max(anel, chama * 0.85) * step(raio_esfera * 0.86, r) * borda * smoothstep(0.0, 0.25, abre) * (1.0 - fecha);
}"

# chão: disco escuro do tamanho exato da área, lua dourada fechando durante o aviso e braços sendo sugados
const SHADER_CHAO := "shader_type spatial;
#include \"res://shaders/chao_vivo.gdshaderinc\"
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color;
uniform vec4 ouro : source_color;
uniform float alfa = 0.62;
uniform float abre = 1.0;
uniform float ativo = 0.0;
uniform float fecha = 0.0;
uniform float giro = 0.0;
varying vec2 lugar;
void vertex() { lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float n = ch_ruido(lugar * 2.4 + giro * 0.4) * 0.6 + ch_ruido(lugar * 6.0) * 0.4;
	float beira = 1.0 - r - n * 0.13;   // a escuridão termina roída, em brasa dourada, sem aro
	float dentro = smoothstep(0.0, 0.012, beira);
	float sombra = 1.0 - smoothstep(abre - 0.03, abre + 0.001, r);
	float borda = (1.0 - smoothstep(0.012, 0.055, beira)) * dentro;
	float braco = smoothstep(0.62, 0.80, 0.5 + 0.5 * cos(a * 5.0 + giro * 3.0 - 7.0 * log(max(r, 0.05)))) * smoothstep(0.12, 0.35, r) * (1.0 - smoothstep(0.80, 0.93, r));
	vec3 c = mix(vec3(0.05, 0.02, 0.12), cor.rgb * 0.75, braco * ativo);
	c = mix(c, mix(cor.rgb, ouro.rgb, abre), borda);
	float al = max(sombra * alfa * mix(0.8, 1.0, ativo) + braco * ativo * 0.25, borda * 0.95);
	ALBEDO = c;
	ALPHA = clamp(al, 0.0, 1.0) * dentro * (1.0 - fecha);
}"
