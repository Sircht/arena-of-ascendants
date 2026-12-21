extends RefCounted
# Testes da IA dos bots (nucleo/bot.gd):
#  1) navegação: em cada mapa, um bot corpo a corpo tem que chegar até um alvo parado do outro lado
#  2) paredes: no modo caos, bot nenhum pode ficar empurrando parede/pilar/água sem sair do lugar
#  3) dificuldade: bot DIFÍCIL tem que ganhar do FÁCIL na maioria das vezes (mas não é obrigatório 100%)
#  4) alvo escondido: bot não sabe onde está quem sumiu (não "cola" no inimigo invisível)
# Devolve a lista de problemas (vazia = tudo certo).

const STEP := 1.0 / 30.0


static func mapas() -> Array:
	var out := [""]
	var dm := DirAccess.open("res://data/mapas/")
	if dm != null:
		for f in dm.get_files():
			if f.ends_with(".json"):
				out.append(f.get_basename())
	return out


# ponto livre aleatório do mapa atual, longe das bordas
static func ponto(sim) -> Vector2:
	for i in range(3000):
		var p: Vector2
		if sim.floor_on:
			p = sim.CH.cell_center(sim, Vector2i(randi() % sim.floor_cols, randi() % sim.floor_rows))
		else:
			p = sim.CENTER + Vector2(randf_range(-1, 1) * sim.RAD.x, randf_range(-1, 1) * sim.RAD.y)
		if sim.BOT.livre(sim, p.x, p.y, 26.0) and sim.BOT.livre(sim, p.x, p.y + 30.0, 26.0) and sim.BOT.livre(sim, p.x, p.y - 30.0, 26.0):
			return p
	return sim.clamp_point(sim.CENTER)


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Bots: " + s)
	var semente := randi()
	seed(1234)
	var auto_antes: bool = sim.auto_play
	var diff_antes: int = sim.diff
	sim.diff = 1
	# ---- 1) navegação até um alvo parado
	var chegou := 0
	var total := 0
	for mp in mapas():
		for k in range(6):
			sim.force_map = mp
			sim.mode = "1x1"
			sim.auto_play = false
			sim.my_cls = "arc"
			sim.enemy_cls = "war"
			sim.foe_cls = ["war"]
			sim.ally_cls = []
			sim.begin()
			sim.start_round()
			sim.state = "play"
			var a := ponto(sim)
			var b := ponto(sim)
			var t := 0
			while a.distance_to(b) < 450.0 and t < 300:
				b = ponto(sim)
				t += 1
			var me = sim.P[0]
			var bot = sim.P[1]
			bot.x = b.x
			bot.y = b.y
			bot.okx = b.x
			bot.oky = b.y
			var ok := false
			for i in range(int(12.0 / STEP)):
				me.x = a.x
				me.y = a.y
				me.okx = a.x
				me.oky = a.y
				me.hp = me.maxhp
				sim.tick(STEP)
				me.mx = 0.0
				me.my = 0.0
				if sim.state != "play":
					break
				if Vector2(bot.x, bot.y).distance_to(a) < 140.0:
					ok = true
					break
			total += 1
			if ok:
				chegou += 1
	if chegou < total * 0.9:
		falha.call("só chegou até o alvo parado em %d de %d tentativas (mínimo 90%%)" % [chegou, total])
	# ---- 2) ninguém fica empurrando parede no modo caos
	var preso := 0.0
	var vivo := 0.0
	for mp in mapas():
		sim.force_map = mp
		sim.mode = "ffa"
		sim.ffa_n = 6
		sim.my_cls = sim.ORDER[0]
		sim.foe_cls = []
		sim.auto_play = true
		sim.begin()
		sim.P[0].bot = true
		var ult := {}
		var quis := {}
		var janela := 0.0
		for i in range(int(50.0 / STEP)):
			sim.tick(STEP)
			if sim.card_open:
				sim.choose_card(0)
				sim.card_open = false
			if sim.state != "play":
				break
			janela += STEP
			for o in sim.P:
				if o.hp <= 0.0 or sim.round_end_t >= 0.0:
					ult.erase(o)
					continue
				if not ult.has(o):
					ult[o] = Vector2(o.x, o.y)
					quis[o] = 0.0
				var livre: bool = o.stun <= 0.0 and o.root <= 0.0 and o.frz <= 0.0 and o.lock <= 0.0
				if Vector2(o.mx, o.my).length() > 0.5 and livre:
					quis[o] += STEP
			if janela >= 1.0:
				janela = 0.0
				for o in ult.keys():
					vivo += 1.0
					if quis[o] > 0.8 and Vector2(o.x, o.y).distance_to(ult[o]) < 25.0 and empurra_parede(sim, o):
						preso += 1.0
					ult[o] = Vector2(o.x, o.y)
					quis[o] = 0.0
	if vivo > 0.0 and preso / vivo > 0.01:
		falha.call("bots presos em parede %.1f%% do tempo (máximo 1%%)" % (100.0 * preso / vivo))
	# ---- 3) difícil ganha do fácil (espelho: mesmo herói dos dois lados)
	sim.force_map = ""
	var vit := 0
	var jogos := 0
	for c in ["war", "mag", "ves", "dk"]:
		for k in range(2):
			sim.mode = "1x1"
			sim.auto_play = true
			sim.my_cls = c
			sim.enemy_cls = c
			sim.foe_cls = [c]
			sim.ally_cls = []
			sim.score = [0, 0]
			sim.team_kills = [0, 0]
			sim.match_t = 0.0
			sim.start_round()
			for i in range(int(130.0 / STEP)):
				# os lutadores são recriados a cada round: marca a dificuldade de cada lado sempre
				sim.P[0].ai_nivel = 2
				sim.P[1].ai_nivel = 0
				sim.tick(STEP)
				if sim.state != "play" and sim.state != "over":
					break
			if sim.score[0] != sim.score[1]:
				jogos += 1
				if sim.score[0] > sim.score[1]:
					vit += 1
	if jogos > 0 and vit < jogos * 0.6:
		falha.call("bot difícil ganhou só %d de %d partidas contra o fácil (mínimo 60%%)" % [vit, jogos])
	# ---- 4) alvo escondido: o bot vai até onde viu por último, não até onde o alvo está agora
	sim.mode = "1x1"
	sim.auto_play = false
	sim.my_cls = "arc"
	sim.enemy_cls = "war"
	sim.foe_cls = ["war"]
	sim.start_round()
	sim.state = "play"
	var alvo = sim.P[0]
	var bot2 = sim.P[1]
	alvo.invis_t = 99.0
	bot2.ai_visto = Vector2.INF
	bot2.ai_passeio = Vector2.INF
	var c0: Vector2 = sim.clamp_point(sim.CENTER + Vector2(-200, 0))
	bot2.x = c0.x
	bot2.y = c0.y
	sim.BOT.pensar(sim, bot2, alvo, STEP)
	if bot2.fire or bot2.pq or bot2.pe or bot2.pr:
		falha.call("bot atacou um alvo invisível")
	sim.force_map = ""
	sim.auto_play = auto_antes
	sim.diff = diff_antes
	sim.mode = "1x1"
	sim.load_arena("arena")
	seed(semente)
	print("   bots: chegou no alvo %d/%d, preso em parede %.2f%%, difícil x fácil %d/%d" % [chegou, total, 100.0 * preso / maxf(1.0, vivo), vit, jogos])
	return problemas


# a direção em que o bot quer andar bate em algo logo à frente?
static func empurra_parede(sim, o) -> bool:
	var v := Vector2(o.mx, o.my)
	if v.length() < 0.1:
		return false
	v = v.normalized()
	for k in [10.0, 20.0, 30.0]:
		if not sim.BOT.livre(sim, o.x + v.x * k, o.y + v.y * k, 14.0):
			return true
	return false
