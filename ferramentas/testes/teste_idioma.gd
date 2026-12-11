extends RefCounted
# Testes da tradução (interface/idioma.gd + data/idioma_en.json):
# o JSON abre, os marcadores (%d, %s) batem, frases com números/nomes/pedaços traduzem,
# voltar para português devolve o texto igual, e o idioma escolhido fica salvo.
# Textos de data/*.json sem tradução aparecem como AVISO (não quebram o teste):
# para resolver, adicione a frase em data/idioma_en.json.
# Devolve a lista de problemas (vazia = tudo certo).

const IDIOMA := preload("res://interface/idioma.gd")


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Idioma: " + s)
	var antes := IDIOMA.atual
	IDIOMA.carregar()
	for e in IDIOMA.erros:
		falha.call(e)

	# inglês: texto fixo, com número, com nome, montado com +, juntado com " · ", em maiúsculas
	IDIOMA.definir("en")
	var casos := {
		"ENTRAR NA ARENA": "ENTER THE ARENA",
		"Nível 12": "Level 12",
		"Muitas tentativas. Aguarde 30 s.": "Too many attempts. Wait 30 s.",
		"Kaz aceitou seu pedido de amizade!": "Kaz accepted your friend request!",
		"Novo título: Lenda": "New title: Legend",
		"Material  ·  você tem 3": "Material  ·  you have 3",
		"QUEBRA-TERRA": "EARTHBREAKER",
		"<Mestre do Parry>": "<Parry Master>",
		"+10% Dano": "+10% Damage",
		"15 m · área de 5 m": "15 m · area of 5 m",
		"FÚRIA 50%": "FURY 50%",
		"Kaz": "Kaz",   # nome de jogador fica igual
	}
	for pt in casos:
		var en := IDIOMA.t(pt)
		if en != casos[pt]:
			falha.call("\"%s\" virou \"%s\" (esperado \"%s\")" % [pt, en, casos[pt]])

	# português: sempre devolve igual
	IDIOMA.definir("pt")
	for pt in casos:
		if IDIOMA.t(pt) != pt:
			falha.call("em português \"%s\" mudou para \"%s\"" % [pt, IDIOMA.t(pt)])
	if IDIOMA.t("qualquer coisa") != "qualquer coisa":
		falha.call("português mudou um texto")

	# o idioma fica nas configurações (settings["idioma"]) e apply() aplica
	if sim != null:
		var s_antes = sim.settings.get("idioma", "pt")
		sim.settings["idioma"] = "en"
		sim.UIPA.apply(sim)
		if IDIOMA.atual != "en":
			falha.call("settings[\"idioma\"] = \"en\" não trocou o idioma")
		sim.settings["idioma"] = s_antes
		sim.UIPA.apply(sim)

	# conteúdo dos JSON: tudo que aparece na tela tem tradução (só aviso)
	IDIOMA.definir("en")
	var faltam := _sem_traducao(sim)
	if not faltam.is_empty():
		print("   AVISO: %d texto(s) de data/*.json sem inglês em data/idioma_en.json:" % faltam.size())
		for s in faltam.slice(0, 15):
			print("      ", JSON.stringify(s))
	IDIOMA.definir(antes)
	return problemas


# textos de cartas, conquistas, missões, itens, loja, dicas, histórias e heróis
static func _sem_traducao(sim) -> Array:
	var textos: Array = []
	var cartas := _json("res://data/cartas.json")
	for c in cartas.get("cartas", []) + cartas.get("combos", []) + cartas.get("eventos", []):
		textos.append_array([c.get("nome", ""), c.get("lore", ""), c.get("desc", "")])
	for k in cartas.get("efeitos_info", {}):
		textos.append(cartas["efeitos_info"][k].get("rotulo", ""))
	for k in cartas.get("familias", {}):
		textos.append(cartas["familias"][k].get("nome", ""))
	var conq := _json("res://data/conquistas.json")
	for c in conq.get("conquistas", []):
		textos.append_array([c.get("titulo", ""), c.get("desc", "")])
	for c in _json("res://data/missoes.json").get("missoes", []):
		textos.append(c.get("desc", ""))
	for c in _json("res://data/itens.json").get("materiais", []):
		textos.append_array([c.get("nome", ""), c.get("desc", "")])
	for c in _json("res://data/loja.json").get("itens", []):
		textos.append_array([c.get("nome", ""), c.get("desc", "")])
	var dicas := _json("res://data/dicas.json")
	textos.append_array(dicas.get("dicas", []) + dicas.get("mundo", []))
	for h in dicas.get("lore", {}):
		textos.append_array(dicas["lore"][h])
	for p in _json("res://data/lore.json").get("paginas", []):
		textos.append(p.get("titulo", ""))
		textos.append_array(p.get("linhas", []))
	if sim != null:
		for h in sim.ORDER:
			var d: Dictionary = sim.BAL.get(h, {})
			textos.append_array([d.get("nome", ""), d.get("titulo", ""), d.get("papel", ""), d.get("frase", "")])
			for k in d.get("skills", {}):
				textos.append_array([d["skills"][k].get("nome", ""), d["skills"][k].get("desc", "")])
	var faltam: Array = []
	for s in textos:
		s = str(s)
		if s != "" and not IDIOMA.tem_traducao(s) and not s in faltam:
			faltam.append(s)
	return faltam


static func _json(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}
