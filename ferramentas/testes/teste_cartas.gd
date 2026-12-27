extends RefCounted
# Testes das cartas do TODOS CONTRA TODOS: conjuntos, vida, volta da morte, sangrar sem matar,
# eventos, coroa, explosão, queimadura, sorteio, texto, especialista, Coringa, Pé de Coelho, Rancor, baú de cartas, combos secretos e meteoros. Regras em nucleo/cartas.gd.
# Devolve a lista de problemas (vazia = tudo certo).

const CARTAS := preload("res://nucleo/cartas.gd")
const GUARDAR := ["P", "mode", "mstats", "gtime", "team_kills", "feed", "streak_n", "streak_t", "last_hit", "ev_mods", "evento", "crown", "rodada", "bau", "bau_fim", "bau_sorteado", "rodada_t", "meteoros", "meteoro_t", "match_t"]


static func rodar(sim) -> Array:
	seed(147)   # sorteio deterministico: teste nao pode falhar por azar no CI
	var problemas: Array = []
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	var adm_god = sim.adm.get("god", false)
	sim.adm["god"] = false
	sim.mode = "ffa"
	sim.mstats = {}
	sim.ev_mods = {}
	sim.evento = {}
	sim.crown = null
	var testes := 0
	var falha := func(s: String): problemas.append("Cartas: " + s)

	# 23. cartas de herói: só do dono, únicas e com efeito ligado
	testes += 1
	var d23 = _dupla(sim)
	var a23 = d23[0]
	a23.cls = "arc"
	sim.rodada = 3
	var viu_sniper := false
	for i in range(60):
		for c in CARTAS.sortear(sim, a23, 3):
			if c.get("herois", []).size() == 1 and str(c["herois"][0]) != "arc":
				falha.call("carta de outro herói apareceu para a Lyra: %s" % c["id"])
			if str(c["id"]) == "skilled_sniper":
				viu_sniper = true
	if not viu_sniper:
		falha.call("Skilled Sniper nunca apareceu para a Lyra em 60 sorteios")
	var sniper: Dictionary = sim.card_by_id("skilled_sniper")
	sim.apply_card(a23, sniper)
	if sim.modv(a23, "so_carregado") != 0.0 or sim.modv(a23, "dano_tiro_carregado") <= 0.0 or sim.modv(a23, "alcance_tiro_carregado") <= 0.0 or sim.modv(a23, "precisao_tiro_carregado") <= 0.0 or CARTAS.pode_repetir(sim, a23, sniper):
		falha.call("Skilled Sniper: bonus de tiro carregado ou unicidade quebrados")
	var linhas_sniper := str(CARTAS.linhas(sim, sniper.get("efeitos", {})))
	if not linhas_sniper.contains("Dano do tiro carregado") or not linhas_sniper.contains("Alcance do tiro carregado") or not linhas_sniper.contains("Precisão do tiro carregado") or not str(sniper.get("lore", "")).contains("tiro rápido continua"):
		falha.call("Skilled Sniper: tooltip nao explica bonus sem forcar carga cheia")


	# 1. duas cartas da mesma família ligam o conjunto de 2
	testes += 1
	var d := _dupla(sim)
	var a = d[0]
	var b = d[1]
	var lam: Array = sim.CARDS.filter(func(c): return str(c.get("familia", "")) == "lamina" and not c.has("herois"))
	var bonus2 := float(sim.CARD_FAM["lamina"]["conjuntos"]["2"].get("critico", 0.0))
	var base_crit := float(lam[0]["efeitos"].get("critico", 0.0)) + float(lam[1]["efeitos"].get("critico", 0.0))
	sim.apply_card(a, lam[0])
	sim.apply_card(a, lam[1])
	if not is_equal_approx(sim.modv(a, "critico"), base_crit + bonus2):
		falha.call("conjunto de 2 não somou: crítico %.2f (esperado %.2f)" % [sim.modv(a, "critico"), base_crit + bonus2])

	# 2. carta de vida aumenta a vida máxima sobre a base do herói (e cura o que ganhou)
	testes += 1
	d = _dupla(sim)
	a = d[0]
	var base_hp: float = sim.CLS["war"]["hp"] * sim.ccfg("vida_mult", 1.0)   # Ascensão: vida maior para todos
	sim.apply_card(a, sim.card_by_id("pele_de_pedra"))
	if not is_equal_approx(a.maxhp, base_hp * 1.2) or not is_equal_approx(a.hp, a.maxhp):
		falha.call("vida: maxhp %.1f hp %.1f (esperado %.1f)" % [a.maxhp, a.hp, base_hp * 1.2])

	# 2b. vida maior da Ascensão (cartas.json, vida_mult): todo herói nasce com ela, só nesse modo,
	# e a comparação da carta mostra a vida de verdade
	testes += 1
	if not is_equal_approx(sim.ccfg("vida_mult", 1.0), 1.8):
		falha.call("vida_mult da Ascensão em %.2f (esperado 1.80)" % sim.ccfg("vida_mult", 1.0))
	for cls in sim.ORDER:
		var normal: float = sim.CLS[cls]["hp"]
		var m_ffa = sim.make_fighter(cls, sim.CENTER.x, false)
		if not is_equal_approx(m_ffa.maxhp, normal * 1.8) or m_ffa.hp != m_ffa.maxhp or m_ffa.ghost_hp != m_ffa.maxhp:
			falha.call("%s nasceu na Ascensão com vida %.0f de %.0f (esperado %.0f)" % [cls, m_ffa.hp, m_ffa.maxhp, normal * 1.8])
		for outro in ["treino", "runas", "3x3"]:   # runas multiplica sozinho (data/runas.json)
			sim.mode = outro
			if not is_equal_approx(sim.make_fighter(cls, sim.CENTER.x, false).maxhp, normal):
				falha.call("%s: a vida maior da Ascensão vazou para o modo %s" % [cls, outro])
		sim.mode = "ffa"
	d = _dupla(sim)
	var linha_vida: Array = load("res://interface/conta_skill.gd").comparar(sim, d[0], sim.card_by_id("pele_de_pedra")).filter(func(l): return str(l["r"]) == load("res://interface/idioma.gd").t("Vida máxima"))
	var war_hp: float = sim.CLS["war"]["hp"] * 1.8
	if linha_vida.size() != 1 or int(str(linha_vida[0]["a"])) != roundi(war_hp) or int(str(linha_vida[0]["d"])) != roundi(war_hp * 1.2):
		falha.call("comparação da carta de vida mostra %s (esperado %d e %d)" % [linha_vida, roundi(war_hp), roundi(war_hp * 1.2)])

	# 3. volta da morte segura um golpe fatal por round, o segundo derruba
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.mods = {"segunda_chance": 1.0}
	sim.dmg(b, 9999.0, a)
	if b.hp <= 0.0 or b.deaths != 0:
		falha.call("volta da morte não segurou (hp %.1f, mortes %d)" % [b.hp, b.deaths])
	b.inv = 0.0
	sim.dmg(b, 9999.0, a)
	if b.hp > 0.0:
		falha.call("volta da morte segurou duas vezes no mesmo round")

	# 3b. dash ou skill logo depois de voltar não encurta a proteção (todo herói)
	testes += 1
	var prot_volta: float = sim.ccfg("segunda_chance_invulneravel", 1.2)
	for cls in sim.ORDER:
		d = _dupla(sim)
		a = d[0]
		b = sim.make_fighter(cls, sim.CENTER.x + 200.0, false)
		b.team = 1
		b.mods = {"segunda_chance": 1.0}
		b.inv = 0.0
		b.chg_t["mchama_ate"] = sim.gtime + 99.0   # Mori: a Chama Teimosa já foi, quem segura é a carta
		sim.P[2] = b
		sim.dmg(b, 9999.0, a)
		b.ps = true
		b.cd["s"] = 0.0
		sim.upd(b, 1.0 / 30.0)
		if b.cd["s"] <= 0.0:
			falha.call("%s não deu dash depois de voltar da morte" % cls)
		if b.inv < prot_volta - 0.1:
			falha.call("%s: o dash encurtou a proteção da volta da morte para %.2f s" % [cls, b.inv])

	# 3c. Mori com a carta: a Chama Teimosa segura o primeiro golpe fatal e a carta, o segundo
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = sim.make_fighter("mori", sim.CENTER.x + 20.0, false)
	b.team = 1
	b.mods = {"segunda_chance": 1.0}
	b.inv = 0.0
	sim.P[2] = b
	sim.dmg(b, 9999.0, a)
	if b.hp != 1.0 or b.voltas != 0:
		falha.call("Mori: a carta foi gasta junto com a Chama Teimosa (vida %.1f, voltas %d)" % [b.hp, b.voltas])
	b.inv = 0.0
	sim.dmg(b, 9999.0, a)
	if b.voltas != 1 or not is_equal_approx(b.hp, b.maxhp * sim.ccfg("segunda_chance_vida", 0.35)):
		falha.call("Mori: a carta não segurou depois da Chama Teimosa (vida %.1f, voltas %d)" % [b.hp, b.voltas])

	# 4. carta maldita que sangra nunca mata
	testes += 1
	d = _dupla(sim)
	b = d[1]
	b.mods = {"regeneracao": -0.5}
	b.hp = 3.0
	for i in range(20):
		sim.upd(b, 0.1)
	if b.hp < 1.0 or b.hp > 3.0:
		falha.call("sangrar: vida %.2f (devia parar em 1)" % b.hp)

	# 5. evento do round vale para todos, mesmo sem cartas
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	sim.ev_mods = {"dano": 0.5}
	var hp0: float = b.hp
	sim.dmg(b, 10.0, a)
	if not is_equal_approx(hp0 - b.hp, 15.0):
		falha.call("evento +50%% de dano: tirou %.1f (esperado 15)" % (hp0 - b.hp))
	sim.ev_mods = {}

	# 6. derrubar quem usa a coroa dá os pontos extras
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	sim.crown = b
	var pts0: int = a.pts
	sim.dmg(b, 9999.0, a)
	var extra := int(sim.ccfg("pontos_por_abate", 1)) + int(sim.ccfg("pontos_por_derrubar_coroa", 2))
	if a.pts - pts0 != extra or sim.crown != null:
		falha.call("coroa: ganhou %d pontos (esperado %d), coroa ainda em alguém: %s" % [a.pts - pts0, extra, str(sim.crown != null)])

	# 7. explosão ao cair acerta quem está perto
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.mods = {"explosao_ao_morrer": 0.3}
	var hpa: float = a.hp
	sim.dmg(b, 9999.0, a)
	if a.hp >= hpa:
		falha.call("explosão ao cair não acertou quem estava perto")

	# 8. queimadura continua tirando vida depois do golpe
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	a.mods = {"queimar": 1.0}
	sim.dmg(b, 10.0, a)
	var hpb: float = b.hp
	for i in range(10):
		CARTAS.passo(sim, b, 0.25)
	if b.hp >= hpb - 5.0:
		falha.call("queimadura: tirou só %.1f em 2,5 s (esperado ~10)" % (hpb - b.hp))

	# 9. sorteio: sem malditas no round 1, cartas sem repetir e só do herói certo
	testes += 1
	d = _dupla(sim)
	a = d[0]
	sim.rodada = 1
	for i in range(30):
		for c in sim.roll_cards(a, 4):
			if str(c.get("raridade", "")) == "maldita":
				falha.call("carta maldita no round 1")
				break
			if c.has("herois") and not c["herois"].has(a.cls):
				falha.call("carta '%s' oferecida a herói errado" % c["id"])
				break

	# 10. texto da carta sai pronto
	testes += 1
	var ln: Array = CARTAS.linhas(sim, {"dano": 0.12, "vida": -0.15, "projeteis": 2})
	if ln.size() != 3 or ln[0]["v"] != "+12%" or ln[1]["v"] != "-15%" or ln[1]["bom"] or ln[2]["v"] != "+2":
		falha.call("texto das cartas: %s" % str(ln))

	# 11. carta de especialista: E travado não sai e o Q fica mais forte
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	sim.apply_card(a, sim.card_by_id("voto_do_relampago"))
	a.pe = true
	a.eh = true
	a.pq = true
	CARTAS.travar_skills(sim, a)
	if a.pe or a.eh or not a.pq:
		falha.call("trava do E: pe %s eh %s pq %s" % [a.pe, a.eh, a.pq])
	hp0 = b.hp
	sim.dmg(b, 10.0, a, {"src": "q", "tipo_dano": "verdadeiro", "sem_escala": true})
	if not is_equal_approx(hp0 - b.hp, 12.0):
		falha.call("dano do Q +20%%: tirou %.1f (esperado 12)" % (hp0 - b.hp))

	# 12. não oferece carta que reforça skill travada (nem trava skill reforçada)
	testes += 1
	if not CARTAS.carta_inutil(sim, a, sim.card_by_id("reflexo_treinado")) or not CARTAS.carta_inutil(sim, a, sim.card_by_id("mao_unica")):
		falha.call("sorteio ofereceu carta inútil para quem travou o E")
	if CARTAS.carta_inutil(sim, a, sim.card_by_id("lamina_afiada")):
		falha.call("carta comum marcada como inútil")

	# 13. Coringa puxa 2 cartas surpresa
	testes += 1
	d = _dupla(sim)
	a = d[0]
	sim.apply_card(a, sim.card_by_id("coringa"))
	if a.cards.size() != 3:
		falha.call("Coringa: build com %d cartas (esperado 3)" % a.cards.size())

	# 14. Pé de Coelho com 100% faz o golpe errar; Rancor bate mais em quem te derrubou
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.mods = {"esquiva_chance": 1.0}
	hp0 = b.hp
	sim.dmg(b, 10.0, a)
	if b.hp != hp0:
		falha.call("Pé de Coelho 100%% ainda tomou dano")
	b.mods = {}
	a.mods = {"vinganca": 0.5}
	a.nemesis = b
	sim.dmg(b, 10.0, a)
	if not is_equal_approx(hp0 - b.hp, 15.0):
		falha.call("Rancor +50%%: tirou %.1f (esperado 15)" % (hp0 - b.hp))

	# 15. carta repetida sobe de nível: efeito soma de novo, mas o conjunto conta uma vez só; lendária não repete
	testes += 1
	d = _dupla(sim)
	a = d[0]
	var afiada: Dictionary = sim.card_by_id("lamina_afiada")
	sim.apply_card(a, afiada)
	sim.apply_card(a, afiada)
	var por_carta := float(afiada["efeitos"]["dano"])
	if not is_equal_approx(sim.modv(a, "dano"), por_carta * 2.0):
		falha.call("nível II: dano %.2f (esperado %.2f)" % [sim.modv(a, "dano"), por_carta * 2.0])
	if int(CARTAS.contar_familias(sim, a.cards).get("lamina", 0)) != 1:
		falha.call("carta repetida contou duas vezes no conjunto")
	sim.apply_card(a, afiada)
	if CARTAS.pode_repetir(sim, a, afiada):
		falha.call("carta passou do nível máximo")
	sim.apply_card(a, sim.card_by_id("fenix"))
	if CARTAS.pode_repetir(sim, a, sim.card_by_id("fenix")):
		falha.call("lendária pode repetir")

	# 16. bot prefere atacar quem usa a coroa (mesma distância)
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	var c2 = sim.make_fighter("war", a.x + 40.0, true)
	c2.y = a.y
	b.x = a.x - 40.0
	b.y = a.y
	c2.team = 3
	sim.P.append(c2)
	sim.crown = c2
	a.ai_tg_t = 0.0
	# Cenário isolado do placar que o smoke deixou em sim: em nucleo/bot.gd o bot
	# também caça rival perto da meta ou em matchpoint (desconto de 0,7 e de 0,55
	# no alvo), e esse desconto no time do rival sem coroa empata ou passa o da
	# coroa na mesma distância. Sem zerar, o teste dependia do placar aleatório
	# da partida anterior, não da preferência pela coroa.
	var pontos_salvos: Array = sim.pontos_time.duplicate()
	var meta_salva: int = sim.meta_pontos_partida
	sim.pontos_time = [0, 0, 0, 0]
	sim.meta_pontos_partida = 1300
	b.hp = b.maxhp
	c2.hp = c2.maxhp
	a.nemesis = null
	for x in sim.P:
		x.ai_tg = null
	if sim.ai_target(a) != c2:
		falha.call("bot não preferiu quem usa a coroa")
	sim.crown = null
	sim.pontos_time = pontos_salvos
	sim.meta_pontos_partida = meta_salva

	# 17. baú de cartas: sozinho em cima abre e ganha 1 carta; com dois em cima ninguém abre
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	sim.bau = {"x": a.x, "y": a.y, "cai": 1.0, "abre": 0.0, "quem": null}
	b.x = a.x + 10.0
	b.y = a.y
	var abrir: float = sim.ccfg("bau_segundos_para_abrir", 2.5)
	CARTAS.bau_passo(sim, abrir + 0.5)
	if sim.bau.is_empty() or not a.cards.is_empty() or not b.cards.is_empty():
		falha.call("baú abriu com dois lutadores em cima")
	b.x = a.x + 400.0
	for i in range(int(abrir / 0.1) + 2):
		CARTAS.bau_passo(sim, 0.1)
	if not sim.bau.is_empty() or a.cards.size() != 1:
		falha.call("baú não abriu para quem ficou sozinho em cima (cartas: %d)" % a.cards.size())
	# carta surpresa sua (baú/Coringa) conta para as conquistas de cartas
	sim.mstats = {}
	CARTAS.puxar_surpresa(sim, sim.P[0], 1)
	if int(sim.mstats.get("cartas", 0)) != 1:
		falha.call("carta surpresa não contou em mstats.cartas")
	# bot perto corre para o baú
	sim.bau = {"x": b.x - 100.0, "y": b.y, "cai": 1.0, "abre": 0.0, "quem": null}
	if CARTAS.bau_rumo(sim, b).x >= 0.0:
		falha.call("bot não foi na direção do baú")
	sim.bau = {}

	# 18. evento Febre do Ouro: o baú cai com certeza na metade do tempo
	testes += 1
	sim.evento = {"bau": true}
	sim.bau_sorteado = false
	sim.rodada_t = sim.ccfg("bau_aparece_em", 22.0) * 0.5 + 0.1
	CARTAS.bau_passo(sim, 0.016)
	if sim.bau.is_empty():
		falha.call("Febre do Ouro não soltou o baú")
	sim.bau = {}
	sim.evento = {}

	# 19. combo secreto: as duas cartas juntas somam o bônus escondido; a tela sabe que a 2ª fecha o combo
	testes += 1
	if not sim.CARD_COMBOS.is_empty():
		d = _dupla(sim)
		a = d[0]
		var cb: Dictionary = sim.CARD_COMBOS[0]
		var c1: Dictionary = sim.card_by_id(str(cb["cartas"][0]))
		var c2c: Dictionary = sim.card_by_id(str(cb["cartas"][1]))
		sim.apply_card(a, c1)
		if CARTAS.completa_combo(sim, a, c2c).get("id", "") != cb["id"]:
			falha.call("carta não avisou que completa o combo '%s'" % cb["id"])
		var k0: String = cb["efeitos"].keys()[0]
		var esperado: float = float(c1["efeitos"].get(k0, 0.0)) + float(c2c["efeitos"].get(k0, 0.0)) + float(cb["efeitos"][k0])
		# conjuntos da família também podem somar: tira o bônus de conjunto da conta
		sim.apply_card(a, c2c)
		# combo do jogador (P[0]) conta para a conquista, mesmo vindo de carta surpresa
		sim.mstats = {}
		var eu = sim.P[0]
		eu.cards = [str(cb["cartas"][0])]
		var antes := CARTAS.combos_ativos(sim, eu.cards)
		eu.cards.append(str(cb["cartas"][1]))
		CARTAS.anunciar_combos(sim, eu, antes)
		if int(sim.mstats.get("combos", 0)) != 1:
			falha.call("combo do jogador não contou em mstats.combos")
		# coleção: grava combo:<id>, conta como descoberto e continua descoberto vindo do perfil
		var marca: String = "combo:" + str(cb["id"])
		if int(sim.mstats.get(marca, 0)) != 1:
			falha.call("combo do jogador não gravou '%s' para o perfil" % marca)
		if int(CARTAS.combos_descobertos(sim)[0]) != 1:
			falha.call("contador de combos descobertos não somou o combo da partida")
		var prof_salvo: Dictionary = sim.prof
		sim.prof = {"stats": {marca: 1}}   # como fica depois de salvar a partida no perfil
		sim.mstats = {}
		if not CARTAS.combo_descoberto(sim, str(cb["id"])) or int(CARTAS.combos_descobertos(sim)[0]) != 1:
			falha.call("combo salvo no perfil não conta como descoberto")
		sim.prof = {}
		if CARTAS.combo_descoberto(sim, str(cb["id"])):
			falha.call("perfil vazio diz que o combo já foi descoberto")
		sim.prof = prof_salvo
		eu.cards = []
		var sem_combo := 0.0
		var cont := CARTAS.contar_familias(sim, a.cards)
		for fam in cont:
			for dg in CARTAS.degraus(sim, fam):
				if cont[fam] >= dg[0]:
					sem_combo += float(dg[1].get(k0, 0.0))
		if not is_equal_approx(sim.modv(a, k0), esperado + sem_combo):
			falha.call("combo '%s' não somou %s: %.3f (esperado %.3f)" % [cb["id"], k0, sim.modv(a, k0), esperado + sem_combo])

	# 20. meteoro: quem está no aviso toma dano quando ele cai; quem está longe não; bot foge do aviso
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.x = a.x + 600.0
	var vida_a: float = a.hp
	var vida_b: float = b.hp
	sim.evento = {}
	sim.meteoros = [{"x": a.x + 10.0, "y": a.y, "t": 0.0}]
	if CARTAS.meteoro_perigo(sim, a).x >= 0.0:
		falha.call("bot não fugiu do aviso de meteoro")
	CARTAS.meteoros_passo(sim, sim.ccfg("meteoro_aviso", 1.3) + 0.05)
	if not sim.meteoros.is_empty() or a.hp >= vida_a or b.hp != vida_b:
		falha.call("meteoro: vida %.0f -> %.0f (perto) e %.0f -> %.0f (longe)" % [vida_a, a.hp, vida_b, b.hp])
	sim.meteoros = []

	# 21. Pele de Magma: metade do dano do meteoro; Ímã de Ouro: abre o baú na metade do tempo
	testes += 1
	d = _dupla(sim)
	a = d[0]
	b = d[1]
	b.y = a.y + 2000.0
	b.x = a.x
	sim.apply_card(a, sim.card_by_id("pele_de_magma"))
	var vida_magma: float = a.hp
	sim.meteoros = [{"x": a.x, "y": a.y, "t": 0.0}]
	CARTAS.meteoros_passo(sim, sim.ccfg("meteoro_aviso", 1.3) + 0.05)
	var tirou: float = vida_magma - a.hp
	var rm: float = float(sim.BAL[a.cls].get("resistencia_magica", 0.0))
	var cheio: float = a.maxhp * sim.ccfg("meteoro_dano", 0.18) * (1.0 - sim.modv(a, "resistencia")) * (100.0 / (100.0 + rm))
	if absf(tirou - cheio * 0.5) > 1.0:
		falha.call("Pele de Magma: meteoro tirou %.1f (esperado %.1f)" % [tirou, cheio * 0.5])
	a.mods = {}
	a.cards = []
	sim.apply_card(a, sim.card_by_id("ima_de_ouro"))
	var a_antes: int = a.cards.size()
	sim.bau = {"x": a.x, "y": a.y, "cai": 1.0, "abre": 0.0, "quem": null}
	var abrir2: float = sim.ccfg("bau_segundos_para_abrir", 2.5)
	for i in range(int(abrir2 * 0.5 / 0.1) + 2):
		CARTAS.bau_passo(sim, 0.1)
	if not sim.bau.is_empty() or a.cards.size() != a_antes + 1:
		falha.call("Ímã de Ouro não abriu o baú na metade do tempo")
	sim.bau = {}
	sim.meteoros = []

	# 22. dano da zona por fases do checkpoint P0, em fração da vida máxima
	testes += 1
	sim.reiniciar_zona()
	sim.zone_manager.tempo = 20.0
	var z0: float = sim.zona_dano_atual()
	sim.zone_manager.tempo = 76.0
	var z2: float = sim.zona_dano_atual()
	if absf(z0 - 0.02) > 0.0001 or absf(z2 - 0.10) > 0.0001:
		falha.call("dano da zona por fases errado (%.3f -> %.3f)" % [z0, z2])

	for k in GUARDAR:
		sim.set(k, salvo[k])
	sim.adm["god"] = adm_god
	sim.sfx.bias = 0.0
	print("   cartas: %d testes, ok = %s" % [testes, str(problemas.is_empty())])
	return problemas


# dois lutadores perto, cada um no seu "time" (como no todos contra todos); P[0] é um terceiro longe
static func _dupla(sim) -> Array:
	var x0: float = sim.CENTER.x
	var a = sim.make_fighter("war", x0 - 20.0, false)
	var b = sim.make_fighter("war", x0 + 20.0, true)
	var obs = sim.make_fighter("war", x0 - 2000.0, false)
	a.team = 0
	b.team = 1
	obs.team = 2
	for m in [a, b]:
		m.inv = 0.0
		m.imm = 0.0
		m.armor = 0.0
		m.blk = false
		m.blk_t = 0.0
		m.mods = {}
		m.cards = []
	sim.P = [obs, a, b]
	sim.feed = []
	sim.team_kills = [0, 0, 0]
	return [a, b]
