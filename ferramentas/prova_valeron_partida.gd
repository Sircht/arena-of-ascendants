extends "res://ferramentas/prova_efeitos.gd"
# Prova do Valeron na partida, em cima da prova comum (ferramentas/prova_efeitos.gd): mesmas opções e
# mesmo vídeo com áudio, mais as cenas que só ele tem ou que a comum não grava.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/prova_valeron_partida.gd -- <pasta> war <cenas> [dojo | n=60] [recorte=0.42]
#   cenas a mais: guarda (segura e bloqueia um golpe), parry, dano, stun, morte
#   sessenta = os 60 perto dele, brigando de verdade, e ele usa tudo (use com n=60 recorte=1)
#   depois: python3 ferramentas/montar_prova_efeitos.py <pasta>


var _base0 := Vector2.INF


# a câmera da prova vai junto quando ele sai do lugar (investida, salto, corrida)
func _preparar() -> void:
	if _base0 == Vector2.INF:
		_base0 = base
	base = _base0
	_segue = false
	await super()


var _segue := false
func _foto() -> void:
	if _segue:
		base = base.lerp(Vector2(m.x, m.y), 0.35)
	super()


func _golpe_do_alvo() -> void:
	m.f = atan2(outro.y - m.y, outro.x - m.x)
	sim.dmg(m, 90.0, outro, {"src": "b"})


func _segurar() -> void:
	super()
	if op.has("n"):
		for o in sim.P:   # todos de pé até o fim: a prova é a tela cheia, não quem ganha
			if o.hp > 0.0:
				o.hp = o.maxhp


func _cena(pasta: String, nome: String) -> void:
	_segue = nome in ["r", "shift", "corrida", "giro"]
	if not nome in ["guarda", "parry", "dano", "stun", "morte", "sessenta"]:
		await super(pasta, nome)
		return
	var dir := pasta.path_join(nome)
	DirAccess.make_dir_recursive_absolute(dir)
	var log := {"nome": nome, "fps": FPS / 2.0, "sons": [], "camadas": [], "n": 0, "inicio": 0.3}
	relogio = 0.0
	sim.sfx.registro = []
	sim.fx.skills.registro = []
	await _gravar(dir, log, 0.3)
	match nome:
		"guarda", "parry":
			sim.play_press("e", true, false)
			Input.action_press(CTRL.A("e"))
			await _gravar(dir, log, 0.17 if nome == "parry" else 0.8)
			_golpe_do_alvo()
			await _gravar(dir, log, 0.7)
			if nome == "guarda":
				_golpe_do_alvo()
				await _gravar(dir, log, 0.5)
			Input.action_release(CTRL.A("e"))
			sim.play_press("e", false, false)
			await _gravar(dir, log, 0.7)
		"dano":
			_golpe_do_alvo()
			await _gravar(dir, log, 0.9)
		"stun":
			m.stun = 1.6
			await _gravar(dir, log, 2.0)
		"morte":
			m.hp = 1.0
			sim.dmg(m, 9000.0, outro)
			await _gravar(dir, log, 2.2)
		"sessenta":
			for j in range(1, sim.P.size()):
				var o = sim.P[j]
				o.bot = true
				o.x = m.x + cos(j * 2.4) * (70.0 + j * 6.0)
				o.y = m.y + sin(j * 2.4) * (70.0 + j * 6.0)
			for id in ["b", "q", "e", "r", "dash", "b"]:
				for k in m.cd:
					m.cd[k] = 0.0
				m.ult = 100.0
				m.stun = 0.0
				if id == "b":
					Input.action_press(CTRL.A("ataque"))
					await _gravar(dir, log, 1.2)
					Input.action_release(CTRL.A("ataque"))
				elif id == "e":
					sim.play_press("e", true, false)
					Input.action_press(CTRL.A("e"))
					await _gravar(dir, log, 0.9)
					Input.action_release(CTRL.A("e"))
					sim.play_press("e", false, false)
				else:
					await _tecla(id)
					await _gravar(dir, log, 1.5 if id == "r" else 1.1)
			print("prova: vivos ", sim.P.filter(func(o): return o.hp > 0.0).size(), " de ", sim.P.size())
	log["descartadas"] = cena.vfx_camadas.descartadas
	var f := FileAccess.open(dir.path_join("registro.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(log, " "))
	sim.sfx.registro = null
	sim.fx.skills.registro = null
