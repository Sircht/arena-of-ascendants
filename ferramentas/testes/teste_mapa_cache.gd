extends RefCounted
# CHAO MODULAR 3D (regra do Christopher: jogo 3D, imagem so como textura,
# nunca sprite de chao). Confere: o mapa nao tem pintura de chao em imagem,
# as lajes/praca/raios vem do kit JSON em quantidade de chao de verdade e a
# montagem do mapa inteiro e rapida (antes a pintura levava segundos).

const MAPA := preload("res://arena3d/mapa_ilha.gd")
const KIT := preload("res://arena3d/mapa_kit.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Cache do chão: " + s)
	var m = MAPA.new()
	sim.add_child(m)
	var caminho: String = m.caminho_cache_chao()
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)
	var t0 := Time.get_ticks_usec()
	var pintada: Image = m.imagem_chao()
	var t1 := Time.get_ticks_usec()
	if m.chao_do_cache:
		falha.call("sem arquivo, disse que veio do cache")
	if not FileAccess.file_exists(caminho):
		falha.call("não gravou %s" % caminho)
	var lida: Image = m.imagem_chao()
	var t2 := Time.get_ticks_usec()
	if not m.chao_do_cache:
		falha.call("com arquivo, pintou de novo")
	if lida.get_data() != pintada.get_data():
		falha.call("imagem do cache diferente da pintura")
	var ms_pintar := (t1 - t0) / 1000.0
	var ms_cache := (t2 - t1) / 1000.0
	if ms_cache > ms_pintar * 0.25:
		falha.call("cache levou %.0f ms, pintura %.0f ms (esperado no máximo 25 por cento)" % [ms_cache, ms_pintar])
	# chave nova (simula mudar o código): arquivo velho não serve
	if m.caminho_cache_chao() != caminho:
		falha.call("chave mudou sozinha entre duas chamadas")
	# build exportado: o script chega sem source_code; a assinatura não pode cair no hash de ""
	# (5381), senão a chave nunca muda entre versões (QC 2026-12-13, L2/MP1)
	var sem_fonte := GDScript.new()
	sem_fonte.resource_path = ""
	if m._assinatura_script(sem_fonte) == str("".hash()):
		falha.call("script sem fonte dá a mesma assinatura que texto vazio")
	if m._assinatura_script(MAPA) == m._assinatura_script(load("res://arena3d/mapa_base.gd")):
		falha.call("mapa_ilha e mapa_base com a mesma assinatura")
	print("   cache do chão: pintar %.0f ms, do cache %.0f ms, ok = %s" % [ms_pintar, ms_cache, problemas.is_empty()])
	sim.remove_child(m)
	m.free()
	if true:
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
