extends RefCounted
## Gate de foco da janela: sem foco nada influencia o jogo; ao voltar,
## o clique/tecla de retorno e consumido na carencia (sem fantasma).

const FOCO := preload("res://nucleo/foco_janela.gd")
const SFX := preload("res://mundo/sfx.gd")


static func rodar(_sim) -> Array:
	var falhas: Array = []
	var tecla := InputEventKey.new()
	tecla.pressed = true
	tecla.keycode = KEY_Q
	var clique := InputEventMouseButton.new()
	clique.pressed = true
	clique.button_index = MOUSE_BUTTON_LEFT
	var movimento := InputEventMouseMotion.new()
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	# Foco perdido: tudo e consumido, hover e som nao disparam.
	FOCO.simular_foco(false, 1000)
	if FOCO.ativo(): falhas.append("sem foco: ativo() devia ser false")
	if FOCO.aceita_hover(): falhas.append("sem foco: aceita_hover() devia ser false")
	if not FOCO.deve_consumir_evento(tecla, 1100): falhas.append("sem foco: tecla devia ser consumida")
	if not FOCO.deve_consumir_evento(clique, 1100): falhas.append("sem foco: clique devia ser consumido")
	if not FOCO.deve_consumir_evento(movimento, 1100): falhas.append("sem foco: mouse motion devia ser consumido")
	if not FOCO.deve_consumir_evento(pad, 1100): falhas.append("sem foco: gamepad devia ser consumido")
	var sfx = SFX.new()
	sfx.rec = []
	sfx.play("hover")
	if sfx.rec.size() > 0: falhas.append("sem foco: sfx nao devia tocar hover")
	# Notificacao duplicada (WM + APPLICATION) e no-op.
	if FOCO.registrar_foco(false, 1200): falhas.append("foco perdido duplicado devia ser no-op")
	# Foco recuperado: carencia consome o retorno, depois libera.
	FOCO.simular_foco(true, 2000)
	if not FOCO.ativo(): falhas.append("com foco: ativo() devia ser true")
	if not FOCO.em_carencia(2100): falhas.append("retorno: devia estar em carencia")
	if not FOCO.deve_consumir_evento(clique, 2100): falhas.append("retorno: clique fantasma devia ser consumido")
	if not FOCO.deve_consumir_evento(tecla, 2100): falhas.append("retorno: tecla fantasma devia ser consumida")
	if FOCO.deve_consumir_evento(movimento, 2100): falhas.append("retorno: mouse motion nao devia ser consumido")
	if FOCO.em_carencia(2400): falhas.append("retorno: carencia devia ter acabado")
	if FOCO.deve_consumir_evento(tecla, 2400): falhas.append("com foco: tecla nao devia ser consumida")
	if FOCO.deve_consumir_evento(clique, 2400): falhas.append("com foco: clique nao devia ser consumido")
	sfx.play("hover")
	if sfx.rec.size() == 0: falhas.append("com foco: sfx devia tocar hover")
	sfx.free()
	# Instancia (autoload) reage as notificacoes reais e silencia/restaura.
	FOCO.limpar_simulacao()
	var mudo_antes := AudioServer.is_bus_mute(0)
	var gate = FOCO.new()
	gate._processar_headless = true
	gate._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if FOCO.ativo(): falhas.append("notificacao de perda: ativo() devia ser false")
	if not AudioServer.is_bus_mute(0): falhas.append("notificacao de perda: audio devia silenciar")
	gate._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	if not FOCO.ativo(): falhas.append("notificacao de retorno: ativo() devia ser true")
	if AudioServer.is_bus_mute(0) != mudo_antes: falhas.append("notificacao de retorno: audio devia restaurar")
	gate.free()
	FOCO.limpar_simulacao()
	return falhas
