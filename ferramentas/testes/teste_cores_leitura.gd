extends RefCounted
# Cores de leitura: nome sempre branco na partida, relacao so na barra, anel
# e seta (verde voce, azul aliado, vermelho inimigo), sem forma ao lado
# da barra de vida,
# tudo em data/cores_leitura.json.

const CORES := preload("res://interface/cores_leitura.gd")


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var verde := CORES.cor_relacao("proprio")
	var azul := CORES.cor_relacao("aliado")
	var vermelho := CORES.cor_relacao("inimigo")
	if verde.g <= verde.r or verde.g <= verde.b:
		problemas.append("Cores leitura: proprio precisa ler verde")
	if azul.b <= azul.r or azul.b <= azul.g:
		problemas.append("Cores leitura: aliado precisa ler azul")
	if vermelho.r <= vermelho.g or vermelho.r <= vermelho.b:
		problemas.append("Cores leitura: inimigo precisa ler vermelho")
	var nome := CORES.cor_nome()
	if nome.r < 0.99 or nome.g < 0.99 or nome.b < 0.99:
		problemas.append("Cores leitura: nome precisa ser branco")
	if FileAccess.get_file_as_string("res://main.gd").contains("desenhar_forma"):
		problemas.append("Cores leitura: forma voltou ao lado da barra de vida")
	if CORES.cfg().has("forma_raio_px"):
		problemas.append("Cores leitura: config da forma ao lado da barra voltou")
	for caminho in ["res://main.gd", "res://interface/ui.gd", "res://interface/status_personagem.gd"]:
		if not FileAccess.get_file_as_string(caminho).contains("cores_leitura"):
			problemas.append("Cores leitura: %s nao usa o modulo" % caminho)
	if FileAccess.get_file_as_string("res://interface/ui.gd").contains("nome na cor da equipe"):
		problemas.append("Cores leitura: nome voltou para cor da equipe")
	if not FileAccess.get_file_as_string("res://interface/ui.gd").contains("CORES.cor_nome()"):
		problemas.append("Cores leitura: name_tag nao usa nome branco")
	if FileAccess.get_file_as_string("res://interface/ui_board.gd").contains("CORES.cor(g, m)"):
		problemas.append("Cores leitura: placar voltou a pintar nome pela relacao")
	return problemas
