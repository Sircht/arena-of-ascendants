extends Node
class_name FocoJanela
## Gate central de foco da janela (alt-tab).
##
## Sem foco, o jogo nao pode ser influenciado: eventos de tecla/mouse/
## gamepad sao consumidos aqui antes da GUI e dos handlers da partida e
## do hub, o polling (hover, skills, movimento, cursor do gamepad)
## consulta ativo()/aceita_hover() e o audio e silenciado. A arvore NAO
## e pausada de proposito: rede, timers e simulacao seguem rodando, so
## a entrada do jogador local e neutralizada.
##
## Ao recuperar o foco, ha uma carencia curta em que cliques/teclas sao
## consumidos: o clique que traz a janela de volta (ou o Tab do alt-tab)
## nao vira clique/tecla fantasma dentro do jogo.

const CARENCIA_RETORNO_MSEC := 250

static var _com_foco := true
static var _retorno_em_msec := -1000000
# -1 = automatico (notificacoes da janela); 0/1 = foco forcado, so testes.
static var _forcar_foco := -1

var _mudo_antes := false
var _silenciou := false
# Teste liga para exercitar as notificacoes mesmo em headless.
var _processar_headless := false


static func ativo() -> bool:
	if _forcar_foco >= 0:
		return _forcar_foco == 1
	return _com_foco


static func em_carencia(agora_msec: int = -1) -> bool:
	if not ativo():
		return false
	var agora := agora_msec if agora_msec >= 0 else Time.get_ticks_msec()
	return agora - _retorno_em_msec < CARENCIA_RETORNO_MSEC


## Hover (visual e som) so com foco e fora da carencia de retorno.
static func aceita_hover() -> bool:
	return ativo() and not em_carencia()


static func deve_consumir_evento(evento: InputEvent, agora_msec: int = -1) -> bool:
	if evento is InputEventMouseMotion:
		return not ativo()
	var entrada := evento is InputEventKey or evento is InputEventMouseButton \
		or evento is InputEventJoypadButton or evento is InputEventJoypadMotion \
		or evento is InputEventAction or evento is InputEventShortcut \
		or evento is InputEventScreenTouch or evento is InputEventScreenDrag
	if not entrada:
		return false
	if not ativo():
		return true
	return em_carencia(agora_msec)


## Registra a transicao; devolve true se o estado mudou (as notificacoes
## WM e APPLICATION disparam juntas, a segunda vira no-op).
static func registrar_foco(com_foco: bool, agora_msec: int = -1) -> bool:
	var agora := agora_msec if agora_msec >= 0 else Time.get_ticks_msec()
	var mudou := _com_foco != com_foco
	_com_foco = com_foco
	if com_foco and mudou:
		_retorno_em_msec = agora
	elif not com_foco:
		_retorno_em_msec = -1000000
	return mudou


## Forca o estado de foco num instante dado. So para testes.
static func simular_foco(com_foco: bool, agora_msec: int = 0) -> void:
	_forcar_foco = 1 if com_foco else 0
	registrar_foco(com_foco, agora_msec)


static func limpar_simulacao() -> void:
	_forcar_foco = -1
	_com_foco = true
	_retorno_em_msec = -1000000


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)
	# No editor/xvfb a janela nasce sem foco e nunca recebe focus-in:
	# sincronizar so no jogo exportado, senao a suite fica sem input.
	if DisplayServer.get_name() != "headless" and not OS.has_feature("editor"):
		registrar_foco(get_window().has_focus())
		if not ativo():
			_ao_perder_foco()


func _notification(what: int) -> void:
	# Headless (suite) dispara focus-out na partida e nunca focus-in:
	# o autoload ignora; instancia fora da arvore (teste) processa.
	if DisplayServer.get_name() == "headless" and not _processar_headless:
		return
	match what:
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if registrar_foco(false):
				_ao_perder_foco()
		NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_IN:
			if registrar_foco(true):
				_ao_recuperar_foco()


func _input(evento: InputEvent) -> void:
	if deve_consumir_evento(evento):
		get_viewport().set_input_as_handled()


func _ao_perder_foco() -> void:
	_neutralizar_entrada()
	if is_inside_tree():
		get_viewport().gui_release_focus()
	_silenciar()


func _ao_recuperar_foco() -> void:
	# Solta qualquer acao que tenha ficado "pressionada" do alt-tab e
	# descarta eventos bufferizados: nada fantasma ao voltar.
	_neutralizar_entrada()
	_restaurar_som()


func _neutralizar_entrada() -> void:
	Input.flush_buffered_events()
	for acao in InputMap.get_actions():
		Input.action_release(acao)


func _silenciar() -> void:
	if _silenciou:
		return
	_mudo_antes = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	_silenciou = true


func _restaurar_som() -> void:
	if not _silenciou:
		return
	AudioServer.set_bus_mute(0, _mudo_antes)
	_silenciou = false
