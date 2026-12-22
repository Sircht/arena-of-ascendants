class_name PesoCorpo
extends RefCounted
## Peso do corpo por cima do clipe: o tronco atrasa quando arranca, passa do ponto quando para e
## tomba para dentro da curva; e avisa quando um pé toca o chão (poeira e som do passo no quadro certo).
## Só desenho: nada aqui muda velocidade, posição ou regra.
## Números por herói em data/herois_3d.json, bloco "locomocao". Sem o bloco, nada acontece.
##   giro_graus_s     giro máximo do corpo correndo (ataque e mira continuam na velocidade de sempre)
##   osso             osso que inclina (os pés ficam plantados porque o quadril não gira)
##   inclina_graus    inclinação máxima; por_aceleracao e por_giro dizem quanto cada um pesa
##   frequencia_hz, amortecimento   mola: menor = mais lento, amortecimento baixo = passa mais do ponto
##   pes, pe_alto_m, pe_baixo_m     ossos dos pés e alturas (no modelo) que contam como subir e tocar

signal pisou(posicao: Vector3, forca: float, estado: String)

var cfg: Dictionary = {}
var _esq: Skeleton3D
var _osso := -1
var _pes: Array = []
var _no_ar: Array = []
var _ang := Vector2.ZERO     # x = para a frente, y = para o lado (radianos)
var _vel := Vector2.ZERO
var _v_ant := Vector2.ZERO
var _yaw_ant := 0.0


func montar(dados: Dictionary, esqueleto: Skeleton3D) -> void:
	cfg = dados
	_esq = esqueleto
	_osso = -1
	_pes.clear()
	_no_ar.clear()
	_ang = Vector2.ZERO
	_vel = Vector2.ZERO
	if _esq == null or cfg.is_empty():
		return
	_osso = _esq.find_bone(str(cfg.get("osso", "torso")))
	for nome in cfg.get("pes", []):
		var i := _esq.find_bone(str(nome))
		if i >= 0:
			_pes.append(i)
			_no_ar.append(false)


## Chamar depois do AnimationPlayer avançar. velocidade em metros por segundo no chão (x, z).
func passo(dt: float, estado: String, velocidade: Vector2, yaw: float) -> void:
	if _esq == null or cfg.is_empty() or dt <= 0.0:
		return
	_inclinar(dt, estado, velocidade, yaw)
	_pisar(estado, velocidade)


func _inclinar(dt: float, estado: String, velocidade: Vector2, yaw: float) -> void:
	var acel := (velocidade - _v_ant) / dt
	var giro := angle_difference(_yaw_ant, yaw) / dt
	_v_ant = velocidade
	_yaw_ant = yaw
	if _osso < 0:
		return
	var teto := deg_to_rad(float(cfg.get("inclina_graus", 9.0)))
	var alvo := Vector2.ZERO
	# golpe, dano e morte já têm o corpo inteiro animado à mão: aqui só devolve a mola ao zero
	if estado in ["run", "idle", "dash", "parar"]:
		var frente := Vector2(sin(yaw), cos(yaw))
		alvo.x = clampf(-acel.dot(frente) * float(cfg.get("por_aceleracao", 0.012)), -teto, teto)
		alvo.y = clampf(-giro * float(cfg.get("por_giro", 0.05)) * minf(1.0, velocidade.length() / 3.0), -teto, teto)
	var w := TAU * float(cfg.get("frequencia_hz", 1.6))
	var z := float(cfg.get("amortecimento", 0.45))
	var n := maxi(1, ceili(dt / 0.012))
	for i in range(n):
		_vel += ((alvo - _ang) * w * w - _vel * 2.0 * z * w) * dt / n
		_ang += _vel * dt / n
	_ang = _ang.clamp(Vector2(-teto, -teto) * 1.4, Vector2(teto, teto) * 1.4)
	var q := _esq.get_bone_pose_rotation(_osso)
	_esq.set_bone_pose_rotation(_osso, Quaternion(Vector3.RIGHT, _ang.x) * Quaternion(Vector3.BACK, _ang.y) * q)


func _pisar(estado: String, velocidade: Vector2) -> void:
	var alto := float(cfg.get("pe_alto_m", 0.32))
	var baixo := float(cfg.get("pe_baixo_m", 0.27))
	for i in range(_pes.size()):
		var p := _esq.get_bone_global_pose(_pes[i]).origin
		if p.y > alto:
			_no_ar[i] = true
		elif p.y < baixo and _no_ar[i]:
			_no_ar[i] = false
			if estado in ["run", "dash", "parar"]:
				pisou.emit(_esq.global_transform * Vector3(p.x, 0.0, p.z), velocidade.length(), estado)
