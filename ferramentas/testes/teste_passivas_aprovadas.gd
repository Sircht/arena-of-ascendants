extends RefCounted
# Passivas aprovadas: Postura de Vanguarda (Valeron), Ressonância Astral (Lyra)
# e regressão do Pacto do Sepulcro (Nocthar). Números em data/balance.json.

const COMBATE := preload("res://combate/combate.gd")
const STEP := 1.0 / 30.0
const GUARDAR := ["P", "mode", "areas", "proj", "traps", "gtime", "DT", "mstats", "feed", "team_kills", "txt", "state"]


static func _lutador(sim, cls: String, team: int, x: float, y: float):
	var m = sim.make_team_fighter(cls, team, 0)
	m.x = x
	m.y = y
	m.f = 0.0 if team == 0 else PI
	m.mira_f = m.f
	m.inv = 0.0
	m.imm = 0.0
	m.armor = 0.0
	m.blk = false
	m.blk_t = 0.0
	m.mods = {}
	m.hp = m.maxhp
	return m


static func _passo_areas(sim, n: int) -> void:
	for i in range(n):
		sim.gtime += STEP
		sim.step_areas()


static func _passo_proj(sim, n: int) -> void:
	for i in range(n):
		sim.gtime += STEP
		sim.step_proj()


static func _mag_lyra(sim, alvo) -> Dictionary:
	var bonus := float(sim.BAL["arc"]["poder_magico"]) * 0.15
	var mag := {"tipo": "magico", "penetracao": float(sim.BAL["arc"]["penetracao_magica"]),
		"penetracao_pct": float(sim.BAL["arc"]["penetracao_magica_pct"]), "parte_verdadeira": 0.0}
	return {"bruto": bonus, "final": float(COMBATE.mitigar(sim, alvo, bonus, mag)["final"])}


static func _ticks_chuva(sim, lyra, alvos: Array) -> Array:
	var antes: Array = []
	for a in alvos:
		antes.append(float(a.hp))
	var ticks: Array = []
	for i in range(140):
		sim.gtime += STEP
		sim.step_areas()
		var mudou := false
		var linha: Array = []
		for j in range(alvos.size()):
			var d: float = float(antes[j]) - float(alvos[j].hp)
			if d > 0.05:
				mudou = true
			linha.append(d)
			antes[j] = float(alvos[j].hp)
		if mudou:
			ticks.append(linha)
		if sim.areas.is_empty() and i > 30:
			break
	return ticks


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Passivas: " + s)
	var salvo := {}
	for k in GUARDAR:
		var v = sim.get(k)
		salvo[k] = v.duplicate() if (v is Array or v is Dictionary) else v
	var adm_god = sim.adm.get("god", false)
	sim.adm["god"] = false
	sim.mode = "1x1"
	sim.state = "play"
	sim.DT = STEP
	sim.areas = []
	sim.proj = []
	sim.traps = []

	if str(sim.BAL.get("war", {}).get("passiva", "")) != "Postura de Vanguarda":
		falha.call("Valeron sem o nome Postura de Vanguarda")
	if str(sim.BAL.get("arc", {}).get("passiva", "")) != "Ressonância Astral":
		falha.call("Lyra sem o nome Ressonância Astral")
	if int(sim.BAL.get("war", {}).get("impeto_max", 0)) != 3 or not is_equal_approx(float(sim.BAL.get("war", {}).get("impeto_bonus", 0.0)), 0.2):
		falha.call("números da Postura de Vanguarda mudaram")
	if int(sim.BAL.get("arc", {}).get("ressonancia_max", 0)) != 3 or not is_equal_approx(float(sim.BAL.get("arc", {}).get("ressonancia_bonus", 0.0)), 0.15):
		falha.call("números da Ressonância Astral mudaram")

	_valeron(sim, falha)
	_lyra(sim, falha)
	_nocthar(sim, falha)

	for k in GUARDAR:
		sim.set(k, salvo[k])
	sim.adm["god"] = adm_god
	print("   passivas aprovadas: ok = %s" % str(problemas.is_empty()))
	return problemas


static func _valeron(sim, falha: Callable) -> void:
	var c: Vector2 = sim.CENTER
	var war = _lutador(sim, "war", 0, c.x, c.y)
	var foe = _lutador(sim, "brom", 1, c.x + 24.0, c.y)
	sim.P = [war, foe]

	# 1 Ímpeto por dano de herói, teto 3
	war.war_impeto = 0
	for i in range(4):
		sim.dmg(war, 10.0, foe, {"src": "b", "sem_escala": true, "tipo_dano": "verdadeiro"})
	if war.war_impeto != 3:
		falha.call("Valeron ficou com %d Ímpeto após 4 danos (máximo 3)" % war.war_impeto)
	print("   Valeron Ímpeto após 4 danos: %d (máximo 3)" % war.war_impeto)

	# bloqueio dá 1, e o mesmo evento não conta bloqueio e dano
	war = _lutador(sim, "war", 0, c.x, c.y)
	foe = _lutador(sim, "brom", 1, c.x + 24.0, c.y)
	war.f = atan2(foe.y - war.y, foe.x - war.x)
	war.blk = true
	war.blk_t = 0.0
	sim.P = [war, foe]
	sim.dmg(war, 20.0, foe, {"src": "b", "sem_escala": true, "tipo_dano": "verdadeiro"})
	if war.war_impeto != 1:
		falha.call("bloqueio deu %d Ímpeto (esperado 1, sem contar o dano junto)" % war.war_impeto)
	print("   Valeron bloqueio: Ímpeto=%d" % war.war_impeto)

	# parry também dá 1
	war.war_impeto = 0
	war.blk = true
	war.blk_t = 0.2
	war.hp = war.maxhp
	foe.stun = 0.0
	sim.dmg(war, 20.0, foe, {"src": "b", "sem_escala": true, "tipo_dano": "verdadeiro"})
	if war.war_impeto != 1:
		falha.call("parry deu %d Ímpeto (esperado 1)" % war.war_impeto)
	if war.hp != war.maxhp:
		falha.call("parry tirou vida e mesmo assim a regra de Ímpeto precisa continuar 1 por evento")
	print("   Valeron parry: Ímpeto=%d vida=%.2f" % [war.war_impeto, war.hp])

	# com 3, básico em vários alvos: bônus em todos, consome uma vez
	war = _lutador(sim, "war", 0, c.x, c.y)
	var a1 = _lutador(sim, "brom", 1, c.x + 28.0, c.y)
	var a2 = _lutador(sim, "brom", 1, c.x + 36.0, c.y + 8.0)
	war.f = 0.0
	war.war_impeto = 3
	sim.P = [war, a1, a2]
	sim.areas = []
	var hp1: float = a1.hp
	var hp2: float = a2.hp
	sim.SK["war"].basic_combo(sim, war)
	_passo_areas(sim, 8)
	var dano_b := float(sim.BAL["war"]["skills"]["b"]["dano"])
	var bonus := dano_b * 0.2
	var f1 := COMBATE.formula_dano(sim, war, "b", dano_b + bonus)
	var f0 := COMBATE.formula_dano(sim, war, "b", dano_b)
	var esp1 := float(COMBATE.mitigar(sim, a1, float(f1["bruto"]), f1)["final"])
	var esp0 := float(COMBATE.mitigar(sim, a1, float(f0["bruto"]), f0)["final"])
	if a1.hp >= hp1 or a2.hp >= hp2:
		falha.call("básico com 3 Ímpeto não acertou os dois alvos")
	elif absf((hp1 - a1.hp) - esp1) > 0.2 or absf((hp2 - a2.hp) - esp1) > 0.2:
		falha.call("bônus de 20%% não foi em todos os alvos (%.2f e %.2f, esperado %.2f, sem bônus %.2f)" % [hp1 - a1.hp, hp2 - a2.hp, esp1, esp0])
	if war.war_impeto != 0:
		falha.call("Ímpeto não foi consumido uma vez no básico em vários alvos (%d)" % war.war_impeto)
	print("   Valeron básico 2 alvos: dano=%.2f/%.2f esperado=%.2f Ímpeto=%d" % [hp1 - a1.hp, hp2 - a2.hp, esp1, war.war_impeto])

	# básico seguinte sem Ímpeto não repete o bônus
	a1.hp = a1.maxhp
	war.cd["b"] = 0.0
	war.lock = 0.0
	war.combo = 0
	war.combo_t = 0.0
	sim.areas = []
	hp1 = a1.hp
	sim.SK["war"].basic_combo(sim, war)
	_passo_areas(sim, 8)
	if absf((hp1 - a1.hp) - esp0) > 0.2:
		falha.call("básico seguinte ainda levou bônus (%.2f, esperado %.2f)" % [hp1 - a1.hp, esp0])

	# básico que erra não consome
	war = _lutador(sim, "war", 0, c.x, c.y)
	foe = _lutador(sim, "brom", 1, c.x + 400.0, c.y)
	war.war_impeto = 3
	war.f = 0.0
	sim.P = [war, foe]
	sim.areas = []
	sim.SK["war"].basic_combo(sim, war)
	_passo_areas(sim, 8)
	if war.war_impeto != 3:
		falha.call("básico que errou consumiu o Ímpeto (%d)" % war.war_impeto)
	print("   Valeron básico que errou: Ímpeto=%d" % war.war_impeto)


static func _lyra(sim, falha: Callable) -> void:
	var c: Vector2 = sim.CENTER
	var lyra = _lutador(sim, "arc", 0, c.x, c.y)
	var h1 = _lutador(sim, "brom", 1, c.x + 40.0, c.y)
	var h2 = _lutador(sim, "brom", 1, c.x + 70.0, c.y)
	sim.P = [lyra, h1, h2]
	lyra.lyra_cargas = 0

	# vários heróis na mesma conjuração: 1 carga
	var conj := COMBATE.nova_conjuracao_lyra(lyra)
	sim.dmg(h1, 20.0, lyra, {"src": "q", "conjuro": conj, "sem_escala": true, "tipo_dano": "verdadeiro"})
	sim.dmg(h2, 20.0, lyra, {"src": "q", "conjuro": conj, "sem_escala": true, "tipo_dano": "verdadeiro"})
	if lyra.lyra_cargas != 1:
		falha.call("Q em dois heróis deu %d cargas (esperado 1)" % lyra.lyra_cargas)

	# com 2 cargas, skill em dois heróis dá a terceira e não gasta no segundo alvo
	lyra.lyra_cargas = 2
	h1.hp = h1.maxhp
	h2.hp = h2.maxhp
	var hp_a: float = h1.hp
	var hp_b: float = h2.hp
	conj = COMBATE.nova_conjuracao_lyra(lyra)
	var bruto_q := 40.0
	sim.dmg(h1, bruto_q, lyra, {"src": "q", "conjuro": conj, "sem_escala": true})
	sim.dmg(h2, bruto_q, lyra, {"src": "q", "conjuro": conj, "sem_escala": true})
	var fq := COMBATE.formula_dano(sim, lyra, "q", bruto_q, {"sem_escala": true})
	var fisico_q := float(COMBATE.mitigar(sim, h1, float(fq["bruto"]), fq)["final"])
	if lyra.lyra_cargas != 3:
		falha.call("skill com 2 cargas em dois heróis ficou com %d cargas, esperado 3 sem gastar" % lyra.lyra_cargas)
	if absf((hp_a - h1.hp) - fisico_q) > 0.25 or absf((hp_b - h2.hp) - fisico_q) > 0.25:
		falha.call("skill que completou a terceira carga gastou o bônus (%.2f e %.2f, esperado %.2f sem bônus)" % [hp_a - h1.hp, hp_b - h2.hp, fisico_q])
	print("   Lyra 2 cargas em 2 alvos: dano=%.2f/%.2f esperado_sem_bonus=%.2f cargas=%d" % [hp_a - h1.hp, hp_b - h2.hp, fisico_q, lyra.lyra_cargas])

	# vários golpes na mesma conjuração: ainda 1
	lyra.lyra_cargas = 1
	conj = COMBATE.nova_conjuracao_lyra(lyra)
	sim.dmg(h1, 10.0, lyra, {"src": "r", "conjuro": conj, "sem_escala": true, "tipo_dano": "verdadeiro", "dot": true})
	sim.dmg(h1, 10.0, lyra, {"src": "r", "conjuro": conj, "sem_escala": true, "tipo_dano": "verdadeiro", "dot": true})
	if lyra.lyra_cargas != 2:
		falha.call("dois ticks da mesma Chuva deram cargas a mais (%d)" % lyra.lyra_cargas)

	# terceira conjuração fecha 3
	conj = COMBATE.nova_conjuracao_lyra(lyra)
	sim.dmg(h1, 10.0, lyra, {"src": "e", "conjuro": conj, "sem_escala": true, "tipo_dano": "verdadeiro"})
	if lyra.lyra_cargas != 3:
		falha.call("terceira conjuração não fechou 3 cargas (%d)" % lyra.lyra_cargas)

	# tiro básico não dá carga
	lyra = _lutador(sim, "arc", 0, c.x, c.y)
	h1 = _lutador(sim, "brom", 1, c.x + 40.0, c.y)
	lyra.f = 0.0
	lyra.mira_f = 0.0
	lyra.ax = h1.x
	lyra.ay = h1.y
	sim.P = [lyra, h1]
	sim.proj = []
	lyra.lyra_cargas = 0
	lyra.lyra_conjuros_carga = []
	lyra.cd["b"] = 0.0
	sim.SK["arc"]._disparar(sim, lyra, 0.0)
	_passo_proj(sim, 20)
	if h1.hp >= h1.maxhp:
		falha.call("tiro básico da Lyra não acertou o herói")
	if lyra.lyra_cargas != 0:
		falha.call("tiro básico da Lyra deu %d carga(s)" % lyra.lyra_cargas)
	print("   Lyra tiro básico: cargas=%d dano=%.2f" % [lyra.lyra_cargas, h1.maxhp - h1.hp])

	# a mesma Chuva não dá segunda carga, inclusive tick posterior depois de outra skill
	lyra = _lutador(sim, "arc", 0, c.x, c.y)
	h1 = _lutador(sim, "brom", 1, c.x + 50.0, c.y)
	lyra.ax = h1.x
	lyra.ay = h1.y
	lyra.mira_f = 0.0
	lyra.f = 0.0
	sim.P = [lyra, h1]
	sim.areas = []
	sim.proj = []
	lyra.lyra_cargas = 0
	lyra.lyra_conjuros_carga = []
	lyra.ult = 100.0
	lyra.cd["r"] = 0.0
	sim.SK["arc"].r_rain(sim, lyra)
	var cargas_apos_primeiro := -1
	var ticks_antes_skill := 0
	for i in range(140):
		sim.gtime += STEP
		sim.step_areas()
		if lyra.lyra_cargas > 0 and cargas_apos_primeiro < 0:
			cargas_apos_primeiro = lyra.lyra_cargas
			ticks_antes_skill = 1
			break
	if cargas_apos_primeiro != 1:
		falha.call("primeiro tick da Chuva deu %d carga(s), esperado 1" % lyra.lyra_cargas)
	else:
		h1.hp = h1.maxhp
		lyra.cd["q"] = 0.0
		lyra.lock = 0.0
		lyra.mira_f = 0.0
		lyra.ax = h1.x
		lyra.ay = h1.y
		sim.SK["arc"].q_pierce(sim, lyra)
		_passo_proj(sim, 16)
		var cargas_apos_q: int = lyra.lyra_cargas
		if cargas_apos_q != 2:
			falha.call("Q depois da Chuva deixou %d cargas, esperado 2" % cargas_apos_q)
		var hp_antes_resto: float = h1.hp
		for i in range(140):
			sim.gtime += STEP
			sim.step_areas()
			if sim.areas.is_empty() and i > 10:
				break
		if h1.hp >= hp_antes_resto:
			falha.call("ticks posteriores da Chuva não acertaram depois da outra skill")
		if lyra.lyra_cargas != 2:
			falha.call("tick posterior da mesma Chuva deu carga de novo (%d, esperado 2)" % lyra.lyra_cargas)
		print("   Lyra Chuva depois de outra skill: cargas=%d (esperado 2)" % lyra.lyra_cargas)

	# a Chuva que completa a terceira carga num tick não gasta no tick seguinte
	lyra = _lutador(sim, "arc", 0, c.x, c.y)
	h1 = _lutador(sim, "brom", 1, c.x + 50.0, c.y)
	lyra.ax = h1.x
	lyra.ay = h1.y
	sim.P = [lyra, h1]
	sim.areas = []
	lyra.lyra_cargas = 2
	lyra.lyra_conjuros_carga = []
	lyra.lyra_conjuro_carga = 0
	lyra.lyra_conjuro_bonus = 0
	lyra.ult = 100.0
	sim.SK["arc"].r_rain(sim, lyra)
	var ticks_fecha: Array = _ticks_chuva(sim, lyra, [h1])
	var dano_r0 := float(sim.BAL["arc"]["skills"]["r"]["dano"])
	var fr0 := COMBATE.formula_dano(sim, lyra, "r", dano_r0)
	var fisico_r0 := float(COMBATE.mitigar(sim, h1, float(fr0["bruto"]), fr0)["final"])
	if ticks_fecha.size() != 6:
		falha.call("Chuva que fecha a terceira carga teve %d ticks, esperado 6" % ticks_fecha.size())
	else:
		for t_f in range(ticks_fecha.size()):
			if absf(float(ticks_fecha[t_f][0]) - fisico_r0) > 0.35:
				falha.call("Chuva que completou a terceira carga gastou bônus no tick %d (%.2f, esperado %.2f)" % [t_f + 1, float(ticks_fecha[t_f][0]), fisico_r0])
				break
	if lyra.lyra_cargas != 3:
		falha.call("Chuva que completou a terceira carga ficou com %d cargas, esperado 3" % lyra.lyra_cargas)
	print("   Lyra Chuva fecha 3ª carga: ticks=%d primeiro=%.2f segundo=%.2f esperado_sem=%.2f cargas=%d" % [
		ticks_fecha.size(),
		float(ticks_fecha[0][0]) if ticks_fecha.size() > 0 else -1.0,
		float(ticks_fecha[1][0]) if ticks_fecha.size() > 1 else -1.0,
		fisico_r0, lyra.lyra_cargas])

	# com 3 cargas, a Chuva em um herói aplica o bônus uma vez, não nos 6 ticks
	lyra = _lutador(sim, "arc", 0, c.x, c.y)
	h1 = _lutador(sim, "brom", 1, c.x + 50.0, c.y)
	lyra.ax = h1.x
	lyra.ay = h1.y
	sim.P = [lyra, h1]
	sim.areas = []
	lyra.lyra_cargas = 3
	lyra.lyra_conjuros_carga = []
	lyra.ult = 100.0
	sim.SK["arc"].r_rain(sim, lyra)
	var ticks_um: Array = _ticks_chuva(sim, lyra, [h1])
	var dano_r := float(sim.BAL["arc"]["skills"]["r"]["dano"])
	var fr := COMBATE.formula_dano(sim, lyra, "r", dano_r)
	var fisico_r := float(COMBATE.mitigar(sim, h1, float(fr["bruto"]), fr)["final"])
	var mag_r: float = float(_mag_lyra(sim, h1)["final"])
	var com_bonus := fisico_r + mag_r
	if ticks_um.size() != 6:
		falha.call("Chuva em um herói teve %d ticks, esperado 6" % ticks_um.size())
	elif absf(float(ticks_um[0][0]) - com_bonus) > 0.35:
		falha.call("1º tick da Chuva causou %.2f, esperado %.2f com bônus %.2f" % [float(ticks_um[0][0]), com_bonus, mag_r])
	else:
		for t_i in range(1, ticks_um.size()):
			if absf(float(ticks_um[t_i][0]) - fisico_r) > 0.35:
				falha.call("tick %d da Chuva causou %.2f, esperado %.2f sem repetir o bônus" % [t_i + 1, float(ticks_um[t_i][0]), fisico_r])
				break
	if lyra.lyra_cargas != 0:
		falha.call("Chuva com 3 cargas não consumiu uma vez (%d)" % lyra.lyra_cargas)
	print("   Lyra Chuva 1 alvo: ticks=%d primeiro=%.2f demais=%.2f esperado_bonus=%.2f esperado_sem=%.2f cargas=%d" % [
		ticks_um.size(), float(ticks_um[0][0]) if ticks_um.size() > 0 else -1.0,
		float(ticks_um[1][0]) if ticks_um.size() > 1 else -1.0, com_bonus, fisico_r, lyra.lyra_cargas])

	# com 3 cargas, Chuva em vários alvos: bônus em todos no mesmo tick, consome uma vez
	lyra = _lutador(sim, "arc", 0, c.x, c.y)
	h1 = _lutador(sim, "brom", 1, c.x + 40.0, c.y)
	h2 = _lutador(sim, "brom", 1, c.x + 70.0, c.y)
	lyra.ax = c.x + 55.0
	lyra.ay = c.y
	sim.P = [lyra, h1, h2]
	sim.areas = []
	lyra.lyra_cargas = 3
	lyra.lyra_conjuros_carga = []
	lyra.ult = 100.0
	sim.SK["arc"].r_rain(sim, lyra)
	var ticks_dois: Array = _ticks_chuva(sim, lyra, [h1, h2])
	if ticks_dois.size() != 6:
		falha.call("Chuva em dois heróis teve %d ticks, esperado 6" % ticks_dois.size())
	elif absf(float(ticks_dois[0][0]) - com_bonus) > 0.35 or absf(float(ticks_dois[0][1]) - com_bonus) > 0.35:
		falha.call("bônus da Chuva não foi nos dois alvos (%.2f e %.2f, esperado %.2f)" % [float(ticks_dois[0][0]), float(ticks_dois[0][1]), com_bonus])
	else:
		for t_j in range(1, ticks_dois.size()):
			if absf(float(ticks_dois[t_j][0]) - fisico_r) > 0.35 or absf(float(ticks_dois[t_j][1]) - fisico_r) > 0.35:
				falha.call("tick %d da Chuva repetiu bônus (%.2f e %.2f, esperado %.2f)" % [t_j + 1, float(ticks_dois[t_j][0]), float(ticks_dois[t_j][1]), fisico_r])
				break
	if lyra.lyra_cargas != 0:
		falha.call("Chuva em vários alvos não consumiu as cargas uma vez (%d)" % lyra.lyra_cargas)
	print("   Lyra Chuva 2 alvos: ticks=%d primeiro=%.2f/%.2f segundo=%.2f/%.2f cargas=%d" % [
		ticks_dois.size(),
		float(ticks_dois[0][0]) if ticks_dois.size() > 0 else -1.0,
		float(ticks_dois[0][1]) if ticks_dois.size() > 0 else -1.0,
		float(ticks_dois[1][0]) if ticks_dois.size() > 1 else -1.0,
		float(ticks_dois[1][1]) if ticks_dois.size() > 1 else -1.0,
		lyra.lyra_cargas])

	# skill ofensiva que erra não consome: ninguém no caminho
	lyra.lyra_cargas = 3
	h1.x = c.x + 800.0
	h2.x = c.x + 860.0
	sim.proj = []
	lyra.cd["q"] = 0.0
	lyra.lock = 0.0
	sim.gtime += STEP
	sim.SK["arc"].q_pierce(sim, lyra)
	for i in range(20):
		sim.step_proj()
	if lyra.lyra_cargas != 3:
		falha.call("skill ofensiva que errou consumiu as cargas (%d)" % lyra.lyra_cargas)

	# com 3, próxima skill ofensiva soma 15% do poder mágico no mesmo evento e consome uma vez
	h1.x = c.x + 40.0
	h2.x = c.x + 70.0
	h1.hp = h1.maxhp
	h2.hp = h2.maxhp
	lyra.lyra_cargas = 3
	var hp1: float = h1.hp
	var hp2: float = h2.hp
	conj = COMBATE.nova_conjuracao_lyra(lyra)
	var bruto := 40.0
	sim.dmg(h1, bruto, lyra, {"src": "q", "conjuro": conj, "sem_escala": true})
	sim.dmg(h2, bruto, lyra, {"src": "q", "conjuro": conj, "sem_escala": true})
	var f := COMBATE.formula_dano(sim, lyra, "q", bruto, {"sem_escala": true})
	var fisico := float(COMBATE.mitigar(sim, h1, float(f["bruto"]), f)["final"])
	var mag := {"tipo": "magico", "penetracao": float(sim.BAL["arc"]["penetracao_magica"]),
		"penetracao_pct": float(sim.BAL["arc"]["penetracao_magica_pct"]), "parte_verdadeira": 0.0}
	var bonus := float(sim.BAL["arc"]["poder_magico"]) * 0.15
	var magico := float(COMBATE.mitigar(sim, h1, bonus, mag)["final"])
	var esperado := fisico + magico
	if absf((hp1 - h1.hp) - esperado) > 0.25 or absf((hp2 - h2.hp) - esperado) > 0.25:
		falha.call("bônus de 15%% do poder mágico não entrou no mesmo evento (%.2f e %.2f, esperado %.2f)" % [hp1 - h1.hp, hp2 - h2.hp, esperado])
	if lyra.lyra_cargas != 0:
		falha.call("cargas não foram consumidas uma vez (%d)" % lyra.lyra_cargas)
	print("   Lyra Q 2 alvos: dano=%.2f/%.2f esperado=%.2f cargas=%d" % [hp1 - h1.hp, hp2 - h2.hp, esperado, lyra.lyra_cargas])

	# skill seguinte sem cargas não repete o bônus
	h1.hp = h1.maxhp
	hp1 = h1.hp
	conj = COMBATE.nova_conjuracao_lyra(lyra)
	sim.dmg(h1, bruto, lyra, {"src": "q", "conjuro": conj, "sem_escala": true})
	if absf((hp1 - h1.hp) - fisico) > 0.25:
		falha.call("skill seguinte ainda levou o bônus (%.2f, esperado %.2f)" % [hp1 - h1.hp, fisico])

	# a lista de conjurações que já deram carga não cresce sem limite
	lyra = _lutador(sim, "arc", 0, c.x, c.y)
	h1 = _lutador(sim, "brom", 1, c.x + 40.0, c.y)
	sim.P = [lyra, h1]
	sim.areas = []
	sim.proj = []
	sim.traps = []
	lyra.lyra_cargas = 0
	lyra.lyra_conjuros_carga = []
	for i in range(12):
		h1.hp = h1.maxhp
		conj = COMBATE.nova_conjuracao_lyra(lyra)
		sim.dmg(h1, 10.0, lyra, {"src": "q", "conjuro": conj, "sem_escala": true, "tipo_dano": "verdadeiro"})
	var nlista: int = lyra.lyra_conjuros_carga.size()
	if nlista > 2:
		falha.call("lista de conjurações cresceu sem limite (%d após 12 skills)" % nlista)
	print("   Lyra lista de conjurações após 12 skills: %d" % nlista)


static func _nocthar(sim, falha: Callable) -> void:
	var c: Vector2 = sim.CENTER
	# 60% da vida: cura 8%
	var dk = _lutador(sim, "dk", 0, c.x, c.y)
	var foe = _lutador(sim, "war", 1, c.x + 24.0, c.y)
	dk.hp = dk.maxhp * 0.6
	foe.hp = 10.0
	sim.P = [dk, foe]
	var antes: float = dk.hp
	sim.dmg(foe, 50.0, dk, {"src": "b"})
	var esperado: float = antes + dk.maxhp * 0.08
	if not is_equal_approx(dk.hp, esperado):
		falha.call("Nocthar a 60%% curou %.2f, esperado %.2f (8%%)" % [dk.hp - antes, dk.maxhp * 0.08])
	print("   Nocthar 60%%: cura=%.2f (8%% de %.2f)" % [dk.hp - antes, dk.maxhp])

	# exatamente 50%: ainda 8%
	dk = _lutador(sim, "dk", 0, c.x, c.y)
	foe = _lutador(sim, "war", 1, c.x + 24.0, c.y)
	dk.hp = dk.maxhp * 0.5
	foe.hp = 10.0
	sim.P = [dk, foe]
	antes = dk.hp
	sim.dmg(foe, 50.0, dk, {"src": "b"})
	esperado = antes + dk.maxhp * 0.08
	if not is_equal_approx(dk.hp, esperado):
		falha.call("Nocthar a 50%% curou %.2f, esperado 8%%" % (dk.hp - antes))
	print("   Nocthar 50%%: cura=%.2f (8%% de %.2f)" % [dk.hp - antes, dk.maxhp])

	# abaixo de 50%: 12%
	dk = _lutador(sim, "dk", 0, c.x, c.y)
	foe = _lutador(sim, "war", 1, c.x + 24.0, c.y)
	dk.hp = dk.maxhp * 0.4
	foe.hp = 10.0
	sim.P = [dk, foe]
	antes = dk.hp
	sim.dmg(foe, 50.0, dk, {"src": "b"})
	esperado = antes + dk.maxhp * 0.12
	if not is_equal_approx(dk.hp, esperado):
		falha.call("Nocthar a 40%% curou %.2f, esperado 12%%" % (dk.hp - antes))
	print("   Nocthar 40%%: cura=%.2f (12%% de %.2f)" % [dk.hp - antes, dk.maxhp])

	# assistência não cura
	dk = _lutador(sim, "dk", 0, c.x, c.y)
	var killer = _lutador(sim, "war", 0, c.x + 10.0, c.y)
	foe = _lutador(sim, "brom", 1, c.x + 24.0, c.y)
	dk.hp = dk.maxhp * 0.4
	killer.team = 0
	dk.team = 0
	foe.hp = 20.0
	sim.P = [dk, killer, foe]
	sim.dmg(foe, 5.0, dk, {"src": "b"})
	antes = dk.hp
	foe.hp = 10.0
	sim.dmg(foe, 50.0, killer, {"src": "b"})
	if not is_equal_approx(dk.hp, antes):
		falha.call("assistência do Nocthar curou (%.2f -> %.2f)" % [antes, dk.hp])
	print("   Nocthar assistência: vida %.2f -> %.2f" % [antes, dk.hp])
