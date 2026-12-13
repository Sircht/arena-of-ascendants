extends RefCounted
# Loading com arte aprovada: arquivo presente e cobertura sem deformar em
# 720p, 1080p e ultrawide. O retângulo precisa cobrir a tela inteira e
# manter exatamente a proporção da imagem.

const DESENHO := preload("res://interface/loading_ascensao_desenho.gd")


static func rodar(_sim = null) -> Array:
	var problemas: Array = []
	var arte: Texture2D = load("res://assets/ui/loading_cidade_templo.png")
	if arte == null:
		problemas.append("Loading: arte da cidade templo não carregou")
		return problemas
	var tamanho := Vector2(arte.get_width(), arte.get_height())
	if tamanho != Vector2(1672, 941):
		problemas.append("Loading: arte fora do tamanho aprovado: %s" % tamanho)
	for tela in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1080), Vector2(1024, 768)]:
		var r: Rect2 = DESENHO.retangulo_cobertura(tela, tamanho)
		if r.position.x > 0.01 or r.position.y > 0.01 or r.end.x < tela.x - 0.01 or r.end.y < tela.y - 0.01:
			problemas.append("Loading: arte não cobre %s: %s" % [tela, r])
		if absf(r.size.x / r.size.y - tamanho.x / tamanho.y) > 0.0001:
			problemas.append("Loading: arte deformada em %s: %s" % [tela, r])
	print("   loading arte: cobertura 720p, 1080p, ultrawide e 4:3, ok = %s" % problemas.is_empty())
	return problemas
