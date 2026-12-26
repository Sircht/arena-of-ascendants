extends RefCounted
# CLIQUE DO BÁSICO: separa o toque (ataca) do botão segurado (só mostra o alcance).
# - Toque: aperta e solta rápido, o ataque sai ao soltar. Se o herói ainda está em recarga ou
#   preso em um golpe, o toque espera um pouco e sai assim que der.
# - Segurar: passou de `segurar_s`, vira mira. Nada de ataque, nem ao soltar.
# - Lyra: segurar puxa o arco e soltar atira. Para ela o botão vai direto e o círculo aparece junto.
# Só existe no PC de quem joga: a simulação, os bots e a rede continuam recebendo `fire`.
# Onde mudar os tempos: data/indicadores_range.json, bloco "clique_basico".

var segurar_s := 0.18      # segurou mais que isto: é mira
var espera_s := 0.35       # quanto tempo o toque espera a recarga
var pulso_s := 0.1         # por quanto tempo o toque aperta o ataque (3 passos da simulação)

var fogo := false          # o ataque está apertado agora?
var mirando := false       # mostra o círculo de alcance?

var _t := 0.0              # há quanto tempo o botão está apertado
var _apertado := false
var _anulado := false      # apertado sobre menu, carta ou runa: ignora até soltar
var _espera := 0.0
var _pulso := 0.0
var _recarga_antes := 0.0


func configurar(cfg: Dictionary) -> void:
	segurar_s = float(cfg.get("segurar_s", segurar_s))
	espera_s = float(cfg.get("espera_s", espera_s))
	pulso_s = float(cfg.get("pulso_s", pulso_s))


## Chamar uma vez por quadro. `livre` = os comandos da luta valem agora; `direto` = herói que
## carrega o básico; `pronto` = fora de trava e recarga; `recarga` = a recarga do básico.
func passo(apertado: bool, livre: bool, direto: bool, pronto: bool, recarga: float, dt: float) -> void:
	if not livre:
		_anulado = apertado
		_apertado = apertado
		_t = 0.0
		_espera = 0.0
		_pulso = 0.0
		fogo = false
		mirando = false
		_recarga_antes = recarga
		return
	if not apertado:
		if _apertado and not _anulado and not direto and _t < segurar_s:
			_espera = espera_s
			_pulso = 0.0
		_anulado = false
		_t = 0.0
	elif not _anulado:
		_t += dt
	_apertado = apertado
	mirando = apertado and not _anulado and _t >= segurar_s
	if direto:
		_espera = 0.0
		_pulso = 0.0
		fogo = apertado and not _anulado
	else:
		if _pulso > 0.0:
			# a recarga subiu: o ataque saiu, larga o botão para não sair outro
			_pulso = 0.0 if recarga > _recarga_antes + 0.01 else maxf(0.0, _pulso - dt)
		elif _espera > 0.0:
			if pronto:
				_espera = 0.0
				_pulso = pulso_s
			else:
				_espera = maxf(0.0, _espera - dt)
		fogo = _pulso > 0.0
	_recarga_antes = recarga
