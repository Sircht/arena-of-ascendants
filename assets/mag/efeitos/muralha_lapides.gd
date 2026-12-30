extends Node3D
# MURALHA DO BOREAS na skin Coveiro Espectral: cada bloco que barra é uma lápide de gelo.
# Só desenho, com a mesma leitura da muralha normal (muralha_gelo.gd): racha conforme apanha, clareia na
# pancada e afunda no fim. Uma chamada de desenho para todas. Vida e duração: data/balance.json (mag, e).

const LAPIDE := preload("res://assets/mag/efeitos/lapide_alma.gd")

# --- mude aqui (metros e segundos) ---
const ALTURA := 1.75
const LARGURA := 1.02
const PARA_TRAS := 0.34     # a câmera olha de cima: deitar para o fundo da tela mostra a face com a cruz
const SOBE_S := 0.24
const DERRETE_S := 0.35

var _mm: MultiMesh
var _antes := {}            # bloco -> {hp, clarao}


func _init() -> void:
	var gelo := ShaderMaterial.new()
	gelo.shader = preload("res://shaders/boreas_lapide_alma.gdshader")
	gelo.set_shader_parameter("rachadura", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Voronoi_Tile.png"))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = LAPIDE.malha(gelo, 0.0)
	var no := MultiMeshInstance3D.new()
	no.multimesh = _mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


func em_pe() -> int:
	return _mm.visible_instance_count if visible else 0


func sincronizar(paredes: Array, mundo: Callable, dt: float) -> void:
	visible = not paredes.is_empty()
	if paredes.is_empty():
		_antes.clear()
		return
	if _mm.instance_count < paredes.size():
		_mm.instance_count = paredes.size()
	_mm.visible_instance_count = paredes.size()
	var agora := {}
	for n in range(paredes.size()):
		var w: Dictionary = paredes[n]
		var chave := "%d|%d" % [int(w["x"]), int(w["y"])]
		var hp := float(w["hp"])
		var ant: Dictionary = _antes.get(chave, {"hp": hp, "clarao": 0.0})
		var clarao := 1.0 if hp < float(ant["hp"]) - 0.01 else maxf(0.0, float(ant["clarao"]) - dt * 6.0)
		agora[chave] = {"hp": hp, "clarao": clarao}
		var vida := clampf(hp / maxf(1.0, float(w.get("hp_max", hp))), 0.0, 1.0)
		var t := float(w["t"])
		var idade := float(w.get("t_total", t + 9.0)) - t
		var k := clampf(idade / SOBE_S, 0.0, 1.0)
		var s := 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)   # sai do chão, passa do ponto e assenta
		var varia := float(absi(int(w["x"]) * 73 + int(w["y"]) * 151) % 100) / 100.0   # mesmo desenho em todos os PCs
		var alto := ALTURA * lerpf(0.92, 1.08, varia)
		var pos: Vector3 = mundo.call(float(w["x"]), float(w["y"]))
		pos.y -= (1.0 - clampf(t / DERRETE_S, 0.0, 1.0)) * alto
		var b := Basis(Vector3.RIGHT, -PARA_TRAS) * Basis(Vector3.UP, -float(w.get("ang", 0.0))) * Basis(Vector3.BACK, (varia - 0.5) * 0.10)
		_mm.set_instance_transform(n, Transform3D(b.scaled_local(Vector3(LARGURA, alto * maxf(0.001, s), LARGURA)), pos))
		_mm.set_instance_color(n, Color.WHITE)
		_mm.set_instance_custom_data(n, Color(1.0 - vida, clarao, 0.0, 0.0))
	_antes = agora
