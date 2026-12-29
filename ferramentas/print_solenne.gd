extends "res://ferramentas/print_gravion.gd"
# Fotos da Solenne numa luta montada: um aliado e três inimigos em volta. Tudo pelo caminho do teclado.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/print_solenne.gd -- <pasta> solenne basico,q,e,shift,ult,inimiga n=5 recorte=0.75

const PONTOS := [Vector2(70, 22), Vector2(135, 40), Vector2(120, 78), Vector2(150, -30)]


func _cena(pasta: String, nome: String) -> void:
	var dir := pasta.path_join(nome)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in range(1, sim.P.size()):
		var o = sim.P[i]
		o.x = m.x + PONTOS[i - 1].x
		o.y = m.y + PONTOS[i - 1].y
		o.hp = o.maxhp * (0.6 if i == 1 else 1.0)
	m.hp = m.maxhp * 0.45
	m.ult = 100.0
	m.skin_eq = str(op.get("skin", ""))   # skin=fenix veste a skin
	var log := {"n": 0, "sons": [], "camadas": []}
	relogio = 0.0
	sim.sfx.registro = []
	sim.fx.skills.registro = []
	var alvo = sim.P[2]
	sim.mira3d = func() -> Vector2: return Vector2(alvo.x, alvo.y)
	await _gravar(dir, log, 0.3)
	match nome:
		"basico":
			Input.action_press(CTRL.A("ataque"))
			await _gravar(dir, log, 1.7)
			Input.action_release(CTRL.A("ataque"))
		"q":
			await _tecla("q")
			await _gravar(dir, log, 0.8)
		"e":
			await _tecla("e")
			await _gravar(dir, log, 1.5)
		"shift":
			await _tecla("dash")
			await _gravar(dir, log, 0.7)
		"morte":
			sim.dmg(m, 99999.0, alvo, {"src": "b"})
			await _gravar(dir, log, 2.1)
		"ult":
			await _tecla("r")
			await _gravar(dir, log, 1.7)
		"ult_inimiga":   # o cone do Nascer do Sol visto por quem vai levar
			var ini = sim.P[3]
			ini.cls = "solenne"
			ini.skin_eq = m.skin_eq
			ini.f = PI
			for i in 27:
				ini.chg_t["sl_r"] = 0.9 - i / 30.0
				await _gravar(dir, log, 1.0 / 30.0)
			ini.chg_t["sl_r"] = 0.0
			await _gravar(dir, log, 0.6)
		"inimiga":   # a luz de uma Solenne do outro time
			for o in [sim.P[3]]:
				o.cls = "solenne"
				o.chg_t["sl_x"] = m.x + 40.0
				o.chg_t["sl_y"] = m.y + 30.0
				o.chg_t["sl_luz"] = 4.0
			await _gravar(dir, log, 0.6)
	print("vida %d/%d aliado %d" % [m.hp, m.maxhp, sim.P[1].hp])
