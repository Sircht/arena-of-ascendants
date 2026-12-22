extends RefCounted
# COLEÇÃO, LOJA ROTATIVA e OURO POR PARTIDA (Caos e Ascensão).
#
# Reaproveita o que já existia, sem sistema paralelo:
#   - moeda: prof["gold"] (o ouro do Mercado de Pedraluz, accounts.gd -> record_match);
#   - títulos: conquistas, maestria, testers e ADM (nucleo/progress.gd -> titles) + títulos da Loja;
#     o título equipado continua a ser accounts.set_title / g.acc_title (vai na rede em my_info e no lutador);
#   - imagens de perfil: retratos dos 7 heróis (grátis) + arte das cartas (assets/ui/cartas, à venda);
#   - emotes: os 5 da cidade (interface/ui_city.gd -> EMOTES);
#   - Mercado: auras, cor do nome e balão (data/loja.json), equipados em prof["equip"] como antes.
# Skins ainda não têm conteúdo: a categoria existe e fica vazia, sem itens inventados.
# Pacote beta tester (data/colecao.json -> pacote_beta): moldura, título Pioneiro da Ascensão e
# adorno de nome BETA, exclusivos e nunca vendidos. Tem o pacote quem tem a fase beta
# (data/testers.json, via nucleo/progress.gd), resgatou o código (data/codigos_resgate.json, só
# hash SHA256 no repo) ou já tem os ids no perfil. Arte e troca: assets/colecao/beta/COMO-TROCAR.md.
#
# Escolhas guardadas no perfil da conta (accounts.save_profile): prof["equip"]["icone"|"emote"|
# "skin"|"moldura"|"adorno"], compras e concessões em prof["colecao"] (lista de ids), códigos
# resgatados em prof["resgates"] (ids, uso único por conta). Tudo dados: data/colecao.json.

const PATH := "res://data/colecao.json"
const CODIGOS_PATH := "res://data/codigos_resgate.json"
const PRG := preload("res://nucleo/progress.gd")
const SKINS := preload("res://nucleo/skins_heroi.gd")
const CATEGORIAS := ["titulos", "icones", "skins", "molduras", "adornos", "emotes", "mercado"]
const NOME_CATEGORIA := {"titulos": "TÍTULOS", "icones": "IMAGENS DE PERFIL", "skins": "SKINS",
	"molduras": "MOLDURAS", "adornos": "ADORNOS DE NOME", "emotes": "EMOTES", "mercado": "MERCADO"}
const COMO_BETA := "Fase beta ou código de resgate"
const COMO_ALPHA := "Fase alpha ou código de resgate"
const HEROIS := ["war", "arc", "mag", "dk", "brom", "ves", "aion", "atlas"]
const EMOTES := [["gg", "/gg", "GG!"], ["acenar", "/acenar", "o/"], ["dancar", "/dancar", "~ ~"],
	["rir", "/rir", "kkk"], ["raiva", "/raiva", "!!"]]
const DIR_CARTAS := "res://assets/ui/cartas/"

static var _cfg := {}
static var _catalogo: Array = []
static var _codigos: Array = []


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var js := JSON.new()
		if FileAccess.file_exists(PATH) and js.parse(FileAccess.get_file_as_string(PATH)) == OK and js.data is Dictionary:
			_cfg = js.data
	return _cfg


static func recarregar() -> void:
	_cfg = {}
	_catalogo = []
	_codigos = []


static func raridade(r: String) -> Dictionary:
	return cfg().get("raridades", {}).get(r, {"nome": r, "preco": 0, "cor": [1, 1, 1]})


static func cor_raridade(r: String) -> Color:
	var c: Array = raridade(r).get("cor", [1, 1, 1])
	return Color(float(c[0]), float(c[1]), float(c[2]))


# ---------------------------------------------------------------- catálogo da Loja
## Itens que podem aparecer na Loja: títulos exclusivos e imagens de perfil (arte das cartas).
static func catalogo() -> Array:
	if not _catalogo.is_empty():
		return _catalogo
	for t in cfg().get("titulos_loja", []):
		var r := str(t.get("raridade", "comum"))
		_catalogo.append({"id": str(t["id"]), "tipo": "titulo", "nome": str(t["titulo"]), "raridade": r,
			"preco": int(raridade(r).get("preco", 0))})
	var mapa: Dictionary = cfg().get("raridade_carta", {})
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string("res://data/cartas.json")) == OK:
		for c in js.data.get("cartas", []):
			var id := str(c.get("id", ""))
			if not ResourceLoader.exists(DIR_CARTAS + id + ".png"):
				continue
			var r := str(mapa.get(str(c.get("raridade", "comum")), "comum"))
			_catalogo.append({"id": "ico_" + id, "tipo": "icone", "nome": str(c.get("nome", id)), "raridade": r,
				"preco": int(raridade(r).get("preco", 0)), "arte": DIR_CARTAS + id + ".png"})
	return _catalogo


static func item(id: String) -> Dictionary:
	for it in catalogo():
		if it["id"] == id:
			return it
	if id.begins_with("ico_heroi_"):
		return {"id": id, "tipo": "icone", "nome": id.trim_prefix("ico_heroi_"), "raridade": "comum", "preco": 0, "heroi": id.trim_prefix("ico_heroi_")}
	return {}


# ---------------------------------------------------------------- pacote alpha tester
## Itens do pacote alpha (data/colecao.json -> pacote_alpha). Fora do catálogo da Loja de propósito:
## nunca vendidos, nem na rotação diária ou semanal.
static func itens_alpha() -> Array:
	return cfg().get("pacote_alpha", {}).get("itens", [])


static func item_alpha(id: String) -> Dictionary:
	for it in itens_alpha():
		if str(it.get("id", "")) == id:
			return it
	return {}


static func ids_alpha() -> Array:
	return itens_alpha().map(func(it): return str(it.get("id", "")))


## Tem o pacote quem testou na fase alpha, resgatou o código ou já tem os 3 ids no perfil.
static func tem_pacote_alpha(p: Dictionary, nome_conta: String = "") -> bool:
	if bool(p.get("alpha_tester", false)) or "pacote_alpha" in p.get("resgates", []):
		return true
	var ids := ids_alpha()
	if not ids.is_empty() and ids.all(func(id): return id in p.get("colecao", [])):
		return true
	return "alpha" in PRG.tester_phases(p, nome_conta)


## Concede os 3 itens do pacote (sem duplicar) e marca a conta como alpha tester.
static func conceder_pacote_alpha(p: Dictionary) -> void:
	for id in ids_alpha():
		if not id in compras(p):
			compras(p).append(id)
	p["alpha_tester"] = true


## Arte do item para a interface (pacote alpha ou imagem de perfil da Loja). "" = sem arte.
static func itens_beta() -> Array:
	return cfg().get("pacote_beta", {}).get("itens", [])


static func item_beta(id: String) -> Dictionary:
	for it in itens_beta():
		if str(it.get("id", "")) == id:
			return it
	return {}


static func ids_beta() -> Array:
	return itens_beta().map(func(it): return str(it.get("id", "")))


## Tem o pacote quem testou na fase beta, resgatou o código ou já tem os 3 ids no perfil.
static func tem_pacote_beta(p: Dictionary, nome_conta: String = "") -> bool:
	if bool(p.get("beta_tester", false)) or "pacote_beta" in p.get("resgates", []):
		return true
	var ids := ids_beta()
	if not ids.is_empty() and ids.all(func(id): return id in p.get("colecao", [])):
		return true
	return "beta" in PRG.tester_phases(p, nome_conta)


## Concede os 3 itens do pacote (sem duplicar) e marca a conta como beta tester.
static func conceder_pacote_beta(p: Dictionary) -> void:
	for id in ids_beta():
		if not id in compras(p):
			compras(p).append(id)
	p["beta_tester"] = true


## Arte do item para a interface (pacote beta, pacote alpha ou imagem de perfil da Loja). "" = sem arte.
static func arte_do_item(id: String) -> String:
	for it in [item_beta(id), item_alpha(id)]:
		if not it.is_empty():
			return str(it.get("arte", ""))
	return arte_icone(id)


## Id conhecido do tipo ("moldura" ou "adorno"), para validar o que chega pela rede.
static func id_valido(tipo: String, id: String) -> bool:
	var it := item_beta(id)
	return not it.is_empty() and str(it.get("tipo", "")) == tipo


## Número de pioneiro da conta: sequencial neste PC, por ordem de resgate ou de primeira
## concessão vista (contas são locais, não há servidor). O registro fica em
## user://pioneiros.cfg (contador e conta -> número) e o número também no perfil.
## Devolve 0 para quem não tem o pacote. caminho serve para o teste.
static func garantir_numero_pioneiro(p: Dictionary, nome_conta: String, caminho: String = "user://pioneiros.cfg") -> int:
	var atual := int(p.get("pioneiro_numero", 0))
	if atual > 0:
		return atual
	if nome_conta == "" or not tem_pacote_beta(p, nome_conta):
		return 0
	var cf := ConfigFile.new()
	cf.load(caminho)
	var chave := nome_conta.strip_edges().to_lower()
	var gravado := int(cf.get_value("pioneiros", chave, 0))
	if gravado <= 0:
		gravado = int(cf.get_value("pioneiros", "_contador", 0)) + 1
		cf.set_value("pioneiros", "_contador", gravado)
		cf.set_value("pioneiros", chave, gravado)
		cf.save(caminho)
	p["pioneiro_numero"] = gravado
	return gravado


# ---------------------------------------------------------------- códigos de resgate
## Lista de data/codigos_resgate.json: cada código guarda só o hash SHA256, a recompensa e a
## validade opcional. O código em texto puro nunca fica no repo.
static func codigos() -> Array:
	if _codigos.is_empty():
		var js := JSON.new()
		if FileAccess.file_exists(CODIGOS_PATH) and js.parse(FileAccess.get_file_as_string(CODIGOS_PATH)) == OK and js.data is Dictionary:
			_codigos = js.data.get("codigos", [])
	return _codigos


static func _nome_recompensa(id: String) -> String:
	var a2 := item_alpha(id)
	if not a2.is_empty():
		return str(a2.get("nome", id))
	var b := item_beta(id)
	if not b.is_empty():
		return str(b.get("nome", id))
	var it := item(id)
	return str(it.get("nome", id)) if not it.is_empty() else id


## Libera tudo na conta: heróis, cartas, coleção inteira (títulos, imagens, pacote beta),
## mercado, emotes e títulos de conquista. Herói e carta não têm trava de posse hoje,
## então a posse fica registrada no perfil (herois_liberados e cartas_liberadas) para
## valer quando a trava existir. Devolve o resumo para a mensagem de sucesso.
static func conceder_tudo(p: Dictionary) -> Array:
	p["tudo_liberado"] = true
	p["herois_liberados"] = HEROIS.duplicate()
	var cartas: Array = []
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string("res://data/cartas.json")) == OK:
		for c in js.data.get("cartas", []):
			cartas.append(str(c.get("id", "")))
	p["cartas_liberadas"] = cartas
	for it in catalogo():
		if not it["id"] in compras(p):
			compras(p).append(it["id"])
	conceder_pacote_alpha(p)
	conceder_pacote_beta(p)
	if not (p.get("inv") is Dictionary):
		p["inv"] = {}
	var jl := JSON.new()
	if jl.parse(FileAccess.get_file_as_string("res://data/loja.json")) == OK:
		for it in jl.data.get("itens", []):
			var id := str(it.get("id", ""))
			if int(p["inv"].get(id, 0)) < 1:
				p["inv"][id] = 1
	p["owned"] = p["inv"].keys()
	if not (p.get("liberadas") is Array):
		p["liberadas"] = []
	for a in PRG.achievements():
		if not str(a.get("id", "")) in p["liberadas"]:
			p["liberadas"].append(str(a.get("id", "")))
	return ["todos os heróis", "todas as cartas", "toda a coleção"]


## Resgata um código na conta (uso único por conta, registro em prof["resgates"]).
## Não diferencia maiúsculas e ignora espaços nas pontas. Devolve {"ok", "msg"} e, no erro,
## "motivo": "invalido", "ja_usado" ou "expirado". data_hoje e lista servem para o teste e para a
## prova visual com código de teste, sem expor código válido.
static func resgatar_codigo(p: Dictionary, codigo: String, data_hoje: String = "", lista: Array = []) -> Dictionary:
	var limpo := codigo.strip_edges().to_upper()
	if limpo == "":
		return {"ok": false, "motivo": "invalido", "msg": "Digite um código para resgatar."}
	var hash_cod := limpo.sha256_text()
	var achado := {}
	for c in (lista if not lista.is_empty() else codigos()):
		if str(c.get("codigo_sha256", "")).to_lower() == hash_cod:
			achado = c
			break
	if achado.is_empty():
		return {"ok": false, "motivo": "invalido", "msg": "Código inválido. Confira e tente de novo."}
	var id_cod := str(achado.get("id", ""))
	if not (p.get("resgates") is Array):
		p["resgates"] = []
	if id_cod in p["resgates"]:
		return {"ok": false, "motivo": "ja_usado", "msg": "Este código já foi usado nesta conta."}
	var validade := str(achado.get("validade", ""))
	if validade != "" and (data_hoje if data_hoje != "" else hoje()) > validade:
		return {"ok": false, "motivo": "expirado", "msg": "Este código expirou."}
	var rec: Dictionary = achado.get("recompensa", {})
	var nomes: Array = []
	if bool(rec.get("tudo", false)):
		nomes.append_array(conceder_tudo(p))
	for id in rec.get("colecao", []):
		if not str(id) in compras(p):
			compras(p).append(str(id))
		nomes.append(_nome_recompensa(str(id)))
	var ouro := int(rec.get("ouro", 0))
	if ouro > 0:
		p["gold"] = int(p.get("gold", 0)) + ouro
		nomes.append("%d de ouro" % ouro)
	if bool(rec.get("beta_tester", false)):
		p["beta_tester"] = true
	p["resgates"].append(id_cod)
	return {"ok": true, "id": id_cod, "msg": "Código resgatado. Você liberou: %s." % ", ".join(nomes)}


# ---------------------------------------------------------------- rotação
# FNV-1a de 32 bits: o mesmo número em qualquer PC e em qualquer versão do motor
static func _fnv(s: String) -> int:
	var h := 2166136261
	for b in s.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h


## Dia (0 = 1970-01-01) de uma data "AAAA-MM-DD".
static func dia_de(data: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(data + "T00:00:00") / 86400)


## Semana que começa na segunda-feira (1970-01-01 foi quinta: +3).
static func semana_de(data: String) -> int:
	return int(floor((dia_de(data) + 3) / 7.0))


static func hoje() -> String:
	return Time.get_date_string_from_system(true)   # UTC: a virada é igual para todos


static func _sortear(chave: String, raridades: Array, n: int, evitar: Array = []) -> Array:
	var pool: Array = catalogo().filter(func(it): return str(it["raridade"]) in raridades and not it["id"] in evitar)
	pool.sort_custom(func(a, b): return a["id"] < b["id"])   # ordem fixa antes de sortear
	var rng := RandomNumberGenerator.new()
	rng.seed = _fnv(chave)
	var out: Array = []
	# metade títulos, metade imagens quando der: a vitrine não sai só de um tipo
	var tipos := ["titulo", "icone"]
	var i := 0
	while out.size() < n and not pool.is_empty():
		var tipo: String = tipos[i % 2]
		var deste: Array = pool.filter(func(it): return it["tipo"] == tipo)
		var fonte: Array = deste if not deste.is_empty() else pool
		var esc: Dictionary = fonte[rng.randi() % fonte.size()]
		out.append(esc["id"])
		pool.erase(esc)
		i += 1
	return out


## Vitrine do dia e da semana para a data (padrão: hoje, em UTC). Sem itens repetidos.
static func loja(data: String = "") -> Dictionary:
	if data == "":
		data = hoje()
	var lj: Dictionary = cfg().get("loja", {})
	var sem := semana_de(data)
	var semanal := _sortear("semana:%d" % sem, lj.get("raridades_semanal", ["epico", "lendario"]), int(lj.get("semanal", 2)))
	var diaria := _sortear("dia:" + data, lj.get("raridades_diaria", ["comum", "raro"]), int(lj.get("diaria", 4)), semanal)
	var agora := int(Time.get_unix_time_from_system())
	var fim_dia := (dia_de(data) + 1) * 86400
	var fim_semana := (sem * 7 - 3 + 7) * 86400
	return {"data": data, "diaria": diaria, "semanal": semanal,
		"faltam_dia_s": maxi(0, fim_dia - agora), "faltam_semana_s": maxi(0, fim_semana - agora)}


# ---------------------------------------------------------------- posse e compra
static func compras(p: Dictionary) -> Array:
	if not (p.get("colecao") is Array):
		p["colecao"] = []
	return p["colecao"]


static func possui(p: Dictionary, id: String) -> bool:
	if id.begins_with("ico_heroi_") or id in compras(p):
		return true
	return (not item_alpha(id).is_empty() and tem_pacote_alpha(p)) or (not item_beta(id).is_empty() and tem_pacote_beta(p))


## Compra um item da vitrine atual. Devolve {"ok": bool, "msg": texto para o jogador}.
## Não cobra duas vezes, não compra fora da vitrine e não deixa o saldo ficar negativo.
static func comprar(p: Dictionary, id: String, data: String = "") -> Dictionary:
	var it := item(id)
	if it.is_empty() or id.begins_with("ico_heroi_"):
		return {"ok": false, "msg": "Item desconhecido."}
	if possui(p, id):
		return {"ok": false, "msg": "Você já tem %s." % it["nome"]}
	var lj := loja(data)
	if not (id in lj["diaria"] or id in lj["semanal"]):
		return {"ok": false, "msg": "%s não está na loja agora." % it["nome"]}
	var saldo := int(p.get("gold", 0))
	var preco := int(it["preco"])
	if saldo < preco:
		return {"ok": false, "msg": "Ouro insuficiente: faltam %d (você tem %d, custa %d)." % [preco - saldo, saldo, preco]}
	p["gold"] = saldo - preco
	compras(p).append(id)
	return {"ok": true, "msg": "Comprou %s por %d de ouro. Já está na Coleção." % [it["nome"], preco]}


# ---------------------------------------------------------------- coleção
## Itens de uma categoria: {id, nome, tem, como, raridade, equipado}.
## nome_conta e herois (cls -> nome) só servem para os títulos de tester, ADM e maestria.
static func itens(p: Dictionary, categoria: String, nome_conta: String, herois: Dictionary, titulo_atual: String) -> Array:
	var eq: Dictionary = p.get("equip", {})
	var out: Array = []
	match categoria:
		"titulos":
			var tem: Array = PRG.titles(p, nome_conta, herois)
			var tit_beta := _item_beta_categoria(p, nome_conta, "titulo", titulo_atual)
			if not tit_beta.is_empty():
				out.append(tit_beta)
			for a in PRG.achievements():
				var t := str(a.get("titulo", ""))
				out.append({"id": "conq:" + str(a.get("id", "")), "nome": t, "tem": t in tem,
					"como": str(a.get("desc", "")), "raridade": "comum", "equipado": t == titulo_atual})
			var da_loja: Array = catalogo().filter(func(it): return it["tipo"] == "titulo").map(func(it): return it["nome"])
			for t in tem:
				if not t in da_loja and not out.any(func(x): return x["nome"] == t):
					out.append({"id": "extra:" + t, "nome": t, "tem": true, "como": "Maestria, teste ou conta especial",
						"raridade": "raro", "equipado": t == titulo_atual})
			for it in catalogo():
				if it["tipo"] == "titulo":
					out.append({"id": it["id"], "nome": it["nome"], "tem": possui(p, it["id"]),
						"como": "Loja (%s, %d de ouro)" % [raridade(it["raridade"])["nome"], it["preco"]],
						"raridade": it["raridade"], "equipado": it["nome"] == titulo_atual})
		"icones":
			var atual := str(eq.get("icone", ""))
			for h in HEROIS:
				out.append({"id": "ico_heroi_" + h, "nome": str(herois.get(h, h)), "tem": true, "como": "Grátis",
					"raridade": "comum", "equipado": atual == "ico_heroi_" + h, "heroi": h})
			for it in catalogo():
				if it["tipo"] == "icone":
					out.append({"id": it["id"], "nome": it["nome"], "tem": possui(p, it["id"]),
						"como": "Loja (%s, %d de ouro)" % [raridade(it["raridade"])["nome"], it["preco"]],
						"raridade": it["raridade"], "equipado": atual == it["id"], "arte": it["arte"]})
		"emotes":
			var atual := str(eq.get("emote", ""))
			for e in EMOTES:
				out.append({"id": "emote_" + e[0], "nome": "%s  %s" % [e[1], e[2]], "tem": true,
					"como": "Grátis. Na partida, tecla T", "raridade": "comum", "equipado": atual == "emote_" + e[0]})
		"mercado":
			var js := JSON.new()
			if js.parse(FileAccess.get_file_as_string("res://data/loja.json")) == OK:
				var inv: Dictionary = p.get("inv", {})
				for it in js.data.get("itens", []):
					var id := str(it.get("id", ""))
					out.append({"id": id, "nome": str(it.get("nome", id)), "tem": int(inv.get(id, 0)) > 0 or id in p.get("owned", []),
						"como": "Mercado (%d de ouro)" % int(it.get("preco", 0)), "raridade": "comum",
						"equipado": str(eq.get(str(it.get("tipo", "")), "")) == id, "tipo_mercado": str(it.get("tipo", ""))})
		"molduras", "adornos":
			var it_beta := _item_beta_categoria(p, nome_conta, "moldura" if categoria == "molduras" else "adorno", "")
			if not it_beta.is_empty():
				out.append(it_beta)
		"skins":
			for it in itens_alpha() + itens_beta():
				if str(it.get("tipo", "")) != "skin":
					continue
				var sid := str(it.get("id", ""))
				var vaga: String = SKINS.vaga(str(it.get("heroi", "")))   # uma vaga por herói
				out.append({"id": sid, "vaga": vaga, "nome": str(it.get("nome", sid)), "tem": possui(p, sid), "como": COMO_ALPHA if sid.ends_with("alpha") else COMO_BETA, "raridade": str(it.get("raridade", "lendario")), "equipado": str(eq.get(vaga, "")) == sid, "arte": str(it.get("arte", ""))})
		_:
			pass
	return out


## Item do pacote beta na forma da Coleção: {id, nome, tem, como, raridade, equipado, arte}.
static func _item_beta_categoria(p: Dictionary, nome_conta: String, tipo: String, titulo_atual: String) -> Dictionary:
	for it in itens_beta():
		if str(it.get("tipo", "")) != tipo:
			continue
		var tem := tem_pacote_beta(p, nome_conta)
		var eq: Dictionary = p.get("equip", {})
		var equipado := str(it.get("nome", "")) == titulo_atual if tipo == "titulo" else str(eq.get(tipo, "")) == str(it.get("id", ""))
		return {"id": str(it.get("id", "")), "nome": str(it.get("nome_curto", it.get("nome", ""))),
			"nome_completo": str(it.get("nome", "")), "tem": tem,
			"como": str(it.get("descricao", "")) if tem else COMO_BETA,
			"raridade": str(it.get("raridade", "lendario")), "equipado": equipado, "arte": str(it.get("arte", ""))}
	return {}


## Texto sem acento e em minúsculas, para a pesquisa da Coleção achar "pioneiro" e "Pioneiro".
static func _normalizar(s: String) -> String:
	var out := s.to_lower()
	for par in [["á","a"],["à","a"],["â","a"],["ã","a"],["é","e"],["ê","e"],["í","i"],["ó","o"],["ô","o"],["õ","o"],["ú","u"],["ç","c"]]:
		out = out.replace(par[0], par[1])
	return out


## Pesquisa e filtros da Coleção (interface/hub/aba_colecao.gd). filtro: todos, desbloqueados,
## bloqueados ou equipado. raridade: "" (todas) ou o id da raridade. ordem: padrao, nome
## ou raridade (mais rara primeiro). A busca olha nome e o texto de como conseguir.
static func filtrar(lista: Array, busca: String, filtro: String, raridade_id: String, ordem: String) -> Array:
	var q := _normalizar(busca.strip_edges())
	var out: Array = []
	for it in lista:
		if filtro == "desbloqueados" and not it.get("tem", false):
			continue
		if filtro == "bloqueados" and it.get("tem", false):
			continue
		if filtro == "equipado" and not it.get("equipado", false):
			continue
		if raridade_id != "" and str(it.get("raridade", "comum")) != raridade_id:
			continue
		if q != "" and not q in _normalizar(str(it.get("nome", "")) + " " + str(it.get("como", ""))):
			continue
		out.append(it)
	if ordem == "nome":
		out.sort_custom(func(a, b): return _normalizar(str(a["nome"])) < _normalizar(str(b["nome"])))
	elif ordem == "raridade":
		var peso := {"comum": 0, "raro": 1, "epico": 2, "lendario": 3}
		out.sort_custom(func(a, b): return int(peso.get(str(a.get("raridade", "comum")), 0)) > int(peso.get(str(b.get("raridade", "comum")), 0)))
	return out


## Equipa (ou tira, se já estava) um item da categoria. Títulos: devolve o texto para
## accounts.set_title; o resto fica em prof["equip"]. Devolve {"ok", "msg", "titulo"?}.
static func equipar(p: Dictionary, categoria: String, it: Dictionary, titulo_atual: String) -> Dictionary:
	if not it.get("tem", false):
		return {"ok": false, "msg": "Bloqueado: " + str(it.get("como", ""))}
	if categoria == "titulos":
		var novo := "" if it.get("equipado", false) else str(it.get("nome_completo", it["nome"]))
		return {"ok": true, "titulo": novo, "msg": ("Título: " + novo) if novo != "" else "Sem título"}
	var chave: String = {"icones": "icone", "emotes": "emote", "skins": "skin", "molduras": "moldura", "adornos": "adorno"}.get(categoria, "")
	if categoria == "mercado":
		chave = str(it.get("tipo_mercado", ""))
	elif categoria == "skins":
		chave = str(it.get("vaga", "skin"))
	if chave == "":
		return {"ok": false, "msg": "Categoria sem itens ainda."}
	if not (p.get("equip") is Dictionary):
		p["equip"] = {}
	if it.get("equipado", false):
		p["equip"].erase(chave)
		return {"ok": true, "msg": "Tirou " + str(it["nome"])}
	p["equip"][chave] = str(it["id"])
	return {"ok": true, "msg": "Equipou " + str(it["nome"])}


## O que vai na rede e aparece para os outros (sala, partida, perfil).
static func visual(p: Dictionary) -> Dictionary:
	var eq: Dictionary = p.get("equip", {})
	return {"icone": str(eq.get("icone", "")), "emote": str(eq.get("emote", "")),
		"skin": str(eq.get("skin", "")), "moldura": str(eq.get("moldura", "")),
		"adorno": str(eq.get("adorno", ""))}


static func texto_emote(id: String) -> String:
	for e in EMOTES:
		if "emote_" + e[0] == id:
			return e[2]
	return ""


## Caminho da imagem de perfil ("" = retrato do herói favorito, como antes).
static func arte_icone(id: String) -> String:
	if id.begins_with("ico_") and not id.begins_with("ico_heroi_"):
		return DIR_CARTAS + id.trim_prefix("ico_") + ".png"
	return ""


static func heroi_icone(id: String) -> String:
	return id.trim_prefix("ico_heroi_") if id.begins_with("ico_heroi_") else ""


# ---------------------------------------------------------------- ouro por partida
## Ouro de uma partida de Caos ou Ascensão. rec: win, left, k, a, dur, dmg, rank (1 = 1º).
## p: perfil (lê e atualiza o contador do dia em p["ouro_dia"]). Devolve
## {"total": n, "parcelas": [[rótulo, valor], ...], "nota": texto}. Não credita nada.
static func ouro_partida(rec: Dictionary, p: Dictionary, data: String = "") -> Dictionary:
	var c: Dictionary = cfg().get("ouro_partida", {})
	var parcelas: Array = []
	if data == "":
		data = hoje()
	var dur := float(rec.get("dur", 0))
	var k := int(rec.get("k", 0))
	var a := int(rec.get("a", 0))
	if rec.get("left", false):
		return {"total": 0, "parcelas": [], "nota": "Desistência não paga ouro."}
	if dur < float(c.get("min_pago_s", 45)):
		return {"total": 0, "parcelas": [], "nota": "Partida curta demais para pagar ouro."}
	if k == 0 and a == 0 and float(rec.get("dmg", 0)) <= 0.0:
		return {"total": 0, "parcelas": [], "nota": "Sem dano, abate nem assistência (AFK): sem ouro."}
	var frac := clampf(dur / maxf(1.0, float(c.get("min_partida_s", 150))), 0.0, 1.0)
	parcelas.append(["Participação", int(round(float(c.get("participacao", 20)) * frac))])
	var rk := int(rec.get("rank", 0))
	if rec.get("win", false):
		parcelas.append(["Vitória", int(c.get("vitoria", 40))])
	elif rk == 2 or rk == 3:
		parcelas.append(["Top 3", int(c.get("top3", 15))])
	var ka := mini(k, int(c.get("abates_max", 12)))
	if ka > 0:
		parcelas.append(["Abates (%d)" % ka, ka * int(c.get("por_abate", 4))])
	var aa := mini(a, int(c.get("assistencias_max", 10)))
	if aa > 0:
		parcelas.append(["Assistências (%d)" % aa, aa * int(c.get("por_assistencia", 2))])
	var tp := mini(int(dur / maxf(1.0, float(c.get("tempo_passo_s", 30)))), int(c.get("tempo_max", 15)))
	if tp > 0:
		parcelas.append(["Tempo de partida", tp])
	var soma := 0
	for x in parcelas:
		soma += int(x[1])
	var teto := int(c.get("teto_partida", 140))
	var nota := ""
	if soma > teto:
		parcelas.append(["Teto da partida", teto - soma])
		soma = teto
	# rendimento decrescente no dia (contador guardado no perfil)
	var od: Dictionary = p.get("ouro_dia", {})
	var n_dia := int(od.get("n", 0)) if str(od.get("data", "")) == data else 0
	var fator := 1.0
	if n_dia >= int(c.get("partidas_dia_max", 30)):
		fator = float(c.get("fator_exausto", 0.2))
		nota = "Muitas partidas hoje: ouro reduzido."
	elif n_dia >= int(c.get("partidas_cheias_dia", 15)):
		fator = float(c.get("fator_cansado", 0.5))
		nota = "Depois de %d partidas no dia, o ouro cai pela metade." % int(c.get("partidas_cheias_dia", 15))
	if fator < 1.0:
		var reduzido := int(round(soma * fator))
		parcelas.append(["Limite do dia", reduzido - soma])
		soma = reduzido
	return {"total": maxi(0, soma), "parcelas": parcelas, "nota": nota}


## Credita o ouro da partida UMA vez: a mesma id_partida (reconexão, fim duplicado, reabrir)
## não paga de novo. Atualiza p (gold, ouro_dia, ouro_pagas). Devolve o detalhe (total 0 se já pago).
static func pagar_partida(p: Dictionary, rec: Dictionary, data: String = "") -> Dictionary:
	if data == "":
		data = hoje()
	var idp := str(rec.get("id_partida", ""))
	var pagas: Array = p.get("ouro_pagas", [])
	if idp != "" and idp in pagas:
		return {"total": 0, "parcelas": [], "nota": "Esta partida já foi paga.", "repetida": true}
	var det := ouro_partida(rec, p, data)
	p["gold"] = int(p.get("gold", 0)) + int(det["total"])
	if int(det["total"]) > 0 or not rec.get("left", false):
		var od: Dictionary = p.get("ouro_dia", {})
		if str(od.get("data", "")) != data:
			od = {"data": data, "n": 0}
		od["n"] = int(od["n"]) + 1
		p["ouro_dia"] = od
	if idp != "":
		pagas.append(idp)
		var mem := int(cfg().get("ouro_partida", {}).get("memoria_partidas", 60))
		while pagas.size() > mem:
			pagas.pop_front()
		p["ouro_pagas"] = pagas
	det["saldo"] = int(p["gold"])
	return det
