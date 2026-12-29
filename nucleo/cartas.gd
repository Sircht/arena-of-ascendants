extends RefCounted
# ---------------------------------------------------------------- cartas do TODOS CONTRA TODOS (REGRA)
# Tudo que é regra das cartas mora aqui: sortear, aplicar, somar bônus de conjunto (famílias),
# eventos de round, coroa do líder, baú de cartas e os bônus de começo de round.
# Os números e textos vêm de data/cartas.json (F5 recarrega). O desenho fica em interface/ui_cards.gd.
# Tudo recebe `g` = o main.gd. Só roda no PC que simula a partida (o todos contra todos é contra bots).

const STATUS := preload("res://interface/status_personagem.gd")
const IDIOMA := preload("res://interface/idioma.gd")
const BAU_LOOT := preload("res://nucleo/bau_loot.gd")   # o que vem no baú (data/bau_loot.json)
const RARIDADES := ["comum", "rara", "lendaria", "maldita"]


# lê data/cartas.json para dentro do main.gd. Devolve "" ou o texto do erro.
static func carregar(g, path: String) -> String:
	g.CARDS = []
	g.CARD_CFG = {}
	g.CARD_INFO = {}
	g.CARD_FAM = {}
	g.CARD_EVENTS = []
	g.CARD_COMBOS = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "Falta data/cartas.json"
	var js := JSON.new()
	if js.parse(f.get_as_text()) != OK:
		return "cartas.json: erro na linha %d (%s)" % [js.get_error_line(), js.get_error_message()]
	if typeof(js.data) != TYPE_DICTIONARY:
		return "cartas.json: formato inválido"
	g.CARD_CFG = js.data.get("config", {})
	g.CARD_INFO = js.data.get("efeitos_info", {})
	g.CARD_FAM = js.data.get("familias", {})
	for e in js.data.get("eventos", []):
		if typeof(e) == TYPE_DICTIONARY and e.has("id"):
			g.CARD_EVENTS.append(e)
	for c in js.data.get("cartas", []):
		if typeof(c) == TYPE_DICTIONARY and c.has("id"):
			g.CARDS.append(c)
	for cb in js.data.get("combos", []):
		if typeof(cb) == TYPE_DICTIONARY and cb.has("id"):
			g.CARD_COMBOS.append(cb)
	return BAU_LOOT.carregar(g)


# ---------------------------------------------------------------- famílias e conjuntos
# quantas cartas DIFERENTES de cada família o lutador tem (carta repetida sobe de nível, não conta de novo)
static func contar_familias(g, cards: Array) -> Dictionary:
	var n := {}
	var vistos := {}
	for id in cards:
		if vistos.has(id):
			continue
		vistos[id] = true
		var fam := str(g.card_by_id(id).get("familia", ""))
		if fam != "":
			n[fam] = int(n.get(fam, 0)) + 1
	return n


# degraus de conjunto da família, em ordem: [[quantas, efeitos], ...]
static func degraus(g, fam: String) -> Array:
	var cj: Dictionary = g.CARD_FAM.get(fam, {}).get("conjuntos", {})
	var out: Array = []
	for k in cj:
		out.append([int(k), cj[k]])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


# efeitos da carta para um herói. "efeitos_por_heroi" (opcional) escreve por cima; 0 tira o efeito.
static func efeitos_da_carta(c: Dictionary, cls: String) -> Dictionary:
	var ef: Dictionary = c.get("efeitos", {})
	var proprio: Dictionary = c.get("efeitos_por_heroi", {}).get(cls, {})
	if proprio.is_empty():
		return ef
	ef = ef.duplicate()
	for k in proprio:
		if float(proprio[k]) == 0.0:
			ef.erase(k)
		else:
			ef[k] = proprio[k]
	return ef


# refaz m.mods: soma dos efeitos das cartas + bônus dos conjuntos ativos. Ajusta a vida máxima junto.
static func recalcular(g, m) -> void:
	var mods := mods_de(g, m.cards, str(m.cls), combos_ativos(g, m.cards))
	m.mods = mods
	# vida: base do herói x (1 + soma de "vida"); quem ganhou vida máx ganha a mesma vida atual
	var base: float = g.vida_base(m.cls) if g.CLS.has(m.cls) else m.maxhp
	var novo := maxf(base * 0.25, base * (1.0 + float(mods.get("vida", 0.0))))
	var dif: float = novo - m.maxhp
	m.maxhp = novo
	m.hp = minf(m.maxhp, m.hp + maxf(0.0, dif)) if m.hp > 0.0 else m.hp


# soma dos efeitos de uma lista de cartas + conjuntos ativos + os combos passados
static func mods_de(g, cards: Array, cls: String, combos: Array) -> Dictionary:
	var mods := {}
	for id in cards:
		var ef := efeitos_da_carta(g.card_by_id(id), cls)
		for k in ef:
			mods[k] = float(mods.get(k, 0.0)) + float(ef[k])
	var cont := contar_familias(g, cards)
	for fam in cont:
		for d in degraus(g, fam):
			if cont[fam] >= d[0]:
				for k in d[1]:
					mods[k] = float(mods.get(k, 0.0)) + float(d[1][k])
	for cb in combos:
		var ec: Dictionary = cb.get("efeitos", {})
		for k in ec:
			mods[k] = float(mods.get(k, 0.0)) + float(ec[k])
	return mods


# de onde vem o efeito `k` do lutador: [[nome, valor], ...] (cartas, conjuntos, combos e evento da rodada)
static func fontes(g, m, k: String) -> Array:
	var out: Array = []
	var vistas := {}
	for id in m.cards:
		if vistas.has(id):
			continue
		vistas[id] = true
		var c: Dictionary = g.card_by_id(id)
		var v := float(efeitos_da_carta(c, str(m.cls)).get(k, 0.0)) * nivel(m, str(id))
		if v != 0.0:
			out.append([str(c.get("nome", id)), v])
	var cont := contar_familias(g, m.cards)
	for fam in cont:
		var soma := 0.0
		for d in degraus(g, fam):
			if cont[fam] >= d[0]:
				soma += float(d[1].get(k, 0.0))
		if soma != 0.0:
			out.append([str(g.CARD_FAM.get(fam, {}).get("nome", fam)), soma])
	for cb in combos_ativos(g, m.cards):
		if float(cb.get("efeitos", {}).get(k, 0.0)) != 0.0:
			out.append([str(cb.get("nome", "")), float(cb["efeitos"][k])])
	if g.mode == "ffa" and float(g.ev_mods.get(k, 0.0)) != 0.0:
		out.append([str(g.evento.get("nome", "")), float(g.ev_mods[k])])
	return out


# ---------------------------------------------------------------- reduções que empilham sem zerar
# Resistência e tenacidade usam a mesma conta da defesa: 1/(1+x). Cada carta sempre ajuda, mas o que
# passa nunca chega a zero. Valor negativo (carta maldita) aumenta direto: -0.15 vira 1,15.
static func fator_menos(x: float) -> float:
	return 1.0 / (1.0 + x) if x >= 0.0 else 1.0 - x


# Ferida: quanto da cura do alvo some (teto "ferida_maxima" no config)
static func corte_de_cura(g, x: float) -> float:
	return clampf(x, 0.0, g.ccfg("ferida_maxima", 0.7))


# ---------------------------------------------------------------- combos secretos
# Duas (ou mais) cartas específicas juntas liberam um bônus escondido (cartas.json "combos").
# A tela de escolha só avisa que a carta "completa um combo secreto"; o nome aparece quando liga.
static func combos_ativos(g, cards: Array) -> Array:
	var out: Array = []
	for cb in g.CARD_COMBOS:
		var tem := true
		for id in cb.get("cartas", []):
			if not str(id) in cards:
				tem = false
				break
		if tem:
			out.append(cb)
	return out


# combos que ligaram desde 'antes' (lista de combos_ativos): linha pequena com o nome em cima das skills e conta para as conquistas.
# Chamado depois de qualquer jeito de ganhar carta (escolha, Coringa, baú).
static func anunciar_combos(g, m, antes: Array) -> void:
	if m != g.P[0] or m.bot:
		return
	for cb in combos_ativos(g, m.cards):
		if antes.has(cb):
			continue
		var novo := not combo_descoberto(g, str(cb.get("id", "")))
		g.fx.pontos(("NOVO COMBO SECRETO: " if novo else "COMBO SECRETO: ") + str(cb.get("nome", "")).to_upper(), Color(0.95, 0.6, 1.0))
		g.sfx.play("carta_combo", -2.0)
		g.mstats["combos"] = int(g.mstats.get("combos", 0)) + 1
		g.mstats["combo:" + str(cb.get("id", ""))] = 1   # fica no perfil: combo descoberto


# o jogador já ligou esse combo alguma vez (no perfil ou nesta partida)?
static func combo_descoberto(g, id: String) -> bool:
	return int(g.mstats.get("combo:" + id, 0)) > 0 or int(g.prof.get("stats", {}).get("combo:" + id, 0)) > 0


# quantos combos o jogador já descobriu: [descobertos, total]
static func combos_descobertos(g) -> Array:
	var n := 0
	for cb in g.CARD_COMBOS:
		if combo_descoberto(g, str(cb.get("id", ""))):
			n += 1
	return [n, g.CARD_COMBOS.size()]


# combo que a carta c liga se o lutador pegar agora (ou {} se nenhum)
static func completa_combo(g, m, c: Dictionary) -> Dictionary:
	var id := str(c.get("id", ""))
	if id in m.cards:
		return {}
	var depois: Array = m.cards.duplicate()
	depois.append(id)
	for cb in g.CARD_COMBOS:
		if id in cb.get("cartas", []) and combos_ativos(g, depois).has(cb):
			return cb
	return {}


# ---------------------------------------------------------------- sorteio
# sorteia as cartas oferecidas (3, ou 'cartas_para_o_ultimo' para quem está em último).
# Lendárias ficam mais comuns nas rodadas finais; malditas só a partir de 'maldita_a_partir_da_rodada'.
# Com `raridade`, só entram cartas dela (tabela do baú).
static func sortear(g, m, quantas: int = 3, raridade := "") -> Array:
	var pesos: Dictionary = g.CARD_CFG.get("peso_raridade", {"comum": 60, "rara": 30, "lendaria": 10, "maldita": 8})
	var maldita_ok: bool = g.rodada >= int(g.ccfg("maldita_a_partir_da_rodada", 2))
	var pool: Array = []
	for c in g.CARDS:
		if raridade != "" and str(c.get("raridade", "comum")) != raridade:
			continue
		if not maldita_ok and str(c.get("raridade", "")) == "maldita":
			continue
		if serve(g, m, c):
			pool.append(c)
	var out: Array = []
	for i in range(quantas):
		if pool.is_empty():
			break
		var tot := 0.0
		var w: Array = []
		for c in pool:
			var r := str(c.get("raridade", "comum"))
			var pw := float(pesos.get(r, 10))
			if r == "lendaria":
				pw *= 1.0 + 0.5 * maxf(0.0, g.rodada - 1)
			if m.cards.has(str(c["id"])):
				pw *= g.ccfg("peso_carta_repetida", 0.5)
			if c.get("herois", []).size() == 1:
				# carta do próprio herói aparece bem mais: é a identidade da build
				pw *= g.ccfg("peso_carta_heroi", 4.0)
			w.append(pw)
			tot += pw
		var x := randf() * tot
		var k := 0
		while k < w.size() - 1 and x > w[k]:
			x -= w[k]
			k += 1
		out.append(pool[k])
		pool.remove_at(k)
	return out


# a carta serve para este lutador agora? (herói certo, ainda cabe na build e não briga com ela)
static func serve(g, m, c: Dictionary) -> bool:
	if c.has("herois") and not c["herois"].has(m.cls):
		return false
	return pode_repetir(g, m, c) and not carta_inutil(g, m, c)


# nível da carta na build (quantas cópias o lutador tem)
static func nivel(m, id: String) -> int:
	return m.cards.count(id)


# carta repetida: comuns e raras podem voltar e subir de nível (efeitos somam de novo), até 'max_nivel_carta'
static func pode_repetir(g, m, c: Dictionary) -> bool:
	var n := nivel(m, str(c["id"]))
	if n == 0:
		return true
	if c.get("unica", false):
		return false
	if not str(c.get("raridade", "comum")) in ["comum", "rara"] or c.get("efeitos", {}).has("coringa"):
		return false
	return n < int(g.ccfg("max_nivel_carta", 3))


# carta que não faz sentido para a build: reforça uma skill travada, ou trava uma skill que você reforçou
static func carta_inutil(g, m, c: Dictionary) -> bool:
	var ef: Dictionary = c.get("efeitos", {})
	for k in ["q", "e"]:
		var travada: bool = float(m.mods.get("trava_" + k, 0.0)) > 0.0
		var reforcada := false
		for pre in ["recarga_", "dano_", "cargas_"]:
			if float(m.mods.get(pre + k, 0.0)) > 0.0:
				reforcada = true
		if travada:
			for pre in ["recarga_", "dano_", "cargas_"]:
				if float(ef.get(pre + k, 0.0)) > 0.0:
					return true
		if reforcada and float(ef.get("trava_" + k, 0.0)) > 0.0:
			return true
	return false


# carta Coringa: puxa N cartas surpresa da pilha (sem puxar outro Coringa). Devolve as cartas puxadas.
static func puxar_surpresa(g, m, n: int) -> Array:
	var out: Array = []
	for i in range(n):
		var c := uma_surpresa(g, m)
		if c.is_empty():
			break
		dar_surpresa(g, m, c)
		out.append(c)
	recalcular(g, m)
	return out


# sorteia uma carta surpresa sem entregar ({} = nenhuma serve). Com `raridade`, só dela.
static func uma_surpresa(g, m, raridade := "") -> Dictionary:
	var opts: Array = sortear(g, m, 6, raridade).filter(func(c): return not c.get("efeitos", {}).has("coringa"))
	return {} if opts.is_empty() else opts[randi() % opts.size()]


# entrega a carta surpresa (Coringa ou baú); ela também conta para as conquistas de cartas
static func dar_surpresa(g, m, c: Dictionary) -> void:
	m.cards.append(str(c["id"]))
	if m == g.P[0] and not m.bot:
		g.mstats["cartas"] = int(g.mstats.get("cartas", 0)) + 1
		if str(c.get("raridade", "")) == "lendaria":
			g.mstats["cartas_lendarias"] = int(g.mstats.get("cartas_lendarias", 0)) + 1
	recalcular(g, m)


# quantas cartas o lutador vê neste round (o último colocado vê mais)
static func quantas_ofertas(g, m) -> int:
	if g.rodada > 1 and g.ffa_rank(m) == g.ffa_times():
		return maxi(3, int(g.ccfg("cartas_para_o_ultimo", 4)))
	return 3


# bot escolhe: raridade + vontade de fechar conjunto da família que já tem
static func escolha_do_bot(g, m, opts: Array) -> Dictionary:
	# bot mais fácil às vezes pega uma carta qualquer (data/balance.json -> bots -> carta_aleatoria)
	if randf() < g.BOT.cfg(g, m, "carta_aleatoria"):
		return opts[randi() % opts.size()]
	var cont := contar_familias(g, m.cards)
	var best: Dictionary = opts[0]
	var bs := -1.0
	var ctx: Dictionary = g.BOT.contexto_carta(g, m)
	var perfil: Dictionary = g.BOT.perfil(g, m)
	for c in opts:
		var s := {"comum": 1.0, "rara": 2.0, "lendaria": 3.5, "maldita": 2.5}.get(str(c.get("raridade", "comum")), 1.0) as float
		s += 1.5 * float(cont.get(str(c.get("familia", "")), 0)) + randf() * 1.5
		if c.get("herois", []).size() == 1:
			s += 2.0   # bot também quer a carta do próprio herói
		if not completa_combo(g, m, c).is_empty():
			s += 2.0   # bot também gosta de fechar combo
		# e o momento da partida: cura para quem anda caindo, área com muita gente, fuga para quem está atrás
		s += g.BOT.CEREBRO.nota_carta(efeitos_da_carta(c, m.cls), ctx, perfil)
		if s > bs:
			bs = s
			best = c
	return best


# o que a carta muda no conjunto da família: {fam, antes, depois, ativa (efeitos do degrau que liga, ou {})}
static func efeito_no_conjunto(g, m, c: Dictionary) -> Dictionary:
	var fam := str(c.get("familia", ""))
	var antes := int(contar_familias(g, m.cards).get(fam, 0))
	var out := {"fam": fam, "antes": antes, "depois": antes + 1, "ativa": {}, "prox": 0}
	if m.cards.has(str(c.get("id", ""))):
		# subir de nível não muda o conjunto
		out["depois"] = antes
		return out
	for d in degraus(g, fam):
		if d[0] == antes + 1:
			out["ativa"] = d[1]
		if d[0] > antes + 1 and out["prox"] == 0:
			out["prox"] = d[0]
	return out


# ---------------------------------------------------------------- eventos de round
# sorteia (ou não) o evento do round. Os efeitos do evento valem para todo mundo (veja g.modv).
static func sortear_evento(g) -> void:
	g.evento = {}
	g.ev_mods = {}
	if g.CARD_EVENTS.is_empty() or g.rodada < int(g.ccfg("evento_a_partir_da_rodada", 2)):
		return
	if randf() >= g.ccfg("chance_evento", 0.65):
		return
	# não repete o evento do round anterior e respeita o que o dono desligou na sala
	var pool: Array = []
	for e in g.CARD_EVENTS:
		if str(e["id"]) == g.evento_ant:
			continue
		if bool(e.get("meteoros", false)) and not g.evento_ligado("meteoro"):
			continue
		if bool(e.get("bau", false)) and not g.evento_ligado("bau"):
			continue
		pool.append(e)
	if pool.is_empty():
		return
	g.evento = pool[randi() % pool.size()]
	g.evento_ant = str(g.evento["id"])
	g.ev_mods = g.evento.get("efeitos", {})
	var snd: String = {"lua_de_sangue": "evento_lua_sangue", "chuva_de_criticos": "evento_noite_criticos",
		"terra_em_chamas": "evento_terra_chamas"}.get(g.evento_ant, "evento_" + g.evento_ant)
	if g.sfx.has_file(snd):
		g.sfx.play(snd, -2.0)
	if g.evento_ant == "lua_de_sangue":
		g.sfx.play_loop("lua_sangue_loop", -14.0)
	else:
		g.sfx.stop_loop("lua_sangue_loop")


# ---------------------------------------------------------------- coroa do líder
# no começo do round, quem está sozinho na liderança (com pontos) usa a coroa
static func escolher_coroa(g) -> void:
	g.crown = null
	if g.rodada <= 1 or g.P.is_empty():
		return
	var order: Array = g.P.duplicate()
	order.sort_custom(func(a, b): return g.ffa_better(a, b))
	# mesmo desempate do placar (pontos, rounds vencidos, abates): só não tem coroa se empatar em tudo
	if order[0].pts > 0 and (order.size() < 2 or g.ffa_better(order[0], order[1])):
		g.crown = order[0]
	# duplas: a coroa vai para o melhor da dupla líder, se a dupla estiver sozinha na frente
	if g.ffa_duplas:
		g.crown = null
		var lados: Array = g.ffa_lados()
		if order[0].pts > 0 and (lados.size() < 2 or g.ffa_rank(lados[1]) > 1):
			g.crown = order[0]


# ---------------------------------------------------------------- começo de round
# bônus que valem a cada round: escudo, ult inicial, voltas da morte. Chame depois de escolher a carta.
static func bonus_de_round(g, m) -> void:
	m.voltas = 0
	m.chg_t.erase("mchama_ate")   # Mori: a Chama Teimosa volta acesa em todo round
	if m.cls in ["aurelia", "gravion", "anthares", "solenne", "tekton", "sirius"]:
		g.SK[m.cls].zerar(m)
	m.gravion_marca_ate = 0.0
	m.luz_cura_t = 0.0
	m.luz_fraco_t = 0.0
	m.duelo_com = null
	m.duelo_ate = 0.0
	m.duelo_rei = false
	m.burn_t = 0.0
	m.burn_dps = 0.0
	var esc: float = g.modv(m, "escudo_por_round")
	if esc > 0.0 and m.hp > 0.0:
		g.escudar(m, maxf(m.escudo, m.maxhp * esc))
		m.escudo_t = maxf(m.escudo_t, g.ccfg("escudo_duracao", 20.0))
	var ui: float = g.modv(m, "ult_inicial")
	if ui > 0.0:
		m.ult = minf(100.0, m.ult + 100.0 * ui)


# ---------------------------------------------------------------- no combate (chamado por combate/combate.gd)
# multiplicador de dano do atacante contra o alvo (fúria, caçador de coroa, vingança e dano por skill)
static func mult_ataque(g, s, t, src: String = "") -> float:
	var k := 1.0
	if src in ["b", "q", "e", "r"]:
		k *= maxf(0.1, 1.0 + g.modv(s, "dano_" + src))
	if t == s.nemesis and g.modv(s, "vinganca") > 0.0:
		k *= 1.0 + g.modv(s, "vinganca")
	if g.modv(s, "furia") > 0.0 and s.hp < s.maxhp * g.ccfg("furia_abaixo_de", 0.4):
		k *= 1.0 + g.modv(s, "furia")
	if t == g.crown and g.modv(s, "cacador") > 0.0:
		k *= 1.0 + g.modv(s, "cacador")
	return k


# carta de especialista: skill travada não sai (a tecla é ignorada antes do herói agir)
static func travar_skills(g, m) -> void:
	if g.modv(m, "trava_q") > 0.0:
		m.pq = false
		if m.aim == "q":
			m.aim = ""
	if g.modv(m, "trava_e") > 0.0:
		m.pe = false
		m.eh = false
		if m.aim == "e":
			m.aim = ""


# carta Pé de Coelho: chance de o golpe errar (não vale para zona, queimadura e espinhos)
static func sorte_esquiva(g, t, o: Dictionary) -> bool:
	var ch: float = g.modv(t, "esquiva_chance")
	if ch <= 0.0 or o.get("dot", false) or str(o.get("src", "")) in ["zona", "queimar", "espinhos"]:
		return false
	return randf() < ch


# depois de um golpe que tirou vida: chance de atordoar e queimadura
static func ao_acertar(g, s, t, real: float, o: Dictionary) -> void:
	if o.get("dot", false) or str(o.get("src", "")) in ["espinhos", "zona", "queimar", "explosao"] or t.hp <= 0.0:
		return
	var at: float = g.modv(s, "atordoar_chance")
	if at > 0.0 and randf() < at and t.armor <= 0.0:
		g.cc(t, "stun", g.ccfg("atordoar_duracao", 0.45), s)
	# Ferida: o alvo cura menos por um tempo (a mais forte vale). A cura passa por main.gd curar().
	var fer := corte_de_cura(g, g.modv(s, "ferida"))
	if fer > 0.0 and real > 0.0:
		t.ferida = maxf(fer, t.ferida if t.ferida_t > 0.0 else 0.0)
		var duracao_ferida: float = g.ccfg("ferida_duracao", 3.0)
		STATUS.registrar(t, "ferida", duracao_ferida)
		t.ferida_t = duracao_ferida
	var q: float = g.modv(s, "queimar")
	if q > 0.0 and real > 0.0:
		var dur := maxf(0.5, g.ccfg("queimar_duracao", 2.0))
		# a queimadura nova substitui a antiga se for mais forte
		var dps := real * q / dur
		if t.burn_t <= 0.0 or dps >= t.burn_dps:
			t.burn_dps = dps
			t.burn_by = s
		t.burn_t = dur


# golpe que mataria: a carta "volta da morte" segura o lutador uma vez por round. Devolve true se segurou.
static func segurar_morte(g, t) -> bool:
	if g.mode != "ffa" or t.dummy or t.hp > 0.0:
		return false
	if g.modv(t, "segunda_chance") <= float(t.voltas):
		return false
	t.voltas += 1
	t.hp = t.maxhp * g.ccfg("segunda_chance_vida", 0.35)
	var prot: float = g.ccfg("segunda_chance_invulneravel", 1.2)
	t.inv = maxf(t.inv, prot)
	t.imm = maxf(t.imm, prot)
	return true


# alvo caiu: explosão, disparada e coroa. Devolve o que aconteceu para o efeito visual.
static func ao_cair(g, t, killer) -> Dictionary:
	var res := {"explodiu": 0.0, "coroa": false}
	if g.mode != "ffa":
		return res
	t.burn_t = 0.0
	if killer != null:
		t.nemesis = killer
	var ex: float = g.modv(t, "explosao_ao_morrer")
	if ex > 0.0:
		res["explodiu"] = g.ccfg("explosao_raio", 130.0)
		for o in g.P.duplicate():
			if o != t and o.hp > 0.0 and Vector2(o.x - t.x, o.y - t.y).length() <= res["explodiu"]:
				g.dmg(o, t.maxhp * ex, t, {"src": "explosao", "kb": 260.0, "ka": atan2(o.y - t.y, o.x - t.x)})
	# Dominó: quem você elimina explode logo depois; cada elo da corrente bate menos
	if killer != null and killer != t and g.modv(killer, "domino") > 0.0:
		var elo := int(g.last_hit.get("elo", 0))
		if elo < int(g.ccfg("domino_elos", 5)):
			g.add_area({"o": killer, "src": "explosao", "k": "c", "x": t.x, "y": t.y, "r": g.ccfg("domino_raio", 110.0),
				"delay": g.ccfg("domino_atraso", 0.35), "dmg": g.ccfg("domino_dano", 150.0) * pow(g.ccfg("domino_queda", 0.75), elo),
				"kb": 160.0, "col": Color(1.0, 0.45, 0.75), "efx": "cartas/domino", "elo": elo + 1})
	if killer != null:
		var vel: float = g.modv(killer, "velocidade_ao_abater")
		if vel > 0.0:
			killer.buff_vel_t = maxf(killer.buff_vel_t, vel)
			killer.status_total["aceleracao"] = maxf(float(killer.status_total.get("aceleracao", 0.0)), vel)
			killer.status_flash["aceleracao"] = 0.55
	if t == g.crown:
		g.crown = null
		if killer != null:
			killer.pts += int(g.ccfg("pontos_por_derrubar_coroa", 2))
			g.somar_pontos_time(killer.team, g.pcfg("pontos_objetivo", 150), "OBJETIVO")
			res["coroa"] = true
	return res


# ---------------------------------------------------------------- cartas que mudam o jeito de jogar
# Só o anfitrião chama. O que aparece vai para todos pela rede: áreas, posições e efeitos (data/efeitos_skill/cartas.json).

# Rastro de Pólvora: o dash deixa uma carga no ponto de saída, que explode sozinha
static func ao_dar_dash(g, m) -> void:
	if g.modv(m, "polvora") <= 0.0:
		return
	g.add_area({"o": m, "src": "explosao", "k": "c", "x": m.x, "y": m.y, "r": g.ccfg("polvora_raio", 85.0),
		"delay": g.ccfg("polvora_atraso", 0.6), "dmg": g.ccfg("polvora_dano", 120.0), "kb": 220.0,
		"col": Color(1.0, 0.55, 0.2), "efx": "cartas/polvora"})


# Titã: quanto cresce uma área que é golpe de perto (cone, ou círculo em volta do próprio dono).
# Área jogada longe, ult e explosão ficam como estão.
static func mult_alcance_perto(g, a: Dictionary) -> float:
	var o = a.get("o")
	if o == null or not str(a.get("src", "")) in ["b", "q", "e"]:
		return 1.0
	if str(a["k"]) != "f" and Vector2(float(a["x"]) - o.x, float(a["y"]) - o.y).length() > 1.0:
		return 1.0
	return 1.0 + g.modv(o, "alcance_perto")


# o mesmo aumento no indicador de mira (só b, q e e)
static func mult_alcance_mira(g, m, k: String) -> float:
	return 1.0 + (g.modv(m, "alcance_perto") if k in ["b", "q", "e"] else 0.0)


# Troca de Destino: o primeiro inimigo que o Q acerta troca de lugar com o dono (uma troca por tiro).
# Esquiva, bloqueio, armadura, dash e escudo que absorve o golpe todo seguram a troca.
static func trocar_de_lugar(g, p: Dictionary, t, golpe: Dictionary) -> void:
	var o = p["o"]
	if str(p.get("src", "")) != "q" or p.get("trocou", false) or g.modv(o, "troca_q") <= 0.0:
		return
	if o.hp <= 0.0 or t.hp <= 0.0 or golpe["esquiva"] or golpe["bloqueado"] or golpe["parry"]:
		return
	if float(golpe["aplicado"]) <= 0.0 or t.armor > 0.0 or t.imm > 0.0 or t.dash > 0.0:
		return
	p["trocou"] = true
	var a := Vector2(o.x, o.y)
	var b := Vector2(t.x, t.y)
	for par in [[o, b], [t, a]]:
		par[0].x = par[1].x
		par[0].y = par[1].y
		par[0].kx = 0.0
		par[0].ky = 0.0
		par[0].dash = 0.0
	g.fx.skill("cartas/troca", o, {"x": b.x, "y": b.y})
	g.fx.skill("cartas/troca", t, {"x": a.x, "y": a.y})
	# fio de luz entre os dois: pontos curtos pelo caminho
	for i in range(1, 7):
		var q := a.lerp(b, float(i) / 7.0)
		g.fx.skill("cartas/troca_fio", null, {"x": q.x, "y": q.y})


# queimadura: tira vida aos poucos (chamado no passo de cada lutador)
static func passo(g, m, dt: float) -> void:
	if m.burn_t <= 0.0 or m.hp <= 0.0:
		return
	m.burn_t -= dt
	m.burn_tick -= dt
	if m.burn_tick <= 0.0:
		m.burn_tick = 0.25
		var by = m.burn_by if (m.burn_by != null and is_instance_valid(m.burn_by)) else null
		g.dmg(m, m.burn_dps * 0.25, by, {"src": "queimar", "snd": "", "dot": true})
	if m.burn_t <= 0.0:
		m.burn_dps = 0.0
		m.burn_by = null


# ---------------------------------------------------------------- baú de cartas (no meio do round)
# Depois de 'bau_aparece_em' segundos o round pode ('chance_bau') soltar um baú dentro da zona.
# Quem ficar em cima dele (dentro de 'bau_raio', pode se mexer e desviar) sozinho por 'bau_segundos_para_abrir' ganha 1 carta surpresa.
# Se outro lutador vivo também estiver em cima, ninguém abre (é disputa!). g.bau guarda o estado.
static func bau_passo(g, dt: float) -> void:
	if g.mode != "ffa" or not g.evento_ligado("bau"):
		return   # dono desligou o baú nesta sala
	if g.bau.is_empty():
		# evento Febre do Ouro ("bau": true): o baú cai com certeza e na metade do tempo
		var febre := bool(g.evento.get("bau", false))
		var quando: float = g.ccfg("bau_aparece_em", 22.0) * (0.5 if febre else 1.0)
		if g.bau_sorteado or g.rodada_t < quando:
			return
		g.bau_sorteado = true
		if not febre and randf() >= g.ccfg("chance_bau", 0.6):
			return
		var pos := _lugar_do_bau(g)
		g.bau = {"x": pos.x, "y": pos.y, "cai": 0.0, "abre": 0.0, "quem": null, "qual": BAU_LOOT.sortear_qualidade(g)}
		g.fx.banner("UM BAÚ DE CARTAS CAIU NA ARENA!", Color(1.0, 0.8, 0.35), 22, 1.8, 140.0)
		if g.has_method("narracao_anunciar"):
			g.narracao_anunciar("bau")
		g.sfx.play_loop("bau_loop", -12.0)
		return
	var b: Dictionary = g.bau
	if b["cai"] < 1.0:
		b["cai"] = minf(1.0, float(b["cai"]) + dt * 2.0)
		if b["cai"] >= 1.0:   # bateu no chão
			g.sfx.play("bau_cai")
			g.fx.ring(b["x"], b["y"], 50.0, Color(1.0, 0.85, 0.4), 0.35)
			g.fx.add_shake(4.0)
		return
	var raio: float = g.ccfg("bau_raio", 34.0)
	var em_cima: Array = []
	for m in g.P:
		if m.hp > 0.0 and Vector2(m.x - b["x"], m.y - b["y"]).length() <= raio:
			em_cima.append(m)
	if em_cima.size() == 1:
		if b["quem"] != em_cima[0]:
			b["quem"] = em_cima[0]
			b["abre"] = 0.0
		b["abre"] = float(b["abre"]) + dt * (1.0 + g.modv(em_cima[0], "bau_rapido"))   # carta Ímã de Ouro
		if b["abre"] >= g.ccfg("bau_segundos_para_abrir", 2.5):
			_abrir_bau(g, em_cima[0])
	else:
		# ninguém (esfria devagar) ou disputa (trava)
		if em_cima.is_empty():
			b["abre"] = maxf(0.0, float(b["abre"]) - dt)


static func _abrir_bau(g, m) -> void:
	g.boletim.somar(g, m, "baus")
	g.somar_pontos_time(m.team, g.pcfg("pontos_objetivo", 150), "OBJETIVO")
	var b: Dictionary = g.bau
	var antes := combos_ativos(g, m.cards)
	var ganhou: Array = BAU_LOOT.abrir(g, m, str(b.get("qual", "comum")))
	anunciar_combos(g, m, antes)
	g.bau = {}
	# o que saiu, para o desenho acender na cor certa: a carta mais rara, se vier mais de uma
	var rar := "comum"
	for c in ganhou:
		var rc := str(c.get("raridade", "comum"))
		if RARIDADES.find(rc) > RARIDADES.find(rar):
			rar = rc
	g.bau_fim = {"rar": rar, "n": int(g.bau_fim.get("n", 0)) + 1}
	g.fx.pixel_burst(b["x"], b["y"] - 10.0, Color(1.0, 0.8, 0.35), 26)
	g.fx.ring(b["x"], b["y"], 60.0, Color(1.0, 0.85, 0.4), 0.45)
	var nome := str(ganhou[0].get("nome", "")).to_upper() if not ganhou.is_empty() else "NADA"
	if m == g.P[0] and not m.bot:
		g.fx.banner("BAÚ: " + nome, Color(1.0, 0.8, 0.35), 26, 2.0, 200.0)
		g.mstats["baus"] = int(g.mstats.get("baus", 0)) + 1
	else:
		g.fx.banner("%s ABRIU O BAÚ: %s" % [m.pname.to_upper(), nome], Color(1.0, 0.8, 0.35), 18, 1.8, 330.0)
	g.sfx.stop_loop("bau_loop")
	g.sfx.play("bau_abre")
	if rar == "lendaria":
		g.sfx.play("card_legend")
	elif rar == "maldita":
		g.sfx.play("card_curse")


# lugar do baú: ponto sorteado no miolo da zona, longe dos obstáculos
static func _lugar_do_bau(g) -> Vector2:
	var meio: Vector2 = g.zone_manager.centro_px   # a zona anda para o lugar sorteado da rodada
	for i in range(30):
		var a := randf() * TAU
		var r: float = sqrt(randf()) * 0.55 * g.zone_k
		var p: Vector2 = Vector2(meio.x + cos(a) * g.RAD.x * r, meio.y + sin(a) * g.RAD.y * r)
		var livre := true
		for o in g.obstacles:
			if o.grow(40.0).has_point(p):
				livre = false
				break
		if livre:
			return p
	return meio


# bot: vale a pena ir no baú? (perto o bastante, ou já está abrindo). Devolve a direção ou ZERO.
static func bau_rumo(g, m) -> Vector2:
	if g.mode != "ffa" or g.bau.is_empty() or float(g.bau["cai"]) < 1.0:
		return Vector2.ZERO
	var d := Vector2(float(g.bau["x"]) - m.x, float(g.bau["y"]) - m.y)
	if d.length() > g.ccfg("bots_buscam_bau", 420.0):
		return Vector2.ZERO
	if d.length() < g.ccfg("bau_raio", 34.0) * 0.5:
		return Vector2(0.0001, 0.0)   # já em cima: fica parado
	return d.normalized()


# ---------------------------------------------------------------- chuva de meteoros (evento)
# Evento com "meteoros": true. A cada 'meteoro_intervalo' segundos um meteoro mira perto de um lutador
# vivo: aparece o aviso no chão e, depois de 'meteoro_aviso' segundos, cai tirando 'meteoro_dano'
# da vida máxima de quem estiver dentro de 'meteoro_raio'. g.meteoros guarda os que estão caindo.
static func meteoros_passo(g, dt: float) -> void:
	if g.mode != "ffa" or not g.evento_ligado("meteoro"):
		return   # dono desligou os meteoros nesta sala
	for mt in g.meteoros:
		mt["t"] = float(mt["t"]) + dt
	var aviso: float = g.ccfg("meteoro_aviso", 1.3)
	for mt in g.meteoros.duplicate():
		if mt["t"] >= aviso:
			g.meteoros.erase(mt)
			_meteoro_cai(g, mt)
	if not bool(g.evento.get("meteoros", false)) or g.card_open or g.rodada_t < 4.0:
		return
	g.meteoro_t -= dt
	if g.meteoro_t > 0.0:
		return
	g.meteoro_t = g.ccfg("meteoro_intervalo", 2.2) * (0.7 + randf() * 0.6)
	var vivos: Array = g.P.filter(func(o): return o.hp > 0.0)
	if vivos.is_empty():
		return
	var alvo = vivos[randi() % vivos.size()]
	var off := Vector2.from_angle(randf() * TAU) * randf() * 110.0
	g.meteoros.append({"x": alvo.x + off.x, "y": alvo.y + off.y, "t": 0.0})
	if g.has_method("narracao_anunciar"):
		g.narracao_anunciar("meteoro")
	# assobio só para os meteoros perto de você (senão vira barulho)
	if Vector2(alvo.x + off.x - g.P[0].x, alvo.y + off.y - g.P[0].y).length() < 520.0:
		g.sfx.play("meteoro")


static func _meteoro_cai(g, mt: Dictionary) -> void:
	var raio: float = g.ccfg("meteoro_raio", 70.0)
	var dano: float = g.ccfg("meteoro_dano", 0.18)
	g.fx.ring(mt["x"], mt["y"], raio, Color(1.0, 0.55, 0.2), 0.4, 5.0)
	g.fx.pixel_burst(mt["x"], mt["y"], Color(1.0, 0.5, 0.15), 22, 300.0)
	g.fx.pixel_burst(mt["x"], mt["y"], Color(0.35, 0.28, 0.25), 12, 180.0)
	g.fx.add_shake(5.0)
	g.sfx.play("meteoro_impacto", -2.0)
	for o in g.P.duplicate():
		if o.hp > 0.0 and Vector2((o.x - mt["x"]) / raio, (o.y - mt["y"]) / (raio * 0.55)).length() <= 1.0:
			g.dmg(o, o.maxhp * dano, null, {"src": "meteoro", "kb": 220.0, "ka": atan2(o.y - mt["y"], o.x - mt["x"])})


# bot: está em cima de um aviso de meteoro? Devolve a direção para fugir (ou ZERO)
static func meteoro_perigo(g, m) -> Vector2:
	var raio: float = g.ccfg("meteoro_raio", 70.0) + 20.0
	for mt in g.meteoros:
		var d := Vector2(m.x - float(mt["x"]), (m.y - float(mt["y"])) / 0.55)
		if d.length() < raio:
			return d.normalized() if d.length() > 1.0 else Vector2.RIGHT
	return Vector2.ZERO


# ---------------------------------------------------------------- texto das cartas
# linhas de efeito prontas para desenhar: [{v: "+12%", r: "Dano", bom: true}, ...]
static func linhas(g, ef: Dictionary) -> Array:
	var out: Array = []
	for k in ef:
		var info: Dictionary = g.CARD_INFO.get(k, {"rotulo": k, "tipo": "%"})
		var v := float(ef[k])
		var tipo := str(info.get("tipo", "%"))
		var vs := ""
		match tipo:
			"%":
				vs = "%+d%%" % roundi(v * 100.0) if absf(v * 100.0 - roundi(v * 100.0)) < 0.05 else "%+.1f%%" % (v * 100.0)
				vs = vs.replace(".", ",")
			"n":
				vs = "%+d" % roundi(v)
			"s":
				vs = "%ds" % roundi(v)
			"menos":
				# resistência e tenacidade: mostra quanto deixa de passar
				vs = "%+d%%" % -roundi((1.0 - fator_menos(v)) * 100.0)
			"corte":
				vs = "-%d%%" % roundi(v * 100.0)
		# "ruim": true no efeitos_info = efeito que é um preço (ex.: skill travada)
		out.append({"v": vs, "r": _rotulo(g, str(info.get("rotulo", k))), "bom": (v >= 0.0) != bool(info.get("ruim", false))})
	return out


# rótulo com {campo} do config de cartas.json trocado pelo número de verdade
static func _rotulo(g, txt: String) -> String:
	if not "{" in txt:
		return txt
	txt = IDIOMA.t(txt)
	for k in g.CARD_CFG:
		if ("{%s}" % k) in txt:
			txt = txt.replace("{%s}" % k, str(snappedf(float(g.CARD_CFG[k]), 0.1)).trim_suffix(".0"))
	return txt
