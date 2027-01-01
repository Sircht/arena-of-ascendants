extends RefCounted
# Testes do boneco 3D (arena3d/heroi_visual_3d.gd) SEM arte de verdade: um GLB de mentira
# (caixa com os clipes do Valeron) é gerado na hora em user://, então nada binário vai pro Git.
# Confere: carrega o GLB e ajusta a altura; sem GLB cai no sprite; cada estado escolhe o clipe
# certo; o frame de impacto do golpe cai no mesmo instante em que o dano entra; hitstop
# congela a pose; o campo seq_hit vai no snapshot da rede.
# Devolve a lista de problemas (vazia = tudo certo).

const HV := preload("res://arena3d/heroi_visual_3d.gd")
const SKW := preload("res://herois/skills_war.gd")
const GLB := "user://teste_heroi_3d.glb"
const DT := 1.0 / 60.0

# clipe -> duração (s). Os nomes são os de data/herois_3d.json -> "war".
const CLIPES := {"idle": 1.0, "run": 0.6, "dash": 0.3, "stun": 0.5, "hurt": 0.25, "die": 0.8, "block": 0.5,
	"atk1": 0.3, "atk2": 0.3, "atk3": 0.45, "q": 0.9, "r": 1.0}


static func _gerar_glb() -> bool:
	var raiz := Node3D.new()
	raiz.name = "Heroi"
	var mi := MeshInstance3D.new()
	mi.name = "Corpo"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 1.0, 0.3)   # 1 m de altura: o boneco precisa virar 1,95 m (altura_m do JSON)
	mi.mesh = bm
	mi.position.y = 0.5
	raiz.add_child(mi)
	mi.owner = raiz
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	raiz.add_child(ap)
	ap.owner = raiz
	var lib := AnimationLibrary.new()
	for nome in CLIPES:
		var an := Animation.new()
		an.length = CLIPES[nome]
		var t := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(t, NodePath("Corpo"))
		an.position_track_insert_key(t, 0.0, Vector3(0, 0.5, 0))
		an.position_track_insert_key(t, an.length, Vector3(0, 0.6, 0))
		lib.add_animation(nome, an)
	ap.add_animation_library("", lib)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var ok := doc.append_from_scene(raiz, st) == OK and doc.write_to_filesystem(st, GLB) == OK
	raiz.free()
	return ok


static func rodar(sim) -> Array:
	var problemas: Array = []
	var falha := func(s: String): problemas.append("Visual 3D: " + s)
	if not _gerar_glb():
		falha.call("não consegui gerar o GLB de teste")
		return problemas
	sim.mode = "1x1"
	sim.my_cls = "war"
	sim.enemy_cls = "arc"
	sim.ally_cls = []
	sim.foe_cls = ["arc"]
	sim.score = [0, 0]
	sim.start_round()
	sim.state = "play"
	sim.fx.hitstop = 0.0
	var m = sim.P[0]
	var limpa := func():
		m.dash = 0.0
		m.stun = 0.0
		m.frz = 0.0
		m.lock = 0.0
		m.blk = false
		m.ch = 0.0
		m.fire = false
		m.flash = 0.0
		m.vx = 0.0
		m.vy = 0.0
		m.hp = m.maxhp
		m.seq = []
		m.seq_left = 0.0
		m.seq_hit = -1.0
		m.combo_t = 0.0
		m.cd["b"] = 0.0
		m.f = 0.0
		sim.areas.clear()
		sim.proj.clear()
		sim.fx.hitstop = 0.0

	# 1) sem GLB: avisa que não dá (o jogo fica no sprite)
	var v = HV.new()
	sim.add_child(v)
	if v.configurar("war", "user://nao_existe.glb"):
		falha.call("configurou com um GLB que não existe (devia cair no sprite)")

	# 2) com GLB: acha o AnimationPlayer e deixa o herói com 1,95 m
	if not v.configurar("war", GLB):
		falha.call("não carregou o GLB de teste")
		v.free()
		return problemas
	var alt_esperada := float(v.cfg.get("altura_m", 1.95)) / float(v.cfg.get("altura_corpo_geo_m", 1.0))
	if absf(v.modelo.scale.y - alt_esperada) > 0.05:
		falha.call("altura não ajustada: escala %.2f (esperado %.2f, corpo do JSON sobre geometria)" % [v.modelo.scale.y, alt_esperada])

	# 3) parado = idle, correndo = run (mais rápido = clipe mais rápido)
	limpa.call()
	v.sincronizar(m, sim, DT)
	if v.estado != "idle":
		falha.call("parado tocou '%s' (esperado idle)" % v.estado)
	m.vx = 200.0
	v.sincronizar(m, sim, DT)
	if v.estado != "run":
		falha.call("correndo tocou '%s' (esperado run)" % v.estado)

	# 3b) Lyra andando segurando para atirar: andar_mirando, parada segue charge
	var vl = HV.new()
	sim.add_child(vl)
	if not vl.configurar("arc"):
		falha.call("Lyra não carregou o GLB real para o andar_mirando")
	else:
		limpa.call()
		m.vx = 120.0
		m.ch = 0.5
		vl.sincronizar(m, sim, DT)
		if vl.estado != "andar_mirando":
			falha.call("Lyra andando e carregando tocou '%s' (esperado andar_mirando)" % vl.estado)
		m.ch = 0.0
		m.fire = true
		vl.sincronizar(m, sim, DT)
		if vl.estado != "andar_mirando":
			falha.call("Lyra andando segurando o clique tocou '%s' (esperado andar_mirando)" % vl.estado)
		m.fire = false
		m.vx = 0.0
		m.ch = 0.5
		vl.sincronizar(m, sim, DT)
		if vl.estado != "charge":
			falha.call("Lyra parada carregando tocou '%s' (esperado charge)" % vl.estado)
	vl.free()

	# 3c) identidade da Lyra: cabelo verde, flor, pintura editavel e sem capuz.
	# GLB e binario: get_string_from_ascii() para no primeiro byte nulo do
	# cabecalho e devolve so "glTF" mais um caractere, entao lemos o chunk
	# JSON do GLB e conferimos os nomes exatos dos materiais em uso.
	if not FileAccess.file_exists("res://assets/arc/3d/pintura_lyra.png"):
		falha.call("Lyra sem pintura_lyra.png editavel")
	var bytes_lyra := FileAccess.get_file_as_bytes("res://assets/arc/3d/lyra.glb")
	var materiais_lyra: Array = []
	var nomes_lyra: Array = []
	if bytes_lyra.size() < 20 or bytes_lyra.slice(0, 4).get_string_from_ascii() != "glTF":
		falha.call("Lyra sem GLB valido para conferir identidade")
	else:
		var tamanho_json := bytes_lyra.decode_u32(12)
		var json_lyra = JSON.parse_string(bytes_lyra.slice(20, 20 + tamanho_json).get_string_from_utf8())
		if not (json_lyra is Dictionary):
			falha.call("Lyra com JSON do GLB ilegivel para conferir identidade")
		else:
			var usados := {}
			for malha in json_lyra.get("meshes", []):
				for primitiva in malha.get("primitives", []):
					if primitiva.has("material"):
						usados[int(primitiva["material"])] = true
			var lista_materiais: Array = json_lyra.get("materials", [])
			for indice in usados:
				if indice >= 0 and indice < lista_materiais.size():
					materiais_lyra.append(str(lista_materiais[indice].get("name", "")))
			for no in json_lyra.get("nodes", []):
				nomes_lyra.append(str(no.get("name", "")))
	for material in ["Lyra cabelo", "Lyra flor", "Lyra branco", "Lyra gema"]:
		if not materiais_lyra.has(material):
			falha.call("Lyra sem material de identidade: " + material)
	for nome in materiais_lyra + nomes_lyra:
		if str(nome).to_lower().contains("capuz"):
			falha.call("Lyra voltou com capuz, identidade errada")
			break
	limpa.call()

	# 4) golpe de verdade (skill do Valeron): o main.gd marca quando acerta e o clipe alinha o impacto
	limpa.call()
	SKW.basic_combo(sim, m)
	if absf(m.seq_hit - 0.1) > 0.001:
		falha.call("seq_hit = %.3f depois do básico (esperado 0,1 = delay da área)" % m.seq_hit)
	v.sincronizar(m, sim, 0.0)
	if v.clipe != "atk1":
		falha.call("1º golpe do combo tocou '%s' (esperado atk1)" % v.clipe)
	# anda o tempo da simulação até o dano entrar: o clipe tem que estar no frame de impacto
	var t := 0.0
	while t < m.seq_hit - 0.0001:
		v.sincronizar(m, sim, DT)
		m.seq_left -= DT
		t += DT
	var pos: float = v.ap.current_animation_position
	var imp: float = v.impacto_do_clipe("atk1")
	if absf(pos - imp) > 0.03:
		falha.call("impacto fora do tempo: clipe em %.3f s quando o dano entra (impacto em %.3f s)" % [pos, imp])
	# 2º golpe do combo usa o 2º clipe
	m.seq_left = 0.0
	v.sincronizar(m, sim, DT)
	m.lock = 0.0
	m.cd["b"] = 0.0
	SKW.basic_combo(sim, m)
	v.sincronizar(m, sim, 0.0)
	var esperado2: String = v.clipe_do_golpe(m.seq)
	if v.clipe != esperado2:
		falha.call("2º golpe do combo tocou '%s' (esperado %s do JSON)" % [v.clipe, esperado2])

	# 5) hitstop congela a pose
	var antes: float = v.ap.current_animation_position
	sim.fx.hitstop = 0.08
	v.sincronizar(m, sim, DT)
	if absf(v.ap.current_animation_position - antes) > 0.0001:
		falha.call("a pose andou durante o hitstop")
	sim.fx.hitstop = 0.0

	# 6) tiro: projétil sai na hora (seq_hit = 0)
	limpa.call()
	sim.set_sp(m, ["atk1", "atk2"], 0.3)
	sim.spawn_proj(m, 0.0, 500.0, 300.0, 10.0, 10.0)
	if absf(m.seq_hit) > 0.001:
		falha.call("projétil não marcou seq_hit = 0 (veio %.3f)" % m.seq_hit)
	# golpe criado DEPOIS (outro passo) não muda o impacto já marcado
	m.seq_left -= 0.05
	sim.add_area({"o": m, "delay": 0.4})
	if absf(m.seq_hit) > 0.001:
		falha.call("área de outro passo sobrescreveu o seq_hit")

	# 7) dash, atordoado, caído
	limpa.call()
	m.dash = 0.2
	v.sincronizar(m, sim, DT)
	if v.estado != "dash":
		falha.call("no dash tocou '%s'" % v.estado)
	limpa.call()
	m.stun = 0.5
	v.sincronizar(m, sim, DT)
	if v.estado != "stun":
		falha.call("atordoado tocou '%s'" % v.estado)
	limpa.call()
	m.hp = 0.0
	v.sincronizar(m, sim, DT)
	if v.estado != "die":
		falha.call("caído tocou '%s'" % v.estado)

	# 8) virado para a mira no golpe (f = 0 olha para +X: giro de 90°)
	limpa.call()
	SKW.basic_combo(sim, m)
	v.sincronizar(m, sim, DT)
	if absf(angle_difference(v.rotation.y, PI * 0.5)) > 0.01:
		falha.call("golpe para a direita virou o boneco para %.2f rad (esperado 1,57)" % v.rotation.y)

	# 9) rede: seq_hit vai no snapshot (o convidado anima igual ao anfitrião)
	if not "seq_hit" in sim.net.fields():
		falha.call("seq_hit não está nos campos do snapshot (rede/net.gd SKIP?)")

	# 10) variantes de golpe e slot genérico da Vesper (quadro atk_f, skill q ou ult)
	var info_q: Dictionary = v.golpe_info(["atk_f0"], "q")
	if str(info_q.get("chave", "")) != "q" and v.cls == "ves":
		falha.call("slot q da Vesper não resolveu a variante q")
	var plano_var: Array = v.plano_golpe("atk1", 0.3, 0.1, {"velocidade": 0.8, "impacto": 0.2})
	if absf((0.2 - float(plano_var[1])) / float(plano_var[0]) - 0.1) > 0.001:
		falha.call("variante lenta desalinhou o impacto: plano %s" % str(plano_var))

	# 10b) quem cai mantém a cor: o clarão do último golpe, o gelo e a invisibilidade não podem
	# ficar presos no corpo (o relógio do lutador para quando a vida acaba) nem travar a queda
	limpa.call()
	m.inv = 0.0
	m.armor = 0.0
	m.escudo = 0.0
	m.hp = 5.0
	m.frz = 1.0
	m.invis_t = 1.0
	sim.dmg(m, 9999.0, sim.P[1], {"src": "b"})
	sim.fx.hitstop = 0.0
	if m.hp > 0.0:
		falha.call("o golpe fatal do teste não derrubou o herói")
	v.sincronizar(m, sim, DT)
	var pose_queda: float = v.ap.current_animation_position
	v.sincronizar(m, sim, DT)
	if v._brilho.albedo_color.a > 0.001:
		falha.call("herói caído ficou tingido (%s), devia manter a cor dele" % str(v._brilho.albedo_color))
	if v.estado != "die" or v.ap.current_animation_position <= pose_queda:
		falha.call("herói que morreu congelado não caiu (estado %s)" % v.estado)
	# 10c) invisibilidade: modelo opaco com overlay fantasma, sem transparencia
	limpa.call()
	m.invis_t = 1.0
	m.inv = 1.0
	v.sincronizar(m, sim, DT)
	for mi in v.malhas:
		if (mi as MeshInstance3D).transparency > 0.001:
			falha.call("invisivel ficou transparente no corpo (%s)" % str((mi as MeshInstance3D).transparency))
		if (mi as MeshInstance3D).material_overlay != v._invis_mat:
			falha.call("invisivel sem overlay fantasma na malha")
	m.invis_t = 0.0
	m.inv = 0.0
	v.sincronizar(m, sim, DT)
	for mi in v.malhas:
		if (mi as MeshInstance3D).material_overlay == v._invis_mat:
			falha.call("overlay fantasma ficou preso depois da invisibilidade")
	limpa.call()

	# 11) Aion de verdade nas duas formas: nunca T-pose em partida.
	# Regressao da build-167: o segundo AnimationPlayer da mao tocava o clipe
	# parcial depois do corpo e o mixer devolvia o esqueleto inteiro para a
	# pose de descanso, mao em (0,645, 1,27, 0). Idle, correndo e basico tem
	# que sair longe dessa pose nas duas formas.
	var va = HV.new()
	sim.add_child(va)
	if not va.configurar("aion"):
		falha.call("Aion nao carregou o GLB real para a trava anti T-pose")
	else:
		for forma in [0, 1]:
			m.aion_forma = forma
			for cenario in ["idle", "run", "basico"]:
				limpa.call()
				if cenario == "run":
					m.vx = 150.0
				elif cenario == "basico":
					sim.set_sp(m, ["atk1"] if forma == 1 else ["basico"], 0.45)
					m.seq_hit = 0.2
					m.last_cast = ""
				for i in 20:
					va.sincronizar(m, sim, DT)
				va.esqueleto.force_update_all_bone_transforms()
				var osso_mao: int = va.esqueleto.find_bone("hand.R")
				var mao: Vector3 = va.esqueleto.get_bone_global_pose(osso_mao).origin
				var descanso: Vector3 = va.esqueleto.get_bone_global_rest(osso_mao).origin
				if mao.distance_to(descanso) < 0.15:
					falha.call("Aion forma %d em T-pose no %s, mao em %s" % [forma, cenario, str(mao)])
	va.free()
	limpa.call()
	v.free()
	HV.limpar_cache()
	print("   visual 3d: impacto do atk1 em %.3f s do clipe quando o dano entra (alvo %.3f), ok = %s" % [pos, imp, problemas.is_empty()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GLB))
	return problemas
