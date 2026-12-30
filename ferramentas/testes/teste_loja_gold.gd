extends RefCounted
# Loja de Gold no jogo: saldo e preço vêm do servidor, a compra entra uma vez só, a queda de rede repete
# o MESMO pedido e o saldo de Gold nunca vai para o progresso que o jogo grava.
# As regras do servidor são provadas à parte, num banco de verdade: supabase/testes/testar_loja_gold.py.

const UIH := preload("res://interface/ui_hub.gd")
const GOLD := preload("res://nucleo/loja_gold.gd")
const COD := preload("res://nucleo/codigos.gd")
const COL := preload("res://nucleo/colecao.gd")
const TX := preload("res://interface/hub/textos.gd")
const IDIOMA := preload("res://interface/idioma.gd")
const CAIU := {"codigo": 0, "dados": {}}

static var _p: Array = []
static var _vende := false       # o servidor de mentira diz se a venda está ligada


static func _falha(m: String) -> void:
	_p.append("Loja de Gold: " + m)


static func rodar(sim) -> Array:
	_p = []
	var antes := {"prof": sim.prof, "acc_name": sim.acc_name, "state": sim.state, "transporte": sim.supabase.transporte,
		"sessao": sim.supabase.sessao, "perfil": sim.supabase.perfil, "fila": sim.supabase.fila_path}
	sim.acc_name = ""       # sem conta local: o teste não grava nada no disco
	sim.state = "hub"
	sim.supabase.fila_path = "user://teste_loja_gold_fila.cfg"
	_catalogo()
	_moldura_prata()
	var vitrine: Array = GOLD.cfg()["conjuntos"]
	GOLD.cfg()["conjuntos"] = JSON.parse_string(FileAccess.get_file_as_string("res://supabase/testes/conjuntos_teste.json"))["conjuntos"]
	_auras(sim)
	_compra(sim)
	_queda_de_rede(sim)
	_recusas(sim)
	_repor(sim)
	_tela(sim)
	_pagamento(sim)
	sim.supabase._apagar_pendente()
	for campo in ["prof", "acc_name", "state"]:
		sim.set(campo, antes[campo])
	for campo in ["transporte", "sessao", "perfil"]:
		sim.supabase.set(campo, antes[campo])
	sim.supabase.fila_path = antes["fila"]
	GOLD.cfg()["conjuntos"] = vitrine
	GOLD.limpar()
	COD.limpar()
	UIH.LOJA.secao = "prata"
	print("   loja de Gold: ok = ", _p.is_empty())
	return _p


static func _conj() -> Dictionary:
	return GOLD.cfg()["conjuntos"][0]


# servidor de mentira: "ver" responde sempre com o saldo dado; "comprar" segue a lista de respostas
static func _servidor(sim, saldo: int, compras: Array, recibos := []) -> Array:
	GOLD.limpar()
	COD.limpar()
	UIH.COMPRA_GOLD.fechar()
	UIH.PAGAR.fechar()
	var pedidos: Array = []
	sim.prof = {"gold": 10, "colecao": [], "equip": {}}
	sim.supabase.sessao = {"access_token": "teste", "refresh_token": "r1", "user_id": "teste"}
	sim.supabase.perfil = {"nome": "Teste", "versao": 4}
	var vitrine: Array = GOLD.cfg()["conjuntos"].map(func(c): return {"id": c["id"], "preco": int(c["preco"]), "recompensa": c["recompensa"]})
	sim.supabase.transporte = func(metodo: String, caminho: String, corpo: Dictionary, _aut: bool) -> Dictionary:
		pedidos.append({"caminho": caminho, "corpo": corpo.duplicate(true)})
		if "loja_gold_ver" in caminho:
			return {"codigo": 200, "dados": {"saldo": saldo, "vende_gold": _vende, "pacotes": GOLD.cfg()["pacotes"],
				"conjuntos": vitrine, "entregas": recibos.duplicate(true)}}
		if "v1/pagamento" in caminho or "loja_gold_comprar" in caminho:
			return compras.pop_front() if not compras.is_empty() else CAIU
		if metodo == "PATCH":
			return {"codigo": 200, "dados": [{"nome": "Teste", "versao": corpo["versao"]}]}
		return {"codigo": 200, "dados": []}
	GOLD.carregar(sim)
	return pedidos


static func _certo(entrega := "g1", saldo := 350) -> Dictionary:
	return {"codigo": 200, "dados": {"ok": true, "entrega": entrega, "recompensa": _conj()["recompensa"], "saldo": saldo, "versao": 5}}


# o servidor de mentira responde na hora, então a resposta já está pronta quando a chamada volta
static func _comprar(sim) -> Dictionary:
	var caixa := {}
	(func(): caixa["r"] = await GOLD.comprar(sim, _conj())).call()
	return caixa.get("r", {"ok": false, "motivo": "não respondeu"})


static func _compras(pedidos: Array) -> Array:
	return pedidos.filter(func(x): return "loja_gold_comprar" in x["caminho"]).map(func(x): return x["corpo"])


# todo item existe, nada de item prometido como "nunca vendido", e os textos têm inglês
static func _catalogo() -> void:
	var reservados: Array = COL.ids_beta() + COL.ids_alpha()
	for c in GOLD.cfg()["conjuntos"]:
		if not c["recompensa"].get("mercado", []).is_empty():
			_falha("%s vende por Gold item simples do Mercado" % c["id"])
		for id in c["recompensa"].get("colecao", []):
			if str(id).begins_with("ico_") or str(c["arte"]).begins_with("ico_"):
				_falha("%s usa arte de carta (%s)" % [c["id"], id])
			if COL.item(id).is_empty() and COL.item_exclusivo(id).is_empty():
				_falha("%s: %s não existe na Coleção" % [c["id"], id])
			if id in reservados:
				_falha("%s vende %s, que é só de Alpha ou Beta" % [c["id"], id])
		if not IDIOMA.tem_traducao(c["nome"]):
			_falha("%s sem inglês" % c["nome"])
	if UIH.D.milhar(1234567) != "1.234.567" or UIH.D.milhar(-250) != "-250" or UIH.D.reais(1990) != "R$ 19,90":
		_falha("número ou preço em reais mal escrito")


# auras saíram da loja: ninguém compra mais, e quem já tem continua podendo equipar
static func _auras(sim) -> void:
	var CID = UIH.UICITY
	if CID.a_venda(sim).any(func(it): return it["tipo"] == "aura"):
		_falha("ainda tem aura à venda")
	var aura: Dictionary = CID.item(sim, "aura_brasas")
	sim.prof = {"gold": 9999, "colecao": [], "equip": {}}
	if CID.comprar_ou_equipar(sim, aura)["ok"] or int(sim.prof["gold"]) != 9999:
		_falha("aura fora da loja foi comprada")
	sim.prof = {"gold": 0, "colecao": [], "owned": ["aura_brasas"], "equip": {}}
	if not CID.comprar_ou_equipar(sim, aura)["ok"] or sim.prof["equip"].get("aura", "") != "aura_brasas":
		_falha("quem já tem a aura não consegue mais equipar")


# moldura por Prata: cobra uma vez, vai para a Coleção e não vende as que são de Gold
static func _moldura_prata() -> void:
	var p := {"gold": 1200, "colecao": [], "equip": {}}
	if not COL.comprar_moldura(p, "moldura_pedra_viva")["ok"] or p["gold"] != 200 or p["colecao"] != ["moldura_pedra_viva"]:
		_falha("Pedra Viva não saiu por 1.000 de Prata: %s" % str(p))
	if COL.comprar_moldura(p, "moldura_pedra_viva")["ok"] or COL.comprar_moldura({"gold": 999, "colecao": []}, "moldura_pedra_viva")["ok"]:
		_falha("moldura vendida duas vezes ou sem saldo")
	for c in GOLD.cfg()["conjuntos"]:
		for id in c["recompensa"].get("colecao", []):
			if COL.comprar_moldura({"gold": 99999, "colecao": []}, id)["ok"]:
				_falha("%s é de Gold e saiu por Prata" % id)


static func _compra(sim) -> void:
	var pedidos := _servidor(sim, 600, [_certo()])
	if GOLD.estado != "ok" or GOLD.saldo != 600:
		_falha("o saldo do servidor não apareceu: %s %d" % [GOLD.estado, GOLD.saldo])
	var r := _comprar(sim)
	if not r["ok"] or GOLD.saldo != 350 or not GOLD.possui(sim.prof, _conj()):
		_falha("compra confirmada não entrou: %s" % str(r))
	if int(sim.prof["gold"]) != 10:
		_falha("comprar com Gold mexeu na Prata")
	var c: Dictionary = _compras(pedidos)[0]
	if c["p_conjunto"] != _conj()["id"] or int(c["p_preco"]) != int(_conj()["preco"]):
		_falha("o pedido saiu errado: %s" % str(c))
	for x in pedidos:
		if "perfis" in x["caminho"] and ("gold_carteira" in str(x["corpo"]) or "saldo" in str(x["corpo"])):
			_falha("o saldo de Gold foi junto com o progresso")
	# o jogo dizer que tem saldo não basta: sem o sim do servidor nada entra
	_servidor(sim, 0, [{"codigo": 200, "dados": {"ok": false, "motivo": "sem_saldo"}}])
	GOLD.saldo = 99999
	r = _comprar(sim)
	if r["ok"] or r["motivo"] != "sem_saldo" or GOLD.saldo != 0 or not sim.prof["colecao"].is_empty():
		_falha("saldo inventado no jogo comprou: %s" % str(r))


static func _queda_de_rede(sim) -> void:
	var pedidos := _servidor(sim, 600, [CAIU, {"codigo": 500, "dados": {}}, _certo(), _certo("g2", 100)])
	for motivo in ["rede", "erro"]:
		var r := _comprar(sim)
		if r["ok"] or r["motivo"] != motivo or not sim.prof["colecao"].is_empty():
			_falha("falha %s entregou ou avisou errado: %s" % [motivo, str(r)])
	_comprar(sim)
	_comprar(sim)
	var ids: Array = _compras(pedidos).map(func(x): return x["p_pedido"])
	if ids.size() != 4 or ids[0] != ids[1] or ids[1] != ids[2] or ids[2] == ids[3]:
		_falha("o pedido devia se repetir até a resposta e mudar depois: %s" % str(ids))


static func _recusas(sim) -> void:
	for caso in [["preco_mudou", 200, {"ok": false, "motivo": "preco_mudou"}], ["ja_tem", 200, {"ok": false, "motivo": "ja_tem"}],
			["fora_da_loja", 200, {"ok": false, "motivo": "fora_da_loja"}], ["indisponivel", 404, {}], ["sessao", 403, {}],
			["erro", 200, []], ["erro", 200, {"ok": true}]]:
		_servidor(sim, 600, [{"codigo": caso[1], "dados": caso[2]}])
		var r := _comprar(sim)
		if r["ok"] or r["motivo"] != caso[0] or not sim.prof["colecao"].is_empty() or GOLD.ocupado:
			_falha("resposta %s virou %s" % [str(caso), str(r)])
		if TX.t("loja.gold.erros." + str(r["motivo"])).begins_with("loja."):
			_falha("motivo %s sem texto" % r["motivo"])
	var pedidos := _servidor(sim, 600, [_certo()])
	sim.supabase.sessao = {}
	if _comprar(sim)["motivo"] != "sem_conta" or not _compras(pedidos).is_empty():
		_falha("sem conta online devia avisar e não pedir nada")
	GOLD.carregar(sim)
	if GOLD.estado != "sem_conta" or GOLD.saldo != 0:
		_falha("sair da conta devia esconder o saldo")


# comprou em outro PC (ou o jogo fechou na hora): ao entrar os itens aparecem, uma vez só
static func _repor(sim) -> void:
	_servidor(sim, 100, [], [{"entrega": "g9", "conjunto": _conj()["id"], "recompensa": _conj()["recompensa"]}])
	GOLD.carregar(sim)
	if sim.prof["colecao"] != _conj()["recompensa"]["colecao"] or int(sim.prof["inv"].get("nome_rubi", 0)) != 1:
		_falha("o conjunto comprado não voltou uma vez só: %s" % str(sim.prof))


# clicar no preço só abre a confirmação; cobrar exige o botão Comprar; pacote em dinheiro não clica
static func _tela(sim) -> void:
	var L = UIH.LOJA
	var J = UIH.COMPRA_GOLD
	var pedidos := _servidor(sim, 600, [_certo()])
	UIH.set_tab(sim, "loja")
	L.secao = "prata"
	L.click(sim, L.C.subaba_rect(1, L.opcoes()).get_center())
	if L.secao != "gold":
		_falha("a seção Gold não abriu")
	L.click(sim, L.C.subaba_rect(2, L.opcoes()).get_center())
	if L.secao != "comprar_gold":
		_falha("a aba Comprar Gold não abriu")
	var n: int = GOLD.pacotes().size()
	for i in range(n):
		L.click(sim, L.GOLD.botao_rect(L.GOLD.pacote_rect(i, n)).get_center())
	if J.aberto():
		_falha("pacote pago com dinheiro clicou antes da hora")
	L.click(sim, L.C.subaba_rect(1, L.opcoes()).get_center())
	var filtros: Array = L.GOLD.filtros()
	if filtros.size() > 1:
		L.click(sim, L.GOLD.filtro_rect(1, filtros.size()).get_center())
		L.click(sim, L.GOLD.geral_rect(0).get_center())
		if J.aberto() or not _compras(pedidos).is_empty():
			_falha("ver a arte da skin abriu compra ou cobrou")
		if not UIH.voltar(sim) or L.GOLD.filtro != filtros[1]:
			_falha("voltar da arte deve preservar o filtro")
		L.click(sim, L.GOLD.filtro_rect(0, filtros.size()).get_center())
	var bt: Vector2 = L.GOLD.botao_rect(L.GOLD.conjunto_rect(0, GOLD.conjuntos().size())).get_center()
	L.click(sim, bt)
	if not J.aberto() or not _compras(pedidos).is_empty():
		_falha("o preço devia abrir a confirmação sem cobrar")
	J.click(sim, J.botao_rect(0).get_center())
	if J.aberto() or not _compras(pedidos).is_empty():
		_falha("Cancelar não fechou ou cobrou")
	L.click(sim, bt)
	J.click(sim, J.botao_rect(1).get_center())
	if J.aberto() or _compras(pedidos).size() != 1 or GOLD.saldo != 350:
		_falha("Comprar não fechou a compra")
	L.click(sim, bt)
	if J.aberto():
		_falha("conjunto que a conta já tem abriu a compra de novo")
	_servidor(sim, 0, [])
	L.click(sim, bt)
	if J.aberto():
		_falha("sem saldo a confirmação abriu")


# Pagamento: nasce desligado, precisa das duas chaves, da idade, e abrir a página não credita nada
static func _pagamento(sim) -> void:
	var P = UIH.PAGAR
	var LG = UIH.LOJA.GOLD
	var PG = P.PAGAMENTO
	if JSON.parse_string(FileAccess.get_file_as_string(PG.ARQ))["ligado"] != false:
		_falha("o pagamento foi para o repositório ligado")
	var navegador: Callable = P._navegador
	var abertos: Array = []
	P._navegador = func(link): abertos.append(link)
	var cfg: Dictionary = PG.cfg()
	var bt: Vector2 = LG.botao_rect(LG.pacote_rect(0, 5)).get_center()
	for chaves in [[false, false], [false, true], [true, false]]:
		cfg["ligado"] = chaves[0]
		_vende = chaves[1]
		_servidor(sim, 0, [])
		LG.click(sim, bt)
		if P.aberto() or PG.pedir(sim, "gold_250", true)["motivo"] != "fechada":
			_falha("pagamento abriu com as chaves %s" % str(chaves))
	cfg["ligado"] = true
	_vende = true
	var link := "https://www.sandbox.paypal.com/checkoutnow?token=1"
	var certo := {"codigo": 200, "dados": {"ok": true, "link": link, "gold": 250, "centavos": 490}}
	var falso := {"codigo": 200, "dados": {"ok": true, "link": "https://www.paypal.com.exemplo.com/", "gold": 250, "centavos": 490}}
	var pedidos := _servidor(sim, 0, [falso, certo])
	LG.click(sim, bt)
	P.click(sim, P.botao_rect(1).get_center())
	if not P.aberto() or pedidos.any(func(x): return "v1/pagamento" in x["caminho"]):
		_falha("pediu a cobrança sem confirmar a idade")
	P.click(sim, P.marcar_rect().get_center())
	P.click(sim, P.botao_rect(1).get_center())
	if P.erro != "erro" or not abertos.is_empty():
		_falha("link de fora da lista foi aceito")
	P.click(sim, P.botao_rect(1).get_center())
	var corpo: Dictionary = pedidos.filter(func(x): return "v1/pagamento" in x["caminho"])[-1]["corpo"]
	if P.fase != "pagar" or abertos != [link] or GOLD.saldo != 0 or corpo != {"meio": "paypal", "pacote": "gold_250", "maior_ou_responsavel": true}:
		_falha("a cobrança não abriu certo: %s %s %s" % [P.fase, str(abertos), str(corpo)])
	P._conferir(sim)
	if not P.aberto():
		_falha("a janela fechou antes de o Gold chegar")
	P._saldo_antes = -250     # o servidor já mostra o Gold do pacote
	P._conferir(sim)
	if P.aberto():
		_falha("o Gold chegou e a janela não fechou")
	for motivo in ["fechada", "muitos", "provedor", "rede", "sessao", "erro"]:
		if TX.t("loja.pagamento.erros." + motivo).begins_with("loja."):
			_falha("motivo %s do pagamento sem texto" % motivo)
	cfg["ligado"] = false
	_vende = false
	P._navegador = navegador
