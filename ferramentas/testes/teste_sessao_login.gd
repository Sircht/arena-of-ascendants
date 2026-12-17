extends RefCounted
## Teste de estados do módulo de sessão, chamado por ferramentas/testar.gd.

const SESSAO := preload("res://nucleo/sessao_login.gd")


static func rodar() -> Array:
	var falhas: Array = []
	SESSAO.reiniciar_abertura()
	if not SESSAO.auto_login_liberado():
		falhas.append("sessao: abertura nova deveria liberar o automatico")
	if not SESSAO.registrar_disparo_auto():
		falhas.append("sessao: primeiro disparo deveria passar")
	if SESSAO.registrar_disparo_auto():
		falhas.append("sessao: segundo disparo na mesma abertura deveria travar")
	SESSAO.cancelar_auto()
	if SESSAO.auto_login_liberado():
		falhas.append("sessao: ESC deveria travar o automatico")
	SESSAO.liberar_auto_login()
	if not SESSAO.auto_login_liberado():
		falhas.append("sessao: religar a opcao deveria liberar de proposito")
	SESSAO.iniciar("Christopher")
	if SESSAO.auto_login_liberado():
		falhas.append("sessao: logado nao dispara automatico")
	SESSAO.encerrar()
	if SESSAO.conta_atual != "" or SESSAO.auto_login_liberado():
		falhas.append("sessao: logout encerra sem rearmar automatico")
	# Não vaza estado de teste para o jogo que a suíte simula depois.
	SESSAO.reiniciar_abertura()
	return falhas
