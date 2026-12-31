extends Node3D
# SELO ARCANO no chão: quad plano do tamanho exato do raio da skill, desenho
# procedural em shaders/selo_arcano.gdshader, números em data/selo_arcano.json.
# Quem cria e atualiza: arena3d/jogo_base.gd.
# Lê as áreas da simulação (main.gd areas) marcadas aion_ult, aion_aviso
# (canalização do Fim das Eras), aion_lancas (chuva de lanças do Ponteiro)
# e aion_bolha (Bolha de Duração) e mantém um
# quad por área: revelação angular na canalização, agulha pelo tempo
# restante, colapso no fim, cor e ticks de direção por aliado ou inimigo.
# Só visual: regra, dano e raio continuam em herois/skills_aion.gd.

const SHADER := preload("res://shaders/selo_arcano.gdshader")
const PPM := 24.0   # pixels da simulação por metro, igual jogo_base.gd

var cfg: Dictionary = {}
var _quads := {}    # dono + tipo + lugar da área -> {mi, mat}


func _ready() -> void:
	var f := FileAccess.open("res://data/selo_arcano.json", FileAccess.READ)
	if f != null:
		var lido = JSON.parse_string(f.get_as_text())
		if lido is Dictionary:
			cfg = lido


func _bloco(ult: bool) -> Dictionary:
	return cfg.get("ult" if ult else "bolha", {})


func _cor(nome: String, reserva: Color) -> Color:
	var c: Array = cfg.get("cores", {}).get(nome, [])
	return Color(float(c[0]), float(c[1]), float(c[2])) if c.size() >= 3 else reserva


# sim: main.gd (areas, visao_time). mundo: Callable(x_px, y_px) -> Vector3.
func atualizar(sim, mundo: Callable) -> void:
	var vivos := {}
	for a in sim.na_tela(sim.areas):
		var ult: bool = a.get("aion_ult", false) or a.get("aion_aviso", false) or a.get("aion_lancas", false)
		if not ult and not a.get("aion_bolha", false):
			continue
		# nada é escrito na área: no convidado ela é recriada a cada snapshot da rede
		var id := "%d|%s|%d|%d" % [a["o"].get_instance_id() if a["o"] != null else 0, ult, roundi(float(a["x"])), roundi(float(a["y"]))]
		if a["o"] != null and a["o"].team != sim.visao_time() and not sim.ponto_visto_por(sim.visao_time(), float(a["x"]), float(a["y"])):
			continue   # selo inimigo fora da fog do espectado não vaza
		vivos[id] = true
		var q: Dictionary = _quads.get(id, {})
		if q.is_empty():
			q = _criar(ult)
			_quads[id] = q
		_posicionar(q, a, sim, mundo, ult)
	for id in _quads.keys():
		if not vivos.has(id):
			(_quads[id]["mi"] as MeshInstance3D).queue_free()
			_quads.erase(id)


func esconder() -> void:
	for id in _quads:
		(_quads[id]["mi"] as MeshInstance3D).visible = false


func _criar(ult: bool) -> Dictionary:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = 3   # acima do fog do chão, abaixo do HUD 2D
	var bloco := _bloco(ult)
	for campo in ["modo", "marcas", "anel_espessura", "anel_interno_raio",
			"giro_interno", "giro_externo", "agulha_velocidade", "pulso_forca",
			"preenchimento", "brilho", "ornamento", "halo"]:
		if bloco.has(campo):
			mat.set_shader_parameter(campo, float(bloco[campo]))
	mat.set_shader_parameter("cor_aliado", _cor("aliado", Color(0.91, 0.66, 0.18)))
	mat.set_shader_parameter("cor_aliado_2", _cor("aliado_2", Color(0.13, 0.83, 0.93)))
	mat.set_shader_parameter("cor_inimigo", _cor("inimigo", Color(0.85, 0.16, 0.22)))
	mat.set_shader_parameter("cor_inimigo_2", _cor("inimigo_2", Color(1.0, 0.55, 0.18)))
	mat.set_shader_parameter("cor_veu", _cor("veu", Color(0.04, 0.13, 0.45)))
	mat.set_shader_parameter("cor_veu_inimigo", _cor("veu_inimigo", Color(0.32, 0.03, 0.14)))
	mat.set_shader_parameter("cor_sombra", _cor("sombra", Color(0.05, 0.04, 0.10)))
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE   # escala no nó: lado = 2 x raio exato
	var mi := MeshInstance3D.new()
	mi.mesh = plano
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return {"mi": mi, "mat": mat}


func _posicionar(q: Dictionary, a: Dictionary, sim, mundo: Callable, ult: bool) -> void:
	var mi := q["mi"] as MeshInstance3D
	var mat := q["mat"] as ShaderMaterial
	var raio_m := float(a["r"]) / PPM
	mi.visible = true
	mi.position = mundo.call(float(a["x"]), float(a["y"])) \
		+ Vector3(0, float(cfg.get("altura_chao_m", 0.06)), 0)
	mi.scale = Vector3(raio_m * 2.0, 1.0, raio_m * 2.0)
	var inimigo: bool = a["o"] != null and a["o"].team != sim.visao_time()
	mat.set_shader_parameter("inimigo", 1.0 if inimigo else 0.0)
	var t := float(a.get("t", 0.0))
	var delay := float(a.get("delay", 0.0))
	var dur := float(a.get("dur", 0.0))
	var revelacao := 1.0
	var restante := 1.0
	var colapso := 0.0
	if t < delay:
		# canalização do Fim das Eras: o selo se desenha varrendo o círculo
		revelacao = clampf(t / maxf(0.01, delay), 0.0, 1.0)
		restante = 1.0
	elif dur > 0.0:
		var decorrido := t - delay
		if not ult:   # a ult já veio desenhada da canalização: abrir de novo faria o selo piscar
			revelacao = clampf(decorrido / maxf(0.01, float(cfg.get("revelacao_segundos", 0.35))), 0.0, 1.0)
		restante = clampf(1.0 - decorrido / dur, 0.0, 1.0)
		var falta := dur - decorrido
		var janela := float(cfg.get("colapso_segundos", 0.3))
		colapso = clampf(1.0 - falta / maxf(0.01, janela), 0.0, 1.0) if falta < janela else 0.0
	# O acabamento congela com o R. A contagem do limite continua visível.
	var parado: bool = a.get("aion_ult", false)
	mat.set_shader_parameter("tempo_local", minf(t, 0.12) + colapso * colapso * 0.58 if parado else t)
	mat.set_shader_parameter("lancas", 1.0 if a.get("aion_lancas",false) else 0.0)
	mat.set_shader_parameter("parado", 1.0 if parado else 0.0)
	mat.set_shader_parameter("revelacao", revelacao)
	mat.set_shader_parameter("restante", restante)
	mat.set_shader_parameter("colapso", colapso)
