extends RefCounted
# Testes do Atlas jogável: registro, arte, ícones, modelo 3D com clipes,
# passiva de placas parado, Q puxando, E com pilares destrutíveis,
# Shift corrida gradual e ult só nuke em área, sem puxar. Devolve problemas.

const STEP := 1.0 / 30.0


static func _passo(sim, segundos: float) -> void:
	for i in range(int(segundos / STEP)):
		sim.gtime += STEP
		for m in sim.P:
			if m.hp > 0.0:
				sim.upd(m, STEP)
			m.pq = false
			m.pe = false
			m.pr = false
			m.ps = false
			m.pf = false
			m.fire = false
		sim.step_areas()
		sim.step_proj()


static func _lutador(sim, cls: String, team: int, x: float, y: float):
	var m = sim.make_team_fighter(cls, team, 0)
	m.x = x
	m.y = y
	m.ax = x + 200.0
	m.ay = y
	m.f = 0.0
	m.mx = 0.0
	m.my = 0.0
	m.peer = 99
	return m


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Atlas: " + s)
	var estado_antes: String = sim.state
	var mode_antes: String = sim.mode
	sim.mode = "1x1"
	sim.state = "play"
	sim.DT = STEP

	if not "atlas" in sim.ORDER or not sim.SK.has("atlas"):
		falha.call("atlas não está em ORDER/SK")
	if not FileAccess.file_exists("res://assets/atlas/selecao.png"):
		falha.call("falta assets/atlas/selecao.png")
	# Arte padronizada: a splash de fundo (selecao, hub, versus, pos-partida)
	# sai da arte aprovada via ferramentas/gerar_splash_atlas.py, e o Atlas
	# precisa estar na grade da selecao com recorte de rosto proprio.
	if not FileAccess.file_exists("res://assets/atlas/splash_rework.jpg"):
		falha.call("falta assets/atlas/splash_rework.jpg")
	var layout = JSON.parse_string(FileAccess.get_file_as_string("res://data/selecao_layout.json"))
	if not layout is Dictionary or not "atlas" in layout.get("herois_grade", {}).get("ordem", []):
		falha.call("atlas fora da grade da selecao (data/selecao_layout.json)")
	if not layout is Dictionary or not layout.get("retratos", {}).has("atlas"):
		falha.call("atlas sem recorte de rosto em data/selecao_layout.json")
	for tecla in ["b", "q", "e", "s", "r", "p"]:
		if not FileAccess.file_exists("res://assets/ui/skills/atlas_%s.png" % tecla):
			falha.call("falta ícone atlas_%s.png" % tecla)
		if not FileAccess.file_exists("res://assets/ui/skills/atlas_%s_pb.png" % tecla):
			falha.call("falta ícone atlas_%s_pb.png" % tecla)
	for emocao in ["feliz", "rindo", "chorando", "bravo", "chocado", "provocacao"]:
		if not FileAccess.file_exists("res://assets/emotes/atlas/%s.png" % emocao):
			falha.call("falta emote %s" % emocao)
	var h3 = JSON.parse_string(FileAccess.get_file_as_string("res://data/herois_3d.json"))
	if not h3 is Dictionary or not h3.has("atlas"):
		falha.call("data/herois_3d.json sem bloco atlas")
	elif not FileAccess.file_exists(str(h3["atlas"].get("modelo", ""))):
		falha.call("modelo do Atlas não existe")
	else:
		var cena = load(str(h3["atlas"]["modelo"]))
		if cena == null:
			falha.call("GLB do Atlas não carrega")
		else:
			var inst = cena.instantiate()
			var ap = inst.find_child("AnimationPlayer", true, false)
			if ap == null:
				# GLB sem AnimationPlayer nomeado: procura qualquer um
				for n in inst.find_children("*", "AnimationPlayer", true, false):
					ap = n
			if ap == null:
				falha.call("GLB do Atlas sem AnimationPlayer")
			else:
				for clipe in ["idle", "walk", "run", "attack", "attack_dir", "attack_esq", "attack_marretada", "q", "e", "ult", "dash", "hurt", "die"]:
					if not ap.has_animation(clipe):
						falha.call("GLB do Atlas sem clipe " + clipe)
				# morte desmontando em pedras: clipe longo o bastante para
				# as pecas soltarem e sem loop, respawn remonta no idle
				if ap.has_animation("die"):
					var anim_morte = ap.get_animation("die")
					if anim_morte.length < 1.4:
						falha.call("morte do Atlas curta demais para as pedras soltarem")
					if anim_morte.loop_mode != Animation.LOOP_NONE:
						falha.call("morte do Atlas nao pode ser loop, respawn remonta limpo")
			inst.free()
	# globo afastado atras da cabeca, centro acima dos ombros, e toga fora
	# do corpo: numeros modulares em data/atlas_3d.json
	var a3 = JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas_3d.json"))
	if not a3 is Dictionary or not a3.has("globo") or not a3.has("toga"):
		falha.call("data/atlas_3d.json sem bloco globo/toga")
	else:
		if float(a3["globo"].get("centro_z_torso_m", 0.0)) > -0.80:
			falha.call("globo perto demais da cabeca (orbita dentro dela)")
		if float(a3["globo"].get("centro_y_torso_m", 0.0)) < 1.34:
			falha.call("centro do globo abaixo da linha dos ombros")
		if float(a3["toga"].get("afastamento_m", 0.0)) < 0.07:
			falha.call("toga sem afastamento do corpo")
	# escudos orbitais 15% mais longe do corpo: 1,05 m x 1,15 = 1,2075 m,
	# numero editavel em data/atlas_escudos_orbitais.json
	var cfg_orb = JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas_escudos_orbitais.json"))
	if not cfg_orb is Dictionary or absf(float(cfg_orb.get("raio_orbita_m", 9.0)) - 1.2075) > 0.0001:
		falha.call("escudos orbitais fora do raio aprovado de 1,2075 m")
	# escala e exposicao em partida: tanque maior que o elenco e pedra
	# cinza sem estourar no branco (print real de 15/12/2026)
	if h3 is Dictionary and h3.has("atlas"):
		if float(h3["atlas"].get("altura_m", 0.0)) < 2.30:
			falha.call("Atlas pequeno demais em partida")
		var luz_atlas: Dictionary = h3["atlas"].get("luz", {})
		if float(luz_atlas.get("exposicao", 1.0)) > 0.80:
			falha.call("exposicao do Atlas alta, pedra lava no branco")
		if float(luz_atlas.get("rim", 1.0)) > 0.16:
			falha.call("rim do Atlas alto, pedra lava no branco")
	var lore = JSON.parse_string(FileAccess.get_file_as_string("res://data/personagens_lore.json"))
	if not lore is Dictionary or not lore.get("herois", {}).has("atlas"):
		falha.call("lore do Atlas faltando no hub")

	sim.areas.clear()
	sim.proj.clear()
	sim.walls.clear()
	var atlas = _lutador(sim, "atlas", 0, 1000.0, 1000.0)
	var foe = _lutador(sim, "war", 1, 1150.0, 1000.0)
	sim.P = [atlas, foe]

	# passiva: parado ganha placas, andar derruba
	atlas.mx = 0.0
	atlas.my = 0.0
	_passo(sim, 2.0)
	if atlas.atlas_placas < 2:
		falha.call("passiva não acumulou placas parado (%d)" % atlas.atlas_placas)
	atlas.mx = 1.0
	_passo(sim, 0.2)
	if atlas.atlas_placas != 0:
		falha.call("andar não derrubou as placas")
	atlas.mx = 0.0

	# Q puxa o inimigo para perto
	atlas.x = 1000.0
	atlas.y = 1000.0
	atlas.lock = 0.0
	atlas.armor = 0.0
	foe.armor = 0.0
	foe.root = 5.0   # alvo parado: mede só o puxão, sem ele andar para fora
	foe.x = 1110.0
	foe.y = 1000.0
	atlas.cd["q"] = 0.0
	atlas.pq = true
	sim.upd(atlas, STEP)
	atlas.pq = false
	_passo(sim, 1.2)
	if foe.x > 1095.0:
		falha.call("Q Órbita não puxou o inimigo (x=%.0f)" % foe.x)

	# E levanta 3 pilares destrutíveis
	sim.walls.clear()
	atlas.cd["e"] = 0.0
	atlas.ax = atlas.x + 150.0
	atlas.ay = atlas.y
	atlas.pe = true
	sim.upd(atlas, STEP)
	atlas.pe = false
	if sim.walls.size() != 0:
		falha.call("E levantou pilar antes da palma bater (%d)" % sim.walls.size())
	_passo(sim, 0.7)
	var bal_e = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var pilares_esperados := int(bal_e["atlas"]["skills"]["e"].get("blocos", 3)) if bal_e is Dictionary else 3
	if sim.walls.size() != pilares_esperados:
		falha.call("E deveria levantar %d pilares do balance, levantou %d" % [pilares_esperados, sim.walls.size()])
	elif float(sim.walls[0].get("hp", 0.0)) <= 0.0:
		falha.call("pilar sem vida própria (não é destrutível)")
	elif not sim.walls[0].get("atlas_pilar", false) or float(sim.walls[0].get("t_total", 0.0)) <= 0.0:
		falha.call("pilar sem marca de rocha do Atlas ou sem tempo total para a subida")

	# Shift corrida gradual: acelera, vira mal e bate com knockup e stun
	# Isola a corrida: sem obstaculo do mapa no caminho e inimigo passivo,
	# senao ela encerra batendo na construcao antes de medir a rampa.
	var obstaculos_antes: Array = sim.obstacles.duplicate()
	sim.obstacles.clear()
	sim.walls.clear()
	foe.root = 99.0
	foe.lock = 99.0
	atlas.stun = 0.0
	atlas.frz = 0.0
	# dentro da arena de verdade: fora dela o clamp puxa para o centro
	atlas.x = sim.CENTER.x - 350.0
	atlas.y = sim.CENTER.y
	atlas.okx = atlas.x
	atlas.oky = atlas.y
	atlas.lock = 0.0
	atlas.dash = 0.0
	# mouse para a direita e WASD para a esquerda: quem manda e o mouse
	atlas.mx = -1.0
	atlas.my = 0.0
	atlas.ax = atlas.x + 300.0
	atlas.ay = atlas.y
	atlas.mira_f = 0.0
	foe.x = sim.CENTER.x + 350.0
	foe.y = sim.CENTER.y
	foe.hp = foe.maxhp
	foe.stun = 0.0
	foe.jump = 0.0
	# despacho generico mandaria o angulo do WASD (PI), a corrida ignora
	sim.SK["atlas"].shift(sim, atlas, PI)
	if atlas.dash < 2.0:
		falha.call("Shift corrida dura menos de 2 s (%.2f)" % atlas.dash)
	if atlas.dvx <= 0.0:
		falha.call("Shift corrida nao nasceu para o mouse")
	var v_saida: float = Vector2(atlas.dvx, atlas.dvy).length()
	_passo(sim, 0.8)
	var v_meio: float = Vector2(atlas.dvx, atlas.dvy).length()
	var bal_s = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var skill_s: Dictionary = bal_s["atlas"]["skills"]["s"] if bal_s is Dictionary else {}
	var ganho_esperado := (float(skill_s.get("velocidade_maxima", 700.0)) - float(skill_s.get("velocidade_inicial", 250.0))) * 0.8 / maxf(float(skill_s.get("tempo_aceleracao", 2.0)), 0.1) * 0.6
	if v_meio <= v_saida + ganho_esperado:
		falha.call("Shift corrida nao acelerou (%.0f -> %.0f)" % [v_saida, v_meio])
	# mouse para tras e WASD para a frente: comeca a virar para o mouse,
	# mas embalado em 0,3 s nao pode dar meia-volta (giro pesado)
	atlas.mx = 1.0
	atlas.ax = atlas.x - 300.0
	atlas.ay = atlas.y
	atlas.mira_f = PI
	_passo(sim, 0.3)
	if atlas.dvx < 0.0:
		falha.call("Shift corrida virou facil demais embalado")
	if absf(atlas.dvy) < 1.0:
		falha.call("Shift corrida nao comecou a virar para o mouse")
	# mouse de volta para a frente para o impacto
	atlas.ax = atlas.x + 300.0
	atlas.ay = atlas.y
	atlas.mira_f = 0.0
	# poe o inimigo na frente: encosta e reboca empurrando, sem encerrar
	foe.x = atlas.x + 90.0
	foe.y = atlas.y
	var hp_antes: float = foe.hp
	var foe_x_antes: float = foe.x
	_passo(sim, 0.4)
	if atlas.atlas_corrida_t < 0.0:
		falha.call("Shift corrida encerrou ao encostar, devia rebocar")
	if atlas.atlas_rebocado != foe:
		falha.call("Shift corrida nao rebocou o inimigo")
	if foe.x <= foe_x_antes + 40.0:
		falha.call("inimigo rebocado nao seguiu empurrado na frente")
	# parede na frente com rebocado: impacto com dano extra e atordoamento
	var bal_reb = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var s_reb: Dictionary = bal_reb["atlas"]["skills"]["s"] if bal_reb is Dictionary else {}
	if float(s_reb.get("reboque_dano_parede_extra", 0.0)) <= 0.0:
		falha.call("balance sem reboque_dano_parede_extra")
	if float(s_reb.get("reboque_distancia_maxima", 0.0)) <= 0.0:
		falha.call("balance sem reboque_distancia_maxima")
	sim.obstacles = [Rect2(foe.x + 60.0, foe.y - 80.0, 24.0, 160.0)]
	_passo(sim, 0.6)
	if atlas.atlas_corrida_t >= 0.0:
		falha.call("Shift corrida nao encerrou batendo na parede com rebocado")
	if foe.hp >= hp_antes - float(s_reb.get("dano", 100.0)):
		falha.call("parede com rebocado sem dano extra (hp %.0f -> %.0f)" % [hp_antes, foe.hp])
	if foe.stun <= 0.0 and foe.jump <= 0.0:
		falha.call("impacto na parede sem knockup/stun")
	atlas.mx = 0.0
	foe.root = 0.0
	foe.lock = 0.0
	sim.obstacles = obstaculos_antes

	# alcance reduzido e projeção certa: Q em volta do Atlas, ult área menor
	var bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var morte_atlas: Dictionary = a3.get("morte", {}) if a3 is Dictionary else {}
	if float(morte_atlas.get("duracao_s", 0.0)) < 1.4:
		falha.call("data/atlas_3d.json morte.duracao_s curta demais")
	if float(morte_atlas.get("queda_esfera_m", 0.0)) < 1.0:
		falha.call("esfera do Atlas precisa cair na morte")
	if float(morte_atlas.get("afastamento_bracos_m", 0.0)) < 0.35:
		falha.call("bracos do Atlas precisam se soltar na morte")
	var as_: Dictionary = bal["atlas"]["skills"]["s"]
	if float(as_.get("duracao", 0.0)) < 2.0:
		falha.call("corrida do Atlas precisa durar pelo menos 2 s")
	if not bool(as_.get("controle_mouse", false)):
		falha.call("corrida do Atlas precisa ser controlada pelo mouse")
	if float(bal["geral"].get("mouse_no_wasd", 1.0)) != 0.0:
		falha.call("Mouse no WASD padrao precisa seguir 0, corrida e excecao")
	var ae: Dictionary = bal["atlas"]["skills"]["e"]
	if str(ae.get("indicador", "")) != "muro" or int(ae.get("blocos", 0)) != 4 or float(ae.get("espacamento", 0.0)) != 45.0 or float(ae.get("raio_bloco", 0.0)) != 26.0:
		falha.call("E precisa projetar muro com 4 circulos, espacamento 45 e raio 26")
	if float(ae.get("dano", 0.0)) <= 0.0 or float(ae.get("atordoa", 0.0)) <= 0.0:
		falha.call("E precisa de dano e atordoa do knockup da parede no balance")
	var aq: Dictionary = bal["atlas"]["skills"]["q"]
	var ar: Dictionary = bal["atlas"]["skills"]["r"]
	if str(aq.get("indicador", "")) != "area":
		falha.call("Q deveria ser posicionável igual à ult (indicador de área)")
	if float(aq.get("alcance", 0.0)) <= float(ar.get("alcance", 999.0)):
		falha.call("Q com alcance de posicionamento menor ou igual ao da ult")
	if float(aq.get("raio", 999.0)) != 120.0:
		falha.call("Q fora do raio original de 120 (%s)" % str(aq.get("raio")))
	if float(ar.get("raio", 999.0)) > 140.0 or float(ar.get("alcance", 999.0)) > 220.0:
		falha.call("ult com alcance alto demais")
	if ar.has("puxao") or ar.has("lentidao"):
		falha.call("ult não deve puxar nem dar lentidão")

	# ult é só nuke, com meteoro de céu com dano final e atordoamento
	sim.areas.clear()
	atlas.lock = 0.0
	atlas.dash = 0.0
	atlas.ult = 100.0
	atlas.cd["r"] = 0.0
	atlas.ax = atlas.x + 200.0
	atlas.ay = atlas.y
	atlas.pr = true
	sim.upd(atlas, STEP)
	atlas.pr = false
	var achou_ult := false
	for a in sim.areas:
		if float(a.get("pull", 0.0)) == 0.0 and float(a.get("slow", 0.0)) == 0.0 and float(a.get("end_dmg", 0.0)) > 0.0 and a.get("firmamento", false):
			achou_ult = true
	if not achou_ult:
		falha.call("ult deveria ser só nuke em área, sem puxar, com marca do meteoro de céu")


	# socos alternados e marretada: clipe por golpe e dano em volta no terceiro
	if h3 is Dictionary and h3.has("atlas"):
		var golpes: Dictionary = h3["atlas"].get("golpes", {})
		if str(golpes.get("atk1", {}).get("clipe", "")) != "attack_dir":
			falha.call("atk1 deveria ser o soco direito")
		if str(golpes.get("atk2", {}).get("clipe", "")) != "attack_esq":
			falha.call("atk2 deveria ser o soco esquerdo")
		if str(golpes.get("atk3", {}).get("clipe", "")) != "attack_marretada":
			falha.call("atk3 deveria ser a marretada dos dois punhos")
	sim.areas.clear()
	atlas.x = 1000.0
	atlas.y = 1000.0
	atlas.lock = 0.0
	atlas.combo = 2
	atlas.combo_t = 1.0
	atlas.cd["b"] = 0.0
	atlas.fire = true
	sim.upd(atlas, STEP)
	atlas.fire = false
	var achou_marretada := false
	for a in sim.areas:
		if str(a.get("src", "")) == "b" and str(a.get("k", "")) == "c" and float(a.get("r", 0.0)) >= 100.0:
			achou_marretada = true
	if not achou_marretada:
		falha.call("terceiro golpe deveria ser marretada em circulo em volta do Atlas")
	# esfera gira 360 continuo no runtime e tecido tem fisica secundaria modular
	if h3 is Dictionary:
		if not h3.has("tecido_fisica") or not bool(h3["tecido_fisica"].get("ativo", false)):
			falha.call("data/herois_3d.json sem tecido_fisica ativo")
		var giro_esfera: Dictionary = h3.get("atlas", {}).get("esfera_giro", {})
		var velocidade_esfera := float(giro_esfera.get("velocidade_base_rad_s", 1.1)) * float(giro_esfera.get("velocidade_porcentagem", 0.0)) / 100.0
		var volta_esfera := TAU / maxf(velocidade_esfera, 0.001)
		if not bool(giro_esfera.get("ativo", false)) or velocidade_esfera <= 0.0:
			falha.call("atlas.esfera_giro precisa estar ativo com velocidade")
		elif volta_esfera < 12.0 or volta_esfera > 18.0:
			falha.call("esfera do Atlas precisa girar calma, volta completa entre 12 e 18 s")
		# Pivot: o GLB tem osso e malha com o mesmo nome "esfera". Girar o no
		# da malha, cuja origem fica no corpo, faz o globo orbitar o Atlas.
		# O giro tem que compor a pose do osso, filho do suporte nas costas.
		var visual_atlas = FileAccess.get_file_as_string("res://arena3d/heroi_visual_3d.gd")
		if visual_atlas.contains("find_child(\"esfera\"") or visual_atlas.contains("_atlas_esfera.rotation"):
			falha.call("esfera do Atlas girando pelo no da malha orbita o corpo")
		if not visual_atlas.contains("find_bone(\"esfera_2\")") or not visual_atlas.contains("set_bone_pose_rotation(_atlas_esfera_osso"):
			falha.call("esfera do Atlas precisa girar pelo osso no suporte")
		var runas_aion: Dictionary = h3.get("aion", {}).get("arma_forma", {}).get("runas", {})
		if int(runas_aion.get("marcas", 0)) < 12 or int(runas_aion.get("quantidade", 0)) < 6:
			falha.call("runas do Aion mago precisam de marcas e losangos")
	sim.state = estado_antes
	sim.mode = mode_antes
	return problemas
