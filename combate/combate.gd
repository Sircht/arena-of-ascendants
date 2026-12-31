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
const CARTAS := preload("res://nucleo/cartas.gd")
const MORI := preload("res://herois/skills_mori.gd")
const FB := preload("res://combate/feedback.gd")
const STATUS := preload("res://interface/status_personagem.gd")   # efeitos especiais das cartas (todos contra todos)


# acumula frio; com 3 cargas o alvo congela
static func frio(g, t, n: float, origem = null) -> void:
	if t.inabalavel_t > 0.0 or t.na_base or g.gtime < t.congelar_cd_ate or g.gtime < float(t.get_meta("rugido_ate", 0.0)):
		return  # mesmo alvo em cooldown: frio nao acumula (dano segue normal)
	t.cold += n
	g.sfx.play("mag_frio", -8.0, 0.9 + t.cold * 0.12)
	t.cold_t = 3.0
	if t.cold >= 3.0:
		t.cold = 0.0
		controle(g, t, "frz", 0.8, origem)


# tipo: "stun", "frz" ou "root" (propriedades do lutador). Depois dá imunidade curta.
static func controle(g, t, tipo: String, duracao: float, origem = null) -> void:
	if t.inabalavel_t > 0.0 or t.imm > 0.0 or t.hp <= 0.0 or t.na_base:
		return
	duracao *= CARTAS.fator_menos(g.modv(t, "tenacidade"))   # carta Vontade de Ferro: controle dura menos
	g.boletim.somar(g, origem, "cc")
	STATUS.registrar(t, tipo, duracao)
	t.set(tipo, maxf(t.get(tipo), duracao))
	if tipo == "frz":  # arma o cooldown por alvo so quando o congelamento entra
		t.congelar_cd_ate = g.gtime + float(g.BAL.get("mag", {}).get("cooldown_congelar_mesmo_alvo_s", 6.0))
	t.imm = duracao + 1.3
	IMPACTO.controle(g, t, tipo)



# ---------------------------------------------------------------- tipos e fórmulas de dano
# fisico bate na defesa_fisica, magico na resistencia_magica, verdadeiro ignora as duas.
# Fórmula da skill: base + escala_forca x forca + escala_magia x poder_magico.
# Defesa reduz defesa_efetiva/(defesa_efetiva+constante_defesa), tudo em data/balance.json.
static func atributo(g, m, campo: String) -> float:
	if m == null:
		return 0.0
	return float(g.BAL.get(m.cls, {}).get(campo, 0.0))


static func cfg_skill(g, s, src: String) -> Dictionary:
	if s == null or src not in ["b", "q", "e", "r", "s"]:
		return {}
	return g.BAL.get(s.cls, {}).get("skills", {}).get(src, {})


# dano bruto da fórmula (antes de cartas, buffs, defesa, bloqueio e escudo)
static func formula_dano(g, s, src: String, valor: float, opcoes: Dictionary = {}) -> Dictionary:
	var S := cfg_skill(g, s, src)
	var tipo := str(opcoes.get("tipo_dano", ""))
	if tipo == "":
		tipo = str(S.get("tipo_dano", ""))
	if tipo == "":
		tipo = {"zona": "verdadeiro", "base": "verdadeiro", "adm": "verdadeiro", "meteoro": "magico", "queimar": "magico",
			"explosao": "magico", "espinhos": "fisico"}.get(src, "")
	var escala := 0.0
	if not S.is_empty() and not opcoes.get("sem_escala", false):
		escala = (float(S.get("escala_forca", 0.0)) * atributo(g, s, "forca")
			+ float(S.get("escala_magia", 0.0)) * atributo(g, s, "poder_magico")) * float(opcoes.get("escala_mult", 1.0))
	var pen_flat := 0.0
	var pen_pct := float(S.get("penetracao_pct", 0.0))
	if tipo == "fisico":
		pen_flat = atributo(g, s, "penetracao_fisica")
		pen_pct += atributo(g, s, "penetracao_fisica_pct")
	elif tipo == "magico":
		pen_flat = atributo(g, s, "penetracao_magica")
		pen_pct += atributo(g, s, "penetracao_magica_pct")
	return {"bruto": valor + escala, "escala": escala, "tipo": tipo,
		"penetracao": pen_flat + float(opcoes.get("penetracao", 0.0)),
		"penetracao_pct": clampf(pen_pct + float(opcoes.get("penetracao_pct", 0.0)), 0.0, g.gv("penetracao_pct_maxima", 0.9)),
		"parte_verdadeira": clampf(float(opcoes.get("parte_verdadeira", S.get("parte_verdadeira", 0.0))), 0.0, 1.0)}


# quanto do dano bruto passa pela defesa do alvo (verdadeiro e parte_verdadeira ignoram)
static func mitigar(g, t, bruto: float, f: Dictionary) -> Dictionary:
	var tipo := str(f.get("tipo", ""))
	if tipo == "" or tipo == "verdadeiro" or bruto <= 0.0:
		return {"final": bruto, "defesa_efetiva": 0.0, "reducao": 0.0}
	var defesa := atributo(g, t, "defesa_fisica" if tipo == "fisico" else "resistencia_magica")
	var efetiva := maxf(0.0, defesa * (1.0 - float(f.get("penetracao_pct", 0.0))) - float(f.get("penetracao", 0.0)))
	var constante := maxf(1.0, g.gv("constante_defesa", 100.0))
	var reducao := efetiva / (efetiva + constante)
	var pv := clampf(float(f.get("parte_verdadeira", 0.0)), 0.0, 1.0)
	return {"final": bruto * pv + bruto * (1.0 - pv) * (1.0 - reducao),
		"defesa_efetiva": efetiva, "reducao": reducao}


# cura da skill: fracao da vida maxima + escala_cura x forca (Brom)
static func formula_cura(g, m, src: String) -> float:
	var S := cfg_skill(g, m, src)
	return m.maxhp * float(S.get("cura", 0.0)) + float(S.get("escala_cura", 0.0)) * atributo(g, m, "forca")


# Passiva Postura de Vanguarda (Valeron) e Ressonância Astral (Lyra).
# Números em data/balance.json. O bônus entra no mesmo evento de dano.
static func _heroi(m) -> bool:
	return m != null and str(m.cls) != ""


static func nova_conjuracao_lyra(m) -> int:
	if m == null or m.cls != "arc":
		return 0
	m.lyra_conjuro = int(m.lyra_conjuro) + 1
	return int(m.lyra_conjuro)


static func novo_golpe_valeron(m) -> int:
	if m == null or m.cls != "war":
		return 0
	m.war_golpe_seq = int(m.war_golpe_seq) + 1
	return int(m.war_golpe_seq)


static func _impeto_max(g) -> int:
	return maxi(1, int(g.BAL.get("war", {}).get("impeto_max", 3)))


static func _impeto_bonus(g) -> float:
	return maxf(0.0, float(g.BAL.get("war", {}).get("impeto_bonus", 0.2)))


static func _ressonancia_max(g) -> int:
	return maxi(1, int(g.BAL.get("arc", {}).get("ressonancia_max", 3)))


static func _ressonancia_bonus(g) -> float:
	return maxf(0.0, float(g.BAL.get("arc", {}).get("ressonancia_bonus", 0.15)))


static func _ganhar_impeto(g, t) -> void:
	if t == null or t.cls != "war":
		return
	t.war_impeto = mini(_impeto_max(g), int(t.war_impeto) + 1)


static func _bonus_ataque(g, s, hsrc: String, valor: float, o: Dictionary) -> Dictionary:
	var out := {"fisico": 0.0, "magico": 0.0, "consome_impeto": false, "consome_cargas": false, "golpe": 0, "conjuro": 0}
	if s == null:
		return out
	if s.cls == "war" and hsrc == "b":
		var golpe := int(o.get("war_golpe", 0))
		var pronto: bool = int(s.war_impeto) >= _impeto_max(g)
		var mesmo: bool = golpe > 0 and int(s.war_impeto_golpe) == golpe
		if pronto or mesmo:
			out["fisico"] = valor * _impeto_bonus(g)
			out["consome_impeto"] = pronto
			out["golpe"] = golpe
	if s.cls == "arc":
		var conj := int(o.get("conjuro", s.lyra_conjuro))
		out["conjuro"] = conj
		var ofensiva: bool = hsrc in ["q", "e", "r", "s"]
		# A conjuração que completa a terceira carga não é a próxima skill.
		var mesma_carga: bool = conj > 0 and _lyra_ja_carregou(s, conj)
		var cargas_prontas: bool = int(s.lyra_cargas) >= _ressonancia_max(g) and not mesma_carga
		var mesmo_bonus: bool = conj > 0 and int(s.lyra_conjuro_bonus) == conj
		# Chuva: o bônus vale só no tick que consumiu, em todos os alvos desse tick.
		if mesmo_bonus and hsrc == "r":
			mesmo_bonus = is_equal_approx(float(g.gtime), float(s.lyra_bonus_t))
		if ofensiva and (cargas_prontas or mesmo_bonus):
			out["magico"] = atributo(g, s, "poder_magico") * _ressonancia_bonus(g)
			out["consome_cargas"] = cargas_prontas
	return out


static func _lyra_ja_carregou(s, conj: int) -> bool:
	if conj <= 0:
		return false
	if int(s.lyra_conjuro_carga) == conj:
		return true
	return conj in s.lyra_conjuros_carga


static func _lyra_conjuro_vivo(g, s, conj: int) -> bool:
	if conj <= 0 or g == null:
		return false
	for p in g.proj:
		if p.get("o") == s and int(p.get("conjuro", 0)) == conj:
			return true
	for a in g.areas:
		if a.get("o") == s and int(a.get("conjuro", 0)) == conj:
			return true
	for tr in g.traps:
		if tr.get("o") == s and int(tr.get("conjuro", 0)) == conj:
			return true
	return false


static func _lyra_limpar_conjuros(g, s) -> void:
	if s == null or s.cls != "arc":
		return
	var vivos: Array = []
	for c in s.lyra_conjuros_carga:
		var id := int(c)
		# Mantém a conjuração ainda ativa e a última que deu carga, para o mesmo golpe não somar de novo.
		if id == int(s.lyra_conjuro_carga) or id == int(s.lyra_conjuro_bonus) or _lyra_conjuro_vivo(g, s, id):
			if id not in vivos:
				vivos.append(id)
	s.lyra_conjuros_carga = vivos


static func _apos_acerto_lyra(g, s, t, hsrc: String, bonus: Dictionary) -> void:
	if s == null or s.cls != "arc" or not _heroi(t) or s == t:
		return
	# Tiro básico não dá carga: só skill (Q, E, R, S).
	if hsrc not in ["q", "e", "r", "s"]:
		return
	var conj := int(bonus.get("conjuro", 0))
	if bool(bonus.get("consome_cargas", false)):
		s.lyra_cargas = 0
		s.lyra_conjuro_bonus = conj
		s.lyra_bonus_t = float(g.gtime)
		if conj > 0 and not _lyra_ja_carregou(s, conj):
			s.lyra_conjuros_carga.append(conj)
			s.lyra_conjuro_carga = conj
		_lyra_limpar_conjuros(g, s)
		return
	if conj > 0 and int(s.lyra_conjuro_bonus) == conj:
		_lyra_limpar_conjuros(g, s)
		return
	if _lyra_ja_carregou(s, conj):
		_lyra_limpar_conjuros(g, s)
		return
	s.lyra_cargas = mini(_ressonancia_max(g), int(s.lyra_cargas) + 1)
	if conj > 0:
		s.lyra_conjuros_carga.append(conj)
		s.lyra_conjuro_carga = conj
	_lyra_limpar_conjuros(g, s)


static func _apos_acerto_valeron(g, s, bonus: Dictionary) -> void:
	if s == null or s.cls != "war":
		return
	if bool(bonus.get("consome_impeto", false)):
		s.war_impeto = 0
		var golpe := int(bonus.get("golpe", 0))
		if golpe > 0:
			s.war_impeto_golpe = golpe


# aplica `valor` de dano em `alvo` vindo de `atacante` (pode ser null).
# opcoes: src (b/q/e/r/s/zona/espinhos), snd, dot, cold, stun, slow, kb+ka, ric...
# aplicado = vida realmente tirada (no boneco de treino, o dano inteiro).
static func dano(g, alvo, valor: float, atacante, opcoes: Dictionary = {}) -> Dictionary:
	var t = alvo
	var n := valor
	var s = atacante
	var o := opcoes
	var res := {"aplicado": 0.0, "esquiva": false, "bloqueado": false, "parry": false, "morreu": false, "critico": false}
	if t.hp <= 0.0 or g.DOJO.tiro_de_treino(g, t, s):
		return res
	# Disputa das Runas: dentro da própria base ninguém perde vida (nem dá esquiva perfeita de graça)
	if t.na_base:
		res["esquiva"] = true
		if t.pd <= 0.0 and s != null:
			t.pd = 0.8
			g.ft(t, "PROTEGIDO", Color(0.75, 0.9, 1.0), 13, 0.6)
		return res
	var hsrc := str(o.get("src", ""))
	if s != null and ((s.cls == "war" and hsrc == "b" and int(o.get("war_golpe", 0)) <= 0) or (s.cls == "arc" and int(o.get("conjuro", 0)) <= 0)):
		o = o.duplicate()
		if s.cls == "war" and hsrc == "b" and int(o.get("war_golpe", 0)) <= 0:
			o["war_golpe"] = novo_golpe_valeron(s)
		if s.cls == "arc" and int(o.get("conjuro", 0)) <= 0:
			o["conjuro"] = nova_conjuracao_lyra(s)
	var bonus := _bonus_ataque(g, s, hsrc, valor, o)
	n += float(bonus["fisico"])
	var formula := formula_dano(g, s, hsrc, n, o)
	n = float(formula["bruto"])
	res["tipo_dano"] = str(formula["tipo"])
	res["bruto"] = n
	res["bonus_fisico"] = float(bonus["fisico"])
	res["bonus_magico"] = float(bonus["magico"])
	if hsrc in ["b", "q", "e", "r", "s", "zona", "espinhos", "queimar", "explosao", "meteoro", "base"]:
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
		n *= CARTAS.fator_menos(g.modv(t, "resistencia"))   # mesma conta da defesa: empilhar ajuda, mas não vira imortal
		if s != null and s.rage_t > 0.0:
			n *= 1.0 + float(g.sk(s, "r").get("dano_extra", 0.35))
		if t.rage_t > 0.0:
			n *= 1.0 - float(g.sk(t, "r").get("reducao_dano", 0.3))
	# Atlas: cada placa da passiva reduz o dano (parado ele vira muralha)
	if t.cls == "atlas" and t.atlas_placas > 0 and o.get("src", "") != "zona":
		n *= maxf(0.2, 1.0 - float(t.atlas_placas) * float(g.sk(t, "b").get("placas_reducao", 0.06)))
	# buff de Fúria (loot do mapa): +dano por tempo limitado
	if s != null and s != t and s.buff_dano_t > 0.0:
		n *= 1.0 + float(g.BAL.get("buffs", {}).get("dano", {}).get("bonus", 0.25))
	# luz do frasco da Solenne: o inimigo dentro dela bate mais fraco
	if s != null and s != t and s.luz_fraco_t > 0.0:
		n *= 1.0 - s.luz_fraco
	var mitigado := mitigar(g, t, n, formula)
	n = float(mitigado["final"])
	if float(bonus["magico"]) > 0.0:
		var mag := {"tipo": "magico", "penetracao": atributo(g, s, "penetracao_magica"),
			"penetracao_pct": clampf(atributo(g, s, "penetracao_magica_pct"), 0.0, g.gv("penetracao_pct_maxima", 0.9)),
			"parte_verdadeira": 0.0}
		n += float(mitigar(g, t, float(bonus["magico"]), mag)["final"])
	res["defesa_efetiva"] = float(mitigado["defesa_efetiva"])
	res["reducao_defesa"] = float(mitigado["reducao"])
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
			if _heroi(s):
				_ganhar_impeto(g, t)   # parry conta como bloqueio, sem dano no mesmo evento
			IMPACTO.parry(g, t, near)
			IMPACTO.limpar_som(g)
			return res
		n *= float(g.sk(t, "e").get("dano_bloqueado", 0.15))
		# bloqueado: perde frio/stun/slow/empurrão, só guarda a origem
		var keep_src: String = o.get("src", "")
		o = {"src": keep_src}
		res["bloqueado"] = true
		IMPACTO.bloqueio(g, t)
	var acertou := true
	n = MORI.reduzir(g, t, s, n, hsrc)   # escudo de caixão erguido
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
	n = MORI.limitar(g, t, n, hsrc)   # Vigília Eterna: ninguém passa do piso de vida lá dentro
	n = MORI.dividir(g, t, n, hsrc)   # Elo da Lanterna: os ligados dividem o golpe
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
		g.DOJO.registrar_golpe(g, t, n, bool(o.get("dot", false)))   # medidor; se a vida acabou, volta cheia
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
			g.curar(s, real * g.modv(s, "roubo_de_vida"), false, -1.0)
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
	if o.get("kb", 0.0) > 0.0 and t.inabalavel_t <= 0.0 and t.armor <= 0.0:
		t.kx += cos(o["ka"]) * o["kb"]
		t.ky += sin(o["ka"]) * o["kb"]
	if not o.get("sem_flash", false):   # dreno contínuo: piscar a cada pulso deixaria o alvo branco o tempo todo
		t.flash = FB.num("flash_alvo_s", 0.16)   # flash no alvo, data/feedback_combate.json
	# moita: apanhar ou bater revela por um tempo
	t.reveal_t = maxf(t.reveal_t, g.gv("moita_revela_ao_apanhar", 0.6))
	if s != null and s != t:
		s.reveal_t = maxf(s.reveal_t, g.gv("moita_revela_ao_bater", 1.0))
	if n > 0.0:
		if res["critico"]:
			o = o.duplicate()
			o["critico"] = true
		o = o.duplicate()
		o["nivel"] = IMPACTO.FB.nivel_golpe(hsrc, valor, g.sk(s, "b") if s != null else {}, bool(o.get("dot", false)))
		IMPACTO.golpe(g, t, s, n, o, near)
	res["aplicado"] = real
	# Postura de Vanguarda: 1 Ímpeto por evento de bloqueio ou dano de herói, nunca os dois no mesmo golpe.
	if acertou and _heroi(s) and s != t:
		_ganhar_impeto(g, t)
	# Ressonância Astral e consumo do Ímpeto só depois do acerto confirmado.
	if acertou and s != null and s != t and _heroi(t):
		_apos_acerto_valeron(g, s, bonus)
		_apos_acerto_lyra(g, s, t, hsrc, bonus)
	if t.hp <= 0.0:
		MORI.segurar(g, t, hsrc)   # Chama Teimosa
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
	if t.has_meta("rugido_ate"):
		if g.gtime < float(t.get_meta("rugido_ate")):
			t.imm = 0.0
			t.armor = 0.0
		t.remove_meta("rugido_ate")
	# morrer limpa os buffs de mapa e o escudo da poção
	t.escudo = 0.0
	t.escudo_t = 0.0
	t.buff_dano_t = 0.0
	t.agilidade_t = 0.0
	t.inabalavel_t = 0.0
	t.midas_t = 0.0
	t.buff_vel_t = 0.0
	t.regen = 0.0
	t.regen_t = 0.0
	# o relógio de quem caiu para de andar: sem zerar aqui, o corpo ficava no chão branco do último
	# golpe, azul e em pé se morreu congelado, ou ciano se morreu invisível
	t.flash = 0.0
	t.frz = 0.0
	t.invis_t = 0.0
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
	g.feed.push_front({"k": killer, "v": t, "a": helpers.size(), "t": 5.0, "src": t.hit_src if killer == s or t.hit_src in ["zona", "espinhos", "queimar", "explosao", "meteoro", "base"] else "",
		"kc": killer.cls if killer != null else "", "vc": t.cls})
	if g.feed.size() > 5:
		g.feed.resize(5)
	t.dmg_by.clear()
	g.track_kill(t, killer)
	if killer != null and killer != t and killer.hp > 0.0:
		# cura ao eliminar: fração da vida máxima de quem levou o abate, em
		# qualquer modo. Número em data/balance.json, geral.cura_ao_eliminar_pct.
		# Carta cura_ao_abater (sede de sangue e afins) soma por cima no caos.
		# Só o autor do abate cura: assistência não cura, morto não cura e o
		# teto é a vida máxima. O anfitrião decide aqui e o snapshot leva a vida.
		var pct: float
		if killer.cls == "dk":
			# Pacto do Sepulcro substitui a cura global ao eliminar; considera a vida
			# imediatamente antes do abate, sem envolver os herois que deram assistencia.
			pct = 0.12 if killer.hp < killer.maxhp * 0.5 else 0.08
		else:
			pct = clampf(g.gv("cura_ao_eliminar_pct", 0.12), 0.0, 1.0)
		if g.mode == "ffa":
			pct += g.modv(killer, "cura_ao_abater")
		if pct > 0.0:
			var antes: float = killer.hp
			g.curar(killer, killer.maxhp * pct, true)   # o número verde sobe junto, só o que curou de verdade
			if killer.hp - antes > 0.5:
				IMPACTO.som_cura(g)
	if killer != null and g.mode == "ffa":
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
	if g.mode in ["3x3", "ffa", "runas"]:
		if g.mode == "runas":
			g.RUNAS.abate(g, t, killer)   # o time de quem caiu perde pontos e ele renasce na base
		else:
			t.respawn = g.registrar_morte_renascer(t)
		t.kx += randf_range(-200, 200)
		# sequência de abates do jogador (abate duplo, triplo, massacre)
		if killer == g.P[0]:
			g.streak_n = g.streak_n + 1 if g.streak_t > 0.0 else 1
			g.streak_t = 4.0
			if g.streak_n == 2:
				g.mstats["abates_duplos"] = int(g.mstats.get("abates_duplos", 0)) + 1
			if g.streak_n == 3:
				g.mstats["abates_triplos"] = int(g.mstats.get("abates_triplos", 0)) + 1
				if g.mode == "runas":
					g.mstats["runas_triplos"] = int(g.mstats.get("runas_triplos", 0)) + 1
			if g.streak_n == 4:
				g.mstats["massacres"] = int(g.mstats.get("massacres", 0)) + 1
			if g.streak_n >= 2 and g.has_method("narracao_anunciar"):
				g.narracao_anunciar("sequencia")
		IMPACTO.morte(g, t, killer, helpers)
