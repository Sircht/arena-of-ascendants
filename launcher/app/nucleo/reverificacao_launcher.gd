extends RefCounted
## Decide quando o launcher pode procurar atualização de novo.
##
## Não conhece cena, rede, download nem o enum de estados da tela.
## principal.gd continua dono do estado visual e passa só três fatos:
## o instante monotônico em segundos, se o estado atual está parado
## (PRONTO ou ERRO) e se a reverificação está permitida (fora do demo).
##
## Regras:
## - fechar o jogo volta para PRONTO em principal.gd e nunca verifica
##   na hora, nem pelo foco que volta junto com o fechamento;
## - o relógio verifica depois do intervalo configurado, 300 segundos
##   por padrão, contado da referência mais recente entre o início da
##   última verificação e o fechamento do jogo;
## - ganhar foco verifica só depois de mais de 60 segundos da última
##   verificação e também do fechamento do jogo;
## - reparar é clique manual, ignora os dois prazos e não reinicia a
##   contagem de procura de atualização, porque confere arquivos locais
##   e não procura build nova.

const INTERVALO_RELOGIO_PADRAO := 300.0
const INTERVALO_FOCO_SEGUNDOS := 60.0

var _intervalo_relogio := INTERVALO_RELOGIO_PADRAO
var _ultima_verificacao := -1.0
var _jogo_fechou_em := -1.0


## Intervalo vindo de config/launcher.json. Zero ou negativo desliga só
## o relógio, como já acontecia. O foco de 60 segundos continua valendo.
func configurar(intervalo_relogio_segundos: float) -> void:
	_intervalo_relogio = intervalo_relogio_segundos


func intervalo_relogio() -> float:
	return _intervalo_relogio


## Toda procura de atualização, automática ou manual, marca o início.
## É o mesmo instante que principal.gd já gravava em _ultima_verificacao.
func registrar_verificacao_iniciada(agora: float) -> void:
	_ultima_verificacao = agora


## Só registra o fechamento. Quem chama desenha PRONTO e não chama a
## verificação neste ponto.
func registrar_jogo_fechado(agora: float) -> void:
	_jogo_fechou_em = agora


func pode_reverificar_pelo_relogio(agora: float, estado_parado: bool, permitido: bool) -> bool:
	if not estado_parado or not permitido or _intervalo_relogio <= 0.0:
		return false
	return _segundos_desde(maxf(_ultima_verificacao, _jogo_fechou_em), agora) >= _intervalo_relogio


func pode_reverificar_por_foco(agora: float, estado_parado: bool, permitido: bool) -> bool:
	if not estado_parado or not permitido:
		return false
	if _segundos_desde(_ultima_verificacao, agora) <= INTERVALO_FOCO_SEGUNDOS:
		return false
	if _jogo_fechou_em >= 0.0 and _segundos_desde(_jogo_fechou_em, agora) <= INTERVALO_FOCO_SEGUNDOS:
		return false
	return true


## Reparar manual: os prazos não entram. Só bloqueia quando já há uma
## operação que mexe nos mesmos arquivos ou o jogo está aberto. Isso
## também fecha a corrida antiga de clicar reparar durante a procura
## de atualização ou durante a auto-atualização do launcher.
func pode_reparar(operacao_em_andamento: bool) -> bool:
	return not operacao_em_andamento


func _segundos_desde(referencia: float, agora: float) -> float:
	if referencia < 0.0:
		return INF
	return maxf(agora - referencia, 0.0)
