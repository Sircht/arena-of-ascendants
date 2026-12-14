extends RefCounted
# Movimento do herói (main.gd andar e mover_pela_mira) e alcance a distância (data/balance.json).
# Compara os dois jeitos de andar testados em 14/12/2026:
#   A) estilo arena de cima (WASD nos eixos da tela, mira no mouse): o padrão.
#   B) "W anda para o mouse" (geral.mover_pela_mira): W/S frente e trás da mira, A/D de lado.
# Cada número sai numa linha "MOVIMENTO ..." para o relatório. Devolve a lista de problemas.

const DT := 1.0 / 60.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Movimento: " + s)
	var m = sim.make_fighter("war", sim.CENTER.x, false)
	var sp: float = sim.CLS["war"]["spd"]

	# 1) resposta: tempo até 90 por cento da velocidade e distância até parar
	m.sx = 0.0
	m.sy = 0.0
	m.mx = 1.0
	m.my = 0.0
	var t := 0.0
	while m.sx < 0.9 and t < 1.0:
		var x0: float = m.x
		sim.andar(m, DT)
		t += DT
		if m.x < x0:
			falha.call("andou para trás ao acelerar")
	m.mx = 0.0
	var x_para: float = m.x
	var t2 := 0.0
	while absf(m.sx) > 0.001 and t2 < 1.0:
		sim.andar(m, DT)
		t2 += DT
	var desliza: float = m.x - x_para
	print("MOVIMENTO resposta: 90%% da velocidade em %.0f ms; para em %.0f ms deslizando %.1f px (%.2f m)" % [t * 1000.0, t2 * 1000.0, desliza, desliza / 24.0])
	if t > 0.09:
		falha.call("demora %.0f ms para chegar a 90%% da velocidade (máximo 90 ms)" % (t * 1000.0))
	if desliza > 8.0:
		falha.call("desliza %.1f px depois de soltar (máximo 8)" % desliza)

	# 2) correr segurando W e virar a mira para trás por 0,3 s para atirar em quem persegue
	var res := {}
	for esquema in ["tela", "mouse"]:
		var f = sim.make_fighter("war", sim.CENTER.x, false)
		f.sx = 0.0
		f.sy = -1.0
		var y0: float = f.y
		var desvio := 0.0
		for i in range(60):
			var mira := Vector2(0, -200) if (i < 20 or i >= 38) else Vector2(0, 200)   # mira para trás de 0,33 a 0,63 s
			var w := Vector2(0, -1)
			if esquema == "mouse":
				w = sim.mover_pela_mira(w, mira)
			f.mx = w.x
			f.my = w.y
			sim.andar(f, DT)
		desvio = f.y - y0
		res[esquema] = desvio
		print("MOVIMENTO correr com W 1 s e atirar para trás 0,3 s [%s]: andou %.0f px para frente (%.1f m)" % [esquema, -desvio, -desvio / 24.0])
	if float(res["tela"]) > -sp * 0.9:
		falha.call("no padrão, virar a mira não deveria frear quem corre (andou %.0f px)" % -float(res["tela"]))
	if float(res["mouse"]) < float(res["tela"]) + 60.0:
		falha.call("comparação: 'W para o mouse' deveria perder distância ao atirar para trás")

	# 3) mouse em cima do herói não pode girar a direção
	var v1: Vector2 = sim.mover_pela_mira(Vector2(0, -1), Vector2(2, 1))
	if v1 != Vector2(0, -1):
		falha.call("mouse em cima do herói mudou a direção do W: %s" % str(v1))
	var v2: Vector2 = sim.mover_pela_mira(Vector2(1, 0), Vector2(0, -100))
	if v2.distance_to(Vector2(1, 0)) > 0.01:
		falha.call("mirando para cima, D deveria andar para a direita: %s" % str(v2))
	if bool(sim.BAL.get("geral", {}).get("mover_pela_mira", false)):
		falha.call("mover_pela_mira deveria vir desligado (padrão escolhido: estilo arena de cima)")

	# 4) alcance a distância: cabe na visão e fica acima do corpo a corpo
	var visao := float(sim.BAL.get("geral", {}).get("visao_raio", 316.0))
	var corpo := 0.0
	for h in ["war", "brom", "ves"]:
		corpo = maxf(corpo, float(sim.BAL[h]["skills"]["b"].get("raio_final", sim.BAL[h]["skills"]["b"].get("raio", 0.0))))
	for par in [["arc", "b"], ["mag", "b"], ["dk", "b"]]:
		var a := float(sim.BAL[par[0]]["skills"][par[1]].get("alcance", 0.0))
		print("MOVIMENTO alcance básico %s: %.0f px (%.1f m), visão %.0f px, corpo a corpo até %.0f px" % [par[0], a, a / 24.0, visao, corpo])
		if a > visao:
			falha.call("básico de %s (%.0f px) passa da visão (%.0f px)" % [par[0], a, visao])
		if a < corpo * 3.0:
			falha.call("básico de %s (%.0f px) ficou curto demais perto do corpo a corpo" % [par[0], a])
	for par in [["arc", "q"], ["arc", "r"], ["mag", "q"], ["mag", "r"]]:
		var a := float(sim.BAL[par[0]]["skills"][par[1]].get("alcance", 0.0))
		if a > visao * 1.4:
			falha.call("%s %s alcança %.0f px, mais que 1,4x a visão" % [par[0], par[1], a])
	return problemas
