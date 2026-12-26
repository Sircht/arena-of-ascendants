extends RefCounted
# O QUE VEM NO BAÚ DE CARTAS. Tabela em data/bau_loot.json, uma por qualidade do baú.
#   sortear_qualidade ... quando o baú cai (nucleo/cartas.gd, bau_passo)
#   abrir ............... quando alguém abre: sorteia os itens e entrega as cartas
# Só o anfitrião sorteia. O desenho e a luz ficam em arena3d/bau_3d.gd.

const DADOS := "res://data/bau_loot.json"
const RARIDADES := ["comum", "rara", "lendaria", "maldita"]


# lê a tabela para g.BAU_LOOT. Devolve "" ou o texto do erro.
static func carregar(g) -> String:
	g.BAU_LOOT = {}
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(DADOS)) != OK:
		return "bau_loot.json: erro na linha %d (%s)" % [js.get_error_line(), js.get_error_message()]
	if not js.data is Dictionary or not js.data.get("qualidades") is Dictionary:
		return "bau_loot.json: falta \"qualidades\""
	g.BAU_LOOT = js.data["qualidades"]
	return ""


# lista de erros da tabela, em português (usada nos testes)
static func conferir(g) -> Array:
	var erros: Array = []
	for q in g.BAU_LOOT:
		var tab: Dictionary = g.BAU_LOOT[q]
		if float(tab.get("peso", -1.0)) < 0.0:
			erros.append("%s sem peso" % q)
		if int(tab.get("cartas", 0)) < 1:
			erros.append("%s não dá nenhuma carta" % q)
		var soma := 0.0
		for it in tab.get("itens", []):
			soma += float(it.get("chance", 0.0))
			if it.has("carta"):
				if g.card_by_id(str(it["carta"])).is_empty():
					erros.append("%s: carta \"%s\" não existe" % [q, it["carta"]])
			elif not str(it.get("raridade", "")) in RARIDADES:
				erros.append("%s: raridade \"%s\" não existe" % [q, it.get("raridade", "")])
		if absf(soma - 100.0) > 0.01:
			erros.append("%s: as chances somam %.1f, não 100" % [q, soma])
	return erros


# índice sorteado por peso, ou -1 quando nada pesa
static func _sorteio(pesos: Array) -> int:
	var tot := 0.0
	for p in pesos:
		tot += maxf(0.0, p)
	if tot <= 0.0:
		return -1
	var x := randf() * tot
	for i in range(pesos.size()):
		x -= maxf(0.0, pesos[i])
		if x < 0.0:
			return i
	return pesos.size() - 1


static func sortear_qualidade(g) -> String:
	var ids: Array = g.BAU_LOOT.keys()
	var pesos: Array = ids.map(func(q):
		var tab: Dictionary = g.BAU_LOOT[q]
		if g.rodada < int(tab.get("a_partir_da_rodada", 1)):
			return 0.0
		return float(tab.get("peso", 0.0)) + float(tab.get("peso_por_rodada", 0.0)) * maxf(0.0, g.rodada - 1))
	var i := _sorteio(pesos)
	return str(ids[i]) if i >= 0 else "comum"


# entrega o conteúdo do baú ao lutador e devolve as cartas que saíram
static func abrir(g, m, qualidade: String) -> Array:
	var tab: Dictionary = g.BAU_LOOT.get(qualidade, {})
	if tab.is_empty():
		return g.CARTAS.puxar_surpresa(g, m, 1)   # sem tabela: o sorteio geral de antes
	var out: Array = []
	for n in range(int(tab.get("cartas", 1))):
		var c := _um_item(g, m, tab.get("itens", []))
		if c.is_empty():
			break
		g.CARTAS.dar_surpresa(g, m, c)
		out.append(c)
	return out


static func _um_item(g, m, itens: Array) -> Dictionary:
	var restam := itens.duplicate()
	while not restam.is_empty():
		var i := _sorteio(restam.map(func(it): return float(it.get("chance", 0.0))))
		if i < 0:
			break
		var it: Dictionary = restam[i]
		var c := _carta(g, m, it)
		if not c.is_empty():
			return c
		restam.remove_at(i)   # nada serve para este herói agora: tenta outro item
	return {}


static func _carta(g, m, it: Dictionary) -> Dictionary:
	if it.has("carta"):
		var c: Dictionary = g.card_by_id(str(it["carta"]))
		return c if not c.is_empty() and g.CARTAS.serve(g, m, c) else {}
	return g.CARTAS.uma_surpresa(g, m, str(it.get("raridade", "")))
