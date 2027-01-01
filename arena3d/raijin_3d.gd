extends Node3D
# RAIJIN: o corpo de lobo do Sirius. Entra no lugar do modelo humano enquanto sirius_forma == 1 (arena3d/heroi_visual_3d.gd) e
# escolhe os próprios clipes pelo estado da simulação. Só desenho. Modelo: ferramentas/raijin/gerar.py. Transparência: shaders/raijin.gdshader.

const MODELO := "res://assets/sirius/3d/raijin.glb"
const SOMBREADOR := preload("res://shaders/raijin.gdshader")
const PELE := preload("res://nucleo/pele_heroi.gd")
const ESCALA := 1.5
const VEL_GALOPE := 248.0        # px/s em que as patas não escorregam
const VEL_TROTE := 185.0
const LOOPS := ["idle", "run", "walk", "ira", "stun", "selecao"]
const GOLPES := {"garra_d": "garra_d", "garra_e": "garra_e", "rugido": "rugido", "uivo": "uivo", "salto": "salto", "vira": "vira"}
const BOTES := {"garra_d": .12, "garra_e": .12, "rugido": -0.12, "uivo": 0.04, "vira": 0.0}   # metros; negativo = coice
const MISTURA := 0.12

var modelo: Node3D
var ap: AnimationPlayer
var esqueleto: Skeleton3D
var clipe := ""
var _mats: Array = []            # fundo e pintura
var _solidos: Array = []
var _pele := "-"                # skin vestida agora
var _seq = null
var _seq_left := 0.0
var _nasce := 1.0
var _gesto := ""
var _tempo_gesto := 0.0
var _camadas := {}
var _direcao := -1
var _combatendo := 0.0
var _movendo := false
var _bote := 0.0                 # tranco do golpe: 1 na hora, 0 no fim. O corpo recua um nada, avança e assenta
var _bote_m := 0.0               # metros que o bote anda para a frente (negativo: coice)
var _estica := 0.0               # alongado no salto, achatado quando cai
var _estica_v := 0.0
var _rumo := 0.0
var _inclina := 0.0              # deita para dentro da curva



func _init() -> void:
	modelo = (load(MODELO) as PackedScene).instantiate()
	modelo.scale = Vector3.ONE * ESCALA
	add_child(modelo)
	ap = modelo.find_children("*", "AnimationPlayer", true, false)[0]
	esqueleto = modelo.find_children("*", "Skeleton3D", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for n in LOOPS:
		ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for i in 8:
		ap.get_animation("trote_%d" % i).loop_mode = Animation.LOOP_LINEAR
	# Os movimentos de ataque vêm dos clipes originais. Preservar os apoios.
	for nome in ["garra_d", "garra_e", "rugido", "uivo"]:
		var anim := ap.get_animation(nome)
		var canais := []
		for i in anim.get_track_count():
			if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:
				continue
			var osso := str(anim.track_get_path(i).get_concatenated_subnames())
			var pata := ".R" if nome == "garra_d" else ".L"
			var garra := str(nome).begins_with("garra_") and (osso == "chest" or (osso.ends_with(pata) and osso.get_slice(".", 0) in ["escapula", "braco", "ante", "punho", "pata"]))
			if garra or osso in ["neck", "head", "jaw", "juba_1", "juba_2"]:
				canais.append([esqueleto.find_bone(osso), i])
		_camadas[nome] = canais
	vestir_pele("")


## PNGs e cores da skin (data/skins_sirius.json). Corpo translúcido, cristal e tambores sólidos.
func vestir_pele(skin: String) -> void:
	if skin == _pele:
		return
	_pele = skin
	_mats.clear()
	_solidos.clear()
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).contains("Corpo"):
			PELE.vestir([mi], "sirius", skin, "raijin")
			_solidos.append(mi)
			continue
		var fundo := ShaderMaterial.new()
		fundo.shader = SOMBREADOR
		for nome in ["cor", "brilho", "solidez"]:
			fundo.set_shader_parameter(nome, PELE.textura("sirius", skin, "raijin_" + nome))
		for nome in ["contorno_cheio", "contorno_vazio", "luz_interna", "fio"]:
			fundo.set_shader_parameter("tom_" + nome, PELE.cor("sirius", skin, nome))
		var pinta: ShaderMaterial = fundo.duplicate()
		fundo.set_shader_parameter("fundo", true)
		pinta.render_priority = 1
		fundo.next_pass = pinta
		mi.material_override = fundo
		_mats = [fundo, pinta]


func tocar(nome: String, vel := 1.0, de_novo := false, mistura := MISTURA) -> void:
	if clipe != nome or de_novo:
		if de_novo and clipe == nome:
			ap.stop(true)
		ap.play(nome, mistura)
		clipe = nome
	ap.speed_scale = vel


## Aparece agora: o corpo se junta a partir das faíscas.
func nascer() -> void:
	_gesto = ""
	_seq = null
	_movendo = false
	_combatendo = 0.0
	_direcao = -1
	_bote = 0.0
	_inclina = 0.0
	_estica = 0.0
	_estica_v = 0.0
	_nasce = 0.0
	clipe = ""


func osso(nome: String) -> Vector3:
	var i := esqueleto.find_bone(nome)
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(i).origin if i >= 0 else global_position + Vector3.UP


## `dt` zero = congelado. `presenca` 0 a 1 vem da moita e do invisível.
func passo(m, sim, dt: float, presenca: float) -> void:
	var golpe: bool = m.seq_left > 0.0 and not m.seq.is_empty()
	var vel := Vector2(m.vx, m.vy).length()
	var novo: bool = golpe and (_seq != m.seq or m.seq_left > _seq_left + 0.02)
	_seq = m.seq if golpe else null
	if novo and BOTES.has(str(m.seq[0])):
		_bote = 1.0
		_bote_m = BOTES[str(m.seq[0])]
	_seq_left = m.seq_left
	var qual := str(GOLPES.get(str(m.seq[0]), "")) if golpe else ""
	_movendo = vel > (12.0 if _movendo else 22.0)
	if golpe or m.fire or m.aim != "":
		_combatendo = 0.38
	else:
		_combatendo = maxf(0., _combatendo - dt)
	if novo:
		_gesto = qual if qual in _camadas else ""
		_tempo_gesto = 0.0
	if m.stun > 0.0 or m.frz > 0.0 or not m.sirius_feixe.is_empty() or m.dash > 0.0:
		_gesto = ""
		_bote = 0.0
	if m.stun > 0.0 or m.frz > 0.0:
		tocar("stun")
	elif not m.sirius_feixe.is_empty():
		if sim != null and sim.gtime < float(m.sirius_feixe[0]):
			tocar("ira_ini", ap.get_animation("ira_ini").length / maxf(0.1, float(sim.sk(m, "r").get("canalizacao", 0.8))))
		else:
			tocar("ira")
	elif m.dash > 0.0:
		tocar("salto", 0.38 / maxf(0.05, m.seq_t), novo, 0.04)
	elif _movendo:
		_locomocao(m, vel)
	elif novo and qual != "":
		tocar(qual, 1.0, true, 0.05)
	elif clipe in ["garra_d", "garra_e", "rugido", "uivo", "vira", "salto", "hurt"] and ap.is_playing():
		pass
	elif m.flash > 0.0 and clipe != "hurt":
		tocar("hurt", 1.0, false, 0.05)
	else:
		tocar("idle", 1.0, false, 0.13)
	ap.advance(dt)
	if _gesto != "":
		_tempo_gesto += dt
		if clipe.begins_with("trote_") or clipe in ["run", "idle"]:
			_sobrepor()
		if _tempo_gesto >= ap.get_animation(_gesto).length:
			_gesto = ""
	_nasce = minf(1.0, _nasce + dt / 0.28)
	_peso(m, vel, dt)
	var energia := clampf(m.sirius_energia / 100.0, 0.0, 1.0)
	var tinta := Color(1, 1, 1, clampf(float(m.flash) / 0.12, 0.0, 1.0) * 0.7)
	if m.frz > 0.0:
		tinta = Color(0.45, 0.75, 1.0, 0.5)
	definir(energia, presenca * _nasce, tinta)


## Peso do corpo, por cima dos clipes: bote no golpe, deitar na curva, esticar no salto e amassar na queda. Só desenho.
func _peso(m, vel: float, dt: float) -> void:
	if dt <= 0.0:
		return
	_bote = maxf(0.0, _bote - dt / 0.30)
	var passou := 1.0 - _bote
	var anda := sin(PI * minf(1.0, passou * 1.6)) * (1.0 - passou * 0.4) if _bote > 0.0 else 0.0
	var rumo := atan2(global_basis.z.z, global_basis.z.x)
	var giro := angle_difference(_rumo, rumo) / dt
	_rumo = rumo
	var quer := clampf(giro * 0.05, -0.26, 0.26) * clampf(vel / VEL_GALOPE, 0.0, 1.0)
	_inclina = lerpf(_inclina, quer, 1.0 - exp(-9.0 * dt))
	# mola: puxa para o comprimento do salto; solta, passa do ponto e assenta
	var passo_t := minf(dt, 0.033)
	_estica_v += ((0.08 if m.dash > 0.0 else 0.0) - _estica) * 420.0 * passo_t
	_estica_v *= exp(-15.0 * passo_t)
	_estica += _estica_v * passo_t
	var cresce := 1.0 + 0.22 * sin(PI * _nasce) if _nasce < 1.0 else 1.0   # nasce maior e assenta
	var z := 1.0 + _estica + 0.015 * anda * signf(_bote_m)
	var xy := 1.0 - 0.5 * (z - 1.0)
	modelo.scale = Vector3(xy, xy, z) * ESCALA * cresce
	modelo.position = Vector3(0, 0, anda * _bote_m * (0.38 if _movendo else 1.0))
	modelo.rotation.z = _inclina


func definir(energia: float, presenca: float, tinta := Color(1, 1, 1, 0)) -> void:
	for mat in _mats:
		mat.set_shader_parameter("energia", energia)
		mat.set_shader_parameter("presenca", presenca)
		mat.set_shader_parameter("tinta", tinta)
	for mi in _solidos:
		mi.transparency = 1.0 - presenca
		mi.get_surface_override_material(0).emission_energy_multiplier = 0.45 + 1.3 * energia


func _locomocao(m, vel: float) -> void:
	var local := global_basis.orthonormalized().inverse() * Vector3(m.vx, 0, m.vy)
	var ang := atan2(local.x, local.z)
	var frente := absf(ang) < 0.36
	if frente and _combatendo <= 0.0 and vel > (122.0 if clipe == "run" else 150.0):
		tocar("run", clampf(vel / VEL_GALOPE, .45, 1.55), false, .14)
		return
	# Pequena margem nas diagonais evita trocar a cada quadro. O ciclo continua no mesmo apoio.
	var setor := TAU / 8.
	var trote := clipe.begins_with("trote_")
	if not trote or absf(angle_difference(_direcao * setor, ang)) > setor * .59:
		_direcao = posmod(roundi(ang / setor), 8)
	var nome := "trote_%d" % _direcao
	var continua := trote and clipe != nome
	var instante := ap.current_animation_position if continua else 0.0
	tocar(nome, clampf(vel / VEL_TROTE, .16, 1.6), false, .075 if trote else .12)
	if continua:
		ap.seek(instante, false)


func _sobrepor() -> void:
	var anim := ap.get_animation(_gesto)
	var t := _tempo_gesto
	var peso := smoothstep(0., .045, t) * (1.0 - smoothstep(anim.length * .58, anim.length, t))
	for canal in _camadas[_gesto]:
		var i: int = canal[0]
		if i >= 0:
			var rot := anim.rotation_track_interpolate(canal[1], t)
			esqueleto.set_bone_pose_rotation(i, esqueleto.get_bone_pose_rotation(i).slerp(rot, peso))
