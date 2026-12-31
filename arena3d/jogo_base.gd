extends Node3D
const Passos = preload("res://mundo/passos.gd")
# JOGO NO MAPA BASE 3D — a simulação de combate de main.gd roda por baixo (menu,
# HUD, cartas, rede iguais) e esta cena desenha a cidade-templo de Pedraluz em 3D:
# prédios com telhado, lutadores em sprite billboard, fog de linha de visão
# (não se vê inimigo atrás de parede), Zona Juízo Celestial circular fechando.
# Abra arena3d/jogo_base.tscn e aperte F6. O desenho do mapa mora em mapa_base.gd.

const MAPA := preload("res://arena3d/mapa_base.gd")
const HeroiVisual3D := preload("res://arena3d/heroi_visual_3d.gd")
const SkinsHeroi := preload("res://nucleo/skins_heroi.gd")
const BarraVida := preload("res://interface/barra_vida.gd")
const DebugAlinhamento := preload("res://arena3d/debug_alinhamento.gd")
const ChaoRachadoAtlasScript = preload("res://arena3d/chao_rachado_atlas.gd")
## Altura (m, antes da escala do herói) em que os tiros voam: o peito do modelo. A sombra e a
## colisão continuam no chão, na posição da simulação.
const ALTURA_TIRO_M := 1.0
const MEDIDOR := preload("res://nucleo/medidor_quadro.gd")
const TEL := preload("res://nucleo/telemetria.gd")
const TELA_LOADING := preload("res://interface/tela_versus.gd")   # a única tela de loading da partida
const CARGA := preload("res://nucleo/carregamento_partida.gd")   # o progresso real dela
const PREAQUECIMENTO := preload("res://arena3d/preaquecimento.gd")   # shaders e imagens prontos antes da luta
const CORPOS_MAX := 12   # corpos 3D criados já no loading
const VfxPiloto3D := preload("res://arena3d/vfx_piloto_3d.gd")
const Buffs3DScript := preload("res://arena3d/buffs_3d.gd")  # buffs 3D flutuantes aprovados (PR 76), religados
const Meteoro3DScript := preload("res://arena3d/meteoro_3d.gd")  # meteoro do evento Chuva de Meteoros em 3D (data/meteoro_3d.json)
const Bau3DScript := preload("res://arena3d/bau_3d.gd")
const SELO_ARCANO := preload("res://arena3d/selo_arcano.gd")   # chão do E e do R do Aion (data/selo_arcano.json)
const VfxCamadas3D := preload("res://arena3d/vfx_camadas_3d.gd")   # skills em camadas: docs/EFEITOS_SKILL.md
const SFX := preload("res://mundo/sfx.gd")
const GRAFICOS := preload("res://nucleo/graficos.gd")   # o que o jogador escolheu nas configurações
const AMBIENTE := preload("res://arena3d/ambiente_arena.gd")
const PPM := 24.0                    # pixels da simulação por metro
const CENTRO := Vector2(468, 334)    # centro da simulação (main.gd CENTER)
# Câmera decidida por Christopher em 14/12/2026: 60 graus, vista afastada (32 m de largura)
# para leitura limpa e herói em escala 1,0, nos dois mapas. Números mandam em
# data/camera.json, constantes são só reserva; o jogador afina zoom e inclinação no F10.
const INCLINACAO := 60.0             # graus da câmera acima do horizonte (90 = topo); 14/12: 60
const LARGURA_CAMERA := 32.0         # largura visível em metros (14/12: 32 m, leitura limpa); slider no F10
const JUICE := preload("res://arena3d/efeitos_juice.gd")
const NoctharVisual := preload("res://arena3d/nocthar_visual.gd")   # corrente do Q e eclipse do R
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
const BonecoTreino3D := preload("res://arena3d/boneco_treino_3d.gd")   # dummies do Dojo
const MoriLanterna := preload("res://arena3d/mori_lanterna_3d.gd")
const AureliaUlt := preload("res://arena3d/aurelia_ult_3d.gd")
const GravionLaminas := preload("res://arena3d/gravion_laminas_3d.gd")
const Sirius3D := preload("res://arena3d/sirius_3d.gd")
const TektonObeliscos := preload("res://arena3d/tekton_obeliscos_3d.gd")
const Anthares3D := preload("res://arena3d/anthares_3d.gd")
const Solenne3D := preload("res://arena3d/solenne_3d.gd")
const ChaoVivo := preload("res://arena3d/chao_vivo_3d.gd")   # rastros que queimam e áreas que ficam no chão
const MuralhaGelo := preload("res://assets/mag/efeitos/muralha_gelo.gd")
const MuralhaLapides := preload("res://assets/mag/efeitos/muralha_lapides.gd")
const BoreasEspectral3D := preload("res://arena3d/boreas_espectral_3d.gd")
const MAPA_RUNAS := preload("res://arena3d/mapa_runas.gd")   # Ilhas Partidas: mapa da Disputa das Runas
const RUNAS_3D := preload("res://arena3d/runas_3d.gd")
const MAPA_DOJO := preload("res://arena3d/mapa_dojo.gd")   # Dojo: mapa único e novo do treino (16/12)
const VISAO_PERTO := 4.0             # raio (m) em que sempre se vê, mesmo sem linha de visão
const RAIO_VISAO := 13.2             # reserva do fog em metros (manda geral.visao_raio do balance.json: 316 px)
const CONTAS := preload("res://nucleo/contas.gd")   # névoa em C++ quando a biblioteca abre
const FOG_CADA_S := 0.06            # intervalo mínimo entre um passo do fog e o próximo
const FOG_MEDIR_S := 0.05           # tempo para medir todos os olhos, repartido entre os quadros
const LONGE_FOG := 999.0             # distância de quem nenhum olho enxerga
const CELULA_FOG := 0.75             # tamanho da célula do fog (m): menor, corte mais preciso
const ALFA_NUNCA := 0.55             # reserva do fog: lugar nunca visto (manda data/visao.json)
const ALFA_EXPLORADO := 0.32         # reserva do fog: já visto, fora da visão agora

static var _vis_cfg := {}   # data/visao.json (fog e linha de visão)
static func alfa_nunca() -> float:
	return _vis_num("alfa_nunca", ALFA_NUNCA)


static func alfa_explorado() -> float:
	return _vis_num("alfa_explorado", ALFA_EXPLORADO)


static func _vis_num(chave: String, reserva: float) -> float:
	if _vis_cfg.is_empty() and FileAccess.file_exists("res://data/visao.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/visao.json"))
		_vis_cfg = d if d is Dictionary else {}
	return float(_vis_cfg.get(chave, reserva))


# raio do fog com fonte unica: data/balance.json geral.visao_raio em px da
# simulacao, o mesmo numero que main.gd seen_by usa no host. Tela e host
# nao podem divergir, senao a tela esconde o que o host mandou ou o contrario.
static func forca_fog(distancia: float, raio: float, fade_m: float) -> float:
	var metade := maxf(0.1, fade_m) * 0.5
	return smoothstep(raio - metade, raio + metade, distancia)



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
var _raio_visao := -1.0
var inclinacao_override := -1.0      # só para print comparativo de ângulos
var largura_override := -1.0         # só para print comparativo na mesma cena
var corpos: Array = []
var hologramas_aion: Array = []   # clone do Passo Anterior por lutador (modelo do Aion em holograma)
var _holo_cfg := {}               # data/holograma_aion.json (lido uma vez)
var _lanternas: Node3D = null    # lanterna no chão e fio de luz do Mori
var _drenos: Node3D = null       # área e fios da ult da Aurelia
var _lyra: Node3D
var _laminas: Node3D = null      # lâminas, esfera e marca do Gravion
var _duelo := {}                 # Duelo Real de quem está na tela (anthares_3d.gd duelo_na_tela); vazio = mapa à vista
var _obeliscos: Node3D = null    # obeliscos, linhas, tiro e pirâmide do Tekton
var _anthares: Node3D = null     # onda, anel e sala do duelo do Anthares
var _solenne: Node3D = null      # tiros, frasco, luz no chão e mira da ult da Solenne
var _muralha: Node3D = null      # parede de gelo do Boreas
var _lapides: Node3D = null      # a mesma parede na skin Coveiro Espectral
var _vultos: Node3D = null       # vulto do Shift da skin Coveiro Espectral
var _chao_rachado: Node3D
var _pilar_cfg := {}         # data/atlas_3d.json -> pilares + cores
var firmamento_pool: Array = []   # meteoro de ceu da ult do Atlas (R)
var pilar_pool: Array = []   # pilares de rocha do Atlas (E), forma das rochas da borda
var _tex := {}
# heróis 3D (GLB animado no lugar do sprite). Desliga com "-- --sprites" na linha de comando.
var herois_3d := not ("--sprites" in OS.get_cmdline_user_args())
# fog de linha de visão
var _fog_cols := 0
var _fog_lins := 0
var _fog_alfa := PackedFloat32Array()      # alfa atual de cada célula
var _fog_alvo := PackedFloat32Array()      # alfa desejado
var _fog_visto := PackedByteArray()        # 1 = já foi visto alguma vez
var _fog_mostrado := PackedFloat32Array()  # alfa exibido (suavizado entre vizinhos)
var _fog_dist_vis := PackedFloat32Array()  # conta do passo: distância do olho mais perto que enxerga a célula
var _fog_dist_olho := PackedFloat32Array() # conta do passo: distância do olho mais perto, enxergando ou não
var _fog_bytes := PackedByteArray()        # a máscara pronta para a textura (RGBA)
var _fog_t := FOG_CADA_S               # tempo desde a última máscara mostrada
var _fog_etapa := 0                    # onde está o passo repartido entre quadros (_fog_por_quadro)
var _fog_olhos: Array = []             # quem enxerga neste passo e ainda não foi medido (metros)
var _fog_refazer := PackedInt32Array() # células do passo anterior, que voltam ao véu de base
var _fog_mexidas := PackedInt32Array() # células que mudaram na última máscara enviada
var _fog_mistura := 1.0                # 0 = máscara anterior, 1 = a atual (shaders/fog_reel.gdshader)
var _fog_trocou := false               # o passo é de um time recém-espectado
var _fog_aberta := false               # sem fog (Dojo, observador) e já aberta
var _fog_perto := PackedInt32Array()    # células ao alcance de algum olho no último passo
var _fog_marca := PackedByteArray()     # 1 = já está em _fog_perto
var _fog_fila := PackedInt32Array()     # células cujo véu ainda está mudando
var _fog_na_fila := PackedByteArray()   # 1 = já está em _fog_fila
var _fog_time_atual := -999999   # time dono da máscara exibida agora
var _fog_por_time := {}          # explorado guardado por time, sem misturar espectados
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
var _modo_debug := 0   # F3: laboratório de animação (modelo, esqueleto, clay, só ossos)
var carregando := true
var tempos_loading := {}
var tela_loading          # interface/tela_versus.gd, a única tela de loading da partida
var carga                 # nucleo/carregamento_partida.gd, o progresso dela
var _herois_partida: Array = []
var _cfg_partida := {}
var _loading_inicio := 0
var synty   # arena3d/synty_fx.gd
var juice   # arena3d/efeitos_juice.gd
var nocthar_visual
var _rede := {}            # Ascensão em rede: estado da sala que veio da cena principal
var _rede_espera_t := 0.0  # anfitrião: tempo esperando os convidados carregarem
var _vfx_piloto
var selo_arcano   # arena3d/selo_arcano.gd
const FORA_DA_TELA := 4
var _tempo_corpo: Array[float] = []
var vfx_camadas   # arena3d/vfx_camadas_3d.gd
var buffs3d  # arena3d/buffs_3d.gd: chama, asas e cruz flutuando, sem pedestal
var meteoro3d  # arena3d/meteoro_3d.gd: rocha, aviso no chão, rastro e impacto do evento
var bau3d: Node3D = null
var runas3d: Node3D = null   # arena3d/runas_3d.gd, só na Disputa das Runas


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
	_abrir_loading()
	if not _rede.is_empty():
		# Publica o caminho de RPC antes do primeiro await. Um PC mais rápido
		# pode terminar o carregamento enquanto este ainda está criando o mapa.
		var receptor = load("res://main.gd").new()
		receptor.name = "Sim"
		receptor.render3d = true
		receptor._montar_rede()
		add_child(receptor)
		receptor.net.restaurar(_rede)
		receptor.net.aguardando_mapa = true
	_carregar_ascensao()


func _voltar_loading() -> void:
	if not _cfg_partida.is_empty():
		Engine.set_meta("arena3d_volta", _cfg_partida)
	get_tree().change_scene_to_file("res://main.tscn")


# A tela de loading nasce no primeiro quadro, antes de o mapa e a simulação existirem, e é a
# mesma que a simulação usa depois (main.gd montar_telas): não há segunda tela.
func _abrir_loading() -> void:
	if Engine.has_meta("arena3d_rede"):
		_rede = Engine.get_meta("arena3d_rede")
		Engine.remove_meta("arena3d_rede")
	var camada := CanvasLayer.new()
	camada.layer = 95
	add_child(camada)
	carga = CARGA.new()
	tela_loading = TELA_LOADING.new()
	camada.add_child(tela_loading)
	tela_loading.voltar.connect(_voltar_loading)
	tela_loading.abrir_carregando(_cfg_partida, _rede, carga)
	for j in tela_loading.dados["jogadores"]:
		if str(j["cls"]) != "":
			_herois_partida.append(str(j["cls"]))
	if _herois_partida.size() > CORPOS_MAX:     # sala grande: cada herói entra uma vez só
		var unicos: Array = []
		for cls in _herois_partida:
			if not cls in unicos:
				unicos.append(cls)
		_herois_partida = unicos
	carga.montar_3d(_herois_partida)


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
	await _aguardar_frames(1)
	# Dojo: mapa único e novo do treino, sem os elementos do mapa de partida.
	if str(_cfg_partida.get("mode", "")) == "treino":
		mapa = MAPA_DOJO.new()
	elif str(_cfg_partida.get("mode", "")) == "runas":
		mapa = MAPA_RUNAS.new()
	else:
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
	_garantir_corpos(CORPOS_MAX)
	_criar_fog()
	_chao_rachado = ChaoRachadoAtlasScript.new()
	add_child(_chao_rachado)
	_criar_zona()
	_vfx_piloto = VfxPiloto3D.new()
	add_child(_vfx_piloto)
	selo_arcano = SELO_ARCANO.new()
	selo_arcano.name = "SeloArcano"
	add_child(selo_arcano)
	vfx_camadas = VfxCamadas3D.new()
	add_child(vfx_camadas)
	# escudo / cura / buff próprios + fogo, acerto, fumaça e brilhos (Crisp Juice, se presente)
	juice = JUICE.new()
	add_child(juice)
	nocthar_visual = NoctharVisual.new()
	add_child(nocthar_visual)
	juice.acender_lava(mapa)
	# packs Synty comprados (só na build completa; ver arena3d/synty_fx.gd)
	synty = SYNTY.new()
	synty.name = "SyntyFx"
	add_child(synty)
	synty.preparar(self)
	carga.concluir("mapa")
	_marcar_etapa("mapa", t)

	t = Time.get_ticks_msec()
	await PREAQUECIMENTO.revelar_mapa(self, cam, carga)
	_marcar_etapa("cenario", t)

	t = Time.get_ticks_msec()
	await _aguardar_frames(1)
	SFX.adiar_scan = true
	sim = load("res://main.gd").new() if _rede.is_empty() else get_node("Sim")
	sim.name = "Sim"   # nome fixo: as chamadas de rede (Ascensão em LAN) acham o mesmo nó nos dois PCs
	sim.render3d = true
	sim.HALF3D = Vector2(mapa.larg, mapa.prof) * 0.5 * PPM
	sim.RAD = sim.HALF3D
	sim.obstacles = mapa.retangulos_obstaculo(PPM, CENTRO)
	# tiro: cobertura baixa e beirada de platô param o corpo, não o tiro (kit_modular.json, alturas)
	if mapa.has_method("altura"):
		sim.obstacles_tiro = mapa.retangulos_tiro(PPM, CENTRO)
	sim.spawns_mapa = _pontos_px(mapa.spawns())
	if "zona_finais" in mapa:
		sim.zona_finais = mapa.zona_finais
	if mapa.has_method("spawns_de_time"):
		sim.spawns_times_mapa = _pontos_px(mapa.spawns_de_time())
	if mapa.has_method("minimapa"):
		sim.minimapa_tex = mapa.minimapa()
	sim.los_mapa = Callable(self, "_time_enxerga")
	sim.dedo3d = func(m) -> Vector2:
		if not is_instance_valid(m) or m.seq.is_empty() or m.seq_left <= 0.0 or not m.seq[0] in ["tiro1", "tiro2"]:
			return Vector2.INF
		var osso := "indicador_2.R" if m.seq[0] == "tiro1" else "indicador_2.L"
		var ponta: Transform3D = vfx_camadas._osso(m, osso)
		return cam.unproject_position(ponta.origin) if ponta != Transform3D.IDENTITY else Vector2.INF
	sim.proj3d = func(x: float, y: float, h: float) -> Vector2:
		return cam.unproject_position(_mundo(x, y) + Vector3(0, h, 0))
	sim.mira3d = Callable(self, "_mira_mouse")   # perspectiva: raio exato do mouse até o chão
	sim.ancora_pose = Callable(self, "_ancora_pose")
	sim.centro_pose = Callable(self, "_centro_pose")
	sim.altura_tiro_m = ALTURA_TIRO_M * escala_heroi()
	sim.tela_versus = tela_loading
	sim.carga_partida = carga
	sim.state = "vs" # boot/logo so no login; Ascensao entra direto no loading
	if _rede.is_empty():
		add_child(sim)
	else:
		move_child(sim, -1)
		sim.inicializar_jogo()
		sim.show()
	sim.state = "vs"
	sim.sync_telas()
	# Buffs 3D de volta: a malha aprovada existia, mas a cena parou de criar o nó
	# em algum merge e o jogo voltou ao desenho antigo solto no chão. Religar aqui
	# e desligar o 2D na partida 3D, mantendo regra, tempos e bônus intactos.
	buffs3d = Buffs3DScript.new()
	buffs3d.name = "Buffs3D"
	add_child(buffs3d)
	buffs3d.preparar(Callable(self, "_mundo"), float(sim.buffs_cfg().get("raio_coleta", 40.0)))
	sim.buffs_3d = true
	# Meteoro 3D de volta: a rocha aprovada e os números modulares existiam,
	# mas a cena parou de criar o nó em algum merge e o evento ficou sem
	# desenho na partida 3D, só com a regra rodando na simulação. Religar
	# aqui e atualizar junto dos buffs, mantendo dano, tempo e raio intactos.
	meteoro3d = Meteoro3DScript.new()
	meteoro3d.name = "Meteoro3D"
	add_child(meteoro3d)
	bau3d = Bau3DScript.new()
	bau3d.name = "Bau3D"
	bau3d.preparar(Callable(self, "_mundo"), sim.ccfg("bau_raio", 34.0), sim.ccfg("bau_segundos_para_abrir", 2.5),
		mapa.props_biomas.material.get_shader_parameter("pinceladas") if mapa.get("props_biomas") != null else null)
	add_child(bau3d)
	meteoro3d.preparar(Callable(self, "_mundo"))
	if mapa is MAPA_RUNAS:
		runas3d = RUNAS_3D.new()
		runas3d.name = "Runas3D"
		add_child(runas3d)
		runas3d.preparar(mapa)
	sim.set_process(false)
	sim.set_process_input(false)
	sim.set_process_unhandled_input(false)
	sim.obs_draw = mapa.moitas_obs(PPM, CENTRO)
	process_priority = 100
	_atualizar_camera(1.0)
	if _partida_do_menu:
		var cfg := _cfg_partida
		sim.acc_name = str(cfg.get("acc_name", ""))
		sim.f_name = str(cfg.get("f_name", ""))
		sim.acc_title = str(cfg.get("acc_title", ""))
		sim.acc_guild = str(cfg.get("acc_guild", ""))
		sim.favs = cfg.get("favs", [])
		sim.is_adm = bool(cfg.get("is_adm", false))
		sim.my_cls = str(cfg.get("my_cls", sim.my_cls))
		sim.diff = int(cfg.get("diff", sim.diff))
		sim.ffa_n = int(cfg.get("ffa_n", sim.ffa_n))
		sim.ffa_duplas = bool(cfg.get("ffa_duplas", false))
		sim.my_pocao = str(cfg.get("my_pocao", sim.my_pocao))
		sim.modo3d = true
		# Dojo vem do hub com mode treino: respeitar, nao forcar partida ffa
		sim.mode = str(cfg.get("mode", "ffa"))
		sim.match_vs = str(cfg.get("match_vs", "bots"))
		sim.foe_cls = cfg.get("foe_cls", [])
		sim.ally_cls = cfg.get("ally_cls", [])
		sim.enemy_cls = str(cfg.get("enemy_cls", sim.enemy_cls))
		sim.nomes_bots = cfg.get("bot_names", [])
		sim.refresh_profile()
		if _rede.is_empty() and cfg.has("skin"):
			sim.skin_solo = str(cfg.skin)
	if not _rede.is_empty():
		# ASCENSÃO EM REDE: a sala veio junto; quem começa a partida é o anfitrião, quando
		# todos tiverem carregado (rede/net.gd c_pronto3d / start)
		sim.match_vs = "jogadores"
		sim.lan_open = false
	carga.concluir("simulacao")
	_marcar_etapa("simulacao", t)

	t = Time.get_ticks_msec()
	await _aguardar_frames(1)
	await _preaquecer_audio()
	carga.concluir("audio")
	_marcar_etapa("audio", t)

	t = Time.get_ticks_msec()
	await PREAQUECIMENTO.new(self, carga).rodar(_herois_partida)
	_marcar_etapa("preaquecimento", t)

	t = Time.get_ticks_msec()
	if _partida_do_menu:
		if not _rede.is_empty():
			sim.net.mapa_pronto()
			if not sim.net.in_match:
				sim.state = "rede"   # esperando o anfitrião começar (não é hub/login, senão a cena volta)
		elif sim.mode == "treino":
			sim.begin()   # begin abre start_training, sem versus nem carta
		else:
			if sim.foe_cls.is_empty():
				sim.pick_teams()
			sim.begin()
		sim.sync_text_inputs()
		if bool(_cfg_partida.get("adm_observar_bots", false)) and sim.is_adm and _rede.is_empty():
			sim.adm_entrar_fantasma()
			sim.adm_obs_sem_fog = true
	var erro := _validar_spawn_rede()
	_marcar_etapa("partida", t)
	if erro != "":
		tela_loading.erro = erro
		return
	carga.concluir("rede")
	await _aguardar_frames(2)
	tempos_loading["total"] = Time.get_ticks_msec() - _loading_inicio
	print("[loading] total: %d ms, etapas: %s" % [tempos_loading["total"], JSON.stringify(tempos_loading)])
	carregando = false
	sim.set_process(true)
	sim.set_process_input(true)
	sim.set_process_unhandled_input(true)
	await _aguardar_frames(3)   # os primeiros quadros da partida, os mais pesados, saem atrás da tela
	tela_loading.segurar = false
	tela_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


# ------------------------------------------------------------------ usados por arena3d/preaquecimento.gd
func aquecer_corpo(i: int) -> void:
	_garantir_corpos(i + 1)
	corpos[i].visible = true
	_sincronizar_corpo(corpos[i], sim.P[i], 0.016)


## A pedra do pilar do Atlas é montada por código: no loading, e não no primeiro pilar da luta.
func aquecer_pilar(skin: String) -> void:
	if not _pilar_pronto.has(skin):
		_pilar_pronto[skin] = _montar_pedra_pilar(skin)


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


func _validar_spawn_rede() -> String:
	if sim == null:
		return "A simulação não carregou."
	if _partida_do_menu and _rede.is_empty() and sim.P.is_empty() and sim.foe_cls.is_empty():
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


# pixel da simulação -> posição 3D no chão (em cima do relevo, quando o mapa tem)
func _mundo(x: float, y: float) -> Vector3:
	var mx := (x - CENTRO.x) / PPM
	var mz := (y - CENTRO.y) / PPM
	return Vector3(mx, _altura(mx, mz), mz)


func _altura(mx: float, mz: float) -> float:
	if not _duelo.is_empty():
		return 0.0   # a arena do Duelo Real é plana
	return mapa.altura(mx, mz) if mapa != null and mapa.has_method("altura") else 0.0


# numeros da camera moram em data/camera.json (regra do projeto: numero de
# ajuste fora do codigo). Constantes acima sao so reserva.
static func _cam_num(chave: String, reserva: float) -> float:
	if _cam_cfg.is_empty() and FileAccess.file_exists("res://data/camera.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/camera.json"))
		_cam_cfg = d if d is Dictionary else {}
	return float(_cam_cfg.get(chave, reserva))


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
	# O eixo do tronco dá o lado; o topo medido da cabeça (arena3d/topo_heroi.gd) dá a altura.
	# A folga é em pixels: igual em qualquer tamanho de herói, zoom e inclinação de câmera.
	var topo: Vector3 = modelo.topo_cabeca_global(cam)
	var eixo: Vector3 = modelo.topo_placa_global()
	var tela := Vector2(cam.unproject_position(eixo).x, cam.unproject_position(topo if topo.is_finite() else eixo).y)
	var nome_cfg: Dictionary = sim.UI.nome_cfg()
	var ajuste := float(HeroiVisual3D.placa_cfg().get("ajuste_px", {}).get(m.cls, 0.0))
	return tela - sim.scr_off - Vector2(0.0, BarraVida.altura_total(m, BarraVida.cfg(nome_cfg)) + ajuste)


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
# e bem de perto (2,6 m) sempre se percebe o inimigo.
func _time_enxerga(time: int, o) -> bool:
	var alvo := _metros(o)
	var raio := raio_visao_m()
	for a in sim.P:
		if a.team != time or a.hp <= 0.0:
			continue
		var de := _metros(a)
		var d := de.distance_to(alvo)
		if d < VISAO_PERTO or (d <= raio and mapa.linha_visao_livre(de, alvo)):
			return true
		if _tem_mirante and mapa.revela_mirante(de, alvo):
			return true   # mecânica do Mirante (mapa modular): vê por cima das paredes
	return false


var _fog_img: Image
var _fog_tex: ImageTexture


var _fog_mat: ShaderMaterial
var _fog_malha: MeshInstance3D
var _fog_particulas: Array = []

func _criar_fog() -> void:
	var nunca := alfa_nunca()
	_fog_cols = int(mapa.larg / CELULA_FOG)
	_fog_lins = int(mapa.prof / CELULA_FOG)
	_fog_zerar(nunca)
	var n := _fog_cols * _fog_lins
	_fog_marca.resize(n)
	_fog_na_fila.resize(n)
	_fog_dist_vis.resize(n)
	_fog_dist_olho.resize(n)
	_fog_img = Image.create(_fog_cols, _fog_lins, false, Image.FORMAT_RGBA8)
	_fog_img.fill(Color(nunca, 0.0, 0.0, nunca))   # vermelho = passo anterior, alfa = passo atual
	_fog_bytes = _fog_img.get_data()
	_fog_tex = ImageTexture.create_from_image(_fog_img)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/fog_reel.gdshader")
	mat.set_shader_parameter("fog_tex", _fog_tex)
	# números da apresentação em data/visao.json: véu claro e dessaturado,
	# fade largo e borda da parede suavizada
	mat.set_shader_parameter("alfa_max", nunca)
	mat.set_shader_parameter("escurecer", _vis_num("escurecer", 0.38))
	mat.set_shader_parameter("tirar_cor", _vis_num("tirar_cor", 0.42))
	mat.set_shader_parameter("suave", _vis_num("suave_celulas", 1.4))
	mat.set_shader_parameter("ondula", _vis_num("ondula", 0.0))
	mat.set_shader_parameter("tinta_forca", _vis_num("tinta_forca", 0.18))
	var tinta: Array = _vis_cfg.get("tinta_cor", [0.10, 0.12, 0.22])
	if tinta.size() >= 3:
		mat.set_shader_parameter("tinta", Vector3(float(tinta[0]), float(tinta[1]), float(tinta[2])))
	mat.set_shader_parameter("tamanho_mapa", Vector2(float(mapa.larg), float(mapa.prof)))
	mat.set_shader_parameter("alfa_max", alfa_nunca())
	mat.set_shader_parameter("alfa_fora", 1.0)
	mat.set_shader_parameter("fade_fora_m", maxf(2.5, _vis_num("fade_borda_m", 5.5) * 0.65))
	_fog_mat = mat
	# Acima da zona (2), do selo (3) e das particulas (0): nada vaza pela fog.
	# (a zona em si nao muda; so o veu passa a cobri-la fora da visao)
	mat.render_priority = 6
	var mi := MeshInstance3D.new()
	# Cobertura TOTAL: plano gigante centrado no mapa. O manto so das ilhas
	# deixava grade/cidade/zona sem fog alem da borda, com linha reta dura.
	mi.mesh = _manto_total(0.18)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_fog_malha = mi
	# slider Fog de visão do F10 escala a força do véu ao vivo
	if ambiente != null and ambiente.has_method("ligar_fog"):
		ambiente.ligar_fog(mat, _vis_num("escurecer", 0.38),
			_vis_num("tirar_cor", 0.42), _vis_num("tinta_forca", 0.18))


# pele que cobre o mapa todo a `y` metros do chão: segue o relevo, ou é um plano se o mapa é liso
func _manto_total(y: float) -> PlaneMesh:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600.0, 1600.0) # alem do far da camera/espectador
	pm.center_offset = Vector3(0, y, 0)
	return pm

func _manto(y: float) -> Mesh:
	if mapa.has_method("altura"):
		return mapa.relevo.malha_manto(y)
	var plano := PlaneMesh.new()
	plano.size = Vector2(mapa.larg, mapa.prof)
	plano.center_offset = Vector3(0, y, 0)
	return plano


# máscara nova: nada visto ainda
func _fog_zerar(mostrado: float) -> void:
	var n := _fog_cols * _fog_lins
	_fog_alfa.resize(n)
	_fog_alvo.resize(n)
	_fog_mostrado.resize(n)
	_fog_visto.resize(n)
	_fog_alfa.fill(alfa_nunca())
	_fog_alvo.fill(alfa_nunca())
	_fog_mostrado.fill(mostrado)
	_fog_visto.fill(0)


# guarda a máscara do time atual antes de trocar de espectado
func _fog_guardar() -> void:
	if _fog_time_atual == -999999 or _fog_alvo.is_empty():
		return
	_fog_por_time[_fog_time_atual] = {
		"alfa": _fog_alfa.duplicate(), "alvo": _fog_alvo.duplicate(),
		"visto": _fog_visto.duplicate(), "mostrado": _fog_mostrado.duplicate()}


# carrega a máscara do time. Time novo começa sem explorado herdado:
# só o que ele vê agora entra, e acumula enquanto você assiste ele.
func _fog_carregar(time: int) -> bool:
	if time == _fog_time_atual:
		return false
	_fog_guardar()
	var salvo: Dictionary = _fog_por_time.get(time, {})
	if salvo.is_empty():
		_fog_alfa = PackedFloat32Array()
		_fog_alvo = PackedFloat32Array()
		_fog_visto = PackedByteArray()
		_fog_mostrado = PackedFloat32Array()
		_fog_zerar(-1.0)
	else:
		_fog_alfa = salvo["alfa"].duplicate()
		_fog_alvo = salvo["alvo"].duplicate()
		_fog_visto = salvo["visto"].duplicate()
		_fog_mostrado = salvo["mostrado"].duplicate()
	_fog_time_atual = time
	return true


# recalcula o que o time dos olhos da tela vê (10x por segundo; alfa suaviza).
# Vivo, é o seu time. Espectando, é o time de quem você assiste, igualzinho.
# Sem fog só no Dojo e no observador ADM fantasma, que é outra coisa.
func _coletar_particulas(no: Node) -> void:
	for filho in no.get_children():
		if filho is CPUParticles3D:
			_fog_particulas.append(filho)
		_coletar_particulas(filho)

func _fog_particulas_atualizar(sem_fog: bool) -> void:
	if _fog_particulas.is_empty():
		_coletar_particulas(self) # cenario vivo + lava ja existem aqui
		for p in _fog_particulas:
			if mapa.is_ancestor_of(p):
				p.set_meta("do_mapa", true)
	var ligada: bool = GRAFICOS.em_uso("particulas")
	for p in _fog_particulas:
		if not is_instance_valid(p):
			continue
		if not _duelo.is_empty():
			p.visible = false   # Duelo Real: os fogos somem com o mapa
			continue
		if p.has_meta("do_mapa") and p.emitting != ligada:
			p.emitting = ligada
		if sem_fog or not ligada:
			p.visible = ligada or not p.has_meta("do_mapa")
			continue
		var pos: Vector3 = p.global_position
		var cx := int((pos.x + float(mapa.larg) / 2.0) / CELULA_FOG)
		var cz := int((pos.z + float(mapa.prof) / 2.0) / CELULA_FOG)
		# foguinhos/brasas so onde faz sentido: area ja vista pelo time.
		# Em area nunca vista ficam ocultos (nao vazam pela fog).
		p.visible = cx >= 0 and cz >= 0 and cx < _fog_cols and cz < _fog_lins and _fog_visto[cz * _fog_cols + cx] == 1

# passo inteiro de uma vez: troca de espectado, testes e fotos
func _passo_fog() -> void:
	if _fog_comecar():
		_fog_medir_olhos(_fog_olhos)
		_fog_concluir()


func _fog_agendar(dt: float) -> LoteVisao:
	# em C++ a conta é mais curta que o vaivém de entregar a outro núcleo e esperar
	if _fog_etapa != 1 or _fog_olhos.is_empty() or OS.get_processor_count() <= 1 or CONTAS.nevoa != null:
		return null
	var lote := _fog_lote(_fog_olhos.slice(0, _fog_quantidade(dt)))
	lote.tarefa = WorkerThreadPool.add_task(lote.medir, true, "Visão da arena")
	return lote


func _fog_quantidade(dt: float) -> int:
	return mini(_fog_olhos.size(), ceili(_fog_olhos.size() * dt / FOG_MEDIR_S))


# O mesmo passo repartido entre os quadros: um olho por quadro e, no fim, a máscara. Feito de uma vez só,
# ele segurava a imagem 10 vezes por segundo. Com FPS baixo mede mais olhos por quadro para não atrasar.
func _fog_por_quadro(dt: float, lote: LoteVisao = null) -> void:
	# Nenhuma tarefa sobrevive ao quadro, à troca de cena ou de espectador.
	if lote != null:
		WorkerThreadPool.wait_for_task_completion(lote.tarefa)
	# mapa aberto: o véu nem é desenhado (transparente ele ainda faria a placa copiar a tela inteira)
	_fog_malha.visible = _duelo.is_empty() and not (sim.modo_sem_nevoa() or (_fog_aberta and _fog_fila.is_empty()))
	_fog_t += dt
	_fog_mistura = minf(1.0, _fog_mistura + dt / 0.1)
	_fog_mat.set_shader_parameter("mistura", _fog_mistura)
	match _fog_etapa:
		0:
			if _fog_t >= FOG_CADA_S and _fog_comecar():
				_fog_etapa = 1
			elif _fog_t >= FOG_CADA_S:
				_suavizar_fog(_fog_t)   # sem fog (Dojo, observador): só termina de abrir
				_fog_t = 0.0
		1:
			var n := _fog_quantidade(dt)
			if lote == null:
				_fog_medir_olhos(_fog_olhos.slice(0, n))
			else:
				_fog_receber(lote)
			_fog_olhos = _fog_olhos.slice(n)
			if _fog_olhos.is_empty():
				_fog_etapa = 2
		2:
			_fog_concluir()
			_fog_etapa = 3
		3:
			if _suavizar_fog(_fog_t):
				_fog_mistura = 0.0
				_fog_mat.set_shader_parameter("mistura", 0.0)
			_fog_t = 0.0
			_fog_etapa = 0


# prepara o passo: quem são os olhos e quais células voltam ao véu de base. Falso = não há o que medir.
func _fog_comecar() -> bool:
	if _fog_etapa == 1 or _fog_etapa == 2:
		_fog_mexer(_fog_refazer)   # passo cortado no meio (troca de espectado): o que ele já apagou não fica para trás
	_fog_etapa = 0
	if sim == null or sim.P.is_empty():
		return false
	var _sem_nevoa: bool = sim.modo_sem_nevoa()
	var _adm_sem_fog: bool = sim.get("adm_fantasma") == true and sim.get("adm_obs_sem_fog") == true
	if _fog_mat != null:
		_fog_mat.set_shader_parameter("alfa_fora", 0.0 if (_sem_nevoa or _adm_sem_fog) else 1.0)
	_fog_particulas_atualizar(_sem_nevoa or _adm_sem_fog)
	if _sem_nevoa or _adm_sem_fog:
		if not _fog_aberta:
			_fog_aberta = true
			_fog_guardar()
			_fog_time_atual = -999999
			_fog_alvo.fill(0.0)
			_fog_mexer_tudo()
		return false
	_fog_aberta = false
	var time: int = sim.visao_time()
	_fog_trocou = _fog_carregar(time)
	_fog_olhos = []
	for a in sim.P:
		if a.team == time and a.hp > 0.0:
			_fog_olhos.append(_metros(a))
	var nunca := alfa_nunca()
	var explorado := alfa_explorado()
	# Só as células perto de um olho mudam; as que ele acabou de deixar voltam ao véu de base.
	_fog_refazer = PackedInt32Array(range(_fog_alvo.size())) if _fog_trocou else _fog_perto
	_fog_perto = PackedInt32Array()
	if CONTAS.nevoa != null:
		var feito: Array = CONTAS.nevoa.comecar(_fog_refazer, _fog_marca, _fog_alvo, _fog_visto, nunca, explorado)
		_fog_marca = feito[0]
		_fog_alvo = feito[1]
		return true
	for i in _fog_refazer:
		_fog_marca[i] = 0
		_fog_alvo[i] = explorado if _fog_visto[i] == 1 else nunca
	return true


# com todos os olhos medidos, decide o véu de cada célula
func _fog_concluir() -> void:
	var raio := raio_visao_m()
	var fade_m := _vis_num("fade_borda_m", 5.5)
	var nunca := alfa_nunca()
	var explorado := alfa_explorado()
	var alcance := raio + fade_m * 0.5
	var por_celula := _fog_perto
	if CONTAS.nevoa != null:
		var feito: Array = CONTAS.nevoa.concluir([_fog_marca, _fog_perto, _fog_dist_vis, _fog_dist_olho, LONGE_FOG],
			_fog_visto, _fog_alvo, raio, fade_m, nunca, explorado)
		_fog_visto = feito[0]
		_fog_alvo = feito[1]
		por_celula = PackedInt32Array()
	for i in por_celula:
		var dist_vis := _fog_dist_vis[i]
		if dist_vis < LONGE_FOG:
			_fog_visto[i] = 1
			# degradê largo na borda do raio: dentro claro, na borda meio véu
			_fog_alvo[i] = explorado * forca_fog(dist_vis, raio, fade_m)
		elif _fog_marca[i] == 2:   # só o Mirante enxerga
			_fog_visto[i] = 1
			_fog_alvo[i] = 0.0
		else:
			var base: float = explorado if _fog_visto[i] == 1 else nunca
			# fora do raio o véu fecha aos poucos na mesma largura do fade,
			# sem degrau de anel entre a última célula vista e o nunca visto.
			# Atrás de parede dentro do raio, quem suaviza o corte é o
			# desfoque da máscara no shader (suave_celulas).
			var dist_olho := _fog_dist_olho[i]
			_fog_alvo[i] = lerpf(explorado, base, smoothstep(raio, alcance, dist_olho)) if dist_olho > raio else base
	_fog_mexer(_fog_refazer)
	_fog_mexer(_fog_perto)
	if _fog_trocou:
		# troca de espectado troca a fog no mesmo passo, sem frame da anterior
		_fog_alfa = _fog_alvo.duplicate()
		_fog_mostrado.fill(-1.0)
		_fog_mexer_tudo()
		_suavizar_fog(0.2)


func _fog_medir_olhos(olhos: Array) -> void:
	var lote := _fog_lote(olhos)
	lote.medir()
	_fog_receber(lote)


func _fog_lote(olhos: Array) -> LoteVisao:
	var lote := LoteVisao.new()
	lote.raio = raio_visao_m()
	lote.fade_m = _vis_num("fade_borda_m", 5.5)
	lote.meia_l = mapa.larg * 0.5
	lote.meio_p = mapa.prof * 0.5
	lote.cols = _fog_cols
	lote.lins = _fog_lins
	lote.altos = mapa.altos.duplicate()
	# RelevoMapa é RefCounted, com tabelas imutáveis depois da construção.
	var relevo = mapa.get("relevo")
	if relevo != null and relevo.tem:
		lote.relevo = relevo
	for olho: Vector2 in olhos:
		lote.olhos.append(olho)
		var mirante: bool = _tem_mirante and mapa.revela_mirante(olho, olho)
		lote.mirantes.append(float(mapa.layout["mecanicas"]["mirante"]["raio_m"]) if mirante else 0.0)
	lote.marca = _fog_marca.duplicate()
	lote.perto = _fog_perto.duplicate()
	lote.dist_vis = _fog_dist_vis.duplicate()
	lote.dist_olho = _fog_dist_olho.duplicate()
	return lote


func _fog_receber(lote: LoteVisao) -> void:
	_fog_marca = lote.marca
	_fog_perto = lote.perto
	_fog_dist_vis = lote.dist_vis
	_fog_dist_olho = lote.dist_olho


# Um lote usa só dados próprios e lê os olhos na mesma ordem da simulação.
class LoteVisao:
	var tarefa := -1
	var raio: float
	var fade_m: float
	var meia_l: float
	var meio_p: float
	var cols: int
	var lins: int
	var altos: Array
	var relevo: RefCounted
	var olhos := PackedVector2Array()
	var mirantes := PackedFloat64Array()
	var marca: PackedByteArray
	var perto: PackedInt32Array
	var dist_vis: PackedFloat32Array
	var dist_olho: PackedFloat32Array

	func medir() -> void:
		if CONTAS.nevoa != null:
			var alto: Array = [] if relevo == null else [relevo._h, relevo._gx, relevo._gz, relevo.celula_m, relevo.n_col, relevo.n_lin,
				relevo.plato_m, relevo.visao_beirada_m]
			var feito: Array = CONTAS.nevoa.medir(olhos, mirantes, altos, PackedFloat64Array([raio, fade_m, meia_l, meio_p, CELULA_FOG,
				LONGE_FOG, VISAO_PERTO, cols, lins]), alto, [marca, perto, dist_vis, dist_olho])
			marca = feito[0]
			perto = feito[1]
			dist_vis = feito[2]
			dist_olho = feito[3]
			return
		var alcance := raio + fade_m * 0.5
		var claro := raio - maxf(0.1, fade_m) * 0.5
		for indice in olhos.size():
			var olho := olhos[indice]
			var raio_mirante := mirantes[indice]
			var longe := maxf(alcance, raio_mirante)
			# paredes ao alcance do olho: a linha de visão não testa o mapa inteiro
			var volta := Rect2(olho, Vector2.ZERO).grow(raio)
			var paredes: Array[Rect2] = []
			for r: Rect2 in altos:
				if volta.intersects(r):
					paredes.append(r.grow(-0.04))
			var c0 := maxi(0, int((olho.x - longe + meia_l) / CELULA_FOG))
			var c1 := mini(cols - 1, int((olho.x + longe + meia_l) / CELULA_FOG))
			var l0 := maxi(0, int((olho.y - longe + meio_p) / CELULA_FOG))
			var l1 := mini(lins - 1, int((olho.y + longe + meio_p) / CELULA_FOG))
			for l in range(l0, l1 + 1):
				var y := -meio_p + (l + 0.5) * CELULA_FOG
				for c in range(c0, c1 + 1):
					var i := l * cols + c
					if marca[i] == 0:
						marca[i] = 1
						perto.append(i)
						dist_vis[i] = LONGE_FOG
						dist_olho[i] = LONGE_FOG
					var centro := Vector2(-meia_l + (c + 0.5) * CELULA_FOG, y)
					var d := olho.distance_to(centro)
					if d < dist_olho[i]:
						dist_olho[i] = d
					var ja := dist_vis[i]
					if ja <= d or ja <= claro:
						continue
					var livre := d < VISAO_PERTO
					if not livre and d <= raio:
						livre = true
						var caixa := Rect2(olho, Vector2.ZERO).expand(centro)
						for parede in paredes:
							if caixa.intersects(parede) and MAPA._segmento_cruza_rect(olho, centro, parede):
								livre = false
								break
						if livre and relevo != null:
							livre = relevo.visao_livre(olho, centro)
					if livre:
						dist_vis[i] = d
					elif d <= raio_mirante:
						marca[i] = 2


# põe células na fila de suavização; quem já chegou no alvo sai dela em _suavizar_fog
func _fog_mexer(lista: PackedInt32Array) -> void:
	if CONTAS.nevoa != null:
		var feito: Array = CONTAS.nevoa.mexer(_fog_fila, _fog_na_fila, lista)
		_fog_fila = feito[0]
		_fog_na_fila = feito[1]
		return
	for i in lista:
		if _fog_na_fila[i] == 0:
			_fog_na_fila[i] = 1
			_fog_fila.append(i)


func _fog_mexer_tudo() -> void:
	_fog_mexer(PackedInt32Array(range(_fog_alvo.size())))


# Anda o véu até o alvo e manda a máscara nova para a placa. Verdadeiro = a máscara mudou.
func _suavizar_fog(dt: float) -> bool:
	var k := minf(1.0, dt * 9.0)
	if CONTAS.nevoa != null:
		var havia := not _fog_mexidas.is_empty()
		var feito: Array = CONTAS.nevoa.suavizar([_fog_alfa, _fog_mostrado, _fog_na_fila, _fog_bytes, _fog_fila, _fog_mexidas], _fog_alvo, k)
		_fog_alfa = feito[0]
		_fog_mostrado = feito[1]
		_fog_na_fila = feito[2]
		_fog_bytes = feito[3]
		_fog_fila = feito[4]
		_fog_mexidas = feito[5]
		return _fog_mandar(havia or not _fog_mexidas.is_empty())
	var ainda := PackedInt32Array()
	var mexidas := PackedInt32Array()
	for i in _fog_mexidas:
		_fog_bytes[i * 4] = _fog_bytes[i * 4 + 3]   # chegou: o passo anterior é igual ao atual
	for i in _fog_fila:
		var alvo := _fog_alvo[i]
		var alfa := lerpf(_fog_alfa[i], alvo, k)
		var chegou := absf(alfa - alvo) < 0.002
		if chegou:
			alfa = alvo
			_fog_na_fila[i] = 0
		else:
			ainda.append(i)
		_fog_alfa[i] = alfa
		var antes := _fog_mostrado[i]
		if absf(alfa - antes) > 0.004 or (chegou and alfa != antes):
			_fog_mostrado[i] = alfa
			_fog_bytes[i * 4 + 3] = clampi(int(alfa * 255.0), 0, 255)
			mexidas.append(i)
	_fog_fila = ainda
	var mudou := not mexidas.is_empty() or not _fog_mexidas.is_empty()
	_fog_mexidas = mexidas
	return _fog_mandar(mudou)


func _fog_mandar(mudou: bool) -> bool:
	if mudou:
		_fog_img.set_data(_fog_cols, _fog_lins, false, Image.FORMAT_RGBA8, _fog_bytes)
		_fog_tex.update(_fog_img)
	return mudou


# ------------------------------------------------------------------ Zona Juízo Celestial
func _criar_zona() -> void:
	# Terreno fora da zona: plano com máscara radial, abaixo do fog e dos heróis.
	_zona_terreno_mat = ShaderMaterial.new()
	_zona_terreno_mat.shader = load("res://shaders/zona_terreno.gdshader")
	_zona_terreno_mat.set_shader_parameter("tamanho_m", Vector2(mapa.larg, mapa.prof))
	_zona_terreno_mat.render_priority = 2
	_zona_terreno = MeshInstance3D.new()
	_zona_terreno.mesh = _manto(0.11)   # acima do piso das pontes (0,08 m)
	_zona_terreno.material_override = _zona_terreno_mat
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
	var mostrar: bool = sim.mode in ["ffa", "3x3"] and sim.state in ["play", "over"] and _duelo.is_empty()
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
	if not mostrar:
		# O parâmetro global persiste entre rodadas e modos.
		RenderingServer.global_shader_parameter_set("zona_cor_forca", 0.0)
		return
	_zona_parede.position = Vector3(centro_m.x, altura * 0.5, centro_m.y)
	if raio > 0.0:
		_zona_parede.scale = Vector3(raio, altura / ZONA_ALTURA, raio)
	_zona_anel.position = Vector3(centro_m.x, 0.24, centro_m.y)
	_zona_anel.scale = Vector3(raio + 0.3, 1.0, raio + 0.3)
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
	_zona_anel_mat.set_shader_parameter("escala_m", raio + 0.3)
	_zona_destino_mat.set_shader_parameter("escala_m", raio_destino + 0.3)
	_zona_anel_mat.set_shader_parameter("raio_m", raio)
	_zona_destino_mat.set_shader_parameter("raio_m", raio_destino)
	_zona_mat.set_shader_parameter("urgencia", urgencia)
	_zona_mat.set_shader_parameter("fechando", 1.0 if aviso or fechando else 0.0)
	var pulso_fase := 0.9 if bool(estado["pulsando_para_fase"]) else 0.0
	_zona_anel_mat.set_shader_parameter("glow", float(cfg.get("anel_glow", 0.6)) * pulso)
	_zona_anel_mat.set_shader_parameter("intensidade", (1.25 + urgencia * 0.9 + (0.65 if aviso or fechando else 0.0) + pulso_fase) * pulso)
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
	var p0 = sim.P[0]
	if p0.hp <= 0.0 and sim.mode in ["ffa", "3x3", "runas"]:
		return sim.spect_target()
	return p0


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
	if sim != null and (sim.adm_fantasma or sim.adm_zoom_livre):
		return sim.adm_obs_inclinacao   # slider do painel ADM, só na inspeção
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
	# relevo: o raio para no primeiro chão que encontra, do platô para baixo
	if mapa != null and mapa.has_method("raio_no_chao"):
		p = mapa.raio_no_chao(o, d, p)
	return Vector2(p.x * PPM + CENTRO.x, p.z * PPM + CENTRO.y)


static func escala_heroi() -> float:
	return _cam_num("escala_heroi", ESCALA_HEROI)


func _atualizar_camera(dt: float) -> void:
	_trocar_plano()
	var alvo := Vector3.ZERO
	var zoom := 1.0
	var observador: bool = sim != null and sim.adm_fantasma
	if observador:
		# só observador, sem personagem nenhum: a câmera voa pelo mapa
		alvo = _mundo(sim.adm_obs_pos.x, sim.adm_obs_pos.y) + Vector3(0, sim.adm_obs_altura_m, 0)
	elif _lutando():
		var quem = _quem_segue()
		alvo = _mundo(quem.x, quem.y)
		# olha para onde o jogador mira: anda um pouco na direção do mouse
		if quem == sim.P[0] and quem.hp > 0.0 and sim.state == "play":
			alvo += olhar_mira(quem)
		zoom = sim.fx.zoom if _duelo.is_empty() else 1.0   # no Duelo Real a câmera é a da partida, sem aproximar
		if zoom > 1.01:
			alvo = alvo.lerp(_mundo(sim.fx.focus.x, sim.fx.focus.y),
				clampf((zoom - 1.0) / 0.4, 0.0, 1.0) * 0.85)
	if not observador:
		alvo.x = clampf(alvo.x, -mapa.larg * 0.5 + 6.0, mapa.larg * 0.5 - 6.0)
		alvo.z = clampf(alvo.z, -mapa.prof * 0.5 + 5.0, mapa.prof * 0.5 - 5.0)
	cam_alvo = cam_alvo.lerp(alvo, minf(1.0, dt * (12.0 if observador else 5.0)))
	sim.view_zoom = lerpf(sim.view_zoom, sim.view_zoom_target, minf(1.0, dt * 10.0))
	# a rodinha do jogo vai de 0,55 a 1,3; aqui ela só ajusta mais ou menos 10 por cento.
	# Zoom destravado do painel ADM passa bem além, até ver o mapa inteiro.
	var faixa := _cam_num("zoom_faixa", ZOOM_FAIXA)
	var zoom_vista: float = sim.view_zoom / ZOOM_PADRAO if (sim.adm_zoom_livre or observador) \
		else clampf(sim.view_zoom / ZOOM_PADRAO, 1.0 - faixa, 1.0 + faixa)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	var largura := largura_vista() / (zoom * zoom_vista)
	var pr := deg_to_rad(inclinacao_atual())
	cam.size = largura
	var dist: float = 46.0
	if cam.projection == Camera3D.PROJECTION_PERSPECTIVE:
		# perspectiva: a distância dá a mesma largura de chão no ponto seguido
		dist = distancia_perspectiva(largura, cam.fov)
	var giro := deg_to_rad(sim.adm_obs_giro_graus) if (sim.adm_zoom_livre or observador) else 0.0
	cam.position = cam_alvo + Vector3(sin(giro) * cos(pr), sin(pr), cos(giro) * cos(pr)) * dist
	cam.far = 900.0 if (sim.adm_zoom_livre or observador) else 260.0
	cam.look_at(cam_alvo, Vector3.UP)
	var tremor: Vector2 = sim.fx.offset() / PPM if _lutando() else Vector2.ZERO
	cam.h_offset = -tremor.x * 0.6
	cam.v_offset = tremor.y * 0.6


## Duelo Real: quem está nele deixa de ver o mapa e tudo o que é do mapa, e a câmera corta de um plano para o outro.
func _trocar_plano() -> void:
	var antes := not _duelo.is_empty()
	_duelo = Anthares3D.duelo_na_tela(sim) if sim != null and _lutando() and not sim.adm_fantasma else {}
	var agora := not _duelo.is_empty()
	if agora == antes:
		return
	for no in [mapa, _chao_rachado, bau3d, runas3d, synty]:
		if no is Node3D:
			no.visible = not agora
	_fog_particulas_atualizar(sim.modo_sem_nevoa())
	if agora:   # na volta não: o golpe que acabou com o duelo termina de aparecer
		sim.fx.trocar_plano()
		_vfx_piloto.trocar_plano()
		vfx_camadas.trocar_plano(sim)


# um boneco por lutador: 12 já prontos e o resto criado quando a fila é maior (até 60)
func _garantir_corpos(n: int) -> void:
	while corpos.size() < n:
		var b := _criar_corpo()
		b.visible = false
		corpos.append(b)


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
	anel.position = Vector3(0, 0.07, 0)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corpo.add_child(anel)
	# sombra de contato padronizada: disco macio sob todo lutador, sprite ou
	# 3D, para o elenco assentar no chão com o mesmo peso visual
	var contato := MeshInstance3D.new()
	contato.name = "Contato"
	var disco := CylinderMesh.new()
	disco.top_radius = 0.52
	disco.bottom_radius = 0.58
	disco.height = 0.02
	disco.radial_segments = 24
	contato.mesh = disco
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.albedo_color = Color(0.05, 0.04, 0.08, 0.34)
	cm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	contato.material_override = cm
	contato.position = Vector3(0, 0.035, 0)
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


func _skin(m) -> String:
	return SkinsHeroi.na_luta(sim, m)


func _sincronizar_corpo(corpo: Node3D, m, dt: float) -> void:
	# carta Titã: o corpo cresce para todo mundo (m.mods vem no estado da rede)
	corpo.scale = Vector3.ONE * escala_heroi() * (1.0 + sim.modv(m, "corpo"))
	var sp: Sprite3D = corpo.get_node("Sprite")
	var modelo = corpo.get_node("Modelo3D")
	var palha: bool = m.dummy and not m.dojo_sim
	var boneco = corpo.get_node_or_null("BonecoTreino")
	if boneco != null:
		boneco.visible = palha
	if palha:
		if boneco == null:
			boneco = BonecoTreino3D.new()
			corpo.add_child(boneco)
		sp.visible = false
		modelo.visible = false
		(corpo.get_node("Contorno") as Sprite3D).visible = false
		corpo.position = _mundo(m.x, m.y) + Vector3(0, m.z / PPM * 0.6, 0)
		boneco.sincronizar(m, sim.team_col(m), dt)
		var anel_p: MeshInstance3D = corpo.get_child(2)
		(anel_p.material_override as StandardMaterial3D).albedo_color = sim.team_col(m)
		anel_p.visible = true
		return
	var usa_3d: bool = herois_3d and HeroiVisual3D.tem_modelo(m.cls) and modelo.configurar(m.cls, "", _skin(m))
	modelo.visible = usa_3d
	sp.visible = not usa_3d
	var contorno: Sprite3D = corpo.get_node("Contorno")
	contorno.visible = not usa_3d
	if usa_3d:
		corpo.position = _mundo(m.x, m.y) + Vector3(0, m.z / PPM * 0.6, 0)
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
		sp.flip_h = cos(m.f) < 0.0
		contorno.texture = tex
		contorno.offset = sp.offset
		contorno.pixel_size = sp.pixel_size * 1.045
		contorno.flip_h = sp.flip_h
	corpo.position = _mundo(m.x, m.y) + Vector3(0, m.z / PPM * 0.6, 0)
	var mod := Color(1, 1, 1, 0.55 if m.inv > 0.0 else 1.0)
	if m.frz > 0.0:
		mod = Color(0.7, 0.9, 1.0, 1.0)
	if m.flash > 0.0:
		mod = Color(3.0, 3.0, 3.0, mod.a)
	if m.hp <= 0.0 and sim.mode in ["3x3", "ffa", "runas"]:
		mod.a = clampf((m.respawn - (sim.respawn_time() - 1.4)) / 0.6, 0.0, 1.0)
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


# parede de gelo do Boreas (assets/mag/efeitos/muralha_gelo.gd) e pilares do Atlas
func _sincronizar_gelo() -> void:
	var paredes: Array = sim.paredes_na_tela()
	var gelos: Array = []
	var lapides: Array = []
	var pilares: Array = []
	for parede in paredes:
		if parede.get("atlas_pilar", false):
			pilares.append(parede)
		elif str(parede.get("skin", "")) != "":
			lapides.append(parede)
		else:
			gelos.append(parede)
	if _muralha == null:
		_muralha = MuralhaGelo.new()
		add_child(_muralha)
	_muralha.sincronizar(gelos, Callable(self, "_mundo"), get_process_delta_time())
	if _lapides == null and not lapides.is_empty():
		_lapides = MuralhaLapides.new()
		add_child(_lapides)
	if _lapides != null:
		_lapides.sincronizar(lapides, Callable(self, "_mundo"), get_process_delta_time())
	while pilar_pool.size() < pilares.size():
		pilar_pool.append(_criar_pilar_atlas(str(pilares[pilar_pool.size()].get("skin", ""))))
	var pil: Dictionary = _cfg_pilar().get("pilares", {})
	var subida := maxf(0.05, float(pil.get("subida_s", 0.35)))
	var descida := maxf(0.05, float(pil.get("descida_s", 0.4)))
	for i in range(pilar_pool.size()):
		# pilar que já acabou: só esconde (antes lia uma parede que não existe mais e travava aqui,
		# deixando o pilar de pé na tela depois de cair)
		if i >= pilares.size():
			pilar_pool[i].visible = false
			continue
		# nunca reaproveita o pilar de uma skin em outra
		if str(pilar_pool[i].get_meta("skin", "")) != str(pilares[i].get("skin", "")):
			pilar_pool[i].queue_free()
			pilar_pool[i] = _criar_pilar_atlas(str(pilares[i].get("skin", "")))
		var no: Node3D = pilar_pool[i]
		no.visible = true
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


## Tudo que a cena principal precisa ao receber o jogador de volta. O modo vai junto para a revanche
## abrir a mesma partida; o Dojo não é partida e volta para a Ascensão, o padrão do menu.
static func dados_volta(s) -> Dictionary:
	return {"acc_name": s.acc_name, "f_name": s.f_name,
		"acc_title": s.acc_title, "acc_guild": s.acc_guild, "favs": s.favs, "is_adm": s.is_adm,
		"my_cls": s.my_cls, "diff": s.diff, "ffa_n": s.ffa_n,
		"ffa_duplas": s.ffa_duplas, "mode": "ffa" if s.mode == "treino" else s.mode,
		"hub_resultado": resultado_partida(s),
		"rede": s.net.estado_sala() if s.net != null and s.net.role != "" else {}}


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


var _passo_pos: Dictionary = {}
var _passo_acc: Dictionary = {}; var _passo_var: Dictionary = {}
## Passos por superficie/velocidade/distancia: proprio, outros jogadores e bots, sem poluir.
func _passos(dt: float) -> void:
	if sim == null or sim.P.is_empty() or not _lutando():
		return
	var eu = sim.visao_quem()
	for i in range(sim.P.size()):
		var f = sim.P[i]
		if f.hp <= 0.0 or sim.fora_da_tela(f):
			continue
		if _passo_no_pe(f):   # herói com passo próprio (data/herois_3d.json, locomocao.passo_efeito)
			_passo_pos[i] = Vector2(f.x, f.y)
			continue
		var pos := Vector2(f.x, f.y)
		var vel_ms: float = pos.distance_to(_passo_pos.get(i, pos)) / PPM / maxf(dt, 0.001)
		_passo_pos[i] = pos
		if vel_ms < 0.8:
			_passo_acc[i] = 0.0
			continue
		_passo_acc[i] = float(_passo_acc.get(i, 0.0)) + dt
		var intervalo := Passos.intervalo_s(vel_ms)
		if _passo_acc[i] < intervalo:
			continue
		_passo_acc[i] = fmod(_passo_acc[i], intervalo)
		var proprio: bool = f == eu
		var delta_m := Vector2(f.x - eu.x, f.y - eu.y) / PPM
		var aud := Passos.audibilidade(delta_m.length(), proprio)
		if float(aud["vol_db"]) <= -59.0:
			continue
		_passo_var[i] = (int(_passo_var.get(i, 0)) + 1) % 4
		sim.sfx.passo(_superficie_em(pos), float(aud["vol_db"]), 0.0 if proprio else Passos.pan_de(delta_m), float(aud["corte_hz"]), _passo_var[i] + i * 7)


# superfície debaixo do pé: o mapa de 105 m responde pelo bioma pintado ali; os outros, pela regra do passos.gd
func _superficie_em(pos: Vector2) -> String:
	if "props_biomas" in mapa and mapa.props_biomas != null:
		var p := (pos - CENTRO) / PPM
		return {"jardim": "grama", "gelo": "gelo", "deserto": "areia", "lava": "lava"}.get(mapa.props_biomas.bioma_em(p.x, p.y), "pedra")
	return Passos.superficie_em("dojo" if mapa.get_script() == MAPA_DOJO else "", pos, CENTRO, PPM)



## Passo no quadro em que o pé toca o chão, para o herói que tem "passo_efeito". Devolve false se ele
## não tem ou não está à vista: aí vale o passo comum, por cadência, e a poeira não entrega ninguém escondido.
func _passo_no_pe(f) -> bool:
	var modelo = _modelo_do_lutador(f)
	if modelo == null or not corpos[sim.P.find(f)].visible or modelo.peso.cfg.get("pes", []).is_empty():
		return false
	if modelo.peso.pisou.get_connections().is_empty():
		modelo.peso.pisou.connect(_pisou.bind(modelo))
	modelo.set_meta("dono_passo", f)
	return true


func _pisou(posicao: Vector3, _forca: float, estado: String, modelo: Node3D) -> void:
	var f = modelo.get_meta("dono_passo", null)
	if f == null or not is_instance_valid(f) or f.hp <= 0.0 or not _lutando():
		return
	var cfg: Dictionary = modelo.peso.cfg
	var chave := str(cfg.get("passo_efeito_dash" if estado == "dash" else "passo_efeito", ""))
	# disparar direto (sem g.fx.skill): cada PC anima os próprios corpos, então isto não vai pela rede
	# som do passo no contato do pe (sincroniza com a corrida)
	var eu_passo = sim.visao_quem()
	var pos_passo := Vector2(f.x, f.y)
	var aud_passo: Dictionary = Passos.audibilidade(pos_passo.distance_to(Vector2(eu_passo.x, eu_passo.y)) / PPM, f == eu_passo)
	if float(aud_passo["vol_db"]) > -59.0:
		var var_passo: int = int(modelo.get_meta("var_passo", 0))
		modelo.set_meta("var_passo", var_passo + 1)
		sim.sfx.passo(_superficie_em(pos_passo), float(aud_passo["vol_db"]), Passos.pan_de((pos_passo - Vector2(eu_passo.x, eu_passo.y)) / PPM), float(aud_passo["corte_hz"]), var_passo)
	sim.fx.skills.disparar(chave, f, {"x": posicao.x * PPM + CENTRO.x, "y": posicao.z * PPM + CENTRO.y, "variante": _skin(f)})


func _process(dt: float) -> void:
	if carregando or sim == null or mapa == null:
		return
	MEDIDOR.quadro(sim, TEL.mede_quadro(sim))
	var medida := MEDIDOR.agora()
	_passos(dt)
	if _partida_do_menu and not _voltando and sim.state in ["hub", "login", "pos"]:
		# fim da partida ou saída pelo ESC: devolve para a cena principal, direto no hub
		_voltando = true
		Engine.set_meta("arena3d_volta", dados_volta(sim))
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
	atualizar_cena(dt)
	MEDIDOR.somar(MEDIDOR.CENA, medida)


## Põe na cena 3D o que está acontecendo na simulação: câmera, corpos, efeitos, zona e névoa.
func atualizar_cena(dt: float) -> void:
	_atualizar_camera(dt)
	_atualizar_zona()
	if not _lutando():
		sim.transform = Transform2D.IDENTITY
		for corpo in corpos:
			corpo.visible = false
		for holo in hologramas_aion:
			holo.visible = false
		for pilar in pilar_pool:
			pilar.visible = false
		for firmamento in firmamento_pool:
			firmamento.visible = false
		if _muralha != null:
			_muralha.visible = false
		if _lapides != null:
			_lapides.visible = false
		if _vultos != null:
			_vultos.visible = false
		if buffs3d != null:
			buffs3d.visible = false
		if meteoro3d != null:
			meteoro3d.visible = false
		if bau3d != null:
			bau3d.esconder()
		if selo_arcano != null:
			selo_arcano.esconder()
		return
	_garantir_loot()
	if buffs3d != null:
		buffs3d.visible = _duelo.is_empty()
		buffs3d.atualizar(sim, dt)
	if meteoro3d != null:
		meteoro3d.visible = _duelo.is_empty()
		meteoro3d.atualizar(sim, dt)
	if bau3d != null:
		bau3d.atualizar(sim, dt)
	var foco = _quem_segue()
	var foco_px: Vector2 = sim.adm_obs_pos if sim.adm_fantasma else (Vector2(foco.x, foco.y) if foco != null else Vector2.ZERO)
	# plano na altura do foco: sem isto a beirada do platô entortaria o desenho do chão
	var h_foco := _mundo(foco_px.x, foco_px.y).y
	sim.transform = transformacao_chao(func(x: float, y: float) -> Vector2:
		var p := _mundo(x, y)
		return cam.unproject_position(Vector3(p.x, h_foco, p.z)), sim.scr_off, foco_px)
	# trocou de espectado, a fog troca antes dos corpos, no mesmo frame
	if not sim.modo_sem_nevoa() and sim.visao_time() != _fog_time_atual:
		_passo_fog()
	# Enquanto o jogo atualiza os modelos, medir as linhas de visão sem acessar a cena.
	var lote := _fog_agendar(dt)
	_garantir_corpos(sim.P.size())
	for i in range(corpos.size()):
		var mostrar: bool = i < sim.P.size() and sim.body_visible(sim.P[i]) \
			and sim.seen_by(sim.visao_time(), sim.P[i]) \
			and not (sim.get("adm_fantasma") == true and i == 0)
		corpos[i].visible = mostrar
		if mostrar:
			var passo := _passo_do_corpo(i, sim.P[i], dt)
			if passo > 0.0:
				_sincronizar_corpo(corpos[i], sim.P[i], passo)
	if runas3d != null:
		runas3d.atualizar(sim, dt)
	if mapa.has_method("atualizar_dojo"):
		mapa.atualizar_dojo(sim, dt)   # carga suprema acesa ou recarregando
	_sincronizar_gelo()
	if _chao_rachado != null:
		_chao_rachado.call("sincronizar", sim.paredes_na_tela(), Callable(self, "_mundo"))
	_sincronizar_hologramas_aion(dt)
	_sincronizar_lanternas(dt)
	_sincronizar_drenos(dt)
	_sincronizar_laminas()
	if _lyra == null and sim.P.any(func(m): return m.cls == "arc"):
		_lyra = preload("res://arena3d/lyra_vfx_3d.gd").new()
		add_child(_lyra)
	sim.lyra_vfx_3d = _lyra != null and sim.altura_tiro_m > 0.0
	if _lyra != null:
		_lyra.visible = sim.lyra_vfx_3d
		if _lyra.visible:
			_lyra.atualizar(sim, _mundo)
	_sincronizar_obeliscos(dt)
	_sincronizar_anthares(dt)
	_sincronizar_solenne(dt)
	_sincronizar_vultos(dt)
	_sincronizar_sirius(dt)
	_chao_vivo.atualizar(sim, _mundo, dt)
	_drenar_vfx_piloto()
	if selo_arcano != null:
		selo_arcano.atualizar(sim, _mundo)
	vfx_camadas.atualizar(self, dt)
	if nocthar_visual != null:
		nocthar_visual.atualizar(sim, corpos, Callable(self, "_mundo"), dt)
	if juice != null:
		var pes: Array = []
		for i in range(sim.P.size()):
			var f = sim.P[i]
			var ve: bool = i < corpos.size() and corpos[i].visible
			pes.append(_mundo(f.x, f.y) if ve else Vector3(INF, INF, INF))
		juice.pele = sim._skin_de
		juice.acompanhar(sim.P, pes, dt, sim.gtime)
		synty.atualizar(sim)
	mapa.atualizar_fade(Vector2((sim.adm_obs_pos.x - CENTRO.x) / PPM, (sim.adm_obs_pos.y - CENTRO.y) / PPM) \
		if sim.adm_fantasma else _metros(_quem_segue()), dt)
	_fog_por_quadro(dt, lote)


## Quanto tempo a pose do lutador anda neste quadro. Quem está longe da tela só atualiza a pose a cada
## FORA_DA_TELA quadros, cada um na sua vez, com o tempo somado; perto da borda já volta a ser todo quadro.
func _passo_do_corpo(i: int, m, dt: float) -> float:
	while _tempo_corpo.size() <= i:
		_tempo_corpo.append(0.0)
	_tempo_corpo[i] += dt
	if (Engine.get_process_frames() + i) % FORA_DA_TELA != 0 and dt > 0.0 \
			and not sim.na_tela_chao(m.x, m.y, 60.0):
		return 0.0
	var passo := _tempo_corpo[i]
	_tempo_corpo[i] = 0.0
	return passo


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
			"slash_espada":   # Vesper e Aion: a linha tinha se perdido e os cortes não apareciam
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

# o Aion de verdade (moita e névoa escondem o clone junto, sem revelar destino).
# lanterna no chão e fio de luz do Mori: só existe se houver um na partida
func _sincronizar_lanternas(dt: float) -> void:
	if _lanternas == null:
		if not sim.P.any(func(m): return m.cls == "mori"):
			return
		_lanternas = MoriLanterna.new()
		add_child(_lanternas)
	_lanternas.atualizar(sim, _mundo, func(m) -> bool:
		var i: int = sim.P.find(m)
		return i >= 0 and i < corpos.size() and corpos[i].visible, dt)


# círculo e fios de luz da ult da Aurelia: só existe se houver uma na partida
func _sincronizar_drenos(dt: float) -> void:
	if _drenos == null:
		if not sim.P.any(func(m): return m.cls == "aurelia"):
			return
		_drenos = AureliaUlt.new()
		add_child(_drenos)
	_drenos.atualizar(sim, _mundo, func(m) -> bool:
		var i: int = sim.P.find(m)
		return i >= 0 and i < corpos.size() and corpos[i].visible, dt)


# obeliscos do Tekton e o que liga eles: só existe se houver um na partida
func _sincronizar_obeliscos(dt: float) -> void:
	if _obeliscos == null:
		if not sim.P.any(func(m): return m.cls == "tekton"):
			return
		_obeliscos = TektonObeliscos.new()
		add_child(_obeliscos)
	_obeliscos.atualizar(sim, _mundo, dt)


# lâminas do Gravion no chão e no ar: só existe se houver um na partida
func _sincronizar_laminas() -> void:
	if _laminas == null:
		if not sim.P.any(func(m): return m.cls == "gravion"):
			return
		_laminas = GravionLaminas.new()
		add_child(_laminas)
	_laminas.atualizar(sim, _mundo, func(m) -> bool:
		var i: int = sim.P.find(m)
		return i >= 0 and i < corpos.size() and corpos[i].visible)


# rastros e áreas que ficam no chão, de qualquer herói
@onready var _chao_vivo := _novo_chao_vivo()

func _novo_chao_vivo() -> Node3D:
	var no := ChaoVivo.new()
	add_child(no)
	return no


# onda, anel e sala do duelo do Anthares: só existe se houver um na partida
func _sincronizar_anthares(dt: float) -> void:
	if _anthares == null:
		if not sim.P.any(func(m): return m.cls == "anthares"):
			return
		_anthares = Anthares3D.new()
		add_child(_anthares)
	_anthares.atualizar(sim, cam, _mundo, func(m) -> bool:
		var i: int = sim.P.find(m)
		return i >= 0 and i < corpos.size() and corpos[i].visible, dt)


# tiros, frasco, luz no chão e mira da ult da Solenne: só existe se houver uma na partida
func _sincronizar_solenne(dt: float) -> void:
	if _solenne == null:
		if not sim.P.any(func(m): return m.cls == "solenne"):
			return
		_solenne = Solenne3D.new()
		add_child(_solenne)
	_solenne.atualizar(sim, _mundo, func(m) -> bool:
		var i: int = sim.P.find(m)
		return i >= 0 and i < corpos.size() and corpos[i].visible, dt)


# vulto que o Boreas Coveiro Espectral deixa no Shift: só existe se houver um na partida
func _sincronizar_vultos(dt: float) -> void:
	if _vultos == null:
		if not sim.P.any(func(m): return m.cls == "mag" and _skin(m) == "espectral"):
			return
		_vultos = BoreasEspectral3D.new()
		add_child(_vultos)
	_vultos.visible = true
	_vultos.atualizar(sim, _skin, func(m):
		var i: int = sim.P.find(m)
		return corpos[i].get_node_or_null("Modelo3D") if i >= 0 and i < corpos.size() and corpos[i].visible else null, dt)


# cristal, tambores, tiros e feixe do Sirius: só existe se houver um na partida
var _sirius: Node3D

func _sincronizar_sirius(dt: float) -> void:
	if _sirius == null:
		if not sim.P.any(func(m): return m.cls == "sirius"):
			return
		_sirius = Sirius3D.new()
		add_child(_sirius)
	_sirius.atualizar(sim, _mundo, cam, func(m):
		var i: int = sim.P.find(m)
		return corpos[i].get_node_or_null("Modelo3D") if i >= 0 and i < corpos.size() and corpos[i].visible else null, dt)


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
			and not (sim.adm_fantasma and i == 0) and not sim.fora_da_tela(m) \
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

func _cfg_pilar() -> Dictionary:
	if _pilar_cfg.is_empty():
		var dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas_3d.json"))
		if dados is Dictionary:
			_pilar_cfg = dados
	return _pilar_cfg


# Fragmento hexagonal afunilado igual ao das rochas do contorno do mapa.
# faixa_veio = pedaço da imagem dos veios que embrulha este bloco (vazia = bloco sem veio) e
# alto_veio = altura em metros que a faixa cobre. O veio é pintado na própria pedra, nunca solto.

func _fragmento_pilar(st: SurfaceTool, origem: Vector3, dir: Vector3, raio: float,
		altura: float, ponta: float, base: Color, topo: Color,
		faixa_veio := Rect2(), alto_veio := 1.0) -> void:
	var pico := origem + Vector3.UP * altura
	var volta := atan2(-dir.z, dir.x) / TAU   # onde o bloco começa na volta: os veios seguem de uma camada para a outra
	var ponto := func(v: Vector3, u: float, sobe: float) -> void:
		var uv := Vector2(0.999, 0.999)   # canto sem veio da imagem
		if faixa_veio.has_area():
			uv = faixa_veio.position + Vector2(volta + u, 1.0 - minf((v.y + sobe) / alto_veio, 1.0)) * faixa_veio.size
		st.set_uv2(uv)
		st.add_vertex(v)
	var anterior: Array[Vector3] = []
	for i in range(7):
		var lado := dir.rotated(Vector3.UP, TAU * i / 6.0) * raio
		var atual: Array[Vector3] = [
			origem + lado, origem.lerp(pico, 0.68) + lado * 0.80, pico + lado * minf(ponta, 0.5)]
		if i > 0:
			for j in range(2):
				st.set_color(base if j == 0 else base.lerp(topo, 0.69))
				var ant := (i - 1) / 6.0
				var atu := i / 6.0
				ponto.call(anterior[j], ant, 0.0)
				ponto.call(anterior[j+1], ant, 0.0)
				ponto.call(atual[j], atu, 0.0)
				ponto.call(atual[j], atu, 0.0)
				ponto.call(anterior[j+1], ant, 0.0)
				ponto.call(atual[j+1], atu, 0.0)
			st.set_color(topo)
			# o veio continua por cima do topo, em direção ao centro
			ponto.call(pico, (i - 0.5) / 6.0, raio * minf(ponta, 0.5))
			ponto.call(atual[2], i / 6.0, 0.0)
			ponto.call(anterior[2], (i - 1) / 6.0, 0.0)
		anterior = atual



# Faixas de assets/atlas/3d/veio_pilar_*.png: 0 = bloco principal, 1 a 3 = blocos encostados.
# Têm que bater com COLUNA e BLOCOS de ferramentas/atlas/veios_pilar.py.
func _faixa_veio(bloco: int) -> Rect2:
	if bloco == 0:
		return Rect2(0.0, 0.0, 1.0, 0.5)
	return Rect2((bloco - 1) * 341.0 / 1024.0, 0.5, 341.0 / 1024.0, 0.5)


# Pedra pronta de cada skin (malha e material). A parede do Atlas ergue vários pilares de uma vez, e montar
# a pedra de novo em cada um dava um tranco no quadro em que ela nascia.
var _pilar_pronto := {}

func _criar_pilar_atlas(skin: String = "") -> Node3D:
	aquecer_pilar(skin)
	var mi := MeshInstance3D.new()
	mi.mesh = _pilar_pronto[skin][0]
	mi.material_override = _pilar_pronto[skin][1]
	var no := Node3D.new()
	no.add_child(mi)
	no.set_meta("skin", skin)
	add_child(no)
	return no


func _montar_pedra_pilar(skin: String) -> Array:
	var cfg: Dictionary = _cfg_pilar()
	var pil: Dictionary = cfg.get("pilares", {})
	# cor da pedra e do veio pela skin: data/atlas_3d.json, pilares.variantes (sem variante = cinza de sempre)
	var cores: Dictionary = (cfg.get("cores", {}) as Dictionary).duplicate()
	cores.merge((pil.get("variantes", {}) as Dictionary).get(skin, {}), true)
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
			raio * fracao, altura * 0.42, 0.92, tom.darkened(0.18), tom,
			_faixa_veio(0), altura * 1.12)
	# blocos menores encostados, igual ao agrupamento de _rochas_costa
	var bloco := 0
	for dados in [[0.7, 0.78, 0.52, 0.58], [2.5, 0.72, 0.44, 0.46], [4.4, 0.80, 0.48, 0.38]]:
		bloco += 1
		var ang := float(dados[0])
		_fragmento_pilar(st, Vector3(cos(ang), 0, sin(ang)) * float(dados[1]),
			Vector3.RIGHT.rotated(Vector3.UP, ang),
			float(dados[2]), altura * float(dados[3]), 0.7, basalto.darkened(0.1), pedra,
			_faixa_veio(bloco), altura * float(dados[3]) + float(dados[2]) * 0.5)
	# lascas baixas quebrando a linha do piso, igual a borda
	for i in range(5):
		var ang := i * 1.256 + 0.4
		_fragmento_pilar(st, Vector3(cos(ang), 0, sin(ang)) * 0.95,
			Vector3.RIGHT.rotated(Vector3.UP, ang),
			0.24, altura * 0.16, 0.7, basalto.darkened(0.15), pedra)
	st.generate_normals()
	# mesmo material das falésias da borda: laje_pintada triplanar + cor de vertice
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/arena3d/laje_pintada.png")
	mat.albedo_color = Color(str(cores.get("tinta", "D4D6E8")))
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.085, 0.085, 0.085)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	# veios: rachadura escura na pedra (detalhe) com a luz da skin acesa dentro (emissão)
	mat.detail_enabled = true
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	mat.detail_albedo = load("res://assets/atlas/3d/veio_pilar_sulco.png")
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_on_uv2 = true
	mat.emission_texture = load("res://assets/atlas/3d/veio_pilar_luz.png")
	mat.emission = Color(str(cores.get("ciano", "35E9F5")))
	mat.emission_energy_multiplier = float(cores.get("veio_brilho", pil.get("veio_brilho", 1.0)))
	return [st.commit(), mat]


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


# cores do meteoro pela skin de quem lançou: data/atlas_3d.json, firmamento.variantes
func _pintar_firmamento(no: Node3D, pele: String) -> void:
	if str(no.get_meta("pele", "")) == pele:
		return
	no.set_meta("pele", pele)
	var cores: Dictionary = (_cfg_pilar().get("cores", {}) as Dictionary).duplicate()
	cores.merge((_cfg_pilar().get("firmamento", {}).get("variantes", {}) as Dictionary).get(pele, {}), true)
	var mat: ShaderMaterial = no.get_node("MeteoroCeu").material_override
	mat.set_shader_parameter("ceu_fundo", Color(str(cores.get("ceu_fundo", "08144A"))))
	mat.set_shader_parameter("ceu_claro", Color(str(cores.get("ceu_claro", "3E8CFF"))))
	mat.set_shader_parameter("ciano", Color(str(cores.get("ciano", "35E9F5"))))
	mat.set_shader_parameter("sol", Color(str(cores.get("dourado_claro", "FFC24A"))))
	var anel: StandardMaterial3D = no.get_node("AnelOrbita").material_override
	anel.albedo_color = Color(str(cores.get("dourado", "D99416")))
	anel.emission = Color(str(cores.get("dourado_claro", "FFC24A")))


func _sincronizar_firmamento() -> void:
	var ults: Array = []
	for area in sim.na_tela(sim.areas):
		if area.get("firmamento", false) and not area.get("dead", false) \
				and (area["o"] == null or area["o"].team == sim.visao_time() \
				or sim.ponto_visto_por(sim.visao_time(), float(area["x"]), float(area["y"]))):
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
		_pintar_firmamento(no, str(area.get("efx_variante", "")))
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


