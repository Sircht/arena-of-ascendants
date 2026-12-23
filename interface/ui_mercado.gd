extends RefCounted
# TELA DO MERCADO DE PEDRALUZ (aberta pela Mira na cidade). Regras em mercado.gd.
# Abas: MERCADO (livro de ordens, comprar/vender agora, criar ordens), OFICINA (fabricar cosméticos),
# INVENTÁRIO (seus itens, equipar) e ORDENS (suas ordens abertas, cancelar).

const UI := preload("res://interface/ui.gd")
const MERC := preload("res://nucleo/mercado.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const GREEN := Color(0.45, 0.95, 0.55)
const RED := Color(1.0, 0.5, 0.42)
const DIM := Color(0.62, 0.6, 0.58)
const P := Rect2(30, 76, 900, 484)
const TABS := [["mercado", "MERCADO"], ["oficina", "OFICINA"], ["inv", "INVENTÁRIO"], ["ordens", "MINHAS ORDENS"]]
const CATS := [["", "TUDO"], ["material", "MATERIAIS"], ["aura", "AURAS"], ["nome", "NOMES"], ["balao", "BALÕES"]]
const LIST_ROWS := 10


static func st(g) -> Dictionary:
	if not g.city.has("mk"):
		g.city["mk"] = {"tab": "mercado", "sel": "fragmento", "cat": "", "qty": 1, "price": 0, "scroll": 0}
	return g.city["mk"]


static func city(g):
	return g.UIH.UICITY


static func on_open(g) -> void:
	MERC.tick_bots(g)
	for s in MERC.take_notices(g):
		city(g).add_log(g, "", s, Color(1.0, 0.85, 0.4))
	var s := st(g)
	set_sel(g, str(s["sel"]))


static func set_sel(g, id: String) -> void:
	var s := st(g)
	s["sel"] = id
	s["qty"] = 1
	var b := MERC.best(g, id)
	s["price"] = int(b[0]) if b[0] > 0 else int(MERC.item(g, id).get("valor", 10))


static func close_rect() -> Rect2:
	return Rect2(P.end.x - 34.0, P.position.y + 8.0, 26.0, 26.0)


static func tab_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 372.0 + i * 120.0, P.position.y + 14.0, 116.0, 26.0)


# ---------------------------------------------------------------- ícones
static func icon(g, id: String, c: Vector2, sz: float = 1.0) -> void:
	var it := MERC.item(g, id)
	var col := MERC.col(g, id)
	var t: float = Time.get_ticks_msec() / 1000.0
	match str(it.get("tipo", "")):
		"material":
			if id == "fragmento":
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -4) * sz, c + Vector2(2, -9) * sz, c + Vector2(8, 1) * sz, c + Vector2(-1, 8) * sz]), col.darkened(0.25))
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -3) * sz, c + Vector2(2, -6) * sz, c + Vector2(4, 0) * sz]), col.lightened(0.3))
			elif id == "cristal":
				var r := (9.0 + sin(t * 3.0)) * sz
				g.draw_circle(c, r * 1.3, Color(col, 0.18))
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.3), c + Vector2(r * 0.7, 0), c + Vector2(0, r * 1.3), c + Vector2(-r * 0.7, 0)]), col)
				g.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.3), c + Vector2(r * 0.25, 0), c + Vector2(0, r * 0.4)]), Color(1, 1, 0.9, 0.8))
			else:
				g.draw_circle(c, 9.0 * sz, Color(col, 0.2))
				g.draw_circle(c, 6.0 * sz, col.darkened(0.2))
				g.draw_circle(c + Vector2(-2, -2) * sz, 2.5 * sz, col.lightened(0.5))
		_:
			city(g).preview(g, it, c, t, sz)


static func gold_tag(g, v: int, pos: Vector2, size: int = 12, col: Color = Color(1, 0.9, 0.55)) -> void:
	city(g).coin(g, pos + Vector2(6, -4))
	UI.text(g, UI.num(v), pos + Vector2(16, 0), size, col, HORIZONTAL_ALIGNMENT_LEFT, -1, true)


static func owner_name(g, o: Dictionary) -> String:
	var d := str(o["dono"])
	if d.begins_with("BOT:"):
		return d.substr(4) + " (BOT)"
	if MERC.is_mine(g, o):
		return "você"
	return d


# ---------------------------------------------------------------- desenho
static func draw(g, mp: Vector2) -> void:
	var s := st(g)
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0, 0, 0, 0.5))
	UI.panel_bg(g, P)
	UI.deco_frame(g, P)
	UI.text_serif(g, "MERCADO DE PEDRALUZ", Vector2(P.position.x + 20.0, P.position.y + 30.0), 18, GOLD)
	city(g).coin(g, Vector2(P.position.x + 28.0, P.position.y + 48.0))
	UI.text(g, UI.num(city(g).gold(g)) + " de Prata", Vector2(P.position.x + 40.0, P.position.y + 53.0), 13, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for i in range(TABS.size()):
		var on: bool = s["tab"] == TABS[i][0]
		var lbl: String = TABS[i][1]
		if TABS[i][0] == "ordens":
			lbl += " (%d)" % MERC.my_orders(g).size()
		city(g).button(g, tab_rect(i), lbl, mp, Color(1, 0.85, 0.45) if on else Color(0.6, 0.5, 0.35))
		if on:
			g.draw_rect(Rect2(tab_rect(i).position.x, tab_rect(i).end.y + 2.0, tab_rect(i).size.x, 2.0), GOLD)
	city(g).button(g, close_rect(), "X", mp, Color(0.9, 0.4, 0.35))
	match str(s["tab"]):
		"mercado":
			draw_market(g, mp)
		"oficina":
			draw_workshop(g, mp)
		"inv":
			draw_inv(g, mp)
		"ordens":
			draw_orders(g, mp)


# ---- MERCADO
static func cat_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 16.0 + i * 66.0, P.position.y + 66.0, 62.0, 22.0)


static func row_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 16.0, P.position.y + 112.0 + i * 33.0, 326.0, 31.0)


static func list_ids(g) -> Array:
	return MERC.ids(g, str(st(g)["cat"]))


static func draw_market(g, mp: Vector2) -> void:
	var s := st(g)
	for i in range(CATS.size()):
		var on: bool = s["cat"] == CATS[i][0]
		var r := cat_rect(i)
		g.draw_rect(r, Color(0.35, 0.26, 0.12, 0.95) if on else Color(0.08, 0.07, 0.09, 0.95))
		g.draw_rect(r, GOLD if on or r.has_point(mp) else Color(0.32, 0.28, 0.24), false, 1.0)
		UI.text(g, CATS[i][1], Vector2(r.position.x, r.position.y + 15.0), 9, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	var x0 := P.position.x + 16.0
	UI.text(g, "ITEM", Vector2(x0 + 34.0, P.position.y + 106.0), 10, DIM)
	UI.text(g, "VENDEM A", Vector2(x0 + 196.0, P.position.y + 106.0), 10, DIM)
	UI.text(g, "COMPRAM A", Vector2(x0 + 262.0, P.position.y + 106.0), 10, DIM)
	var ids := list_ids(g)
	s["scroll"] = clampi(int(s["scroll"]), 0, maxi(0, ids.size() - LIST_ROWS))
	for i in range(mini(LIST_ROWS, ids.size() - int(s["scroll"]))):
		var id: String = ids[i + int(s["scroll"])]
		var r := row_rect(i)
		var sel: bool = id == s["sel"]
		g.draw_rect(r, Color(0.2, 0.15, 0.08, 0.95) if sel else (Color(0.11, 0.1, 0.11, 0.95) if r.has_point(mp) else Color(0.06, 0.055, 0.07, 0.9)))
		if sel:
			g.draw_rect(r, GOLD, false, 1.0)
		icon(g, id, Vector2(r.position.x + 16.0, r.get_center().y), 0.8)
		UI.text(g, MERC.item(g, id).get("nome", id), Vector2(r.position.x + 34.0, r.position.y + 14.0), 11, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 150.0, true)
		var q := MERC.qty(g, id)
		UI.text(g, ("você tem %d" % q) if q > 0 else "—", Vector2(r.position.x + 34.0, r.position.y + 27.0), 9, GREEN if q > 0 else DIM)
		var b := MERC.best(g, id)
		UI.text(g, UI.num(b[0]) if b[0] > 0 else "—", Vector2(r.position.x + 180.0, r.position.y + 20.0), 12, Color(1, 0.75, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 70.0, true)
		UI.text(g, UI.num(b[1]) if b[1] > 0 else "—", Vector2(r.position.x + 250.0, r.position.y + 20.0), 12, Color(0.6, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 74.0, true)
	if ids.size() > LIST_ROWS:
		UI.text(g, "role a lista com a rodinha (%d/%d)" % [int(s["scroll"]) + LIST_ROWS, ids.size()], Vector2(x0, P.end.y - 14.0), 9, DIM, HORIZONTAL_ALIGNMENT_CENTER, 326.0)
	draw_detail(g, mp)


static func ctl(name_: String) -> Rect2:
	var x := P.position.x + 362.0
	var y := P.position.y + 350.0
	match name_:
		"q-": return Rect2(x + 52.0, y, 26.0, 24.0)
		"q+": return Rect2(x + 128.0, y, 26.0, 24.0)
		"qmax": return Rect2(x + 158.0, y, 40.0, 24.0)
		"p-10": return Rect2(x + 270.0, y, 32.0, 24.0)
		"p-1": return Rect2(x + 304.0, y, 26.0, 24.0)
		"p+1": return Rect2(x + 396.0, y, 26.0, 24.0)
		"p+10": return Rect2(x + 424.0, y, 32.0, 24.0)
		"pbest": return Rect2(x + 460.0, y, 62.0, 24.0)
		"buy": return Rect2(x, y + 36.0, 256.0, 30.0)
		"sell": return Rect2(x + 266.0, y + 36.0, 256.0, 30.0)
		"obuy": return Rect2(x, y + 72.0, 256.0, 30.0)
		"osell": return Rect2(x + 266.0, y + 72.0, 256.0, 30.0)
	return Rect2()


# custo de comprar n agora (andando pelo livro), ou [0,0] se não há vendas
static func quote_buy(g, id: String, n: int) -> Array:
	var got := 0
	var cost := 0
	for o in MERC.book(g, id)[0]:
		if MERC.is_mine(g, o):
			continue
		var k: int = mini(n - got, int(o["qtd"]))
		got += k
		cost += k * int(o["preco"])
		if got >= n:
			break
	return [got, cost]


static func quote_sell(g, id: String, n: int) -> Array:
	var got := 0
	var val := 0
	for o in MERC.book(g, id)[1]:
		if MERC.is_mine(g, o):
			continue
		var k: int = mini(n - got, int(o["qtd"]))
		got += k
		val += k * int(o["preco"])
		if got >= n:
			break
	return [got, int(floor(val * (1.0 - MERC.tax_sale())))]


static func draw_detail(g, mp: Vector2) -> void:
	var s := st(g)
	var id := str(s["sel"])
	var it := MERC.item(g, id)
	var x := P.position.x + 362.0
	var y := P.position.y + 62.0
	var w := 522.0
	g.draw_rect(Rect2(x - 8.0, y - 4.0, w + 16.0, P.end.y - y - 8.0), Color(0, 0, 0, 0.25))
	icon(g, id, Vector2(x + 22.0, y + 24.0), 1.5)
	UI.text_serif(g, it.get("nome", id), Vector2(x + 50.0, y + 22.0), 17, MERC.col(g, id).lerp(Color.WHITE, 0.4))
	var tipo := {"material": "Material", "aura": "Aura (cosmético)", "nome": "Cor do nome (cosmético)", "balao": "Balão de chat (cosmético)"}
	UI.text(g, "%s  ·  você tem %d" % [tipo.get(str(it.get("tipo", "")), ""), MERC.qty(g, id)], Vector2(x + 50.0, y + 38.0), 11, DIM)
	g.draw_multiline_string(ThemeDB.fallback_font, Vector2(x + 50.0, y + 53.0), UI.IDIOMA.t(str(it.get("desc", ""))), HORIZONTAL_ALIGNMENT_LEFT, w - 60.0, 10, 1, Color(0.8, 0.77, 0.72))
	# livro de ordens
	var b := MERC.book(g, id)
	var by := y + 72.0
	UI.text(g, "À VENDA (mais baratas)", Vector2(x, by), 11, Color(1, 0.75, 0.55), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	UI.text(g, "PEDIDOS DE COMPRA (maiores)", Vector2(x + 266.0, by), 11, Color(0.6, 0.9, 1.0), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for side in range(2):
		var arr: Array = b[side]
		var bx := x + side * 266.0
		for i in range(5):
			var r := Rect2(bx, by + 8.0 + i * 21.0, 256.0, 19.0)
			g.draw_rect(r, Color(0.08, 0.07, 0.09, 0.85) if i % 2 == 0 else Color(0.05, 0.05, 0.06, 0.85))
			if i >= arr.size():
				if i == 0:
					UI.text(g, "ninguém %s ainda" % ("vendendo" if side == 0 else "comprando"), Vector2(r.position.x + 8.0, r.position.y + 14.0), 10, DIM)
				continue
			var o: Dictionary = arr[i]
			var mine := MERC.is_mine(g, o)
			gold_tag(g, int(o["preco"]), Vector2(r.position.x + 4.0, r.position.y + 14.0), 11, Color(1, 0.75, 0.55) if side == 0 else Color(0.6, 0.9, 1.0))
			UI.text(g, "x%d" % int(o["qtd"]), Vector2(r.position.x + 82.0, r.position.y + 14.0), 11, Color(0.9, 0.9, 0.9))
			UI.text(g, owner_name(g, o), Vector2(r.position.x + 124.0, r.position.y + 14.0), 10, GREEN if mine else DIM, HORIZONTAL_ALIGNMENT_LEFT, 128.0)
		if arr.size() > 5:
			UI.text(g, "+%d ordens" % (arr.size() - 5), Vector2(bx, by + 124.0), 9, DIM)
	# histórico de preço
	var hr := Rect2(x, by + 132.0, w, 70.0)
	draw_history(g, id, hr)
	# controles
	var cy := ctl("q-").position.y
	UI.text(g, "QTD", Vector2(x, cy + 16.0), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	city(g).button(g, ctl("q-"), "-", mp)
	UI.text(g, str(int(s["qty"])), Vector2(x + 80.0, cy + 17.0), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 46.0, true)
	city(g).button(g, ctl("q+"), "+", mp)
	city(g).button(g, ctl("qmax"), "TUDO", mp, GOLD, MERC.qty(g, id) > 0)
	UI.text(g, "PREÇO", Vector2(x + 222.0, cy + 16.0), 11, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	city(g).button(g, ctl("p-10"), "-10", mp)
	city(g).button(g, ctl("p-1"), "-1", mp)
	g.draw_rect(Rect2(x + 332.0, cy, 62.0, 24.0), Color(0.04, 0.04, 0.05))
	g.draw_rect(Rect2(x + 332.0, cy, 62.0, 24.0), Color(0.45, 0.38, 0.25), false, 1.0)
	UI.text(g, UI.num(int(s["price"])), Vector2(x + 332.0, cy + 17.0), 14, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 62.0, true)
	city(g).button(g, ctl("p+1"), "+1", mp)
	city(g).button(g, ctl("p+10"), "+10", mp)
	city(g).button(g, ctl("pbest"), "SUGERIR", mp)
	var n := int(s["qty"])
	var qb := quote_buy(g, id, n)
	var qs := quote_sell(g, id, mini(n, MERC.qty(g, id)))
	city(g).button(g, ctl("buy"), "COMPRAR AGORA  %dx por %s" % [qb[0], UI.num(qb[1])] if qb[0] > 0 else "COMPRAR AGORA (sem ofertas)", mp, Color(1, 0.75, 0.5), qb[0] > 0 and qb[1] <= city(g).gold(g))
	city(g).button(g, ctl("sell"), "VENDER AGORA  %dx por %s" % [qs[0], UI.num(qs[1])] if qs[0] > 0 else "VENDER AGORA", mp, Color(0.55, 0.85, 1.0), qs[0] > 0)
	var price := int(s["price"])
	var fee := maxi(1, int(ceil(price * n * MERC.tax_order())))
	city(g).button(g, ctl("obuy"), "ORDEM DE COMPRA  %dx a %s" % [n, UI.num(price)], mp, Color(1, 0.75, 0.5), city(g).gold(g) >= price * n + fee)
	city(g).button(g, ctl("osell"), "ORDEM DE VENDA  %dx a %s" % [n, UI.num(price)], mp, Color(0.55, 0.85, 1.0), MERC.qty(g, id) >= n)
	UI.text(g, "Taxa para abrir ordem: %s (%.1f%%)  ·  quem vende paga %d%% na venda  ·  ordens ficam abertas até alguém aceitar ou você cancelar" % [UI.num(fee), MERC.tax_order() * 100.0, int(round(MERC.tax_sale() * 100.0))],
		Vector2(x, P.end.y - 14.0), 9, DIM, HORIZONTAL_ALIGNMENT_LEFT, w)


static func draw_history(g, id: String, r: Rect2) -> void:
	g.draw_rect(r, Color(0.03, 0.03, 0.04, 0.9))
	g.draw_rect(r, Color(0.25, 0.22, 0.2), false, 1.0)
	var h := MERC.history(id)
	UI.text(g, "PREÇOS DAS ÚLTIMAS VENDAS", Vector2(r.position.x + 6.0, r.position.y + 13.0), 9, DIM)
	if h.size() < 2:
		UI.text(g, "ainda sem histórico", Vector2(r.position.x, r.get_center().y + 6.0), 10, DIM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		return
	var lo := 1 << 30
	var hi := 0
	for e in h:
		lo = mini(lo, int(e[1]))
		hi = maxi(hi, int(e[1]))
	var span := maxf(1.0, float(hi - lo))
	var pts := PackedVector2Array()
	var ir := Rect2(r.position.x + 8.0, r.position.y + 18.0, r.size.x - 70.0, r.size.y - 26.0)
	for i in range(h.size()):
		var px := ir.position.x + ir.size.x * float(i) / float(h.size() - 1)
		var py := ir.end.y - ir.size.y * (float(h[i][1]) - lo) / span
		pts.append(Vector2(px, py))
	var fill := pts.duplicate()
	fill.append(Vector2(ir.end.x, ir.end.y))
	fill.append(Vector2(ir.position.x, ir.end.y))
	g.draw_colored_polygon(fill, Color(GOLD, 0.12))
	g.draw_polyline(pts, GOLD, 1.5, true)
	g.draw_circle(pts[pts.size() - 1], 3.0, Color(1, 0.9, 0.55))
	var last := int(h[h.size() - 1][1])
	var sum := 0.0
	for e in h:
		sum += float(e[1])
	UI.text(g, "última %s" % UI.num(last), Vector2(ir.end.x + 6.0, r.position.y + 30.0), 10, Color(1, 0.9, 0.55))
	UI.text(g, "média %d" % int(sum / h.size()), Vector2(ir.end.x + 6.0, r.position.y + 46.0), 10, DIM)
	UI.text(g, "%d–%d" % [lo, hi], Vector2(ir.end.x + 6.0, r.position.y + 62.0), 10, DIM)


# ---- OFICINA
static func craft_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 16.0 + (i % 3) * 292.0, P.position.y + 92.0 + int(i / 3) * 96.0, 284.0, 90.0)


static func craft_btn(i: int) -> Rect2:
	var r := craft_rect(i)
	return Rect2(r.end.x - 84.0, r.end.y - 26.0, 78.0, 20.0)


static func cosmetics(g) -> Array:
	return MERC.ids(g).filter(func(id): return MERC.item(g, id)["tipo"] != "material")


static func draw_workshop(g, mp: Vector2) -> void:
	UI.text(g, "Fabrique cosméticos com materiais que caem nas partidas (cada herói dá a sua essência). Depois use ou venda no mercado.",
		Vector2(P.position.x, P.position.y + 78.0), 11, Color(0.85, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
	var ids := cosmetics(g)
	for i in range(mini(12, ids.size())):
		var id: String = ids[i]
		var it := MERC.item(g, id)
		var r := craft_rect(i)
		var ok := MERC.can_craft(g, id)
		g.draw_rect(r, Color(0.1, 0.09, 0.1, 0.95) if r.has_point(mp) else Color(0.06, 0.055, 0.07, 0.95))
		g.draw_rect(r, MERC.col(g, id).darkened(0.1) if ok else Color(0.3, 0.26, 0.22), false, 1.5)
		icon(g, id, Vector2(r.position.x + 30.0, r.position.y + 42.0), 0.9)
		UI.text(g, it["nome"], Vector2(r.position.x + 62.0, r.position.y + 18.0), 12, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 200.0, true)
		var q := MERC.qty(g, id)
		if q > 0:
			UI.text(g, "tem %d" % q, Vector2(r.end.x - 60.0, r.position.y + 18.0), 10, GREEN, HORIZONTAL_ALIGNMENT_RIGHT, 52.0)
		var ry := r.position.y + 36.0
		var k := 0
		var rec: Dictionary = it.get("receita", {})
		for m in rec:
			var need := int(rec[m])
			var have: int = city(g).gold(g) if m == "ouro" else MERC.qty(g, m)
			var px := r.position.x + 62.0 + (k % 2) * 104.0
			var py := ry + int(k / 2) * 16.0
			if m == "ouro":
				city(g).coin(g, Vector2(px + 5.0, py + 6.0))
			else:
				icon(g, m, Vector2(px + 5.0, py + 6.0), 0.55)
			UI.text(g, "%d/%d %s" % [mini(have, need), need, "" if m == "ouro" else str(MERC.item(g, m).get("nome", m)).split(" ")[-1]],
				Vector2(px + 14.0, py + 10.0), 10, GREEN if have >= need else RED, HORIZONTAL_ALIGNMENT_LEFT, 90.0)
			k += 1
		city(g).button(g, craft_btn(i), "FABRICAR", mp, GOLD, ok)


# ---- INVENTÁRIO
static func inv_rect(i: int) -> Rect2:
	return Rect2(P.position.x + 16.0 + (i % 4) * 218.0, P.position.y + 92.0 + int(i / 4) * 62.0, 212.0, 56.0)


static func inv_btn(i: int, k: int) -> Rect2:
	var r := inv_rect(i)
	return Rect2(r.end.x - 66.0 - k * 64.0, r.end.y - 24.0, 60.0, 18.0)


static func inv_ids(g) -> Array:
	var out: Array = []
	for id in MERC.ids(g):
		if MERC.qty(g, id) > 0:
			out.append(id)
	return out


static func draw_inv(g, mp: Vector2) -> void:
	var ids := inv_ids(g)
	UI.text(g, "Seus itens. Materiais caem nas partidas; cosméticos você fabrica ou compra de outros jogadores.",
		Vector2(P.position.x, P.position.y + 78.0), 11, Color(0.85, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
	if ids.is_empty():
		UI.text(g, "Inventário vazio. Jogue uma partida para ganhar materiais.", Vector2(P.position.x, P.get_center().y), 14, DIM, HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
		return
	var eq: Dictionary = g.prof.get("equip", {})
	for i in range(mini(28, ids.size())):
		var id: String = ids[i]
		var it := MERC.item(g, id)
		var r := inv_rect(i)
		g.draw_rect(r, Color(0.1, 0.09, 0.1, 0.95) if r.has_point(mp) else Color(0.06, 0.055, 0.07, 0.95))
		var on: bool = str(eq.get(str(it["tipo"]), "")) == id
		g.draw_rect(r, GREEN if on else Color(0.3, 0.26, 0.22), false, 1.5)
		icon(g, id, Vector2(r.position.x + 22.0, r.get_center().y), 0.9)
		UI.text(g, it["nome"], Vector2(r.position.x + 44.0, r.position.y + 17.0), 11, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 120.0, true)
		UI.text(g, "x%d" % MERC.qty(g, id), Vector2(r.end.x - 44.0, r.position.y + 17.0), 12, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, 38.0, true)
		city(g).button(g, inv_btn(i, 0), "VENDER", mp, Color(0.55, 0.85, 1.0))
		if it["tipo"] != "material":
			city(g).button(g, inv_btn(i, 1), "TIRAR" if on else "EQUIPAR", mp, GREEN if on else GOLD)


# ---- MINHAS ORDENS
static func ord_row(i: int) -> Rect2:
	return Rect2(P.position.x + 16.0, P.position.y + 100.0 + i * 34.0, P.size.x - 32.0, 30.0)


static func draw_orders(g, mp: Vector2) -> void:
	var os := MERC.my_orders(g)
	UI.text(g, "Ordens abertas: a Prata (compra) ou os itens (venda) ficam guardados até alguém aceitar. Cancelar devolve tudo, menos a taxa.",
		Vector2(P.position.x, P.position.y + 78.0), 11, Color(0.85, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
	if os.is_empty():
		UI.text(g, "Nenhuma ordem aberta.", Vector2(P.position.x, P.get_center().y), 14, DIM, HORIZONTAL_ALIGNMENT_CENTER, P.size.x)
		return
	for i in range(mini(11, os.size())):
		var o: Dictionary = os[i]
		var r := ord_row(i)
		g.draw_rect(r, Color(0.08, 0.07, 0.09, 0.9))
		var buy: bool = o["lado"] == "compra"
		UI.text(g, "COMPRA" if buy else "VENDA", Vector2(r.position.x + 10.0, r.position.y + 20.0), 11, Color(1, 0.75, 0.5) if buy else Color(0.55, 0.85, 1.0), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		icon(g, o["item"], Vector2(r.position.x + 92.0, r.get_center().y), 0.8)
		UI.text(g, MERC.item(g, o["item"]).get("nome", o["item"]), Vector2(r.position.x + 110.0, r.position.y + 20.0), 12, Color(1, 0.95, 0.85))
		UI.text(g, "%dx" % int(o["qtd"]), Vector2(r.position.x + 330.0, r.position.y + 20.0), 12, Color.WHITE)
		gold_tag(g, int(o["preco"]), Vector2(r.position.x + 390.0, r.position.y + 20.0))
		var b := MERC.best(g, o["item"])
		var top := int(b[1] if buy else b[0]) == int(o["preco"])
		UI.text(g, "melhor preço" if top else "superada", Vector2(r.position.x + 500.0, r.position.y + 20.0), 10, GREEN if top else RED)
		city(g).button(g, Rect2(r.end.x - 96.0, r.position.y + 5.0, 88.0, 20.0), "CANCELAR", mp, Color(0.9, 0.45, 0.4))


# ---------------------------------------------------------------- cliques
static func click(g, mp: Vector2) -> void:
	var s := st(g)
	if close_rect().has_point(mp) or not P.has_point(mp):
		city(g).close_panel(g)
		return
	for i in range(TABS.size()):
		if tab_rect(i).has_point(mp):
			s["tab"] = TABS[i][0]
			g.sfx.play("click", -4.0)
			return
	match str(s["tab"]):
		"mercado":
			market_click(g, mp)
		"oficina":
			var ids := cosmetics(g)
			for i in range(mini(12, ids.size())):
				if craft_btn(i).has_point(mp):
					var msg := MERC.craft(g, ids[i])
					city(g).toast(g, msg)
					if msg.begins_with("Fabricou"):
						g.sfx.play("lockin")
						city(g).fx_poof(g, g.city["me"]["x"], g.city["me"]["y"], MERC.col(g, ids[i]))
					return
		"inv":
			var ids := inv_ids(g)
			for i in range(mini(28, ids.size())):
				var id: String = ids[i]
				if inv_btn(i, 0).has_point(mp):
					s["tab"] = "mercado"
					s["cat"] = ""
					set_sel(g, id)
					var b := MERC.best(g, id)
					if b[1] > 0:
						s["price"] = int(b[1])
					return
				var it := MERC.item(g, id)
				if it["tipo"] != "material" and inv_btn(i, 1).has_point(mp):
					var eq: Dictionary = g.prof.get("equip", {})
					if str(eq.get(str(it["tipo"]), "")) == id:
						eq.erase(it["tipo"])
						city(g).toast(g, "%s guardado." % it["nome"])
					else:
						eq[it["tipo"]] = id
						city(g).toast(g, "%s equipado!" % it["nome"])
						city(g).fx_poof(g, g.city["me"]["x"], g.city["me"]["y"], MERC.col(g, id))
					g.prof["equip"] = eq
					MERC.save_me(g)
					g.sfx.play("click")
					return
		"ordens":
			var os := MERC.my_orders(g)
			for i in range(mini(11, os.size())):
				var r := ord_row(i)
				if Rect2(r.end.x - 96.0, r.position.y + 5.0, 88.0, 20.0).has_point(mp):
					city(g).toast(g, MERC.cancel(g, int(os[i]["id"])))
					g.sfx.play("click")
					return


static func market_click(g, mp: Vector2) -> void:
	var s := st(g)
	for i in range(CATS.size()):
		if cat_rect(i).has_point(mp):
			s["cat"] = CATS[i][0]
			s["scroll"] = 0
			var ids := list_ids(g)
			if not ids.is_empty() and not ids.has(s["sel"]):
				set_sel(g, ids[0])
			g.sfx.play("click", -4.0)
			return
	var ids := list_ids(g)
	for i in range(mini(LIST_ROWS, ids.size() - int(s["scroll"]))):
		if row_rect(i).has_point(mp):
			set_sel(g, ids[i + int(s["scroll"])])
			g.sfx.play("click", -4.0)
			return
	var id := str(s["sel"])
	var n := int(s["qty"])
	var steps := {"q-": -1, "q+": 1, "p-10": -10, "p-1": -1, "p+1": 1, "p+10": 10}
	for k in steps:
		if ctl(k).has_point(mp):
			if str(k).begins_with("q"):
				s["qty"] = clampi(n + int(steps[k]) * (10 if Input.is_key_pressed(KEY_SHIFT) else 1), 1, 999)
			else:
				s["price"] = clampi(int(s["price"]) + int(steps[k]), 1, 999999)
			g.sfx.play("click", -8.0)
			return
	if ctl("qmax").has_point(mp):
		s["qty"] = maxi(1, MERC.qty(g, id))
		return
	if ctl("pbest").has_point(mp):
		# sugere cobrir a melhor oferta: 1 abaixo da venda mais barata, ou o valor de referência
		var b := MERC.best(g, id)
		s["price"] = maxi(1, int(b[0]) - 1) if b[0] > 0 else int(MERC.item(g, id).get("valor", 10))
		return
	var msg := ""
	if ctl("buy").has_point(mp):
		var r := MERC.buy_now(g, id, n)
		msg = "Comprou %dx por %s de Prata." % [r[0], UI.num(r[1])] if r[0] > 0 else "Nada comprado: sem ofertas ou sem Prata."
	elif ctl("sell").has_point(mp):
		var r := MERC.sell_now(g, id, n)
		msg = "Vendeu %dx e recebeu %s de Prata." % [r[0], UI.num(r[1])] if r[0] > 0 else "Ninguém comprando agora (ou você não tem o item)."
	elif ctl("obuy").has_point(mp):
		msg = MERC.place(g, "compra", id, int(s["price"]), n)
	elif ctl("osell").has_point(mp):
		msg = MERC.place(g, "venda", id, int(s["price"]), n)
	if msg != "":
		city(g).toast(g, msg)
		g.sfx.play("lockin" if not msg.begins_with("Nada") and not msg.begins_with("Ninguém") and not msg.begins_with("Falta") else "click")


static func wheel(g, d: int) -> void:
	var s := st(g)
	if s["tab"] == "mercado":
		s["scroll"] = maxi(0, int(s["scroll"]) + d)
