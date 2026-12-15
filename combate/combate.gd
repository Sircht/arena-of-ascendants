extends RefCounted
# ---------------------------------------------------------------- combate (REGRA)
# Regras de combate do jogo: quanto dano entra, quem esquiva/bloqueia/faz parry,
# ganho de ult, roubo de vida, espinhos, controle (stun/congelar/preso), frio,
# estatísticas (K/D/A, mstats) e o que acontece na morte.
# Tudo recebe `g` = o main.gd (estado da partida: g.P, g.mode, g.gtime, g.mstats...).
#
# REGRA x EFEITO: este arquivo só muda estado do jogo. O que é visual/sonoro
# (fx, sfx, números, banners, hitstop, tremor, combo do jogador) fica em
# combate/impacto.gd, chamado daqui na mesma ordem de sempre.
#
# Mudar um número: os valores vêm de data/balance.json via g.gv("chave", padrão)
# (geral), g.sk(lutador, "q/e/r...") (habilidade do herói), g.BAL["heroi"] e
# g.modv(lutador, "carta") (cartas do todos-contra-todos). Prefira mudar o json;
# o número no código é só o padrão se a chave faltar.
# Quem chama: main.gd mantém atalhos g.dmg / g.cc / g.add_cold / g.on_death.

const IMPACTO := preload("res://combate/impacto.gd")
const CARTAS := preload("res://nucleo/cartas.gd")   # efeitos especiais das cartas (todos contra todos)


# acumula frio; com 3 cargas o alvo congela
static func frio(g, t, n: float, origem = null) -> void:
	t.cold += n
	g.sfx.play("mag_frio", -8.0, 0.9 + t.cold * 0.12)
	t.cold_t = 3.0
	if t.cold >= 3.0:
		t.cold = 0.0
		controle(g, t, "frz", 0.8, origem)


# tipo: "stun", "frz" ou "root" (propriedades do lutador). Depois dá imunidade curta.
static func controle(g, t, tipo: String, duracao: float, origem = null) -> void:
	if t.imm > 0.0 or t.hp <= 0.0:
		return
	g.boletim.somar(g, origem, "cc")
	t.set(tipo, maxf(t.get(tipo), duracao))
	t.imm = duracao + 1.3
	IMPACTO.controle(g, t, tipo)


# aplica `valor` de dano em `alvo` vindo de `atacante` (pode ser null).
# opcoes: src (b/q/e/r/s/zona/espinhos), snd, dot, cold, stun, slow, kb+ka, ric...
# aplicado = vida realmente tirada (no boneco de treino, o dano inteiro).
static func dano(g, alvo, valor: float, atacante, opcoes: Dictionary = {}) -> Dictionary:
	var t = alvo
	var n := valor
	var s = atacante
	var o := opcoes
	var res := {"aplicado": 0.0, "esquiva": false, "bloqueado": false, "parry": false, "morreu": false, "critico": false}
	if t.hp <= 0.0:
		return res
	var hsrc := str(o.get("src", ""))
	if hsrc in ["b", "q", "e", "r", "s", "zona", "espinhos", "queimar", "explosao", "meteoro"]:
		t.hit_src = hsrc
	elif s != null and s != t:
		t.hit_src = s.last_cast
	# cartas (todos contra todos): dano, execução, crítico e resistência
	if s != null and s != t and (not s.mods.is_empty() or not g.ev_mods.is_empty()):
		n *= 1.0 + g.modv(s, "dano")
		if t.hp < t.maxhp * 0.35:
			n *= 1.0 + g.modv(s, "executar")
		if g.modv(s, "critico") > 0.0 and randf() < g.modv(s, "critico"):
			n *= 1.8
			res["critico"] = true   # o número sai laranja e maior, sem texto solto por cima
		# fúria (pouca vida), caçador de coroa, vingança e dano por skill (cartas de especialista)
		n *= CARTAS.mult_ataque(g, s, t, hsrc)
	# carta Pele de Magma: menos dano da zona e dos meteoros (evento)
	if hsrc in ["zona", "meteoro"] and not t.mods.is_empty():
		n *= maxf(0.0, 1.0 - g.modv(t, "resiste_ambiente"))
	# carta de resistência e fúria (ult do Brom): bate mais forte e apanha menos
	if not t.mods.is_empty() and o.get("src", "") != "zona":
		n *= maxf(0.2, 1.0 - g.modv(t, "resistencia"))
		if s != null and s.rage_t > 0.0:
			n *= 1.0 + float(g.sk(s, "r").get("dano_extra", 0.35))
		if t.rage_t > 0.0:
			n *= 1.0 - float(g.sk(t, "r").get("reducao_dano", 0.3))
	# buff de Fúria (loot do mapa): +dano por tempo limitado
	if s != null and s != t and s.buff_dano_t > 0.0:
		n *= 1.0 + float(g.BAL.get("buffs", {}).get("dano", {}).get("bonus", 0.25))
	var near: bool = g.near_player(t, s)
	# carta Pé de Coelho: chance de o golpe simplesmente errar
	if s != null and s != t and CARTAS.sorte_esquiva(g, t, o):
		IMPACTO.sorte(g, t)
		return res
	IMPACTO.preparar_som(g, t)
	# esquiva perfeita: invulnerável no dash; a primeira vez recarrega o dash e dá ult
	if t.inv > 0.0:
		res["esquiva"] = true
		if t.pd <= 0.0 and s != null:
			t.pd = 0.4
			t.cd["s"] = t.cd["s"] * 0.3
			t.ult = minf(100.0, t.ult + 12.0)
			if t == g.P[0]:
				g.mstats["esquivas"] = int(g.mstats.get("esquivas", 0)) + 1
			IMPACTO.esquiva(g, t, near)
		IMPACTO.limpar_som(g)
		return res
	# bloqueio de frente; no começo do bloqueio (blk_t) vira parry e atordoa quem bateu
	if t.blk and s != null and absf(g.adiff(atan2(s.y - t.y, s.x - t.x), t.f)) < 1.4:
		if t.blk_t > 0.0:
			controle(g, s, "stun", float(g.sk(t, "e").get("atordoa_parry", 0.8)), t)
			t.cd["s"] = 0.0
			t.ult = minf(100.0, t.ult + 20.0)
			if t == g.P[0]:
				g.mstats["parries"] = int(g.mstats.get("parries", 0)) + 1
				g.last_parry_t = g.gtime
			res["parry"] = true
			IMPACTO.parry(g, t, near)
			IMPACTO.limpar_som(g)
			return res
		n *= float(g.sk(t, "e").get("dano_bloqueado", 0.15))
		# bloqueado: perde frio/stun/slow/empurrão, só guarda a origem
		var keep_src: String = o.get("src", "")
		o = {"src": keep_src}
		res["bloqueado"] = true
		IMPACTO.bloqueio(g, t)
	# vida "fantasma" (barra que desce devagar)
	if t.ghost_d <= 0.0:
		t.ghost_hp = maxf(t.ghost_hp, t.hp)
	t.ghost_d = 0.45
	# escudo da poção: absorve o dano antes da vida (não vale para esquiva/parry, que já retornaram)
	if t.escudo > 0.0 and n > 0.0:
		var absorvido := minf(t.escudo, n)
		g.boletim.somar(g, t, "abs", absorvido)
		t.escudo -= absorvido
		n -= absorvido
		if t.escudo <= 0.0:
			t.escudo_t = 0.0
			g.sfx.play("escudo_quebra", -4.0)
		if n <= 0.0:
			g.ft(t, "ESCUDO!", Color(0.45, 0.75, 1.0), 14, 0.7)
	var real := minf(n, t.hp)
	g.boletim.somar(g, t, "recebido", real)
	if s != null and s.team != t.team:
		g.boletim.somar(g, s, "dano", real)
	t.hp -= n
	# invisibilidade: tomar dano revela; causar dano com golpe ativo também revela
	if real > 0.0:
		t.invis_t = 0.0
		if s != null and s != t and str(o.get("src", "")) in ["b", "q", "e", "r"]:
			s.invis_t = 0.0
	if t == g.P[0] and (g.adm.get("god", false) or (g.mode == "treino" and g.tr_god)):
		t.hp = t.maxhp
	if t.dummy:
		real = n
		t.dhits.append([g.gtime, n])
		t.dtotal += n
		t.dbig = maxf(t.dbig, n)
		t.dlast = n
		t.dlast_t = g.gtime
		if t.hp <= 0.0:
			t.hp = t.maxhp
	# Brom: a Fúria (barra da ult) enche mais rápido batendo e apanhando; transformado, não enche
	var fury_t: float = float(g.BAL.get("brom", {}).get("furia_ganho", 1.6)) * (1.0 + g.modv(t, "furia_ganho")) if t.cls == "brom" else 1.0
	if t.rage_t <= 0.0:
		t.ult = minf(100.0, t.ult + n * g.gv("ult_por_dano_recebido", 2.4) * fury_t)
	# o dano da própria ultimate não enche a ult de quem usou
	if s != null:
		if o.get("src", "") != "r":
			var fury_s: float = float(g.BAL.get("brom", {}).get("furia_ganho", 1.6)) * (1.0 + g.modv(s, "furia_ganho")) if s.cls == "brom" else 1.0
			if s.rage_t <= 0.0:
				s.ult = minf(100.0, s.ult + n * g.gv("ult_por_dano_causado", 1.8) * (1.0 + g.modv(s, "ult")) * fury_s)
		# cartas: roubo de vida e espinhos (devolve parte do dano a quem bateu)
		if s != t and g.modv(s, "roubo_de_vida") > 0.0 and s.hp > 0.0:
			g.curar(s, real * g.modv(s, "roubo_de_vida"))
		if s != t and g.modv(t, "espinhos") > 0.0 and o.get("src", "") != "espinhos" and s.hp > 0.0:
			dano(g, s, real * g.modv(t, "espinhos"), t, {"src": "espinhos", "snd": "", "dot": true})
		# cartas: chance de atordoar e queimadura
		if s != t and s.team != t.team and g.mode == "ffa":
			CARTAS.ao_acertar(g, s, t, real, o)
		# estatísticas: dano causado, por origem, e quem bateu (para assistência)
		if s.team != t.team:
			s.dmg_done += real
			t.dmg_by[s] = g.gtime
			var src: String = o.get("src", "?")
			s.dmg_src[src] = s.dmg_src.get(src, 0.0) + real
	# efeitos de status do golpe (armadura ignora stun e empurrão)
	if o.get("cold", 0.0) > 0.0:
		frio(g, t, o["cold"], s)
	if o.get("stun", 0.0) > 0.0 and t.armor <= 0.0:
		controle(g, t, "stun", o["stun"], s)
	if o.get("slow", 0.0) > 0.0:
		g.lentidao(t, o["slow"], s)
	if o.get("kb", 0.0) > 0.0 and t.armor <= 0.0:
		t.kx += cos(o["ka"]) * o["kb"]
		t.ky += sin(o["ka"]) * o["kb"]
	t.flash = 0.12
	# moita: apanhar ou bater revela por um tempo
	t.reveal_t = maxf(t.reveal_t, g.gv("moita_revela_ao_apanhar", 0.6))
	if s != null and s != t:
		s.reveal_t = maxf(s.reveal_t, g.gv("moita_revela_ao_bater", 1.0))
	if n > 0.0:
		if res["critico"]:
			o = o.duplicate()
			o["critico"] = true
		IMPACTO.golpe(g, t, s, n, o, near)
	res["aplicado"] = real
	# carta "volta da morte": segura o golpe fatal uma vez por round
	if t.hp <= 0.0 and CARTAS.segurar_morte(g, t):
		IMPACTO.volta_da_morte(g, t)
	if t.hp <= 0.0:
		if s == g.P[0] and t.team != s.team and o.get("src", "") == "r":
			g.mstats["abates_ult"] = int(g.mstats.get("abates_ult", 0)) + 1
		g.last_hit = o
		morte(g, t, s)
		g.last_hit = {}
		res["morreu"] = true
	IMPACTO.limpar_som(g)
	return res


# abate: K/D/A, feed de abates, sequência de abates do jogador e renascimento no 3x3/ffa
static func morte(g, alvo, atacante) -> void:
	var t = alvo
	var s = atacante
	# morrer limpa os buffs de mapa e o escudo da poção
	t.escudo = 0.0
	t.escudo_t = 0.0
	t.buff_dano_t = 0.0
	t.buff_vel_t = 0.0
	t.regen = 0.0
	t.regen_t = 0.0
	t.deaths += 1
	var killer = s if (s != null and s.team != t.team) else null
	if killer == null:
		# sem atacante direto: quem bateu por último leva o abate
		var best := -1.0
		for f in t.dmg_by:
			if t.dmg_by[f] > best:
				best = t.dmg_by[f]
				killer = f
	var win: float = g.gv("janela_assistencia", 8.0)
	var helpers: Array = []
	for f in t.dmg_by:
		if f != killer and is_instance_valid(f) and f.team != t.team and g.gtime - t.dmg_by[f] <= win:
			f.assists += 1
			helpers.append(f)
	if killer != null:
		killer.kills += 1
		if killer.team >= 0 and killer.team < g.team_kills.size():
			g.team_kills[killer.team] += 1
		g.somar_pontos_time(killer.team, g.pcfg("pontos_eliminacao", 100), "ELIMINAÇÃO")
	g.boletim.queda(g, t, killer, helpers)
	g.feed.push_front({"k": killer, "v": t, "a": helpers.size(), "t": 5.0, "src": t.hit_src if killer == s or t.hit_src in ["zona", "espinhos", "queimar", "explosao", "meteoro"] else "",
		"kc": killer.cls if killer != null else "", "vc": t.cls})
	if g.feed.size() > 5:
		g.feed.resize(5)
	t.dmg_by.clear()
	g.track_kill(t, killer)
	if killer != null and g.mode == "ffa":
		# carta "sede de sangue" e afins: cura ao abater
		var heal: float = g.modv(killer, "cura_ao_abater")
		if heal > 0.0:
			g.curar(killer, killer.maxhp * heal)
			IMPACTO.cura(g, killer, killer.maxhp * heal)
		if g.modv(killer, "recarga_ao_abater") > 0.0:
			for k in killer.cd:
				killer.cd[k] = 0.0
	if g.mode == "ffa":
		# cartas: explosão ao cair, disparada ao abater e coroa derrubada
		IMPACTO.queda_cartas(g, t, killer, CARTAS.ao_cair(g, t, killer))
	if g.mode == "ffa":
		# pontos: +1 por abate e +1 por cada inimigo que você durou mais que (quem cai fica fora até o próximo round)
		# em duplas, o parceiro que caiu antes não conta
		if killer != null:
			killer.pts += int(g.ccfg("pontos_por_abate", 1))
		t.pts += g.P.filter(func(o): return o != t and o.team != t.team and o.hp <= 0.0).size()
	if g.mode in ["3x3", "ffa"]:
		t.respawn = g.gv("tempo_renascer_3x3", 4.0) if g.mode == "3x3" else g.ccfg("tempo_renascer", 3.0)
		t.kx += randf_range(-200, 200)
		# sequência de abates do jogador (abate duplo, triplo, massacre)
		if killer == g.P[0]:
			g.streak_n = g.streak_n + 1 if g.streak_t > 0.0 else 1
			g.streak_t = 4.0
			if g.streak_n == 2:
				g.mstats["abates_duplos"] = int(g.mstats.get("abates_duplos", 0)) + 1
			if g.streak_n == 3:
				g.mstats["abates_triplos"] = int(g.mstats.get("abates_triplos", 0)) + 1
			if g.streak_n == 4:
				g.mstats["massacres"] = int(g.mstats.get("massacres", 0)) + 1
		IMPACTO.morte(g, t, killer, helpers)
