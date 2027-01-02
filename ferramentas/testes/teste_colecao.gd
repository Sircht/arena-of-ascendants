extends RefCounted
# Coleção, Loja rotativa e ouro por partida (nucleo/colecao.gd), sem tela:
# rotação diária e semanal (determinística, sem repetir), raridade e preço, compra com e sem
# saldo, compra repetida, persistência numa conta de teste, equipar pela Coleção, título comprado
# na lista de títulos, cálculo do ouro (vitória, derrota, abates, assistências, tempo, tetos,
# anti-farm), pagamento único da mesma partida e o pacote beta tester (fora da loja e da
# rotação, concessão por fase beta, código de resgate, equipar e tirar, validação de rede).
# Devolve a lista de problemas.

const MINI := preload("res://interface/hub/miniaturas.gd")
const COL := preload("res://nucleo/colecao.gd")
const HEROIS := preload("res://herois/herois.gd")
const PRG := preload("res://nucleo/progress.gd")
const ACC := preload("res://nucleo/accounts.gd")
const ARQ := "user://teste_colecao_contas.cfg"


static func rodar(_sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Coleção/Loja: " + s)
	COL.recarregar()
	# O mesmo rosto deve ficar no centro em cards verticais e faixas largas.
	var origem := Vector2(1920, 1080)
	for cls in ["dk", "solenne", "atlas", "aion"]:
		var uv := MINI.rosto("res://assets/%s/cena.webp" % cls)
		if uv.x <= 0:
			falha.call("sem foco para " + cls)
			continue
		for tamanho in [Vector2(186, 204), Vector2(118, 76), Vector2(244, 104)]:
			var corte := MINI.enquadrar(origem, tamanho, uv)
			if cls == "aion" and (not corte.has_point(Vector2(982, 141)) or absf(corte.get_center().x - 970.0) > 20.0):
				falha.call("o recorte da splash do Aion deslocou o rosto ou cortou o olho dourado")
			if not is_equal_approx(corte.get_center().x, origem.x * uv.x) or not corte.has_point(origem * uv):
				falha.call("rosto fora do centro em " + cls)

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
	# catálogo das 3 abas: desconto da rotativa é o cobrado, rotativa Gold e skins da geral existem
	var catalogo3 := COL.catalogo_loja()
	if int(catalogo3.get("rotativa", {}).get("prata", {}).get("desconto_semana", 0)) != 25:
		falha.call("desconto da rotativa de Prata saiu do catálogo")
	var sem0 := str(a["semanal"][0])
	if COL.desconto_loja(sem0, "2026-12-14") != 25 or COL.preco_loja(sem0, "2026-12-14") >= int(COL.item(sem0)["preco"]):
		falha.call("preço da rotativa sem o desconto do catálogo")
	for entrada in catalogo3.get("rotativa", {}).get("gold", {}).get("itens", []):
		if not str(entrada.get("id", "")).begins_with("gold_"):
			falha.call("rotativa Gold com item fora dos conjuntos: " + str(entrada))
	for s in catalogo3.get("geral", {}).get("gold_skins", []):
		if COL.item_exclusivo(str(s.get("id", ""))).is_empty() or str(s.get("heroi", "")) == "":
			falha.call("skin da geral Gold sem item real ou sem herói: " + str(s))

	# 2) preço por raridade e vitrine só com título (imagem de carta não é mais vendida)
	for it in COL.catalogo():
		if int(it["preco"]) != int(COL.raridade(str(it["raridade"]))["preco"]):
			falha.call("preço de %s não bate com a raridade" % it["id"])
		if it["tipo"] != "titulo":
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
	if COL.itens(pr2, "skins", "ColecaoT", {}, "").size() != 8 or COL.itens(pr2, "skins", "ColecaoT", {}, "").any(func(x): return x["tem"]):
		falha.call("skins deveria ter Atlas Alpha, Atlas Beta, Valeron Alpha, Reflexo da Loucura, Guardiã Lunar, Capitão Corsário, Arauto da Fênix e Coveiro Espectral, bloqueadas para quem não tem")
	var molduras_t := COL.itens(pr2, "molduras", "ColecaoT", {}, "")
	if molduras_t.size() != 6 or molduras_t.any(func(x): return x["tem"]):
		falha.call("molduras deveria ter Beta, Primeira Luz e as quatro novas, bloqueadas para quem não tem")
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
	# pacote concedido entra uma vez, mesmo concedendo de novo (resgate de código: teste_codigos.gd)
	var p_cod := {"gold": 0, "colecao": [], "equip": {}}
	COL.conceder_pacote_beta(p_cod)
	COL.conceder_pacote_beta(p_cod)
	for id in ids_beta:
		if p_cod["colecao"].count(id) != 1:
			falha.call("pacote gravou %s %d vezes" % [id, p_cod["colecao"].count(id)])
	# quem resgatou pelo sistema antigo continua com o pacote
	if not COL.tem_pacote_beta({"resgates": ["pacote_beta"]}) or not COL.tem_pacote_alpha({"resgates": ["pacote_alpha"]}):
		falha.call("conta que já tinha resgatado perdeu o pacote")
	# equipar e tirar os 3, visual com moldura e adorno
	var titulo_beta: Dictionary = COL.itens(p_cod, "titulos", "Alguem", {}, "").filter(func(x): return x["id"] == "tit_pioneiro_ascensao")[0]
	var eq_tit := COL.equipar(p_cod, "titulos", titulo_beta, "")
	if str(eq_tit.get("titulo", "")) != "Pioneiro da Ascensão":
		falha.call("equipar título beta não devolveu o título (%s)" % str(eq_tit))
	_primeira_luz(falha)
	_molduras_novas(falha)
	_avatares(falha)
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


# Moldura e adorno da carta Primeira Luz: só quem tem o prêmio da carta; encaixe dentro do espaço da foto.
static func _primeira_luz(falha: Callable) -> void:
	var sem := {"colecao": [], "equip": {}}
	var com := {"colecao": ["skin_atlas_alpha"], "equip": {}}
	for par in [["molduras", "moldura"], ["adornos", "adorno"]]:
		var id: String = par[1] + "_primeira_luz"
		if not ResourceLoader.exists(COL.arte_do_item(id)) or not COL.item(id).is_empty():
			falha.call("%s sem arte ou à venda na loja" % id)
		if not COL.id_valido(par[1], id):
			falha.call("rede não conhece " + id)
		var achar := func(p): return COL.itens(p, par[0], "Alguem", {}, "").filter(func(x): return x["id"] == id)[0]
		if achar.call(sem)["tem"] or COL.equipar(sem, par[0], achar.call(sem), "")["ok"]:
			falha.call("%s liberado para quem não tem a carta" % id)
		if not achar.call(com)["tem"] or not COL.equipar(com, par[0], achar.call(com), "")["ok"] or str(COL.visual(com)[par[1]]) != id:
			falha.call("%s não equipou para quem tem a carta" % id)
	var slot := Rect2(10, 20, 48, 48)
	var todas: Array = COL.itens_molduras_novas().map(func(x): return str(x["id"]))
	for id in ["moldura_beta_tester", "moldura_primeira_luz"] + todas:
		var img := Image.load_from_file(ProjectSettings.globalize_path(COL.arte_do_item(id)))
		var r: Array = COL.rects_moldura(id, slot, Vector2(img.get_size()))
		if not slot.grow(slot.size.x * 0.2).encloses(r[0]) or not (r[0] as Rect2).encloses(r[1]):
			falha.call("%s passa demais do espaço da foto" % id)
		var foto: Rect2 = r[1]
		if absf(foto.size.x - foto.size.y) > 0.01 or not foto.get_center().is_equal_approx(slot.get_center()):
			falha.call("%s: a foto redonda tem de ficar no centro do espaço" % id)
		# o rosto (metade de dentro do círculo) fica livre; na borda do círculo a moldura cobre a emenda
		var ab: float = float(COL.item_exclusivo(id)["abertura"][2]) * 0.5
		for i in 48:
			var v := Vector2.from_angle(TAU * i / 48.0) * ab
			if img.get_pixelv(Vector2i((Vector2(0.5, 0.5) + v * 0.5) * Vector2(img.get_size()))).a > 0.02:
				falha.call("%s tapa o rosto: o centro tem de ser vazado" % id)
				break
			if img.get_pixelv(Vector2i((Vector2(0.5, 0.5) + v * 1.02) * Vector2(img.get_size()))).a < 0.9:
				falha.call("%s deixa fresta entre a foto e o aro" % id)
				break


# Molduras ainda sem forma de conseguir: bloqueadas (também para quem é beta), fora da Loja, e
# liberadas quando o id entra na coleção da conta.
static func _avatares(falha: Callable) -> void:
	var NET = load("res://rede/net.gd")
	var novo := {"gold": 99999, "colecao": [], "equip": {}}
	var lista := COL.itens(novo, "icones", "Alguem", {}, "")
	# todo herói tem avatar pintado, grátis, com arte quadrada; os que ainda não têm ficam na lista
	# herois_sem_avatar (data/colecao.json) e continuam com o retrato antigo, também grátis
	var sem: Array = COL.cfg()["avatares"].get("herois_sem_avatar", [])
	for h in HEROIS.LISTA:
		var id: String = "ico_heroi_" + h
		var arte := COL.arte_icone(id)
		if h in sem:
			if arte != "" or COL.icone_ou_heroi("", h) != "" or not lista.any(func(x): return x["id"] == id and x["tem"]):
				falha.call("%s está em herois_sem_avatar, mas não usa o retrato antigo" % h)
			continue
		if arte == "" or not ResourceLoader.exists(arte):
			falha.call("herói %s sem avatar pintado" % h)
			continue
		var tam: Vector2 = load(arte).get_size()
		if tam.x != tam.y or tam.x < 512:
			falha.call("avatar de %s deveria ser quadrado, com 512 px ou mais" % h)
		if not lista.any(func(x): return x["id"] == id and x["tem"] and x["arte"] == arte) or COL.icone_ou_heroi("", h) != id:
			falha.call("avatar de %s não está livre na Coleção ou não é a foto de quem não escolheu" % h)
	# exclusivos: bloqueados e fora da loja rotativa; liberam com o id no perfil; a rede conhece
	for it in COL.avatares_exclusivos():
		var id := str(it["id"])
		var achar := func(p): return COL.itens(p, "icones", "Alguem", {}, "").filter(func(x): return x["id"] == id)[0]
		if achar.call(novo)["tem"] or COL.equipar(novo, "icones", achar.call(novo), "")["ok"] or COL.comprar(novo, id, "2026-12-14")["ok"]:
			falha.call("%s liberado ou comprado sem ter" % id)
		var dono := {"colecao": [id], "equip": {}}
		if not COL.equipar(dono, "icones", achar.call(dono), "")["ok"] or str(COL.visual(dono)["icone"]) != id:
			falha.call("%s não equipou para quem tem" % id)
		if not ResourceLoader.exists(COL.arte_icone(id)) or str(NET.visual_valido({"icone": id})["icone"]) != id:
			falha.call("%s sem arte ou desconhecido pela rede" % id)
	# imagem de carta: some para quem não tem, continua com quem comprou
	var carta: Dictionary = COL.icones_de_carta()[0]
	if lista.any(func(x): return x["id"] == carta["id"]) or COL.comprar(novo, carta["id"], "2026-12-14")["ok"]:
		falha.call("imagem de carta ainda aparece ou é vendida")
	var antigo := {"colecao": [carta["id"]], "equip": {"icone": carta["id"]}}
	if not COL.itens(antigo, "icones", "Alguem", {}, "").any(func(x): return x["id"] == carta["id"] and x["equipado"]) or str(NET.visual_valido(COL.visual(antigo))["icone"]) != carta["id"]:
		falha.call("quem comprou imagem de carta perdeu a sua")


static func _molduras_novas(falha: Callable) -> void:
	for it in COL.itens_molduras_novas():
		var id := str(it["id"])
		var achar := func(p): return COL.itens(p, "molduras", "Alguem", {}, "").filter(func(x): return x["id"] == id)[0]
		var beta := {"tester": ["beta"], "colecao": [], "equip": {}}
		if achar.call(beta)["tem"] or COL.equipar(beta, "molduras", achar.call(beta), "")["ok"]:
			falha.call("%s liberada sem ninguém ter ganho" % id)
		if not COL.item(id).is_empty() or not COL.id_valido("moldura", id) or not ResourceLoader.exists(COL.arte_do_item(id)):
			falha.call("%s à venda, desconhecida pela rede ou sem arte" % id)
		var dono := {"colecao": [id], "equip": {}}
		if not COL.equipar(dono, "molduras", achar.call(dono), "")["ok"] or str(COL.visual(dono)["moldura"]) != id:
			falha.call("%s não equipou para quem tem o id na coleção" % id)
