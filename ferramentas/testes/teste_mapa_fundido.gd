extends RefCounted
# Testes do mapa fundido (QC integrado 02), sem render.
# Colisao congelada: passe de arte nao toca obstaculos, paredes de visao nem
# limites. O hash abaixo foi medido igual na branch camera-consenso-local e
# depois do passe de arte (120 linhas: limites, obstaculos e altos).
# Fog: inimigo atras da Fonte nao e enxergado, ao flanquear e. Raio com
# fonte unica em balance.json, o mesmo numero do host e da tela.

const MAPA := preload("res://arena3d/mapa_ilha.gd")
const JOGO := preload("res://arena3d/jogo_base.gd")
const HASH_COLISAO := 1705418918


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Mapa fundido: " + s)
	var mapa = MAPA.new()
	mapa.construir()
	var partes: Array = []
	partes.append("limites %.2f %.2f" % [mapa.larg, mapa.prof])
	var linhas: Array = []
	for r in mapa.retangulos_obstaculo(24.0, Vector2(468, 334)):
		linhas.append("obs %.2f %.2f %.2f %.2f" % [r.position.x, r.position.y, r.size.x, r.size.y])
	linhas.sort()
	partes.append_array(linhas)
	var altos: Array = []
	for r in mapa.altos:
		altos.append("alto %.2f %.2f %.2f %.2f" % [r.position.x, r.position.y, r.size.x, r.size.y])
	altos.sort()
	partes.append_array(altos)
	var hash_atual: int = "\n".join(partes).hash()
	if hash_atual != HASH_COLISAO:
		falha.call("colisao mudou: hash %d, esperado %d (passe de arte nao toca obstaculo)" % [hash_atual, HASH_COLISAO])
	if mapa.linha_visao_livre(Vector2(0, 4.6), Vector2(0, -2.7)):
		falha.call("linha de visao atravessou a Fonte, inimigo atras dela vazaria")
	if not mapa.linha_visao_livre(Vector2(0, 4.6), Vector2(3.8, -0.6)):
		falha.call("linha de visao lateral bloqueada, flanco nao revelaria o inimigo")
	# fonte unica do raio: balance.json em px, tela em metros, mesmo numero
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var raio_px := float(bal.get("geral", {}).get("visao_raio", 0.0))
	var jogo = JOGO.new()
	if absf(jogo.raio_visao_m() - raio_px / 24.0) > 0.01:
		falha.call("raio da tela %.2f m diverge do balance %.1f px" % [jogo.raio_visao_m(), raio_px])
	if absf(raio_px / 24.0 - 316.0 / 24.0) > 0.01:
		falha.call("raio de visao %.2f m, esperado 13,17 m (316 px, visão cortada 15 por cento em 13/12)" % (raio_px / 24.0))
	jogo.free()
	mapa.free()
	print("   mapa fundido: colisao hash %d, LOS da Fonte ok, raio unico %.1f m, ok = %s" % [hash_atual, raio_px / 24.0, problemas.is_empty()])
	return problemas
