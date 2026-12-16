extends Node3D
# JOGO NO MAPA BASE 3D — a simulação de combate de main.gd roda por baixo (menu,
# HUD, cartas, rede iguais) e esta cena desenha a cidade-templo de Pedraluz em 3D:
# prédios com telhado, lutadores em sprite billboard, fog de linha de visão
# (não se vê inimigo atrás de parede), Zona Juízo Celestial circular fechando.
# Abra arena3d/jogo_base.tscn e aperte F6. O desenho do mapa mora em mapa_base.gd.

const MAPA := preload("res://arena3d/mapa_base.gd")
const HeroiVisual3D := preload("res://arena3d/heroi_visual_3d.gd")
const DebugAlinhamento := preload("res://arena3d/debug_alinhamento.gd")
## Altura (m, antes da escala do herói) em que os tiros voam: o peito do modelo. A sombra e a
## colisão continuam no chão, na posição da simulação.
const ALTURA_TIRO_M := 1.0
const LoadingAscensao := preload("res://interface/loading_ascensao.gd")
const VfxPiloto3D := preload("res://arena3d/vfx_piloto_3d.gd")
const SFX := preload("res://mundo/sfx.gd")
const AMBIENTE := preload("res://arena3d/ambiente_arena.gd")
const PPM := 24.0                    # pixels da simulação por metro
const CENTRO := Vector2(468, 334)    # centro da simulação (main.gd CENTER)
# Câmera decidida por Christopher em 14/12/2026: 60 graus, vista afastada (32 m de largura)
# para leitura tipo BAPBAP e herói em escala 1,0, nos dois mapas. Números mandam em
# data/camera.json, constantes são só reserva; o jogador afina zoom e inclinação no F10.
const INCLINACAO := 60.0             # graus da câmera acima do horizonte (90 = topo); 14/12: 60
const LARGURA_CAMERA := 32.0         # largura visível em metros (14/12: 32 m, leitura tipo BAPBAP); slider no F10
const JUICE := preload("res://arena3d/efeitos_juice.gd")
const BUFFS_3D := preload("res://arena3d/buffs_3d.gd")   # buffs do mapa em malha 3D (data/buffs_3d.json)
const METEORO_3D := preload("res://arena3d/meteoro_3d.gd")   # meteoro do evento em 3D (data/meteoro_3d.json)
const BAU_3D := preload("res://arena3d/bau_3d.gd")       # baú de cartas em malha 3D (data/bau_3d.json)
const SELO_ARCANO := preload("res://arena3d/selo_arcano.gd")   # selo procedural do Aion (data/selo_arcano.json)
const SYNTY := preload("res://arena3d/synty_fx.gd")   # Particle FX e Pride Weapons da Synty (fora do repo)
const FOV_GRAUS := 44.0   # perspectiva: abertura horizontal (data/camera.json fov_graus)
const ESCALA_HEROI := 1.0            # escala visual do herói (14/12: 1,0, coerente com portas e casas)
const ZOOM_PADRAO := 0.8             # zoom padrão do jogo (main.gd), referência da rodinha
const ZOOM_FAIXA := 0.10             # a rodinha só ajusta mais ou menos 10 por cento
const OLHAR_MIN := 1.5               # look-ahead mínimo quando a mira está longe
const OLHAR_MAX := 2.0               # look-ahead máximo, para skill de alcance longo
const ALTURA_SPRITE := 1.45          # altura aparente do sprite a 50 graus; escala com o cosseno da inclinação
const MAPA_ILHA := preload("res://arena3d/mapa_ilha.gd")   # Ilha-Templo v2 (padrão); "-- --pedraluz" usa o antigo
const MAPA_MODULAR := preload("res://arena3d/mapa_modular.gd")   # Arena dos Anéis (kit modular próprio): padrão
const RAIO_VISAO := 13.2             # reserva do fog em metros (manda geral.visao_raio do balance.json: 316 px)
# Linha de visão nítida (15/12/2026): parede corta a visão seguindo o contorno,
# fora de visão escuro e limpo. Números em data/visao.json, constantes são reserva.
const CELULA_FOG := 0.75             # tamanho da célula do fog (m): menor, corte mais preciso
const ALFA_NUNCA := 0.88             # fog: lugar nunca visto (força 1,0 no shader)
const ALFA_EXPLORADO := 0.62         # fog: já visto, fora da visão agora

var ambiente   # ambiente_arena.gd
var mapa   # mapa_base.gd (sem tipo p/ chamar os métodos dele)
var _tem_mirante := false   # o mapa tem a mecânica do Mirante (mapa_modular.gd)
var sim
var _debug_alinhamento = null     # F4 (arena3d/debug_alinhamento.gd)
var _partida_do_menu := false   # veio do hub (ASCENSÃO 3D): ao acabar, volta para o hub
var _voltando := false
var cam: Camera3D
var cam_alvo := Vector3.ZERO
static var _cam_cfg := {}
static var _vis_cfg := {}   # data/visao.json (fog e linha de visão)
var _celula_fog := CELULA_FOG
var _raio_visao := -1.0
var inclinacao_override := -1.0      # só para print comparativo de ângulos
var largura_override := -1.0         # só para print comparativo na mesma cena
var corpos: Array = []
var hologramas_aion: Array = []   # clone do Passo Anterior por lutador (modelo do Aion em holograma)
var _holo_cfg := {}               # data/holograma_aion.json (lido uma vez)
var gelo_pool: Array = []
var pilar_pool: Array = []   # pilares de rocha do Atlas (E), forma das rochas da borda
var firmamento_pool: Array = []   # meteoro de ceu da ult do Atlas (R)
var _pilar_cfg := {}         # data/atlas_3d.json -> pilares + cores
var _tex := {}
# heróis 3D (GLB animado no lugar do sprite). Desliga com "-- --sprites" na linha de comando.
var herois_3d := not ("--sprites" in OS.get_cmdline_user_args())
# fog de linha de visão
var _fog_cols := 0
var _fog_lins := 0
var _fog_alfa: Array = []    # alfa atual de cada célula
var _fog_alvo: Array = []    # alfa desejado
var _fog_visto: Array = []   # já foi visto alguma vez
var _fog_mostrado: Array = []  # alfa exibido (suavizado entre vizinhos)
var _fog_t := 0.0
var _fog_visto_por_time := {}  # time -> _fog_visto dele (espectador não herda o explorado do outro)
var _fog_time_atual := -999999
var _fog_objetos: Array = []  # [MeshInstance3D, ShaderMaterial] do mapa, escurecidos pelo fog
# Zona Juízo Celestial: terreno tingido fora, parede cilíndrica, anel dourado
# no chão e anel de destino. A regra mora no ZoneManager; aqui só desenha.
# Orçamento: 4 draw calls, sem partícula e sem textura.
const ZONA_ALTURA := 5.4             # padrão: 3 alturas de herói de referência (1,8 m)
var _zona_terreno: MeshInstance3D
var _zona_parede: MeshInstance3D
var _zona_anel: MeshInstance3D
var _zona_destino: MeshInstance3D
var _zona_terreno_mat: ShaderMaterial
var _zona_mat: ShaderMaterial
var _zona_anel_mat: ShaderMaterial
var _zona_destino_mat: ShaderMaterial
var _zona_faiscas: GPUParticles3D
var _modo_debug := 0   # F3: laboratório de animação (modelo, esqueleto, clay, só ossos)
var carregando := true
var tempos_loading := {}
var _loading
var _cfg_partida := {}
var _loading_inicio := 0
var synty   # arena3d/synty_fx.gd
var juice   # arena3d/efeitos_juice.gd
var _rede := {}            # Ascensão em rede: estado da sala que veio da cena principal
var _rede_espera_t := 0.0  # anfitrião: tempo esperando os convidados carregarem
var _vfx_piloto
var buffs3d   # arena3d/buffs_3d.gd
var meteoro3d   # arena3d/meteoro_3d.gd
var bau3d     # arena3d/bau_3d.gd
var selo_arcano   # arena3d/selo_arcano.gd


func _unhandled_input(event: InputEvent) -> void:
	if carregando:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F4:
		ligar_debug_alinhamento(_debug_alinhamento == null)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_modo_debug = (_modo_debug + 1) % 4
		for corpo in corpos:
			var modelo = corpo.get_node_or_null("Modelo3D")
			if modelo != null and modelo.has_method("definir_modo_debug"):
				modelo.definir_modo_debug(_modo_debug)
		print("Diagnóstico F3: ", ["modelo", "esqueleto", "clay", "só ossos"][_modo_debug])
		get_viewport().set_input_as_handled()


# Qual mapa abre: padrão = Arena dos Anéis (mapa_modular.gd, decisão do Christopher em 14/12);
# "-- --ilha" = Ilha-Templo v2 da build-60; "-- --pedraluz" = cidade antiga. "-- --aneis" continua
# aceito. Para voltar a Ilha como padrão, troque o return final por MAPA_ILHA.new().
static func criar_mapa(args: PackedStringArray):
	if "--pedraluz" in args:
		return MAPA.new()
	if "--ilha" in args:
		return MAPA_ILHA.new()
	return MAPA_MODULAR.new()


func _ready() -> void:
	_loading_inicio = Time.get_ticks_msec()
	if Engine.has_meta("arena3d_partida"):
		_cfg_partida = Engine.get_meta("arena3d_partida")
		Engine.remove_meta("arena3d_partida")
		_partida_do_menu = true
	_loading = LoadingAscensao.new()
	add_child(_loading)
	_loading.voltar.connect(_voltar_loading)
	_carregar_ascensao()


func _voltar_loading() -> void:
	if not _cfg_partida.is_empty():
		Engine.set_meta("arena3d_volta", _cfg_partida)
	get_tree().change_scene_to_file("res://main.tscn")


func _etapa(nome: String, feitas: int) -> void:
	if _loading != null:
		_loading.definir(nome, feitas, 7)


func _marcar_etapa(chave: String, inicio: int) -> void:
	tempos_loading[chave] = Time.get_ticks_msec() - inicio
	print("[loading] %s: %d ms" % [chave, tempos_loading[chave]])


func _aguardar_frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _carregar_ascensao() -> void:
	# Primeiro a tela aparece. Só depois começa o trabalho pesado.
	await _aguardar_frames(2)
	var t := Time.get_ticks_msec()
	_etapa("Construindo o mapa", 0)
	await _aguardar_frames(1)
	mapa = criar_mapa(OS.get_cmdline_user_args())
	_tem_mirante = mapa.has_method("revela_mirante")
	add_child(mapa)
	if mapa.has_method("construir_async"):
		await mapa.construir_async()
	else:
		mapa.construir()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE if perspectiva() else Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = _cam_num("largura_m", LARGURA_CAMERA)
	cam.fov = _cam_num("fov_graus", FOV_GRAUS)
	cam.far = 260.0
	add_child(cam)
	# ambiência (grade, vinheta, fog, sol, água/lava/gelo, poeira); F10 abre os sliders
	ambiente = AMBIENTE.new()
	add_child(ambiente)
	ambiente.montar(mapa, cam)
	for i in range(12):
		var b := _criar_corpo()
		b.visible = false
		corpos.append(b)
	_criar_fog()
	_criar_zona()
	_vfx_piloto = VfxPiloto3D.new()
	add_child(_vfx_piloto)
	# escudo / cura / buff próprios + fogo, acerto, fumaça e brilhos (Crisp Juice, se presente)
	juice = JUICE.new()
	add_child(juice)
	juice.acender_lava(mapa)
	# packs Synty comprados (só na build completa; ver arena3d/synty_fx.gd)
	synty = SYNTY.new()
	synty.name = "SyntyFx"
	add_child(synty)
	synty.preparar(self)
	_marcar_etapa("mapa", t)

	t = Time.get_ticks_msec()
	_etapa("Preparando a simulação", 1)
	await _aguardar_frames(1)
	SFX.adiar_scan = true
	sim = load("res://main.gd").new()
	sim.name = "Sim"   # nome fixo: as chamadas de rede (Ascensão em LAN) acham o mesmo nó nos dois PCs
	sim.render3d = true
	sim.HALF3D = Vector2(mapa.larg, mapa.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	sim.obstacles = mapa.retangulos_obstaculo(PPM, CENTRO)
	sim.obstacles_tiro = mapa.retangulos_tiro(PPM, CENTRO)
	sim.spawns_mapa = _pontos_px(mapa.spawns())
	if mapa.has_method("spawns_de_time"):
		sim.spawns_times_mapa = _pontos_px(mapa.spawns_de_time())
	sim.los_mapa = Callable(self, "_time_enxerga")
	sim.proj3d = func(x: float, y: float, h: float) -> Vector2:
		return cam.unproject_position(_mundo(x, y) + Vector3(0, h, 0))
	sim.mira3d = Callable(self, "_mira_mouse")   # perspectiva: raio exato do mouse até o chão
	sim.ancora_pose = Callable(self, "_ancora_pose")
	sim.centro_pose = Callable(self, "_centro_pose")
	sim.altura_tiro_m = ALTURA_TIRO_M * escala_heroi()
	sim.buffs_3d = true
	add_child(sim)
	buffs3d = BUFFS_3D.new()
	buffs3d.name = "Buffs3D"
	add_child(buffs3d)
	buffs3d.preparar(_mundo, float(sim.buffs_cfg().get("raio_coleta", 40.0)))
	meteoro3d = METEORO_3D.new()
	meteoro3d.name = "Meteoro3D"
	add_child(meteoro3d)
	meteoro3d.preparar(_mundo)
	bau3d = BAU_3D.new()
	bau3d.name = "Bau3D"
	add_child(bau3d)
	bau3d.preparar(_mundo, sim.ccfg("bau_raio", 34.0), sim.ccfg("bau_segundos_para_abrir", 2.5))
	selo_arcano = SELO_ARCANO.new()
	selo_arcano.name = "SeloArcano"
	add_child(selo_arcano)
	sim.set_process(false)
	sim.set_process_input(false)
	sim.set_process_unhandled_input(false)
	sim.obs_draw = mapa.moitas_obs(PPM, CENTRO)
	process_priority = 100
	_atualizar_camera(1.0)
	_marcar_etapa("simulacao", t)

	t = Time.get_ticks_msec()
	_etapa("Montando a partida", 2)
	await _aguardar_frames(1)
	if _partida_do_menu:
		var cfg := _cfg_partida
		sim.acc_name = str(cfg.get("acc_name", ""))
		sim.f_name = str(cfg.get("f_name", ""))
		sim.acc_title = str(cfg.get("acc_title", ""))
		sim.favs = cfg.get("favs", [])
		sim.is_adm = bool(cfg.get("is_adm", false))
		sim.my_cls = str(cfg.get("my_cls", sim.my_cls))
		sim.diff = int(cfg.get("diff", sim.diff))
		sim.ffa_n = int(cfg.get("ffa_n", sim.ffa_n))
		sim.ffa_duplas = bool(cfg.get("ffa_duplas", false))
		sim.my_pocao = str(cfg.get("my_pocao", sim.my_pocao))
		sim.modo3d = true
		sim.mode = str(cfg.get("mode", "ffa"))
		sim.match_vs = str(cfg.get("match_vs", "bots"))
		sim.foe_cls = cfg.get("foe_cls", [])
		sim.ally_cls = cfg.get("ally_cls", [])
		sim.enemy_cls = str(cfg.get("enemy_cls", sim.enemy_cls))
		sim.refresh_profile()
		if Engine.has_meta("arena3d_rede"):
			# ASCENSÃO EM REDE: a sala veio junto; quem começa a partida é o anfitrião, quando
			# todos tiverem carregado (rede/net.gd c_pronto3d / start)
			_rede = Engine.get_meta("arena3d_rede")
			Engine.remove_meta("arena3d_rede")
			sim.net.restaurar(_rede)
			sim.match_vs = "jogadores"
			sim.lan_open = false
			sim.state = "rede"   # esperando o anfitrião começar (não é hub/login, senão a cena volta)
		else:
			sim.pick_teams()
			sim.begin()
		sim.sync_text_inputs()
	_marcar_etapa("partida", t)

	t = Time.get_ticks_msec()
	_etapa("Carregando os heróis", 3)
	await _aguardar_frames(1)
	_preaquecer_herois()
	_marcar_etapa("herois_glb_texturas", t)

	t = Time.get_ticks_msec()
	_etapa("Preparando o áudio", 4)
	await _aguardar_frames(1)
	await _preaquecer_audio()
	_marcar_etapa("audio", t)

	t = Time.get_ticks_msec()
	_etapa("Aquecendo shaders e renderização", 5)
	await _aguardar_frames(1)
	await _preaquecer_renderizacao()
	_marcar_etapa("shaders_primeira_renderizacao", t)

	t = Time.get_ticks_msec()
	_etapa("Confirmando spawn e rede", 6)
	await _aguardar_frames(1)
	var erro := _validar_spawn_rede()
	_marcar_etapa("spawn_rede", t)
	if erro != "":
		_loading.mostrar_erro(erro)
		return

	_etapa("Pronto", 7)
	await _aguardar_frames(2)
	tempos_loading["total"] = Time.get_ticks_msec() - _loading_inicio
	print("[loading] total: %d ms, etapas: %s" % [tempos_loading["total"], JSON.stringify(tempos_loading)])
	carregando = false
	sim.set_process(true)
	sim.set_process_input(true)
	sim.set_process_unhandled_input(true)
	if _loading != null:
		_loading.queue_free()
		_loading = null
	if not _rede.is_empty() and sim.net.role == "client":
		sim.net.c_pronto3d.rpc_id(1)


# Ascensão em rede, anfitrião: começa quando todos os convidados carregaram (ou após 40 s)
func _rede_passo(dt: float) -> void:
	if _rede.is_empty() or carregando or sim.net.role != "host" or sim.net.in_match or sim.state == "over":
		return
	if not _rede.get("comecou", false):
		_rede_espera_t += dt
		if sim.net.todos_prontos_3d() or _rede_espera_t > 40.0:
			_rede["comecou"] = true
			sim.net.prontos_3d = {}
			var err: String = sim.net.start()
			if err != "":
				push_warning("Ascensão em rede: " + err)


func _preaquecer_herois() -> void:
	if sim == null or sim.P.is_empty():
		return
	_garantir_loot()
	for i in range(mini(corpos.size(), sim.P.size())):
		corpos[i].visible = true
		_sincronizar_corpo(corpos[i], sim.P[i], 0.016)


func _preaquecer_audio() -> void:
	if sim == null:
		return
	if sim.sfx != null and sim.sfx.has_method("scan_files_async"):
		await sim.sfx.scan_files_async()
	SFX.adiar_scan = false
	if sim.sfx != null and sim.sfx.has_method("preaquecer_essenciais"):
		sim.sfx.preaquecer_essenciais(8)
	if sim.music != null and sim.music.has_method("load_track"):
		sim.music.load_track("combate")
		sim.music.load_track("selecao")


func _preaquecer_renderizacao() -> void:
	_atualizar_camera(1.0)
	_atualizar_zona()
	_passo_fog()
	_suavizar_fog(0.1)
	_preaquecer_herois()
	var aquecedores: Array = []
	# Shaders que podem aparecer no meio da luta entram uma vez na tela,
	# atrás da loading opaca, para compilar antes do primeiro uso.
	for caminho in ["res://shaders/terreno_vivo.gdshader", "res://shaders/contato_kit.gdshader", "res://shaders/fog_reel.gdshader", "res://shaders/ilha.gdshader", "res://shaders/liquido.gdshader", "res://shaders/zona.gdshader", "res://shaders/zona_anel.gdshader", "res://shaders/zona_juizo.gdshader", "res://shaders/zona_superficie.gdshader", "res://shaders/zona_terreno.gdshader"]:
		if not ResourceLoader.exists(caminho):
			continue
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.35, 0.35)
		mi.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = load(caminho)
		mi.material_override = mat
		mi.position = cam_alvo + Vector3(-2.0 + aquecedores.size() * 0.5, 0.25, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		aquecedores.append(mi)
	await _aguardar_frames(4)
	for mi in aquecedores:
		mi.queue_free()
	# Arena dos Anéis: passa a câmera pelos quadrantes (água, lava, gelo, anel externo e
	# cachoeiras) atrás da loading, para o terreno vivo e a ambiência compilarem agora
	if mapa != null and "materiais_vivos" in mapa and not mapa.materiais_vivos.is_empty():
		var volta := cam.global_transform
		var pr := deg_to_rad(_cam_num("inclinacao_graus", INCLINACAO))
		for a in [Vector3(-26, 0, -26), Vector3(26, 0, -26), Vector3(-26, 0, 26), Vector3(26, 0, 26), Vector3(0, 0, 28), Vector3(0, 0, -40)]:
			cam.position = a + Vector3(0, sin(pr) * 46.0, cos(pr) * 46.0)
			cam.look_at(a, Vector3.UP)
			await RenderingServer.frame_post_draw
		cam.global_transform = volta


func _validar_spawn_rede() -> String:
	if sim == null:
		return "A simulação não carregou."
	if _partida_do_menu and sim.P.is_empty() and _rede.is_empty() and sim.state != "vs":
		return "Nenhum lutador entrou na partida."
	for m in sim.P:
		if not is_finite(m.x) or not is_finite(m.y):
			return "Um spawn nasceu em posição inválida."
	# Ascension contra bots não abre rede. Se houver sala, o host continua mandando.
	if sim.net != null and sim.net.role == "client" and not sim.net.in_match and _rede.is_empty():
		return "A conexão com a sala caiu durante o carregamento."
	if not _rede.is_empty() and (sim.multiplayer.multiplayer_peer == null or sim.multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		return "A conexão com a sala caiu durante o carregamento."
	return ""


func _pontos_px(pontos: Array) -> Array:
	var out: Array = []
	for p in pontos:
		out.append(CENTRO + Vector2(float(p[0]), float(p[1])) * PPM)
	return out


## Mapeamento exato chão da simulação -> canvas do main.gd (câmera ortográfica = afim).
## projetar(x, y) devolve o ponto na JANELA. O canvas do jogo já é deslocado por scr_off
## (main.gd fit_screen centraliza a interface de 960x600), então o desenho no chão (seta,
## mira, áreas) e a mira do mouse (get_local_mouse_position) precisam descontar scr_off.
## Sem isso tudo que é desenhado no chão saía scr_off para a direita (53 px no 16:9 = 106 px
## em 1080p) e a mira do mouse errava ~1,3 m para a esquerda.
## Chão da simulação -> tela. A câmera em perspectiva não é afim, então a aproximação
## linear é tirada EM VOLTA de `foco` (o herói que a câmera segue): ali o desenho 2D (tiros,
## áreas, telegrafias) cai exatamente em cima do modelo 3D. Antes era tirada no canto (0, 0)
## do mapa e o erro crescia com a distância (skills "saindo de outro lugar").
static func transformacao_chao(projetar: Callable, scr_off: Vector2, foco := Vector2.ZERO) -> Transform2D:
	var o: Vector2 = projetar.call(foco.x, foco.y)
	var ax: Vector2 = (projetar.call(foco.x + 50.0, foco.y) - projetar.call(foco.x - 50.0, foco.y)) / 100.0
	var ay: Vector2 = (projetar.call(foco.x, foco.y + 50.0) - projetar.call(foco.x, foco.y - 50.0)) / 100.0
	return Transform2D(ax, ay, o - ax * foco.x - ay * foco.y - scr_off)


# pixel da simulação -> posição 3D no chão
func _mundo(x: float, y: float) -> Vector3:
	return Vector3((x - CENTRO.x) / PPM, 0.0, (y - CENTRO.y) / PPM)


# numeros da camera moram em data/camera.json (regra do projeto: numero de
# ajuste fora do codigo). Constantes acima sao so reserva.
static func _cam_num(chave: String, reserva: float) -> float:
	if _cam_cfg.is_empty() and FileAccess.file_exists("res://data/camera.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/camera.json"))
		_cam_cfg = d if d is Dictionary else {}
	return float(_cam_cfg.get(chave, reserva))


# números do fog em data/visao.json (regra do projeto: ajuste fora do código)
static func _vis_num(chave: String, reserva: float) -> float:
	if _vis_cfg.is_empty() and FileAccess.file_exists("res://data/visao.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/visao.json"))
		_vis_cfg = d if d is Dictionary else {}
	return float(_vis_cfg.get(chave, reserva))


# raio do fog com fonte unica: data/balance.json geral.visao_raio em px da
# simulacao, o mesmo numero que main.gd seen_by usa no host. Tela e host
# nao podem divergir, senao a tela esconde o que o host mandou ou o contrario.
func raio_visao_m() -> float:
	if _raio_visao < 0.0:
		_raio_visao = RAIO_VISAO
		if FileAccess.file_exists("res://data/balance.json"):
			var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
			if d is Dictionary:
				var px := float(d.get("geral", {}).get("visao_raio", RAIO_VISAO * PPM))
				_raio_visao = px / PPM
	return _raio_visao


func _modelo_do_lutador(m):
	if sim == null:
		return null
	var i: int = sim.P.find(m)
	if i < 0 or i >= corpos.size():
		return null
	var modelo = corpos[i].get_node_or_null("Modelo3D")
	return modelo if modelo != null and modelo.visible else null


func _ancora_pose(m) -> Vector2:
	var modelo = _modelo_do_lutador(m)
	if modelo == null or cam == null:
		return Vector2.INF
	return cam.unproject_position(modelo.centro_pose_global() + Vector3.UP * 0.32 * escala_heroi()) - sim.scr_off


func _centro_pose(m) -> Vector2:
	var modelo = _modelo_do_lutador(m)
	if modelo == null:
		return Vector2.INF
	var c: Vector3 = modelo.centro_pose_global()
	return CENTRO + Vector2(c.x, c.z) * PPM


func _metros(m) -> Vector2:
	return Vector2((m.x - CENTRO.x) / PPM, (m.y - CENTRO.y) / PPM)


# ------------------------------------------------------------------ fog: quem enxerga quem
# Ligado em sim.los_mapa: main.gd (seen_by) só mostra o inimigo se isto der true.
# Vale para o jogador (corpo, barra de vida, seta fora da tela) e para os bots
# (não miram através de parede). Apanhar/bater revela por reveal_t (combate.gd),
# Parede alta corta sempre, mesmo de perto: atrás dela o inimigo some inteiro.
func _time_enxerga(time: int, o) -> bool:
	if o.lyra_marca_t > 0.0 and o.lyra_marca_time == time and o.invis_t <= 0.0:
		return true
	for tr in sim.traps:
		if tr["o"].team == time and float(tr["t"]) > float(tr.get("arm", 0.6)) \
				and Vector2(o.x, o.y).distance_to(Vector2(float(tr["x"]), float(tr["y"]))) \
				< float(tr.get("visao_raio", 0.0)):
			return true
	var alvo := _metros(o)
	var raio := raio_visao_m()
	for a in sim.P:
		if a.team != time or a.hp <= 0.0:
			continue
		var de := _metros(a)
		var d := de.distance_to(alvo)
		if d <= raio and mapa.linha_visao_livre(de, alvo):
			return true
		if _tem_mirante and mapa.revela_mirante(de, alvo):
			return true   # mecânica do Mirante (mapa modular): vê por cima das paredes
	return false


var _fog_img: Image
var _fog_tex: ImageTexture


# Fade da borda da visão, leitura tipo BAPBAP: 0 bem dentro do raio, 1 bem
# fora, degradê suave de fade_m metros centrado no raio, sem círculo duro
# desenhado. É só visual: quem enxerga quem continua no raio seco do
# balance.json. Parede não entra aqui, atrás dela a força é 1 direto, corte
# nítido seguindo o contorno. Número em data/visao.json fade_borda_m.
static func forca_fog(distancia: float, raio: float, fade_m: float) -> float:
	var metade := maxf(0.1, fade_m) * 0.5
	return smoothstep(raio - metade, raio + metade, distancia)


func _criar_fog() -> void:
	_celula_fog = maxf(0.25, _vis_num("celula_m", CELULA_FOG))
	_fog_cols = int(ceil(mapa.larg / _celula_fog))
	_fog_lins = int(ceil(mapa.prof / _celula_fog))
	for l in range(_fog_lins):
		for c in range(_fog_cols):
			_fog_alfa.append(_vis_num("alfa_nunca", ALFA_NUNCA))
			_fog_alvo.append(_vis_num("alfa_nunca", ALFA_NUNCA))
			_fog_visto.append(false)
			_fog_mostrado.append(_vis_num("alfa_nunca", ALFA_NUNCA))
	_fog_img = Image.create(_fog_cols, _fog_lins, false, Image.FORMAT_RGBA8)
	_fog_img.fill(Color(0.03, 0.04, 0.10, _vis_num("alfa_nunca", ALFA_NUNCA)))
	_fog_tex = ImageTexture.create_from_image(_fog_img)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/fog_reel.gdshader")
	mat.set_shader_parameter("fog_tex", _fog_tex)
	mat.set_shader_parameter("alfa_max", _vis_num("alfa_nunca", ALFA_NUNCA))
	mat.set_shader_parameter("escurecer", _vis_num("escurecer", 0.74))
	mat.set_shader_parameter("tirar_cor", _vis_num("tirar_cor", 0.8))
	mat.set_shader_parameter("suave", _vis_num("suave_celulas", 0.35))
	mat.set_shader_parameter("ondula", _vis_num("ondula", 0.0))
	mat.render_priority = 1
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(mapa.larg, mapa.prof)
	mi.mesh = plano
	mi.material_override = mat
	mi.position = Vector3(0, 0.18, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_registrar_objetos_fog()


# O plano de fog é rente ao chão e não cobre a parte alta de casa, pedra e
# árvore. Cada objeto 3D do mapa ganha um overlay que escurece o modelo inteiro
# conforme a célula de fog da base dele, igual ao chão embaixo.
func _registrar_objetos_fog() -> void:
	_fog_objetos.clear()
	if mapa == null:
		return
	for no in mapa.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.material_overlay != null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/fog_objeto.gdshader")
		mat.render_priority = 2
		mi.material_overlay = mat
		_fog_objetos.append([mi, mat])


func _atualizar_objetos_fog() -> void:
	var alfa_nunca := maxf(0.01, _vis_num("alfa_nunca", ALFA_NUNCA))
	var teto := _vis_num("escurecer", 0.42)
	for par in _fog_objetos:
		var mi := par[0] as MeshInstance3D
		if not is_instance_valid(mi):
			continue
		var pos := mi.global_position
		var c := clampi(int(floor((pos.x + mapa.larg * 0.5) / _celula_fog)), 0, _fog_cols - 1)
		var l := clampi(int(floor((pos.z + mapa.prof * 0.5) / _celula_fog)), 0, _fog_lins - 1)
		var k := clampf(float(_fog_alvo[l * _fog_cols + c]) / alfa_nunca, 0.0, 1.0)
		(par[1] as ShaderMaterial).set_shader_parameter("forca", k * teto)


func _centro_celula(c: int, l: int) -> Vector2:
	return Vector2(-mapa.larg * 0.5 + (c + 0.5) * _celula_fog,
		-mapa.prof * 0.5 + (l + 0.5) * _celula_fog)


# recalcula o que o time do ponto de vista vê (10x por segundo; o alfa suaviza por frame).
# Morto assistindo outro lutador, o time é o dele: fog igualzinha à que ele vê, com o
# explorado guardado por time para não vazar o que o seu time já tinha visto.
func _passo_fog() -> void:
	if sim.P.is_empty():
		return
	var time: int = sim.visao_time()
	var trocou_time := time != _fog_time_atual
	if trocou_time:
		if _fog_time_atual != -999999:
			_fog_visto_por_time[_fog_time_atual] = _fog_visto
		_fog_visto = _fog_visto_por_time.get(time, [])
		if _fog_visto.size() != _fog_cols * _fog_lins:
			_fog_visto = []
			_fog_visto.resize(_fog_cols * _fog_lins)
			_fog_visto.fill(false)
		_fog_time_atual = time
	var olhos: Array = []
	for a in sim.P:
		if a.team == time and a.hp > 0.0:
			olhos.append(_metros(a))
	# armadilha da Lyra e sensor local: olho extra no ponto dela, raio menor
	var olhos_sensor: Array = []
	for tr in sim.traps:
		if tr["o"].team == time and float(tr["t"]) > float(tr.get("arm", 0.6)):
			olhos_sensor.append([Vector2((float(tr["x"]) - CENTRO.x) / PPM,
				(float(tr["y"]) - CENTRO.y) / PPM),
				float(tr.get("visao_raio", 170.0)) / PPM])
	var raio := raio_visao_m()
	var alfa_nunca := _vis_num("alfa_nunca", ALFA_NUNCA)
	var alfa_explorado := _vis_num("alfa_explorado", ALFA_EXPLORADO)
	var fade_m := _vis_num("fade_borda_m", 5.0)
	var alcance := raio + fade_m * 0.5   # o degradê passa um pouco do raio, só visual
	# tudo começa fora de visão; só a caixa em volta de cada olho testa linha de
	# visão (célula menor sem custo de varrer o mapa inteiro 10x por segundo)
	for i in range(_fog_cols * _fog_lins):
		_fog_alvo[i] = alfa_explorado if _fog_visto[i] else alfa_nunca
	for olho_v in olhos:
		var olho: Vector2 = olho_v
		var c0 := clampi(int(floor((olho.x - alcance + mapa.larg * 0.5) / _celula_fog)), 0, _fog_cols - 1)
		var c1 := clampi(int(floor((olho.x + alcance + mapa.larg * 0.5) / _celula_fog)), 0, _fog_cols - 1)
		var l0 := clampi(int(floor((olho.y - alcance + mapa.prof * 0.5) / _celula_fog)), 0, _fog_lins - 1)
		var l1 := clampi(int(floor((olho.y + alcance + mapa.prof * 0.5) / _celula_fog)), 0, _fog_lins - 1)
		for l in range(l0, l1 + 1):
			for c in range(c0, c1 + 1):
				var i := l * _fog_cols + c
				if float(_fog_alvo[i]) == 0.0:
					continue
				var centro := _centro_celula(c, l)
				var d := olho.distance_to(centro)
				if d > alcance:
					continue
				# parede corta seco: sem linha livre, força cheia mesmo colado nela.
				# Com linha livre, a força é o degradê da distância, sem círculo duro.
				if mapa.linha_visao_livre(olho, centro) \
						or (_tem_mirante and mapa.revela_mirante(olho, centro)):
					if d <= raio:
						_fog_visto[i] = true
					var base := alfa_explorado if _fog_visto[i] else alfa_nunca
					_fog_alvo[i] = minf(float(_fog_alvo[i]), base * forca_fog(d, raio, fade_m))
	for sensor in olhos_sensor:
		var olho_s: Vector2 = sensor[0]
		var raio_s: float = sensor[1]
		var sc0 := clampi(int(floor((olho_s.x - raio_s + mapa.larg * 0.5) / _celula_fog)), 0, _fog_cols - 1)
		var sc1 := clampi(int(floor((olho_s.x + raio_s + mapa.larg * 0.5) / _celula_fog)), 0, _fog_cols - 1)
		var sl0 := clampi(int(floor((olho_s.y - raio_s + mapa.prof * 0.5) / _celula_fog)), 0, _fog_lins - 1)
		var sl1 := clampi(int(floor((olho_s.y + raio_s + mapa.prof * 0.5) / _celula_fog)), 0, _fog_lins - 1)
		for l in range(sl0, sl1 + 1):
			for c in range(sc0, sc1 + 1):
				var i := l * _fog_cols + c
				if float(_fog_alvo[i]) == 0.0:
					continue
				if olho_s.distance_to(_centro_celula(c, l)) <= raio_s:
					_fog_visto[i] = true
					_fog_alvo[i] = 0.0
	if trocou_time:
		for i in range(_fog_cols * _fog_lins):
			_fog_alfa[i] = _fog_alvo[i]
			_fog_mostrado[i] = -1.0   # força redesenhar a textura já neste quadro
	_atualizar_objetos_fog()

func _suavizar_fog(dt: float) -> void:
	var k := minf(1.0, dt * 9.0)
	var mudou := false
	for l in range(_fog_lins):
		for c in range(_fog_cols):
			var i := l * _fog_cols + c
			_fog_alfa[i] = lerpf(float(_fog_alfa[i]), float(_fog_alvo[i]), k)
			if absf(float(_fog_alfa[i]) - float(_fog_mostrado[i])) > 0.004:
				_fog_mostrado[i] = _fog_alfa[i]
				_fog_img.set_pixel(c, l, Color(0.03, 0.04, 0.10, float(_fog_alfa[i])))
				mudou = true
	if mudou:
		_fog_tex.update(_fog_img)


# ------------------------------------------------------------------ Zona Juízo Celestial
func _criar_zona() -> void:
	# Terreno fora da zona: plano com máscara radial, abaixo do fog e dos heróis.
	_zona_terreno_mat = ShaderMaterial.new()
	_zona_terreno_mat.shader = load("res://shaders/zona_terreno.gdshader")
	_zona_terreno_mat.set_shader_parameter("tamanho_m", Vector2(mapa.larg, mapa.prof))
	_zona_terreno_mat.render_priority = 2
	_zona_terreno = MeshInstance3D.new()
	var plano_mapa := PlaneMesh.new()
	plano_mapa.size = Vector2(mapa.larg, mapa.prof)
	_zona_terreno.mesh = plano_mapa
	_zona_terreno.material_override = _zona_terreno_mat
	_zona_terreno.position = Vector3(0, 0.11, 0)  # acima do piso das pontes (0,08 m)
	_zona_terreno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_zona_terreno.visible = false
	add_child(_zona_terreno)
	# Parede: um cilindro aberto com shader procedural, topo vivo fluindo para cima.
	_zona_mat = ShaderMaterial.new()
	_zona_mat.shader = load("res://shaders/zona_juizo.gdshader")
	_zona_mat.set_shader_parameter("altura", ZONA_ALTURA)
	_zona_mat.render_priority = 3
	_zona_parede = MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 1.0
	cilindro.bottom_radius = 1.0
	cilindro.height = ZONA_ALTURA
	cilindro.radial_segments = 96
	cilindro.rings = 1
	cilindro.cap_top = false
	cilindro.cap_bottom = false
	_zona_parede.mesh = cilindro
	_zona_parede.material_override = _zona_mat
	_zona_parede.position = Vector3(0, ZONA_ALTURA * 0.5, 0)
	_zona_parede.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_zona_parede.visible = false
	add_child(_zona_parede)
	# Fio branco e dourado contínuo no chão, exatamente sobre a borda da regra.
	_zona_anel_mat = ShaderMaterial.new()
	_zona_anel_mat.shader = load("res://shaders/zona_anel.gdshader")
	_zona_anel_mat.set_shader_parameter("cor", Color(1.0, 0.82, 0.38, 0.96))
	_zona_anel_mat.set_shader_parameter("nucleo_m", 0.12)
	_zona_anel_mat.set_shader_parameter("faixa_m", 0.30)
	_zona_anel_mat.render_priority = 3
	_zona_anel = _criar_anel_zona(_zona_anel_mat, 0.24)
	# Destino final: anel tracejado e discreto, acende no aviso e durante o fechamento.
	_zona_destino_mat = ShaderMaterial.new()
	_zona_destino_mat.shader = load("res://shaders/zona_anel.gdshader")
	_zona_destino_mat.set_shader_parameter("cor", Color(1.0, 0.9, 0.55, 0.55))
	_zona_destino_mat.set_shader_parameter("nucleo_m", 0.08)
	_zona_destino_mat.set_shader_parameter("faixa_m", 0.22)
	_zona_destino_mat.set_shader_parameter("tracejado", 1.0)
	_zona_destino_mat.render_priority = 3
	_zona_destino = _criar_anel_zona(_zona_destino_mat, 0.26)
	_criar_faiscas_zona()

# Faíscas subindo da borda da zona: um emissor em anel que acompanha o raio.
# Quantidade em data/balance.json, bloco zona, faiscas_quantidade.
func _criar_faiscas_zona() -> void:
	_zona_faiscas = GPUParticles3D.new()
	_zona_faiscas.amount = 140
	_zona_faiscas.lifetime = 1.1
	_zona_faiscas.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.25
	pm.emission_ring_radius = 1.0
	pm.emission_ring_inner_radius = 0.98
	pm.direction = Vector3.UP
	pm.spread = 18.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.35, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.1
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.9, 0.65, 0.95))
	grad.set_color(1, Color(1.0, 0.45, 0.6, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_zona_faiscas.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2.2, 1.8, 1.2, 1.0)  # HDR: entra no bloom
	q.material = m
	_zona_faiscas.draw_pass_1 = q
	_zona_faiscas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_zona_faiscas.visible = false
	add_child(_zona_faiscas)


func _criar_anel_zona(mat: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.0, 2.0)
	mi.mesh = plano
	mi.material_override = mat
	mi.position = Vector3(0, y, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi

func _atualizar_zona() -> void:
	var mostrar: bool = sim.mode in ["ffa", "3x3"] and sim.state in ["play", "over"]
	var estado: Dictionary = sim.zona_estado()
	var raio: float = float(estado["raio_m"])
	var raio_destino: float = sim.zone_manager.raio_em(minf(sim.zone_manager.duracao_total, sim.zone_manager.tempo + 10.0)) / PPM
	var centro_m: Vector2 = estado["centro_m"]
	var cfg: Dictionary = sim.BAL.get("zona", {})
	var altura := float(cfg.get("parede_altura_m", ZONA_ALTURA))
	var aviso: bool = mostrar and (bool(estado["avisando"]) or bool(estado["pulsando_para_fase"]))
	var fechando: bool = mostrar and bool(estado["fechando"])
	var urgencia := clampf(1.0 - sim.zone_k, 0.0, 1.0)
	var pulso := 0.92 + 0.08 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 1.05)
	_zona_terreno.visible = mostrar
	_zona_parede.visible = mostrar and raio > 0.0
	_zona_anel.visible = mostrar and raio > 0.0
	_zona_destino.visible = false  # sem segunda fronteira ambígua
	if _zona_faiscas != null:
		_zona_faiscas.visible = mostrar and raio > 0.0
		_zona_faiscas.amount = maxi(1, int(cfg.get("faiscas_quantidade", 140)))
	if not mostrar:
		# O parâmetro global persiste entre rodadas e modos.
		RenderingServer.global_shader_parameter_set("zona_cor_forca", 0.0)
		return
	_zona_parede.position = Vector3(centro_m.x, altura * 0.5, centro_m.y)
	if raio > 0.0:
		_zona_parede.scale = Vector3(raio, altura / ZONA_ALTURA, raio)
	_zona_anel.position = Vector3(centro_m.x, 0.24, centro_m.y)
	if _zona_faiscas != null and raio > 0.0:
		_zona_faiscas.position = Vector3(centro_m.x, 0.3, centro_m.y)
		_zona_faiscas.scale = Vector3(raio, 1.0, raio)
	_zona_anel.scale = Vector3(raio + float(cfg.get("anel_halo_m", 1.6)) + 0.3, 1.0, raio + float(cfg.get("anel_halo_m", 1.6)) + 0.3)
	_zona_destino.position = Vector3(centro_m.x, 0.26, centro_m.y)
	_zona_destino.scale = Vector3(raio_destino + 0.3, 1.0, raio_destino + 0.3)
	RenderingServer.global_shader_parameter_set("zona_centro_m", centro_m)
	RenderingServer.global_shader_parameter_set("zona_raio_m", raio)
	RenderingServer.global_shader_parameter_set("zona_cor_forca", float(cfg.get("superficie_forca", 0.46)))
	var cor_overlay: Array = cfg.get("overlay_cor", [0.78, 0.22, 0.52])
	var cor_vec := Vector3(float(cor_overlay[0]), float(cor_overlay[1]), float(cor_overlay[2]))
	RenderingServer.global_shader_parameter_set("zona_cor", cor_vec)
	_zona_terreno_mat.set_shader_parameter("cor_overlay", cor_vec)
	_zona_terreno_mat.set_shader_parameter("centro_m", centro_m)
	_zona_terreno_mat.set_shader_parameter("raio_m", raio)
	_zona_terreno_mat.set_shader_parameter("escurecer", float(cfg.get("terreno_escurecer", 0.25)))
	_zona_terreno_mat.set_shader_parameter("dessaturar", float(cfg.get("terreno_dessaturar", 0.20)))
	_zona_terreno_mat.set_shader_parameter("tingir_violeta", float(cfg.get("terreno_tingir_violeta", 0.15)))
	_zona_terreno_mat.set_shader_parameter("fechando", 1.0 if aviso or fechando else 0.0)
	_zona_terreno_mat.set_shader_parameter("urgencia", urgencia)
	_zona_mat.set_shader_parameter("altura", ZONA_ALTURA)
	_zona_mat.set_shader_parameter("opacidade_media", float(cfg.get("parede_opacidade_media", 0.28)))
	_zona_mat.set_shader_parameter("opacidade_maxima", float(cfg.get("parede_opacidade_maxima", 0.65)))
	_zona_anel_mat.set_shader_parameter("nucleo_m", float(cfg.get("anel_nucleo_m", 0.12)))
	_zona_anel_mat.set_shader_parameter("faixa_m", float(cfg.get("anel_faixa_m", 0.30)))
	_zona_anel_mat.set_shader_parameter("escala_m", raio + float(cfg.get("anel_halo_m", 1.6)) + 0.3)
	_zona_destino_mat.set_shader_parameter("escala_m", raio_destino + 0.3)
	_zona_anel_mat.set_shader_parameter("raio_m", raio)
	_zona_destino_mat.set_shader_parameter("raio_m", raio_destino)
	_zona_mat.set_shader_parameter("urgencia", urgencia)
	_zona_mat.set_shader_parameter("fechando", 1.0 if aviso or fechando else 0.0)
	var pulso_fase := 0.9 if bool(estado["pulsando_para_fase"]) else 0.0
	_zona_anel_mat.set_shader_parameter("glow", float(cfg.get("anel_glow", 0.6)) * pulso)
	_zona_anel_mat.set_shader_parameter("halo_m", float(cfg.get("anel_halo_m", 1.6)))
	# Faixa luminosa no relevo: mesmo material das superfícies do mapa.
	if mapa != null and mapa.get("_mat_zona_superficie") != null:
		var sup: ShaderMaterial = mapa.get("_mat_zona_superficie")
		sup.set_shader_parameter("borda_m", float(cfg.get("borda_relevo_m", 0.55)))
		sup.set_shader_parameter("borda_forca", float(cfg.get("borda_relevo_forca", 1.0)) * float(cfg.get("bloom_intensidade", 1.0)))
	_zona_anel_mat.set_shader_parameter("intensidade", (1.25 + urgencia * 0.9 + (0.65 if aviso or fechando else 0.0) + pulso_fase) * pulso * float(cfg.get("bloom_intensidade", 1.0)))
	var alfa_destino := (0.42 + 0.38 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0))) if aviso else 0.5
	_zona_destino_mat.set_shader_parameter("cor", Color(1.0, 0.9, 0.55, alfa_destino))


# ------------------------------------------------------------------ loot nos distritos
# Os buffs da simulação nascem em 3 pontos do balance.json; aqui eles moram nos
# pontos de loot do mapa (santuário, mercado, pátio...), para premiar explorar.
# Pontos que faltam são criados com o mesmo formato; o resto (tipo sorteado,
# respawn, coleta) continua sendo da simulação.
func _garantir_loot() -> void:
	var pontos: Array = mapa.loot()
	if sim.buffs.size() < pontos.size():
		var t0 := float(sim.buffs_cfg().get("primeiro_spawn", 10.0))
		while sim.buffs.size() < pontos.size():
			sim.buffs.append({"tipo": "", "x": 0.0, "y": 0.0, "t": t0, "ativo": false})
	for i in range(pontos.size()):
		var q := CENTRO + Vector2(float(pontos[i][0]), float(pontos[i][1])) * PPM
		sim.buffs[i]["x"] = q.x
		sim.buffs[i]["y"] = q.y


# ------------------------------------------------------------------ câmera e corpos
func _lutando() -> bool:
	return (sim.state == "play" or sim.state == "over") and sim.P.size() >= 2


func _quem_segue():
	return sim.visao_quem()


## Look-ahead dinâmico: mira perto desloca pouco, mira longe desloca de 1,5 a 2 m.
## O alcance da skill entra pela distância da mira, com clamp nos dois extremos.
static func olhar_mira(quem) -> Vector3:
	var mira := Vector3((quem.ax - quem.x) / PPM, 0.0, (quem.ay - quem.y) / PPM)
	var d := mira.length()
	if d < 0.001:
		return Vector3.ZERO
	var desloca := clampf(d * 0.22, 0.0, _cam_num("olhar_max_m", OLHAR_MAX))
	if d > 6.0:
		var omin := _cam_num("olhar_min_m", OLHAR_MIN)
		desloca = clampf(omin + (d - 6.0) * 0.06, omin, _cam_num("olhar_max_m", OLHAR_MAX))
	return mira / d * desloca


# largura visível da câmera de partida (metros): print > slider de zoom do F10 > data/camera.json
func largura_vista() -> float:
	if largura_override > 0.0:
		return largura_override
	if ambiente != null and ambiente.has_method("largura_vista"):
		var l: float = ambiente.largura_vista()
		if l > 0.0:
			return l
	return _cam_num("largura_m", LARGURA_CAMERA)


func inclinacao_atual() -> float:
	if inclinacao_override > 0.0:
		return inclinacao_override
	if ambiente != null and ambiente.has_method("inclinacao_vista"):
		var g: float = ambiente.inclinacao_vista()
		if g > 0.0:
			return g
	return _cam_num("inclinacao_graus", INCLINACAO)


## Sprite billboard não achata com a inclinação. A 75 graus, escalar pelo
## cosseno inteiro encolhia Lyra e Thalion até sumirem; o expoente 0,65
## acompanha o 3D sem perder a leitura do corpo inteiro.
static func altura_sprite(inclinacao_graus: float) -> float:
	return ALTURA_SPRITE * pow(cos(deg_to_rad(inclinacao_graus)) / cos(deg_to_rad(50.0)), 0.65)


static func perspectiva() -> bool:
	if "--ortografica" in OS.get_cmdline_user_args():
		return false
	if _cam_cfg.is_empty():
		_cam_num("largura_m", LARGURA_CAMERA)
	return str(_cam_cfg.get("projecao", "perspectiva")) != "ortografica"


## distância da câmera em perspectiva para enxergar `largura` metros no alvo (fov horizontal)
static func distancia_perspectiva(largura: float, fov_graus: float) -> float:
	return largura * 0.5 / tan(deg_to_rad(clampf(fov_graus, 5.0, 90.0)) * 0.5)


## mira do mouse em pixels da simulação: raio da câmera até o chão (y = 0). Na perspectiva a
## transformação 2D do chão é só aproximada, então a mira usa o raio exato.
func _mira_mouse() -> Vector2:
	var vp := get_viewport()
	if cam == null or vp == null:
		return Vector2(INF, INF)
	var mp := vp.get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	if absf(d.y) < 0.0001:
		return Vector2(INF, INF)
	var t := -o.y / d.y
	if t < 0.0:
		return Vector2(INF, INF)
	var p := o + d * t
	return Vector2(p.x * PPM + CENTRO.x, p.z * PPM + CENTRO.y)


static func escala_heroi() -> float:
	return _cam_num("escala_heroi", ESCALA_HEROI)


func _atualizar_camera(dt: float) -> void:
	var alvo := Vector3.ZERO
	var zoom := 1.0
	if _lutando():
		var quem = _quem_segue()
		alvo = _mundo(quem.x, quem.y)
		# olha para onde o jogador mira (como no BAPBAP): anda um pouco na direção do mouse
		if quem == sim.P[0] and quem.hp > 0.0 and sim.state == "play":
			alvo += olhar_mira(quem)
		zoom = sim.fx.zoom
		if zoom > 1.01:
			alvo = alvo.lerp(_mundo(sim.fx.focus.x, sim.fx.focus.y),
				clampf((zoom - 1.0) / 0.4, 0.0, 1.0) * 0.85)
	alvo.x = clampf(alvo.x, -mapa.larg * 0.5 + 6.0, mapa.larg * 0.5 - 6.0)
	alvo.z = clampf(alvo.z, -mapa.prof * 0.5 + 5.0, mapa.prof * 0.5 - 5.0)
	cam_alvo = cam_alvo.lerp(alvo, minf(1.0, dt * 5.0))
	sim.view_zoom = lerpf(sim.view_zoom, sim.view_zoom_target, minf(1.0, dt * 10.0))
	# a rodinha do jogo vai de 0,55 a 1,3; aqui ela só ajusta mais ou menos 10 por cento
	var faixa := _cam_num("zoom_faixa", ZOOM_FAIXA)
	var zoom_vista := clampf(sim.view_zoom / ZOOM_PADRAO, 1.0 - faixa, 1.0 + faixa)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	var largura := largura_vista() / (zoom * zoom_vista)
	cam.size = largura
	var pr := deg_to_rad(inclinacao_atual())
	var dist := 46.0
	if cam.projection == Camera3D.PROJECTION_PERSPECTIVE:
		# perspectiva: a distância dá a mesma largura de chão no ponto seguido
		dist = distancia_perspectiva(largura, cam.fov)
	cam.position = cam_alvo + Vector3(0, sin(pr) * dist, cos(pr) * dist)
	cam.look_at(cam_alvo, Vector3.UP)
	var tremor: Vector2 = sim.fx.offset() / PPM if _lutando() else Vector2.ZERO
	cam.h_offset = -tremor.x * 0.6
	cam.v_offset = tremor.y * 0.6


func _criar_corpo() -> Node3D:
	var corpo := Node3D.new()
	add_child(corpo)
	# contorno do sprite: copia escura um pouco maior atras (Sprite3D nao
	# tem outline proprio), para Lyra e Thalion casarem com os GLBs
	var contorno := Sprite3D.new()
	contorno.name = "Contorno"
	contorno.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	contorno.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	contorno.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	contorno.shaded = false
	contorno.double_sided = true
	contorno.render_priority = -10
	contorno.position = Vector3(0, 0, -0.05)
	contorno.modulate = Color(0.02, 0.03, 0.08, 0.95)
	contorno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corpo.add_child(contorno)
	var sp := Sprite3D.new()
	sp.name = "Sprite"
	# virado de frente para a câmera: com a câmera alta (75°) o FIXED_Y achatava o herói	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = true
	sp.double_sided = true
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	corpo.add_child(sp)
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.58
	tor.outer_radius = 0.67
	anel.mesh = tor
	anel.scale = Vector3(1, 0.06, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	anel.material_override = rm
	# Acima do relevo do selo e das pontes, sem deslocar o corpo.
	anel.position = Vector3(0, 0.13, 0)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corpo.add_child(anel)
	# sombra de contato padronizada: disco macio sob todo lutador, sprite ou
	# 3D, para o elenco assentar no chão com o mesmo peso visual
	var contato := MeshInstance3D.new()
	contato.name = "Contato"
	var disco := CylinderMesh.new()
	disco.top_radius = 0.70
	disco.bottom_radius = 0.71
	disco.height = 0.02
	disco.radial_segments = 24
	contato.mesh = disco
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.albedo_color = Color(0.05, 0.04, 0.08, 0.34)
	cm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	contato.material_override = cm
	contato.position = Vector3(0, 0.109, 0)
	contato.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corpo.add_child(contato)
	# boneco 3D (fica invisível até a classe ter GLB em data/herois_3d.json)
	var modelo := HeroiVisual3D.new()
	modelo.name = "Modelo3D"
	modelo.visible = false
	corpo.add_child(modelo)
	return corpo


func _textura(cls: String, nome: String) -> Texture2D:
	var chave := cls + "/" + nome
	if not _tex.has(chave):
		_tex[chave] = load("res://assets/%s/%s.png" % [cls, nome])
	return _tex[chave]


func _sincronizar_corpo(corpo: Node3D, m, dt: float) -> void:
	corpo.scale = Vector3.ONE * escala_heroi()
	var sp: Sprite3D = corpo.get_node("Sprite")
	var modelo = corpo.get_node("Modelo3D")
	var usa_3d: bool = herois_3d and HeroiVisual3D.tem_modelo(m.cls) and modelo.configurar(m.cls)
	modelo.visible = usa_3d
	sp.visible = not usa_3d
	var contorno: Sprite3D = corpo.get_node("Contorno")
	contorno.visible = not usa_3d
	if usa_3d:
		var recuo_m := Vector3(-cos(m.recuo_f), 0, -sin(m.recuo_f)) * (0.30 * clampf(m.recuo_t / 0.14, 0.0, 1.0))
		corpo.position = _mundo(m.x, m.y) + Vector3(0, m.z / PPM * 0.6, 0) + recuo_m
		modelo.sincronizar(m, sim, dt)
		var anel3: MeshInstance3D = corpo.get_child(2)
		(anel3.material_override as StandardMaterial3D).albedo_color = sim.team_col(m)
		anel3.visible = m.hp > 0.0
		return
	var nome: String = sim.sprite_name(m)
	var tex := _textura(m.cls, nome)
	if tex != null:
		sp.texture = tex
		sp.offset = Vector2(0, tex.get_height() * 0.5)
		sp.pixel_size = altura_sprite(inclinacao_atual()) / sim.sprite_ref(m.cls, nome)   # casa com o achatamento do 3D
		sp.flip_h = cos(m.corpo_f if m.cls == "arc" else m.f) < 0.0
		contorno.texture = tex
		contorno.offset = sp.offset
		contorno.pixel_size = sp.pixel_size * 1.045
		contorno.flip_h = sp.flip_h
	var recuo_m := Vector3(-cos(m.recuo_f), 0, -sin(m.recuo_f)) * (0.30 * clampf(m.recuo_t / 0.14, 0.0, 1.0))
	corpo.position = _mundo(m.x, m.y) + Vector3(0, m.z / PPM * 0.6, 0) + recuo_m
	var mod := Color(1, 1, 1, 0.55 if m.inv > 0.0 else 1.0)
	if m.frz > 0.0:
		mod = Color(0.7, 0.9, 1.0, 1.0)
	if m.flash > 0.0:
		mod = Color(3.0, 3.0, 3.0, mod.a)
	if m.hp <= 0.0 and sim.mode in ["3x3", "ffa"]:
		mod.a = clampf((m.respawn - (sim.respawn_time() - 1.4)) / 0.6, 0.0, 1.0)
	if m.team == sim.visao_time() and sim.escondido_na_moita(m):
		mod.a *= 1.0 - sim.gv("moita_transparencia_aliado", 0.5)   # escondido na moita (só aliados chegam aqui)
	sp.modulate = mod
	contorno.modulate = Color(0.02, 0.03, 0.08, 0.95 * mod.a)
	var sx := 1.0
	var sy := 1.0
	if m.dash > 0.0:
		sx = 1.2
		sy = 0.88
	elif m.seq_left > 0.0 and m.seq_t > 0.0:
		var k := sin((1.0 - m.seq_left / m.seq_t) * PI)
		sx = 1.0 + 0.14 * k
		sy = 1.0 - 0.07 * k
	elif m.hp > 0.0:
		sy = 1.0 + 0.02 * sin(m.anim * 3.0)
	sp.scale = Vector3(sx, sy, 1.0)
	contorno.scale = sp.scale
	var anel: MeshInstance3D = corpo.get_child(2)
	(anel.material_override as StandardMaterial3D).albedo_color = sim.team_col(m)
	anel.visible = m.hp > 0.0


# muralhas de gelo do Thalion viram blocos 3D; pilares do Atlas viram a rocha
# facetada da borda do mapa (mesma forma de mapa_modular._fragmento), esticada
# para cima e pintada na pedra cinza dele, com veio ciano. Numeros e cores em
# data/atlas_3d.json (pilares e cores).
func _cfg_pilar() -> Dictionary:
	if _pilar_cfg.is_empty():
		var dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas_3d.json"))
		if dados is Dictionary:
			_pilar_cfg = dados
	return _pilar_cfg


# Fragmento hexagonal afunilado igual ao das rochas do contorno do mapa.
func _fragmento_pilar(st: SurfaceTool, origem: Vector3, dir: Vector3, raio: float,
		altura: float, ponta: float, base: Color, topo: Color) -> void:
	var pico := origem + Vector3.UP * altura
	var anterior: Array[Vector3] = []
	for i in range(7):
		var lado := dir.rotated(Vector3.UP, TAU * i / 6.0) * raio
		var atual: Array[Vector3] = [
			origem + lado, origem.lerp(pico, 0.68) + lado * 0.80, pico + lado * minf(ponta, 0.5)]
		if i > 0:
			for j in range(2):
				st.set_color(base if j == 0 else base.lerp(topo, 0.69))
				for v in [anterior[j], anterior[j+1], atual[j], atual[j], anterior[j+1], atual[j+1]]:
					st.add_vertex(v)
			st.set_color(topo)
			for v in [pico, atual[2], anterior[2]]:
				st.add_vertex(v)
		anterior = atual


func _criar_pilar_atlas() -> Node3D:
	var cfg: Dictionary = _cfg_pilar()
	var pil: Dictionary = cfg.get("pilares", {})
	var cores: Dictionary = cfg.get("cores", {})
	var altura := float(pil.get("altura_m", 2.7))
	var raio := float(pil.get("raio_m", 0.92))
	var camadas := int(pil.get("camadas", 3))
	var basalto := Color(str(cores.get("basalto", "3E4257")))
	var pedra := Color(str(cores.get("pedra", "8F93A6")))
	var clara := Color(str(cores.get("pedra_clara", "B4B7C4")))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	# bloco principal em camadas empilhadas giradas, igual a pedra do deserto
	# da borda (mapa_modular._pedra_bioma), na pedra cinza do Atlas
	var tons := [basalto, pedra, clara.darkened(0.12)]
	for camada in range(camadas):
		var fracao := 1.0 - camada * 0.24
		var tom: Color = tons[min(camada, tons.size() - 1)]
		_fragmento_pilar(st, Vector3(0, altura * camada * 0.30, 0),
			Vector3.RIGHT.rotated(Vector3.UP, camada * 0.5),
			raio * fracao, altura * 0.42, 0.92, tom.darkened(0.18), tom)
	# blocos menores encostados, igual ao agrupamento de _rochas_costa
	for dados in [[0.7, 0.78, 0.52, 0.58], [2.5, 0.72, 0.44, 0.46], [4.4, 0.80, 0.48, 0.38]]:
		var ang := float(dados[0])
		_fragmento_pilar(st, Vector3(cos(ang), 0, sin(ang)) * float(dados[1]),
			Vector3.RIGHT.rotated(Vector3.UP, ang),
			float(dados[2]), altura * float(dados[3]), 0.7, basalto.darkened(0.1), pedra)
	# lascas baixas quebrando a linha do piso, igual a borda
	for i in range(5):
		var ang := i * 1.256 + 0.4
		_fragmento_pilar(st, Vector3(cos(ang), 0, sin(ang)) * 0.95,
			Vector3.RIGHT.rotated(Vector3.UP, ang),
			0.24, altura * 0.16, 0.7, basalto.darkened(0.15), pedra)
	st.generate_normals()
	var no := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	# mesmo material das falésias da borda: laje_pintada triplanar + cor de vertice
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/arena3d/laje_pintada.png")
	mat.albedo_color = Color(0.83, 0.84, 0.91)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.085, 0.085, 0.085)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	mi.material_override = mat
	no.add_child(mi)
	# veio ciano em zigzag na face, igual ao veio de lava da borda
	var vst := SurfaceTool.new()
	vst.begin(Mesh.PRIMITIVE_TRIANGLES)
	vst.set_smooth_group(-1)
	var ciano := Color(str(cores.get("ciano", "35E9F5")))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6127
	for v in range(3):
		var atual := Vector3((v - 1) * 0.34, altura * 0.06, raio * 0.86)
		for seg in range(3):
			var prox := atual + Vector3(rng.randf_range(-0.09, 0.09), altura * 0.22, -0.07)
			var larg := 0.035
			vst.set_color(ciano)
			for vert in [atual - Vector3(larg, 0, 0), atual + Vector3(larg, 0, 0), prox]:
				vst.add_vertex(vert)
			atual = prox
	vst.generate_normals()
	var veio := MeshInstance3D.new()
	veio.mesh = vst.commit()
	var vmat := StandardMaterial3D.new()
	vmat.vertex_color_use_as_albedo = true
	vmat.emission_enabled = true
	vmat.emission = ciano
	vmat.emission_energy_multiplier = 0.7
	veio.material_override = vmat
	no.add_child(veio)
	add_child(no)
	return no


# Meteoro da Queda do Firmamento: esfera de pedra com textura de ceu no shader
# (shaders/firmamento_ceu.gdshader: estrelas, sol dourado, nebulosa), anel
# dourado de orbita e poeira estelar em particulas. Numeros em
# data/atlas_3d.json (firmamento e cores). So desenho, a regra mora na area.
func _criar_firmamento() -> Node3D:
	var cfg: Dictionary = _cfg_pilar()
	var fir: Dictionary = cfg.get("firmamento", {})
	var cores: Dictionary = cfg.get("cores", {})
	var raio := float(fir.get("raio_m", 1.15))
	var no := Node3D.new()
	var pedra := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = raio
	esfera.height = raio * 2.0
	esfera.radial_segments = 28
	esfera.rings = 16
	pedra.mesh = esfera
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/firmamento_ceu.gdshader")
	mat.set_shader_parameter("ceu_claro", Color(str(cores.get("ceu_claro", "3E8CFF"))))
	mat.set_shader_parameter("ciano", Color(str(cores.get("ciano", "35E9F5"))))
	mat.set_shader_parameter("sol", Color(str(cores.get("dourado_claro", "FFC24A"))))
	pedra.material_override = mat
	pedra.name = "MeteoroCeu"
	no.add_child(pedra)
	var anel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = float(fir.get("anel_raio_m", 1.55)) - 0.07
	torus.outer_radius = float(fir.get("anel_raio_m", 1.55)) + 0.07
	torus.rings = 40
	torus.ring_segments = 8
	anel.mesh = torus
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(str(cores.get("dourado", "D99416")))
	amat.emission_enabled = true
	amat.emission = Color(str(cores.get("dourado_claro", "FFC24A")))
	amat.emission_energy_multiplier = 0.8
	anel.material_override = amat
	anel.rotation.x = deg_to_rad(72.0)
	anel.name = "AnelOrbita"
	no.add_child(anel)
	# poeira estelar: particulas douradas e ciano ficando no rastro da queda
	var poeira := GPUParticles3D.new()
	poeira.amount = int(fir.get("poeira_quantidade", 110))
	poeira.lifetime = 1.1
	poeira.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = raio * 0.9
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.7, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.color = Color(1.0, 0.85, 0.45, 0.9)
	poeira.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.albedo_color = Color(1.0, 0.88, 0.55)
	qmat.emission_enabled = true
	qmat.emission = Color(1.0, 0.8, 0.4)
	qmat.emission_energy_multiplier = 1.6
	quad.material = qmat
	poeira.draw_pass_1 = quad
	poeira.name = "PoeiraEstelar"
	no.add_child(poeira)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.55, 0.75, 1.0)
	luz.light_energy = 1.6
	luz.omni_range = 9.0
	no.add_child(luz)
	add_child(no)
	return no


func _sincronizar_firmamento() -> void:
	var ults: Array = []
	for area in sim.areas:
		if area.get("firmamento", false) and not area.get("dead", false):
			ults.append(area)
	while firmamento_pool.size() < ults.size():
		firmamento_pool.append(_criar_firmamento())
	var fir: Dictionary = _cfg_pilar().get("firmamento", {})
	var altura_queda := float(fir.get("altura_queda_m", 8.5))
	for i in range(firmamento_pool.size()):
		var no: Node3D = firmamento_pool[i]
		no.visible = i < ults.size()
		if not no.visible:
			continue
		var area: Dictionary = ults[i]
		var total := maxf(0.1, float(area.get("delay", 0.9)) + float(area.get("dur", 1.8)))
		var k := clampf(float(area.get("t", 0.0)) / total, 0.0, 1.0)
		var queda := k * k   # acelera caindo, impacto no fim da area
		var centro := _mundo(float(area["x"]), float(area["y"]))
		no.position = centro + Vector3(2.6 * (1.0 - queda), lerpf(altura_queda, 1.0, queda), -2.0 * (1.0 - queda))
		no.rotation.y = k * 5.0
		var escala := lerpf(0.72, 1.18, queda)
		no.scale = Vector3.ONE * escala
		var pedra: MeshInstance3D = no.get_node("MeteoroCeu")
		(pedra.material_override as ShaderMaterial).set_shader_parameter("tempo", float(area.get("t", 0.0)))
		var anel: MeshInstance3D = no.get_node("AnelOrbita")
		anel.rotation.z = k * 7.0


func _sincronizar_gelo() -> void:
	var paredes: Array = sim.walls
	var gelos: Array = []
	var pilares: Array = []
	for parede in paredes:
		if parede.get("atlas_pilar", false):
			pilares.append(parede)
		else:
			gelos.append(parede)
	while gelo_pool.size() < gelos.size():
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.1, 1.7, 1.1)
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.65, 0.9, 1.0, 0.8)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.75, 1.0)
		mat.emission_energy_multiplier = 0.4
		mi.material_override = mat
		add_child(mi)
		gelo_pool.append(mi)
	for i in range(gelo_pool.size()):
		var mi: MeshInstance3D = gelo_pool[i]
		mi.visible = i < gelos.size()
		if mi.visible:
			mi.position = _mundo(float(gelos[i]["x"]), float(gelos[i]["y"])) + Vector3(0, 0.85, 0)
	while pilar_pool.size() < pilares.size():
		pilar_pool.append(_criar_pilar_atlas())
	var pil: Dictionary = _cfg_pilar().get("pilares", {})
	var subida := maxf(0.05, float(pil.get("subida_s", 0.35)))
	var descida := maxf(0.05, float(pil.get("descida_s", 0.4)))
	for i in range(pilar_pool.size()):
		var no: Node3D = pilar_pool[i]
		no.visible = i < pilares.size()
		if not no.visible:
			continue
		var parede: Dictionary = pilares[i]
		var t := float(parede.get("t", 0.0))
		var total := maxf(0.1, float(parede.get("t_total", t)))
		var nasceu := clampf((total - t) / subida, 0.0, 1.0)
		var some := clampf(t / descida, 0.0, 1.0)
		var k := minf(nasceu, some)
		k = 1.0 - pow(1.0 - k, 3.0)   # sobe rapido e assenta
		no.position = _mundo(float(parede["x"]), float(parede["y"]))
		no.rotation.y = fmod(absf(float(parede["x"]) * 0.37 + float(parede["y"]) * 0.61), TAU)
		var vida := clampf(float(parede.get("hp", 1.0)) / maxf(1.0, float(parede.get("hp_max", parede.get("hp", 1.0)))), 0.35, 1.0)
		no.scale = Vector3(1.0, maxf(0.02, k * (0.55 + 0.45 * vida)), 1.0)
	_sincronizar_firmamento()


## O que o hub mostra depois da partida (títulos novos, nível, missões, ouro): a cena 3D
## é trocada pela principal no fim, então isso viaja junto em arena3d_volta.
static func resultado_partida(s) -> Dictionary:
	return {"res_text": s.res_text, "unlocks": s.unlocks.duplicate(), "unlock_t": s.unlock_t,
		"lvl_up": s.lvl_up, "lvl_up_t": s.lvl_up_t, "hub_msg": s.hub_msg, "hub_msg_t": s.hub_msg_t,
		"last_rec": s.last_rec.duplicate(true) if s.last_rec is Dictionary else {}}


## F4: desenho de diagnóstico de hitbox, origem das skills e eixo do modelo (arena3d/debug_alinhamento.gd).
func ligar_debug_alinhamento(ligar: bool) -> void:
	if ligar and _debug_alinhamento == null:
		var camada := CanvasLayer.new()
		camada.layer = 90
		add_child(camada)
		_debug_alinhamento = DebugAlinhamento.new()
		_debug_alinhamento.jogo = self
		camada.add_child(_debug_alinhamento)
	elif not ligar and _debug_alinhamento != null:
		_debug_alinhamento.get_parent().queue_free()
		_debug_alinhamento = null


func _process(dt: float) -> void:
	if carregando or sim == null or mapa == null:
		return
	if _partida_do_menu and not _voltando and sim.state in ["hub", "login", "pos"]:
		# fim da partida ou saída pelo ESC: devolve para a cena principal, direto no hub
		_voltando = true
		Engine.set_meta("arena3d_volta", {"acc_name": sim.acc_name, "f_name": sim.f_name,
			"acc_title": sim.acc_title, "favs": sim.favs, "is_adm": sim.is_adm,
			"my_cls": sim.my_cls, "diff": sim.diff, "ffa_n": sim.ffa_n,
			"ffa_duplas": sim.ffa_duplas, "mode": sim.mode,
			"hub_resultado": resultado_partida(sim),
			"rede": sim.net.estado_sala() if sim.net != null and sim.net.role != "" else {}})
		if sim.state == "pos":
			var volta: Dictionary = Engine.get_meta("arena3d_volta")
			volta.resultado = sim.boletim.final
			volta.eu = sim.pos_ui.eu
			Engine.set_meta("arena3d_volta", volta)
		get_tree().change_scene_to_file("res://main.tscn")
		return
	# load_arena pode resetar RAD; o mapa base manda no tamanho
	sim.HALF3D = Vector2(mapa.larg, mapa.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	_rede_passo(dt)
	_atualizar_camera(dt)
	_atualizar_zona()
	if not _lutando():
		sim.transform = Transform2D.IDENTITY
		for corpo in corpos:
			corpo.visible = false
		for holo in hologramas_aion:
			holo.visible = false
		for gelo in gelo_pool:
			gelo.visible = false
		for pilar in pilar_pool:
			pilar.visible = false
		for meteoro in firmamento_pool:
			meteoro.visible = false
		if buffs3d != null:
			buffs3d.visible = false
		if meteoro3d != null:
			meteoro3d.visible = false
		if bau3d != null:
			bau3d.visible = false
		if selo_arcano != null:
			selo_arcano.esconder()
		return
	_garantir_loot()
	if buffs3d != null:
		buffs3d.visible = true
		buffs3d.atualizar(sim, dt)
	if meteoro3d != null:
		meteoro3d.visible = true
		meteoro3d.atualizar(sim, dt)
	if bau3d != null:
		bau3d.atualizar(sim, dt)
	if selo_arcano != null:
		selo_arcano.atualizar(sim, _mundo)
	var foco = _quem_segue()
	sim.transform = transformacao_chao(func(x: float, y: float) -> Vector2:
		return cam.unproject_position(_mundo(x, y)), sim.scr_off, Vector2(foco.x, foco.y) if foco != null else Vector2.ZERO)
	for i in range(corpos.size()):
		var mostrar: bool = i < sim.P.size() and sim.body_visible(sim.P[i]) \
			and sim.seen_by(sim.visao_time(), sim.P[i])
		corpos[i].visible = mostrar
		if mostrar:
			_sincronizar_corpo(corpos[i], sim.P[i], dt)
	_sincronizar_hologramas_aion(dt)
	_sincronizar_gelo()
	_drenar_vfx_piloto()
	if juice != null:
		var pes: Array = []
		for i in range(sim.P.size()):
			var f = sim.P[i]
			var ve: bool = i < corpos.size() and corpos[i].visible
			pes.append(_mundo(f.x, f.y) if ve else Vector3(INF, INF, INF))
		juice.acompanhar(sim.P, pes, dt)
		synty.atualizar(sim)
	mapa.atualizar_fade(_metros(_quem_segue()), dt)
	_fog_t -= dt
	if _fog_t <= 0.0:
		_fog_t = 1.0 / maxf(1.0, _vis_num("atualizacoes_por_segundo", 10.0))
		_passo_fog()
		_suavizar_fog(0.1)


# Piloto VFX Unreal licenciado: consome pedidos das skills sem tocar na regra.
func _drenar_vfx_piloto() -> void:
	if _vfx_piloto == null or sim == null or sim.fx == null:
		return
	var fila: Array = sim.fx.vfx3d_fila
	var i := 0
	while i < fila.size():
		var e: Dictionary = fila[i]
		if float(e.get("atraso", 0.0)) > 0.0:
			i += 1
			continue
		fila.remove_at(i)
		var pos := _mundo(float(e["x"]), float(e["y"]))
		var raio_m := float(e.get("raio_px", 72.0)) / PPM
		match str(e["tipo"]):
			"slash_espada":
				var partes := str(e.get("nome", "valeron:0")).split(":")
				_vfx_piloto.slash_espada(pos, float(e["angulo"]), partes[0], bool(e.get("grande", false)), int(partes[1]) if partes.size() > 1 else 0)
			"slash_valeron":
				_vfx_piloto.slash_valeron(pos, float(e["angulo"]), bool(e.get("grande", false)))
			"martelada_brom":
				_vfx_piloto.martelada_brom(pos, float(e["angulo"]), bool(e.get("grande", false)))
			"shockwave_brom":
				_vfx_piloto.shockwave_brom(pos, raio_m)
			"rugido_brom":
				_vfx_piloto.rugido_brom(pos, raio_m)
			"colosso_brom":
				_vfx_piloto.colosso_brom(pos, raio_m)
			"avalanche_brom":
				_vfx_piloto.avalanche_brom(pos, float(e["angulo"]))
			"explosao":
				_vfx_piloto.explosao(pos, e.get("cor", Color.WHITE), raio_m)
				if juice != null:
					juice.fumaca(pos, clampf(raio_m / 1.5, 0.6, 2.0))
			"atlas":
				_vfx_piloto.atlas(str(e.get("nome", "")), pos, float(e["angulo"]), raio_m, float(e.get("vida", 0.8)))


# Clone do Passo Anterior do Aion: o MODELO do personagem (mesmo GLB animado do
# corpo real) transformado em holograma translúcido ciano com scanlines, repetindo
# movimento, ataque e forma de segundos atrás. Substitui o cone/polígono 2D que o
# Christopher reprovou no print de 15/12/2026. Números em data/holograma_aion.json,
# shader em shaders/holograma_aion.gdshader, material em heroi_visual_3d.gd.
# Regra de visibilidade igual à antiga: aliado sempre vê, inimigo só se enxergar
# o Aion de verdade (moita e névoa escondem o clone junto, sem revelar destino).
func _sincronizar_hologramas_aion(dt: float) -> void:
	while hologramas_aion.size() < sim.P.size():
		hologramas_aion.append(_criar_holograma_aion())
	for i in range(hologramas_aion.size()):
		var holo: Node3D = hologramas_aion[i]
		if i >= sim.P.size():
			holo.visible = false
			continue
		var m = sim.P[i]
		var mostrar: bool = herois_3d and m.cls == "aion" and m.aion_marcador_ativo > 0 \
			and m.hp > 0.0 and (m.team == sim.visao_time() or sim.seen_by(sim.visao_time(), m))
		holo.visible = mostrar
		if not mostrar:
			continue
		var modelo = holo.get_node("Modelo3D")
		if not modelo.configurar("aion"):
			holo.visible = false
			continue
		if not modelo.holograma:
			if _holo_cfg.is_empty() and FileAccess.file_exists("res://data/holograma_aion.json"):
				var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/holograma_aion.json"))
				_holo_cfg = d if d is Dictionary else {}
			modelo.virar_holograma(_holo_cfg)
		var destino := _mundo(m.aion_marcador_x, m.aion_marcador_y)
		var velocidade_px := 0.0
		if holo.has_meta("pos_ant") and dt > 0.0:
			velocidade_px = (destino - (holo.get_meta("pos_ant") as Vector3)).length() * PPM / dt
			if velocidade_px > 900.0:
				velocidade_px = 0.0   # teleporte do Shift ou round novo: não é corrida
		holo.set_meta("pos_ant", destino)
		holo.position = destino
		holo.scale = Vector3.ONE * escala_heroi()
		modelo.sincronizar_holograma(int(m.aion_marcador_forma), int(m.aion_marcador_atacando),
			float(m.aion_marcador_f), velocidade_px, dt)


func _criar_holograma_aion() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "HologramaAion"
	raiz.visible = false
	var modelo := HeroiVisual3D.new()
	modelo.name = "Modelo3D"
	raiz.add_child(modelo)
	# anel fino no chão marcando o destino do Shift, sem cone e sem relógio desenhado
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.56
	tor.outer_radius = 0.62
	anel.mesh = tor
	anel.scale = Vector3(1, 0.06, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.35, 0.9, 1.0, 0.55)
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	anel.material_override = mat
	anel.position = Vector3(0, 0.06, 0)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(anel)
	add_child(raiz)
	return raiz
