extends RefCounted
const UICHAT := preload("res://interface/ui_chat.gd")
const RUNAS := preload("res://nucleo/modo_runas.gd")
static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(cond: bool, msg: String) -> void:
		if not cond:
			problemas.append(msg)
	falha.call(UICHAT.fator_fade(8.0, 0.0, 1.0, true) == 1.0, "chat visivel dentro do tempo de inatividade")
	falha.call(UICHAT.fator_fade(8.0, 0.0, 9.0, true) == 0.0, "chat some apos inatividade")
	falha.call(UICHAT.fator_fade(8.0, 0.0, 9.0, false) == 0.0, "chat fechado continua oculto")
	falha.call(UICHAT.inatividade_dados() > 0.0, "tempo de inatividade modular em data/chat.json")
	falha.call(RUNAS.n("ult_inicial", 99.0) == 0.0, "captura comeca sem ult")
	falha.call(RUNAS.n("ult_cooldown_inicial_s", 0.0) > 0.0, "captura tem cooldown inicial de ult")
	return problemas
	return problemas
