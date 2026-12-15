extends RefCounted
# Cores de leitura: proprio verde, aliado azul, inimigo vermelho sempre,
# forma por relacao para daltonismo, tudo em data/cores_leitura.json.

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
	var formas := [CORES.forma("proprio"), CORES.forma("aliado"), CORES.forma("inimigo")]
	if formas[0] == formas[1] or formas[1] == formas[2] or formas[0] == formas[2]:
		problemas.append("Cores leitura: forma de cada relacao precisa ser diferente")
	for caminho in ["res://main.gd", "res://interface/ui.gd", "res://interface/status_personagem.gd"]:
		if not FileAccess.get_file_as_string(caminho).contains("cores_leitura"):
			problemas.append("Cores leitura: %s nao usa o modulo" % caminho)
	if FileAccess.get_file_as_string("res://interface/ui.gd").contains("nome na cor da equipe"):
		problemas.append("Cores leitura: nome voltou para cor da equipe")
	return problemas
