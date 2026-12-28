extends "res://ferramentas/prova_efeitos.gd"
# Fotos do Tekton numa luta montada: três inimigos em volta. Tudo pelo caminho do teclado.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/print_tekton.gd -- <pasta> tekton basico,skills,ult n=5 recorte=0.75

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
		"basico":   # tiro reto e, com um obelisco de pé, tiro que dobra
			sim.SK["tekton"]._por(sim, m, Vector2(m.x + 120.0, m.y - 40.0), -2.0)
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 180.0, m.y - 60.0)
			Input.action_press(CTRL.A("ataque"))
			await _gravar(dir, log, 1.8)
			Input.action_release(CTRL.A("ataque"))
		"skills":
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 60.0, m.y + 110.0)
			await _tecla("q")
			await _gravar(dir, log, 0.5)
			m.cd["q"] = 0.0
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 150.0, m.y - 10.0)
			await _tecla("q")
			await _gravar(dir, log, 0.9)
			await _tecla("e")
			await _gravar(dir, log, 1.0)
			await _tecla("dash")
			await _gravar(dir, log, 0.7)
		"ult":
			sim.mira3d = func() -> Vector2: return Vector2(sim.P[2].x, sim.P[2].y + 20.0)
			await _tecla("r")
			await _gravar(dir, log, 4.6)
	print("vida %d/%d aliado %d" % [m.hp, m.maxhp, sim.P[1].hp])
