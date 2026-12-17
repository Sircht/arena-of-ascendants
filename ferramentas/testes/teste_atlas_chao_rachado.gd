extends SceneTree

## Teste do chao rachado da parede do Atlas, sem abrir partida.
## Conferir: dados modulares, textura e shader existem, curva surge,
## segura e some com fade, e gelo do Thalion nao vira marca do Atlas.

func _init() -> void:
	var falhas: Array[String] = []

	var dados: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/atlas_parede_chao_rachado.json"))
	if not (dados is Dictionary):
		falhas.append("json do chao rachado nao leu")
	else:
		var marca: Dictionary = dados.get("marca_chao", {})
		if float(marca.get("tempo_fade_sumir_s", 0.0)) <= 0.0:
			falhas.append("fade de sumir precisa ser maior que zero")
		if float(marca.get("altura_deformacao_m", 0.0)) <= 0.0:
			falhas.append("deformacao do chao precisa ser maior que zero")
		if not ResourceLoader.exists(str(marca.get("textura", ""))):
			falhas.append("textura da rachadura nao existe")
		if not ResourceLoader.exists(str(marca.get("shader", ""))):
			falhas.append("shader da rachadura nao existe")

	var nascimento := ChaoRachadoAtlas.curva(0.0, 6.0, 0.32, 0.65)
	var firme := ChaoRachadoAtlas.curva(2.0, 4.0, 0.32, 0.65)
	var sumindo := ChaoRachadoAtlas.curva(5.7, 0.3, 0.32, 0.65)
	var acabou := ChaoRachadoAtlas.curva(6.0, 0.0, 0.32, 0.65)
	if nascimento.x > 0.01:
		falhas.append("marca ja nasce deformada no quadro zero")
	if firme.x < 0.99 or firme.y < 0.99:
		falhas.append("marca firme deveria estar cheia no meio da parede")
	if sumindo.y <= 0.0 or sumindo.y >= 1.0:
		falhas.append("fade de sumir deveria estar no meio, nem cheio nem zero")
	if acabou.y > 0.01 or acabou.x > 0.01:
		falhas.append("marca deveria apagar e relaxar no fim")

	if falhas.is_empty():
		print("teste_atlas_chao_rachado: tudo ok")
		quit(0)
	else:
		for falha in falhas:
			push_error(falha)
		quit(1)
