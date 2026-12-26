extends RefCounted
# Fórmulas das skills: tipo de dano (físico/mágico/verdadeiro), escala por atributo,
# defesa, penetração e parte que ignora defesa. Confere que o tooltip mostra o mesmo
# total que a fórmula aplica e que o dano real é o bruto mitigado pela defesa do alvo.

const COMBATE := preload("res://combate/combate.gd")
const UI := preload("res://interface/ui.gd")
const HEROIS := ["war", "arc", "mag", "dk", "brom", "ves", "aion"]
const TECLAS := ["b", "q", "e", "r", "s"]


static func rodar(sim) -> Array:
	var problemas: Array = []
	var salvo_p: Array = sim.P
	var salvo_mode: String = sim.mode
	sim.mode = "1x1"
	var obs = sim.make_fighter("war", sim.CENTER.x - 2000.0, false)
	obs.team = 0
	for cls in HEROIS:
		var H: Dictionary = sim.BAL.get(cls, {})
		for campo in ["forca", "poder_magico", "defesa_fisica", "resistencia_magica"]:
			if float(H.get(campo, 0.0)) <= 0.0:
				problemas.append("Skills: %s sem atributo %s no balance" % [cls, campo])
		for idx in TECLAS.size():
			var tecla: String = TECLAS[idx]
			var S: Dictionary = H.get("skills", {}).get(tecla, {})
			var base := float(S.get("dano", S.get("dano_por_segundo", 0.0)))
			if base <= 0.0 and S.has("tiro"):
				base = float(S["tiro"].get("dano", 0.0))
			if base <= 0.0:
				continue
			if str(S.get("tipo_dano", "")) not in ["fisico", "magico", "verdadeiro"]:
				problemas.append("Skills: %s.%s sem tipo_dano válido" % [cls, tecla])
				continue
			var a = sim.make_fighter(cls, sim.CENTER.x - 20.0, false)
			var b = sim.make_fighter("brom", sim.CENTER.x + 20.0, true)
			a.team = 0
			b.team = 1
			a.mods = {}
			b.mods = {}
			b.inv = 0.0
			b.blk = false
			sim.P = [obs, a, b]
			# fórmula: bruto do tooltip igual ao bruto aplicado
			var f := COMBATE.formula_dano(sim, a, tecla, base)
			var esperado := COMBATE.mitigar(sim, b, float(f["bruto"]), f)
			var rows := UI.skill_rows(sim, cls, idx)
			var dano_txt := ""
			for r in rows:
				if r[0] == "DANO":
					dano_txt = str(r[1])
			if dano_txt.get_slice(" ", 0) != str(roundi(f["bruto"])):
				problemas.append("Skills: tooltip %s.%s '%s' não mostra o total da fórmula %s" % [cls, tecla, dano_txt, UI.num(f["bruto"])])
			var tipo_txt: String = UI.IDIOMA.t({"fisico": "físico", "magico": "mágico", "verdadeiro": "verdadeiro"}.get(str(S["tipo_dano"]), ""))
			if not dano_txt.contains(tipo_txt) or not dano_txt.contains("[icone:%s]" % str(S["tipo_dano"])):
				problemas.append("Skills: tooltip %s.%s sem símbolo PNG e tipo %s" % [cls, tecla, tipo_txt])
			for emoji in ["⚔", "✦", "◆", "♥"]:
				if dano_txt.contains(emoji):
					problemas.append("Skills: tooltip %s.%s ainda tem emoji no texto" % [cls, tecla])
			# dano real igual ao mitigado esperado
			var hp0: float = b.hp
			var res: Dictionary = sim.dmg(b, base, a, {"src": tecla, "snd": ""})
			if not is_equal_approx(hp0 - b.hp, float(esperado["final"])):
				problemas.append("Skills: %s.%s tirou %.2f, esperado %.2f (bruto %.2f, defesa %.1f)" % [cls, tecla, hp0 - b.hp, float(esperado["final"]), float(f["bruto"]), float(esperado["defesa_efetiva"])])
			if str(res.get("tipo_dano", "")) != str(S["tipo_dano"]):
				problemas.append("Skills: %s.%s resultado sem tipo_dano" % [cls, tecla])
	# verdadeiro ignora defesa, físico não
	var a2 = sim.make_fighter("ves", sim.CENTER.x - 20.0, false)
	var b2 = sim.make_fighter("brom", sim.CENTER.x + 20.0, true)
	a2.team = 0
	b2.team = 1
	a2.mods = {}
	b2.mods = {}
	sim.P = [obs, a2, b2]
	var hp1: float = b2.hp
	sim.dmg(b2, 100.0, a2, {"src": "r", "tipo_dano": "verdadeiro", "sem_escala": true, "snd": ""})
	if not is_equal_approx(hp1 - b2.hp, 100.0):
		problemas.append("Skills: dano verdadeiro foi mitigado (tirou %.2f de 100)" % (hp1 - b2.hp))
	hp1 = b2.hp
	sim.dmg(b2, 100.0, a2, {"src": "b", "sem_escala": true, "snd": ""})
	if hp1 - b2.hp >= 100.0:
		problemas.append("Skills: dano físico ignorou a defesa do Brom (tirou %.2f de 100)" % (hp1 - b2.hp))
	# penetração percentual corta a defesa efetiva (Flecha Perfurante da Lyra)
	var lyra = sim.make_fighter("arc", sim.CENTER.x - 20.0, false)
	var f_pen := COMBATE.formula_dano(sim, lyra, "q", 180.0)
	var m_pen := COMBATE.mitigar(sim, b2, float(f_pen["bruto"]), f_pen)
	var defesa_brom := float(sim.BAL["brom"]["defesa_fisica"])
	if float(m_pen["defesa_efetiva"]) >= defesa_brom * 0.7:
		problemas.append("Skills: penetração da Lyra não cortou a defesa (%.1f de %.1f)" % [float(m_pen["defesa_efetiva"]), defesa_brom])
	# cura do Brom pela fórmula, igual ao tooltip
	var brom = sim.make_fighter("brom", sim.CENTER.x, false)
	for tecla in ["e", "r"]:
		var cura := COMBATE.formula_cura(sim, brom, tecla)
		var S2: Dictionary = sim.BAL["brom"]["skills"][tecla]
		var esperado_cura: float = brom.maxhp * float(S2["cura"]) + float(S2["escala_cura"]) * float(sim.BAL["brom"]["forca"])
		if not is_equal_approx(cura, esperado_cura):
			problemas.append("Skills: cura brom.%s %.2f, esperado %.2f" % [tecla, cura, esperado_cura])
	sim.P = salvo_p
	sim.mode = salvo_mode
	print("   skills fórmulas: ok = %s" % str(problemas.is_empty()))
	return problemas
