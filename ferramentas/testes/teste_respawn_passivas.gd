extends RefCounted
# Postura de Vanguarda e Ressonância Astral limpam cargas no renascimento.

const COMBATE := preload("res://combate/combate.gd")

static func rodar(sim) -> Array:
	var problemas: Array = []
	var salvo := {"P": sim.P.duplicate(), "mode": sim.mode, "state": sim.state,
		"feed": sim.feed.duplicate(), "team_kills": sim.team_kills.duplicate(), "mstats": sim.mstats.duplicate()}
	var adm_god = sim.adm.get("god", false)
	sim.adm["god"] = false
	sim.mode = "1x1"
	sim.state = "play"
	sim.feed = []
	sim.team_kills = [0, 0]
	sim.mstats = {}
	var c: Vector2 = sim.CENTER
	var war = sim.make_team_fighter("war", 0, 0)
	var lyra = sim.make_team_fighter("arc", 0, 1)
	var foe = sim.make_team_fighter("brom", 1, 0)
	war.x = c.x
	lyra.x = c.x + 30.0
	foe.x = c.x + 80.0
	for m in [war, lyra, foe]:
		m.y = c.y
		m.inv = 0.0
		m.imm = 0.0
		m.armor = 0.0
		m.mods = {}
	sim.P = [war, lyra, foe]
	war.war_impeto = 3
	war.war_impeto_golpe = 44
	lyra.lyra_cargas = 3
	lyra.lyra_conjuro = 20
	lyra.lyra_conjuro_carga = 19
	lyra.lyra_conjuros_carga = [17, 19, 20]
	lyra.lyra_conjuro_bonus = 18
	lyra.lyra_bonus_t = sim.gtime
	if war.war_impeto != 3 or lyra.lyra_cargas != 3:
		problemas.append("pré-condição inválida: não havia 3 cargas antes do renascimento")

	war.hp = 0.0
	war.dead_t = 2.0
	war.rage_t = 6.0
	war.ves_marcado_t = 3.0
	war.burn_t = 4.0
	war.chg_t["dult"] = 3.0
	war.cd["p"] = 17.0
	war.set_meta("ves_sombra", true)
	foe.set_meta("ves_alvo", war)
	foe.set_meta("ves_marca_ate", sim.gtime + 4.0)
	sim.respawn(war)
	if war.hp != war.maxhp or war.dead_t or war.rage_t or war.burn_t or war.ves_marcado_t:
		problemas.append("renascimento herdou estado da vida anterior")
	if war.has_meta("ves_sombra") or foe.has_meta("ves_alvo") or war.chg_t.has("dult") or war.cd["p"] != 17.0:
		problemas.append("renascimento manteve marca ou efeito, ou alterou a recarga")
	sim.respawn(lyra)
	if war.war_impeto != 0 or war.war_impeto_golpe != 0:
		problemas.append("Valeron não zerou Ímpeto e marcador de consumo ao renascer")
	if lyra.lyra_cargas != 0 or lyra.lyra_conjuro_carga != 0 or not lyra.lyra_conjuros_carga.is_empty():
		problemas.append("Lyra não zerou cargas e conjurações que as geraram ao renascer")
	if lyra.lyra_conjuro_bonus != 0 or lyra.lyra_bonus_t != -1.0:
		problemas.append("Lyra manteve marcador do bônus anterior ao renascer")
	if lyra.lyra_conjuro != 20:
		problemas.append("contador monotônico de conjurações foi reiniciado e pode colidir com projétil antigo")
	print("   Respawn passivas: antes=3/3 depois=%d/%d" % [war.war_impeto, lyra.lyra_cargas])

	war.hp = war.maxhp
	war.inv = 0.0 # deixa passar a invulnerabilidade normal de renascimento
	foe.hp = foe.maxhp
	sim.dmg(war, 10.0, foe, {"src": "b", "sem_escala": true, "tipo_dano": "verdadeiro"})
	var conj := COMBATE.nova_conjuracao_lyra(lyra)
	sim.dmg(foe, 10.0, lyra, {"src": "q", "conjuro": conj, "sem_escala": true, "tipo_dano": "verdadeiro"})
	if war.war_impeto != 1:
		problemas.append("Valeron não voltou a ganhar Ímpeto após renascer (%.0f)" % war.war_impeto)
	if lyra.lyra_cargas != 1:
		problemas.append("Lyra não voltou a ganhar carga após renascer (%d)" % lyra.lyra_cargas)
	print("   Respawn passivas: ganho posterior Valeron=%d Lyra=%d" % [war.war_impeto, lyra.lyra_cargas])

	sim.P = salvo["P"]
	sim.mode = salvo["mode"]
	sim.state = salvo["state"]
	sim.feed = salvo["feed"]
	sim.team_kills = salvo["team_kills"]
	sim.mstats = salvo["mstats"]
	sim.adm["god"] = adm_god
	return problemas
