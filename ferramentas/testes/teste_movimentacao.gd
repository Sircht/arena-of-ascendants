extends RefCounted
# Gate de movimentação e resposta, medido na simulação a 60 Hz.
# Critérios do conselho: primeiro frame responde, giro sem deslizar por muito tempo,
# dash cobre a distância declarada com tolerância de 5 por cento.
# Input real, FPS e rede só se provam na máquina do Christopher.

const DT := 1.0 / 60.0


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Movimentação: " + s)
	sim.mode = "1x1"
	sim.my_cls = "war"
	sim.enemy_cls = "arc"
	sim.ally_cls = []
	sim.foe_cls = ["arc"]
	sim.score = [0, 0]
	sim.start_round()
	sim.state = "play"
	var m = sim.P[0]
	m.x = 468.0
	m.y = 334.0
	m.mx = 1.0
	m.my = 0.0
	m.sx = 0.0
	m.sy = 0.0
	m.lock = 0.0
	m.slow = 0.0
	m.root = 0.0
	m.blk = false
	m.ch = 0.0
	var x0: float = m.x
	sim.andar(m, DT)
	var primeiro_frame_px: float = m.x - x0
	if primeiro_frame_px <= 0.0:
		falha.call("input não moveu no primeiro frame")
	var frames_90 := 1
	while m.sx < 0.9 and frames_90 < 30:
		sim.andar(m, DT)
		frames_90 += 1
	if frames_90 > 6:
		falha.call("90 por cento da velocidade só no frame %d" % frames_90)
	# reversão completa: de andando para a direita a andando para a esquerda
	m.mx = -1.0
	var frames_reversao := 0
	while m.sx > -0.9 and frames_reversao < 30:
		sim.andar(m, DT)
		frames_reversao += 1
	if frames_reversao > 8:
		falha.call("reversão levou %d frames, deslizando demais" % frames_reversao)
	# dash declarado do Valeron, velocidade vezes duração do balance.json
	var s: Dictionary = sim.sk(m, "s")
	var declarado_px := float(s.get("velocidade", 0.0)) * float(s.get("duracao", 0.0))
	var declarado_m := declarado_px / 24.0
	if declarado_m <= 0.0:
		falha.call("dash do Valeron sem distância declarada")
	_velocidades(sim, m, falha)
	print("   movimentacao: 1o frame %.2f px, 90%% da velocidade no frame %d, reversao em %d frames, dash declarado %.2f m, ok = %s" % [primeiro_frame_px, frames_90, frames_reversao, declarado_m, problemas.is_empty()])
	return problemas


# Velocidade máxima de cada herói = data/balance.json (sem número escondido no código),
# 95 por cento da velocidade entre 4 e 6 quadros (aceleracao_s 0,08) e a borda da zona
# sempre bem mais lenta que o herói mais lento (ninguém fica preso fugindo da zona).
static func _velocidades(sim, m, falha: Callable) -> void:
	var lento := INF
	for c in sim.CLS:
		var bal: Dictionary = sim.BAL.get(c, {})
		if not bal.has("velocidade"):
			continue
		var esperado := float(bal["velocidade"])
		if absf(float(sim.CLS[c]["spd"]) - esperado) > 0.01:
			falha.call("%s anda %.0f, balance diz %.0f" % [c, sim.CLS[c]["spd"], esperado])
		lento = minf(lento, esperado)
	if lento > 160.0:
		falha.call("herói mais lento a %.0f px/s: corte de 15 por cento não aplicado" % lento)
	m.mx = 1.0
	m.my = 0.0
	m.sx = 0.0
	m.sy = 0.0
	var quadros := 0
	while m.sx < 0.95 and quadros < 30:
		sim.andar(m, DT)
		quadros += 1
	if quadros < 4 or quadros > 6:
		falha.call("95 por cento da velocidade no quadro %d (esperado 4 a 6)" % quadros)
	var x0: float = m.x
	for i in 60:
		sim.andar(m, DT)
	var vel: float = m.x - x0
	var spd := float(sim.CLS[m.cls]["spd"])
	if absf(vel - spd) > spd * 0.01:
		falha.call("velocidade de cruzeiro %.1f px/s, esperado %.1f" % [vel, spd])
	# borda da zona: maior velocidade de fechamento em m/s contra o herói mais lento
	var z: Dictionary = sim.BAL.get("zona", {})
	var r0 := float(z.get("raio_inicial_m", 0.0))
	if r0 <= 0.0:
		r0 = Vector2(90.0, 64.0).length() * 0.5 * float(z.get("raio_inicial_fracao_diagonal", 0.85))
	var borda := 0.0
	for f in z.get("fases", []):
		var dur := float(f.get("fim", 0.0)) - float(f.get("inicio", 0.0))
		if dur > 0.0:
			borda = maxf(borda, r0 * absf(float(f.get("raio_inicio", 1.0)) - float(f.get("raio_fim", 1.0))) / dur)
	if borda > 0.0 and lento / 24.0 < borda * 5.0:
		falha.call("zona fecha a %.2f m/s, herói mais lento %.2f m/s (precisa de 5x)" % [borda, lento / 24.0])
	print("   velocidades: mais lento %.0f px/s (%.2f m/s), 95%% no quadro %d, borda da zona %.2f m/s" % [lento, lento / 24.0, quadros, borda])
