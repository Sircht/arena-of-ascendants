extends RefCounted
# PRÉ-AQUECIMENTO DA PARTIDA: desenha uma vez, atrás da tela de loading, tudo o que esta partida usa,
# para a placa de vídeo compilar os shaders e receber as imagens ANTES da luta.
#
# Como: é um ensaio. Os heróis desta partida (e só eles) entram no mapa, cada um usa cada skill uma vez
# de verdade. O mapa é mostrado por partes (revelar_mapa). Como roda o próprio código das skills, herói novo ou efeito
# novo entra sozinho: não há lista de shaders para manter.
# O ensaio acontece antes de main.gd begin(), que zera placar, contadores e lutadores.
#
# Quem chama e mostra o progresso: arena3d/jogo_base.gd. Durante o ensaio o som fica mudo (mas os
# arquivos já ficam carregados) e o 3D roda em resolução baixa: shader e imagem não dependem dela.

const CARGA := preload("res://nucleo/carregamento_partida.gd")
const PASSO_S := 0.033          # um passo da simulação
const PASSOS_POR_QUADRO := 6    # o ensaio corre 6 vezes mais rápido que a luta
const QUADROS_SKILL := 4        # cerca de 0,8 s de luta por skill: preparo, golpe e fim
const RODA_PX := 62.0           # raio da roda em que os heróis ficam, perto para os golpes acertarem
const ESCALA_3D := 0.25
const VISTA_MAPA := Vector3(0, 118, 92)   # câmera alta: o mapa inteiro cabe na tela

var cena        # jogo_base.gd
var sim         # main.gd
var carga       # nucleo/carregamento_partida.gd
var _antes := {}
var _ate_ms := 0                  # hora de parar o ensaio (regras.preaquecimento_maximo_s)
var _mapa_escondido: Array = []   # peças do mapa, já preparadas: fora do ensaio para o quadro ficar leve


func _init(jogo, contador) -> void:
	cena = jogo
	sim = jogo.sim
	carga = contador


## `herois` na mesma ordem dos lutadores da partida: o corpo carregado aqui é o que vai lutar.
func rodar(herois: Array) -> void:
	_ate_ms = Time.get_ticks_msec() + int(cena.tela_loading.num("regras", "preaquecimento_maximo_s", 12.0) * 1000.0)
	_preparar()
	cena.vfx_camadas.aquecer_arte(herois)
	await _corpos(herois)
	await _skills()
	await _raijin(herois)
	await _duelo(herois)
	await _avulsos()
	await _runas()
	_desfazer()


## Mostra o mapa por partes, um tipo de material por quadro, com a câmera vendo tudo. Desenhar tudo de
## uma vez compilava todos os shaders num quadro só e a tela de loading ficava congelada.
static func revelar_mapa(cena_3d: Node3D, camera: Camera3D, contador) -> void:
	var grupos := {}
	for no in cena_3d.find_children("*", "GeometryInstance3D", true, false):
		if not no.visible:
			continue
		var chave := _material_de(no)
		if not grupos.has(chave):
			grupos[chave] = []
		grupos[chave].append(no)
		no.visible = false
	var tela: Viewport = cena_3d.get_viewport()
	var escala := tela.scaling_3d_scale
	tela.scaling_3d_scale = minf(ESCALA_3D, escala)
	camera.position = VISTA_MAPA
	camera.look_at(Vector3.ZERO, Vector3.UP)
	var feitos := 0
	var marcados := 0
	for chave in grupos:
		for no in grupos[chave]:
			if is_instance_valid(no):
				no.visible = true
		await cena_3d.get_tree().process_frame
		for no in grupos[chave]:        # já compilou: some até o fim para o próximo quadro ficar leve
			if is_instance_valid(no):
				no.visible = false
		feitos += 1
		var ate: int = CARGA.PARTES_MAPA * feitos / grupos.size()
		contador.concluir("cenario", "", ate - marcados)
		marcados = ate
	for chave in grupos:
		for no in grupos[chave]:
			if is_instance_valid(no):
				no.visible = true
	contador.concluir("cenario", "", CARGA.PARTES_MAPA)
	tela.scaling_3d_scale = escala


# peças com o mesmo shader dividem a compilação; material comum do Godot varia pelas opções ligadas
static func _material_de(no: GeometryInstance3D) -> String:
	var m: Material = no.material_override
	var malha: Mesh = null
	if no is MeshInstance3D:
		malha = no.mesh
	elif no is MultiMeshInstance3D and no.multimesh != null:
		malha = no.multimesh.mesh
	if m == null and malha != null and malha.get_surface_count() > 0:
		m = malha.surface_get_material(0)
	var tipo := no.get_class() + ":"
	if m is ShaderMaterial and m.shader != null:
		return tipo + str(m.shader.get_rid().get_id())
	if m is BaseMaterial3D:
		return tipo + "%d%d%d%d%d%d" % [m.transparency, m.shading_mode, m.blend_mode, m.cull_mode, int(m.emission_enabled), int(m.normal_enabled)]
	return tipo


func _quadro() -> void:
	await cena.get_tree().process_frame


# a sala em rede começou no meio do ensaio: larga tudo e deixa a partida mandar
func _parou() -> bool:
	return sim.net.in_match


func _preparar() -> void:
	var tela: Viewport = cena.get_viewport()
	_antes = {"escala": tela.scaling_3d_scale, "mudo": AudioServer.is_bus_mute(0), "estado": sim.state, "modo": sim.mode, "mouse": Input.mouse_mode}
	tela.scaling_3d_scale = minf(ESCALA_3D, tela.scaling_3d_scale)
	AudioServer.set_bus_mute(0, true)
	# só as peças: as luzes do mapa continuam, porque mudam o shader dos heróis
	for no in cena.mapa.find_children("*", "GeometryInstance3D", true, false):
		if no.visible:
			no.visible = false
			_mapa_escondido.append(no)
	sim.boletim.iniciar()
	if sim.mode != "treino":
		sim.mode = "ffa"
	sim.pontos_time = []
	sim.pontos_time.resize(maxi(16, sim.pontos_time.size()))
	sim.pontos_time.fill(0)


func _corpos(herois: Array) -> void:
	preload("res://arena3d/heroi_visual_3d.gd").aquecer_status()
	sim.desvincular_elenco()
	sim.P = []
	for i in herois.size():
		var m = sim.make_team_fighter(str(herois[i]), i % 2, i)
		m.bot = i > 0
		sim.P.append(m)
	sim.state = "play"
	sim.reiniciar_zona()
	_arrumar("")
	for i in herois.size():
		sim.P[i].stun = 0.5
		sim.P[i].armor = 0.5
		cena.aquecer_corpo(i)
		sim.P[i].stun = 0.0
		sim.P[i].armor = 0.0
		if str(herois[i]) == "atlas":
			cena.aquecer_pilar(sim._skin_de(sim.P[i]))
		carga.concluir("heroi", str(herois[i]))
		await _quadro()
		if _parou():
			return


# todos de pé, com vida cheia, virados para o vizinho e sem recarga
func _arrumar(skill: String) -> void:
	var centro: Vector2 = sim.spawns_mapa[0] if not sim.spawns_mapa.is_empty() else sim.CENTER
	var n: int = sim.P.size()
	sim.zone_manager.tempo = 0.0
	for i in n:
		var m = sim.P[i]
		var p := centro + Vector2.from_angle(TAU * i / maxf(1.0, n)) * (RODA_PX if n > 1 else 0.0)
		var alvo := centro + Vector2.from_angle(TAU * (i + 1) / maxf(1.0, n)) * RODA_PX
		m.x = p.x
		m.y = p.y
		m.ax = alvo.x
		m.ay = alvo.y
		m.f = (alvo - p).angle()
		m.hp = m.maxhp
		for campo in ["stun", "root", "frz", "lock", "dash", "kx", "ky", "z", "jump"]:
			m.set(campo, 0.0)
		if skill != "":
			m.bot = false
			m.ult = 100.0
			for c in m.cd:
				m.cd[c] = 0.0
			sim.queue_press(m, skill)


func _passo_luta() -> void:
	for i in PASSOS_POR_QUADRO:
		for m in sim.P:
			m.hp = m.maxhp      # ninguém cai: queda mexe em placar e narração
		sim.DT = PASSO_S
		sim.step()
		sim.fx.skills.passo(sim, PASSO_S)
		sim.fx.update(PASSO_S)
		sim.proj_visual.atualizar(sim.proj, PASSO_S, 0.18)
	cena.atualizar_cena(PASSO_S * PASSOS_POR_QUADRO)
	sim.queue_redraw()


func _skills() -> void:
	for k in CARGA.SKILLS:
		if _parou():
			return
		_arrumar(k)
		for q in QUADROS_SKILL:
			_passo_luta()
			await _quadro()
			if _parou():
				return
			# PC muito lento: o resto fica para o primeiro uso da skill, em vez de segurar a entrada
			if Time.get_ticks_msec() > _ate_ms:
				carga.dispensar("skill")
				return
		for m in sim.P:
			carga.concluir("skill", str(m.cls))
		_limpar_luta()


# o Sirius tem outro corpo e outras skills como Raijin: o ensaio acima só passa pela forma humana
func _raijin(herois: Array) -> void:
	var i := herois.find("sirius")
	if i < 0 or i >= sim.P.size():
		return
	var m = sim.P[i]
	for k in ["b", "q", "e", "s", "r"]:
		if _parou() or Time.get_ticks_msec() > _ate_ms:
			return
		_arrumar("")
		m.bot = false
		m.ult = 100.0
		for c in m.cd:
			m.cd[c] = 0.0
		m.sirius_energia = 100.0
		if not sim.SK["sirius"].lobo(m):
			sim.SK["sirius"].virar(sim, m)
			m.lock = 0.0
		sim.queue_press(m, k)
		for q in QUADROS_SKILL + (2 if k == "r" else 0):
			_passo_luta()
			await _quadro()
			if _parou():
				return
		_limpar_luta()
	sim.SK["sirius"].zerar(m)


# a arena do Duelo Real só aparece com o duelo valendo, e as bases, onde o ensaio acontece, não deixam começar um
func _duelo(herois: Array) -> void:
	var i := herois.find("anthares")
	if i < 0 or _parou() or Time.get_ticks_msec() > _ate_ms:
		return
	_arrumar("")
	if sim.P.size() < 2:
		sim.P.append(sim.make_team_fighter("anthares", 1, 1))
	var regras = sim.SK["anthares"]
	regras.comecar_duelo(sim, sim.P[i], sim.P[1 if i == 0 else 0])   # quem está na tela é sempre o P[0]
	for q in 3:
		_passo_luta()
		await _quadro()
		if _parou():
			return
	regras.encerrar_duelo(sim, sim.P[i])
	_passo_luta()        # devolve o mapa e a câmera
	await _quadro()
	_limpar_luta()


# o que não vem de skill: escudo, cura, buffs, meteoro, baú, congelado e invisível
func _avulsos() -> void:
	if _parou() or sim.mode == "treino" or Time.get_ticks_msec() > _ate_ms:
		return
	_arrumar("")
	var casos := ["escudo", "buff_dano_t", "buff_vel_t", "regen_t", "frz", "invis_t"]
	for i in casos.size():
		var m = sim.P[i % sim.P.size()]
		m.set(casos[i], 40.0 if casos[i] == "escudo" else 0.5)
	var eu = sim.P[0]
	sim.meteoros = [{"x": eu.x + 40.0, "y": eu.y, "t": 0.0}]
	sim.bau = {"x": eu.x - 60.0, "y": eu.y, "cai": 1.0, "abre": 1.0, "quem": null}   # baú abrindo...
	for q in 3:
		_passo_luta()
		await _quadro()
		if _parou():
			return
	sim.meteoros = []      # o meteoro cai: impacto, cratera e fragmentos
	sim.bau = {}
	sim.bau_fim = {"rar": "lendaria", "n": 1}      # ...e aberto, com a carta e as partículas
	for q in 2:
		_passo_luta()
		await _quadro()


# Disputa das Runas: as três runas e as bases com a câmera alta, já com o anel e o feixe da captura, que na luta
# só aparecem quando alguém canaliza
func _runas() -> void:
	if cena.runas3d == null or _parou():
		return
	cena.runas3d.ensaiar_captura(true)
	cena.cam.position = VISTA_MAPA
	cena.cam.look_at(Vector3.ZERO, Vector3.UP)
	for q in 2:
		await _quadro()
	cena.runas3d.ensaiar_captura(false)


func _limpar_luta() -> void:
	sim.proj.clear()
	sim.proj_visual.limpar()
	sim.areas.clear()
	sim.walls.clear()
	sim.traps.clear()
	sim.pegadas.clear()
	sim.txt.clear()
	sim.in_buf.clear()


func _desfazer() -> void:
	cena.get_viewport().scaling_3d_scale = _antes["escala"]
	AudioServer.set_bus_mute(0, _antes["mudo"])
	Input.mouse_mode = _antes["mouse"]
	if sim.sfx != null:
		sim.sfx.calar()
	cena.vfx_camadas.limpar()
	for no in _mapa_escondido:
		if is_instance_valid(no):
			no.visible = true
	if _parou():
		return
	_limpar_luta()
	sim.meteoros = []
	sim.bau = {}
	sim.bau_fim = {}
	cena.bau3d.esconder()
	sim.desvincular_elenco()
	sim.P = []
	sim.fx = sim.FX.new()
	sim.fx.skills.pele = sim._skin_de
	sim.mode = _antes["modo"]
	sim.state = _antes["estado"]
