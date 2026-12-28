extends "res://ferramentas/print_gravion.gd"
# Fotos do Anthares numa luta montada. Para a arena do duelo usar PROVA_RAIZ=1: grava a tela inteira, com a interface.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/print_anthares.gd -- <pasta> anthares basico,q,e,shift,ult,fora n=5 recorte=0.75


func _montar_olho() -> void:
	await super()
	root.disable_3d = OS.get_environment("PROVA_RAIZ") != "1"


# anda no tempo sem tirar foto. Sem desenhar até os últimos quadros: só vale com --fixed-fps e sem partículas de GPU.
func _pular(seg: float) -> void:
	var total := int(seg * FPS)
	for i in total:
		RenderingServer.render_loop_enabled = i >= total - 5
		await process_frame
		_segurar()
	sim.sfx.registro.clear()
	sim.fx.skills.registro.clear()


func _cena(pasta: String, nome: String) -> void:
	var dir := pasta.path_join(nome)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in range(1, sim.P.size()):
		var o = sim.P[i]
		o.x = m.x + LUGARES[i - 1].x
		o.y = m.y + LUGARES[i - 1].y
		o.hp = o.maxhp
	m.ult = 100.0
	var log := {"n": 0, "sons": [], "camadas": []}
	relogio = 0.0
	sim.sfx.registro = []
	sim.fx.skills.registro = []
	var alvo = sim.P[2]
	sim.mira3d = func() -> Vector2: return Vector2(alvo.x, alvo.y)
	await _gravar(dir, log, 0.3)
	match nome:
		"basico":
			alvo.x = m.x + 62.0
			alvo.y = m.y + 14.0
			Input.action_press(CTRL.A("ataque"))
			await _gravar(dir, log, 3.2)
			Input.action_release(CTRL.A("ataque"))
		"q":
			await _tecla("q")
			await _gravar(dir, log, 1.1)
		"e":
			alvo.x = m.x + 80.0
			await _tecla("e")
			await _gravar(dir, log, 0.24)
			sim.mira3d = func() -> Vector2: return Vector2(m.x - 150.0, m.y + 60.0)
			await _gravar(dir, log, 0.9)
		"shift":
			_andar(1, 0)
			await _tecla("dash")
			await _pular(0.9)
			await _gravar(dir, log, 0.07)
			_andar(0, 1)
			await _pular(0.8)
			await _gravar(dir, log, 0.07)
			_andar(-1, 0)
			for espera in [0.7, 0.9, 0.5]:   # inteiro, esfriando e quase apagado
				await _pular(espera)
				await _gravar(dir, log, 0.07)
				_andar(0, 0)
		"ult":
			await _tecla("r")
			for espera in [0.2, 0.3, 0.7, 0.6, 4.7, 0.6, 0.3]:   # aviso, chegada, arena aberta, meio, fim, golpe e volta
				await _pular(espera)
				await _gravar(dir, log, 0.07)
		"fora":   # dois outros em duelo, visto de quem está de fora
			sim.SK["anthares"].comecar_duelo(sim, sim.P[3], sim.P[4])
			await _pular(1.0)
			await _gravar(dir, log, 0.2)
	print("vida %d/%d duelo %s" % [m.hp, m.maxhp, m.duelo_com])
