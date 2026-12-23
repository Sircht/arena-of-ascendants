extends "res://ferramentas/prova_efeitos.gd"
# Prova do Valeron na partida, em cima da prova comum (ferramentas/prova_efeitos.gd): mesmas opções e
# mesmo vídeo com áudio, mais as cenas que só ele tem ou que a comum não grava.
# Uso: xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 \
#        -s res://ferramentas/prova_valeron_partida.gd -- <pasta> war <cenas> [dojo | n=60] [recorte=0.42]
#   cenas a mais: guarda (segura e bloqueia um golpe), parry, dano, stun, morte
#   sessenta = os 60 perto dele, brigando de verdade, e ele usa tudo (use com n=60 recorte=1)
#   skin=alpha veste a skin pelo caminho do jogo (item equipado); mira=180 mostra as costas;
#   poses grava os ossos de cada foto em poses.json, para ferramentas/valeron/medir_alpha.py <pasta>
#   depois: python3 ferramentas/montar_prova_efeitos.py <pasta>


var _base0 := Vector2.INF


# a câmera da prova vai junto quando ele sai do lugar (investida, salto, corrida)
func _preparar() -> void:
	if _base0 == Vector2.INF:
		_base0 = base
		if op.has("skin"):   # perfil só na memória: nada é salvo
			if not (sim.prof is Dictionary):
				sim.prof = {}
			sim.prof["equip"] = sim.prof.get("equip", {})
			sim.prof["equip"]["skin_war"] = "skin_valeron_" + str(op["skin"])
		if op.has("mira"):
			sim.mira3d = func() -> Vector2: return Vector2(m.x, m.y) + Vector2(110.0, 60.0).rotated(deg_to_rad(float(op["mira"])))
	base = _base0
	_segue = false
	await super()


var _segue := false
var _poses: Array = []
var _nome := ""


func _foto() -> void:
	if op.has("poses") and _nome != "":
		_guardar_pose()
	if _segue:
		base = base.lerp(Vector2(m.x, m.y), 0.6)
	super()


func _guardar_pose() -> void:
	var lista := func(t: Transform3D) -> Array:
		var b := t.basis
		return [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z]
	var ossos := func(e: Skeleton3D) -> Dictionary:
		var d := {}
		for b in range(e.get_bone_count()):
			d[e.get_bone_name(b)] = lista.call(e.get_bone_global_pose(b))
		return d
	for v in cena.find_children("*", "Node3D", true, false):
		if v.get("cls") == "war" and v.get("_pecas_atlas") != null and v._pecas_atlas._anexo.visible:
			_poses.append({"cena": _nome, "estado": v.estado, "corpo": ossos.call(v.esqueleto),
				"asas": ossos.call(v._pecas_atlas._esq), "halo": lista.call(v._pecas_atlas._halo.transform)})
			return


func _cena(pasta: String, nome: String) -> void:
	_nome = nome
	await _cena_de(pasta, nome)
	_nome = ""
	if op.has("poses"):
		var f := FileAccess.open(pasta.path_join("poses.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(_poses))


func _golpe_do_alvo() -> void:
	m.f = atan2(outro.y - m.y, outro.x - m.x)
	sim.dmg(m, 90.0, outro, {"src": "b"})


func _segurar() -> void:
	super()
	if op.has("n"):
		for o in sim.P:   # todos de pé até o fim: a prova é a tela cheia, não quem ganha
			if o.hp > 0.0:
				o.hp = o.maxhp


func _cena_de(pasta: String, nome: String) -> void:
	_segue = nome in ["r", "shift", "corrida", "giro"]
	if not nome in ["guarda", "parry", "dano", "stun", "morte", "sessenta"]:
		await super._cena(pasta, nome)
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
