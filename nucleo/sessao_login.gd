extends RefCounted
## Estado da sessão desta abertura do jogo.
##
## Dono único das travas de entrada. A tela de login mostra e lê campos,
## o main orquestra telas, e este módulo decide se o entrar automático
## pode disparar. Sem rede, sem arquivo e sem conhecer tela alheia.
##
## Regras fechadas com Christopher:
## - entrar automático dispara no máximo uma vez por abertura;
## - ESC no login cancela a contagem e trava o automático nesta abertura;
## - religar a opção na tela libera a trava de propósito;
## - sair da conta encerra a sessão e não rearma o automático;
## - fechar o jogo é decisão separada, nunca efeito colateral do login.

static var conta_atual := ""
static var auto_login_travado := false
static var auto_login_disparado := false


static func reiniciar_abertura() -> void:
	conta_atual = ""
	auto_login_travado = false
	auto_login_disparado = false


static func auto_login_liberado() -> bool:
	return not auto_login_travado and not auto_login_disparado and conta_atual == ""


static func registrar_disparo_auto() -> bool:
	if not auto_login_liberado():
		return false
	auto_login_disparado = true
	return true


static func cancelar_auto() -> void:
	auto_login_travado = true


static func liberar_auto_login() -> void:
	# Só a ação explícita de religar a opção chama isto.
	auto_login_travado = false
	auto_login_disparado = false


static func iniciar(nome_conta: String) -> void:
	conta_atual = nome_conta.strip_edges()
	auto_login_travado = true


static func encerrar() -> void:
	conta_atual = ""
	auto_login_travado = true
	auto_login_disparado = true
