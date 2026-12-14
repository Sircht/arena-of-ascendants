extends SceneTree
# Mede o custo da ambiência da Arena (arena3d/ambiente_arena.gd) numa partida de 8 bots.
# Uso: godot --path . --resolution 1600x900 -s res://ferramentas/medir_fps_ambiente.gd
# Alterna ligado/desligado em blocos de 120 quadros (mesma cena, mesma partida) e imprime a média
# do tempo de quadro de cada modo. Rode com tela de verdade (ou xvfb); headless não desenha.

var cena
var frames := 0
var t0 := 0
var somas := {"ligado": 0.0, "desligado": 0.0}
var contas := {"ligado": 0, "desligado": 0}


func _initialize() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.set_meta("arena3d_partida", {"acc_name": "Teste", "f_name": "Teste", "my_cls": "war",
		"diff": 1, "ffa_n": 8, "ffa_duplas": false})
	cena = load("res://arena3d/jogo_base.tscn").instantiate()
	root.add_child(cena)


func _process(_dt: float) -> bool:
	frames += 1
	var agora := Time.get_ticks_usec()
	if frames > 90:   # deixa a partida começar e os shaders compilarem
		var bloco := int((frames - 90) / 120)
		var modo := "ligado" if bloco % 2 == 0 else "desligado"
		if (frames - 90) % 120 == 0:
			cena.ambiente.ligado = modo == "ligado"
			cena.ambiente.aplicar()
		elif (frames - 90) % 120 > 10:   # descarta os primeiros quadros depois da troca
			somas[modo] += (agora - t0) / 1000.0
			contas[modo] += 1
	t0 = agora
	if frames >= 90 + 120 * 6:
		for m in ["desligado", "ligado"]:
			var ms: float = somas[m] / maxf(1.0, contas[m])
			print("ambiência %s: %.2f ms por quadro (%.1f FPS) em %d quadros" % [m, ms, 1000.0 / ms, contas[m]])
		var d: float = somas["ligado"] / maxf(1.0, contas["ligado"]) - somas["desligado"] / maxf(1.0, contas["desligado"])
		print("custo da ambiência: %+.2f ms por quadro" % d)
		return true
	return false
