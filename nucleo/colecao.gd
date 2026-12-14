extends RefCounted
# COLEÇÃO, LOJA ROTATIVA e OURO POR PARTIDA (Caos e Ascensão).
#
# Reaproveita o que já existia, sem sistema paralelo:
#   - moeda: prof["gold"] (o ouro do Mercado de Pedraluz, accounts.gd -> record_match);
#   - títulos: conquistas, maestria, testers e ADM (nucleo/progress.gd -> titles) + títulos da Loja;
#     o título equipado continua a ser accounts.set_title / g.acc_title (vai na rede em my_info e no lutador);
#   - imagens de perfil: retratos dos 6 heróis (grátis) + arte das cartas (assets/ui/cartas, à venda);
#   - emotes: os 5 da cidade (interface/ui_city.gd -> EMOTES);
#   - Mercado: auras, cor do nome e balão (data/loja.json), equipados em prof["equip"] como antes.
# Skins e molduras ainda não têm conteúdo: a categoria existe e fica vazia, sem itens inventados.
#
# Escolhas guardadas no perfil da conta (accounts.save_profile): prof["equip"]["icone"|"emote"|
# "skin"|"moldura"], compras em prof["colecao"] (lista de ids). Tudo dados: data/colecao.json.

const PATH := "res://data/colecao.json"
const PRG := preload("res://nucleo/progress.gd")
const CATEGORIAS := ["titulos", "icones", "skins", "molduras", "emotes", "mercado"]
const NOME_CATEGORIA := {"titulos": "TÍTULOS", "icones": "IMAGENS DE PERFIL", "skins": "SKINS",
	"molduras": "MOLDURAS", "emotes": "EMOTES", "mercado": "MERCADO"}
const HEROIS := ["war", "arc", "mag", "dk", "brom", "ves"]
const EMOTES := [["gg", "/gg", "GG!"], ["acenar", "/acenar", "o/"], ["dancar", "/dancar", "~ ~"],
	["rir", "/rir", "kkk"], ["raiva", "/raiva", "!!"]]
const DIR_CARTAS := "res://assets/ui/cartas/"

static var _cfg := {}
static var _catalogo: Array = []


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var js := JSON.new()
		if FileAccess.file_exists(PATH) and js.parse(FileAccess.get_file_as_string(PATH)) == OK and js.data is Dictionary:
			_cfg = js.data
	return _cfg


static func recarregar() -> void:
	_cfg = {}
	_catalogo = []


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
	return id.begins_with("ico_heroi_") or id in compras(p)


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
		_:
			pass   # skins e molduras: sem conteúdo ainda
	return out


## Equipa (ou tira, se já estava) um item da categoria. Títulos: devolve o texto para
## accounts.set_title; o resto fica em prof["equip"]. Devolve {"ok", "msg", "titulo"?}.
static func equipar(p: Dictionary, categoria: String, it: Dictionary, titulo_atual: String) -> Dictionary:
	if not it.get("tem", false):
		return {"ok": false, "msg": "Bloqueado: " + str(it.get("como", ""))}
	if categoria == "titulos":
		var novo := "" if it.get("equipado", false) else str(it["nome"])
		return {"ok": true, "titulo": novo, "msg": ("Título: " + novo) if novo != "" else "Sem título"}
	var chave: String = {"icones": "icone", "emotes": "emote", "skins": "skin", "molduras": "moldura"}.get(categoria, "")
	if categoria == "mercado":
		chave = str(it.get("tipo_mercado", ""))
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
		"skin": str(eq.get("skin", "")), "moldura": str(eq.get("moldura", ""))}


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
