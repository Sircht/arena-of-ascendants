extends RefCounted
# Coleção, Loja rotativa e ouro por partida (nucleo/colecao.gd), sem tela:
# rotação diária e semanal (determinística, sem repetir), raridade e preço, compra com e sem
# saldo, compra repetida, persistência numa conta de teste, equipar pela Coleção, título comprado
# na lista de títulos, cálculo do ouro (vitória, derrota, abates, assistências, tempo, tetos,
# anti-farm), pagamento único da mesma partida e o pacote beta tester (fora da loja e da
# rotação, concessão por fase beta, código de resgate, equipar e tirar, validação de rede).
# Devolve a lista de problemas.

const COL := preload("res://nucleo/colecao.gd")
const PRG := preload("res://nucleo/progress.gd")
const ACC := preload("res://nucleo/accounts.gd")
const ARQ := "user://teste_colecao_contas.cfg"


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Coleção/Loja: " + s)
	COL.recarregar()

	# 1) rotação: mesma data = mesma vitrine; sem itens repetidos; raridades certas; muda com o dia
	var a := COL.loja("2026-12-14")
	var b := COL.loja("2026-12-14")
	if a["diaria"] != b["diaria"] or a["semanal"] != b["semanal"]:
		falha.call("a mesma data deu vitrines diferentes")
	var todos: Array = a["diaria"] + a["semanal"]
	for id in todos:
		if todos.count(id) > 1:
			falha.call("item repetido na mesma vitrine: " + str(id))
	if a["diaria"].size() != 4 or a["semanal"].size() != 2:
		falha.call("vitrine com tamanho errado: %d diária, %d semanal" % [a["diaria"].size(), a["semanal"].size()])
	for id in a["diaria"]:
		if not str(COL.item(id)["raridade"]) in ["comum", "raro"]:
			falha.call("diária com raridade fora de comum/raro: " + str(id))
	for id in a["semanal"]:
		if not str(COL.item(id)["raridade"]) in ["epico", "lendario"]:
			falha.call("semanal com raridade fora de épico/lendário: " + str(id))
	var dias_diferentes := 0
	for d in ["2026-12-15", "2026-12-16", "2026-12-17"]:
		if COL.loja(d)["diaria"] != a["diaria"]:
			dias_diferentes += 1
	if dias_diferentes < 2:
		falha.call("a vitrine do dia quase não muda entre dias")
	# semana: segunda 14/12 a domingo 20/12 iguais; segunda 21/12 nova
	if COL.loja("2026-12-20")["semanal"] != a["semanal"]:
		falha.call("a vitrine semanal mudou dentro da mesma semana")
	if COL.semana_de("2026-12-21") != COL.semana_de("2026-12-14") + 1 or COL.semana_de("2026-12-20") != COL.semana_de("2026-12-14"):
		falha.call("semana não começa na segunda-feira")
	print("   loja 14/12: diária %s, semanal %s" % [str(a["diaria"]), str(a["semanal"])])

	# 2) preço por raridade e vitrine só com título e imagem
	for it in COL.catalogo():
		if int(it["preco"]) != int(COL.raridade(str(it["raridade"]))["preco"]):
			falha.call("preço de %s não bate com a raridade" % it["id"])
		if not it["tipo"] in ["titulo", "icone"]:
			falha.call("item de tipo inesperado na loja: " + str(it["id"]))

	# 3) compra: sem saldo bloqueia, com saldo debita, repetida não cobra, fora da vitrine não vende
	var p := {"gold": 0, "equip": {}}
	var alvo := str(a["diaria"][0])
	var preco := int(COL.item(alvo)["preco"])
	var r := COL.comprar(p, alvo, "2026-12-14")
	if r["ok"] or int(p["gold"]) != 0 or not "insuficiente" in str(r["msg"]):
		falha.call("comprou sem saldo ou sem mensagem clara (%s)" % str(r))
	p["gold"] = preco + 50
	r = COL.comprar(p, alvo, "2026-12-14")
	if not r["ok"] or int(p["gold"]) != 50 or not COL.possui(p, alvo):
		falha.call("compra com saldo não debitou/desbloqueou (%s, saldo %d)" % [str(r), int(p["gold"])])
	p["gold"] = 10000
	r = COL.comprar(p, alvo, "2026-12-14")
	if r["ok"] or int(p["gold"]) != 10000:
		falha.call("compra repetida cobrou de novo")
	var fora := ""
	for it in COL.catalogo():
		if not it["id"] in todos:
			fora = it["id"]
			break
	if COL.comprar(p, fora, "2026-12-14")["ok"]:
		falha.call("vendeu item que não está na vitrine")

	# 4) persistência numa conta de teste + equipar pela Coleção
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var acc = ACC.new(ARQ)
	acc.register("ColecaoT", "senha12345", "senha12345")
	var pr: Dictionary = acc.get_profile("ColecaoT")
	pr["gold"] = 5000
	var titulo_loja := ""
	var icone_loja := ""
	for id in todos:
		if COL.comprar(pr, id, "2026-12-14")["ok"]:
			if COL.item(id)["tipo"] == "titulo" and titulo_loja == "":
				titulo_loja = str(COL.item(id)["nome"])
			if COL.item(id)["tipo"] == "icone" and icone_loja == "":
				icone_loja = id
	var icones := COL.itens(pr, "icones", "ColecaoT", {}, "")
	var it_ic: Dictionary = icones.filter(func(x): return x["id"] == icone_loja)[0] if icone_loja != "" else {}
	if not it_ic.is_empty():
		COL.equipar(pr, "icones", it_ic, "")
	var em: Dictionary = COL.itens(pr, "emotes", "ColecaoT", {}, "")[0]
	COL.equipar(pr, "emotes", em, "")
	acc.save_profile("ColecaoT", pr)
	var acc2 = ACC.new(ARQ)
	var pr2: Dictionary = acc2.get_profile("ColecaoT")
	if int(pr2.get("gold", 0)) != int(pr["gold"]):
		falha.call("saldo não ficou guardado (%d != %d)" % [int(pr2.get("gold", 0)), int(pr["gold"])])
	for id in todos:
		if COL.possui(pr, id) and not COL.possui(pr2, id):
			falha.call("compra %s sumiu ao recarregar a conta" % id)
	if icone_loja != "" and COL.visual(pr2)["icone"] != icone_loja:
		falha.call("imagem de perfil equipada não ficou guardada")
	if COL.visual(pr2)["emote"] != str(em["id"]):
		falha.call("emote equipado não ficou guardado")
	if titulo_loja != "":
		if not titulo_loja in PRG.titles(pr2, "ColecaoT", {}):
			falha.call("título comprado não entrou na lista de títulos")
		var tits := COL.itens(pr2, "titulos", "ColecaoT", {}, "")
		var t_it: Array = tits.filter(func(x): return x["nome"] == titulo_loja)
		if t_it.size() != 1:
			falha.call("título comprado aparece %d vezes na Coleção" % t_it.size())
		else:
			var eqt := COL.equipar(pr2, "titulos", t_it[0], "")
			if str(eqt.get("titulo", "")) != titulo_loja:
				falha.call("equipar título comprado não devolveu o título")
	var bloqueado: Array = COL.itens(pr2, "icones", "ColecaoT", {}, "").filter(func(x): return not x["tem"])
	if not bloqueado.is_empty() and COL.equipar(pr2, "icones", bloqueado[0], "")["ok"]:
		falha.call("equipou imagem bloqueada")
	if COL.itens(pr2, "skins", "ColecaoT", {}, "").size() != 3:
		falha.call("skins deveria ter Atlas Alpha, Atlas Beta e Valeron Alpha bloqueados para quem não é alpha/beta")
	var molduras_t := COL.itens(pr2, "molduras", "ColecaoT", {}, "")
	if molduras_t.size() != 1 or molduras_t[0]["tem"]:
		falha.call("molduras deveria ter só a moldura beta, bloqueada para quem não é beta")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))

	# 5) ouro por partida: vitória, derrota, abates, assistências, tempo e tetos
	var base := {"win": false, "left": false, "k": 0, "a": 0, "dur": 300, "dmg": 500, "rank": 4}
	var perda: int = COL.ouro_partida(base, {}, "2026-12-14")["total"]
	var vit: Dictionary = base.duplicate()
	vit["win"] = true
	vit["rank"] = 1
	var ganho: int = COL.ouro_partida(vit, {}, "2026-12-14")["total"]
	if ganho - perda != 40:
		falha.call("vitória deveria valer +40 (deu %d)" % (ganho - perda))
	var k3: Dictionary = base.duplicate()
	k3["k"] = 3
	k3["a"] = 2
	if int(COL.ouro_partida(k3, {}, "2026-12-14")["total"]) - perda != 3 * 4 + 2 * 2:
		falha.call("abates/assistências com valor errado")
	var curta: Dictionary = base.duplicate()
	curta["dur"] = 75
	var c_det := COL.ouro_partida(curta, {}, "2026-12-14")
	if int(c_det["total"]) >= perda:
		falha.call("partida curta pagou igual a uma inteira")
	var monstro := {"win": true, "left": false, "k": 99, "a": 99, "dur": 3600, "dmg": 99999, "rank": 1}
	if int(COL.ouro_partida(monstro, {}, "2026-12-14")["total"]) != int(COL.cfg()["ouro_partida"]["teto_partida"]):
		falha.call("teto por partida não segurou")
	var afk := {"win": false, "left": false, "k": 0, "a": 0, "dur": 300, "dmg": 0, "rank": 4}
	if int(COL.ouro_partida(afk, {}, "2026-12-14")["total"]) != 0:
		falha.call("AFK recebeu ouro")
	var desist: Dictionary = vit.duplicate()
	desist["left"] = true
	if int(COL.ouro_partida(desist, {}, "2026-12-14")["total"]) != 0:
		falha.call("desistência recebeu ouro")
	if int(COL.ouro_partida({"win": true, "k": 5, "a": 2, "dur": 20, "dmg": 100, "rank": 1}, {}, "2026-12-14")["total"]) != 0:
		falha.call("partida de 20 s pagou ouro")
	# rendimento decrescente no dia
	var cansado := {"ouro_dia": {"data": "2026-12-14", "n": 15}}
	var exausto := {"ouro_dia": {"data": "2026-12-14", "n": 40}}
	var g_normal: int = COL.ouro_partida(vit, {}, "2026-12-14")["total"]
	var g_cansado: int = COL.ouro_partida(vit, cansado, "2026-12-14")["total"]
	var g_exausto: int = COL.ouro_partida(vit, exausto, "2026-12-14")["total"]
	if not (g_cansado < g_normal and g_exausto < g_cansado):
		falha.call("rendimento decrescente não caiu (%d, %d, %d)" % [g_normal, g_cansado, g_exausto])
	if int(COL.ouro_partida(vit, {"ouro_dia": {"data": "2026-12-13", "n": 99}}, "2026-12-14")["total"]) != g_normal:
		falha.call("o limite do dia não zerou no dia seguinte")

	# 6) pagamento único: mesma id_partida não paga de novo
	var conta := {"gold": 100}
	var rec: Dictionary = vit.duplicate()
	rec["id_partida"] = "teste-123"
	var p1 := COL.pagar_partida(conta, rec, "2026-12-14")
	var depois1 := int(conta["gold"])
	var p2 := COL.pagar_partida(conta, rec, "2026-12-14")
	if int(p1["total"]) <= 0 or depois1 != 100 + int(p1["total"]):
		falha.call("primeiro pagamento errado")
	if int(p2["total"]) != 0 or int(conta["gold"]) != depois1:
		falha.call("a mesma partida pagou duas vezes")
	if int(conta.get("ouro_dia", {}).get("n", 0)) != 1:
		falha.call("o contador do dia contou a partida repetida")
	print("   ouro: derrota %d, vitória %d, cansado %d, exausto %d, teto %d" % [perda, ganho, g_cansado, g_exausto, int(COL.cfg()["ouro_partida"]["teto_partida"])])

	# 7) pacote beta tester: fora da loja e da rotação, concessão, resgate e equipar
	var ids_beta: Array = COL.ids_beta()
	if ids_beta.size() != 4:
		falha.call("pacote beta deveria ter 4 itens, tem %d" % ids_beta.size())
	for id in ids_beta:
		if not COL.item(id).is_empty():
			falha.call("item beta %s entrou no catálogo da loja" % id)
		if COL.arte_do_item(id) == "" or not ResourceLoader.exists(COL.arte_do_item(id)):
			falha.call("item beta %s sem arte no disco" % id)
	for data in ["2026-12-14", "2026-12-15", "2027-01-01", "2027-06-30", "2028-03-08"]:
		var vitrine: Array = COL.loja(data)["diaria"] + COL.loja(data)["semanal"]
		for id in ids_beta:
			if id in vitrine:
				falha.call("item beta %s apareceu na rotação de %s" % [id, data])
	var rico := {"gold": 99999, "colecao": [], "equip": {}}
	for id in ids_beta:
		if COL.comprar(rico, id, "2026-12-14")["ok"]:
			falha.call("comprou item beta %s na loja" % id)
	# concessão por fase beta (perfil marcado e lista de data/testers.json via nome)
	var p_beta := {"tester": ["beta"], "colecao": [], "equip": {}}
	if not COL.tem_pacote_beta(p_beta, "Alguem"):
		falha.call("fase beta no perfil não concedeu o pacote")
	if COL.tem_pacote_beta({"colecao": [], "equip": {}}, "Alguem"):
		falha.call("conta sem fase, código nem itens ganhou o pacote")
	for cat in ["titulos", "molduras", "adornos"]:
		var lista_beta: Array = COL.itens(p_beta, cat, "Alguem", {}, "").filter(func(x): return x["id"] in ids_beta)
		if lista_beta.size() != 1 or not lista_beta[0]["tem"] or str(lista_beta[0].get("arte", "")) == "":
			falha.call("categoria %s sem o item beta liberado com arte" % cat)
	if not "Pioneiro da Ascensão" in PRG.titles(p_beta, "Alguem", {}):
		falha.call("título Pioneiro da Ascensão fora da lista de títulos do beta")
	# código de resgate com lista de teste (o código válido de verdade não fica no repo)
	var cod_teste := "TESTE-BETA-0001"
	var lista_cod := [{"id": "pacote_beta", "nome": "Pacote beta tester",
		"codigo_sha256": cod_teste.sha256_text(), "validade": "",
		"recompensa": {"colecao": ids_beta, "ouro": 0, "beta_tester": true}},
		{"id": "expirado_teste", "nome": "Expirado", "codigo_sha256": "TESTE-EXPIRADO".sha256_text(),
		"validade": "2026-01-01", "recompensa": {"colecao": [], "ouro": 10, "beta_tester": false}}]
	var p_cod := {"gold": 0, "colecao": [], "equip": {}}
	var r_cod := COL.resgatar_codigo(p_cod, "codigo-errado", "2026-12-14", lista_cod)
	if r_cod["ok"] or str(r_cod.get("motivo", "")) != "invalido" or COL.tem_pacote_beta(p_cod):
		falha.call("código errado resgatou ou sem motivo claro (%s)" % str(r_cod))
	r_cod = COL.resgatar_codigo(p_cod, "  teste-beta-0001  ", "2026-12-14", lista_cod)
	if not r_cod["ok"] or not COL.tem_pacote_beta(p_cod) or not "pacote_beta" in p_cod.get("resgates", []):
		falha.call("código certo (minúsculas e espaços) não liberou o pacote (%s)" % str(r_cod))
	for id in ids_beta:
		if p_cod["colecao"].count(id) != 1:
			falha.call("resgate gravou %s %d vezes" % [id, p_cod["colecao"].count(id)])
	if not "Pioneiro da Ascensão" in str(r_cod["msg"]):
		falha.call("mensagem de sucesso não diz o que liberou (%s)" % str(r_cod["msg"]))
	r_cod = COL.resgatar_codigo(p_cod, cod_teste, "2026-12-14", lista_cod)
	if r_cod["ok"] or str(r_cod.get("motivo", "")) != "ja_usado":
		falha.call("resgate repetido na mesma conta passou (%s)" % str(r_cod))
	r_cod = COL.resgatar_codigo(p_cod, "TESTE-EXPIRADO", "2026-12-14", lista_cod)
	if r_cod["ok"] or str(r_cod.get("motivo", "")) != "expirado" or int(p_cod["gold"]) != 0:
		falha.call("código expirado resgatou (%s)" % str(r_cod))
	# código que libera tudo: heróis, cartas, coleção, mercado e títulos de conquista
	var lista_tudo := [{"id": "libera_tudo", "nome": "Libera tudo",
		"codigo_sha256": "TESTE-TUDO-0001".sha256_text(), "validade": "",
		"recompensa": {"colecao": [], "ouro": 0, "beta_tester": true, "tudo": true}}]
	var p_tudo := {"gold": 0, "colecao": [], "equip": {}}
	var r_tudo := COL.resgatar_codigo(p_tudo, "teste-tudo-0001", "2026-12-14", lista_tudo)
	if not r_tudo["ok"] or not bool(p_tudo.get("tudo_liberado", false)):
		falha.call("código libera tudo não resgatou (%s)" % str(r_tudo))
	if p_tudo.get("herois_liberados", []).size() != COL.HEROIS.size():
		falha.call("libera tudo sem todos os heróis no perfil")
	if p_tudo.get("cartas_liberadas", []).size() < 80:
		falha.call("libera tudo sem todas as cartas no perfil (%d)" % p_tudo.get("cartas_liberadas", []).size())
	for it in COL.catalogo():
		if not COL.possui(p_tudo, it["id"]):
			falha.call("libera tudo sem item da coleção %s" % it["id"])
			break
	if not COL.tem_pacote_beta(p_tudo):
		falha.call("libera tudo sem pacote beta")
	for cat in COL.CATEGORIAS:
		for x in COL.itens(p_tudo, cat, "Alguem", {}, ""):
			if not x["tem"]:
				falha.call("libera tudo com item bloqueado em %s: %s" % [cat, x["nome"]])
				break
	if COL.resgatar_codigo(p_tudo, "TESTE-TUDO-0001", "2026-12-14", lista_tudo)["ok"]:
		falha.call("libera tudo resgatou duas vezes na mesma conta")
	# o arquivo de códigos de verdade: só hash, recompensa é o pacote
	var codigos_reais: Array = COL.codigos()
	if codigos_reais.is_empty():
		falha.call("data/codigos_resgate.json sem códigos")
	for c in codigos_reais:
		var h := str(c.get("codigo_sha256", ""))
		if h.length() != 64 or h != h.to_lower():
			falha.call("código %s sem hash SHA256 válido no arquivo" % str(c.get("id", "?")))
	# equipar e tirar os 3, visual com moldura e adorno
	var titulo_beta: Dictionary = COL.itens(p_cod, "titulos", "Alguem", {}, "").filter(func(x): return x["id"] == "tit_pioneiro_ascensao")[0]
	var eq_tit := COL.equipar(p_cod, "titulos", titulo_beta, "")
	if str(eq_tit.get("titulo", "")) != "Pioneiro da Ascensão":
		falha.call("equipar título beta não devolveu o título (%s)" % str(eq_tit))
	var moldura_beta: Dictionary = COL.itens(p_cod, "molduras", "Alguem", {}, "")[0]
	var adorno_beta: Dictionary = COL.itens(p_cod, "adornos", "Alguem", {}, "")[0]
	COL.equipar(p_cod, "molduras", moldura_beta, "")
	COL.equipar(p_cod, "adornos", adorno_beta, "")
	var vis := COL.visual(p_cod)
	if str(vis["moldura"]) != "moldura_beta_tester" or str(vis["adorno"]) != "adorno_nome_beta":
		falha.call("visual sem moldura e adorno equipados (%s)" % str(vis))
	moldura_beta = COL.itens(p_cod, "molduras", "Alguem", {}, "")[0]
	adorno_beta = COL.itens(p_cod, "adornos", "Alguem", {}, "")[0]
	COL.equipar(p_cod, "molduras", moldura_beta, "")
	COL.equipar(p_cod, "adornos", adorno_beta, "")
	vis = COL.visual(p_cod)
	if str(vis["moldura"]) != "" or str(vis["adorno"]) != "":
		falha.call("tirar moldura e adorno não limpou o visual (%s)" % str(vis))
	# validação de rede: id inventado vira "", id conhecido passa
	var NET = load("res://rede/net.gd")
	var v_rede: Dictionary = NET.visual_valido({"icone": "", "emote": "", "moldura": "moldura_inventada", "adorno": "adorno_inventado"})
	if str(v_rede["moldura"]) != "" or str(v_rede["adorno"]) != "":
		falha.call("rede aceitou moldura ou adorno inventado (%s)" % str(v_rede))
	v_rede = NET.visual_valido({"moldura": "moldura_beta_tester", "adorno": "adorno_nome_beta"})
	if str(v_rede["moldura"]) != "moldura_beta_tester" or str(v_rede["adorno"]) != "adorno_nome_beta":
		falha.call("rede barrou moldura ou adorno conhecido (%s)" % str(v_rede))
	v_rede = NET.visual_valido({"moldura": "adorno_nome_beta", "adorno": "moldura_beta_tester"})
	if str(v_rede["moldura"]) != "" or str(v_rede["adorno"]) != "":
		falha.call("rede aceitou moldura e adorno trocados (%s)" % str(v_rede))
	# número de pioneiro: sequencial neste PC, gravado na conta, sem pacote é 0
	var arq_pioneiros := "user://teste_pioneiros.cfg"
	if FileAccess.file_exists(arq_pioneiros):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arq_pioneiros))
	var p_um := {"colecao": ids_beta.duplicate(), "equip": {}}
	var p_dois := {"tester": ["beta"], "colecao": [], "equip": {}}
	if COL.garantir_numero_pioneiro(p_um, "Um", arq_pioneiros) != 1:
		falha.call("primeiro pioneiro não ganhou o número 1")
	if COL.garantir_numero_pioneiro(p_dois, "Dois", arq_pioneiros) != 2:
		falha.call("segundo pioneiro não ganhou o número 2")
	var p_um_de_novo := {"colecao": ids_beta.duplicate(), "equip": {}}
	if COL.garantir_numero_pioneiro(p_um_de_novo, "Um", arq_pioneiros) != 1:
		falha.call("número de pioneiro mudou ao reler o registro")
	if COL.garantir_numero_pioneiro({"colecao": [], "equip": {}}, "SemPacote", arq_pioneiros) != 0:
		falha.call("conta sem pacote ganhou número de pioneiro")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arq_pioneiros))
	print("   pacote beta: 3 itens fora da loja, fase beta e código liberam, rede valida ids")

	# pesquisa e filtros da Coleção: texto sem acento, estado, raridade e ordem
	var amostra: Array = [
		{"nome": "Pioneiro da Ascensão", "como": "Fase beta", "tem": true, "equipado": true, "raridade": "lendario"},
		{"nome": "Caçador de Sombras", "como": "Loja", "tem": false, "equipado": false, "raridade": "epico"},
		{"nome": "Aprendiz", "como": "Conquista", "tem": true, "equipado": false, "raridade": "comum"}]
	if COL.filtrar(amostra, "ascensao", "todos", "", "padrao").size() != 1:
		falha.call("pesquisa sem acento não achou o título")
	if COL.filtrar(amostra, "", "desbloqueados", "", "padrao").size() != 2:
		falha.call("filtro desbloqueados errado")
	if COL.filtrar(amostra, "", "bloqueados", "", "padrao").size() != 1:
		falha.call("filtro bloqueados errado")
	if COL.filtrar(amostra, "", "equipado", "", "padrao").size() != 1:
		falha.call("filtro equipado errado")
	if COL.filtrar(amostra, "", "todos", "epico", "padrao").size() != 1:
		falha.call("filtro de raridade errado")
	var por_nome := COL.filtrar(amostra, "", "todos", "", "nome")
	if str(por_nome[0]["nome"]) != "Aprendiz":
		falha.call("ordem por nome errada")
	var por_rar := COL.filtrar(amostra, "", "todos", "", "raridade")
	if str(por_rar[0]["raridade"]) != "lendario":
		falha.call("ordem por raridade errada")
	print("   coleção: pesquisa, filtros e ordem conferidos")
	return problemas
