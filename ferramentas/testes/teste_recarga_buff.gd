extends RefCounted
# Buff de recarga (Christopher, 23/12/2026): no Dojo zera o tempo da ult;
# fora do Dojo nunca reseta a ult, só reduz percentual limitado do balance.json.
# Também trava o tempo de escolher carta em 18s (era 15s) em data/cartas.json.

const RECARGA := preload("res://nucleo/recarga.gd")


static func _cd() -> Dictionary:
	return {"b": 3.0, "q": 8.0, "e": 5.0, "s": 5.0, "p": 5.0, "f": 5.0, "r": 30.0}


static func _json(caminho: String) -> Dictionary:
	var texto := FileAccess.get_file_as_string(caminho)
	var dados = JSON.parse_string(texto)
	return dados if dados is Dictionary else {}


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Buff de recarga: " + s)
	var balance := _json("res://data/balance.json")
	var cfg: Dictionary = balance.get("buffs", {}).get("recarga", {})
	if cfg.is_empty():
		falha.call("faltou buffs.recarga no balance.json")
	var reducao := float(cfg.get("reducao_percentual_ult_fora_dojo", -1.0))
	var maxima := float(cfg.get("reducao_maxima_ult_fora_dojo", -1.0))
	if reducao <= 0.0 or reducao > maxima or maxima >= 1.0:
		falha.call("percentual fora do Dojo fora do limite: %s (máximo %s)" % [reducao, maxima])
	# Dojo: zera tudo, inclusive o tempo da ult
	var cd_dojo := _cd()
	RECARGA.aplicar(cd_dojo, cfg, true)
	for k in cd_dojo:
		if float(cd_dojo[k]) != 0.0:
			falha.call("no Dojo não zerou %s" % k)
	# Fora do Dojo: habilidades zeram, ult só reduz o percentual configurado
	var cd_fora := _cd()
	RECARGA.aplicar(cd_fora, cfg, false)
	for k in ["b", "q", "e", "s", "p", "f"]:
		if float(cd_fora[k]) != 0.0:
			falha.call("fora do Dojo não zerou %s" % k)
	if absf(float(cd_fora["r"]) - 30.0 * (1.0 - reducao)) > 0.001 or float(cd_fora["r"]) <= 0.0:
		falha.call("fora do Dojo a ult devia cair só %s, ficou %s" % [reducao, cd_fora["r"]])
	# Configuração exagerada continua limitada e nunca reseta a ult
	var cd_teto := _cd()
	RECARGA.aplicar(cd_teto, {"reducao_percentual_ult_fora_dojo": 1.0, "reducao_maxima_ult_fora_dojo": 0.5}, false)
	if absf(float(cd_teto["r"]) - 15.0) > 0.001:
		falha.call("teto de redução fora do Dojo não segurou: %s" % cd_teto["r"])
	var cd_absurdo := _cd()
	RECARGA.aplicar(cd_absurdo, {"reducao_percentual_ult_fora_dojo": 1.0, "reducao_maxima_ult_fora_dojo": 1.0}, false)
	if float(cd_absurdo["r"]) <= 0.0:
		falha.call("fora do Dojo a recarga resetou a ult")
	# Buffs de dano, velocidade e regen continuam existindo no balance
	var buffs: Dictionary = balance.get("buffs", {})
	for tipo in ["dano", "velocidade", "regeneracao"]:
		if not buffs.has(tipo):
			falha.call("sumiu o buff %s do balance.json" % tipo)
	# Tempo de escolher carta: 18s (antes 15s), só no arquivo de dados
	var cartas := _json("res://data/cartas.json")
	if int(cartas.get("config", {}).get("segundos_para_escolher", 0)) != 18:
		falha.call("segundos_para_escolher devia ser 18, é %s" % cartas.get("config", {}).get("segundos_para_escolher", 0))
	return problemas
