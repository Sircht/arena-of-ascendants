extends RefCounted
# Guarda o que deixa o quadro leve: nada de reler efeito do disco no meio da luta nem de esqueleto de
# depuração trabalhando à toa.

const FX := preload("res://mundo/fx.gd")
const CAMADAS := preload("res://arena3d/vfx_camadas_3d.gd")
const ESQUELETO := preload("res://arena3d/esqueleto_debug_3d.gd")
const GELO := "res://assets/mag/efeitos/estilhaco_gelo.tscn"


static func rodar(principal) -> Array:
	var problemas: Array = []
	# cada partida cria um FX novo: as imagens têm de continuar guardadas
	FX.new().tex("circle")
	if not FX.new().texcache.has("circle"):
		problemas.append("Quadro leve: o FX novo perdeu as imagens já lidas")

	var camadas = CAMADAS.new()
	var cena = camadas._cena_pronta(GELO)
	if cena == null or camadas._cenas.get(GELO) != cena:
		problemas.append("Quadro leve: a cena do gelo não ficou guardada")
	camadas.free()

	var dbg = ESQUELETO.new()
	dbg.definir_modo(ESQUELETO.MODELO)
	if dbg.is_processing():
		problemas.append("Quadro leve: o esqueleto de depuração trabalha com o modo desligado")
	dbg.definir_modo(ESQUELETO.ESQUELETO)
	if not dbg.is_processing():
		problemas.append("Quadro leve: o esqueleto de depuração não liga")
	dbg.free()

	if principal.load_png("res://assets/logo/logo.png") == null:
		problemas.append("Quadro leve: load_png não achou o logo")
	return problemas
