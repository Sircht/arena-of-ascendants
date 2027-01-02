class_name PernasVivas
extends RefCounted
## Pernas que correm enquanto o tronco golpeia, para o herói nunca deslizar com os pés parados.
## Tira a passada do clipe de corrida e põe por cima do golpe: o quadril aponta para onde o corpo anda,
## o tronco e os braços continuam no golpe. Andando de costas para a mira, a passada roda ao contrário.
## Só desenho: nada aqui muda velocidade, posição ou regra.
## Números por herói em data/herois_3d.json, bloco "pernas_vivas". Sem o bloco, nada acontece.
##   clipe           clipe de corrida de onde sai a passada
##   vel_ref_m_s     velocidade no chão em que esse clipe não desliza (1x)
##   vel_min_m_s     abaixo disso o golpe usa as pernas dele mesmo
##   troca_s         tempo para as pernas entrarem e saírem
##   torcao_graus    quanto o quadril pode torcer em relação ao peito
##   golpes_corpo_inteiro  estados visuais que usam as pernas do próprio clipe
##   golpe_ate       correndo, a saída do golpe toca até esta fração do clipe
##   virada_graus_s  parado, giro mais rápido que isto pede o clipe "virar"
##   raiz, quadril, tronco, ossos   nomes no esqueleto (ossos = pernas, pés e saiote)

var cfg: Dictionary = {}
var _esq: Skeleton3D
var _ap: AnimationPlayer
var _anim: Animation
var _raiz := -1
var _quadril := -1
var _tronco := -1
var _faixas: Array = []      # [osso, faixa de rotação] das pernas
var _faixa_quadril := -1
var _faixa_quadril_pos := -1
var _fase := 0.0             # segundos dentro do clipe de corrida
var _peso := 0.0
var _torcao := 0.0
var _reverso := false
var _yaw_ant := 0.0
var _giro := 0.0             # graus por segundo, suavizado


func montar(dados: Dictionary, esqueleto: Skeleton3D, ap: AnimationPlayer) -> void:
	cfg = dados
	_esq = esqueleto
	_ap = ap
	_anim = null
	_faixas.clear()
	_peso = 0.0
	if _esq == null or _ap == null or cfg.is_empty():
		return
	var nome := str(cfg.get("clipe", "run"))
	if not _ap.has_animation(nome):
		return
	_raiz = _esq.find_bone(str(cfg.get("raiz", "Root")))
	_quadril = _esq.find_bone(str(cfg.get("quadril", "hips")))
	_tronco = _esq.find_bone(str(cfg.get("tronco", "spine")))
	if _quadril < 0 or _tronco < 0:
		return
	_anim = _ap.get_animation(nome)
	var ossos: Array = cfg.get("ossos", [])
	for i in range(_anim.get_track_count()):
		var osso := str(_anim.track_get_path(i)).get_slice(":", 1)
		var tipo := _anim.track_get_type(i)
		if osso == _esq.get_bone_name(_quadril):
			if tipo == Animation.TYPE_ROTATION_3D:
				_faixa_quadril = i
			elif tipo == Animation.TYPE_POSITION_3D:
				_faixa_quadril_pos = i
		elif osso in ossos and tipo == Animation.TYPE_ROTATION_3D:
			_faixas.append([_esq.find_bone(osso), i])
	if _faixa_quadril < 0:
		_anim = null


## Correndo: a saída do golpe ainda toca (as pernas já estão correndo por baixo).
func segura_golpe() -> bool:
	if _anim == null or not _ap.is_playing():
		return false
	return _ap.current_animation_position < _ap.current_animation_length * float(cfg.get("golpe_ate", 0.6))


func virou_parado() -> bool:
	return _anim != null and absf(_giro) > float(cfg.get("virada_graus_s", 320.0))


## Chamar depois do AnimationPlayer avançar. velocidade em metros por segundo no chão (x, z).
func passo(dt: float, estado: String, velocidade: Vector2, yaw: float) -> void:
	if _anim == null or dt <= 0.0:
		return
	var giro := rad_to_deg(angle_difference(_yaw_ant, yaw)) / dt
	_yaw_ant = yaw
	_giro = lerpf(_giro, giro, minf(1.0, dt * 25.0))
	# A rotação e os apoios do pião são autorais: não misturar corrida por baixo.
	if estado in cfg.get("golpes_corpo_inteiro", []):
		_peso = 0.0
		return
	var v := velocidade.length()
	var correndo := estado == "run"
	var anda := v > float(cfg.get("vel_min_m_s", 1.2)) and (correndo or estado.begins_with("golpe:"))
	var troca := maxf(0.02, float(cfg.get("troca_s", 0.1)))
	_peso = move_toward(_peso, 1.0 if anda else 0.0, dt / troca)
	if anda:
		# para onde o corpo anda, visto do peito
		var rel := angle_difference(yaw, atan2(velocidade.x, velocidade.y))
		var limite := deg_to_rad(105.0 if not _reverso else 75.0)   # folga: não fica trocando de lado no meio
		_reverso = absf(rel) > limite
		if _reverso:
			rel = wrapf(rel + PI, -PI, PI)
		var teto := deg_to_rad(float(cfg.get("torcao_graus", 70.0)))
		_torcao = lerp_angle(_torcao, clampf(rel, -teto, teto), minf(1.0, dt * 14.0))
		if correndo and not _reverso and absf(_torcao) < 0.06:
			_fase = _ap.current_animation_position   # corrida reta: o clipe manda, aqui só acompanha a passada
			return
		_fase = fposmod(_fase + dt * v / maxf(0.1, float(cfg.get("vel_ref_m_s", 5.6))) * (-1.0 if _reverso else 1.0), _anim.length)
	if _peso <= 0.0:
		return
	_por()


func _por() -> void:
	var p := smoothstep(0.0, 1.0, _peso)
	var raiz := _esq.get_bone_pose_rotation(_raiz) if _raiz >= 0 else Quaternion.IDENTITY
	var q_antes := _esq.get_bone_pose_rotation(_quadril)
	# golpe em giro roda a raiz: as pernas desfazem esse giro e seguem o chão
	var q_corre := raiz.inverse() * Quaternion(Vector3.UP, _torcao) * _anim.rotation_track_interpolate(_faixa_quadril, _fase)
	var q := q_antes.slerp(q_corre, p)
	_esq.set_bone_pose_rotation(_quadril, q)
	_esq.set_bone_pose_rotation(_tronco, q.inverse() * q_antes * _esq.get_bone_pose_rotation(_tronco))
	if _faixa_quadril_pos >= 0:
		var alvo: Vector3 = raiz.inverse() * (Quaternion(Vector3.UP, _torcao) * _anim.position_track_interpolate(_faixa_quadril_pos, _fase))
		_esq.set_bone_pose_position(_quadril, _esq.get_bone_pose_position(_quadril).lerp(alvo, p))
	for f in _faixas:
		_esq.set_bone_pose_rotation(f[0], _esq.get_bone_pose_rotation(f[0]).slerp(_anim.rotation_track_interpolate(f[1], _fase), p))
