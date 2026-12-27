extends RefCounted
# CLIQUE DO BÁSICO: o que apertar, segurar e soltar o ataque fazem.
# - "Atacar ao segurar" ligado (padrão, em Configurações): apertar ataca na hora e segurar repete
#   no ritmo da recarga.
# - Desligado: o toque ataca ao soltar, e segurar só mostra o alcance, sem atacar.
# - Nos dois, passou de `segurar_s` o círculo de alcance aparece e fica até soltar.
# - Toque rápido que não achou o básico pronto (recarga ou golpe em curso) espera um pouco e sai
#   assim que der, uma vez só.
# - Lyra: segurar puxa o arco e soltar atira, sem toque guardado.
# Só existe no PC de quem joga: a simulação, os bots e a rede continuam recebendo `fire`.
# Onde mudar os tempos: data/indicadores_range.json, bloco "clique_basico".

var segurar_s := 0.18      # segurou mais que isto: mostra o círculo
var espera_s := 0.35       # quanto tempo o toque espera a recarga
var pulso_s := 0.1         # por quanto tempo o toque aperta o ataque (3 passos da simulação)

var fogo := false          # o ataque está apertado agora?
var mirando := false       # mostra o círculo de alcance?

var _t := 0.0              # há quanto tempo o botão está apertado
var _apertado := false
var _bateu := false        # já saiu ataque neste aperto
var _anulado := false      # apertado sobre menu, carta ou runa: ignora até soltar
var _espera := 0.0
var _pulso := 0.0
var _recarga_antes := 0.0


func configurar(cfg: Dictionary) -> void:
	segurar_s = float(cfg.get("segurar_s", segurar_s))
	espera_s = float(cfg.get("espera_s", espera_s))
	pulso_s = float(cfg.get("pulso_s", pulso_s))


## Chamar uma vez por quadro. `livre` = os comandos da luta valem agora; `direto` = herói que
## carrega o básico; `repetir` = opção "Atacar ao segurar"; `pronto` = fora de trava e recarga; `recarga` = a recarga do básico.
func passo(apertado: bool, livre: bool, direto: bool, repetir: bool, pronto: bool, recarga: float, dt: float) -> void:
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
	var saiu := recarga > _recarga_antes + 0.01   # a recarga subiu: um ataque saiu
	_recarga_antes = recarga
	var segurar_ataca := direto or repetir
	if apertado and not _anulado:
		if not _apertado:
			_bateu = false
			if segurar_ataca:
				_espera = 0.0
				_pulso = 0.0
		elif segurar_ataca and saiu:
			_bateu = true
		_t += dt
	elif not apertado:
		if _apertado and not _anulado and not direto and not _bateu and not (repetir and saiu) and _t < segurar_s:
			_espera = espera_s
		_anulado = false
		_t = 0.0
	_apertado = apertado
	mirando = apertado and not _anulado and _t >= segurar_s
	if _pulso > 0.0:
		_pulso = 0.0 if saiu else maxf(0.0, _pulso - dt)
	elif _espera > 0.0:
		if pronto:
			_espera = 0.0
			_pulso = pulso_s
		else:
			_espera = maxf(0.0, _espera - dt)
	fogo = (segurar_ataca and apertado and not _anulado) or _pulso > 0.0
