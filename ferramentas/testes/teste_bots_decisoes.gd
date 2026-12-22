extends RefCounted
# Decisões dos bots (nucleo/bot.gd), uma situação montada por vez:
#  1) esquiva sai pelo lado mais curto da linha do tiro
#  2) Daiken e Atlas usam o próprio kit (não fogem do corpo a corpo como herói de longe)
#  3) Nocthar aperta E de novo quando o alvo está em cima da marca
#  4) busca buff do mapa que está perto, e não disputa buff que o inimigo pega antes
#  5) pouca vida: se afasta, e depois volta a lutar
# Rodar só este: godot --headless --path . -s res://ferramentas/testar_um.gd -- teste_bots_decisoes

const STEP := 1.0 / 30.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Bots (decisões): " + s)
	var auto_antes: bool = sim.auto_play
	var diff_antes: int = sim.diff
	var semente := randi()
	seed(77)
	sim.diff = 2
	sim.auto_play = false
	var BOT = sim.BOT
	# ---- 1) lado da esquiva
	var vel := Vector2(600, 0)
	if BOT.lado_esquiva(Vector2(100, 12), vel).y <= 0.0 or BOT.lado_esquiva(Vector2(100, -12), vel).y >= 0.0:
		falha.call("esquiva atravessa a linha do tiro em vez de sair pelo lado mais curto")
	# ---- 2) kits de Daiken e Atlas
	var usos := _usos(sim, "daiken", 60.0)
	if usos["q"] == 0 or usos["e"] == 0:
		falha.call("Daiken colado no alvo não usou Q ou E (%s)" % str(usos))
	if usos["s"] > 0:
		falha.call("Daiken colado no alvo gastou o SHIFT para fugir")
	usos = _usos(sim, "atlas", 100.0)
	if usos["q"] == 0 or usos["e"] == 0:
		falha.call("Atlas perto do alvo não usou Q ou E (%s)" % str(usos))
	# ---- 3) Nocthar: segundo E
	var par := _montar(sim, "dk", 200.0)
	var bot = par[0]
	var alvo = par[1]
	bot.cd["e"] = 5.0
	bot.mark_t = 3.0
	bot.mark_x = alvo.x
	bot.mark_y = alvo.y
	bot.pe = false
	BOT.skills(sim, bot, alvo, 200.0, Vector2.LEFT)
	if not bot.pe:
		falha.call("Nocthar não teleportou para a marca com o alvo em cima dela")
	bot.pe = false
	bot.mark_x = alvo.x + 200.0
	BOT.skills(sim, bot, alvo, 200.0, Vector2.LEFT)
	if bot.pe:
		falha.call("Nocthar teleportou para uma marca longe do alvo")
	# ---- 4) buff do mapa
	par = _montar(sim, "war", 300.0)
	bot = par[0]
	alvo = par[1]
	var bp := Vector2(bot.x, bot.y)
	var ap := Vector2(alvo.x, alvo.y)
	var guardados: Array = sim.buffs
	sim.buffs = [{"tipo": "dano", "x": bp.x + 80.0, "y": bp.y, "t": 0.0, "ativo": true}]
	if BOT.buff_perto(sim, bot, true, ap) == Vector2.INF:
		falha.call("ignorou um buff ativo a 80 px")
	sim.buffs[0]["ativo"] = false
	if BOT.buff_perto(sim, bot, true, ap) != Vector2.INF:
		falha.call("foi atrás de um buff que ainda não nasceu")
	sim.buffs = [{"tipo": "dano", "x": ap.x, "y": ap.y, "t": 0.0, "ativo": true}]
	if BOT.buff_perto(sim, bot, true, ap) != Vector2.INF:
		falha.call("disputou um buff que o inimigo pega antes")
	sim.buffs = guardados
	# ---- 5) recuo com pouca vida tem começo e fim
	bot.hp = bot.maxhp * 0.1
	alvo.hp = alvo.maxhp
	bot.ai_retirada_t = -99.0
	if not BOT.quer_recuar(sim, bot, alvo, 100.0, STEP):
		falha.call("com 10%% da vida não recuou")
	var recuando := 0
	for i in range(int(6.0 / STEP)):
		if BOT.quer_recuar(sim, bot, alvo, 100.0, STEP):
			recuando += 1
	if recuando * STEP > BOT.cfg(sim, bot, "recuo_segundos") + 0.2:
		falha.call("recuou %.1f s seguidos, mais que recuo_segundos" % (recuando * STEP))
	sim.diff = diff_antes
	sim.auto_play = auto_antes
	sim.mode = "1x1"
	seed(semente)
	return problemas


# [bot, alvo] numa partida 1x1, com o alvo à esquerda do bot a `dist` px
static func _montar(sim, cls: String, dist: float) -> Array:
	sim.force_map = ""
	sim.mode = "1x1"
	sim.my_cls = "war"
	sim.enemy_cls = cls
	sim.foe_cls = [cls]
	sim.ally_cls = []
	sim.start_round()
	sim.state = "play"
	var alvo = sim.P[0]
	var bot = sim.P[1]
	var c: Vector2 = sim.clamp_point(sim.CENTER)
	bot.x = c.x + dist * 0.5
	bot.y = c.y
	alvo.x = c.x - dist * 0.5
	alvo.y = c.y
	bot.ai_tiro_ok = true
	return [bot, alvo]


# quantas vezes o bot escolheu cada skill em 200 decisões, com tudo pronto
static func _usos(sim, cls: String, dist: float) -> Dictionary:
	var par := _montar(sim, cls, dist)
	var bot = par[0]
	var n := {"q": 0, "e": 0, "s": 0}
	for i in range(200):
		bot.pq = false
		bot.pe = false
		bot.ps = false
		for k in n:
			bot.cd[k] = 0.0
		sim.BOT.skills(sim, bot, par[1], dist, Vector2.LEFT)
		n["q"] += int(bot.pq)
		n["e"] += int(bot.pe)
		n["s"] += int(bot.ps)
	bot.pq = false
	bot.pe = false
	bot.ps = false
	return n
