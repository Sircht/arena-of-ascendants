extends RefCounted
# Testes da regra das moitas (main.gd bush_at / seen_by / escondido_na_moita, combate.gd reveal_t,
# nucleo/bot.gd mira e perseguição). Usa uma moita do tamanho da Arena dos Anéis (3,0 x 2,4 m).
# Quem está na moita some para o inimigo, salvo: mesma moita, inimigo a menos de
# geral.moita_revela_distancia, ou bateu/apanhou há pouco (reveal_t).
# Devolve a lista de problemas (vazia = tudo certo).

const GUARDAR := ["P", "mode", "obs_draw", "mstats", "feed", "team_kills", "proj"]
const PPM := 24.0
const STEP := 1.0 / 30.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Moita: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	var adm_god = sim.adm.get("god", false)
	sim.adm["god"] = false
	sim.mode = "1x1"
	sim.mstats = {}
	sim.feed = []
	sim.team_kills = [0, 0]

	# ---- balance: os números da regra moram em data/balance.json -> geral
	for chave in ["moita_revela_distancia", "moita_revela_ao_apanhar", "moita_revela_ao_bater", "moita_transparencia_aliado", "moita_bot_desiste_margem", "moita_margem_px"]:
		if not sim.BAL.get("geral", {}).has(chave):
			falha.call("falta geral.%s em data/balance.json" % chave)
	var perto: float = sim.gv("moita_revela_distancia", 40.0)
	if perto >= 1.5 * PPM * 1.5:
		falha.call("moita_revela_distancia %.0f px é maior que meia moita mais folga: quem passa do lado já vê" % perto)

	# ---- uma moita de 3,0 x 2,4 m no centro (igual mapa_base.moitas_obs)
	var c: Vector2 = sim.CENTER
	var tam := Vector2(3.0, 2.4) * PPM
	sim.obs_draw = [{"r": Rect2(c - tam * 0.5, tam), "h": 30.0, "tipo": "moita", "solido": false}]
	var esc = sim.make_fighter("war", c.x, false)        # quem se esconde (time 0)
	var ali = sim.make_fighter("arc", c.x - 400.0, false) # aliado dele, longe
	var ini = sim.make_fighter("war", c.x + 6.0 * PPM, true)  # inimigo a 6 m
	esc.team = 0
	ali.team = 0
	ini.team = 1
	for m in [esc, ali, ini]:
		m.inv = 0.0
		m.imm = 0.0
		m.armor = 0.0
		m.reveal_t = 0.0
		m.invis_t = 0.0
	sim.P = [esc, ini, ali]
	esc.x = c.x
	esc.y = c.y   # centro do lutador no centro da moita

	# 1) dentro da moita, inimigo a 6 m: some
	if sim.bush_at(esc.x, esc.y) < 0:
		falha.call("o centro da moita não conta como moita (bush_at)")
	if sim.seen_by(ini.team, esc):
		falha.call("inimigo a 6 m vê quem está no centro da moita")
	# 2) passando colado na borda (2,5 m do centro, fora da moita): continua escondido
	ini.x = c.x + 2.5 * PPM
	ini.y = c.y
	if sim.seen_by(ini.team, esc):
		falha.call("inimigo só passando do lado da moita (2,5 m) já vê quem está dentro")
	# 3) bem perto (menos que moita_revela_distancia): revela
	ini.x = esc.x + perto * 0.6
	if not sim.seen_by(ini.team, esc):
		falha.call("inimigo bem perto (%.0f px) não vê quem está na moita" % (perto * 0.6))
	# 4) inimigo na mesma moita (ponta oposta): revela
	ini.x = c.x - tam.x * 0.45
	ini.y = c.y
	esc.x = c.x + tam.x * 0.45
	if sim.hyp(ini.x - esc.x, ini.y - esc.y) <= perto:
		falha.call("teste da mesma moita ficou perto demais para valer")
	if not sim.seen_by(ini.team, esc):
		falha.call("inimigo na mesma moita não vê quem está nela")
	esc.x = c.x
	ini.x = c.x + 6.0 * PPM
	# 5) você e o aliado sempre se veem, com o sinal de escondido
	if not sim.seen_by(ali.team, esc):
		falha.call("aliado deixou de ver quem está na moita")
	if not sim.escondido_na_moita(esc):
		falha.call("escondido_na_moita deu falso com o lutador quieto no centro da moita")
	# 6) apanhar revela pelo tempo do balance; acabou o tempo, some de novo
	sim.dmg(esc, 1.0, ini)
	if absf(esc.reveal_t - sim.gv("moita_revela_ao_apanhar", 0.6)) > 0.001:
		falha.call("apanhar na moita não marcou reveal_t = moita_revela_ao_apanhar (%.2f)" % esc.reveal_t)
	if not sim.seen_by(ini.team, esc) or sim.escondido_na_moita(esc):
		falha.call("quem apanhou dentro da moita não ficou visível")
	esc.reveal_t = 0.0
	ini.reveal_t = 0.0
	# 7) bater revela pelo tempo do balance
	sim.dmg(ini, 1.0, esc)
	if absf(esc.reveal_t - sim.gv("moita_revela_ao_bater", 1.0)) > 0.001:
		falha.call("bater de dentro da moita não marcou reveal_t = moita_revela_ao_bater (%.2f)" % esc.reveal_t)
	if not sim.seen_by(ini.team, esc):
		falha.call("quem bateu de dentro da moita não ficou visível")
	esc.reveal_t = 0.0
	ini.reveal_t = 0.0
	if sim.seen_by(ini.team, esc):
		falha.call("acabou o reveal_t e quem está na moita continuou visível")

	# 8) bot: não atira, não mira na posição real e não persegue para dentro da moita
	ini.ai_visto = Vector2(c.x - tam.x * 0.5 - 10.0, c.y)   # viu por último na borda da moita
	ini.ai_passeio = Vector2.INF
	ini.ai_nx = 0.0
	ini.ai_ny = 0.0
	ini.ax = ini.x + 300.0
	ini.ay = ini.y
	sim.BOT.pensar(sim, ini, esc, STEP)
	if ini.fire or ini.pq or ini.pe or ini.pr:
		falha.call("bot atacou quem está escondido na moita")
	if Vector2(ini.ax, ini.ay).distance_to(Vector2(esc.x, esc.y)) < 30.0:
		falha.call("bot mira na posição real de quem está na moita (o boneco vira e entrega)")
	if ini.ai_visto != Vector2.INF:
		falha.call("bot continuou indo até a borda da moita onde o alvo sumiu")
	var tg = sim.BOT.alvo(sim, ini)
	if tg == esc and ini.ai_tg == esc:
		falha.call("bot manteve como alvo quem está na moita")

	# 9) projétil teleguiado não curva para quem está escondido
	var p := {"x": c.x + 100.0, "y": c.y - 140.0, "vx": 0.0, "vy": 300.0, "o": ini, "hit": [], "homing": 6.0, "accel": 0.0}
	if sim.alvo_teleguiado(p) == esc:
		falha.call("projétil teleguiado escolheu como alvo quem está na moita")
	esc.reveal_t = 1.0
	if sim.alvo_teleguiado(p) != esc:
		falha.call("projétil teleguiado ignorou quem foi revelado na moita")
	esc.reveal_t = 0.0

	# 10) área que esconde casa com o visual: bordas e cantos do retângulo escondem,
	# fora da margem não esconde (a elipse antiga cortava canto e borda sul)
	ini.x = c.x + 6.0 * PPM
	ini.y = c.y
	for ponto in [Vector2(c.x, c.y + tam.y * 0.5), Vector2(c.x, c.y - tam.y * 0.5),
			Vector2(c.x + tam.x * 0.5, c.y), Vector2(c.x - tam.x * 0.5, c.y),
			Vector2(c.x + tam.x * 0.42, c.y + tam.y * 0.42),
			Vector2(c.x - tam.x * 0.42, c.y - tam.y * 0.42)]:
		esc.x = ponto.x
		esc.y = ponto.y
		esc.reveal_t = 0.0
		if sim.bush_at(esc.x, esc.y) < 0 or sim.seen_by(ini.team, esc):
			falha.call("ponto dentro do visual da moita %s não esconde" % ponto)
	esc.x = c.x
	esc.y = c.y + tam.y * 0.5 + sim.gv("moita_margem_px", 6.0) + 8.0
	if sim.bush_at(esc.x, esc.y) >= 0:
		falha.call("fora da moita e da margem continuou contando como escondido")
	# 11) atacar ou usar skill de dentro revela mesmo errando; fora não revela
	esc.x = c.x
	esc.y = c.y
	esc.reveal_t = 0.0
	sim.revelar_na_moita(esc)
	if esc.reveal_t <= 0.0 or not sim.seen_by(ini.team, esc):
		falha.call("atacar de dentro da moita não revelou")
	esc.y = c.y + tam.y
	esc.reveal_t = 0.0
	sim.revelar_na_moita(esc)
	if esc.reveal_t > 0.0:
		falha.call("revelar_na_moita marcou quem está fora da moita")
	esc.x = c.x
	esc.y = c.y

	for k in GUARDAR:
		sim.set(k, salvo[k])
	sim.adm["god"] = adm_god
	print("   moita: regra, revelação, sinal de escondido e bot, %d problema(s)" % problemas.size())
	return problemas

