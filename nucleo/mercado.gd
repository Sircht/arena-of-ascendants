extends RefCounted
# MERCADO DE JOGADORES (estilo Albion): os preços são feitos por quem compra e vende.
# - Ordens de VENDA (itens ficam guardados) e de COMPRA (o ouro fica guardado), com taxa para abrir a ordem.
# - Comprar/vender AGORA pega a melhor ordem do outro lado. Quem vende paga a taxa de venda.
# - Materiais caem nas partidas (accounts.gd -> record_match); cosméticos são fabricados na Oficina.
# Sem servidor: o livro de ordens fica em user://mercado.cfg, compartilhado pelas contas deste PC,
# e comerciantes BOT (marcados assim) mantêm o mercado com movimento. Para online, troque a seção ARMAZÉM.

const FILE := "user://mercado.cfg"
const MAX_ORDERS_MINE := 20
const BOT_NAMES := ["Garrick", "Selene", "Orvo", "Tamsin", "Bram", "Yara", "Corvin", "Lise"]
const HIST_MAX := 40
static var file_path := FILE   # o teste automático troca por um arquivo temporário

static var _cat := {}
static var _cfg := {}


# ---------------------------------------------------------------- catálogo
static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/itens.json"))
		_cfg = d if d is Dictionary else {}
	return _cfg


static func catalog(g) -> Dictionary:
	if not _cat.is_empty():
		return _cat
	var c := cfg()
	for m in c.get("materiais", []):
		var it: Dictionary = m.duplicate()
		it["tipo"] = "material"
		_cat[it["id"]] = it
	var rec: Dictionary = c.get("receitas", {})
	for s in g.UIH.UICITY.shop_items(g):
		var it: Dictionary = s.duplicate()
		it["receita"] = rec.get(it["id"], {"fragmento": 10, "ouro": 50})
		# valor de referência = custo dos materiais + ouro, com margem
		var v := 0.0
		for k in it["receita"]:
			v += float(it["receita"][k]) * (1.0 if k == "ouro" else float(_cat.get(k, {}).get("valor", 10)))
		it["valor"] = int(v * 1.2)
		_cat[it["id"]] = it
	return _cat


static func ids(g, cat_: String = "") -> Array:
	var out: Array = []
	for id in catalog(g):
		var t: String = catalog(g)[id]["tipo"]
		if cat_ == "" or (cat_ == "material" and t == "material") or (cat_ != "material" and t == cat_):
			out.append(id)
	return out


static func item(g, id: String) -> Dictionary:
	return catalog(g).get(id, {})


static func col(g, id: String) -> Color:
	var c: Array = item(g, id).get("cor", [1, 1, 1])
	return Color(c[0], c[1], c[2])


static func tax_sale() -> float:
	return float(cfg().get("taxa_venda", 0.04))


static func tax_order() -> float:
	return float(cfg().get("taxa_ordem", 0.025))


# ---------------------------------------------------------------- inventário e ouro (perfil da conta)
static func inv(p: Dictionary) -> Dictionary:
	if not p.has("inv") or not (p["inv"] is Dictionary):
		p["inv"] = {}
		# compras antigas da loja de preço fixo viram itens do inventário
		for id in p.get("owned", []):
			p["inv"][id] = int(p["inv"].get(id, 0)) + 1
	return p["inv"]


static func qty(g, id: String) -> int:
	return int(inv(g.prof).get(id, 0))


static func add_item(p: Dictionary, id: String, n: int) -> void:
	var iv := inv(p)
	iv[id] = maxi(0, int(iv.get(id, 0)) + n)
	if int(iv[id]) == 0:
		iv.erase(id)
		# vendeu a última unidade de um cosmético equipado: desequipa
		var eq: Dictionary = p.get("equip", {})
		for k in eq.keys():
			if eq[k] == id:
				eq.erase(k)
	p["owned"] = iv.keys()


static func save_me(g) -> void:
	if g.accounts != null and g.acc_name != "":
		g.accounts.save_profile(g.acc_name, g.prof)


# credita ouro/itens em qualquer dono de ordem (você, outra conta deste PC ou um BOT, que não guarda nada)
static func credit(g, owner: String, gold_: int, id: String = "", n: int = 0, note: String = "") -> void:
	if owner.begins_with("BOT:") or owner == "":
		return
	if owner.to_lower() == str(g.acc_name).to_lower():
		g.prof["gold"] = int(g.prof.get("gold", 0)) + gold_
		if id != "" and n > 0:
			add_item(g.prof, id, n)
		save_me(g)
	elif g.accounts != null and g.accounts.exists(owner):
		var p: Dictionary = g.accounts.get_profile(owner)
		p["gold"] = int(p.get("gold", 0)) + gold_
		if id != "" and n > 0:
			add_item(p, id, n)
		g.accounts.save_profile(owner, p)
	if note != "":
		notify(owner, note)


# ---------------------------------------------------------------- ARMAZÉM (livro de ordens local)
static var _mem := {}

# o livro fica em memória e só é lido do disco na primeira vez (ou depois de reset_cache)
static func reset_cache() -> void:
	_mem = {}


static func _load() -> Dictionary:
	if not _mem.is_empty():
		return _mem
	var cf := ConfigFile.new()
	cf.load(file_path)
	_mem = {"orders": cf.get_value("m", "orders", []), "hist": cf.get_value("m", "hist", {}), "next": int(cf.get_value("m", "next", 1)),
		"bot_t": int(cf.get_value("m", "bot_t", 0)), "avisos": cf.get_value("m", "avisos", {})}
	return _mem


static func _save(d: Dictionary) -> void:
	var cf := ConfigFile.new()
	for k in ["orders", "hist", "next", "bot_t", "avisos"]:
		cf.set_value("m", k, d[k])
	cf.save(file_path)
	_mem = d


static func notify(owner: String, s: String) -> void:
	var d := _load()
	var k := owner.to_lower()
	var a: Array = d["avisos"].get(k, [])
	a.append(s)
	d["avisos"][k] = a.slice(-8)
	_save(d)


# avisos guardados para a conta (ordens executadas enquanto ela estava fora); apaga depois de ler
static func take_notices(g) -> Array:
	var d := _load()
	var k := str(g.acc_name).to_lower()
	var a: Array = d["avisos"].get(k, [])
	if not a.is_empty():
		d["avisos"].erase(k)
		_save(d)
	return a


static func book(g, id: String) -> Array:
	var d := _load()
	var sells: Array = d["orders"].filter(func(o): return o["item"] == id and o["lado"] == "venda")
	var buys: Array = d["orders"].filter(func(o): return o["item"] == id and o["lado"] == "compra")
	sells.sort_custom(func(a, b): return a["preco"] < b["preco"])
	buys.sort_custom(func(a, b): return a["preco"] > b["preco"])
	return [sells, buys]


static func best(g, id: String) -> Array:
	var b := book(g, id)
	return [b[0][0]["preco"] if not b[0].is_empty() else 0, b[1][0]["preco"] if not b[1].is_empty() else 0]


static func history(id: String) -> Array:
	return _load()["hist"].get(id, [])


static func _trade(d: Dictionary, id: String, price: int, n: int) -> void:
	var h: Array = d["hist"].get(id, [])
	h.append([int(Time.get_unix_time_from_system()), price, n])
	d["hist"][id] = h.slice(-HIST_MAX)


static func my_orders(g) -> Array:
	var me := str(g.acc_name).to_lower()
	return _load()["orders"].filter(func(o): return str(o["dono"]).to_lower() == me)


static func is_mine(g, o: Dictionary) -> bool:
	return str(o["dono"]).to_lower() == str(g.acc_name).to_lower()


# ---------------------------------------------------------------- negociar
# Compra até n unidades pegando as ordens de venda mais baratas (no máximo a preço "limite"). Devolve [comprados, gasto].
static func buy_now(g, id: String, n: int, limit: int = 1 << 30) -> Array:
	var d := _load()
	var sells: Array = d["orders"].filter(func(o): return o["item"] == id and o["lado"] == "venda" and not is_mine(g, o) and o["preco"] <= limit)
	sells.sort_custom(func(a, b): return a["preco"] < b["preco"])
	var got := 0
	var spent := 0
	for o in sells:
		if got >= n:
			break
		var k: int = mini(n - got, int(o["qtd"]))
		var cost: int = k * int(o["preco"])
		if int(g.prof.get("gold", 0)) - spent < cost:
			k = (int(g.prof.get("gold", 0)) - spent) / int(o["preco"])
			cost = k * int(o["preco"])
		if k <= 0:
			break
		o["qtd"] = int(o["qtd"]) - k
		got += k
		spent += cost
		_trade(d, id, int(o["preco"]), k)
		var net := int(floor(cost * (1.0 - tax_sale())))
		credit_later(d, o["dono"], net, "", 0, "Vendeu %dx %s por %d de Prata (já com a taxa)." % [k, item(g, id).get("nome", id), net])
	d["orders"] = d["orders"].filter(func(o): return int(o["qtd"]) > 0)
	_save(d)
	_flush(g)
	if got > 0:
		g.prof["gold"] = int(g.prof.get("gold", 0)) - spent
		add_item(g.prof, id, got)
		save_me(g)
	if got > 0:
		g.TEL.ev(g, "market_buy", {"item": id, "qty": got, "gold": spent})
	return [got, spent]


# Vende até n unidades para as ordens de compra mais altas (no mínimo a preço "floor_"). Devolve [vendidos, recebido].
static func sell_now(g, id: String, n: int, floor_: int = 0) -> Array:
	n = mini(n, qty(g, id))
	var d := _load()
	var buys: Array = d["orders"].filter(func(o): return o["item"] == id and o["lado"] == "compra" and not is_mine(g, o) and o["preco"] >= floor_)
	buys.sort_custom(func(a, b): return a["preco"] > b["preco"])
	var sold := 0
	var got := 0
	for o in buys:
		if sold >= n:
			break
		var k: int = mini(n - sold, int(o["qtd"]))
		o["qtd"] = int(o["qtd"]) - k
		sold += k
		got += int(floor(k * int(o["preco"]) * (1.0 - tax_sale())))
		_trade(d, id, int(o["preco"]), k)
		# o ouro do comprador já estava guardado na ordem: ele só recebe o item
		credit_later(d, o["dono"], 0, id, k, "Sua ordem de compra recebeu %dx %s." % [k, item(g, id).get("nome", id)])
	d["orders"] = d["orders"].filter(func(o): return int(o["qtd"]) > 0)
	_save(d)
	_flush(g)
	if sold > 0:
		add_item(g.prof, id, -sold)
		g.prof["gold"] = int(g.prof.get("gold", 0)) + got
		save_me(g)
	if sold > 0:
		g.TEL.ev(g, "market_sell", {"item": id, "qty": sold, "gold": got})
	return [sold, got]


# pagamentos para outros donos ficam numa fila e são entregues depois de salvar o livro
static var _pending: Array = []

static func credit_later(d: Dictionary, owner: String, gold_: int, id: String, n: int, note: String) -> void:
	_pending.append([owner, gold_, id, n, note])


static func _flush(g) -> void:
	var p := _pending.duplicate()
	_pending.clear()
	for c in p:
		credit(g, c[0], c[1], c[2], c[3], "" if str(c[0]).to_lower() == str(g.acc_name).to_lower() else c[4])


# Cria ordem. Se cruzar com o outro lado, executa na hora o que der e o resto vira ordem. Devolve a mensagem.
static func place(g, lado: String, id: String, price: int, n: int) -> String:
	price = clampi(price, 1, 999999)
	if n <= 0:
		return "Escolha a quantidade."
	if my_orders(g).size() >= MAX_ORDERS_MINE:
		return "Você já tem %d ordens abertas. Cancele alguma." % MAX_ORDERS_MINE
	var nome: String = item(g, id).get("nome", id)
	var done := 0
	var msg := ""
	if lado == "compra":
		var r := buy_now(g, id, n, price)
		done = r[0]
		if done > 0:
			msg = "Comprou %dx na hora por %d. " % [done, r[1]]
	else:
		n = mini(n, qty(g, id))
		if n <= 0:
			return "Você não tem %s para vender." % nome
		var r := sell_now(g, id, n, price)
		done = r[0]
		if done > 0:
			msg = "Vendeu %dx na hora por %d. " % [done, r[1]]
	var left := n - done
	if left <= 0:
		return msg.strip_edges()
	var fee := maxi(1, int(ceil(price * left * tax_order())))
	var need := fee + (price * left if lado == "compra" else 0)
	if int(g.prof.get("gold", 0)) < need:
		return msg + "Falta Prata: a ordem precisa de %d (com taxa de %d)." % [need, fee]
	g.prof["gold"] = int(g.prof.get("gold", 0)) - need
	if lado == "venda":
		add_item(g.prof, id, -left)
	save_me(g)
	var d := _load()
	d["orders"].append({"id": d["next"], "item": id, "lado": lado, "preco": price, "qtd": left, "dono": g.acc_name, "t": int(Time.get_unix_time_from_system())})
	d["next"] = int(d["next"]) + 1
	_save(d)
	return msg + "Ordem de %s criada: %dx %s a %d (taxa %d)." % [lado, left, nome, price, fee]


static func cancel(g, oid: int) -> String:
	var d := _load()
	for o in d["orders"]:
		if int(o["id"]) == oid and is_mine(g, o):
			d["orders"].erase(o)
			_save(d)
			if o["lado"] == "compra":
				g.prof["gold"] = int(g.prof.get("gold", 0)) + int(o["preco"]) * int(o["qtd"])
			else:
				add_item(g.prof, o["item"], int(o["qtd"]))
			save_me(g)
			return "Ordem cancelada (a taxa de criação não volta)."
	return ""


# ---------------------------------------------------------------- oficina
static func can_craft(g, id: String) -> bool:
	var r: Dictionary = item(g, id).get("receita", {})
	for k in r:
		if k == "ouro":
			if int(g.prof.get("gold", 0)) < int(r[k]):
				return false
		elif qty(g, k) < int(r[k]):
			return false
	return not r.is_empty()


static func craft(g, id: String) -> String:
	if not can_craft(g, id):
		return "Faltam materiais ou Prata. Jogue partidas ou compre no mercado."
	var r: Dictionary = item(g, id)["receita"]
	for k in r:
		if k == "ouro":
			g.prof["gold"] = int(g.prof.get("gold", 0)) - int(r[k])
		else:
			add_item(g.prof, k, -int(r[k]))
	add_item(g.prof, id, 1)
	save_me(g)
	return "Fabricou %s! Equipe no Inventário ou venda no mercado." % item(g, id)["nome"]


# ---------------------------------------------------------------- comerciantes BOT
# Rodam pelo tempo real passado desde a última vez (no máximo 30 rodadas de uma vez).
static func tick_bots(g) -> void:
	var d := _load()
	var now := int(Time.get_unix_time_from_system())
	var steps := clampi((now - int(d["bot_t"])) / 20, 0, 30)
	if d["bot_t"] == 0:
		steps = 12
	if steps <= 0:
		return
	d["bot_t"] = now
	var r := RandomNumberGenerator.new()
	r.randomize()
	for s in range(steps):
		for id in catalog(g):
			var v := float(item(g, id).get("valor", 10))
			var mine: Array = d["orders"].filter(func(o): return o["item"] == id and str(o["dono"]).begins_with("BOT:"))
			# repõe ofertas dos BOTs (2 a 4 de cada lado)
			var nv := mine.filter(func(o): return o["lado"] == "venda").size()
			var nc := mine.filter(func(o): return o["lado"] == "compra").size()
			var stack := 1 if item(g, id)["tipo"] != "material" else r.randi_range(3, 25)
			if nv < 3:
				d["orders"].append({"id": d["next"], "item": id, "lado": "venda", "preco": maxi(1, int(v * r.randf_range(1.02, 1.4))), "qtd": stack,
					"dono": "BOT:" + BOT_NAMES[r.randi() % BOT_NAMES.size()], "t": now})
				d["next"] = int(d["next"]) + 1
			if nc < 3:
				d["orders"].append({"id": d["next"], "item": id, "lado": "compra", "preco": maxi(1, int(v * r.randf_range(0.6, 0.95))), "qtd": stack,
					"dono": "BOT:" + BOT_NAMES[r.randi() % BOT_NAMES.size()], "t": now})
				d["next"] = int(d["next"]) + 1
			# às vezes um BOT compra/vende de outro (gera histórico de preço)
			if r.randf() < 0.25:
				_trade(d, id, int(v * r.randf_range(0.85, 1.2)), r.randi_range(1, stack))
			# BOTs aceitam ordens de jogadores com preço razoável
			for o in d["orders"]:
				if str(o["dono"]).begins_with("BOT:") or o["item"] != id or int(o["qtd"]) <= 0:
					continue
				if o["lado"] == "venda" and o["preco"] <= v * r.randf_range(0.95, 1.3) and r.randf() < 0.3:
					var k := r.randi_range(1, int(o["qtd"]))
					o["qtd"] = int(o["qtd"]) - k
					_trade(d, id, int(o["preco"]), k)
					var net := int(floor(k * int(o["preco"]) * (1.0 - tax_sale())))
					credit_later(d, o["dono"], net, "", 0, "Um comerciante BOT comprou %dx %s: +%d de Prata." % [k, item(g, id)["nome"], net])
				elif o["lado"] == "compra" and o["preco"] >= v * r.randf_range(0.7, 1.05) and r.randf() < 0.3:
					var k := r.randi_range(1, int(o["qtd"]))
					o["qtd"] = int(o["qtd"]) - k
					_trade(d, id, int(o["preco"]), k)
					credit_later(d, o["dono"], 0, id, k, "Um comerciante BOT te vendeu %dx %s." % [k, item(g, id)["nome"]])
			# BOTs tiram ofertas velhas de vez em quando (o preço anda)
			if r.randf() < 0.15:
				for o in d["orders"]:
					if o["item"] == id and str(o["dono"]).begins_with("BOT:"):
						o["qtd"] = 0
						break
	d["orders"] = d["orders"].filter(func(o): return int(o["qtd"]) > 0)
	_save(d)
	# o que caiu para você aparece como aviso na cidade
	var mine_notes: Array = []
	for c in _pending:
		if str(c[0]).to_lower() == str(g.acc_name).to_lower():
			mine_notes.append(c[4])
	_flush(g)
	for s in mine_notes:
		g.UIH.UICITY.add_log(g, "", s, Color(1.0, 0.85, 0.4))


# ---------------------------------------------------------------- materiais das partidas
# chamado por accounts.record_match: sorteia o que caiu e já põe no inventário
static func roll_drops(p: Dictionary, rec: Dictionary) -> Dictionary:
	if rec.get("left", false):
		return {}
	var c := cfg()
	var win: bool = rec.get("win", false)
	var out := {}
	out["fragmento"] = randi_range(2, 4) + (2 if win else 0)
	var ess: String = c.get("essencia_do_heroi", {}).get(rec.get("hero", ""), "")
	if ess != "":
		out[ess] = randi_range(1, 2) + (1 if win else 0) + mini(2, int(rec.get("k", 0)) / 3)
	if randf() < (0.2 if win else 0.08):
		out["cristal"] = 1
	for id in out:
		add_item(p, id, int(out[id]))
	return out


# texto curto do que caiu (para a mensagem depois da partida)
static func drops_text(drops: Dictionary) -> String:
	var names := {}
	for m in cfg().get("materiais", []):
		names[m["id"]] = m["nome"]
	var parts: Array = []
	for id in drops:
		parts.append("%dx %s" % [int(drops[id]), names.get(id, id)])
	return ", ".join(parts)
