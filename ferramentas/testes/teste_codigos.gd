extends RefCounted
# Códigos promocionais no jogo: o prêmio só entra quando o servidor confirma, entra uma vez só, a
# queda de rede repete o MESMO pedido e nada no jogo sabe dizer se um código vale.
# As regras do servidor são provadas à parte, num banco de verdade: supabase/testes/testar_codigos.py.

const UIH := preload("res://interface/ui_hub.gd")
const COD := preload("res://nucleo/codigos.gd")
const COL := preload("res://nucleo/colecao.gd")
const PREMIO := {"ouro": 150, "colecao": ["tit_errante"], "mercado": ["aura_brasas"]}

static var _p: Array = []


static func _falha(m: String) -> void:
	_p.append("Códigos: " + m)


static func rodar(sim) -> Array:
	_p = []
	var antes := {"prof": sim.prof, "acc_name": sim.acc_name, "transporte": sim.supabase.transporte,
		"sessao": sim.supabase.sessao, "perfil": sim.supabase.perfil, "state": sim.state, "fila": sim.supabase.fila_path}
	sim.acc_name = "Teste"  # identidade do servidor falso; não é uma conta real
	sim.state = "hub"
	sim.supabase.fila_path = "user://teste_codigos_fila.cfg"
	_sem_validacao_local()
	_so_o_servidor_decide(sim)
	_queda_de_rede(sim)
	_repor(sim)
	_retomar_no_resgate(sim)
	_login_sem_lembrar_resgata(sim)
	_sessao_vencida(sim)
	_item_solto()
	_painel(sim)
	_aba_e_presente(sim)
	sim.supabase._apagar_pendente()
	sim.prof = antes["prof"]
	sim.acc_name = antes["acc_name"]
	sim.state = antes["state"]
	sim.supabase.transporte = antes["transporte"]
	sim.supabase.sessao = antes["sessao"]
	sim.supabase.perfil = antes["perfil"]
	sim.supabase.fila_path = antes["fila"]
	COD.limpar()
	print("   códigos promocionais: ok = ", _p.is_empty())
	return _p


# servidor de mentira: devolve as respostas na ordem e anota o que recebeu
static func _servidor(sim, respostas: Array) -> Array:
	COD.limpar()
	var pedidos: Array = []
	sim.prof = {"gold": 10, "colecao": [], "equip": {}}
	sim.supabase.sessao = {"access_token": "teste", "refresh_token": "r1", "user_id": "teste"}
	sim.supabase.perfil = {"nome": "Teste", "versao": 4}
	sim.supabase.transporte = func(metodo: String, caminho: String, corpo: Dictionary, _aut: bool) -> Dictionary:
		if "codigo" in caminho or "refresh_token" in caminho:
			pedidos.append({"caminho": caminho, "corpo": corpo.duplicate()})
			return respostas.pop_front() if not respostas.is_empty() else {"codigo": 0, "dados": {}}
		if metodo == "PATCH":
			pedidos.append({"caminho": caminho, "corpo": corpo.duplicate(true)})
			return {"codigo": 200, "dados": [{"nome": "Teste", "versao": corpo["versao"]}]}
		return {"codigo": 200, "dados": []}
	return pedidos


static func _certo(entrega := "e1") -> Dictionary:
	return {"codigo": 200, "dados": {"ok": true, "entrega": entrega, "recompensa": PREMIO, "versao": 5}}


# o servidor de mentira responde na hora, então a resposta já está pronta quando a chamada volta
static func _resgatar(sim, texto: String) -> Dictionary:
	var caixa := {}
	(func(): caixa["r"] = await COD.resgatar(sim, texto)).call()
	return caixa.get("r", {"ok": false, "motivo": "não respondeu"})


static func _nada_entrou(sim, caso: String) -> void:
	if int(sim.prof.get("gold", 0)) != 10 or not sim.prof.get("colecao", []).is_empty() or sim.prof.has("inv"):
		_falha("%s mexeu na conta: %s" % [caso, str(sim.prof)])


static func _entrou_uma_vez(sim, caso: String) -> void:
	if int(sim.prof["gold"]) != 160 or sim.prof["colecao"] != ["tit_errante"] or int(sim.prof.get("inv", {}).get("aura_brasas", 0)) != 1:
		_falha("%s não entregou o prêmio uma vez: %s" % [caso, str(sim.prof)])


static func _sem_validacao_local() -> void:
	if FileAccess.file_exists("res://data/codigos_resgate.json"):
		_falha("a lista de códigos continua dentro do jogo")
	if "sha256" in FileAccess.get_file_as_string("res://nucleo/colecao.gd") or "sha256" in FileAccess.get_file_as_string("res://nucleo/codigos.gd"):
		_falha("o jogo ainda confere código por conta própria")
	# a ferramenta de gerar códigos não vai no instalador
	var export_cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	if not "ferramentas/codigos_admin/*" in export_cfg:
		_falha("a ferramenta admin entraria no instalador do jogo")


static func _so_o_servidor_decide(sim) -> void:
	var pedidos := _servidor(sim, [_certo()])
	var r: Dictionary = _resgatar(sim, " abcd-efgh ")
	if not r["ok"] or r["recompensa"] != PREMIO or pedidos[0]["corpo"].get("p_codigo", "") != "abcd-efgh":
		_falha("código confirmado não resgatou: %s" % str(r))
	_entrou_uma_vez(sim, "resgate confirmado")
	var salvo: Array = pedidos.filter(func(x): return "perfis" in x["caminho"])
	if salvo.size() != 1 or not "versao=eq.5" in salvo[0]["caminho"] or int(salvo[0]["corpo"]["progresso"].get("gold", 0)) != 160:
		_falha("depois do resgate a conta não subiu na versão que o servidor devolveu: %s" % str(salvo))
	for caso in [["invalido", 200, {"ok": false, "motivo": "invalido"}], ["ja_seu", 200, {"ok": false, "motivo": "ja_seu"}],
			["bloqueado", 200, {"ok": false, "motivo": "bloqueado", "espera_s": 60}], ["indisponivel", 404, {}],
			["erro", 500, {}], ["erro", 200, []], ["erro", 200, {"ok": true}], ["rede", 0, {}]]:
		_servidor(sim, [{"codigo": caso[1], "dados": caso[2]}])
		r = _resgatar(sim, "QUALQUER")
		if r["ok"] or r["motivo"] != caso[0]:
			_falha("resposta %s virou %s" % [str(caso), str(r)])
		_nada_entrou(sim, str(caso[0]))
	pedidos = _servidor(sim, [_certo()])
	sim.supabase.sessao = {}
	if _resgatar(sim, "QUALQUER")["motivo"] != "sem_sessao_salva" or not pedidos.is_empty():
		_falha("sem sessão online salva devia avisar o motivo real e não pedir nada")
	_nada_entrou(sim, "sem sessão salva")


static func _queda_de_rede(sim) -> void:
	var caiu := {"codigo": 0, "dados": {}}
	var pedidos := _servidor(sim, [caiu, _certo(), _certo("e2")])
	_resgatar(sim, "ABCD")
	_nada_entrou(sim, "queda de rede")
	_resgatar(sim, "ABCD")
	_entrou_uma_vez(sim, "repetição depois da queda")
	_resgatar(sim, "EFGH")
	var ids: Array = pedidos.filter(func(x): return "resgatar_codigo" in x["caminho"]).map(func(x): return x["corpo"]["p_pedido"])
	if ids.size() != 3 or ids[0] != ids[1] or ids[1] == ids[2]:
		_falha("o pedido devia se repetir na queda e mudar no código seguinte: %s" % str(ids))
	if not RegEx.create_from_string("^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$").search(ids[0]):
		_falha("pedido fora do formato uuid: %s" % ids[0])


# o jogo fechou depois de o servidor confirmar: ao entrar no hub o prêmio aparece, uma vez só
static func _repor(sim) -> void:
	var recibo := {"codigo": 200, "dados": [{"entrega": "e9", "recompensa": PREMIO}]}
	_servidor(sim, [recibo, recibo.duplicate(true)])
	COD.repor(sim)
	COD.repor(sim)
	_entrou_uma_vez(sim, "reposição ao entrar")


# entrou pelo "Lembrar de mim" sem sessão aberta: o resgate retoma a conta online
# pelo código de renovação guardado e resgata, sem servidor dedicado e sem pedir senha
static func _retomar_no_resgate(sim) -> void:
	var pedidos := _servidor(sim, [_certo()])
	var caminho_antes: String = sim.supabase.sessao_path
	sim.acc_name = "Teste"
	sim.supabase.sessao_path = "user://teste_codigos_sessao.cfg"
	sim.supabase.lembrar_sessao("Teste")
	sim.supabase.sessao = {}
	sim.supabase.perfil = {}
	sim.supabase.transporte = func(metodo: String, caminho: String, corpo: Dictionary, _aut: bool) -> Dictionary:
		pedidos.append({"caminho": caminho, "corpo": corpo.duplicate(true)})
		if "refresh_token" in caminho:
			return {"codigo": 200, "dados": {"access_token": "novo", "refresh_token": "r2", "user": {"id": "teste"}}}
		if "resgatar_codigo" in caminho:
			return _certo()
		if metodo == "PATCH":
			return {"codigo": 200, "dados": [{"nome": "Teste", "versao": corpo["versao"]}]}
		return {"codigo": 200, "dados": [{"nome": "Teste", "versao": 4, "progresso": {}}]}
	var r: Dictionary = _resgatar(sim, "ABCD")
	if not r["ok"] or not sim.supabase.logado_online():
		_falha("resgate sem sessão aberta devia retomar a conta online: %s" % str(r))
	_entrou_uma_vez(sim, "resgate retomando sessão")
	sim.supabase.esquecer_sessao()
	sim.supabase.sessao_path = caminho_antes
	sim.acc_name = "Teste"


# o login do Supabase vence em uma hora: renova e tenta de novo, sem pedir para o jogador entrar outra vez
static func _sessao_vencida(sim) -> void:
	var pedidos := _servidor(sim, [{"codigo": 401, "dados": {}},
		{"codigo": 200, "dados": {"access_token": "novo", "refresh_token": "r2", "user": {"id": "teste"}}}, _certo()])
	if not _resgatar(sim, "ABCD")["ok"] or str(sim.supabase.sessao["access_token"]) != "novo":
		_falha("sessão vencida não renovou: %s" % str(pedidos))
	_servidor(sim, [{"codigo": 401, "dados": {}}, {"codigo": 400, "dados": {}}])
	if _resgatar(sim, "ABCD")["motivo"] != "sessao":
		_falha("sessão que não renova devia pedir novo login")


# um item solto do pacote beta (sem o pacote inteiro) conta como desbloqueado na Coleção
static func _item_solto() -> void:
	for it in COL.itens_beta() + COL.itens_alpha():
		var p := {"gold": 0, "colecao": [], "equip": {}}
		COD.aplicar(p, "e1", {"colecao": [it["id"]]})
		var tem: Array = []
		for cat in ["titulos", "molduras", "adornos", "skins"]:
			tem.append_array(COL.itens(p, cat, "Alguem", {}, "").filter(func(x): return x["tem"] and x["id"] in COL.ids_beta() + COL.ids_alpha()))
		if tem.size() != 1 or tem[0]["id"] != it["id"]:
			_falha("%s veio por código e a Coleção mostra %s" % [it["id"], str(tem.map(func(x): return x["id"]))])


static func _painel(sim) -> void:
	var P = UIH.CODIGO
	var r := Rect2(500, 108, 420, 220)
	for x in [P.campo_rect(r), P.botao_rect(r)]:
		if not r.encloses(x):
			_falha("peça do painel sai do retângulo: %s" % str(x))
	_servidor(sim, [_certo()])
	UIH.CAMPOS.de(sim, "codigo").text = "ABCD"
	if not P.click(sim, r, P.botao_rect(r).get_center()) or not P.retorno.get("ok", false):
		_falha("o botão Resgatar não resgatou")
	if UIH.CAMPOS.texto(sim, "codigo") != "":
		_falha("o campo devia limpar depois do sucesso")
	if P.premios(PREMIO).map(func(x): return x["nome"]) != ["150 de Prata", "Errante da Arena", "Aura de Brasas"]:
		_falha("o painel não mostra o prêmio de verdade: %s" % str(P.premios(PREMIO)))
	# com o correio aberto por cima, o campo do código some (antes o texto dele vazava na janela)
	UIH.CAMPOS.mostrar(sim, "codigo", P.campo_rect(r))
	UIH.CAMPOS.cobrir()
	var estado: String = sim.state
	sim.state = "hub"
	UIH.CAMPOS.sincronizar(sim)
	sim.state = estado
	if UIH.CAMPOS.de(sim, "codigo").visible:
		_falha("o campo do código aparece por cima da janela aberta")
	if P.click(sim, r, Vector2(5, 5)):
		_falha("o painel engoliu clique de fora")
	for motivo in ["invalido", "ja_seu", "bloqueado", "indisponivel", "erro", "rede", "sem_conta", "sem_sessao_salva", "sessao_vencida", "conta_diferente", "sessao"]:
		if P.mensagem({"ok": false, "motivo": motivo, "ate": 0}).begins_with("codigo."):
			_falha("motivo %s sem texto" % motivo)


# a aba Resgatar código existe no grupo do Perfil, o destino navega e o presente de skin
# existente mostra nome e recado do adm sem duplicar quem já tem
static func _aba_e_presente(sim) -> void:
	var ids: Array = UIH.PERFIL.opcoes().map(func(o): return o[0])
	if ids != ["perfil", "conquistas", "codigo", "config"]:
		_falha("subabas do Perfil sem a de código: %s" % str(ids))
	var nav = load("res://nucleo/navegacao_hub.gd").new()
	if not nav.selecionar_destino("codigo") or nav.aba_atual() != "codigo":
		_falha("destino codigo não navega")
	var r: Rect2 = UIH.ABA_CODIGO.painel_rect()
	if not UIH.E.area().encloses(r):
		_falha("painel da aba sai da área do hub: %s" % str(r))
	for sk in COL.itens_skins_avulsas():
		var nomes: Array = UIH.CODIGO.premios({"colecao": [sk["id"]]}).map(func(x): return x["nome"])
		if nomes != [sk["nome"]]:
			_falha("skin %s não aparece no prêmio: %s" % [sk["id"], str(nomes)])
	var p := {"gold": 0, "colecao": ["skin_solenne_fenix"], "equip": {}}
	COD.aplicar(p, "presente1", {"colecao": ["skin_solenne_fenix", "skin_aurelia_lunar"],
		"mensagem": "Presente do adm!"})
	if p["colecao"] != ["skin_solenne_fenix", "skin_aurelia_lunar"]:
		_falha("presente duplicou ou não entregou skin: %s" % str(p["colecao"]))
	if UIH.CODIGO.mensagem_presente({"mensagem": " Presente do adm! "}) != "Presente do adm!":
		_falha("recado do adm não aparece no sucesso")
	if UIH.CODIGO.mensagem_presente({}) == "" or UIH.CODIGO.mensagem_presente({}).begins_with("codigo."):
		_falha("sem recado do lote devia mostrar o recado padrão")
	var adm = load("res://nucleo/admin_console.gd")
	var resp: Dictionary = adm.executar("presente", "Saint", {"gold": 0}, {"online": true})
	if not resp["ok"] or not "\n".join(resp["linhas"]).contains("skin_solenne_fenix"):
		_falha("comando presente não lista as skins: %s" % str(resp))
	if adm.executar("presente", "Jogador", {"gold": 0}, {"online": true})["ok"]:
		_falha("jogador comum não pode usar o comando presente")


# login com e-mail e senha sem "Lembrar de mim": token atual resgata, nada gravado
static func _login_sem_lembrar_resgata(sim) -> void:
	var pedidos := _servidor(sim, [_certo()])
	sim.acc_name = "Teste"
	sim.supabase.sessao = {"access_token": "atual", "refresh_token": "r-atual", "user_id": "teste"}
	sim.supabase.perfil = {"nome": "Teste", "versao": 4}
	var caminho_antes: String = sim.supabase.sessao_path
	sim.supabase.sessao_path = "user://teste_codigos_sem_lembrar.cfg"
	sim.supabase.esquecer_sessao()
	var caixa := {}
	(func(): caixa["r"] = await sim.supabase.ao_entrar_conta("Teste")).call()
	if not sim.supabase.logado_online() or FileAccess.file_exists(sim.supabase.sessao_path):
		_falha("sem Lembrar de mim devia manter token atual sem gravar sessão")
	var r: Dictionary = _resgatar(sim, "ABCD")
	if not r["ok"]:
		_falha("login sem Lembrar de mim não resgatou com token atual: %s" % str(r))
	_entrou_uma_vez(sim, "login sem lembrar")
	sim.supabase.sessao_path = caminho_antes
	sim.acc_name = "Teste"  # os testes seguintes rodam com a mesma identidade falsa
