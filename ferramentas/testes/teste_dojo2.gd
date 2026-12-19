extends RefCounted
# Dojo 2 dev invisivel para jogador comum e controles novos do Dojo.
static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Dojo 2: " + s)
	var d2 = load("res://nucleo/dojo2.gd")
	if d2.pode_acessar(false, "treino"):
		falha.call("jogador comum acessou o Dojo 2")
	if not d2.pode_acessar(true, "treino"):
		falha.call("dev ADM nao acessou o Dojo 2 no Dojo")
	if d2.pode_acessar(true, "ffa"):
		falha.call("Dojo 2 vazou para Ascensao")
	if not d2.prototipos_visiveis(false, "treino").is_empty():
		falha.call("prototipo visivel para jogador comum")
	var nomes := []
	for p in d2.prototipos_visiveis(true, "treino"):
		nomes.append(str(p.get("id", "")))
	for id in ["aurelia", "dash_preciso", "buffs_projeteis"]:
		if not id in nomes:
			falha.call("prototipo fora do Dojo 2: " + id)
	var main_txt := FileAccess.get_file_as_string("res://main.gd")
	var pausa_txt := FileAccess.get_file_as_string("res://interface/ui_pause.gd")
	for trecho in ["dojo_inimigo", "dojo_tier", "dojo_ult", "dojo_buff", "dojo_posicao", "dojo_velocidade"]:
		if not pausa_txt.contains(trecho):
			falha.call("controle fora da aba Dojo do ESC: " + trecho)
	if not pausa_txt.contains("linhas_atuais"):
		falha.call("linha do Dojo 2 sem filtro de ADM")
	for trecho in ['"inimigo":', '"tier":', '"ult":', '"buff":', '"posicao":', '"dojo2":']:
		if not main_txt.contains(trecho):
			falha.call("acao do Dojo sem regra: " + trecho)
	return problemas
