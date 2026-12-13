extends RefCounted
# CHAO MODULAR 3D (regra do Christopher: jogo 3D, imagem so como textura,
# nunca sprite de chao). Confere: o mapa nao tem pintura de chao em imagem,
# as lajes/praca/raios vem do kit JSON em quantidade de chao de verdade e a
# montagem do mapa inteiro e rapida (antes a pintura levava segundos).

const MAPA := preload("res://arena3d/mapa_ilha.gd")
const KIT := preload("res://arena3d/mapa_kit.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Chao modular: " + s)
	var mapa = MAPA.new()
	if mapa.has_method("imagem_chao") or mapa.has_method("pintar_chao"):
		falha.call("mapa ainda pinta chao em imagem (sprite de chao)")
	var dados: Dictionary = KIT.carregar()
	var lajes := 0
	var praca := 0
	for inst in dados.get("instancias", []):
		var nome := str(inst.get("peca", ""))
		if nome.begins_with("laje_"):
			lajes += 1
		if nome in ["praca_solar", "raio_solar"]:
			praca += 1
	if lajes < 500:
		falha.call("so %d lajes de chao no kit" % lajes)
	if praca < 13:
		falha.call("praca solar incompleta: %d pecas" % praca)
	var t0 := Time.get_ticks_msec()
	mapa.construir()
	var ms := Time.get_ticks_msec() - t0
	if ms > 4000:
		falha.call("montagem do mapa levou %d ms" % ms)
	print("   chao modular 3d: %d lajes, praca %d pecas, montagem %d ms, ok = %s" % [lajes, praca, ms, problemas.is_empty()])
	mapa.free()
	return problemas
