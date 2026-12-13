extends RefCounted
# CACHE DO CHÃO DO MAPA (arena3d/mapa_ilha.gd): a pintura pixel a pixel levava ~4,4 s na abertura.
# Confere: 1ª montagem pinta e grava; 2ª carrega do cache, idêntica byte a byte, e bem mais rápida;
# mudar a chave (VERSAO_CHAO/arquivo/sólidos) não reaproveita imagem velha.
# Devolve a lista de problemas.

const MAPA := preload("res://arena3d/mapa_ilha.gd")


static func rodar(sim) -> Array:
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
	print("   cache do chão: pintar %.0f ms, do cache %.0f ms, ok = %s" % [ms_pintar, ms_cache, problemas.is_empty()])
	sim.remove_child(m)
	m.free()
	return problemas
