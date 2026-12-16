extends RefCounted
# Narração do Helmy: 20 eventos, 3 variações, áudio no lugar, prioridade do fim de partida.

static func rodar(sim) -> Array:
	var problemas: Array = []
	var f := FileAccess.open("res://data/narracao_helmy.json", FileAccess.READ)
	if f == null:
		return ["Narração Helmy: data/narracao_helmy.json não encontrado"]
	var dados = JSON.parse_string(f.get_as_text())
	if typeof(dados) != TYPE_DICTIONARY:
		return ["Narração Helmy: JSON inválido"]
	var eventos: Dictionary = dados.get("eventos", {})
	var esperados := ["abertura", "comeco_round", "primeira_eliminacao", "eliminacao_jogador",
		"jogador_eliminado", "sequencia", "zona", "ultimos_10", "bau", "meteoro", "pocao",
		"ult", "time_frente", "time_atras", "matchpoint_jogador", "matchpoint_rival",
		"vitoria", "derrota", "empate", "dojo"]
	for ev in esperados:
		var vars_: Array = eventos.get(ev, [])
		if vars_.size() != 3:
			problemas.append("Narração Helmy: %s tem %d variações, esperado 3" % [ev, vars_.size()])
			continue
		for v in vars_:
			var caminho := "res://assets/sfx/" + str(v.get("arquivo", ""))
			if not FileAccess.file_exists(caminho):
				problemas.append("Narração Helmy: áudio faltando " + caminho)
			if str(v.get("texto", "")) == "":
				problemas.append("Narração Helmy: fala sem texto em " + ev)
	var pri: Dictionary = dados.get("config", {}).get("prioridades", {})
	if int(pri.get("vitoria", 0)) <= int(pri.get("eliminacao_jogador", 0)):
		problemas.append("Narração Helmy: vitória precisa de prioridade acima de eliminação")
	print("   narracao helmy: 20 eventos x 3 falas, ok = %s" % problemas.is_empty())
	return problemas
