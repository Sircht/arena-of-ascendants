extends "res://ferramentas/prova_efeitos.gd"
# Fotos do Sirius e do Raijin numa luta montada: três inimigos em volta. Tudo pelo caminho do teclado.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/print_sirius.gd -- <pasta> sirius humano,lobo,ult n=5 recorte=0.75 skin=<id em data/skins_sirius.json>

const LUGARES := [Vector2(-70, 55), Vector2(95, 25), Vector2(120, 75), Vector2(60, 95)]


func _segurar() -> void:
	super()
	sim.adm["freeze"] = true   # os bots ficam parados
	sim.P[0].skin_eq = str(op.get("skin", ""))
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
	m.sirius_energia = 100.0
	match nome:
		"humano":
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 150.0, m.y + 40.0)
			Input.action_press(CTRL.A("ataque"))
			await _gravar(dir, log, 0.5)
			Input.action_release(CTRL.A("ataque"))
			sim.play_press("q", true, false)
			await _gravar(dir, log, 1.2)
			sim.play_press("q", false, false)
			await _gravar(dir, log, 0.5)
			await _tecla("e")
			await _gravar(dir, log, 1.2)
			await _tecla("dash")
			await _gravar(dir, log, 0.5)
		"lobo", "ult":
			sim.mira3d = func() -> Vector2: return Vector2(m.x + 150.0, m.y + 40.0)
			if not sim.SK["sirius"].lobo(m):
				sim.SK["sirius"].tecla(m, "f")
				sim.queue_press(m, "f")
			await _gravar(dir, log, 0.7)
			m.sirius_energia = 100.0
			if nome == "ult":
				m.ult = 100.0
				await _tecla("r")
				await _gravar(dir, log, 3.0)
			else:
				Input.action_press(CTRL.A("ataque"))
				await _gravar(dir, log, 0.5)
				Input.action_release(CTRL.A("ataque"))
				await _tecla("q")
				await _gravar(dir, log, 0.9)
				await _tecla("e")
				await _gravar(dir, log, 0.8)
				await _tecla("dash")
				await _gravar(dir, log, 1.0)
	print("vida %d/%d aliado %d" % [m.hp, m.maxhp, sim.P[1].hp])
