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
		"ZONA FECHANDO · FECHA A ZERO AOS 90S": "ZONE CLOSING · REACHES ZERO AT 90s",
		"ROUND 1/6  ·  6 vivos  ·  0:08": "ROUND 1/6  ·  6 alive  ·  0:08",
		"CONFIGURAÇÕES": "SETTINGS",
		"EMPATE": "DRAW",
		"2 de 6": "2 of 6",
		"2: +5% Roubo de vida": "2: +5% Lifesteal",
		"VOLTAR AO LOBBY": "BACK TO LOBBY",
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
		"AMIGOS": "FRIENDS",
		"Adicionar pelo nome": "Add by name",
		"RESETAR SKILLS (0)": "RESET SKILLS (0)",
		"SKILLS RESETADAS": "SKILLS RESET",
		"Selo da Estase Áurea": "Golden Stasis Seal",
		"Narração": "Narration",
		"Bem-vindos à Arena of Ascendants! Tentem não cair logo na primeira rodada, tá?": "Welcome to Arena of Ascendants! Try not to fall in the very first round, okay?",
		"Nova rodada. Respirem fundo e lutem bonito.": "New round. Breathe deep and fight beautifully.",
		"Rodada valendo. Sem piscar, arquibancada.": "Round is live. No blinking, crowd.",
		"Primeira queda da rodada. A arena acordou.": "First fall of the round. The arena woke up.",
		"Levanta a cabeça, ascendente. A próxima rodada é sua.": "Raise your head, ascendant. The next round is yours.",
		"O relógio está gritando. Decidam a rodada.": "The clock is screaming. Decide the round.",
		"Quase caiu, mas voltou para a rodada.": "Almost fell, but came back for the round.",
		"A virada começa na próxima rodada.": "The comeback starts next round.",
		"Matchpoint. Uma rodada separa vocês da vitória.": "Matchpoint. One round separates you from victory.",
		"Eles estão a uma rodada da vitória. Parem essa festa.": "They are one round from victory. Stop that party.",
		"Respirem. Uma rodada boa muda tudo.": "Breathe. One good round changes everything.",
	}
	# Falas reais do Helmy: a migração de "round" para "rodada" precisa manter
	# a chave em português idêntica à narração e a tradução exata em inglês.
	var eventos: Dictionary = _json("res://data/narracao_helmy.json").get("eventos", {})
	for evento in eventos:
		for fala in eventos[evento]:
			var texto: String = str(fala.get("texto", ""))
			if "rodada" in texto.to_lower() or "round" in texto.to_lower():
				if not casos.has(texto):
					falha.call("fala de rodada sem caso de tradução: " + texto)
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
		_testar_config(sim, falha)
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


static func _coletar_textos(x, textos: Array, so_chave := "") -> void:
	if x is Dictionary:
		for k in x:
			if str(k).begins_with("_"):
				continue
			if so_chave != "" and x[k] is String:
				if str(k) == so_chave:
					textos.append(x[k])
			else:
				_coletar_textos(x[k], textos, so_chave)
	elif x is Array:
		for v in x:
			_coletar_textos(v, textos, so_chave)
	elif x is String and so_chave == "":
		if not x.begins_with("res://") and " " in x:
			textos.append(x)


static func _json(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


# A mesma configuração é lida por outra instância de Accounts, sem usar a conta real.
static func _testar_config(sim, falha: Callable) -> void:
	var conta = sim.accounts
	var config = sim.settings
	var pagina = sim.pause_page
	var aberto = sim.pause_open
	var estado = sim.state
	sim.state = "login"
	sim.pause_open = true
	var caminho := "user://teste_menu_%d.cfg" % OS.get_process_id()
	sim.accounts = sim.ACC.new(caminho)
	sim.pause_page = "config"
	sim.UIPA.load_settings(sim)
	for lang in ["pt", "en", "pt"]:
		sim.UIPA.CFG.aba = sim.UIPA.CFG.aba_de("idioma")
		for l in sim.UIPA.linhas(sim):
			if l["id"] == "idioma":
				sim.UIPA.click(sim, sim.UIPA.C.segmento_rect(l["c"], ["pt", "en"].find(lang), 2).get_center())
		if IDIOMA.atual != lang or TranslationServer.get_locale() != lang:
			falha.call("seletor não aplicou " + lang)
		sim.UIPA.CFG.aba = sim.UIPA.CFG.aba_de("musica")
		for pct in [0, 50, 100]:
			for chave in sim.UIPA.CANAIS:
				var r: Rect2 = sim.UIPA.CFG.trilho(chave, sim.UIPA.origem_lista(sim), sim.UIPA.LARGURA_LISTA)
				var clique := InputEventMouseButton.new()
				clique.button_index = MOUSE_BUTTON_LEFT
				clique.position = sim.get_canvas_transform() * r.get_center()
				clique.pressed = true
				sim._input(clique)
				var mover := InputEventMouseMotion.new()
				mover.button_mask = MOUSE_BUTTON_MASK_LEFT
				mover.position = sim.get_canvas_transform() * Vector2(r.position.x + r.size.x * pct / 100.0, r.end.y + 35)
				sim._input(mover)
				for nome in sim.UIPA.CANAIS[chave]:
					var bus := AudioServer.get_bus_index(nome)
					if bus < 0 or AudioServer.is_bus_mute(bus) != (pct == 0):
						falha.call("mute incorreto em " + nome)
					elif pct != 0 and not is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)), pct / 100.0):
						falha.call("ganho incorreto em " + nome)
				clique.pressed = false
				clique.position = mover.position
				sim._input(clique)
			sim.accounts = sim.ACC.new(caminho)
			sim.UIPA.load_settings(sim)
			if IDIOMA.atual != lang:
				falha.call("idioma não persistiu")
			for chave in sim.UIPA.CANAIS:
				if sim.settings[chave] != pct / 100.0:
					falha.call("volume não persistiu em " + chave)
	# A música silenciada não altera o ganho geral nem os avisos de interface.
	sim.UIPA.click(sim, sim.UIPA.CFG.trilho("musica", sim.UIPA.origem_lista(sim), sim.UIPA.LARGURA_LISTA).position)
	sim.UIPA.CFG.soltar(sim)
	sim.accounts = sim.ACC.new(caminho)
	sim.UIPA.load_settings(sim)
	for nome in ["Master", "Musica", "Efeitos", "Interface", "Ambiente", "Vozes"]:
		if AudioServer.is_bus_mute(AudioServer.get_bus_index(nome)) != (nome == "Musica"):
			falha.call("canais não independentes após reabrir: " + nome)
	sim.pause_open = aberto
	sim.state = estado
	sim.accounts = conta
	sim.settings = config
	sim.pause_page = pagina
	sim.CTRL.aplicar(config)
	sim.UIPA.apply(sim)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
