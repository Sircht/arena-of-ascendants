extends RefCounted
# O número que o jogador LÊ é o número que o jogo USA.
# - descrição das skills: todo {campo} existe no balance.json, tem tradução igual e não sobra número escrito à mão;
# - tooltip: o DANO mostrado é o que sai no golpe, com e sem cartas; a conta do CTRL fecha;
# - cartas: resistência e tenacidade empilham sem zerar, Ferida corta a cura, e o "no seu herói" bate com o combate.

const UI := preload("res://interface/ui.gd")
const CONTA := preload("res://interface/conta_skill.gd")
const CARTAS := preload("res://nucleo/cartas.gd")
const COMBATE := preload("res://combate/combate.gd")
const IDIOMA := preload("res://interface/idioma.gd")
const DESCS := ["desc", "desc_longe", "desc_perto"]


static func rodar(sim) -> Array:
	var p: Array = []
	var salvo := [sim.P, sim.mode, sim.ev_mods, IDIOMA.atual]
	sim.mode = "ffa"
	sim.ev_mods = {}
	IDIOMA.definir("pt")
	_descricoes(sim, p)
	_dano_mostrado(sim, p)
	_reducoes(sim, p)
	_ferida(sim, p)
	_comparar(sim, p)
	sim.P = salvo[0]
	sim.mode = salvo[1]
	sim.ev_mods = salvo[2]
	IDIOMA.definir(salvo[3])
	print("   conta das skills e cartas: ok = %s" % str(p.is_empty()))
	return p


static func _campos(txt: String) -> Array:
	var re := RegEx.create_from_string("\\{[^}]*\\}")
	var out: Array = re.search_all(txt).map(func(r): return r.get_string())
	out.sort()
	return out


static func _descricoes(sim, p: Array) -> void:
	var valido := RegEx.create_from_string("^\\{([a-z_]+)(:(%|\\+%|m|dano|extra))?\\}$")
	# número com unidade escrito à mão fica velho quando o balanceamento muda
	var na_mao := RegEx.create_from_string("\\d+([.,]\\d+)? ?(s\\b|m\\b|%|de dano)")
	for cls in sim.ORDER:
		var skills: Dictionary = sim.BAL.get(cls, {}).get("skills", {})
		for k in skills:
			for chave in DESCS:
				var txt := str(skills[k].get(chave, ""))
				if txt == "":
					continue
				var onde := "%s.%s.%s" % [cls, k, chave]
				for campo in _campos(txt):
					var r := valido.search(campo)
					if r == null or not skills[k].has(r.get_string(1)):
						p.append("Conta: %s usa %s, que não existe no balance.json" % [onde, campo])
				if na_mao.search(txt) != null:
					p.append("Conta: %s tem número escrito à mão ('%s'); use {campo}" % [onde, na_mao.search(txt).get_string()])
				if "{" in CONTA.descricao(sim, cls, k, skills[k], chave):
					p.append("Conta: %s chegou na tela com {campo} sem preencher" % onde)
				IDIOMA.definir("en")
				if _campos(IDIOMA.t(txt)) != _campos(txt):
					p.append("Conta: tradução de %s com campos diferentes do português" % onde)
				IDIOMA.definir("pt")


static func _luta(sim, cls: String, cartas: Array, alvo := "brom") -> Array:
	var a = sim.make_fighter(cls, sim.CENTER.x - 20.0, false)
	var b = sim.make_fighter(alvo, sim.CENTER.x + 20.0, true)
	a.team = 0
	b.team = 1
	b.inv = 0.0
	sim.P = [a, b]
	a.cards = cartas
	CARTAS.recalcular(sim, a)
	return [a, b]


static func _linha(rows: Array, nome: String) -> String:
	for r in rows:
		if r[0] == nome:
			return str(r[1])
	return ""


static func _dano_mostrado(sim, p: Array) -> void:
	for cls in sim.ORDER:
		for i in range(5):
			var k: String = UI.SK_KEYS[i]
			var S: Dictionary = sim.BAL.get(cls, {}).get("skills", {}).get(k, {})
			var base := CONTA.base_dano(cls, i, S)
			if base <= 0.0:
				continue
			for cartas in [[], ["lamina_afiada"], ["lamina_afiada", "lamina_afiada", "pele_de_pedra"]]:
				var ab := _luta(sim, cls, cartas)
				var a = ab[0]
				var b = ab[1]
				var hp0: float = b.hp
				b.hp = 100000.0
				b.maxhp = 100000.0
				sim.dmg(b, base, a, {"src": k, "snd": ""})
				var f := COMBATE.formula_dano(sim, a, k, base)
				var passa := float(COMBATE.mitigar(sim, b, 100.0, f)["final"]) / 100.0
				var bruto: float = (100000.0 - b.hp) / passa   # dano de verdade antes da defesa do alvo
				var txt := _linha(UI.skill_rows(sim, cls, i, a), "DANO")
				if absf(float(txt.get_slice(" ", 0)) - bruto) > 0.51:
					p.append("Conta: %s.%s com %s mostra '%s' e bate %.1f" % [cls, k, str(cartas), txt, bruto])
				var conta := _linha(UI.skill_rows(sim, cls, i, a, true), "CONTA")
				if not conta.begins_with(CONTA.num(base) + " base") or (not cartas.is_empty() and not "Lâmina Afiada" in conta):
					p.append("Conta: CTRL em %s.%s não explica o dano ('%s')" % [cls, k, conta])
				b.hp = hp0


static func _reducoes(sim, p: Array) -> void:
	var antes := 1.0
	for i in range(1, 30):
		var fator := CARTAS.fator_menos(0.11 * i)
		if fator >= antes or fator <= 0.0:
			p.append("Conta: resistência empilhada %d vezes parou de ajudar ou zerou o dano" % i)
			break
		antes = fator
	if not is_equal_approx(CARTAS.fator_menos(-0.15), 1.15):
		p.append("Conta: resistência negativa devia aumentar o dano em 15%")
	# dano recebido com a carta = o que a carta promete
	var ab := _luta(sim, "war", [])
	var limpo: float = float(sim.dmg(ab[1], 100.0, ab[0], {"src": "q", "snd": ""})["aplicado"])
	ab = _luta(sim, "war", [])
	ab[1].cards = ["casca_grossa"]
	CARTAS.recalcular(sim, ab[1])
	var com: float = float(sim.dmg(ab[1], 100.0, ab[0], {"src": "q", "snd": ""})["aplicado"])
	var promete := CARTAS.fator_menos(float(ab[1].mods["resistencia"]))
	if absf(com / limpo - promete) > 0.005:
		p.append("Conta: Casca Grossa deixou passar %.3f, prometia %.3f" % [com / limpo, promete])
	# tenacidade encurta controle e lentidão
	for cartas in [[], ["vontade_de_ferro"]]:
		ab = _luta(sim, "war", [])
		var t = ab[1]
		t.cards = cartas
		CARTAS.recalcular(sim, t)
		var fator := CARTAS.fator_menos(float(t.mods.get("tenacidade", 0.0)))
		COMBATE.controle(sim, t, "stun", 1.0, ab[0])
		if absf(t.stun - fator) > 0.01:
			p.append("Conta: atordoar 1 s com %s durou %.2f, esperado %.2f" % [str(cartas), t.stun, fator])
		sim.lentidao(t, 2.0, ab[0])
		if absf(t.slow - 2.0 * fator) > 0.01:
			p.append("Conta: lentidão de 2 s com %s durou %.2f, esperado %.2f" % [str(cartas), t.slow, 2.0 * fator])


static func _ferida(sim, p: Array) -> void:
	var ab := _luta(sim, "war", ["ferro_em_brasa"])
	var t = ab[1]
	sim.dmg(t, 50.0, ab[0], {"src": "b", "snd": ""})
	if absf(t.ferida_t - 3.0) > 0.01 or absf(t.ferida - 0.4) > 0.001:
		p.append("Conta: Ferro em Brasa não feriu (%.2f por %.2f s)" % [t.ferida, t.ferida_t])
	t.hp = 100.0
	sim.curar(t, 100.0)
	if absf(t.hp - 160.0) > 0.01:
		p.append("Conta: ferido devia curar 60 de 100, curou %.1f" % (t.hp - 100.0))
	t.ferida_t = 0.0
	sim.curar(t, 100.0)
	if absf(t.hp - 260.0) > 0.01:
		p.append("Conta: sem ferida a cura devia voltar ao normal")
	if CARTAS.corte_de_cura(sim, 5.0) > 0.7:
		p.append("Conta: Ferida passou do teto do config")


static func _comparar(sim, p: Array) -> void:
	var a = _luta(sim, "war", [])[0]
	var linhas := CONTA.comparar(sim, a, sim.card_by_id("lamina_afiada"))
	var b0 := UI.skill_rows(sim, "war", 0, a)
	a.cards = ["lamina_afiada"]
	CARTAS.recalcular(sim, a)
	var b1 := UI.skill_rows(sim, "war", 0, a)
	var esperado := [_linha(b0, "DANO").get_slice(" ", 0), _linha(b1, "DANO").get_slice(" ", 0)]
	if linhas.is_empty() or [linhas[0]["a"], linhas[0]["d"]] != esperado:
		p.append("Conta: carta no CTRL mostra %s, o tooltip diz %s" % [str(linhas), str(esperado)])
	# toda carta abre no CTRL em todo herói sem erro e sem linha vazia
	for cls in sim.ORDER:
		a = _luta(sim, cls, [])[0]
		for c in sim.CARDS:
			var so_dela: Array = c.get("herois", [])
			if not so_dela.is_empty() and not cls in so_dela:
				continue
			if CONTA.comparar(sim, a, c).is_empty():
				p.append("Conta: carta '%s' não mostra nada no CTRL para %s" % [c["id"], cls])
	# combo secreto novo não pode vazar: o CTRL mostra só o que a carta dá
	for cb in sim.CARD_COMBOS:
		var ids: Array = cb["cartas"]
		a = _luta(sim, "war", ids.slice(0, ids.size() - 1))[0]
		var c: Dictionary = sim.card_by_id(str(ids[-1]))
		var proprios: Dictionary = CARTAS.mods_de(sim, a.cards + [str(ids[-1])], "war", [])
		for ln in CONTA.comparar(sim, a, c):
			for k in cb["efeitos"]:
				var rot: String = str(sim.CARD_INFO.get(k, {}).get("rotulo", ""))
				if not proprios.has(k) and ln["r"] == rot:
					p.append("Conta: CTRL na carta '%s' entrega o combo secreto '%s'" % [c.get("id", ""), cb["id"]])
