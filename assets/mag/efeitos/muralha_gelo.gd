extends Node3D
# PAREDE DO BOREAS (Muralha de Gelo, tecla E): cada bloco que barra vira um feixe de cristais 3D.
# Só desenho: lê sim.walls e não muda a luta. Vida, duração e quantidade: data/balance.json (mag, e).
# arena3d/jogo_base.gd chama sincronizar() uma vez por quadro. Fumaça e cacos: data/efeitos_skill/mag.json.

const CRISTAL := preload("res://assets/mag/efeitos/cristal_gelo.gd")

# --- mude aqui (metros e segundos) ---
# [ao longo da parede, para o lado, altura, largura, inclinação ao longo, inclinação para o lado]
const FEIXE := [
	[0.0, 0.0, 1.95, 1.05, 0.0, 0.0],
	[0.42, 0.1, 1.45, 0.82, 0.14, 0.05],
	[-0.4, -0.08, 1.6, 0.86, -0.12, -0.04],
	[0.2, 0.42, 0.8, 0.56, 0.1, 0.38],
	[-0.26, -0.42, 0.72, 0.54, -0.1, -0.38],
	[-0.34, 0.4, 0.55, 0.44, -0.2, 0.42],
]
const PARA_TRAS := 0.42     # a câmera olha de cima: deitar as pontas para o fundo da tela mostra as faces do gelo
const FIXOS := 3            # os primeiros do feixe ficam até o fim; os outros caem quando o bloco apanha
const SOBE_S := 0.2
const ONDA_S := 0.035       # atraso entre um cristal e o seguinte
const DERRETE_S := 0.35     # quanto antes do fim ela começa a afundar

var _mm: MultiMesh
var _antes := {}            # bloco -> {hp, clarao}
var _em_pe := 0
var _pos: Array = []


func _init() -> void:
	var gelo := ShaderMaterial.new()
	gelo.shader = preload("res://shaders/gelo_muralha.gdshader")
	gelo.set_shader_parameter("rachadura", preload("res://assets/vfx/ue_fonte/T_VFX_Ruido_Voronoi_Tile.png"))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true        # sem isto o shader recebe a cor zerada e o gelo sai preto
	_mm.use_custom_data = true
	_mm.mesh = CRISTAL.malha(gelo, 0.05)
	var no := MultiMeshInstance3D.new()
	no.multimesh = _mm
	add_child(no)


func cristais_em_pe() -> int:
	return _em_pe


func posicoes() -> Array:
	return _pos


# paredes: blocos de gelo de sim.walls; mundo: Callable(x_px, y_px) -> Vector3
func sincronizar(paredes: Array, mundo: Callable, dt: float) -> void:
	_em_pe = 0
	_pos.clear()
	visible = not paredes.is_empty()
	if paredes.is_empty():
		_antes.clear()
		return
	var preciso := paredes.size() * FEIXE.size()
	if _mm.instance_count < preciso:
		_mm.instance_count = preciso
	_mm.visible_instance_count = preciso
	var agora := {}
	var n := 0
	for w in paredes:
		var chave := "%d|%d" % [int(w["x"]), int(w["y"])]
		var hp := float(w["hp"])
		var ant: Dictionary = _antes.get(chave, {"hp": hp, "clarao": 0.0})
		var clarao := 1.0 if hp < float(ant["hp"]) - 0.01 else maxf(0.0, float(ant["clarao"]) - dt * 6.0)
		agora[chave] = {"hp": hp, "clarao": clarao}
		var vida := clampf(hp / maxf(1.0, float(w.get("hp_max", hp))), 0.0, 1.0)
		var t := float(w["t"])
		var idade := float(w.get("t_total", t + 9.0)) - t
		var some := clampf(t / DERRETE_S, 0.0, 1.0)
		var centro: Vector3 = mundo.call(float(w["x"]), float(w["y"]))
		var giro := Basis(Vector3.UP, -float(w.get("ang", 0.0)))   # X local = ao longo da parede
		var sorte := absi(int(w["x"]) * 73 + int(w["y"]) * 151)     # mesmo desenho em todos os PCs
		for i in range(FEIXE.size()):
			var f: Array = FEIXE[i]
			var varia := float((sorte + i * 37) % 100) / 100.0
			var lado := 1.0 if sorte % 2 == 0 else -1.0
			var k := clampf((idade - i * ONDA_S) / SOBE_S, 0.0, 1.0)
			var s := 0.0
			if k > 0.0:
				s = 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)   # passa do ponto e assenta
			if i >= FIXOS and vida < 0.75 - 0.2 * (i - FIXOS):
				s = 0.0   # lasca que já caiu
			var alto := float(f[2]) * lerpf(0.85, 1.15, varia)
			var pos := centro + giro * Vector3(float(f[0]), 0.0, float(f[1]) * lado)
			pos.y -= (1.0 - some) * alto * 0.9   # no fim afunda no chão
			var b := Basis(Vector3(1, 0, 0), -PARA_TRAS) * giro * Basis(Vector3(0, 0, 1), -float(f[4])) * Basis(Vector3(1, 0, 0), float(f[5]) * lado) * Basis(Vector3.UP, varia * TAU)
			b = b.scaled_local(Vector3(float(f[3]), alto, float(f[3])) * maxf(0.0001, s))
			_mm.set_instance_transform(n, Transform3D(b, pos))
			_mm.set_instance_color(n, Color.WHITE)
			_mm.set_instance_custom_data(n, Color(1.0 - vida, clarao, 0.0, 0.0))
			if s > 0.0:
				_em_pe += 1
				_pos.append(Vector3(pos.x, centro.y, pos.z))
			n += 1
	_antes = agora
