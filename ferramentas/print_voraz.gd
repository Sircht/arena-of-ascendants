extends "res://ferramentas/prova_efeitos.gd"
# Fotos do Voraz (em teste) numa luta montada: um aliado ferido, três inimigos em volta. Tudo pelo caminho do teclado.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/print_voraz.gd -- <pasta> voraz drenar,ult n=5 recorte=0.75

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
		"drenar":
			Input.action_press(CTRL.A("q"))
			sim.play_press("q", true, false)
			await _gravar(dir, log, 1.6)
			await _tecla("dash")
			await _gravar(dir, log, 0.6)
			var mira: Callable = sim.mira3d
			sim.mira3d = func() -> Vector2: return Vector2(sim.P[1].x, sim.P[1].y)
			await _gravar(dir, log, 0.1)
			await _tecla("e")
			await _gravar(dir, log, 0.6)
			sim.mira3d = mira
			Input.action_release(CTRL.A("q"))
			sim.play_press("q", false, false)
			await _gravar(dir, log, 0.5)
		"reserva":   # vida cheia: o dreno enche a segunda barra (com PROVA_RAIZ=1 a foto é da interface)
			m.hp = m.maxhp
			Input.action_press(CTRL.A("q"))
			sim.play_press("q", true, false)
			await _gravar(dir, log, 2.4)
			Input.action_release(CTRL.A("q"))
			await _tecla("r")
			await _gravar(dir, log, 1.0)
		"ult":
			await _tecla("r")
			await _gravar(dir, log, 2.5)
			await _tecla("r")
			await _gravar(dir, log, 0.8)
	print("vida %d/%d reserva %d aliado %d" % [m.hp, m.maxhp, float(m.chg_t.get("vz_res", 0.0)), sim.P[1].hp])
