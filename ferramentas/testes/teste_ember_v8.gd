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
	var alvo = sim.make_team_fighter("war", 1, 0)
	alvo.y = m.y
	sim.P = [m, alvo]
	sim.DT = 1.0 / 60.0
	sim.fx = sim.FX.new()
	sim.fx.render3d = true
	arena.sim = sim
	arena.corpos = [Node3D.new(), Node3D.new()]
	sim.add_child(camada)
	var largura := float(sim.projeteis_cfg().visual.larguras_px.vorana)
	var inicio: Vector2 = sim.PROJETEIS.escala_rastro_ember(0.0, largura)
	var meio: Vector2 = sim.PROJETEIS.escala_rastro_ember(24.0, largura)
	if inicio.x > 0.25 or meio.x <= inicio.x or meio.x >= 1.0 or sim.PROJETEIS.escala_rastro_ember(largura, largura) != Vector2.ONE:
		erros.append("Ember: rastro deve crescer a partir do dedo")
	for aliado in [true, false]:
		var tex = sim.proj_visual.textura("vorana", aliado)
		if tex == null or tex.get_size() != Vector2(1024, 72):
			erros.append("Ember: atlas inválido")
			continue
		var imagem: Image = tex.get_image()
		for i in 4:
			var centro := 128 * i + 92
			if imagem.get_pixel(centro, 36).a < 0.9 or imagem.get_pixel(centro + 4 * 128, 36).a > 0.55:
				erros.append("Ember: núcleo fora do pivô ou persistindo após o disparo")
				break
			# A 14 px do centro ainda há ponta na direção do tiro, mas só halo nas laterais.
			if imagem.get_pixel(centro + 14, 36).a < 0.85 or imagem.get_pixel(centro, 50).a > 0.55:
				erros.append("Ember: o projétil perdeu o perfil alongado")
				break
	for par in [["tiro_d", "indicador_2.R"], ["tiro_e", "indicador_2.L"]]:
		var preparo: Array = sim.fx.EFEITOS.receita("vorana/" + par[0])["preparo"]
		var visuais := preparo.filter(func(c): return c.tipo != "som")
		if visuais.size() != 1 or visuais[0].get("ancora") != "osso" or visuais[0].get("osso") != par[1] or visuais[0].get("tamanho_m", 1.0) > 0.4:
			erros.append("Ember: faísca fora do indicador ou duplicada em " + par[0])
		# Cada mão acerta de um lado. O clarão fica na face de entrada do alvo.
		var lado := 1.0 if par[0] == "tiro_d" else -1.0
		alvo.x = m.x + lado * 120.0
		sim.fx.skills.acertou("vorana/" + par[0], m, alvo)
		sim.fx.skills.passo(sim, sim.DT)
		camada.atualizar(arena, sim.DT)
		var flashes: Array = camada._vivos.filter(func(e): return e.tipo == "sprite")
		if flashes.size() != 1:
			erros.append("Ember: impacto ausente ou duplicado em " + par[0])
		else:
			var e = flashes[0]
			var mat: ShaderMaterial = e.no.material_override
			var atlas: Texture2D = mat.get_shader_parameter("mascara")
			if atlas == null or atlas.resource_path != "res://assets/vfx/vorana/impacto_m1.png" or mat.get_shader_parameter("grade") != Vector2(4, 3):
				erros.append("Ember: atlas de impacto incorreto em " + par[0])
			if e.ancora != "alvo" or e.desloca.x * lado >= 0 or e.no.basis.x.x * lado <= 0 or e.vida >= sim.sk(m, "b").recarga:
				erros.append("Ember: direção ou duração incorreta em " + par[0])
		for i in 24:
			sim.fx.skills.passo(sim, sim.DT)
			camada.atualizar(arena, sim.DT)
		if camada.vivos() != 0:
			erros.append("Ember: impacto não foi limpo em " + par[0])
	for chave in ["vorana/r", "vorana/r_fim"]:
		sim.fx.skills.disparar(chave, m, {"x":m.x, "y":m.y, "impacto":0.0, "raio_px":96})
		var desenhou := false
		var conferiu_fundo := false
		for i in 50:
			sim.fx.skills.passo(sim, sim.DT)
			camada.atualizar(arena, sim.DT)
			for e in camada._vivos:
				if e.tipo == "cena" and e.chave == chave and e.c.cena.begins_with("res://ember_r/"):
					var no = e.no
					if not conferiu_fundo and no.total > 0:
						conferiu_fundo = true
						var codigo: String = no.mm.mesh.material.shader.code
						if not codigo.contains("fog_disabled") or not codigo.contains("discard") or not codigo.contains("ALPHA=cobertura"):
							erros.append("Ember: plano aditivo sem máscara de borda em " + chave)
						if no.final:
							for j in no.total:
								var dados: Color = no.mm.get_instance_custom_data(j)
								if dados.r == 1.0 and dados.a > 0.81:
									erros.append("Ember: clarão final saturado")
					if no.final and chave == "vorana/r_fim":
						desenhou = desenhou or (no.fogo.visible and no.total > 0)
					elif not no.final and chave == "vorana/r":
						desenhou = desenhou or (no.fogo.visible and no.shots.visible_instance_count > 0)
		if not conferiu_fundo or not desenhou or camada.vivos() != 0:
			erros.append("Ember: emissão ou limpeza incorreta em " + chave)
	camada.free()
	arena.corpos[0].free()
	arena.corpos[1].free()
	arena.free()
	sim.P = anterior
	sim.fx = efeitos
	sim.DT = dt
	return erros
