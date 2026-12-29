extends RefCounted
# CIDADE DE PEDRALUZ: o lobby explorável (aba CIDADE do hub).
# Ande com WASD/setas (ou clique no chão), E interage, ENTER abre o chat, F abre os amigos.
# Pontos da praça: Portal da Fila (jogar), Mercado (loja com ouro), Salão dos Heróis (galeria),
# Taverna (amigos e grupo), Quadro de Missões, Campo de Treino e o Cronista (histórias).
# Arte: assets/cidade/ (gerada por ferramentas/gerar_cidade.py), objetos e bloqueios em data/cidade.json.
# Os outros "jogadores" da praça são visitantes BOT (o jogo ainda não tem servidor online).

const UI := preload("res://interface/ui.gd")
const AM := preload("res://nucleo/amigos.gd")
const MERC := preload("res://nucleo/mercado.gd")
const PRG := preload("res://nucleo/progress.gd")
const UIMK := preload("res://interface/ui_mercado.gd")
const GOLD := Color(0.94, 0.7, 0.29)
const SPEED := 240.0
const CHAR_H := 66.0
const DIR := "res://assets/cidade/"

const BOT_POOL := ["Nara", "Torin", "Kaz", "Luma", "Brakk", "Iris", "Sora", "Dante", "Zed", "Bolt"]
const BOT_TITLES := ["Novato", "Mestre do Parry", "Caçador de Bots", "Rei do 1x1", "Sem Medo", "Lenda da Taverna", "Arqueira Fantasma", ""]
const CHATTER := ["alguém pra um 3x3?", "o Nocthar tá roubado kkk", "bora x1 no portal", "gg a última", "quanto custa a aura dourada?",
	"a Mira tá com promoção?", "subi de nível!", "alguém sabe parry?", "esse Magnus me amassou", "vou treinar nos bonecos",
	"Boreas congela demais", "boa noite, galera", "quem quer entrar no grupo?", "a Lyra de longe é covardia", "acabei de pegar a Fúria",
	"vou comprar um balão novo", "a fonte tá bonita hoje", "partiu fila", "alguém viu o cronista?", "missão do dia feita"]
const REPLIES := {
	"oi": ["oi!", "eae", "salve!", "olá!"], "ola": ["olá!", "eae!"], "eae": ["eae!", "salve"], "salve": ["salve!", "fala!"],
	"x1": ["bora!", "x1 agora? vamo", "deixa eu terminar a fila"], "grupo": ["eu topo!", "me chama na taverna"],
	"gg": ["gg!", "ggwp"], "kkk": ["kkkkk", "rsrs"], "ajuda": ["fala com o cronista perto da fonte", "a Mira vende coisa boa"],
	"bom": ["bom demais", "né?"], "noite": ["boa noite!", "noite!"], "dia": ["bom dia!", "dia!"]}

# pontos de interação: nomes aqui, posições em data/cidade.json -> "spots"
const SPOT_INFO := {
	"portal": ["Portal da Fila", "Entrar na fila"], "salao": ["Salão dos Heróis", "Ver heróis"],
	"taverna": ["Taverna do Caneco", "Amigos e grupo"], "mercado": ["Mercado de Pedraluz", "Comprar e vender"],
	"quadro": ["Quadro de Missões", "Ver missões"], "treino": ["Portão do Treino", "Treinar"],
	"cronista": ["Cronista Aldric", "Ouvir histórias"], "fonte": ["Fonte dos Desejos", "Bênção do dia"]}
const BLESS_GOLD := 50


static func spots(g) -> Array:
	if not g.city.has("spots"):
		var out: Array = []
		for sp in data(g).get("spots", []):
			var info: Array = SPOT_INFO.get(sp["id"], [sp["id"], ""])
			out.append({"id": sp["id"], "nome": info[0], "acao": info[1], "x": float(sp["x"]), "y": float(sp["y"]), "r": float(sp.get("r", 80))})
		g.city["spots"] = out
	return g.city["spots"]


# ---------------------------------------------------------------- dados
static func data(g) -> Dictionary:
	if not g.city.has("data"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/cidade.json"))
		g.city["data"] = d if d is Dictionary else {"objs": [], "tam": [1920, 1200]}
		var blocks: Array = []
		for o in g.city["data"].get("objs", []):
			if o.has("bloq"):
				var b: Array = o["bloq"]
				blocks.append(Rect2(float(o.get("x", 0.0)) + b[0], float(o.get("y", 0.0)) + b[1], b[2], b[3]))
		g.city["blocks"] = blocks
		var poly := PackedVector2Array()
		for q in g.city["data"].get("chao", []):
			poly.append(Vector2(q[0], q[1]))
		g.city["poly"] = poly
		g.city["ells"] = g.city["data"].get("bloq_elipses", [])
	return g.city["data"]


static func tex(g, nm: String) -> Texture2D:
	var k := "cid/" + nm
	if not g.texs.has(k):
		var p := DIR + nm + ".png"
		g.texs[k] = load(p) if ResourceLoader.exists(p) else null
	return g.texs[k]


static func shop_items(g) -> Array:
	if not g.city.has("shop"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/loja.json"))
		g.city["shop"] = d.get("itens", []) if d is Dictionary else []
	return g.city["shop"]


# itens que o jogador ainda pode comprar (fora_da_loja: quem já tem continua usando, ninguém compra mais)
static func a_venda(g) -> Array:
	return shop_items(g).filter(func(it): return not it.get("fora_da_loja", false))


static func lore_pages(g) -> Array:
	if not g.city.has("lore"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore.json"))
		g.city["lore"] = d.get("paginas", []) if d is Dictionary else []
	return g.city["lore"]


static func item(g, id: String) -> Dictionary:
	for it in shop_items(g):
		if it["id"] == id:
			return it
	return {}


static func item_col(it: Dictionary) -> Color:
	var c: Array = it.get("cor", [1, 1, 1])
	return Color(c[0], c[1], c[2])


# cosméticos equipados pela conta (usados também na partida: aura, cor do nome, balão)
static func equipped(g, tipo: String) -> Dictionary:
	var id := str(g.prof.get("equip", {}).get(tipo, ""))
	return item(g, id) if id != "" else {}


static func gold(g) -> int:
	return int(g.prof.get("gold", 0))


# ---------------------------------------------------------------- estado
static func open(g) -> void:
	data(g)
	if not g.city.has("me"):
		var st: Array = data(g).get("inicio", [960, 640])
		g.city["me"] = {"x": float(st[0]), "y": float(st[1]), "flip": false, "t": 0.0, "moving": false, "say": "", "say_t": 0.0, "target": null, "go": ""}
		g.city["cam"] = Vector2(float(st[0]), float(st[1]))
		g.city["log"] = []
		g.city["panel"] = ""
		g.city["arg"] = ""
		g.city["scroll"] = 0
		g.city["page"] = 0
		g.city["chatter_t"] = 3.0
		g.city["msg"] = ""
		g.city["msg_t"] = 0.0
		g.city["parts"] = []
		spawn_bots(g)
		add_log(g, "", "Bem-vindo a Pedraluz! WASD ou clique para andar, E interage.", Color(0.95, 0.85, 0.55))
		add_log(g, "", "ENTER conversa, F abre os amigos, /dançar no chat.", Color(0.95, 0.85, 0.55))
		var inc := AM.incoming(g)
		if not inc.is_empty():
			add_log(g, "", "Pedidos de amizade de %s. Aperte F para ver." % ", ".join(inc.slice(0, 3)), Color(0.55, 1.0, 0.7))
		for nt in MERC.take_notices(g):
			add_log(g, "", nt, Color(1.0, 0.85, 0.4))
		if str(g.prof.get("fonte_dia", "")) != PRG_today():
			add_log(g, "", "A Fonte dos Desejos tem uma bênção de Prata para você hoje.", Color(0.6, 0.9, 1.0))
	g.city["me"]["cls"] = g.UIH.D.heroi_favorito(g)


static func spawn_bots(g) -> void:
	var names: Array = BOT_POOL.duplicate()
	_sync(g)
	var r := RandomNumberGenerator.new()
	r.seed = hash(PRG_today())
	var bots: Array = []
	for i in range(7):
		var n: String = names[r.randi() % names.size()]
		names.erase(n)
		var p := rand_point(r)
		bots.append({"n": n, "cls": g.ORDER[r.randi() % g.ORDER.size()], "x": p.x, "y": p.y, "tx": p.x, "ty": p.y, "wait": r.randf_range(0.5, 4.0),
			"flip": r.randf() < 0.5, "t": r.randf() * 5.0, "moving": false, "say": "", "say_t": 0.0, "st": "praca", "away": 0.0,
			"title": BOT_TITLES[r.randi() % BOT_TITLES.size()], "aura": ["", "", "aura_brasas", "aura_geada", "aura_eclipse", "aura_bosque"][r.randi() % 6],
			"lv": r.randi_range(3, 40)})
	g.city["bots"] = bots
	# quem já era amigo e está no grupo continua no grupo
	for p in g.party:
		var b = AM.find_bot(g, p["n"])
		if b != null:
			b["st"] = "grupo"
			b["cls"] = p["cls"]


static func PRG_today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%d-%d-%d" % [d["year"], d["month"], d["day"]]


static func rand_point(r: RandomNumberGenerator) -> Vector2:
	# um ponto qualquer do chão da praça
	var poly: PackedVector2Array = _poly_cache
	if poly.is_empty():
		return Vector2(960, 700)
	var lo := poly[0]
	var hi := poly[0]
	for q in poly:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	for i in range(40):
		var p := Vector2(r.randf_range(lo.x, hi.x), r.randf_range(lo.y, hi.y))
		if not _blocked(p, 20.0):
			return p
	return (lo + hi) * 0.5


static var _blocks_cache: Array = []
static var _poly_cache := PackedVector2Array()
static var _ells_cache: Array = []

# margem: também testa pontos em volta (o pé não encosta na parede)
static func _blocked(p: Vector2, margin: float = 0.0) -> bool:
	if not _poly_cache.is_empty():
		for o in [Vector2.ZERO, Vector2(margin, 0), Vector2(-margin, 0), Vector2(0, margin * 0.6), Vector2(0, -margin * 0.6)]:
			if not Geometry2D.is_point_in_polygon(p + o, _poly_cache):
				return true
	for e in _ells_cache:
		if pow((p.x - e[0]) / e[2], 2) + pow((p.y - e[1]) / e[3], 2) < 1.0:
			return true
	for b in _blocks_cache:
		if (b as Rect2).has_point(p):
			return true
	return false


static func blocked(g, p: Vector2) -> bool:
	_sync(g)
	return _blocked(p, 10.0)


static func _sync(g) -> void:
	data(g)
	_blocks_cache = g.city["blocks"]
	_poly_cache = g.city["poly"]
	_ells_cache = g.city["ells"]


static func say(g, who: Dictionary, s: String, col: Color = Color.WHITE) -> void:
	who["say"] = s
	who["say_t"] = 4.0
	add_log(g, who.get("n", g.acc_name), s, col)


static func add_log(g, who: String, s: String, col: Color) -> void:
	g.city["log"].push_back({"w": who, "s": s, "c": col, "t": 14.0})
	if g.city["log"].size() > 7:
		g.city["log"].pop_front()


static func toast(g, s: String) -> void:
	g.city["msg"] = s
	g.city["msg_t"] = 3.0


# ---------------------------------------------------------------- update
static func update(g, dt: float) -> void:
	open(g)
	_sync(g)
	var me: Dictionary = g.city["me"]
	var typing: bool = g.chat_open or (g.city.has("le") and g.city["le"].has_focus())
	var v := Vector2.ZERO
	if not typing and g.city["panel"] == "" and not g.pause_open:
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			v.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			v.x += 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			v.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			v.y += 1.0
	if v != Vector2.ZERO:
		me["target"] = null
		me["go"] = ""
	elif me["target"] != null:
		var tv: Vector2 = me["target"] - Vector2(me["x"], me["y"])
		if tv.length() < 8.0:
			me["target"] = null
			if me["go"] != "":
				act(g, me["go"])
				me["go"] = ""
		else:
			v = tv.normalized()
	me["moving"] = v != Vector2.ZERO
	if me["moving"]:
		v = v.normalized() * SPEED * dt
		move(g, me, v)
		if absf(v.x) > 0.01:
			me["flip"] = v.x < 0.0
		# poeirinha dos passos
		if randf() < dt * 8.0:
			g.city["parts"].append({"x": me["x"] + randf_range(-8, 8), "y": me["y"] - 2.0, "vx": -v.x * 4.0, "vy": -10.0, "t": 0.0, "life": 0.4, "c": Color(0.85, 0.8, 0.7, 0.5), "s": 3.0})
	me["t"] += dt
	me["say_t"] = maxf(0.0, me["say_t"] - dt)
	if me["moving"]:
		me["emote_t"] = 0.0
	for c in [me] + g.city["bots"]:
		if c.get("emote_t", 0.0) > 0.0:
			c["emote_t"] -= dt
	# câmera segue o jogador (presa nas bordas do mapa)
	var sz: Array = data(g)["tam"]
	var want := Vector2(clampf(me["x"], 480.0, float(sz[0]) - 480.0), clampf(me["y"] - 40.0, 300.0, float(sz[1]) - 300.0))
	g.city["cam"] = (g.city["cam"] as Vector2).lerp(want, 1.0 - exp(-dt * 6.0))
	update_bots(g, dt)
	# partículas da cidade (vagalumes, brilho da fonte, poeira)
	var parts: Array = g.city["parts"]
	if randf() < dt * 6.0:
		var cam: Vector2 = g.city["cam"]
		parts.append({"x": cam.x + randf_range(-500, 500), "y": cam.y + randf_range(-300, 320), "vx": randf_range(-12, 12), "vy": randf_range(-18, -6),
			"t": 0.0, "life": randf_range(2.0, 4.0), "c": Color(1.0, 0.9, 0.45), "s": 2.0, "glow": true})
	if randf() < dt * 10.0:
		var fo: Array = data(g).get("fonte", [507, 905])
		parts.append({"x": float(fo[0]) + randf_range(-30, 30), "y": float(fo[1]) + randf_range(-30, 10), "vx": randf_range(-10, 10), "vy": -randf_range(20, 50),
			"t": 0.0, "life": 0.7, "c": Color(0.75, 0.92, 1.0), "s": 2.0})
	var my_aura := equipped(g, "aura")
	if not my_aura.is_empty() and randf() < dt * 14.0:
		parts.append(aura_part(me["x"], me["y"], item_col(my_aura)))
	for p in parts:
		p["t"] += dt
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
	g.city["parts"] = parts.filter(func(p): return p["t"] < p["life"])
	for l in g.city["log"]:
		l["t"] -= dt
	g.city["msg_t"] = maxf(0.0, g.city["msg_t"] - dt)
	# a caixa de texto dos amigos só aparece com o painel aberto
	var le = g.city.get("le", null)
	if le != null:
		var show: bool = g.city["panel"] == "amigos" and not g.pause_open and g.hub_tab == "cidade" and g.state == "hub"
		if le.visible != show:
			le.visible = show
			if not show:
				le.release_focus()


static func aura_part(x: float, y: float, c: Color) -> Dictionary:
	var a := randf() * TAU
	return {"x": x + cos(a) * 18.0, "y": y + sin(a) * 6.0, "vx": 0.0, "vy": -randf_range(18, 40), "t": 0.0, "life": randf_range(0.5, 0.9),
		"c": c.lightened(0.2), "s": 3.0, "glow": true}


static func move(g, who: Dictionary, v: Vector2) -> void:
	var p := Vector2(who["x"], who["y"])
	if not blocked(g, p + Vector2(v.x, 0.0)):
		p.x += v.x
	if not blocked(g, p + Vector2(0.0, v.y)):
		p.y += v.y
	who["x"] = p.x
	who["y"] = p.y


static func update_bots(g, dt: float) -> void:
	var me: Dictionary = g.city["me"]
	var r := RandomNumberGenerator.new()
	r.randomize()
	var party_i := 0
	for b in g.city["bots"]:
		b["t"] += dt
		b["say_t"] = maxf(0.0, b["say_t"] - dt)
		if b["st"] == "partida":
			b["away"] -= dt
			if b["away"] <= 0.0:
				b["st"] = "praca"
				var ps: Array = data(g).get("portal", [900, 330, 70])
				b["x"] = float(ps[0]) + randf_range(-20, 20)
				b["y"] = float(ps[1]) + 120.0
				fx_poof(g, b["x"], b["y"], Color(0.75, 0.5, 1.0))
				if randf() < 0.6:
					say(g, b, ["voltei! ganhei", "perdi feio kkk", "gg, que partida", "voltei, alguém?"][randi() % 4], Color(0.85, 0.85, 0.85))
			continue
		if b["st"] == "grupo":
			# segue você em fila
			party_i += 1
			b["tx"] = me["x"] + (-46.0 if not me["flip"] else 46.0) * party_i
			b["ty"] = me["y"] + 10.0 * party_i
			b["wait"] = 0.0
		var tv := Vector2(b["tx"] - b["x"], b["ty"] - b["y"])
		if tv.length() > 10.0 and b["wait"] <= 0.0:
			var sp := SPEED * (0.95 if b["st"] == "grupo" else 0.55) * dt
			var step := tv.normalized() * minf(sp, tv.length())
			move(g, b, step)
			b["moving"] = true
			if absf(step.x) > 0.01:
				b["flip"] = step.x < 0.0
		else:
			b["moving"] = false
			b["wait"] -= dt
			if b["wait"] <= 0.0 and b["st"] != "grupo":
				if b["st"] == "fila":
					# entrou no portal: some por um tempo (está "em partida")
					b["st"] = "partida"
					b["away"] = r.randf_range(25.0, 60.0)
					fx_poof(g, b["x"], b["y"], Color(0.75, 0.5, 1.0))
					continue
				b["wait"] = r.randf_range(2.0, 7.0)
				var roll := r.randf()
				if roll > 0.93:
					emote(g, b, ["/dancar", "/acenar", "/rir"][r.randi() % 3])
				if roll < 0.12:
					b["st"] = "fila"
					var ps: Array = data(g).get("portal", [900, 330, 70])
					b["tx"] = float(ps[0]) + r.randf_range(-20, 20)
					b["ty"] = float(ps[1]) + 110.0
					b["wait"] = 0.0
				elif roll < 0.3:
					var s: Dictionary = spots(g)[r.randi() % spots(g).size()]
					b["tx"] = s["x"] + r.randf_range(-40, 40)
					b["ty"] = s["y"] + r.randf_range(10, 40)
				else:
					var p := rand_point(r)
					b["tx"] = p.x
					b["ty"] = p.y
	g.city["chatter_t"] -= dt
	if g.city["chatter_t"] <= 0.0:
		g.city["chatter_t"] = r.randf_range(5.0, 11.0)
		var here: Array = g.city["bots"].filter(func(b): return b["st"] != "partida")
		if not here.is_empty():
			var b: Dictionary = here[r.randi() % here.size()]
			say(g, b, CHATTER[r.randi() % CHATTER.size()], Color(0.85, 0.85, 0.85))
	if g.city.has("reply_t"):
		g.city["reply_t"] -= dt
		if g.city["reply_t"] <= 0.0:
			var near: Array = g.city["bots"].filter(func(b): return b["st"] != "partida")
			near.sort_custom(func(a, c): return Vector2(a["x"] - me["x"], a["y"] - me["y"]).length() < Vector2(c["x"] - me["x"], c["y"] - me["y"]).length())
			if not near.is_empty():
				say(g, near[0], g.city["reply"], Color(0.85, 0.85, 0.85))
			g.city.erase("reply_t")


static func fx_poof(g, x: float, y: float, c: Color) -> void:
	for i in range(14):
		var a := randf() * TAU
		g.city["parts"].append({"x": x, "y": y - 30.0, "vx": cos(a) * 90.0, "vy": sin(a) * 60.0 - 30.0, "t": 0.0, "life": 0.6, "c": c, "s": 4.0, "glow": true})


# mensagem digitada no chat (ENTER) enquanto está na cidade
const EMOTES := {"/dancar": ["danca", "~ ~", 4.0], "/dançar": ["danca", "~ ~", 4.0], "/acenar": ["aceno", "o/", 2.0],
	"/rir": ["riso", "kkk", 2.0], "/gg": ["aceno", "GG!", 2.0], "/raiva": ["raiva", "!!", 2.0]}

static func emote(g, who: Dictionary, cmd: String) -> bool:
	if not EMOTES.has(cmd):
		return false
	var e: Array = EMOTES[cmd]
	who["emote"] = e[0]
	who["emote_s"] = e[1]
	who["emote_t"] = e[2]
	return true


static func on_chat(g, s: String) -> void:
	var me: Dictionary = g.city["me"]
	var cmd := s.strip_edges().to_lower()
	if cmd.begins_with("/"):
		if emote(g, me, cmd):
			g.sfx.play("click", -6.0, 1.4)
			# às vezes alguém perto entra na dança
			if cmd in ["/dancar", "/dançar"] and randf() < 0.7:
				for b in g.city["bots"]:
					if b["st"] != "partida" and Vector2(b["x"] - me["x"], b["y"] - me["y"]).length() < 260.0 and randf() < 0.6:
						emote(g, b, cmd)
		else:
			add_log(g, "", "Comandos: /dançar  /acenar  /rir  /gg  /raiva", Color(0.95, 0.85, 0.55))
		return
	var nc := equipped(g, "nome")
	say(g, me, s, item_col(nc) if not nc.is_empty() else Color(0.6, 0.85, 1.0))
	g.sfx.play("chat", -6.0, 1.3)
	var low := s.to_lower()
	for k in REPLIES:
		if low.contains(k):
			var opts: Array = REPLIES[k]
			g.city["reply"] = opts[randi() % opts.size()]
			g.city["reply_t"] = randf_range(0.8, 1.8)
			return
	if randf() < 0.35:
		g.city["reply"] = ["kkk", "verdade", "boa", "hmm", "concordo", "fala mais"][randi() % 6]
		g.city["reply_t"] = randf_range(1.0, 2.2)


# ---------------------------------------------------------------- interação
static func near_spot(g) -> Dictionary:
	var me: Dictionary = g.city["me"]
	var best := {}
	var bd := INF
	for s in spots(g):
		var d := Vector2(s["x"] - me["x"], s["y"] - me["y"]).length()
		if d < s["r"] and d < bd:
			bd = d
			best = s
	return best


static func act(g, id: String) -> void:
	g.sfx.play("select")
	match id:
		"portal":
			if not g.party.is_empty():
				g.mode = "3x3"
				g.foe_cls = []
				toast(g, "Grupo pronto para o 3x3!")
			g.UIH.set_tab(g, "jogar")
			g.UIH.toast(g, "Escolha o modo e clique em JOGAR para entrar na fila" if g.party.is_empty() else "Grupo de %d: modo 3x3 escolhido" % (g.party.size() + 1))
		"salao":
			g.UIH.set_tab(g, "herois")
		"taverna":
			open_panel(g, "amigos")
		"mercado":
			open_panel(g, "loja")
		"quadro":
			open_panel(g, "missoes")
		"treino":
			g.go_training()
		"cronista":
			open_panel(g, "lore")
		"fonte":
			bless(g)


# Fonte dos Desejos: uma vez por dia dá ouro
static func bless(g) -> void:
	var today := PRG_today()
	if str(g.prof.get("fonte_dia", "")) == today:
		toast(g, "A fonte já te abençoou hoje. Volte amanhã!")
		return
	g.prof["fonte_dia"] = today
	g.prof["gold"] = gold(g) + BLESS_GOLD
	if g.accounts != null and g.acc_name != "":
		g.accounts.save_profile(g.acc_name, g.prof)
	toast(g, "Bênção da Fonte: +%d de Prata!" % BLESS_GOLD)
	g.sfx.play("lockin")
	var fo: Array = data(g).get("fonte", [507, 905])
	fx_poof(g, float(fo[0]), float(fo[1]) + 40.0, Color(0.6, 0.9, 1.0))
	fx_poof(g, g.city["me"]["x"], g.city["me"]["y"], Color(1.0, 0.85, 0.4))


static func open_panel(g, p: String, arg: String = "") -> void:
	g.city["panel"] = p
	g.city["arg"] = arg
	g.city["scroll"] = 0
	if p == "amigos":
		ensure_le(g)
	if p == "loja":
		UIMK.on_open(g)
	g.sfx.play("click")


static func close_panel(g) -> void:
	g.city["panel"] = ""
	g.sfx.play("click", -4.0)


static func has_panel(g) -> bool:
	return g.city.get("panel", "") != ""


static func ensure_le(g) -> void:
	if g.city.has("le"):
		return
	var le := LineEdit.new()
	g.style_le(le, 14, true)
	le.max_length = 16
	le.placeholder_text = "Nome do jogador..."
	le.position = Vector2(560, 186)
	le.size = Vector2(196, 30)
	le.visible = false
	le.text_submitted.connect(func(t): send_friend(g))
	g.ui_layer.add_child(le)
	g.city["le"] = le


static func send_friend(g) -> void:
	var le: LineEdit = g.city["le"]
	toast(g, AM.send_request(g, le.text))
	le.text = ""
	le.release_focus()


static func key(g, code: int) -> bool:
	open(g)
	if has_panel(g):
		if code == KEY_ESCAPE:
			close_panel(g)
			return true
		if g.city["panel"] == "lore" and code in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
			turn_page(g, -1 if code in [KEY_LEFT, KEY_A] else 1)
			return true
		if code in [KEY_E, KEY_F] and not (g.city.has("le") and g.city["le"].has_focus()):
			close_panel(g)
			return true
		return code != KEY_ESCAPE
	match code:
		KEY_E:
			var s := near_spot(g)
			if not s.is_empty():
				act(g, s["id"])
			return true
		KEY_F:
			open_panel(g, "amigos")
			return true
			return true
		KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_R, KEY_T, KEY_M:
			return true
	return false


static func turn_page(g, d: int) -> void:
	var n := lore_pages(g).size()
	if n > 0:
		g.city["page"] = posmod(int(g.city["page"]) + d, n)
		g.sfx.play("click", -4.0)


static func wheel(g, d: int) -> void:
	if g.city.get("panel", "") == "loja":
		UIMK.wheel(g, d)
		return
	g.city["scroll"] = maxi(0, int(g.city.get("scroll", 0)) + d)


static func w2s(g, x: float, y: float) -> Vector2:
	return Vector2(x, y) - g.city["cam"] + Vector2(480.0, 300.0)


static func s2w(g, p: Vector2) -> Vector2:
	return p + g.city["cam"] - Vector2(480.0, 300.0)


static func click(g, mp: Vector2) -> void:
	open(g)
	if has_panel(g):
		panel_click(g, mp)
		return
	# pílulas de atalho da barra de baixo
	for i in range(QUICK.size()):
		if quick_rect(i).has_point(mp):
			open_panel(g, QUICK[i][0])
			return
	var wp := s2w(g, mp)
	# clique num visitante: abre o perfil dele
	for b in g.city["bots"]:
		if b["st"] != "partida" and Rect2(b["x"] - 22.0, b["y"] - 70.0, 44.0, 74.0).has_point(wp):
			open_panel(g, "perfil", b["n"])
			return
	var me: Dictionary = g.city["me"]
	for s in spots(g):
		if Vector2(s["x"] - wp.x, s["y"] - wp.y).length() < 60.0:
			if Vector2(s["x"] - me["x"], s["y"] - me["y"]).length() < s["r"]:
				act(g, s["id"])
			else:
				me["target"] = Vector2(s["x"], s["y"])
				me["go"] = s["id"]
			return
	me["target"] = wp
	me["go"] = ""
	g.city["click_fx"] = {"p": wp, "t": 0.4}


const QUICK := [["amigos", "AMIGOS  F"], ["loja", "MERCADO"], ["missoes", "MISSÕES"], ["lore", "HISTÓRIAS"]]

static func quick_rect(i: int) -> Rect2:
	return Rect2(600.0 + i * 88.0, 560.0, 82.0, 26.0)


# ---------------------------------------------------------------- desenho do mundo
# chão (imagem da cidade). Desenhado no nó layer_city (com o shader de líquido) ou, sem ele, direto no g.
static func draw_ground(g, cv: CanvasItem) -> void:
	if not g.city.has("cam"):
		return
	var fundo := tex(g, str(data(g).get("fundo", "cidade_praca")))
	cv.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.05, 0.06, 0.09))
	if fundo == null:
		return
	cv.draw_texture(fundo, Vector2(480.0, 300.0) - g.city["cam"])
	var m = cv.material
	if m is ShaderMaterial:
		var rects := PackedVector4Array()
		var cfg := PackedVector4Array()
		for f in data(g).get("liquidos", []):
			if rects.size() < 8:
				rects.append(Vector4(f[0], f[1], f[2], f[3]))
				cfg.append(Vector4(f[4], f[5], f[6], f[7]) if f.size() >= 8 else Vector4(2.5, 2.0, 12.0, 40.0))
		var n := rects.size()
		while rects.size() < 8:
			rects.append(Vector4.ZERO)
			cfg.append(Vector4.ZERO)
		m.set_shader_parameter("fluids", rects)
		m.set_shader_parameter("fluid_cfg", cfg)
		m.set_shader_parameter("n_fluids", n)


static func draw(g, mp: Vector2) -> void:
	open(g)
	var cam: Vector2 = g.city["cam"]
	var off := Vector2(480.0, 300.0) - cam
	if g.layer_city == null or not g.layer_city.visible:
		draw_ground(g, g)
	var t: float = Time.get_ticks_msec() / 1000.0
	# tochas piscando e o portal
	for L in data(g).get("luzes", []):
		var fl := 0.16 + 0.06 * sin(t * 7.0 + L[0] * 0.1) + 0.03 * sin(t * 13.0 + L[1])
		glow(g, w2s(g, L[0], L[1] + 20.0), 70.0, Color(1.0, 0.7, 0.35), fl)
	var ps: Array = data(g).get("portal", [])
	if ps.size() >= 3:
		glow(g, w2s(g, ps[0], ps[1] + 110.0), 120.0, Color(0.6, 0.35, 1.0), 0.2 + 0.06 * sin(t * 2.0))
		draw_portal(g, w2s(g, ps[0], ps[1]), float(ps[2]), t)
	# clique no chão
	if g.city.has("click_fx"):
		var cf: Dictionary = g.city["click_fx"]
		cf["t"] -= g.get_process_delta_time()
		if cf["t"] > 0.0:
			var sp := w2s(g, cf["p"].x, cf["p"].y)
			g.draw_set_transform(sp, 0.0, Vector2(1.0, 0.5))
			g.draw_arc(Vector2.ZERO, 14.0 * (1.4 - cf["t"]), 0.0, TAU, 20, Color(1, 0.9, 0.5, cf["t"] * 2.0), 2.0)
			g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# tudo que fica de pé, em ordem de profundidade (y do pé)
	var items: Array = []
	for o in data(g).get("objs", []):
		if o.has("tex"):
			items.append([float(o["y"]), "obj", o])
	for n in data(g).get("npcs", []):
		items.append([float(n["y"]), "npc", n])
	for b in g.city["bots"]:
		if b["st"] != "partida":
			items.append([float(b["y"]), "char", b])
	items.append([float(g.city["me"]["y"]), "me", g.city["me"]])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		match it[1]:
			"obj":
				var o: Dictionary = it[2]
				var tx := tex(g, o["tex"])
				if tx != null:
					var p := w2s(g, o["x"], o["y"])
					if p.x + tx.get_width() * 0.5 < -200 or p.x - tx.get_width() * 0.5 > 1160 or p.y < -100 or p.y - tx.get_height() > 800:
						continue
					g.draw_set_transform(p + Vector2(0, -2), 0.0, Vector2(1.0, 0.3))
					g.draw_circle(Vector2.ZERO, tx.get_width() * 0.42, Color(0, 0, 0, 0.18))
					g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					g.draw_texture(tx, p - Vector2(tx.get_width() * 0.5, tx.get_height()))
			"npc":
				var n: Dictionary = it[2]
				var tx := tex(g, n["tex"])
				var p := w2s(g, n["x"], n["y"])
				shadow(g, p)
				if tx != null:
					var bob := sin(t * 2.0 + n["x"]) * 1.5
					g.draw_texture(tx, p - Vector2(tx.get_width() * 0.5, tx.get_height() + bob))
				label(g, p + Vector2(0, -78), n["n"], Color(1.0, 0.85, 0.5), n["t"])
			"char", "me":
				draw_char(g, it[2], it[1] == "me", t)
	# partículas
	for p in g.city["parts"]:
		var k: float = 1.0 - p["t"] / p["life"]
		var c: Color = p["c"]
		var sp := w2s(g, p["x"], p["y"])
		if p.get("glow", false):
			g.draw_circle(sp, p["s"] * 2.2, Color(c.r, c.g, c.b, 0.18 * k))
		g.draw_rect(Rect2(sp - Vector2(p["s"], p["s"]) * 0.5, Vector2(p["s"], p["s"])), Color(c.r, c.g, c.b, c.a * k))
	# bolhas de fala, nomes e dicas ficam por cima de tudo
	for b in g.city["bots"]:
		if b["st"] != "partida":
			bubble(g, b, false)
	bubble(g, g.city["me"], true)
	spot_hint(g, t)
	hud(g, mp)


static func glow(g, c: Vector2, r: float, col: Color, a: float) -> void:
	g.draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
	for i in range(4):
		g.draw_circle(Vector2.ZERO, r * (1.0 - i * 0.22), Color(col.r, col.g, col.b, a * 0.35))
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func smoke(g, p: Vector2, t: float) -> void:
	for i in range(4):
		var k := fmod(t * 0.4 + i * 0.25, 1.0)
		g.draw_circle(p + Vector2(sin(t + i) * 8.0 + k * 20.0, -k * 70.0), 6.0 + k * 12.0, Color(0.8, 0.8, 0.85, 0.25 * (1.0 - k)))


static func draw_portal(g, c: Vector2, sz: float, t: float) -> void:
	if not g.fx.draw_frame(g, "portal_roxo", c, sz * 2.0, 0.0, int(t * 12.0) % 11, 0.95):
		for i in range(5):
			g.draw_arc(c, 30.0 + i * 10.0, t * (1.0 + i * 0.3), t * (1.0 + i * 0.3) + 4.5, 24, Color(0.7, 0.45, 1.0, 0.7 - i * 0.12), 3.0)
	# runas subindo
	for i in range(6):
		var k := fmod(t * 0.5 + i / 6.0, 1.0)
		g.draw_rect(Rect2(c + Vector2(sin(i * 2.3) * sz * 0.5, sz - k * sz * 2.0), Vector2(3, 3)), Color(0.85, 0.7, 1.0, 1.0 - k))


static func shadow(g, p: Vector2) -> void:
	g.draw_set_transform(p, 0.0, Vector2(1.0, 0.35))
	g.draw_circle(Vector2.ZERO, 18.0, Color(0, 0, 0, 0.3))
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func frame_of(g, cls: String, moving: bool, t: float) -> String:
	var fr: Dictionary = g.FR[cls]
	if moving:
		var rn = fr["run"]
		return rn[int(t * float(fr.get("run_fps", 10.0))) % rn.size()] if rn is Array else rn
	var idl = fr["idle"]
	return idl[int(t * 6.0) % idl.size()] if idl is Array else idl


static func draw_char(g, c: Dictionary, is_me: bool, t: float) -> void:
	var cls: String = c.get("cls", "war")
	if not g.FR.has(cls):
		return
	var p := w2s(g, c["x"], c["y"])
	if p.x < -80 or p.x > 1040 or p.y < -40 or p.y > 700:
		return
	shadow(g, p)
	var au: Dictionary = equipped(g, "aura") if is_me else item(g, str(c.get("aura", "")))
	if not au.is_empty():
		draw_aura(g, p, item_col(au), t)
	if is_me:
		g.draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
		g.draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 28, Color(0.6, 0.85, 1.0, 0.8), 2.0)
		g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var nm := frame_of(g, cls, c["moving"], c["t"])
	var tx: Texture2D = g.get_tex(cls, nm)
	var em: String = c.get("emote", "") if c.get("emote_t", 0.0) > 0.0 else ""
	if em != "":
		var et: float = c["emote_t"]
		match em:
			"danca":
				c["flip"] = int(et * 4.0) % 2 == 0
				p.y -= absf(sin(et * 12.0)) * 8.0
			"riso":
				p.y -= absf(sin(et * 20.0)) * 3.0
			"raiva":
				p.x += sin(et * 50.0) * 2.0
		var es: String = c.get("emote_s", "")
		UI.text(g, es, Vector2(p.x - 40.0, p.y - CHAR_H - 48.0 - fmod(et, 1.0) * 10.0), 16, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 80.0, true)
	if tx != null:
		var h: float = CHAR_H * (g.BROM_SIZE if cls == "brom" else 1.0)
		var sz: Vector2 = tx.get_size() * (h / float(g.sprite_ref(cls, nm)))
		var hop := absf(sin(c["t"] * 10.0)) * 2.0 if c["moving"] else 0.0
		g.draw_set_transform(p + Vector2(0, -hop), 0.0, Vector2(-1.0 if c["flip"] else 1.0, 1.0 + sin(c["t"] * 2.4) * 0.01))
		g.draw_texture_rect(tx, Rect2(-sz.x * 0.5, -sz.y, sz.x, sz.y), false)
		g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var title: String = g.acc_title if is_me else str(c.get("title", ""))
	var nc := Color(0.6, 0.85, 1.0)
	if is_me:
		var ne := equipped(g, "nome")
		if not ne.is_empty():
			nc = item_col(ne)
	else:
		nc = Color(0.55, 1.0, 0.7) if AM.is_friend(g, c["n"]) else Color(0.92, 0.92, 0.92)
	var who: String = g.acc_name if is_me else str(c["n"])
	label(g, p + Vector2(0, -CHAR_H - 12.0), who, nc, title, not is_me)


static func draw_aura(g, p: Vector2, col: Color, t: float) -> void:
	g.draw_set_transform(p, 0.0, Vector2(1.0, 0.42))
	for i in range(3):
		var r := 26.0 + i * 6.0 + sin(t * 3.0 + i) * 2.0
		g.draw_arc(Vector2.ZERO, r, t * (1.5 + i), t * (1.5 + i) + PI * 1.3, 24, Color(col.r, col.g, col.b, 0.55 - i * 0.15), 3.0 - i * 0.6)
	g.draw_circle(Vector2.ZERO, 24.0, Color(col.r, col.g, col.b, 0.14))
	g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func label(g, p: Vector2, n: String, col: Color, title: String = "", bot: bool = false) -> void:
	var ny := p.y
	if title != "":
		UI.text(g, "<%s>" % title, Vector2(p.x - 80.0, p.y), 10, Color(0.95, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 160.0, true)
		ny -= 12.0
	UI.text(g, n, Vector2(p.x - 80.0, ny), 13, col, HORIZONTAL_ALIGNMENT_CENTER, 160.0, true)
	if bot:
		var w: float = ThemeDB.fallback_font.get_string_size(UI.IDIOMA.t(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var r := Rect2(p.x + w * 0.5 + 3.0, ny - 10.0, 24.0, 11.0)
		g.draw_rect(r, Color(0.2, 0.22, 0.3, 0.85))
		UI.text(g, "BOT", Vector2(r.position.x, r.end.y - 2.0), 8, Color(0.75, 0.8, 0.95), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


static func bubble(g, c: Dictionary, is_me: bool) -> void:
	if c["say_t"] <= 0.0 or c["say"] == "":
		return
	var p := w2s(g, c["x"], c["y"] - CHAR_H - 34.0)
	var f := ThemeDB.fallback_font
	var fs := 12
	var say := UI.IDIOMA.t(str(c["say"]))
	var tw := minf(f.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 200.0)
	var lines := f.get_multiline_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, 200.0, fs)
	var w := tw + 16.0
	var h := maxf(22.0, lines.y + 8.0)
	var a := minf(1.0, c["say_t"] * 2.0)
	var pop := 1.0 + 0.2 * maxf(0.0, 1.0 - (4.0 - c["say_t"]) * 8.0)
	var bs := equipped(g, "balao") if is_me else {}
	var bg := Color(1, 1, 1, 0.95 * a)
	var fg := Color(0.1, 0.1, 0.14, a)
	if not bs.is_empty():
		bg = item_col(bs)
		bg.a = 0.95 * a
		fg = Color(0.1, 0.08, 0.06, a) if bg.get_luminance() > 0.5 else Color(1, 0.95, 0.88, a)
	var r := Rect2(p.x - w * 0.5 * pop, p.y - h * pop, w * pop, h * pop)
	g.draw_rect(r.grow(1.5), Color(0, 0, 0, 0.5 * a))
	g.draw_rect(r, bg)
	g.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 5, r.end.y), Vector2(p.x + 5, r.end.y), Vector2(p.x, r.end.y + 6)]), bg)
	g.draw_multiline_string(f, Vector2(r.position.x + 8.0, r.position.y + 14.0), say, HORIZONTAL_ALIGNMENT_LEFT, 200.0, fs, -1, fg)


static func spot_hint(g, t: float) -> void:
	var s := near_spot(g)
	if s.is_empty() or has_panel(g):
		return
	var p := w2s(g, s["x"], s["y"] - 110.0)
	var bob := sin(t * 4.0) * 3.0
	var txt := UI.IDIOMA.t("%s  ·  %s" % [s["nome"], s["acao"]])
	var w: float = ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 48.0
	var r := Rect2(p.x - w * 0.5, p.y + bob - 16.0, w, 28.0)
	UI.panel_bg(g, r)
	g.draw_rect(r, GOLD, false, 1.5)
	var kr := Rect2(r.position.x + 6.0, r.position.y + 4.0, 20.0, 20.0)
	g.draw_rect(kr, Color(0.98, 0.76, 0.34))
	UI.text(g, "E", Vector2(kr.position.x, kr.position.y + 15.0), 13, Color(0.15, 0.07, 0.02), HORIZONTAL_ALIGNMENT_CENTER, 20.0, true)
	UI.text(g, txt, Vector2(r.position.x + 32.0, r.position.y + 19.0), 13, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_LEFT, -1, true)


static func night_tint(g) -> void:
	var h: int = Time.get_datetime_dict_from_system()["hour"]
	var a := 0.0
	if h >= 19 or h < 5:
		a = 0.22
	elif h >= 17 or h < 7:
		a = 0.1
	if a > 0.0:
		g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.08, 0.1, 0.3, a))


# ---------------------------------------------------------------- HUD da cidade
static func hud(g, mp: Vector2) -> void:
	# placa com o nome da cidade + ouro
	var pr := Rect2(14, 12, 160, 46)
	UI.panel_bg(g, pr)
	g.draw_rect(pr, GOLD, false, 1.5)
	UI.text_serif(g, "PEDRALUZ", Vector2(pr.position.x, pr.position.y + 22.0), 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x)
	coin(g, Vector2(pr.position.x + 52.0, pr.position.y + 34.0))
	UI.text(g, UI.num(gold(g)), Vector2(pr.position.x + 62.0, pr.position.y + 39.0), 12, Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	# grupo
	if not g.party.is_empty():
		var gr := Rect2(14, 66, 160, 22.0 + g.party.size() * 30.0)
		UI.panel_bg(g, gr)
		g.draw_rect(gr, Color(0.55, 1.0, 0.7, 0.7), false, 1.0)
		UI.text(g, "GRUPO  %d/3" % (g.party.size() + 1), Vector2(gr.position.x + 8.0, gr.position.y + 15.0), 11, Color(0.6, 1.0, 0.75), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		for i in range(g.party.size()):
			var pp: Dictionary = g.party[i]
			UI.portrait(g, pp["cls"], Rect2(gr.position.x + 8.0, gr.position.y + 20.0 + i * 30.0, 26, 26))
			UI.text(g, pp["n"], Vector2(gr.position.x + 40.0, gr.position.y + 38.0 + i * 30.0), 12, Color.WHITE)
	# chat da praça (canto de baixo à esquerda)
	var y := 548.0
	var log_: Array = g.city["log"]
	for i in range(log_.size() - 1, -1, -1):
		var l: Dictionary = log_[i]
		var a := clampf(l["t"], 0.0, 1.0) if not g.chat_open else 1.0
		if a <= 0.0:
			continue
		var s: String = ("%s: %s" % [l["w"], l["s"]]) if l["w"] != "" else str(l["s"])
		g.draw_rect(Rect2(10, y - 13.0, 380, 17), Color(0, 0, 0, 0.35 * a))
		UI.text(g, s, Vector2(16, y), 12, Color(l["c"].r, l["c"].g, l["c"].b, a), HORIZONTAL_ALIGNMENT_LEFT, 372.0, true)
		y -= 18.0
	for i in range(QUICK.size()):
		var r := quick_rect(i)
		var hov := r.has_point(mp) and not has_panel(g)
		UI.hov(g, r, hov)   # som de hover
		g.draw_rect(r, Color(0.13, 0.11, 0.12, 0.92) if hov else Color(0.04, 0.04, 0.06, 0.82))
		g.draw_rect(r, GOLD if hov else Color(0.5, 0.4, 0.28), false, 1.5)
		var lbl: String = QUICK[i][1]
		if QUICK[i][0] == "amigos" and AM.incoming(g).size() > 0:
			UI.gem(g, Vector2(r.end.x - 4, r.position.y + 4), 5.0, Color(1, 0.35, 0.3))
		UI.text(g, lbl, Vector2(r.position.x, r.position.y + 17.0), 11, Color(0.95, 0.9, 0.8), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)
	if has_panel(g):
		draw_panel(g, mp)
	if g.city["msg_t"] > 0.0:
		var a := minf(1.0, g.city["msg_t"] * 2.0)
		var mr := Rect2(130, 566, 700, 28) if g.city["panel"] == "loja" else (Rect2(200, 548, 560, 30) if has_panel(g) else Rect2(230, 92, 500, 30))
		g.draw_rect(mr, Color(0, 0, 0, 0.85 * a))
		g.draw_rect(mr, Color(GOLD.r, GOLD.g, GOLD.b, a * 0.8), false, 1.0)
		UI.text(g, g.city["msg"], Vector2(mr.position.x, mr.position.y + 20.0), 13, Color(1, 0.92, 0.65, a), HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, true)


static func coin(g, c: Vector2) -> void:
	var tx := tex(g, "moeda")
	if tx != null:
		g.draw_texture_rect(tx, Rect2(c - Vector2(7, 7), Vector2(14, 14)), false)
	else:
		g.draw_circle(c, 6.0, Color(0.95, 0.75, 0.25))


# ---------------------------------------------------------------- painéis
const PR := Rect2(150, 96, 660, 440)

static func close_rect() -> Rect2:
	return Rect2(PR.end.x - 34.0, PR.position.y + 8.0, 26.0, 26.0)


static func button(g, r: Rect2, label_: String, mp: Vector2, col: Color = GOLD, on: bool = true) -> void:
	var hov := r.has_point(mp) and on
	UI.hov(g, r, hov)   # som de hover
	g.draw_rect(r, col.darkened(0.55) if hov else Color(0.07, 0.06, 0.08, 0.95))
	g.draw_rect(r, col if on else Color(0.35, 0.33, 0.33), false, 1.5)
	UI.text(g, label_, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4.0), 11, (Color(1, 0.96, 0.88) if on else Color(0.5, 0.5, 0.5)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)


static func draw_panel(g, mp: Vector2) -> void:
	if g.city["panel"] == "loja":
		UIMK.draw(g, mp)
		return
	g.draw_rect(Rect2(-400, -300, 1760, 1200), Color(0, 0, 0, 0.45))
	UI.panel_bg(g, PR)
	UI.deco_frame(g, PR)
	var cr := close_rect()
	button(g, cr, "X", mp, Color(0.9, 0.4, 0.35))
	match g.city["panel"]:
		"loja":
			draw_shop(g, mp)
		"amigos":
			draw_friends(g, mp)
		"missoes":
			UI.text_serif(g, "QUADRO DE MISSÕES", Vector2(PR.position.x, PR.position.y + 34.0), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, PR.size.x)
			UI.text(g, "Missões do dia: complete jogando. Cada missão também rende Prata (1 a cada 5 de XP).", Vector2(PR.position.x, PR.position.y + 58.0), 12, Color(0.85, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, PR.size.x)
			g.UIH.MISSOES.draw_lista(g, Rect2(PR.position.x + 210.0, PR.position.y + 76.0, 238.0, 300.0))
		"lore":
			draw_lore(g, mp)
		"perfil":
			draw_profile(g, mp, str(g.city["arg"]))


static func panel_click(g, mp: Vector2) -> void:
	if g.city["panel"] == "loja":
		UIMK.click(g, mp)
		return
	if close_rect().has_point(mp) or not PR.has_point(mp):
		close_panel(g)
		return
	match g.city["panel"]:
		"loja":
			shop_click(g, mp)
		"amigos":
			friends_click(g, mp)
		"lore":
			if mp.x < PR.get_center().x and lore_arrow(-1).has_point(mp):
				turn_page(g, -1)
			elif lore_arrow(1).has_point(mp):
				turn_page(g, 1)
		"perfil":
			profile_click(g, mp, str(g.city["arg"]))


# ---- MERCADO
static func shop_rect(i: int) -> Rect2:
	return Rect2(PR.position.x + 22.0 + (i % 3) * 208.0, PR.position.y + 80.0 + int(i / 3) * 84.0, 200.0, 76.0)


static func shop_btn(i: int) -> Rect2:
	var r := shop_rect(i)
	return Rect2(r.end.x - 78.0, r.end.y - 26.0, 72.0, 20.0)


static func draw_shop(g, mp: Vector2) -> void:
	UI.text_serif(g, "MERCADO DA MIRA", Vector2(PR.position.x, PR.position.y + 34.0), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, PR.size.x)
	UI.text(g, "\"Prata da arena aceita aqui. Vitória dá mais Prata, viu?\"", Vector2(PR.position.x, PR.position.y + 56.0), 12, Color(0.85, 0.8, 0.72), HORIZONTAL_ALIGNMENT_CENTER, PR.size.x)
	coin(g, Vector2(PR.position.x + 30.0, PR.position.y + 30.0))
	UI.text(g, UI.num(gold(g)), Vector2(PR.position.x + 42.0, PR.position.y + 35.0), 15, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var items := a_venda(g)
	var eq: Dictionary = g.prof.get("equip", {})
	var t: float = Time.get_ticks_msec() / 1000.0
	for i in range(mini(items.size(), 15)):
		var it: Dictionary = items[i]
		var r := shop_rect(i)
		var hov := r.has_point(mp)
		UI.hov(g, r, hov)   # som de hover
		var col := item_col(it)
		g.draw_rect(r, Color(0.1, 0.09, 0.1, 0.95) if hov else Color(0.06, 0.055, 0.07, 0.95))
		g.draw_rect(r, col.darkened(0.2) if hov else Color(0.3, 0.26, 0.22), false, 1.5)
		# prévia
		var pc := Vector2(r.position.x + 30.0, r.position.y + 40.0)
		preview(g, it, pc, t)
		UI.text(g, it["nome"], Vector2(r.position.x + 62.0, r.position.y + 20.0), 12, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 134.0, true)
		g.draw_multiline_string(ThemeDB.fallback_font, Vector2(r.position.x + 62.0, r.position.y + 34.0), UI.IDIOMA.t(str(it.get("desc", ""))), HORIZONTAL_ALIGNMENT_LEFT, 134.0, 10, 2, Color(0.75, 0.72, 0.68))
		var br2 := shop_btn(i)
		if tem_item(g, str(it["id"])):
			var on: bool = str(eq.get(it["tipo"], "")) == it["id"]
			button(g, br2, "EQUIPADO" if on else "EQUIPAR", mp, Color(0.5, 1.0, 0.6) if on else GOLD)
		else:
			var can := gold(g) >= int(it["preco"])
			button(g, br2, "%d" % int(it["preco"]), mp, GOLD, can)
			coin(g, Vector2(br2.position.x + 12.0, br2.get_center().y))


# prévia de um cosmético (loja, oficina, inventário do mercado)
static func preview(g, it: Dictionary, pc: Vector2, t: float, sz: float = 1.0) -> void:
	var col := item_col(it)
	match str(it.get("tipo", "")):
		"aura":
			if sz >= 0.95:
				draw_aura(g, pc + Vector2(0, 8), col, t)
			else:
				g.draw_arc(pc + Vector2(0, 5) * sz, 10.0 * sz, 0, TAU, 20, col, 2.0)
				g.draw_circle(pc + Vector2(0, 5) * sz, 8.0 * sz, Color(col, 0.25))
			g.draw_circle(pc + Vector2(0, -6) * sz, 7.0 * sz, Color(0.85, 0.82, 0.78))
		"nome":
			UI.text(g, "Abc", Vector2(pc.x - 24.0, pc.y + 5.0 * sz), int(15 * sz), col, HORIZONTAL_ALIGNMENT_CENTER, 48.0, true)
		"balao":
			var br := Rect2(pc.x - 20.0 * sz, pc.y - 12.0 * sz, 40.0 * sz, 20.0 * sz)
			g.draw_rect(br, col)
			g.draw_colored_polygon(PackedVector2Array([Vector2(pc.x - 4 * sz, br.end.y), Vector2(pc.x + 4 * sz, br.end.y), Vector2(pc.x, br.end.y + 5 * sz)]), col)
			UI.text(g, "oi!", Vector2(br.position.x, br.position.y + 14.0 * sz), int(11 * sz), Color(0.1, 0.08, 0.06) if col.get_luminance() > 0.5 else Color(1, 0.95, 0.88), HORIZONTAL_ALIGNMENT_CENTER, br.size.x)


static func tem_item(g, id: String) -> bool:
	return PRG.tudo_liberado or id in g.prof.get("owned", []) or int(g.prof.get("inv", {}).get(id, 0)) > 0


# Compra o item (já equipa) ou, se a conta tem, equipa/tira. Devolve {"ok", "msg", "comprou"}.
# Única regra do Mercado: usada na praça da cidade e na aba Loja (interface/hub/aba_loja.gd).
static func comprar_ou_equipar(g, it: Dictionary) -> Dictionary:
	var p: Dictionary = g.prof
	var owned: Array = p.get("owned", [])
	var eq: Dictionary = p.get("equip", {})
	var r := {"ok": true, "msg": "", "comprou": false}
	if tem_item(g, str(it["id"])):
		if str(eq.get(it["tipo"], "")) == it["id"]:
			eq.erase(it["tipo"])
			r["msg"] = "%s desequipado." % it["nome"]
		else:
			eq[it["tipo"]] = it["id"]
			r["msg"] = "%s equipado!" % it["nome"]
	elif it.get("fora_da_loja", false):
		return {"ok": false, "msg": "%s não está mais à venda." % it["nome"], "comprou": false}
	elif gold(g) >= int(it["preco"]):
		p["gold"] = gold(g) - int(it["preco"])
		owned.append(it["id"])
		eq[it["tipo"]] = it["id"]
		r = {"ok": true, "msg": "Comprou %s! Já está equipado." % it["nome"], "comprou": true}
	else:
		return {"ok": false, "msg": "Falta Prata: ganhe mais jogando partidas.", "comprou": false}
	p["owned"] = owned
	p["equip"] = eq
	if g.accounts != null and g.acc_name != "":
		g.accounts.save_profile(g.acc_name, p)
	return r


static func shop_click(g, mp: Vector2) -> void:
	var items := a_venda(g)
	for i in range(mini(items.size(), 15)):
		if not shop_btn(i).has_point(mp):
			continue
		var r := comprar_ou_equipar(g, items[i])
		toast(g, str(r["msg"]))
		if r["comprou"]:
			g.sfx.play("lockin")
			if g.city.has("me"):
				fx_poof(g, g.city["me"]["x"], g.city["me"]["y"], item_col(items[i]))
		return


# ---- AMIGOS
static func friend_row(i: int) -> Rect2:
	return Rect2(PR.position.x + 20.0, PR.position.y + 82.0 + i * 46.0, 380.0, 42.0)


static func row_btn(i: int, k: int) -> Rect2:
	var r := friend_row(i)
	return Rect2(r.end.x - 70.0 - k * 74.0, r.position.y + 11.0, 66.0, 20.0)


static func friend_names(g) -> Array:
	var names: Array = AM.friends(g).keys()
	names.sort_custom(func(a, b):
		var oa: bool = AM.status(g, a)[0]
		var ob: bool = AM.status(g, b)[0]
		if oa != ob:
			return oa
		return str(a).to_lower() < str(b).to_lower())
	return names


const ROWS := 9

static func draw_friends(g, mp: Vector2) -> void:
	UI.text_serif(g, "TAVERNA DO CANECO", Vector2(PR.position.x, PR.position.y + 34.0), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, PR.size.x)
	UI.text(g, "Amigos, pedidos e grupo. Convide até 2 amigos online e entre no Portal para o 3x3.", Vector2(PR.position.x, PR.position.y + 56.0), 12, Color(0.85, 0.82, 0.78), HORIZONTAL_ALIGNMENT_CENTER, PR.size.x)
	var names := friend_names(g)
	UI.text(g, "AMIGOS (%d)" % names.size(), Vector2(PR.position.x + 20.0, PR.position.y + 76.0), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var sc := clampi(int(g.city["scroll"]), 0, maxi(0, names.size() - ROWS))
	g.city["scroll"] = sc
	if names.is_empty():
		UI.text(g, "Nenhum amigo ainda. Adicione alguém pelo nome ao lado,\nou clique num visitante da praça.", Vector2(PR.position.x + 30.0, PR.position.y + 120.0), 12, Color(0.7, 0.7, 0.7))
	for i in range(mini(ROWS, names.size() - sc)):
		var n: String = names[sc + i]
		var r := friend_row(i)
		var st := AM.status(g, n)
		var prof := AM.profile_of(g, n)
		g.draw_rect(r, Color(0.1, 0.09, 0.11, 0.9) if r.has_point(mp) else Color(0.06, 0.055, 0.07, 0.85))
		UI.portrait(g, prof["cls"], Rect2(r.position.x + 4.0, r.position.y + 3.0, 36, 36), not st[0])
		g.draw_circle(Vector2(r.position.x + 36.0, r.position.y + 35.0), 5.0, Color(0, 0, 0))
		g.draw_circle(Vector2(r.position.x + 36.0, r.position.y + 35.0), 3.5, Color(0.35, 0.95, 0.45) if st[0] else Color(0.45, 0.45, 0.48))
		UI.text(g, n, Vector2(r.position.x + 48.0, r.position.y + 18.0), 13, Color.WHITE if st[0] else Color(0.65, 0.65, 0.65), HORIZONTAL_ALIGNMENT_LEFT, 130.0, true)
		UI.text(g, st[1], Vector2(r.position.x + 48.0, r.position.y + 34.0), 10, Color(0.55, 0.95, 0.6) if st[0] else Color(0.55, 0.55, 0.58))
		var inp := AM.in_party(g, n)
		button(g, row_btn(i, 0), "SAIR" if inp else "CONVIDAR", mp, Color(0.55, 1.0, 0.7), st[0] or inp)
		button(g, row_btn(i, 1), "PERFIL", mp)
	# lado direito: adicionar e pedidos
	var x0 := PR.position.x + 410.0
	UI.text(g, "ADICIONAR AMIGO", Vector2(x0, PR.position.y + 76.0), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	button(g, Rect2(x0 + 196.0, PR.position.y + 90.0, 44.0, 30.0), "OK", mp)
	UI.text(g, "Contas deste PC ou visitantes da praça", Vector2(x0, PR.position.y + 136.0), 10, Color(0.6, 0.6, 0.62))
	var inc := AM.incoming(g)
	var out := AM.outgoing(g)
	UI.text(g, "PEDIDOS RECEBIDOS (%d)" % inc.size(), Vector2(x0, PR.position.y + 166.0), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for i in range(mini(4, inc.size())):
		var y := PR.position.y + 176.0 + i * 30.0
		UI.text(g, str(inc[i]), Vector2(x0, y + 17.0), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 100.0, true)
		button(g, req_btn(i, 0), "ACEITAR", mp, Color(0.55, 1.0, 0.7))
		button(g, req_btn(i, 1), "X", mp, Color(0.9, 0.4, 0.35))
	if inc.is_empty():
		UI.text(g, "Nenhum.", Vector2(x0, PR.position.y + 192.0), 11, Color(0.55, 0.55, 0.58))
	UI.text(g, "ENVIADOS (%d)" % out.size(), Vector2(x0, PR.position.y + 316.0), 12, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for i in range(mini(3, out.size())):
		var y := PR.position.y + 326.0 + i * 30.0
		UI.text(g, "%s  ·  aguardando" % out[i], Vector2(x0, y + 17.0), 11, Color(0.8, 0.8, 0.8), HORIZONTAL_ALIGNMENT_LEFT, 170.0)
		button(g, out_btn(i), "CANCELAR", mp, Color(0.9, 0.4, 0.35))
	if out.is_empty():
		UI.text(g, "Nenhum.", Vector2(x0, PR.position.y + 342.0), 11, Color(0.55, 0.55, 0.58))


static func req_btn(i: int, k: int) -> Rect2:
	var y := PR.position.y + 180.0 + i * 30.0
	return Rect2(PR.position.x + 520.0 + k * 74.0, y, 66.0 if k == 0 else 26.0, 22.0)


static func out_btn(i: int) -> Rect2:
	return Rect2(PR.position.x + 584.0, PR.position.y + 330.0 + i * 30.0, 60.0, 22.0)


static func friends_click(g, mp: Vector2) -> void:
	if Rect2(PR.position.x + 606.0, PR.position.y + 90.0, 44.0, 30.0).has_point(mp):
		send_friend(g)
		return
	var names := friend_names(g)
	var sc := int(g.city["scroll"])
	for i in range(mini(ROWS, names.size() - sc)):
		var n: String = names[sc + i]
		if row_btn(i, 0).has_point(mp):
			if AM.in_party(g, n):
				AM.leave_party(g, n)
				toast(g, "%s saiu do grupo." % n)
			else:
				toast(g, AM.invite(g, n))
				var b = AM.find_bot(g, n)
				if b != null and AM.in_party(g, n):
					say(g, b, ["partiu!", "bora!", "tô dentro", "vamo amassar"][randi() % 4], Color(0.85, 0.85, 0.85))
			return
		if row_btn(i, 1).has_point(mp):
			open_panel(g, "perfil", n)
			return
	var inc := AM.incoming(g)
	for i in range(mini(4, inc.size())):
		if req_btn(i, 0).has_point(mp):
			AM.accept(g, str(inc[i]))
			toast(g, "Agora você e %s são amigos!" % inc[i])
			return
		if req_btn(i, 1).has_point(mp):
			AM.decline(g, str(inc[i]))
			return
	var out := AM.outgoing(g)
	for i in range(mini(3, out.size())):
		if out_btn(i).has_point(mp):
			AM.cancel(g, str(out[i]))
			return


# ---- PERFIL de outro jogador
static func draw_profile(g, mp: Vector2, n: String) -> void:
	var p := AM.profile_of(g, n)
	var col: Color = UI.CLS_COL.get(p["cls"], GOLD)
	UI.portrait(g, p["cls"], Rect2(PR.position.x + 40.0, PR.position.y + 60.0, 150, 150))
	g.draw_rect(Rect2(PR.position.x + 40.0, PR.position.y + 60.0, 150, 150), col, false, 2.0)
	var x := PR.position.x + 220.0
	UI.text_serif(g, p["n"], Vector2(x, PR.position.y + 82.0), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 380.0)
	if p["title"] != "":
		UI.text(g, "<%s>" % p["title"], Vector2(x, PR.position.y + 104.0), 13, Color(0.95, 0.85, 0.5))
	var st := AM.status(g, n)
	g.draw_circle(Vector2(x + 6.0, PR.position.y + 124.0), 5.0, Color(0.35, 0.95, 0.45) if st[0] else Color(0.45, 0.45, 0.48))
	UI.text(g, st[1] + ("  ·  visitante BOT" if p["bot"] else ""), Vector2(x + 18.0, PR.position.y + 128.0), 12, Color(0.8, 0.8, 0.8))
	var hero_name: String = str(g.BAL.get(p["cls"], {}).get("nome", p["cls"]))
	var rows := [["NÍVEL", str(p["lv"])], ["HERÓI FAVORITO", hero_name], ["PARTIDAS", UI.num(p["games"])],
		["VITÓRIAS", "%s  (%s)" % [UI.num(p["wins"]), g.UIH.D.pct(p["wins"], p["games"])]], ["ABATES", UI.num(p["kills"])]]
	for i in range(rows.size()):
		var y := PR.position.y + 160.0 + i * 30.0
		g.draw_rect(Rect2(x, y, 380, 26), Color(0.08, 0.07, 0.09, 0.9))
		UI.text(g, rows[i][0], Vector2(x + 10.0, y + 18.0), 11, Color(0.7, 0.68, 0.64))
		UI.text(g, rows[i][1], Vector2(x + 150.0, y + 18.0), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 220.0, true)
	var fr := AM.is_friend(g, n)
	button(g, prof_btn(0), "REMOVER AMIGO" if fr else "ADICIONAR AMIGO", mp, Color(0.9, 0.4, 0.35) if fr else Color(0.55, 1.0, 0.7))
	button(g, prof_btn(1), "SAIR DO GRUPO" if AM.in_party(g, n) else "CONVIDAR P/ GRUPO", mp, Color(0.55, 1.0, 0.7), fr and st[0])
	button(g, prof_btn(2), "VOLTAR", mp)


static func prof_btn(i: int) -> Rect2:
	return Rect2(PR.position.x + 40.0 + i * 200.0, PR.end.y - 56.0, 184.0, 34.0)


static func profile_click(g, mp: Vector2, n: String) -> void:
	if prof_btn(0).has_point(mp):
		if AM.is_friend(g, n):
			AM.remove(g, n)
			toast(g, "%s não é mais seu amigo." % n)
		else:
			toast(g, AM.send_request(g, n))
	elif prof_btn(1).has_point(mp) and AM.is_friend(g, n):
		if AM.in_party(g, n):
			AM.leave_party(g, n)
		else:
			toast(g, AM.invite(g, n))
	elif prof_btn(2).has_point(mp):
		open_panel(g, "amigos")


# ---- HISTÓRIAS do cronista
static func lore_arrow(d: int) -> Rect2:
	return Rect2(PR.position.x + (24.0 if d < 0 else PR.size.x - 64.0), PR.end.y - 54.0, 40.0, 32.0)


static func draw_lore(g, mp: Vector2) -> void:
	var pages := lore_pages(g)
	if pages.is_empty():
		return
	var i := posmod(int(g.city["page"]), pages.size())
	var pg: Dictionary = pages[i]
	var pt := tex(g, "npc_cronista")
	if pt != null:
		g.draw_texture_rect(pt, Rect2(PR.position.x + 30.0, PR.position.y + 30.0, 66, 102), false)
	UI.text(g, "CRONISTA ALDRIC", Vector2(PR.position.x + 110.0, PR.position.y + 46.0), 12, Color(0.75, 0.72, 0.68), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	UI.text_serif(g, pg["titulo"], Vector2(PR.position.x + 110.0, PR.position.y + 76.0), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 520.0)
	var y := PR.position.y + 150.0
	var f := ThemeDB.fallback_font
	for l0 in pg["linhas"]:
		var l := UI.IDIOMA.t(str(l0))
		g.draw_multiline_string(f, Vector2(PR.position.x + 60.0, y), l, HORIZONTAL_ALIGNMENT_LEFT, 540.0, 15, -1, Color(0.93, 0.9, 0.84))
		y += f.get_multiline_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, 540.0, 15).y + 14.0
	for d in [-1, 1]:
		button(g, lore_arrow(d), "<" if d < 0 else ">", mp)
	UI.text(g, "%d / %d" % [i + 1, pages.size()], Vector2(PR.position.x, PR.end.y - 32.0), 12, Color(0.75, 0.72, 0.68), HORIZONTAL_ALIGNMENT_CENTER, PR.size.x)
