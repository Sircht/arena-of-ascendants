extends RefCounted
# O QUE O BOT SABE: junta num dicionário simples tudo que pesa numa decisão. Aqui só se lê o jogo;
# quem decide é nucleo/bot_decisao.gd e quem aperta as teclas é nucleo/bot.gd.
# Inimigo escondido (moita, névoa, invisível) não entra na conta: o bot só usa o que o time dele vê.
# Distâncias em px (24 px = 1 m), vida em fração (0..1), tempos em segundos.
# Não existem ouro, nível de herói nem itens dentro da partida: o que cresce são as cartas e os pontos.

const PPM := 24.0
const SEM_ZONA := {"ativa": false, "u": 0.0, "dentro": true, "margem": INF, "fecha_em": INF, "dano": 0.0}


## `f` = alvo atual. `raio` = até onde alguém conta como "perto" (perfil, raio_luta_m).
static func ler(g, m, f, raio: float) -> Dictionary:
	var pos := Vector2(m.x, m.y)
	var zona := _zona(g, pos)
	var e := {
		"heroi": str(m.cls),
		"pos": pos,
		"vida": vida(m),
		"escudo": float(m.escudo) / maxf(1.0, m.maxhp),
		"longe": de_longe(g, m),
		"alcance": alcance(g, m),
		"prontas": prontas(m),
		"dash_pronto": _pronta(m, "s"),
		"ult_pronta": g.ult_ready(m),
		"ult_espera": float(m.ai_ult_t),
		"pocao_pronta": _pronta(m, "p"),
		"transformado": float(m.rage_t) > 0.0 or float(m.chg_t.get("dult", 0.0)) > 0.0 or float(m.chg_t.get("vult", 0.0)) > 0.0 or float(m.chg_t.get("mv", 0.0)) > 0.0 or float(m.chg_t.get("au_r", 0.0)) > 0.0,
		"zona": zona,
		"cartas": m.cards,
		"efeitos": m.mods,
		"pontos": int(m.pts),
		"tem_buff_dano": float(m.buff_dano_t) > 0.0,
		"tem_buff_vel": float(m.buff_vel_t) > 0.0,
		"tem_regen": float(m.regen_t) > 0.0,
		"alvo": {},
		"inimigos": [],
		"aliados": [],
		"inimigos_na_zona": 0,
		"buffs": [],
		"agrupados": 0,        # inimigos que a ult pegaria no alvo atual
		"alvo_coroa": false,
	}
	for o in g.P:
		if o == m or o.hp <= 0.0 or not o.no_plano(m):
			continue
		var d := pos.distance_to(Vector2(o.x, o.y))
		if o.team == m.team:
			if d <= raio:
				e["aliados"].append({"pos": Vector2(o.x, o.y), "dist": d, "vida": vida(o)})
			continue
		if o.dummy and not o.dojo_sim:
			continue   # boneco de palha não é ameaça
		if not g.seen_by(m.team, o):
			continue
		if zona["ativa"] and g.zone_u(o.x, o.y) <= 1.0:
			e["inimigos_na_zona"] += 1
		if o == f:
			e["alvo"] = _inimigo(g, m, o, d)
		if d <= raio:
			e["inimigos"].append(e["alvo"] if o == f else _inimigo(g, m, o, d))
	for b in g.buffs:
		if bool(b.get("ativo", false)):
			e["buffs"].append(_buff(g, m, b, pos))
	if not e["alvo"].is_empty():
		var r: Dictionary = g.SK["aion"].numeros(g, m, "r") if m.cls == "aion" else g.sk(m, "r")
		# ult que sai em volta do próprio herói conta gente perto dele; as outras, perto do alvo
		var em_volta: bool = str(m.cls) in ["brom", "daiken", "vorana", "mori", "aurelia"]
		var raio_ult := maxf(float(r.get("raio", 0.0)), float(r.get("raio_onda", 0.0)))
		if em_volta:
			raio_ult = maxf(raio_ult, 180.0)
		e["agrupados"] = maxi(1, agrupados(g, m, pos if em_volta else e["alvo"]["pos"], raio_ult))
		e["alvo_coroa"] = f == g.crown
	return e


static func vida(m) -> float:
	return clampf(m.hp / maxf(1.0, m.maxhp), 0.0, 1.0)


static func de_longe(g, m) -> bool:
	return g.sk(m, "b").has("alcance") and not (m.cls == "aion" and int(m.aion_forma) == 1)


## Alcance do ataque básico agora (o do Aion muda com a forma).
static func alcance(g, m) -> float:
	var b: Dictionary = g.SK["aion"].numeros(g, m, "b") if m.cls == "aion" else g.sk(m, "b")
	return float(b.get("alcance", 0.0)) if de_longe(g, m) else float(b.get("raio", 50.0)) + 32.0


static func _pronta(m, k: String) -> bool:
	return float(m.cd.get(k, 0.0)) <= 0.0


## Quantas de Q e E estão prontas (0 a 2).
static func prontas(m) -> int:
	return int(_pronta(m, "q")) + int(_pronta(m, "e"))


static func _inimigo(g, m, o, d: float) -> Dictionary:
	return {
		"heroi": str(o.cls), "pos": Vector2(o.x, o.y), "dist": d, "vida": vida(o),
		"longe": de_longe(g, o), "alcance": alcance(g, o), "prontas": prontas(o),
		"ult_pronta": g.ult_ready(o),
		"parado": o.stun > 0.0 or o.root > 0.0 or o.frz > 0.0,
		"em_mim": Vector2(o.ax, o.ay).distance_to(Vector2(m.x, m.y)) < 70.0,   # está mirando em mim
	}


static func _zona(g, pos: Vector2) -> Dictionary:
	if g.mode not in ["ffa", "3x3"]:
		return SEM_ZONA
	var z: Dictionary = g.zona_estado()
	var u: float = g.zone_u(pos.x, pos.y)
	var raio := float(z["raio_m"]) * PPM
	var margem := raio * (1.0 - u) if u < INF else -INF
	var anda: float = float(z["velocidade_m_s"]) * PPM * g.zone_manager.pressa_da_borda(pos)
	return {
		"ativa": true, "u": u, "dentro": u <= 1.0,
		"margem": margem,   # px até a borda (negativo = fora)
		"fecha_em": maxf(0.0, margem) / anda if anda > 0.01 else float(z["segundos_para_proxima_fase"]),   # segundos até a borda chegar aqui
		"dano": g.zona_dano_atual(), "centro": g.zona_centro_px(),
	}


## Buff aceso no mapa, com a distância do inimigo visto mais perto dele.
static func _buff(g, m, b: Dictionary, pos: Vector2) -> Dictionary:
	var p := Vector2(float(b["x"]), float(b["y"]))
	var rival := INF
	var rival_vida := 0.0
	for o in g.P:
		if o.team == m.team or o.hp <= 0.0 or o.dummy or not g.seen_by(m.team, o):
			continue
		var d := p.distance_to(Vector2(o.x, o.y))
		if d < rival:
			rival = d
			rival_vida = vida(o)
	return {"tipo": str(b["tipo"]), "pos": p, "dist": pos.distance_to(p), "rival": rival, "rival_vida": rival_vida,
		"seguro": g.mode not in ["ffa", "3x3"] or not g.zona_precisa_seguranca(p)}


## Quantos inimigos vistos cabem num círculo de `raio` em volta de `centro`.
static func agrupados(g, m, centro: Vector2, raio: float) -> int:
	var n := 0
	for o in g.P:
		if o.team != m.team and o.hp > 0.0 and o.no_plano(m) and centro.distance_to(Vector2(o.x, o.y)) <= raio and g.seen_by(m.team, o):
			n += 1
	return n
