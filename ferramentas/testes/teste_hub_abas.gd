extends RefCounted
# Abas do hub (interface/hub/): textos, tradução, pesquisa, detalhe da Coleção, Correio e
# botões dentro da tela. O Correio usa um servidor simulado no formato de supabase/correio.sql.

const UIH := preload("res://interface/ui_hub.gd")
const E := UIH.E
const TX := UIH.TX

static var _p: Array = []


static func _falha(m: String) -> void:
	_p.append("Hub abas: " + m)


static func rodar(sim) -> Array:
	_p = []
	var antes := {}
	for chave in ["state", "hub_tab", "acc_name", "prof", "gal_cls", "gal_list_scroll", "logout_confirm"]:
		antes[chave] = sim.get(chave)
	sim.state = "hub"
	sim.logout_confirm = false
	sim.prof = sim.prof.duplicate(true)
	_textos()
	_pesquisa(sim)
	_colecao(sim)
	_correio(sim)
	_na_tela(sim)
	for chave in antes:
		sim.set(chave, antes[chave])
	print("   hub abas: ok = ", _p.is_empty())
	return _p


# toda chave usada no código existe em data/hub_textos.json e todo texto tem inglês
static func _textos() -> void:
	var rx := RegEx.create_from_string("TX\\.t\\(\"([a-z_.]+)\"[,)]")
	var arquivos: Array = ["res://interface/ui_hub.gd"]
	for f in DirAccess.get_files_at("res://interface/hub"):
		if f.ends_with(".gd"):
			arquivos.append("res://interface/hub/" + f)
	for arq in arquivos:
		for m in rx.search_all(FileAccess.get_file_as_string(arq)):
			var chave := m.get_string(1)
			if TX.t(chave) == chave:
				_falha("%s usa o texto '%s', que não existe em hub_textos.json" % [arq.get_file(), chave])
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idioma_en.json"))["textos"]
	var faltam: Array = []
	_sem_ingles(TX.dados(), en, faltam)
	for carta in Correio.cfg().get("cartas", {}).values():
		for campo in ["titulo", "corpo"]:
			if not en.has(carta[campo]):
				faltam.append(carta[campo])
	if not faltam.is_empty():
		_falha("textos sem inglês em idioma_en.json: %s" % str(faltam))


static func _sem_ingles(no: Dictionary, en: Dictionary, faltam: Array) -> void:
	for k in no:
		if str(k).begins_with("_") or k == "icones":
			continue
		if no[k] is Dictionary:
			_sem_ingles(no[k], en, faltam)
		elif no[k] is String and no[k] != "" and not en.has(no[k]):
			faltam.append(no[k])


static func _pesquisa(sim) -> void:
	UIH.set_tab(sim, "herois")
	var P = UIH.PERSONAGENS
	UIH.CAMPOS.limpar(sim, "herois")
	var todos: int = P.lista(sim).size()
	if todos != sim.ORDER.size():
		_falha("Personagens mostra %d de %d heróis" % [todos, sim.ORDER.size()])
	UIH.CAMPOS.de(sim, "herois").text = "LyR"      # maiúscula não atrapalha
	if P.lista(sim) != ["arc"]:
		_falha("pesquisa por Lyra devolveu %s" % str(P.lista(sim)))
	UIH.CAMPOS.de(sim, "herois").text = "zzz"
	if not P.lista(sim).is_empty():
		_falha("pesquisa sem resultado mostrou heróis")
	P.click(sim, P.limpar_rect().get_center())
	if P.lista(sim).size() != todos:
		_falha("Limpar pesquisa não trouxe os heróis de volta")


# o detalhe abre o item clicado, mostra só o que ele tem e volta para a mesma posição
static func _colecao(sim) -> void:
	UIH.set_tab(sim, "colecao")
	var C = UIH.COLECAO
	var DET = UIH.DETALHE
	C.categoria = "titulos"
	C.limpar_filtros(sim)
	for i in range(5):
		C.wheel(sim, 1)
	var pos: int = C.posicao()
	if pos != 5:
		_falha("rolagem da Coleção parou em %d" % pos)
	C.click(sim, C.cel_rect(0).get_center())
	if not DET.aberto() or DET.item(sim).is_empty():
		_falha("clicar no item não abriu o detalhe")
	DET.click(sim, DET.fechar_rect().get_center())
	if DET.aberto() or C.posicao() != pos or C.categoria != "titulos":
		_falha("fechar o detalhe perdeu a posição da grade")
	# equipar só o que a conta tem
	C.categoria = "skins"
	for it in UIH.D.itens(sim, "skins"):
		if not it["tem"]:
			DET.abrir(sim, "skins", it)
			DET.click(sim, DET.botao_rect().get_center())
			if DET.item(sim).get("equipado", false):
				_falha("equipou %s sem ter" % it["id"])
			DET.fechar()
			break


static func _correio(sim) -> void:
	var transporte: Variant = sim.supabase.transporte
	var sessao: Dictionary = sim.supabase.sessao
	var mensagens: Array = Correio.mensagens
	var fase: String = Correio.fase
	var caixa := {"id": "t1", "titulo": "Primeira Luz", "corpo": "", "recompensas": {"skins": ["skin_atlas_alpha"]},
		"lido": false, "resgatado_em": null, "expira_em": null, "criado_em": "2026-12-22T12:00:00"}
	var pedidos := {"resgate": 0}
	sim.supabase.sessao = {"access_token": "teste", "user_id": "teste"}
	sim.supabase.transporte = func(metodo: String, caminho: String, _corpo: Dictionary, _aut: bool) -> Dictionary:
		if metodo == "GET":
			return {"codigo": 200, "dados": [caixa.duplicate(true)]}
		if metodo == "PATCH":
			caixa["lido"] = true
			return {"codigo": 200, "dados": []}
		if "resgatar_correio" in caminho:
			pedidos["resgate"] += 1
			var livre: bool = caixa["resgatado_em"] == null
			caixa["resgatado_em"] = "2026-12-22T12:01:00"
			return {"codigo": 200, "dados": caixa["recompensas"] if livre else null}
		return {"codigo": 0, "dados": {}}
	sim.prof["colecao"] = []
	sim.prof["correio_resgatados"] = []
	var J = UIH.CORREIO
	J.abrir(sim)
	if Correio.nao_lidas(sim) != 1 or not Correio.resgatavel(sim):
		_falha("carta nova não apareceu como não lida e com resgate (fase %s)" % Correio.fase)
	else:
		J.click(sim, J.linha_rect(0).get_center())
		if Correio.nao_lidas(sim) != 0 or not caixa["lido"]:
			_falha("abrir a carta não marcou como lida")
		if str(Correio.carta(Correio.por_id("t1"))["corpo"]) != str(Correio.cfg()["cartas"]["primeira_luz"]["corpo"]):
			_falha("a Primeira Luz não mostra o texto de data/correio.json")
		J.click(sim, J.resgatar_rect().get_center())
		J.click(sim, J.resgatar_rect().get_center())
		if sim.prof["colecao"].count("skin_atlas_alpha") != 1:
			_falha("resgate não pôs a skin uma vez no inventário: %s" % str(sim.prof["colecao"]))
		if pedidos["resgate"] != 1 or Correio.estado(Correio.por_id("t1")) != "resgatada":
			_falha("a carta deixou resgatar de novo")
	J.aberto = false
	sim.supabase.transporte = transporte
	sim.supabase.sessao = sessao
	Correio.mensagens = mensagens
	Correio.fase = fase


# botões e painéis dentro da tela na base 960x600 e em 16:9
static func _na_tela(sim) -> void:
	var sobra_antes: float = E.sobra
	for caso in [[0.0, Rect2(0, 0, 960, 600)], [160.0 / 3.0, Rect2(-160.0 / 3.0, 0, 3200.0 / 3.0, 600)]]:
		E.sobra = caso[0]
		var tela: Rect2 = caso[1]
		var areas := {"perfil": UIH.CABECALHO.perfil_rect(), "correio": UIH.CABECALHO.correio_rect(), "engrenagem": UIH.CABECALHO.gear_rect(), "sair": UIH.CABECALHO.logout_rect(),
			"jogar": UIH.JOGAR.painel_rect(), "treinar": UIH.JOGAR.treinar_rect(), "amigos": UIH.JOGAR.rodape_rect(3), "ficha": UIH.PERSONAGENS.painel_rect(),
			"missoes": UIH.MISSOES.missoes_rect(), "nivel": UIH.MISSOES.nivel_rect(), "passe": UIH.MISSOES.passe_rect(), "grade": UIH.COLECAO.grade_rect(),
			"filtros": UIH.COLECAO.lado_rect(), "oferta": UIH.LOJA.semana_rect(1, 2), "mercado": UIH.LOJA.mercado_rect(3), "vistas": UIH.LOJA.vista_rect(),
			"conjunto": UIH.LOJA.GOLD.conjunto_rect(2, 3), "geral_gold": UIH.LOJA.GOLD.geral_rect(3), "pacote": UIH.LOJA.GOLD.pacote_rect(4, 5), "compra": UIH.COMPRA_GOLD.PAINEL, "pagar": UIH.PAGAR.PAINEL, "carta": UIH.CORREIO.PAINEL}
		for i in range(5):
			areas["aba %d" % i] = UIH.CABECALHO.tab_rect(i)
		for nome in areas:
			if not tela.encloses(areas[nome]):
				_falha("%s sai da tela %s: %s" % [nome, tela.size, areas[nome]])
	E.sobra = sobra_antes
