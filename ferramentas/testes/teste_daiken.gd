extends SceneTree
# Regressao do Daiken jogavel: registro, balance, modelo 3D e kit sem sino.
func _init() -> void:
	var falhas: Array = []
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	if not bal is Dictionary or not bal.has("daiken"):
		falhas.append("balance.json sem bloco daiken")
	else:
		for k in ["b", "q", "e", "r", "s"]:
			var sk = bal["daiken"].get("skills", {}).get(k, {})
			if not sk.has("nome") or not sk.has("desc"):
				falhas.append("skill %s sem nome/desc" % k)
	var h3 = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))
	if not h3 is Dictionary or not h3.has("daiken"):
		falhas.append("herois_3d.json sem bloco daiken")
	elif not FileAccess.file_exists(str(h3["daiken"].get("modelo", ""))):
		falhas.append("modelo do Daiken nao existe")
	var fonte := FileAccess.get_file_as_string("res://herois/skills_daiken.gd")
	for trecho in ["Tres Badaladas", "Passo do Sino", "Toque que Para o Ar", "Grande Badalada", "dq_buf", "daiken/palma%d", "daiken/q%d", "r_ativar_aura", "r_onda_cone", "dult", "ult_recast", "q1u"]:
		if not trecho in fonte:
			falhas.append("skills_daiken sem " + trecho)
	var q = bal.get("daiken", {}).get("skills", {}).get("q", {}) if bal is Dictionary else {}
	if float(q.get("recarga_entre", 9.0)) > 0.4:
		falhas.append("Q sem recast rapido das tres instancias")
	var r = bal.get("daiken", {}).get("skills", {}).get("r", {}) if bal is Dictionary else {}
	if float(r.get("duracao", 0.0)) < 4.0 or float(r.get("dano_onda", 0.0)) <= 0.0 or float(r.get("raio_onda", 0.0)) < 180.0:
		falhas.append("ult sem aura com janela e recast em cone")
	if float(r.get("dano_extra", 0.0)) <= 0.0 or float(r.get("multiplicador_ampliado", 1.0)) <= 1.0:
		falhas.append("ult sem combo maior em alcance e dano")
	var golpes = h3.get("daiken", {}).get("golpes", {}) if h3 is Dictionary else {}
	for k in ["q1", "q2", "q3", "q3u", "ult", "ult_recast"]:
		if not golpes.has(k):
			falhas.append("herois_3d sem golpe " + k)
	for trecho in ["Tres Badaladas"]:
		if not trecho in fonte:
			falhas.append("skills_daiken sem " + trecho)
	# o Dojo sem recarga limpa m.chg todo quadro: guardado la, o Q nunca passava da primeira badalada
	if 'm.chg["dq"]' in fonte or not 'm.chg_t["dq_n"]' in fonte:
		falhas.append("contador das badaladas em m.chg: no Dojo so sai o Q1")
	# uma receita de efeito e som por golpe, com preparo, impacto e saida
	var ef = JSON.parse_string(FileAccess.get_file_as_string("res://data/efeitos_skill/daiken.json"))
	for k in ["palma1", "palma2", "palma3", "q1", "q2", "q3", "e", "r", "onda", "shift"]:
		var rec: Dictionary = ef.get("skills", {}).get(k, {}) if ef is Dictionary else {}
		for fase in ["preparo", "impacto", "saida"]:
			if (rec.get(fase, []) as Array).is_empty():
				falhas.append("efeito daiken/%s sem %s" % [k, fase])
		if not str(rec.get("impacto", [])).contains("daiken_"):
			falhas.append("efeito daiken/%s sem som proprio no impacto" % k)
	if falhas.is_empty():
		print("TESTE DAIKEN OK")
	else:
		for f in falhas:
			push_error(f)
	quit(0 if falhas.is_empty() else 1)
