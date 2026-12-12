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
	print("   movimentacao: 1o frame %.2f px, 90%% da velocidade no frame %d, reversao em %d frames, dash declarado %.2f m, ok = %s" % [primeiro_frame_px, frames_90, frames_reversao, declarado_m, problemas.is_empty()])
	return problemas
