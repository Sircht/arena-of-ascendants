extends SceneTree
# Regressao: com 9 herois + aleatorio a grade da selecao solo tem 3 fileiras
# e a terceira invadia o painel COMO JOGAR (print 17/12/2026). A grade fica
# limitada a 2 fileiras visiveis com rolagem, Daiken (9o) aparece rolando e
# os nomes visiveis sao Nocthar e Boreas (IDs mag/dk intactos).
func _init() -> void:
	var falhas: Array = []
	var layout = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
	var solo: Dictionary = layout.get("selecao_solo", {})
	var gr: Dictionary = solo.get("grade", {})
	var info: Dictionary = solo.get("info", {})
	var cols := int(gr.get("colunas", 0))
	var vis := int(gr.get("linhas_visiveis", 0))
	if cols != 4 or vis != 2:
		falhas.append("grade solo sem colunas=4/linhas_visiveis=2 no layout")
	var fim_grade := float(gr.get("y", 0)) + vis * float(gr.get("altura_carta", 0)) \
		+ (vis - 1) * float(gr.get("espaco_y", 0))
	if fim_grade > float(info.get("y", 0)):
		falhas.append("area da grade invade o painel COMO JOGAR")
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if str(bal.get("mag", {}).get("heroi", "")) != "Boreas":
		falhas.append("nome visivel do mag nao e Boreas")
	if str(bal.get("dk", {}).get("heroi", "")) != "Nocthar":
		falhas.append("nome visivel do dk nao e Nocthar")
	if not bal.has("daiken"):
		falhas.append("Daiken sumiu do balance")
	var src := FileAccess.get_file_as_string("res://interface/ui_select.gd")
	for trecho in ["grade_scroll", "card_na_area", "static func wheel", "mostrar_escolhido", "KEY_9"]:
		if not trecho in src:
			falhas.append("ui_select sem " + trecho)
	if falhas.is_empty():
		print("TESTE SELECAO GRADE SCROLL OK")
	else:
		for f in falhas:
			push_error(f)
		print("TESTE SELECAO GRADE SCROLL FALHOU: ", falhas.size())
	quit(0 if falhas.is_empty() else 1)
