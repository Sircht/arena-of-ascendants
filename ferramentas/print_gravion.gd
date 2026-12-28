extends "res://ferramentas/prova_efeitos.gd"
# Fotos do Gravion numa luta montada: três inimigos em volta. Tudo pelo caminho do teclado.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/print_gravion.gd -- <pasta> gravion basico,skills,ult n=5 recorte=0.75

const LUGARES := [Vector2(-70, 55), Vector2(95, 25), Vector2(120, 75), Vector2(60, 95)]


func _segurar() -> void:
	super()
	sim.adm["freeze"] = true   # os bots ficam parados
	for i in range(1, sim.P.size()):
		var o = sim.P[i]
		o.bot = false
		o.mx = 0.0
		o.my = 0.0
		o.fire = false
		o.team = 0 if i == 1 else 1
		o.hp = maxf(o.hp, o.maxhp * 0.35)


func _cena(pasta: String, nome: String) -> void:
	var dir := pasta.path_join(nome)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in range(1, sim.P.size()):
		var o = sim.P[i]
		o.x = m.x + LUGARES[i - 1].x
		o.y = m.y + LUGARES[i - 1].y
		o.hp = o.maxhp * (0.4 if i == 1 else 1.0)
	m.hp = m.maxhp * 0.45
	m.ult = 100.0
	var log := {"n": 0, "sons": [], "camadas": []}
	relogio = 0.0
	sim.sfx.registro = []
	sim.fx.skills.registro = []
	await _gravar(dir, log, 0.3)
	match nome:
		"basico":
			sim.P[2].x = m.x + 110.0
			sim.P[2].y = m.y + 20.0
			sim.mira3d = func() -> Vector2: return Vector2(sim.P[2].x, sim.P[2].y)
			Input.action_press(CTRL.A("ataque"))
			await _gravar(dir, log, 1.6)
			Input.action_release(CTRL.A("ataque"))
			await _tecla("e")
			await _gravar(dir, log, 0.8)
		"skills":
			for i in 3:
				sim.SK["gravion"].cravar(sim, m, m.x + 60.0 + 60.0 * i, m.y + 90.0 - 35.0 * i, 0.4)
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 180.0, m.y - 40.0)
			await _tecla("q")
			await _gravar(dir, log, 0.25)
			sim.mira3d = func() -> Vector2: return Vector2(sim.P[3].x, sim.P[3].y)
			await _tecla("q")
			await _gravar(dir, log, 0.7)
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 180.0, m.y + 20.0)
			await _gravar(dir, log, 0.1)
			await _tecla("dash")
			await _gravar(dir, log, 0.8)
		"voo":   # Shift sem lâmina: ela voa, crava e puxa
			m.gravion_laminas = []
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 180.0, m.y + 60.0)
			await _tecla("dash")
			await _gravar(dir, log, 0.7)
		"ult":
			sim.mira3d = func() -> Vector2: return Vector2(sim.P[2].x, sim.P[2].y + 20.0)
			await _tecla("r")
			await _gravar(dir, log, 2.6)
	print("vida %d/%d aliado %d" % [m.hp, m.maxhp, sim.P[1].hp])
