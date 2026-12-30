extends RefCounted
# ANIMAÇÕES da fase de skin: curvas e relógio visual compartilhados.
# Nada aqui tem cronômetro de partida, é só o tempo de tela para entrada,
# troca de splash e pulso da contagem. Quem manda no tempo da seleção é o
# sistema que já existia (solo e anfitrião da sala).


static func agora() -> float:
	return Time.get_ticks_msec() / 1000.0


## Progresso 0..1 de uma animação que começou em "inicio" e dura "duracao".
static func progresso(inicio: float, duracao: float, t := -1.0) -> float:
	if inicio <= 0.0:
		return 1.0
	var agora_t := agora() if t < 0.0 else t
	return clampf((agora_t - inicio) / maxf(0.01, duracao), 0.0, 1.0)


static func suave(p: float) -> float:
	var x := clampf(p, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func saida(p: float) -> float:
	var x := clampf(p, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


## Entrada com leve ultrapassagem, para cartão e medalhão assentarem.
static func assentada(p: float) -> float:
	var x := clampf(p, 0.0, 1.0)
	var c := 1.30158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


## Pulso 0..1 contínuo, para os últimos segundos da contagem.
static func pulso(t: float, velocidade := 6.0) -> float:
	return 0.5 + 0.5 * sin(t * velocidade)
