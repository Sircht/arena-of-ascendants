extends Node3D
# METEORO EM 3D (evento Chuva de Meteoros, partida 3D em arena3d/jogo_base.gd).
# Só desenho: lê sim.meteoros ({x, y, t}) e os números de regra em data/cartas.json
# (meteoro_aviso, meteoro_raio). Dano e tempo continuam em nucleo/cartas.gd.
# Aparência em data/meteoro_3d.json. Passo a passo: arena3d/COMO-TROCAR-METEORO.md.
#
# Peças de cada meteoro (nomes iguais aos nós):
#   AvisoNoChao   círculo vermelho que enche até cair (raio real do dano)
#   Sombra        mancha escura que cresce e escurece com a queda
#   Pedra         rocha irregular modelada aqui, fendas de lava emissivas, tombando
#   Chama         cone de fogo aditivo apontando para trás da trajetória
#   Faiscas/Fumaca partículas do rastro (ficam no ar, não grudam na pedra)
#   Luz           luz pontual laranja que acompanha a queda
# No impacto: explosão de partículas, onda no chão, fragmentos de rocha voando,
# clarão de luz e cratera escura que some devagar.

const DADOS := "res://data/meteoro_3d.json"
const PPM := 24.0
const MAXIMO := 8

var cfg := {}
var mundo: Callable          # (x, y) da simulação -> Vector3 no chão
var contagem := {}           # para teste: "caiu", "impacto"
var _slots: Array = []
var _impactos: Array = []
var _vistos := {}            # chave "x,y" -> {pos: Vector3, k: float}
var _malha_rocha: ArrayMesh
var _t := 0.0


static func ler_cfg() -> Dictionary:
	var f := FileAccess.open(DADOS, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func num(chave: String, reserva: float) -> float:
	return float(cfg.get(chave, reserva))


func cor(chave: String, reserva: String) -> Color:
	return Color(str(cfg.get(chave, reserva)))


func preparar(funcao_mundo: Callable) -> void:
	cfg = ler_cfg()
	mundo = funcao_mundo
	_malha_rocha = _rocha(num("rocha_raio_m", 0.85))
	for i in range(MAXIMO):
		_slots.append(_criar_slot(i))
	for i in range(4):
		_impactos.append(_criar_impacto(i))


# ------------------------------------------------------------------ rocha
# Icosaedro subdividido com deslocamento por ruído: pedra irregular de verdade,
# faces planas (flat shading) e cor por vértice. O canal R da cor guarda a fenda
# de lava (0 pedra, 1 lava), que o shader acende com emissão pulsante.
func _rocha(raio: float) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var v: Array = []
	for s in [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t],
			[0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]]:
		v.append(Vector3(s[0], s[1], s[2]).normalized())
	var f: Array = [[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],
		[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],
		[6,2,10],[8,6,7],[9,8,1]]
	for _vez in range(2):
		var meio := {}
		var nf: Array = []
		for tri in f:
			var m: Array = []
			for e in range(3):
				var a: int = tri[e]
				var b: int = tri[(e + 1) % 3]
				var chave := "%d_%d" % [mini(a, b), maxi(a, b)]
				if not meio.has(chave):
					meio[chave] = v.size()
					v.append(((v[a] + v[b]) * 0.5).normalized())
				m.append(meio[chave])
			nf.append_array([[tri[0], m[0], m[2]], [tri[1], m[1], m[0]],
				[tri[2], m[2], m[1]], [m[0], m[1], m[2]]])
		f = nf
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	for tri in f:
		var pts: Array = []
		for idx in tri:
			var d: Vector3 = v[idx]
			var n := sin(d.x * 5.1) * cos(d.y * 4.3) + sin(d.z * 6.7 + d.x * 3.0) * 0.7 \
				+ sin((d.x + d.y + d.z) * 9.0) * 0.35
			pts.append(d * raio * (0.82 + 0.16 * n))
		var normal: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		for p in pts:
			pos.append(p)
			nor.append(normal)
			var fenda := smoothstep(0.55, 0.95, absf(sin(p.x * 4.0 + p.y * 7.0) * sin(p.z * 5.0 - p.y * 3.0)))
			var tom := 0.5 + 0.5 * sin(p.x * 11.0 + p.z * 13.0)
			col.append(Color(fenda, tom, 0.0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = col
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha


func _shader(codigo: String) -> Shader:
	var s := Shader.new()
	s.code = codigo
	return s


func _mat_shader(codigo: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(codigo)
	return m


const SH_ROCHA := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec4 cor_pedra : source_color = vec4(0.23, 0.17, 0.15, 1.0);
uniform vec4 cor_clara : source_color = vec4(0.42, 0.29, 0.22, 1.0);
uniform vec4 cor_fenda : source_color = vec4(1.0, 0.42, 0.1, 1.0);
uniform float brilho = 2.6;
varying vec2 dado;
void vertex() { dado = COLOR.rg; }
void fragment() {
	ALBEDO = mix(cor_pedra.rgb, cor_clara.rgb, dado.y);
	ROUGHNESS = 1.0;
	EMISSION = cor_fenda.rgb * dado.x * brilho * (0.85 + 0.3 * sin(TIME * 7.0 + dado.y * 20.0));
}
"""

const SH_CHAMA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 cor_base : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform vec4 cor_ponta : source_color = vec4(1.0, 0.15, 0.02, 1.0);
varying float altura;
void vertex() { altura = UV.y; }
void fragment() {
	float tremor = 0.8 + 0.35 * sin(TIME * 31.0 + altura * 14.0);
	ALBEDO = mix(cor_base.rgb, cor_ponta.rgb, altura) * 1.35 * tremor;
	ALPHA = pow(1.0 - altura, 1.6) * 0.45;
}
"""

const SH_AVISO := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.23, 0.1, 1.0);
uniform float progresso = 0.0;
uniform float tempo = 0.0;
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	if (r > 1.0) discard;
	float pisca = 0.65 + 0.35 * sin(tempo * (10.0 + progresso * 22.0));
	float anel = smoothstep(0.06, 0.0, abs(r - 0.97));
	float miolo = step(r, progresso) * 0.30;
	float mira = smoothstep(0.05, 0.0, abs(r - 0.35)) * 0.7;
	ALBEDO = cor.rgb * 1.6;
	ALPHA = clamp(0.14 * pisca + miolo + anel * 0.9 + mira, 0.0, 1.0);
}
"""

const SH_SOMBRA := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float forca = 0.5;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	if (r > 1.0) discard;
	ALBEDO = vec3(0.02, 0.01, 0.01);
	ALPHA = forca * pow(1.0 - r, 1.4);
}
"""

const SH_ONDA := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.5, 0.15, 1.0);
uniform float progresso = 0.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	if (r > 1.0) discard;
	float anel = smoothstep(0.18, 0.0, abs(r - progresso));
	ALBEDO = cor.rgb * 2.4;
	ALPHA = anel * (1.0 - progresso);
}
"""


func _disco(mat: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.0, 2.0)
	mi.mesh = plano
	mi.material_override = mat
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


var _mats_vivos: Array = []   # guardado: sem ninguém usando o material, o Godot joga fora o shader e refaz no próximo


func _particulas(qtd: int, vida: float, tamanho: float, cor_ini: Color, cor_fim: Color,
		vel: float, grav: float, espalha: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = espalha
	pm.initial_velocity_min = vel * 0.5
	pm.initial_velocity_max = vel
	pm.gravity = Vector3(0, grav, 0)
	pm.scale_min = tamanho * 0.6
	pm.scale_max = tamanho
	var grad := Gradient.new()
	grad.set_color(0, cor_ini)
	grad.set_color(1, cor_fim)
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _textura_redonda()   # sem isto a partícula é um quadrado
	if _mats_vivos.is_empty():
		_mats_vivos = [pm, m]
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p


var _tex_redonda: ImageTexture


func _textura_redonda() -> ImageTexture:
	if _tex_redonda != null:
		return _tex_redonda
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - r, 0.0, 1.0)))
	_tex_redonda = ImageTexture.create_from_image(img)
	return _tex_redonda


func _criar_slot(i: int) -> Dictionary:
	var raiz := Node3D.new()
	raiz.name = "Meteoro_%d" % i
	raiz.visible = false
	add_child(raiz)
	var mat_aviso := _mat_shader(SH_AVISO)
	mat_aviso.set_shader_parameter("cor", cor("aviso_cor", "#ff3b1a"))
	var aviso := _disco(mat_aviso, 0.06)
	aviso.name = "AvisoNoChao"
	raiz.add_child(aviso)
	var mat_sombra := _mat_shader(SH_SOMBRA)
	var sombra := _disco(mat_sombra, 0.09)
	sombra.name = "Sombra"
	raiz.add_child(sombra)
	var corpo := Node3D.new()
	corpo.name = "Corpo"
	raiz.add_child(corpo)
	var pedra := MeshInstance3D.new()
	pedra.name = "Pedra"
	pedra.mesh = _malha_rocha
	var mat_rocha := _mat_shader(SH_ROCHA)
	mat_rocha.set_shader_parameter("cor_pedra", cor("rocha_cor", "#3a2c26"))
	mat_rocha.set_shader_parameter("cor_clara", cor("rocha_cor_clara", "#6b4a38"))
	mat_rocha.set_shader_parameter("cor_fenda", cor("fenda_cor", "#ff6a1a"))
	mat_rocha.set_shader_parameter("brilho", num("fenda_brilho", 2.6))
	pedra.material_override = mat_rocha
	pedra.extra_cull_margin = 12.0   # tombando e caindo rápido, nunca some por culling
	corpo.add_child(pedra)
	var chama := MeshInstance3D.new()
	chama.name = "Chama"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = num("chama_largura_m", 1.5) * 0.5
	cone.height = num("chama_comprimento_m", 4.2)
	cone.radial_segments = 14
	cone.cap_top = false
	cone.cap_bottom = false   # tampa do cone virava quadrado branco aditivo
	chama.mesh = cone
	chama.material_override = _mat_shader(SH_CHAMA)
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama.extra_cull_margin = 12.0
	corpo.add_child(chama)
	var faiscas := _particulas(int(num("faiscas_quantidade", 90)), 0.55, 0.07,
		Color(1.6, 0.8, 0.25, 1), Color(1.2, 0.25, 0.05, 0), 2.5, 1.5, 35.0)
	faiscas.name = "Faiscas"
	corpo.add_child(faiscas)
	var fumaca := _particulas(int(num("fumaca_quantidade", 36)), 0.9, 0.3,
		Color(0.25, 0.2, 0.18, 0.35), Color(0.15, 0.13, 0.12, 0), 1.2, 2.0, 30.0)
	fumaca.name = "Fumaca"
	corpo.add_child(fumaca)
	var luz := OmniLight3D.new()
	luz.name = "Luz"
	luz.light_color = Color(1.0, 0.45, 0.15)
	luz.light_energy = num("luz_energia", 2.2)
	luz.omni_range = num("luz_alcance_m", 9.0)
	corpo.add_child(luz)
	return {"raiz": raiz, "aviso": aviso, "mat_aviso": mat_aviso, "sombra": sombra,
		"mat_sombra": mat_sombra, "corpo": corpo, "pedra": pedra, "chama": chama,
		"faiscas": faiscas, "fumaca": fumaca, "luz": luz}


func _criar_impacto(i: int) -> Dictionary:
	var raiz := Node3D.new()
	raiz.name = "Impacto_%d" % i
	raiz.visible = false
	add_child(raiz)
	var mat_onda := _mat_shader(SH_ONDA)
	var onda := _disco(mat_onda, 0.12)
	onda.name = "Onda"
	raiz.add_child(onda)
	var mat_cratera := _mat_shader(SH_SOMBRA)
	var cratera := _disco(mat_cratera, 0.05)
	cratera.name = "Cratera"
	raiz.add_child(cratera)
	var explosao := _particulas(int(num("impacto_particulas", 140)), 0.8, 0.09,
		Color(1.6, 0.8, 0.25, 1), Color(0.9, 0.2, 0.05, 0), 6.0, -9.0, 55.0)
	explosao.name = "Explosao"
	explosao.one_shot = true
	explosao.explosiveness = 0.92
	raiz.add_child(explosao)
	var luz := OmniLight3D.new()
	luz.name = "Clarao"
	luz.light_color = Color(1.0, 0.55, 0.2)
	luz.omni_range = num("luz_alcance_m", 9.0) * 1.6
	luz.position.y = 1.2
	raiz.add_child(luz)
	var fragmentos: Array = []
	for j in range(int(num("impacto_fragmentos", 9))):
		var frag := MeshInstance3D.new()
		frag.name = "Fragmento_%d" % j
		frag.mesh = _malha_rocha
		frag.scale = Vector3.ONE * 0.22
		raiz.add_child(frag)
		fragmentos.append({"no": frag, "vel": Vector3.ZERO, "giro": Vector3.ZERO})
	return {"raiz": raiz, "onda": onda, "mat_onda": mat_onda, "cratera": cratera,
		"mat_cratera": mat_cratera, "explosao": explosao, "luz": luz,
		"fragmentos": fragmentos, "t": 99.0, "raio": 3.0}


func _impactar(pos: Vector3, raio_m: float) -> void:
	contagem["impacto"] = int(contagem.get("impacto", 0)) + 1
	var imp: Dictionary = _impactos[0]
	for cand in _impactos:
		if float(cand["t"]) > float(imp["t"]):
			imp = cand
	imp["t"] = 0.0
	imp["raio"] = raio_m
	imp["raiz"].position = pos
	imp["raiz"].visible = true
	imp["onda"].scale = Vector3(raio_m * 1.7, 1, raio_m * 1.7)
	imp["cratera"].scale = Vector3(raio_m, 1, raio_m)
	imp["explosao"].position.y = 0.4
	imp["explosao"].restart()
	imp["luz"].light_energy = num("luz_energia", 2.2) * 3.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 131.0 + pos.z * 17.0) + contagem["impacto"]
	for frag in imp["fragmentos"]:
		var ang := rng.randf() * TAU
		frag["vel"] = Vector3(cos(ang) * rng.randf_range(2.0, 5.5),
			rng.randf_range(4.5, 8.5), sin(ang) * rng.randf_range(2.0, 5.5))
		frag["giro"] = Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9))
		frag["no"].position = Vector3(0, 0.3, 0)
		frag["no"].visible = true


# Chamado a cada frame pela partida 3D. Só lê sim.meteoros.
func atualizar(sim, dt: float) -> void:
	_t += dt
	var aviso_t: float = sim.ccfg("meteoro_aviso", 1.3)
	var raio_m: float = sim.ccfg("meteoro_raio", 70.0) / PPM
	var agora := {}
	for mt in sim.meteoros:
		agora["%d,%d" % [int(mt["x"]), int(mt["y"])]] = mt
	for chave in _vistos.keys():
		if not agora.has(chave):
			var antes: Dictionary = _vistos[chave]
			if float(antes["k"]) > 0.55:
				_impactar(antes["pos"], raio_m)
			_vistos.erase(chave)
	var i := 0
	for chave in agora:
		var mt: Dictionary = agora[chave]
		var k := clampf(float(mt["t"]) / aviso_t, 0.0, 1.0)
		var chao: Vector3 = mundo.call(float(mt["x"]), float(mt["y"]))
		_vistos[chave] = {"pos": chao, "k": k}
		if i >= MAXIMO:
			continue
		var s: Dictionary = _slots[i]
		i += 1
		if not s["raiz"].visible:
			contagem["caiu"] = int(contagem.get("caiu", 0)) + 1
		s["raiz"].visible = true
		s["raiz"].position = chao
		s["aviso"].scale = Vector3(raio_m, 1, raio_m)
		s["mat_aviso"].set_shader_parameter("progresso", k)
		s["mat_aviso"].set_shader_parameter("tempo", _t)
		var queda := k * k
		var alt := num("altura_queda_m", 15.0) * (1.0 - queda)
		var desvio := num("desvio_queda_m", 6.5) * (1.0 - queda)
		var pos := Vector3(desvio, alt + num("rocha_raio_m", 0.85) * 0.7, -desvio * 0.45)
		s["corpo"].position = pos
		# sombra: pequena e fraca longe, grande e escura chegando (leitura do impacto)
		var sombra_r := lerpf(0.5, raio_m * 0.55, queda)
		s["sombra"].scale = Vector3(sombra_r, 1, sombra_r)
		s["sombra"].position = Vector3(pos.x * 0.25, 0.09, pos.z * 0.25)
		s["mat_sombra"].set_shader_parameter("forca", num("sombra_forca", 0.55) * lerpf(0.25, 1.0, queda))
		s["pedra"].rotate_x(deg_to_rad(num("giro_graus_por_s", 260.0)) * dt)
		s["pedra"].rotate_z(deg_to_rad(num("giro_graus_por_s", 260.0)) * 0.6 * dt)
		# chama aponta para trás da trajetória (contrário à velocidade)
		var vel := Vector3(-desvio, -alt, desvio * 0.45).normalized()
		var chama: MeshInstance3D = s["chama"]
		chama.position = -vel * num("chama_comprimento_m", 4.2) * 0.42
		chama.quaternion = Quaternion(Vector3.UP, -vel) if absf(vel.y) < 0.999 \
			else Quaternion(Vector3.RIGHT, PI * 0.5)
		chama.scale = Vector3(1, lerpf(0.7, 1.25, queda), 1)
		s["faiscas"].emitting = true
		s["fumaca"].emitting = true
		s["luz"].light_energy = num("luz_energia", 2.2) * lerpf(0.6, 1.6, queda)
	for j in range(i, MAXIMO):
		var s: Dictionary = _slots[j]
		s["raiz"].visible = false
		s["faiscas"].emitting = false
		s["fumaca"].emitting = false
	for imp in _impactos:
		if float(imp["t"]) > num("cratera_segundos", 4.0):
			imp["raiz"].visible = false
			continue
		imp["t"] = float(imp["t"]) + dt
		var t: float = imp["t"]
		imp["mat_onda"].set_shader_parameter("progresso", clampf(t / 0.55, 0.0, 1.0))
		imp["mat_cratera"].set_shader_parameter("forca",
			0.75 * clampf(1.0 - t / num("cratera_segundos", 4.0), 0.0, 1.0))
		imp["luz"].light_energy = maxf(0.0, num("luz_energia", 2.2) * 3.0 * (1.0 - t / 0.4))
		for frag in imp["fragmentos"]:
			var no: MeshInstance3D = frag["no"]
			if no.position.y < 0.1 and frag["vel"].y < 0.0:
				no.visible = t < 1.2
				continue
			frag["vel"] = frag["vel"] + Vector3(0, -16.0, 0) * dt
			no.position += frag["vel"] * dt
			no.rotate_x(frag["giro"].x * dt)
			no.rotate_z(frag["giro"].z * dt)
