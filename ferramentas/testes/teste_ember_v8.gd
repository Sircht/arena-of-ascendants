extends RefCounted
# Exercita a fila e o renderizador reais sem carregar o mapa da partida.
static func rodar(sim) -> Array:
	var erros := []
	var arena = load("res://arena3d/jogo_base.gd").new()
	var camada = load("res://arena3d/vfx_camadas_3d.gd").new()
	var anterior = sim.P
	var efeitos = sim.fx
	var dt = sim.DT
	var m = sim.make_fighter("vorana", sim.CENTER.x, false)
	m.y = sim.CENTER.y
	m.team = 0
	m.mods = {}
	sim.P = [m]
	sim.DT = 1.0 / 60.0
	sim.fx = sim.FX.new()
	sim.fx.render3d = true
	arena.sim = sim
	arena.corpos = [Node3D.new()]
	sim.add_child(camada)
	for aliado in [true, false]:
		var tex = sim.proj_visual.textura("vorana", aliado)
		if tex == null or tex.get_size() != Vector2(1024, 72):
			erros.append("Ember: atlas inválido")
	for chave in ["vorana/r", "vorana/r_fim"]:
		sim.fx.skills.disparar(chave, m, {"x":m.x, "y":m.y, "impacto":0.0, "raio_px":96})
		var desenhou := false
		for i in 50:
			sim.fx.skills.passo(sim, sim.DT)
			camada.atualizar(arena, sim.DT)
			for e in camada._vivos:
				if e.tipo == "cena" and e.chave == chave:
					var no = e.no
					if no.final and chave == "vorana/r_fim":
						desenhou = desenhou or (no.fogo.visible and no.total > 0)
					elif not no.final and chave == "vorana/r":
						desenhou = desenhou or (no.fogo.visible and no.shots.visible_instance_count > 0)
		if not desenhou or camada.vivos() != 0:
			erros.append("Ember: emissão ou limpeza incorreta em " + chave)
	camada.free()
	arena.corpos[0].free()
	arena.free()
	sim.P = anterior
	sim.fx = efeitos
	sim.DT = dt
	return erros
