extends RefCounted
## A seleção cega já fechou. Só o anfitrião avança este relógio.
const VAL := preload("res://rede/validacao.gd")
const DURACAO := 8.0
var tempo := DURACAO
var herois := {}
var escolhas := {}
var prontos := {}

func _init(jogadores: Dictionary) -> void:
	for id in jogadores:
		if not jogadores[id].bot:
			herois[id] = jogadores[id].cls

func receber(id: int, skin, confirmar) -> bool:
	if not herois.has(id) or prontos.has(id) or tempo <= 0:
		return false
	if not VAL.skin_partida_valida(herois[id], skin, confirmar):
		return false
	escolhas[id] = skin
	if confirmar:
		prontos[id] = true
	return true

func passo(delta: float) -> bool:
	tempo = maxf(0, tempo - delta)
	return tempo <= 0 or prontos.size() == herois.size()
