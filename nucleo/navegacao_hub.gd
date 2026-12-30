extends RefCounted
## Decisão de navegação do hub, sem cena e sem desenhar nada.
##
## main.gd guarda os espelhos hub_tab e logout_confirm que o desenho e
## as ferramentas de print já usam. Este módulo é a regra: quem chama
## sincroniza os espelhos antes de decidir e aplica a ação devolvida.
##
## Regras:
## - a barra visível é jogar, herois, missoes, colecao e loja. Perfil,
##   conquistas, codigo, config e cidade são destinos ocultos já existentes,
##   não abas novas;
## - a engrenagem fica separada da barra e abre o overlay de
##   configurações sem trocar a aba atual;
## - sair da conta pede confirmação modal. Só o clique em confirmar
##   devolve sair_da_conta. Clique fora, aba, engrenagem e teclas não
##   atravessam a confirmação. ESC cancela;
## - Enter e Enter do teclado numérico são inertes na navegação do
##   hub, inclusive com a confirmação aberta. Campo de texto e chat
##   continuam com quem chama, fora desta regra.

const ABAS_VISIVEIS: Array[String] = ["jogar", "herois", "missoes", "colecao", "loja"]
const DESTINOS: Array[String] = ["jogar", "herois", "missoes", "colecao", "loja", "config", "perfil", "conquistas", "codigo", "cidade"]
const ABA_INICIAL := "jogar"

const ACAO_NENHUMA := "nenhuma"
const ACAO_ABRIR_CONFIGURACOES := "abrir_configuracoes"
const ACAO_CONFIRMAR_SAIDA := "confirmar_saida"
const ACAO_CANCELAR_SAIDA := "cancelar_saida"
const ACAO_SAIR_DA_CONTA := "sair_da_conta"

var _aba_atual := ABA_INICIAL
var _confirmacao_saida_aberta := false


func sincronizar(aba_atual: String, confirmacao_saida_aberta: bool) -> void:
	_aba_atual = aba_atual if DESTINOS.has(aba_atual) else ABA_INICIAL
	_confirmacao_saida_aberta = confirmacao_saida_aberta


func aba_atual() -> String:
	return _aba_atual


func confirmacao_saida_aberta() -> bool:
	return _confirmacao_saida_aberta


func retrato() -> Dictionary:
	return {
		"abas_visiveis": ABAS_VISIVEIS.duplicate(),
		"aba_atual": _aba_atual,
		"engrenagem_separada": true,
		"confirmacao_saida_aberta": _confirmacao_saida_aberta,
		"enter_inerte": true,
	}


## Destino interno válido, visível ou oculto. Com a confirmação aberta,
## nenhum clique de navegação troca a tela por baixo do modal.
func selecionar_destino(nome: String) -> bool:
	if _confirmacao_saida_aberta or not DESTINOS.has(nome):
		return false
	_aba_atual = nome
	return true


## Engrenagem separada: abre configurações e preserva a aba. Se o
## overlay já está aberto, quem chama segue no fluxo da pausa.
func ao_clicar_engrenagem(configuracoes_abertas: bool) -> String:
	if _confirmacao_saida_aberta or configuracoes_abertas:
		return ACAO_NENHUMA
	return ACAO_ABRIR_CONFIGURACOES


func pedir_sair_da_conta() -> String:
	if _confirmacao_saida_aberta:
		return ACAO_NENHUMA
	_confirmacao_saida_aberta = true
	return ACAO_CONFIRMAR_SAIDA


## alvo: "confirmar", "cancelar" ou qualquer outro clique do modal.
## Clique fora mantém a pergunta aberta.
func ao_clicar_confirmacao(alvo: String) -> String:
	if not _confirmacao_saida_aberta:
		return ACAO_NENHUMA
	match alvo:
		"confirmar":
			_confirmacao_saida_aberta = false
			return ACAO_SAIR_DA_CONTA
		"cancelar":
			_confirmacao_saida_aberta = false
			return ACAO_CANCELAR_SAIDA
		_:
			return ACAO_NENHUMA


static func eh_enter(tecla: String) -> bool:
	return tecla in ["enter", "kp_enter"]


## Tecla na navegação do hub. Devolve a ação e quem chama consome o
## evento quando tecla_bloqueada() for verdade. ESC sem confirmação
## devolve nenhuma para main.gd manter o fluxo atual de voltar para
## Jogar ou abrir o menu.
func ao_teclar(tecla: String) -> String:
	if _confirmacao_saida_aberta and tecla in ["esc", "escape"]:
		_confirmacao_saida_aberta = false
		return ACAO_CANCELAR_SAIDA
	return ACAO_NENHUMA


func tecla_bloqueada(tecla: String) -> bool:
	return _confirmacao_saida_aberta or eh_enter(tecla)
