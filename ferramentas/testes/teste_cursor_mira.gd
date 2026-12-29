extends RefCounted
# Mira de combate simples: ponto central, 4 arcos curtos nos cantos e
# estados por cor, tudo modular em data/cursor.json.

static func rodar(sim) -> Array:
	var problemas: Array = []
	if not FileAccess.file_exists("res://data/cursor.json"):
		return ["Cursor mira: falta data/cursor.json"]
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cursor.json"))
	if float(cfg.get("tamanho_px", 0.0)) < 20.0 or float(cfg.get("tamanho_px", 0.0)) > 40.0:
		problemas.append("Cursor mira: tamanho_px fora de 20 a 40")
	if float(cfg.get("espessura_px", 0.0)) <= 0.0 or float(cfg.get("ponto_raio_px", 0.0)) <= 0.0:
		problemas.append("Cursor mira: espessura e ponto precisam ser maiores que zero")
	if float(cfg.get("arco_graus", 0.0)) < 20.0 or float(cfg.get("arco_graus", 0.0)) >= 90.0:
		problemas.append("Cursor mira: arco precisa ser curto e não fechar o círculo")
	var neutra := Color.html(str(cfg.get("cor_neutra", "")))
	if neutra.r < 0.9 or neutra.g < 0.9 or neutra.b < 0.9:
		problemas.append("Cursor mira: estado neutro precisa ser branco")
	var inimigo := Color.html(str(cfg.get("cor_inimigo", "")))
	var aliado := Color.html(str(cfg.get("cor_aliado", "")))
	if inimigo.r <= inimigo.g or inimigo.r <= inimigo.b:
		problemas.append("Cursor mira: inimigo precisa ler carmesim")
	if aliado.b <= aliado.r or aliado.b <= aliado.g:
		problemas.append("Cursor mira: aliado precisa ler azul")
	problemas.append_array(_longe_continua_branca(sim, neutra))
	return problemas


# A mira não pode apagar quando sai do alcance do básico: o jogador perde ela de vista.
static func _longe_continua_branca(sim, neutra: Color) -> Array:
	var antes: Array = sim.P
	var eu = sim.Fighter.new()
	eu.cls = "ves"
	eu.hp = 100.0
	sim.P = [eu]
	var problemas: Array = []
	for d in [0.0, 200.0, 400.0, 2000.0]:
		eu.ax = eu.x + d
		eu.ay = eu.y
		var cor: Color = sim.mira_cor()
		if not Color(cor, 1.0).is_equal_approx(neutra) or cor.a < 0.9:
			problemas.append("Cursor mira: a %d do herói a mira ficou %s, devia seguir branca e opaca" % [int(d), cor.to_html()])
	sim.P = antes
	return problemas
