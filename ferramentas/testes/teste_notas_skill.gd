extends RefCounted

const VFX := preload("res://arena3d/vfx_camadas_3d.gd")

class Cena:
	var cam_alvo := Vector3.ZERO
	var sim

	func _mundo(_x: float, _y: float) -> Vector3:
		return Vector3.ZERO


static func _limites(sim, m, erros: Array) -> void:
	var jogo := Cena.new()
	jogo.sim = sim
	var vfx := VFX.new()
	vfx._cena = jogo
	var antes = sim.P
	var eu = sim.Fighter.new()
	eu.hp = 100.0
	eu.team = 1
	sim.P = [eu, m]
	var pedido := {"m": m, "x": 0.0, "y": 0.0, "chave": "war/basico1"}
	var enfeite := {"importancia": "enfeite"}
	if vfx._cabe(enfeite, pedido, false) or vfx._cabe(enfeite, pedido, true):
		erros.append("Enfeite de nota baixa do aliado passou")
	pedido.m = eu
	if not vfx._cabe(enfeite, pedido, true):
		erros.append("Enfeite da própria skill sumiu")
	pedido.m = m
	vfx._vivos.resize(int(VFX.EFEITOS.limite("vivos_max", 220.0)) - 1)
	if vfx._cabe({}, pedido, false):
		erros.append("Camada normal passou com tela cheia")
	for aviso in [{"importancia": "essencial"}, {"importancia": "aviso"}, {"aviso": 1.0}]:
		if not vfx._cabe(aviso, pedido, false):
			erros.append("Aviso ou essencial cortado por nota")
	vfx._vivos.clear()
	vfx.free()
	sim.P = antes


static func rodar(sim) -> Array:
	var erros := []
	var d := VFX.notas
	if d.notas.size() != 18 or d.opacidade.size() != 10:
		erros.append("Esperava 17 heróis, duas formas do Aion e 10 opacidades")
	for cls in sim.SK:
		var formas := ["aion_longe", "aion_perto"] if cls == "aion" else [cls]
		for forma in formas:
			for tecla in ("bqersf" if cls == "aion" else "bqers"):
				var trio: Array = d.notas.get(forma, {}).get(tecla, [])
				if trio.size() != 3 or trio.any(func(n): return n < 1 or n > 10 or n != int(n)):
					erros.append("Notas inválidas em %s/%s" % [forma, tecla])
		var caminho := "res://data/efeitos_skill/%s.json" % cls
		if not FileAccess.file_exists(caminho):
			if cls not in ["arc", "dk", "brom"]:
				erros.append("Falta receita de " + cls)
			continue
		var arquivo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(caminho))
		for nome in arquivo.skills:
			var tecla := str(d.receitas.get(cls, {}).get(nome, ""))
			var forma := str(cls)
			if cls == "aion":
				forma = tecla.get_slice("/", 0)
				if forma == "aion":
					forma = "aion_longe"
				tecla = tecla.get_slice("/", 1)
			if tecla != "p" and not d.notas.get(forma, {}).has(tecla):
				erros.append("Receita sem tecla %s/%s" % [cls, nome])
	var m = sim.Fighter.new()
	m.team = 1
	if VFX.pontos("war/q", m, 1, false) != 4 or VFX.pontos("war/q", m, 0, false) != 9 or VFX.pontos("war/q", m, 1, true) != 7:
		erros.append("Notas não acompanham o time da câmera")
	if VFX.pontos("aion/q_dash", m, 0, false) != 7:
		erros.append("Nota da forma de perto do Aion")
	if VFX.pontos("anthares/passiva", m, 0, false, "r") != 10 or VFX.pontos("atlas/placa", m, 1, false) != 3:
		erros.append("Nota da passiva com e sem origem")
	_limites(sim, m, erros)
	return erros
