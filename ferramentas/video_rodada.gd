extends SceneTree
# VÍDEO DE UMA RODADA INTEIRA no mapa base 3D (todos contra todos, 8 bots; o jogador também é bot),
# do draft até sobrar 1, com a zona fechando. Para o Christopher e o conselho verem a rodada.
#
# Rode com o Movie Maker do Godot (grava cada quadro com passo de tempo FIXO):
#   godot --path . --write-movie rodada.avi --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/video_rodada.gd
# Sem placa de vídeo (servidor, nuvem): xvfb-run -s "-screen 0 1280x720x24" na frente, com
#   --rendering-driver opengl3 (render por software, lento mas o vídeo sai em velocidade normal).
#
# IMPORTANTE: o Movie Maker anda o jogo 1/30 s por quadro gravado, por mais que o render demore.
# O vídeo mostra a rodada em tempo real, mas NÃO prova FPS. FPS se mede jogando na máquina real.
#
# Opções depois de --:  --max-s=110 (draft, round de até 90 s e banner)  --heroi=war  --controlado-90 (segura todos vivos até 88 s para evidência do limite)  --comecar-em=70 (pula para um tempo do round)

var cena
var quadros := 0
var max_s := 110.0
var fim_t := -1.0
var controlado_90 := false
var comecar_em := 0.0
var comeco_aplicado := false


func _initialize() -> void:
	var cls := "war"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--max-s="): max_s = float(a.substr(8))
		elif a.begins_with("--heroi="): cls = a.substr(8)
		elif a == "--controlado-90": controlado_90 = true
		elif a.begins_with("--comecar-em="): comecar_em = float(a.substr(13))
	Engine.set_meta("arena3d_partida", {"acc_name": "Video", "f_name": "Video", "my_cls": cls,
		"diff": 1, "ffa_n": 8})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _apertar(tecla: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = true
	root.push_input(ev)
	var solta := ev.duplicate()
	solta.pressed = false
	root.push_input(solta)


func _process(dt: float) -> bool:
	quadros += 1
	var sim = cena.sim
	if sim == null:
		return false
	# o jogador vira bot (a rodada joga sozinha) e o draft escolhe a 1ª carta
	if sim.P.size() > 0 and not sim.P[0].bot:
		sim.P[0].bot = true
		sim.auto_play = true
	if sim.card_open and quadros % 20 == 0:
		_apertar(KEY_1)
	if comecar_em > 0.0 and not comeco_aplicado and sim.state == "play" and not sim.card_open and sim.rodada_t < 1.0:
		comeco_aplicado = true
		sim.rodada_t = comecar_em
		sim.zone_manager.tempo = comecar_em
		sim.zone_manager.raio_atual_px = sim.zone_manager.raio_em(comecar_em)
		sim._sincronizar_zona_legado()
		print("video: começo controlado em %.1f s de round" % comecar_em)
	# Evidência controlada do limite: ninguém cai antes de 88 s, para vários
	# sobreviventes chegarem ao fechamento final. Não é vídeo de balanceamento.
	if controlado_90 and sim.state == "play" and sim.rodada_t < 88.0:
		for m in sim.P:
			if m.hp > 0.0:
				m.hp = maxf(m.hp, m.maxhp * 0.8)
	# rodada acabou: grava mais 3 s (banner do vencedor) e sai
	if fim_t < 0.0 and sim.state == "play" and sim.round_end_t >= 0.0 and sim.rodada_t > 1.0:
		fim_t = quadros * dt
		print("video: rodada acabou em %.1f s de jogo, zona em %.0f%%, vivos %d" % [
			sim.rodada_t, sim.zone_k * 100.0, sim.ffa_alive().size()])
	if fim_t >= 0.0 and quadros * dt > fim_t + 3.0:
		return true
	if quadros * dt > max_s:
		print("video: cortado em %.0f s sem fim de rodada" % max_s)
		return true
	return false
