extends Node3D
# BONECO 3D DE UM LUTADOR — troca o sprite billboard pelo modelo GLB animado (Valeron, Brom...).
#
# Regra de ouro: este nó SÓ DESENHA. Quem decide golpe, dano, posição e estado é a simulação
# (main.gd + herois/skills_*.gd + combate/). Aqui a gente lê os campos do lutador (Fighter) e
# escolhe a animação. Como esses campos já vão no snapshot da rede, o convidado anima igual
# ao anfitrião sem nenhuma mensagem nova.
#
# Sincronia de golpe: a skill chama g.set_sp(m, quadros, tempo) e g.add_area({"delay": ...}).
# O main.gd guarda o delay do 1º golpe em m.seq_hit. Aqui a animação do golpe é acelerada ou
# freada para que o FRAME DE IMPACTO do clipe (data/herois_3d.json -> "impacto") caia
# exatamente quando o dano entra. Mudou o delay no balance? A animação acompanha sozinha.
#
# Onde mudar: modelo, clipes, impacto e escala ficam em data/herois_3d.json (sem código).
# Sem GLB (ou GLB sem o clipe), configurar() devolve false e o jogo continua com o sprite.

const CONFIG := "res://data/herois_3d.json"
const EsqueletoDebug := preload("res://arena3d/esqueleto_debug_3d.gd")
const CONTAS := preload("res://nucleo/contas.gd")   # contas em C++, quando a biblioteca abre
const GRAFICOS := preload("res://nucleo/graficos.gd")   # o que o jogador escolheu nas configurações
const TopoHeroi := preload("res://arena3d/topo_heroi.gd")
const SkinsHeroi := preload("res://nucleo/skins_heroi.gd")
const PeleHeroi := preload("res://nucleo/pele_heroi.gd")
const KayKit := preload("res://arena3d/kaykit_retarget.gd")
const PecasAtlas := preload("res://arena3d/pecas_atlas.gd")
const AtlasOrbitais := preload("res://arena3d/atlas_orbitais.gd")
const AuraCorpoUlt := preload("res://arena3d/aura_corpo_ult.gd")
const BrilhoHeroi := preload("res://arena3d/brilho_heroi.gd")
const CoveiroVisual := preload("res://arena3d/boreas_coveiro_visual.gd")
const SkMori := preload("res://herois/skills_mori.gd")
const SkAurelia := preload("res://herois/skills_aurelia.gd")
const SkAnthares := preload("res://herois/skills_anthares.gd")
const SkSirius := preload("res://herois/skills_sirius.gd")
const ESCUDO_ORBITAL := preload("res://assets/atlas/3d/escudo_orbital.glb")
const MISTURA := 0.12            # s de transição entre animações (crossfade)
const SALTO_CHEGADA_PX := 40.0  # andou mais que isso num quadro sem dash = teleporte (clipe "chegada")
const MISTURA_GOLPE := 0.05      # golpe entra rápido: leitura de combate em primeiro lugar
const PPM := 24.0                # pixels da simulação por metro (mesmo de jogo_base.gd)
const VEL_MIN := 0.5             # limites de aceleração de um golpe (abaixo/acima disso, corta o começo do clipe)
const VEL_MAX := 3.0

static var _cfg := {}            # data/herois_3d.json (lido uma vez)
static var _cenas := {}          # caminho -> PackedScene ou Node (cache de modelos)
static var forcar := {}          # classe -> caminho de GLB que passa na frente do JSON (prova rápida, prints)
static var modo_debug := 0       # F3: 0 modelo, 1 esqueleto, 2 clay, 3 só ossos (só desenho)
static var _mascaras_metal := {} # caminho -> Texture2D (máscara de metal dourado, decodificada uma vez)

var cls := ""
var cfg := {}                    # bloco do herói no JSON
var modelo: Node3D
var _skin_atual := ""
const MareCorsario := preload("res://assets/brom/efeitos/mare_corsario.gd")
var _mare: MareCorsario
var _coveiro: Node3D
var _escala_base := 1.0   # escala do ajuste de altura (formas do Aion multiplicam)               # a cena do GLB instanciada
var ap: AnimationPlayer
var esqueleto: Skeleton3D
var malhas: Array = []           # MeshInstance3D do modelo (piscar, transparência)
const STATUS := preload("res://interface/status_personagem.gd")
const SINAIS := ["stun", "frz", "root", "slow", "ferida", "fraqueza"]
static var _pecas_status: Array = []
static var _contornos: Array = []
var _sinal: MeshInstance3D
var _camada_status: Material
var _brilho: StandardMaterial3D  # camada branca do "piscar ao levar dano"
var _midas_mat: ShaderMaterial  # pocao de Midas: ouro sobre o modelo, frame congelado
var _midas_vestido := false
var _invis_mat: ShaderMaterial  # invisibilidade: overlay fantasma sobre modelo opaco
var clipe := ""                  # animação tocando agora
var estado := ""                 # nome lógico (idle, run, golpe:atk1...) — usado nos testes
var velocidade := 1.0            # velocidade do clipe atual
var _seq_ref: Array = []         # sequência de golpe que já começou (para não reiniciar)
var _seq_left_ant := 0.0
var _yaw := 0.0
var _combate_t := 0.0          # segundos que ainda olha para a mira depois do último golpe
const JANELA_COMBATE := 0.45
const GIRO_GRAUS_S := 900.0      # giro máximo do modelo (graus por segundo)
var _debug                       # EsqueletoDebug3D do laboratório de animação (F3)
var _aion_espada: MeshInstance3D # malha da espada que já vem no GLB, na mão, só no corpo a corpo
var _aion_circulos: Array = []   # círculos presos aos ossos das mãos, só na forma distância
var _aion_anel_costas: MeshInstance3D # malha do GLB nas costas, base do emblema da sheet
var _aion_aura_costas: Node3D    # Tecelão: aura celestial de relógio nas costas
var _aion_lancas_costas: Node3D  # Ponteiro: ponteiros como lanças douradas nas costas
var _aion_costas_t := 0.0        # 0 aura do Tecelão, 1 lanças do Ponteiro (transição)
var _aion_t := 0.0
var _atlas_esfera_osso := -2    # osso "esfera": pivot no centro do globo, preso ao suporte
var _atlas_esfera_angulo := 0.0 # angulo absoluto, nunca volta no loop do clipe
var _atlas_escudos: Node3D      # escudos orbitais da passiva (1 a 3 placas), filho deste visual: fog esconde junto do corpo
var _pecas_atlas                # PecasAtlas: asas e halo modulares da skin (Alpha)
var _tecido_alvos: Array = []   # ossos e nós de tecido deste modelo, achados uma vez (_achar_tecido)
var _tecido_pronto := false
var _pano = null                # o balanço em C++ (nativo/src/pano.cpp), quando dá
var _tecido_estado := {}        # chave -> [angulo_x, angulo_z, vel_x, vel_z, fase, peso]
var _raijin: Node3D             # Sirius em forma de lobo: outro corpo no lugar deste (arena3d/raijin_3d.gd)
var _aion_forma := 0            # 0 Tecelao, 1 Ponteiro esgrimista
# pose de punho e dedos aplicada direto nos ossos (ver _pose_mao_aion)
var _pose_mao := ""
var _tecido_t := 0.0
var peso := PesoCorpo.new()     # inclinação com mola e aviso de pé no chão (bloco locomocao do herói)
var _vel_ant := Vector2.ZERO
var _yaw_ant := 0.0
var holograma := false           # clone do Passo Anterior: modelo translúcido ciano (virar_holograma)
var _holo_mat: ShaderMaterial    # material único do holograma, números em data/holograma_aion.json
var _holo_atacando_ant := 0
var brilhos := BrilhoHeroi.new()        # velas e lanterna acesas (bloco brilhos do herói)
var pernas_vivas := PernasVivas.new()   # pernas correm durante o golpe (bloco pernas_vivas do herói)
var _pernas := {}                # data/daiken_pernas.json (locomocao nas oito direcoes, so quem tem pernas_arquivo)
var _peso_ninja := 0.0           # peso continuo da pose ninja aplicado agora (0 guarda, 1 bracos para tras)
var _peso_alvo := 0.0
var _peso_assado := 0.0          # peso ja assado no clipe de locomocao tocando
var _guarda_clipe := "Passada"
var _setor_pernas := -1
var _mortal_ativo := false       # Daiken: o dash de agora e o Shift (mortal), nao o passinho do Q
var _yaw_transicao := 0.0        # giro do corpo no quadro anterior (pés acompanham ao girar parado)
var _trilhas_rotacao := {}       # "clipe|osso" -> trilha de rotacao (amostra de guarda e ninja)
var _aura                     # AuraCorpoUlt do Brom Colosso e do Daiken amplificado
var _colosso_ativo := false
var _colosso_volta := false      # o R acabou: falta tocar a volta ao corpo normal (colosso_volta)
var _colosso_caido := false      # morreu transformado: a morte começa no corpo de Colosso
var _brasa: Array = []           # materiais com emissão que acendem junto com a forma
var _malha_forma: MeshInstance3D # malha com o morph do Colosso (mede quanto da forma já entrou)
var _dash_ant := 0.0
var _pedido_extra := ""             # clipe pedido neste quadro (troca, chegada)
var _forma_ant := -1
var _lugar_ant := Vector2.INF
var _alterna_n := 0                 # vez do golpe com "alternar" quando este PC não conhece o combo
var _seq_aura_ant := ""
var _modelo_y_base := 0.0
var _altura_placa_atual := 0.0   # altura estável da placa em m, suavizada na troca de forma
var _topo_normal := PackedVector2Array()   # topo da cabeça medido no modelo (arena3d/topo_heroi.gd)
var _topo_colosso := PackedVector2Array()  # o mesmo, na forma Colosso que vem no GLB do Brom
var _topo_mistura := 0.0         # 0 = corpo normal, 1 = Colosso; sobe e desce em transicao_s
static var _placa_cfg := {}      # data/nome_jogador.json, bloco altura_placa


# ------------------------------------------------------------------ montagem
static func config() -> Dictionary:
	if _cfg.is_empty() and FileAccess.file_exists(CONFIG):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		_cfg = d if d is Dictionary else {}
	return _cfg


## Esvazia o cache de modelos (testes; ou depois de trocar um GLB com o jogo aberto).
static func limpar_cache() -> void:
	for k in _cenas:
		var r = _cenas[k]
		if r is Node:
			(r as Node).free()
	_cenas.clear()
	_cfg = {}


## Tem modelo 3D configurado e existente para esta classe?
static func tem_modelo(c: String) -> bool:
	var b: Dictionary = config().get(c, {})
	var p := str(forcar.get(c, b.get("modelo", "")))
	return p != "" and (_cenas.get(p) != null or ResourceLoader.exists(p) or FileAccess.file_exists(p))


## Carrega o modelo da classe. Devolve false se não deu (o chamador usa o sprite).
## `caminho` opcional troca o modelo do JSON (testes, ou provar um GLB novo sem mexer no JSON).
func configurar(c: String, caminho := "", skin_id := "") -> bool:
	if skin_id != "" and str(SkinsHeroi.dados(c, skin_id).get("modelo", "")) != "":
		caminho = str(SkinsHeroi.dados(c, skin_id)["modelo"])
	if c == cls and modelo != null and skin_id == _skin_atual:
		if skin_id != _skin_atual:
			_skin_atual = skin_id
			if c == "atlas" and skin_id != "":
				pass # GLB aprovado ja traz materiais da skin
		return true
	_limpar()
	cls = c
	_skin_atual = skin_id
	_skin_atual = skin_id; _skin_atual = skin_id
	cfg = config().get(c, {})
	_pernas = {}
	_peso_ninja = 0.0
	_peso_alvo = 0.0
	_setor_pernas = -1
	_trilhas_rotacao.clear()
	var arq_pernas := str(cfg.get("pernas_arquivo", ""))
	if arq_pernas != "" and FileAccess.file_exists(arq_pernas):
		var dp = JSON.parse_string(FileAccess.get_file_as_string(arq_pernas))
		_pernas = dp if dp is Dictionary else {}
	var p := caminho if caminho != "" else str(forcar.get(c, cfg.get("modelo", "")))
	if p == "":
		return false
	var no := _instanciar(p)
	if no == null:
		return false
	modelo = no
	add_child(modelo)
	if c == "atlas" and skin_id != "":
		pass # GLB aprovado ja traz materiais da skin
	ap = _achar_player(modelo)
	esqueleto = _achar_esqueleto(modelo)
	if ap == null:
		push_warning("HeroiVisual3D: %s sem AnimationPlayer (%s)" % [c, p])
		_limpar()
		return false
	# a simulação manda no relógio: avançamos à mão (hitstop e congelado = avançar 0)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# morte e tranco de dano do KayKit (anim_geral.glb) convertidos para o esqueleto do herói
	KayKit.adicionar(ap, esqueleto, cfg.get("kaykit", {}), p)
	_ajustar_loops()
	if bool(cfg.get("travar_raiz", true)):
		_travar_raiz()
	_juntar_malhas(modelo)
	if PeleHeroi.tem(cls):
		PeleHeroi.vestir(malhas, cls, skin_id, cls)
	_normalizar_escala()
	_debug = EsqueletoDebug.new()
	modelo.add_child(_debug)
	_debug.ligar(modelo)
	_debug.definir_modo(modo_debug)
	_brilho = StandardMaterial3D.new()
	_brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_brilho.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_brilho.albedo_color = Color(1, 1, 1, 0)
	_montar_pecas_atlas()
	_rework_materiais()
	if cls == "gravion" and esqueleto != null:
		preload("res://arena3d/gravion_laminas_3d.gd").equipar(esqueleto)
	for mi in malhas:
		(mi as MeshInstance3D).material_overlay = _brilho
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	clipe = ""
	estado = ""
	aquecer_status()
	if not is_instance_valid(_sinal):
		_sinal = MeshInstance3D.new()
		_sinal.mesh = _pecas_status[0]   # malha válida mesmo antes de aparecer o primeiro efeito
		_sinal.visible = false
		_sinal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sinal)
	_medir_topo(p)
	_tocar("idle", _nome_clipe("idle"), true, 1.0, 0.0)
	if cls == "atlas":
		_atlas_escudos = AtlasOrbitais.new()
		_atlas_escudos.name = "EscudosOrbitais"
		_atlas_escudos.shield_scene = ESCUDO_ORBITAL
		add_child(_atlas_escudos)
	_modelo_y_base = modelo.position.y
	peso.montar(cfg.get("locomocao", {}), esqueleto)
	_altura_placa_atual = altura_placa_alvo_m()
	if cls == "brom" and skin_id == "corsario":
		_mare = MareCorsario.new()
		if _mare.montar(esqueleto, malhas):
			add_child(_mare)
		else:
			_mare.free()
			_mare = null
			push_warning("Corsário sem água. Confira materiais e esqueleto.")
	else:
		_montar_aura()
	pernas_vivas.montar(cfg.get("pernas_vivas", {}), esqueleto, ap)
	brilhos.montar(SkinsHeroi.dados(cls, _skin_atual).get("brilhos", cfg.get("brilhos", [])), esqueleto)
	_montar_vidro(SkinsHeroi.dados(cls, _skin_atual).get("vidro", {}))
	if cls == "mag" and _skin_atual == "espectral":
		_coveiro = CoveiroVisual.new()
		_coveiro.name = "CoveiroVisual"
		add_child(_coveiro)
		_coveiro.montar(esqueleto, malhas)
	return true


## Esfera de vidro presa ao osso (campo "vidro" em data/skins_<heroi>.json: osso, pos_m, raio_m). Só soma brilho.
func _montar_vidro(d: Dictionary) -> void:
	_vidro = null
	if d.is_empty() or esqueleto == null:
		return
	var osso := esqueleto.find_bone(str(d["osso"]))
	if osso < 0:
		push_warning("vidro: osso que não existe: " + str(d["osso"]))
		return
	var bola := SphereMesh.new()
	bola.radius = float(d["raio_m"])
	bola.height = bola.radius * 2.0
	bola.radial_segments = 24
	bola.rings = 12
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/globo_vidro.gdshader")
	_vidro = MeshInstance3D.new()
	_vidro.mesh = bola
	_vidro.material_override = mat
	_vidro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var anexo := BoneAttachment3D.new()
	anexo.bone_name = str(d["osso"])
	esqueleto.add_child(anexo)
	var p: Array = d["pos_m"]
	_vidro.position = esqueleto.get_bone_global_rest(osso).affine_inverse() * Vector3(p[0], p[1], p[2])
	anexo.add_child(_vidro)


## Asas e halo da skin (arena3d/pecas_atlas.gd): peças soltas no osso do tronco. Atlas Alpha e Valeron Alpha.
func _montar_pecas_atlas() -> void:
	_pecas_atlas = null
	if _skin_atual == "":
		return
	var pecas := PecasAtlas.new()
	if pecas.montar(SkinsHeroi.dados(cls, _skin_atual), esqueleto):
		_pecas_atlas = pecas
		malhas.append_array(pecas.malhas)


## Aura da ult do Brom e do Daiken, numeros em data/aura_corpo_ult.json.
## Silhueta simplificada do pacote, mesmo esqueleto, para a casca nao
## duplicar a malha pesada. Sem silhueta, a aura usa as malhas do heroi.
func _montar_aura() -> void:
	if cls not in ["brom", "daiken"] or modelo == null:
		return
	if _aura != null and is_instance_valid(_aura):
		_aura.queue_free()
	_aura = AuraCorpoUlt.new()
	_aura.name = "AuraCorpoUlt"
	add_child(_aura)
	if _colosso_no_glb():
		# o corpo muda de forma por morph: a casca da aura copia a própria malha e segue junto
		_aura.montar(cls, modelo, malhas, esqueleto)
		return
	var sil := "res://assets/aura/silhueta_brom_colosso.glb.b64.txt" if _colosso_ativo else "res://assets/aura/silhueta_%s.glb.b64.txt" % cls
	var silhueta := _instanciar(sil)
	_aura.montar(cls, modelo, malhas, esqueleto, silhueta)
	if silhueta != null:
		silhueta.free()


## O GLB do Brom traz as duas formas (morphs + clipes colosso_*)? Então nada de trocar de modelo.
## Quem decide é data/herois_3d.json, brom.clipes_colosso.
func _colosso_no_glb() -> bool:
	return cls == "brom" and ap != null and cfg.has("clipes_colosso") \
		and ap.has_animation(str((cfg["clipes_colosso"] as Dictionary).get("idle", "")))


## Este clipe TERMINA no corpo de Colosso? (escolhe a mistura da troca de forma)
func _clipe_e_colosso(n: String) -> bool:
	return n == "ult_colosso" or (n.begins_with("colosso_") and n != "colosso_volta" and n != "colosso_die")


## Liga e desliga a forma no mesmo modelo: o corpo cresce dentro do clipe do R (ult_colosso)
## e murcha no colosso_volta, sem troca de malha.
func _mudar_forma_colosso(ativo: bool, vivo: bool) -> void:
	_colosso_ativo = ativo
	_colosso_volta = not ativo and vivo
	_colosso_caido = not ativo and not vivo
	if _aura != null:
		if ativo:
			_aura.ligar()
		else:
			_aura.desligar(true)


## Lava acende com a forma: segue o morph, então sobe no salto e apaga na volta.
## Números em data/herois_3d.json, brom.luz (emissao_teto e emissao_colosso).
func _acender_brasa() -> void:
	if _brasa.is_empty() or _malha_forma == null:
		return
	var luz: Dictionary = cfg.get("luz", {})
	var k := clampf(float(_malha_forma.get("blend_shapes/colosso_corpo")), 0.0, 1.0)
	var e := lerpf(float(luz.get("emissao_teto", 0.45)), float(luz.get("emissao_colosso", 1.0)), k)
	for mat in _brasa:
		(mat as StandardMaterial3D).emission_energy_multiplier = e


## Modelo antigo (sem as formas no mesmo GLB): troca o modelo, crista unica em
## degrade, mesmo esqueleto e clipes, martelo como Christopher deixou.
func _trocar_colosso(ativo: bool) -> void:
	if _colosso_no_glb():
		_mudar_forma_colosso(ativo, true)
		return
	_colosso_ativo = ativo
	var caminho := "res://assets/brom/3d/brom_colosso.glb.b64.txt" if ativo else str(cfg.get("modelo", "res://assets/brom/3d/brom.glb"))
	# Forca recarregar: configurar() com caminho vazio devolvia o
	# modelo atual e o Colosso nunca voltava ao Brom normal.
	cls = ""
	if not configurar("brom", caminho):
		_colosso_ativo = false
		configurar("brom")
		return
	_colosso_ativo = ativo
	if ativo and modelo != null:
		modelo.scale = Vector3.ONE * _escala_base * 1.1
	_montar_aura()
	if _aura != null:
		if ativo:
			_aura.ligar()
		else:
			_aura.desligar(true)


## F3 do laboratório de animação: troca só a aparência de diagnóstico, sem tocar a simulação.
# Ao liberar o boneco, solta contorno e brilho antes: o renderizador dummy
# dos testes acusa material nulo se a malha morre com next_pass pendurado.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_soltar_materiais()


func _soltar_materiais() -> void:
	for mi in malhas:
		var inst := mi as MeshInstance3D
		inst.material_overlay = null
		if inst.mesh != null:
			for i in range(inst.mesh.get_surface_count()):
				var mat = inst.get_surface_override_material(i)
				if mat is StandardMaterial3D or (mat is ShaderMaterial and mat.shader == CoveiroVisual.MATERIAL):
					mat.next_pass = null


func definir_modo_debug(m: int) -> void:
	modo_debug = clampi(m, 0, 3)
	if _debug != null and is_instance_valid(_debug):
		_debug.definir_modo(modo_debug)


func _limpar() -> void:
	if is_instance_valid(_mare):
		# A troca de skin também libera o modelo antes de PREDELETE.
		_soltar_materiais()
		_mare.hide()
		_mare.queue_free()
	_mare = null
	if is_instance_valid(_coveiro):
		_coveiro.limpar()
		_coveiro.hide()
		_coveiro.queue_free()
	_coveiro = null
	if is_instance_valid(_lamina):
		_lamina.hide()
	_lamina = null
	_pulso_lamina = 0.0
	_fogo_k = 0.0
	_camada_status = null
	if is_instance_valid(_sinal):
		_sinal.visible = false
	if _aura != null and is_instance_valid(_aura):
		_aura.queue_free()
	_aura = null
	_colosso_ativo = false
	_colosso_volta = false
	_colosso_caido = false
	_brasa.clear()
	_malha_forma = null
	if modelo != null:
		modelo.queue_free()
	modelo = null
	_debug = null
	ap = null
	_pose_mao = ""
	esqueleto = null
	malhas.clear()
	if _raijin != null:
		_raijin.queue_free()
	_raijin = null
	_aion_espada = null
	_aion_circulos.clear()
	_aion_anel_costas = null
	_aion_aura_costas = null
	_aion_lancas_costas = null
	_aion_costas_t = 0.0
	_atlas_esfera_osso = -2
	if _atlas_escudos != null:
		_atlas_escudos.queue_free()
	_atlas_escudos = null
	_pecas_atlas = null
	_tecido_estado.clear()
	_tecido_alvos = []
	_pano = null
	_tecido_pronto = false
	_vel_ant = Vector2.ZERO
	_yaw_ant = 0.0
	_seq_ref = []
	clipe = ""
	estado = ""


func _instanciar(p: String) -> Node3D:
	# res:// importado pelo Godot (jogo exportado) ou .glb solto (user://, teste, prova rápida)
	if not _cenas.has(p):
		if p.ends_with(".b64.txt") and FileAccess.file_exists(p):
			# GLB binario viajando em texto base64, o conector de escrita
			# do GitHub so sobe UTF-8. Decodifica e monta a cena daqui.
			var doc_b := GLTFDocument.new()
			var st_b := GLTFState.new()
			var bytes := Marshalls.base64_to_raw(FileAccess.get_file_as_string(p).strip_edges())
			if doc_b.append_from_buffer(bytes, "", st_b) == OK:
				_cenas[p] = doc_b.generate_scene(st_b)
		elif ResourceLoader.exists(p):
			_cenas[p] = load(p)
		if _cenas.get(p) == null:
			# GLB ainda sem .import gerado pelo editor: lê direto do arquivo
			if not FileAccess.file_exists(p):
				return null
			var doc := GLTFDocument.new()
			var st := GLTFState.new()
			if doc.append_from_file(p, st) != OK:
				return null
			_cenas[p] = doc.generate_scene(st)
	var r = _cenas[p]
	if r is PackedScene:
		return (r as PackedScene).instantiate() as Node3D
	if r is Node3D:
		return (r as Node3D).duplicate() as Node3D
	return null


func _achar_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _achar_player(c)
		if a != null:
			return a
	return null


func _achar_esqueleto(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var e := _achar_esqueleto(c)
		if e != null:
			return e
	return null


## Altura da placa por herói e forma, em data/nome_jogador.json, bloco
## altura_placa. É o topo estável da cabeça e do acessório, sem arma
## levantada, medido no modelo em idle. A placa não persegue osso nem
## vértice de animação, então não dança andando, dashando ou batendo.
static func placa_cfg() -> Dictionary:
	if _placa_cfg.is_empty() and FileAccess.file_exists("res://data/nome_jogador.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/nome_jogador.json"))
		if d is Dictionary:
			_placa_cfg = d.get("altura_placa", {})
	return _placa_cfg


static func altura_placa_de(classe: String, colosso := false, forma_aion := 0) -> float:
	var alturas: Dictionary = placa_cfg().get("alturas_m", {})
	var chave := classe
	if classe == "brom" and colosso:
		chave = "brom_colosso"
	elif classe == "sirius" and forma_aion == 1:
		chave = "sirius_raijin"
	elif classe == "aion":
		chave = "aion_ponteiro" if forma_aion == 1 else "aion_tecelao"
	var padrao := float(placa_cfg().get("altura_padrao_m", 2.05))
	return clampf(float(alturas.get(chave, alturas.get(classe, padrao))),
		float(placa_cfg().get("altura_minima_m", 1.70)),
		float(placa_cfg().get("altura_maxima_m", 3.20)))


func altura_placa_alvo_m() -> float:
	return altura_placa_de(cls, _colosso_ativo, _aion_forma)


## Ponto onde a barra de vida nasce: eixo do tronco, topo estável do
## personagem mais o respiro modular. Nome, título e status sobem junto
## porque leem a mesma âncora no main.gd.
func topo_placa_global() -> Vector3:
	var centro := centro_pose_global()
	if _altura_placa_atual <= 0.0:
		_altura_placa_atual = altura_placa_alvo_m()
	var respiro := float(placa_cfg().get("respiro_m", 0.12))
	centro.y = global_position.y + (_altura_placa_atual + respiro) * global_transform.basis.get_scale().y
	return centro


## Mede o topo da cabeça parado, uma vez por modelo. O Colosso do Brom mora no mesmo GLB: mede também.
func _medir_topo(caminho: String) -> void:
	_topo_mistura = 0.0
	_topo_colosso = PackedVector2Array()
	if _colosso_no_glb():
		_topo_colosso = _medir_no_clipe(caminho + "#colosso", str((cfg["clipes_colosso"] as Dictionary)["idle"]))
	_topo_normal = _medir_no_clipe(caminho, _nome_clipe("idle"))


func _medir_no_clipe(chave: String, nome: String) -> PackedVector2Array:
	if nome != "" and ap.has_animation(nome):
		ap.play(nome, 0.0)
		ap.seek(0.0, true)
	return TopoHeroi.medir(chave, self, esqueleto, malhas)


## Ponto do mundo que aparece como o topo da cabeça na câmera, seja qual for o tamanho do herói.
## Vector3.INF quando o modelo não tem cabeça para medir (aí vale altura_placa do JSON).
func topo_cabeca_global(cam: Camera3D) -> Vector3:
	var fundo := cam.global_transform.basis.y   # "para cima" da tela, visto do mundo
	var inclinacao := rad_to_deg(acos(clampf(fundo.y, 0.0, 1.0)))
	var t := TopoHeroi.escolher(_topo_normal, inclinacao)
	if not t.is_finite():
		return Vector3.INF
	if not _topo_colosso.is_empty():
		t = t.lerp(TopoHeroi.escolher(_topo_colosso, inclinacao), _topo_mistura)
	# formas do Aion e Colosso antigo mudam a escala do modelo depois da medida
	if modelo != null and _escala_base > 0.0:
		t *= modelo.scale.y / _escala_base
	t *= global_transform.basis.get_scale().y
	fundo.y = 0.0
	# respiro acima do topo medido, para a barra nunca encostar na cabeça (Tekton em 60 graus)
	var respiro_topo := float(placa_cfg().get("respiro_topo_m", 0.12))
	return global_position + Vector3.UP * (t.y + respiro_topo) + fundo.normalized() * t.x


## Eixo visual do tronco na pose já animada. Cabeça, peito e quadril mandam;
## arma, capa e membros ficam fora para a barra não perseguir o golpe.
## O y devolvido é o topo estimado da cabeça, pronto para nome e barra.
func centro_pose_global() -> Vector3:
	var altura := float(cfg.get("altura_m", 1.95))
	if esqueleto == null:
		return global_position + Vector3.UP * altura
	esqueleto.force_update_all_bone_transforms()
	var soma := Vector3.ZERO
	var peso_total := 0.0
	var topo := global_position.y
	for item in [["head", 0.45], ["chest", 0.35], ["hips", 0.20]]:
		var i := esqueleto.find_bone(str(item[0]))
		if i < 0:
			continue
		var pos := esqueleto.global_transform * esqueleto.get_bone_global_pose(i).origin
		var peso := float(item[1])
		soma += pos * peso
		peso_total += peso
		if item[0] == "head":
			topo = pos.y + altura * 0.16
	if peso_total <= 0.0:
		return global_position + Vector3.UP * altura
	var centro := soma / peso_total
	centro.y = topo
	return centro


func _juntar_malhas(n: Node) -> void:
	if n is MeshInstance3D:
		malhas.append(n)
	for c in n.get_children():
		_juntar_malhas(c)


# loop ligado nos clipes contínuos (idle, run...) e desligado nos golpes: o GLB do Blender
# não traz essa informação, então ela fica no JSON ("loop").
func _ajustar_loops() -> void:
	var loops: Array = cfg.get("loop", ["idle", "run", "walk", "stun", "block", "charge"])
	for nome in ap.get_animation_list():
		var an := ap.get_animation(nome)
		var logico := _logico_de(nome)
		var continuo := logico in loops or nome in loops or nome in ["ponteiro_idle", "ponteiro_run"]
		an.loop_mode = Animation.LOOP_LINEAR if continuo else Animation.LOOP_NONE


# Clipe com deslocamento de raiz (o quadril anda pelo chão dentro do clipe, como o dash dos GLBs
# atuais, que avança 0,95 a 1,4 m) faz o boneco sair de cima da posição da simulação: a barra de
# vida e a seta, presas à simulação, ficam para trás. Aqui o quadril fica parado no chão (só o
# sobe-e-desce continua) e quem anda é sempre a simulação. Desligar: "travar_raiz": false no JSON.
func _travar_raiz() -> void:
	var sk := _achar_esqueleto(modelo)
	if sk == null:
		return
	for nome in ap.get_animation_list():
		var an := ap.get_animation(nome)
		if an.has_meta("raiz_travada"):
			continue   # a animação é compartilhada entre bonecos do mesmo GLB: trava uma vez só
		an.set_meta("raiz_travada", true)
		for t in an.get_track_count():
			if an.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			var caminho := an.track_get_path(t)
			var osso := sk.find_bone(caminho.get_concatenated_subnames())
			if osso < 0 or sk.get_bone_parent(osso) >= 0:
				continue   # só o osso raiz do esqueleto (quadril)
			var repouso := sk.get_bone_rest(osso).origin
			for k in an.track_get_key_count(t):
				var v: Vector3 = an.track_get_key_value(t, k)
				an.track_set_key_value(t, k, Vector3(repouso.x, v.y, repouso.z))


# nome lógico de um clipe (o inverso de "clipes"): "Valeron_Run" -> "run"
func _logico_de(nome: String) -> String:
	var cl: Dictionary = cfg.get("clipes", {})
	for k in cl:
		if str(cl[k]) == nome:
			return str(k)
	return nome


# deixa o herói com a altura do JSON e os pés no chão, venha o GLB na escala que vier
func _normalizar_escala() -> void:
	var caixa := AABB()
	var primeira := true
	for mi in malhas:
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		var t := _transform_ate(m3, modelo)
		var b := t * m3.mesh.get_aabb()
		caixa = b if primeira else caixa.merge(b)
		primeira = false
	if primeira or caixa.size.y < 0.001:
		return
	var alt := float(cfg.get("altura_m", 1.95))
	# altura_m é o corpo, não a caixa com arma levantada: sem altura_corpo_geo_m, caixa inteira
	var geo := float(cfg.get("altura_corpo_geo_m", caixa.size.y))
	var k := alt / maxf(0.001, geo)
	_escala_base = k
	modelo.scale = Vector3.ONE * k
	modelo.position.y = -caixa.position.y * k


func _transform_ate(n: Node3D, topo: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != topo:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


# ------------------------------------------------------------------ escolha da animação
func _nome_clipe(logico: String) -> String:
	# Aion Ponteiro tem clipes proprios de esgrimista no GLB. Sem isto o
	# jogo tocava os clipes de conjurador nas duas formas e a espada lia
	# errada na mao, cobranca de Christopher em 16/12/2026.
	if cls == "aion" and _aion_forma == 1:
		var cp: Dictionary = cfg.get("clipes_ponteiro", {})
		if cp.has(logico):
			var np := str(cp[logico])
			if ap != null and ap.has_animation(np):
				return np
	# Brom Colosso: mesmo modelo, clipes próprios (a morte transformada também)
	if (_colosso_ativo or (_colosso_caido and logico == "die")) and cfg.has("clipes_colosso"):
		var cc := str((cfg["clipes_colosso"] as Dictionary).get(logico, ""))
		if ap != null and ap.has_animation(cc):
			return cc
	var cl: Dictionary = cfg.get("clipes", {})
	var n := str(cl.get(logico, logico))
	if ap != null and not ap.has_animation(n) and ap.has_animation(logico):
		n = logico   # ex.: kaykit/die ausente (GLB sem esqueleto compatível) mas o GLB tem "die"
	return n if ap != null and ap.has_animation(n) else ""


## Velocidade de referencia da passada, em px/s da simulacao, por forma do
## Aion: Tecelao vel_ref, Ponteiro vel_ref_ponteiro, numeros em
## data/herois_3d.json. Sem o campo da forma, cai no vel_ref geral.
func _vel_ref_forma() -> float:
	if cls == "aion" and _aion_forma == 1:
		return float(cfg.get("vel_ref_ponteiro", cfg.get("vel_ref", 0.0)))
	if _colosso_ativo and _colosso_no_glb():
		return float(cfg.get("vel_ref_colosso", cfg.get("vel_ref", 0.0)))
	return float(cfg.get("vel_ref", 0.0))


## Variante do golpe: {clipe, velocidade, impacto, loop}. Valor simples em "golpes"
## continua valendo. `slot` é a tecla da skill (q, e, r, s) quando o quadro é genérico,
## caso da Vesper, cujos quadros de básico, Q, E e ult começam todos com atk_f, atk_b ou atk_s.
## Clipes opcionais de locomoção (dash_fim, parar): só valem se o herói os declarar em "clipes".
func _tem_clipe_extra(logico: String) -> bool:
	var n := str((cfg.get("clipes", {}) as Dictionary).get(logico, ""))
	return n != "" and ap.has_animation(n)


func golpe_info(seq: Array, slot := "") -> Dictionary:
	if seq.is_empty():
		return {}
	var q := str(seq[0])
	var gl: Dictionary = cfg.get("golpes", {})
	if cls == "aion" and _aion_forma == 1 and cfg.has("golpes_ponteiro"):
		gl = cfg.get("golpes_ponteiro", {})
	elif _colosso_ativo and cfg.has("golpes_colosso") and _colosso_no_glb():
		gl = cfg.get("golpes_colosso", {})
	var sem_num := q.rstrip("0123456789")
	var chaves: Array = []
	match slot:
		"q":
			chaves = ["q", "q1", q, sem_num]
		"e":
			chaves = ["step", "e", q, sem_num]
		"r":
			chaves = ["ult", "ult1", q, sem_num]
		"s":
			chaves = ["step", "dash", q, sem_num]
		_:
			chaves = [q, sem_num]
	# "golpe_exato": o golpe pedido vale antes do nome do botao. Sem isso o Q2 e o Q3 do
	# Daiken tocavam o clipe do Q1, e a onda do R tocava o clipe de ativar.
	if bool(cfg.get("golpe_exato", false)):
		chaves.push_front(q)
	for chave in chaves:
		if gl.has(chave):
			var bruto = gl[chave]
			var info: Dictionary = bruto.duplicate() if bruto is Dictionary else {"clipe": str(bruto)}
			var n := str(info.get("clipe", ""))
			if ap != null and ap.has_animation(n):
				info["chave"] = chave
				return info
	for chave in [q, sem_num]:
		if ap != null and ap.has_animation(chave):
			return {"clipe": chave, "chave": chave}
	return {}


## Clipe do golpe para uma sequência de quadros da skill (ex.: ["atk3", "atk4"]).
func clipe_do_golpe(seq: Array, slot := "") -> String:
	return str(golpe_info(seq, slot).get("clipe", ""))


## Em que segundo do clipe está o frame de impacto (JSON "impacto"; sem isso, 40% do clipe).
func impacto_do_clipe(n: String, info := {}) -> float:
	if info.has("impacto"):
		return float(info["impacto"])
	var imp: Dictionary = cfg.get("impacto", {})
	if imp.has(n):
		return float(imp[n])
	var an := ap.get_animation(n)
	if an.has_marker("hit"):
		return an.get_marker_time("hit")
	return an.length * 0.4


## Velocidade e ponto de partida do golpe para o impacto cair em `hit` segundos (tempo da simulação).
## Sem hit (projétil que sai na hora, skill sem área): o clipe inteiro cabe no tempo da sequência.
## Devolve [velocidade, segundo do clipe onde começar].
func plano_golpe(n: String, dur_seq: float, hit: float, info := {}) -> Array:
	var an := ap.get_animation(n)
	var comp := maxf(0.01, an.length)
	var vel_variante := clampf(float(info.get("velocidade", 0.0)), 0.0, VEL_MAX)
	if hit < 0.0:
		var v0 := vel_variante if vel_variante > 0.0 else comp / maxf(0.05, dur_seq)
		return [clampf(v0, VEL_MIN, VEL_MAX), 0.0]
	var h := impacto_do_clipe(n, info)
	if hit < 0.01:
		# sai na hora (tiro): começa um pouquinho antes do impacto
		var v1 := vel_variante if vel_variante > 0.0 else 1.0
		return [v1, maxf(0.0, h - 0.04 * v1)]
	# Impacto manda: variante mais lenta corta a antecipação e ainda acerta no instante
	# do dano. Variante mais rápida que h/hit não tem como atrasar o impacto sem segurar
	# pose, então a velocidade de alinhamento vence.
	var v_alinha := h / hit
	var v := clampf(minf(vel_variante, v_alinha) if vel_variante > 0.0 else v_alinha, VEL_MIN, VEL_MAX)
	return [v, maxf(0.0, h - hit * v)]


func _tocar(logico: String, n: String, reiniciar: bool, vel: float, mistura: float, inicio := 0.0) -> void:
	if n == "":
		return
	estado = logico
	velocidade = vel
	if n == clipe and not reiniciar:
		ap.speed_scale = vel
		return
	# corpo muda de tamanho entre os dois clipes: mistura mais longa, nunca um estalo
	if _colosso_no_glb() and _clipe_e_colosso(clipe) != (n.begins_with("colosso_")):
		mistura = maxf(mistura, float(cfg.get("mistura_forma_s", 0.3))) if clipe != "" else mistura
	clipe = n
	ap.play(n, mistura, 1.0)
	ap.speed_scale = vel
	if inicio > 0.0:
		ap.seek(inicio, true)



# ------------------------------------------------------------------ pernas nas oito direcoes
# Daiken: tronco para a mira, pernas na direcao real do movimento. Do pacote RPG
# vieram so quadril e pernas (data/daiken_pernas.json); tronco, bracos e golpes
# sao nossos. Braco para tras so correndo para a frente na mira, rapido e sem
# atacar: o peso continuo abaixo mistura guarda e pose ninja por angulo entre
# movimento e mira e por velocidade, por cima do peso ja assado em cada clipe.
static func peso_pose_ninja(angulo_graus: float, vel_ms: float, atacando: bool, pn: Dictionary) -> float:
	if atacando:
		return 0.0
	var a_total := float(pn.get("angulo_total_graus", 25.0))
	var a_zero := float(pn.get("angulo_zero_graus", 70.0))
	var v_min := float(pn.get("velocidade_minima_m_s", 1.8))
	var v_total := float(pn.get("velocidade_total_m_s", 3.0))
	var fa := 1.0 - clampf((absf(angulo_graus) - a_total) / maxf(0.001, a_zero - a_total), 0.0, 1.0)
	var fv := clampf((vel_ms - v_min) / maxf(0.001, v_total - v_min), 0.0, 1.0)
	fa = fa * fa * (3.0 - 2.0 * fa)
	fv = fv * fv * (3.0 - 2.0 * fv)
	return fa * fv * float(pn.get("peso_maximo_percentual", 100.0)) / 100.0


# setor 0 frente, 1 frente-direita ... 7 frente-esquerda, pelo angulo entre
# velocidade e mira. Histerese de 5 graus para nao trocar de clipe tremendo na borda.
func _setor_pernas_de(m) -> int:
	var rel := rad_to_deg(angle_difference(float(m.f), Vector2(m.vx, m.vy).angle()))
	var setor := int(round(rel / 45.0)) % 8
	if setor < 0:
		setor += 8
	if _setor_pernas >= 0 and setor != _setor_pernas:
		var centro := float(_setor_pernas if _setor_pernas <= 4 else _setor_pernas - 8) * 45.0
		if absf(angle_difference(deg_to_rad(centro), deg_to_rad(rel))) <= deg_to_rad(27.5):
			setor = _setor_pernas
	_setor_pernas = setor
	return setor


func _angulo_relativo_graus(m) -> float:
	return rad_to_deg(angle_difference(float(m.f), Vector2(m.vx, m.vy).angle()))


func _locomocao_pernas(m) -> void:
	var pn: Dictionary = _pernas.get("pose_ninja", {})
	var vel_ms := Vector2(m.vx, m.vy).length() / PPM
	var setor := _setor_pernas_de(m)
	var direcoes: Array = _pernas.get("direcoes", [])
	if setor >= direcoes.size():
		return
	var d: Dictionary = direcoes[setor]
	var clipe_nome := str(d.get("clipe", ""))
	var vel_clipe := float(d.get("velocidade_mundo_m_s", 2.5))
	_peso_assado = float(d.get("peso_assado", 0.0))
	if setor == 0 and vel_ms < float(pn.get("velocidade_total_m_s", 3.0)):
		var fd: Dictionary = _pernas.get("frente_devagar", {})
		clipe_nome = str(fd.get("clipe", clipe_nome))
		vel_clipe = float(fd.get("velocidade_mundo_m_s", vel_clipe))
		_peso_assado = float(fd.get("peso_assado", 0.0))
	if clipe_nome == "" or not ap.has_animation(clipe_nome):
		return
	# passada sincronizada com a velocidade real: quem desloca e a simulacao
	var playback := clampf(vel_ms / maxf(0.1, vel_clipe), 0.45, 2.6)
	# trocou de direção correndo: o clipe novo entra na mesma fase, para o pé não recomeçar o passo
	var fase := 0.0
	if estado.begins_with("pernas:") and clipe != clipe_nome and ap.current_animation_length > 0.0:
		fase = fmod(ap.current_animation_position / ap.current_animation_length, 1.0) * ap.get_animation(clipe_nome).length
	_tocar("pernas:" + str(d.get("nome", setor)), clipe_nome, false, playback, float(pn.get("tempo_transicao_s", 0.28)), fase)
	_peso_alvo = peso_pose_ninja(_angulo_relativo_graus(m), vel_ms, false, pn)
	_guarda_clipe = str(pn.get("clipe_guarda_recuo", "Guarda")) if absf(_angulo_relativo_graus(m)) > 112.5 else str(pn.get("clipe_guarda_lado", "Passada"))


# Parou de correr, pousou do dash ou girou a mira parado: toca o clipe curto do herói
# (clipes parar, dash_fim, giro_esq e giro_dir em data/herois_3d.json) antes do idle.
# Sem esses clipes devolve false e o idle entra direto, como sempre.
func _transicao_parado(dt: float) -> bool:
	var giro := rad_to_deg(angle_difference(_yaw_transicao, _yaw)) / maxf(dt, 0.001)
	_yaw_transicao = _yaw
	if estado in ["parar", "dash_fim", "giro_esq", "giro_dir"] and ap.is_playing():
		return true
	var quer := ""
	if estado.begins_with("pernas:") or estado == "run":
		quer = "parar"
	elif estado == "dash":
		quer = "dash_fim"
	elif estado == "idle" and absf(giro) > float(_pernas.get("parado", {}).get("giro_minimo_graus_s", 260.0)):
		quer = "giro_esq" if giro > 0.0 else "giro_dir"
	if quer == "" or not _tem_clipe_extra(quer):
		return false
	_tocar(quer, _nome_clipe(quer), true, 1.0, 0.07)
	return true


# Mistura continua guarda <-> ninja nos ossos de tronco e bracos, depois do
# avanco do AnimationPlayer. O clipe ja traz um peso assado; aqui so corrige a
# diferenca para o peso continuo do angulo e da velocidade de agora.
func _aplicar_peso_ninja(dt: float, golpe: bool) -> void:
	if _pernas.is_empty() or esqueleto == null:
		return
	var pn: Dictionary = _pernas.get("pose_ninja", {})
	var alvo := 0.0 if golpe or not estado.begins_with("pernas:") else _peso_alvo
	var tempo := float(pn.get("tempo_transicao_ataque_s", 0.08)) if golpe else float(pn.get("tempo_transicao_s", 0.28))
	_peso_ninja = move_toward(_peso_ninja, alvo, dt / maxf(0.01, tempo))
	if not estado.begins_with("pernas:") or golpe:
		return
	if absf(_peso_ninja - _peso_assado) < 0.01:
		return
	var fonte := _guarda_clipe
	var fator := 0.0
	if _peso_ninja < _peso_assado:
		fator = clampf((_peso_assado - _peso_ninja) / maxf(0.001, _peso_assado), 0.0, 1.0)
	else:
		fonte = str(pn.get("clipe_ninja", "Corrida_Ninja_Pernas_Frente"))
		fator = clampf((_peso_ninja - _peso_assado) / maxf(0.001, 1.0 - _peso_assado), 0.0, 1.0)
	if not ap.has_animation(fonte):
		return
	var an := ap.get_animation(fonte)
	var t := fmod(ap.current_animation_position, maxf(0.001, an.length))
	for nome_osso in pn.get("ossos_tronco_bracos", []):
		var osso := esqueleto.find_bone(str(nome_osso))
		if osso < 0:
			continue
		var trilha := _trilha_rotacao(fonte, an, str(nome_osso))
		if trilha < 0:
			continue
		var amostra: Quaternion = an.rotation_track_interpolate(trilha, t)
		esqueleto.set_bone_pose_rotation(osso, esqueleto.get_bone_pose_rotation(osso).slerp(amostra, fator))


func _trilha_rotacao(clipe_nome: String, an: Animation, nome_osso: String) -> int:
	var chave := clipe_nome + "|" + nome_osso
	if _trilhas_rotacao.has(chave):
		return int(_trilhas_rotacao[chave])
	var achada := -1
	for t in an.get_track_count():
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D and an.track_get_path(t).get_concatenated_subnames() == nome_osso:
			achada = t
			break
	_trilhas_rotacao[chave] = achada
	return achada


# ------------------------------------------------------------------ a cada quadro
## sim = main.gd (só leitura), m = Fighter, dt = tempo do quadro.
# O risco usa o eixo local do personagem (+Z para frente).
func _risco_investida(ativo: bool) -> void:
	var risco := get_node_or_null("FX_Investida") as MeshInstance3D
	if ativo and risco == null:
		risco = MeshInstance3D.new()
		risco.name = "FX_Investida"
		var faixa := CylinderMesh.new()
		faixa.top_radius = 0.055
		faixa.bottom_radius = 0.0
		faixa.height = 2.35
		risco.mesh = faixa
		risco.rotation.x = PI / 2.0
		risco.position = Vector3(0, 0.55, -1.3)
		var branco := StandardMaterial3D.new()
		branco.resource_name = "FX_RiscoBranco"
		branco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		risco.material_override = branco
		risco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(risco)
	if risco != null:
		risco.visible = ativo and bool(cfg.get("fx_investida", true))


static func aquecer_status() -> void:
	if not _pecas_status.is_empty():
		return
	for i in SINAIS.size():
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/sinal_status.gdshader")
		material.set_shader_parameter("sinal", i)
		material.set_shader_parameter("tom", STATUS.cor_familia(STATUS.definicao(SINAIS[i]).familia))
		var placa := QuadMesh.new()
		placa.material = material
		_pecas_status.append(placa)
	for forca in [0.2, 1.25]:
		var ouro := ShaderMaterial.new()
		ouro.shader = preload("res://shaders/contorno_status.gdshader")
		ouro.set_shader_parameter("forca", forca)
		_contornos.append(ouro)


# Sirius com a energia cheia: a beira do corpo acende como no imparável, na cor da skin
var _mat_energia: ShaderMaterial

func _aura_cheia() -> ShaderMaterial:
	if _mat_energia == null:
		_mat_energia = ShaderMaterial.new()
		_mat_energia.shader = preload("res://shaders/contorno_status.gdshader")
		_mat_energia.set_shader_parameter("forca", 1.25)
	var tom := PeleHeroi.cor("sirius", _skin_atual, "aura")
	_mat_energia.set_shader_parameter("cor", Vector3(tom.r, tom.g, tom.b))
	return _mat_energia



## Invisibilidade vista pelo dono e aliados: modelo normal 100% opaco com
## overlay fantasma (contorno azul palido, veu leve e fumaca suave).
## Numeros em data/invisibilidade_fantasma_overlay.json, shader proprio.
## Inimigo continua sem desenhar o corpo (seen_by em jogo_base).
func _material_invis() -> ShaderMaterial:
	if _invis_mat == null:
		_invis_mat = ShaderMaterial.new()
		_invis_mat.shader = preload("res://shaders/invis_fantasma_overlay.gdshader")
		var cfg_inv: Dictionary = {}
		if FileAccess.file_exists("res://data/invisibilidade_fantasma_overlay.json"):
			var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/invisibilidade_fantasma_overlay.json"))
			cfg_inv = d if d is Dictionary else {}
		for chave in ["alfa_contorno", "alfa_veu", "brilho", "expansao_contorno", "forca_fresnel", "forca_fumaca", "velocidade_fumaca"]:
			if cfg_inv.has(chave):
				_invis_mat.set_shader_parameter(chave, float(cfg_inv[chave]))
		for chave in ["cor_contorno", "cor_fantasma"]:
			var c: Array = cfg_inv.get(chave, [])
			if c.size() >= 3:
				_invis_mat.set_shader_parameter(chave, Color(float(c[0]), float(c[1]), float(c[2])))
	return _invis_mat

func _sinais(m, sim) -> void:
	if holograma:
		return
	var indice := -1
	var camada: Material = _brilho
	if sim != null and (m.stun > 0 or m.frz > 0 or m.root > 0 or m.slow > 0 or m.ferida_t > 0 or m.luz_fraco_t > 0 or m.armor > 0 or m.imm > 0) and STATUS.visivel(sim, m):
		var lista := STATUS.quadro(m)
		if not lista.is_empty():
			indice = SINAIS.find(lista[0].id)
		if (m.armor > 0 or (m.imm > 0 and m.stun <= 0 and m.frz <= 0 and m.root <= 0 and m.slow <= 0)) and m.flash <= 0 and m.frz <= 0:
			camada = _contornos[1 if m.armor > 0 else 0]
	if camada == _brilho and cls == "sirius" and sim != null and m.flash <= 0 and m.hp > 0.0 and m.sirius_energia >= SkSirius.energia_max(sim):
		camada = _aura_cheia()
	# invisivel para dono e aliado: overlay fantasma, sem transparencia do corpo.
	# Flash de dano, congelado, status forte e Midas continuam mandando na camada.
	if camada == _brilho and m.invis_t > 0.0 and m.hp > 0.0 and m.flash <= 0.0 and m.frz <= 0.0 and m.midas_t <= 0.0:
		camada = _material_invis()
	if camada != _camada_status:
		_camada_status = camada
		for mi: MeshInstance3D in malhas:
			mi.material_overlay = camada
	_sinal.visible = indice >= 0
	if indice < 0:
		return
	if _sinal.mesh != _pecas_status[indice]:
		_sinal.mesh = _pecas_status[indice]
	var alto := _altura_placa_atual
	var cam := get_viewport().get_camera_3d()
	var topo := topo_cabeca_global(cam) if cam != null else Vector3.INF
	if topo.is_finite():
		alto = topo.y - global_position.y
	var base := global_position
	if indice == 0 and topo.is_finite():
		base = topo - cam.global_basis.y * alto * 0.04
	elif indice in [4, 5]:
		base.y += alto * 0.62
	else:
		base.y += alto * 0.08
	_sinal.global_position = base
	_sinal.scale = Vector3.ONE * alto * (0.28 if indice == 4 else 0.83)


var _tempo_morto := 0.0
var _dissolve: ShaderMaterial
var _dissolvendo := false
static var _shader_morte: Shader

func _dissolver_corpo(progresso: float) -> void:
	if progresso <= 0.0:
		if _dissolvendo:
			for mi: MeshInstance3D in malhas:
				mi.material_override = _mat_vulto if _vulto else null
				mi.material_overlay = _camada_status
			_dissolvendo = false
		return
	if _dissolve == null:
		if _shader_morte == null:
			_shader_morte = Shader.new()
			_shader_morte.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float progresso;
varying vec3 pos;
void vertex() {
	pos = mat3(MODEL_MATRIX) * VERTEX;
}
float grao(vec3 p) {
	vec3 q = fract(floor(p) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
void fragment() {
	float mascara = 0.55 * grao(pos * 14.0) + 0.30 * grao(pos * 38.0)
		+ 0.15 * clamp(pos.y * 0.5, 0.0, 1.0);
	float d = mascara - progresso;
	if (d <= 0.0) { discard; }
	float borda = 1.0 - smoothstep(0.0, 0.12, d);
	ALBEDO = vec3(0.045, 0.025, 0.055);
	EMISSION = vec3(3.2, 0.72, 0.12) * borda;
}
"""
		_dissolve = ShaderMaterial.new()
		_dissolve.shader = _shader_morte
	_dissolvendo = true
	_dissolve.set_shader_parameter("progresso", progresso)
	for mi: MeshInstance3D in malhas:
		mi.material_overlay = null
		mi.material_override = _dissolve

func sincronizar(m, sim, dt: float) -> void:
	if ap == null:
		return
	# O teleporte para a base não deve interpolar a pose final da morte.
	if m.hp > 0.0 and (_tempo_morto > 0.0 or estado == "die"):
		ap.stop()
		clipe = ""
		estado = ""
		_tempo_morto = 0.0
		_seq_ref = []
		_lugar_ant = Vector2.INF
		_colosso_volta = false
		_colosso_caido = false
		_tocar("idle", _nome_clipe("idle"), true, 1.0, 0.0)
		ap.advance(0.0)
	if cls == "aion":
		_aion_forma = int(m.aion_forma)
	elif cls == "sirius":
		_aion_forma = int(m.sirius_forma)
	# Placa acompanha a forma sem salto seco: Brom Colosso e Aion trocando
	# de forma sobem e descem a altura em transicao_s, sem piscar.
	var transicao := maxf(0.05, float(placa_cfg().get("transicao_s", 0.35)))
	_topo_mistura = move_toward(_topo_mistura, 1.0 if _colosso_ativo else 0.0, dt / transicao)
	var alvo_placa := altura_placa_alvo_m()
	if _altura_placa_atual <= 0.0:
		_altura_placa_atual = alvo_placa
	else:
		_altura_placa_atual = move_toward(_altura_placa_atual, alvo_placa,
			absf(alvo_placa - _altura_placa_atual) * clampf(dt / transicao, 0.0, 1.0)
			+ 0.001 * clampf(dt / transicao, 0.0, 1.0))
	var golpe: bool = m.seq_left > 0.0 and not m.seq.is_empty()
	var quebra_terra := cls == "war" and golpe and str(m.seq[0]) == "ult1"
	if cls == "war":
		_risco_investida(m.dash > 0.0 and not quebra_terra and m.hp > 0.0)
	var correndo: bool = Vector2(m.vx, m.vy).length() > 25.0
	# Brom Colosso e aura da ult, lendo o estado que a simulacao ja manda
	if cls == "brom":
		var quer_colosso: bool = m.rage_t > 0.0 and m.hp > 0.0
		if m.hp > 0.0:
			_colosso_caido = false
		if quer_colosso != _colosso_ativo and _colosso_no_glb():
			_mudar_forma_colosso(quer_colosso, m.hp > 0.0)
		elif quer_colosso != _colosso_ativo:
			_trocar_colosso(quer_colosso)
		elif _aura != null:
			if quer_colosso:
				_aura.ligar()
			else:
				_aura.desligar()
	elif cls == "daiken" and _aura != null:
		var ult_viva: bool = float(m.chg_t.get("dult", 0.0)) > 0.0 and m.hp > 0.0
		if ult_viva:
			_aura.ligar()
		else:
			_aura.desligar()
		var chave_seq := str(m.seq[0]) if golpe else ""
		if chave_seq != _seq_aura_ant and chave_seq != "":
			var yaw_mira := atan2(cos(float(m.f)), sin(float(m.f)))
			if chave_seq == "ult_recast":
				_aura.disparar_onda_mao(1.3, yaw_mira, 0.2, "L", true)
			elif ult_viva and chave_seq in ["q1u", "q2u", "q3u"]:
				# o desenho de cada badalada vem de data/efeitos_skill/daiken.json; aqui a aura so cresce junto
				_aura.crescer_com_golpe(1.0, 0.34 if chave_seq == "q3u" else 0.16)
			elif chave_seq == "e":
				_aura.disparar_giro()
		_seq_aura_ant = chave_seq
		# so o Shift e mortal: o passinho das badaladas tambem usa dash, mas e curto (0,26 s no maximo)
		if m.dash <= 0.0:
			_mortal_ativo = false
		elif m.dash > 0.3 and m.dash > _dash_ant + 0.02:
			_mortal_ativo = true
			_aura.disparar_mortal(atan2(cos(float(m.f)), sin(float(m.f))))
		# Mortal pulando de verdade: arco vertical de 0,40 s, sombra
		# separando no auge porque o corpo sobe e a sombra fica no chao.
		if modelo != null:
			if _mortal_ativo:
				var prog_mortal := clampf(1.0 - float(m.dash) / 0.4, 0.0, 1.0)
				modelo.position.y = _modelo_y_base + sin(PI * prog_mortal) * 0.55
			else:
				modelo.position.y = _modelo_y_base
	if _mare != null and m.hp > 0.0 and m.dash > 0.0 and _dash_ant <= 0.0 and not m.pushed:
		_mare.disparar("s", global_position, Vector3(m.dvx, 0, m.dvy), _colosso_ativo)
	_dash_ant = float(m.dash)
	_pedido_extra = _pedido_extra_de(m)
	# 1) qual animação (mesma prioridade do sprite_name do main.gd)
	if m.hp <= 0.0:
		_tocar("die", _nome_clipe("die"), false, 1.0, MISTURA)
	elif m.midas_t > 0.0:
		pass   # Midas: mantem o clipe e o frame exatos de quando usou, petrificado
	elif m.stun > 0.0 or m.frz > 0.0:
		_tocar("stun", _nome_clipe("stun"), false, 1.0, MISTURA)
	elif m.flash > 0.0 and not m.blk and not golpe and not correndo and m.dash <= 0.0 and m.ch <= 0.0 and _nome_clipe("hurt") != "" and estado != "hurt":
		_tocar("hurt", _nome_clipe("hurt"), true, 1.0, MISTURA_GOLPE)
	elif m.dash > 0.0 and not (golpe and (not _pernas.is_empty() or quebra_terra or str(m.seq[0]) == "giro")):   # giro = dash da ult da Vorana
		var dur := 0.22
		if sim != null:
			dur = maxf(0.05, float(sim.sk(m, "s").get("duracao", 0.22)))
		var nd := _nome_clipe("dash")
		if nd != "":
			_tocar("dash", nd, estado != "dash", clampf(ap.get_animation(nd).length / dur, VEL_MIN, VEL_MAX), MISTURA_GOLPE)
	elif m.blk:
		_tocar("block", _nome_clipe("block"), false, 1.0, MISTURA)
	elif m.ch > 0.0 and correndo and _nome_clipe("andar_mirando") != "":
		# Lyra andando segurando para atirar: pernas do walk, mira do charge
		_tocar("andar_mirando", _nome_clipe("andar_mirando"), false, 1.0, MISTURA)
	elif m.ch > 0.0 and _nome_clipe("charge") != "":
		_tocar("charge", _nome_clipe("charge"), false, 1.0, MISTURA)
	elif golpe:
		_golpe(m)
	elif estado == "hurt" and ap.is_playing() and not correndo:
		pass   # deixa o tranco de dano terminar (andando, a passada vence: tranco não trava as pernas)
	elif bool(cfg.get("terminar_golpe", false)) and estado.begins_with("golpe:") and ap.is_playing() and (not correndo or pernas_vivas.segura_golpe()):
		pass   # parado: deixa a recuperação do golpe terminar
	elif _colosso_volta and not correndo and ap.has_animation("colosso_volta"):
		_colosso_volta = false
		_tocar("volta", "colosso_volta", true, 1.0, MISTURA)
	elif estado == "volta" and ap.is_playing() and not correndo:
		pass   # parado: o Colosso termina de murchar antes do idle
	elif _pedido_extra != "" and not correndo and _tem_clipe_extra(_pedido_extra):
		_tocar(_pedido_extra, _nome_clipe(_pedido_extra), true, 1.0, MISTURA_GOLPE)   # Aion: trocou de forma ou voltou para o relógio
	elif not correndo and estado in ["virar", "troca", "chegada"] and ap.is_playing():
		pass
	elif not correndo and _tem_clipe_extra("virar") and pernas_vivas.virou_parado() and estado == "idle":
		_tocar("virar", _nome_clipe("virar"), true, 1.0, MISTURA_GOLPE)   # virou parado: passinhos, não pião
	elif correndo and bool(m.fire) and _nome_clipe("andar_mirando") != "":
		# segurando o clique e andando entre tiros: continua mirando, sem baixar o arco
		_tocar("andar_mirando", _nome_clipe("andar_mirando"), false, 1.0, MISTURA)
	elif correndo and not _pernas.is_empty():
		_locomocao_pernas(m)
	elif correndo:
		var ref := _vel_ref_forma()
		if ref <= 0.0 and sim != null:
			ref = float(sim.CLS.get(m.cls, {}).get("spd", 150.0))
		var k := clampf(Vector2(m.vx, m.vy).length() / maxf(1.0, ref), 0.6, 1.6)
		_tocar("run", _nome_clipe("run"), false, k, MISTURA)
	elif not _pernas.is_empty() and _transicao_parado(dt):
		pass   # herói com pernas em oito direções (Daiken): freada, pouso e giro parado próprios
	elif estado == "dash" and _tem_clipe_extra("dash_fim"):
		_tocar("dash_fim", _nome_clipe("dash_fim"), true, 1.0, MISTURA_GOLPE)   # a investida acaba com impacto próprio
	elif estado == "run" and _tem_clipe_extra("parar"):
		_tocar("parar", _nome_clipe("parar"), true, 1.0, MISTURA)   # freada: o peso passa do ponto e volta
	elif estado in ["dash_fim", "parar"] and ap.is_playing():
		pass
	else:
		_tocar("idle", _nome_clipe("idle"), false, 1.0, MISTURA)
	if clipe != "" and not _clipe_e_colosso(clipe):
		_colosso_volta = false   # já voltou por outro caminho (corrida, dano): não repete a volta
	if not golpe:
		_seq_ref = []
	_seq_left_ant = m.seq_left
	# 2) para onde olha
	_virar(m, golpe, correndo, dt)
	# 3) relógio: hitstop e congelado param a pose (a simulação também para)
	var parado: bool = m.frz > 0.0 or m.midas_t > 0.0 or (sim != null and sim.fx != null and float(sim.fx.hitstop) > 0.0)
	ap.advance(0.0 if parado else dt)
	pernas_vivas.passo(0.0 if parado else dt, estado, Vector2(m.vx, m.vy) / PPM, _yaw)
	if _mare != null:
		_mare.passo(0.0 if parado else dt, global_position, m.hp > 0.0)
	else:
		_acender_brasa()
	_aplicar_peso_ninja(0.0 if parado else dt, golpe)
	_pose_mao_aion(0.0 if parado else dt, golpe, str(m.last_cast))
	_movimento_secundario(0.0 if parado else dt, Vector2(m.vx, m.vy))
	var vel_chao := Vector2(m.dvx, m.dvy) if m.dash > 0.0 else Vector2(m.vx, m.vy)
	peso.passo(0.0 if parado else dt, estado, vel_chao / PPM, _yaw)
	if _pecas_atlas != null:
		_pecas_atlas.passo(0.0 if parado else dt, estado, m.hp > 0.0)
	# 4) piscar, invisível, morte
	_brilho.albedo_color.a = smoothstep(0.0, 0.10, float(m.flash)) * 0.34
	if m.frz > 0.0:
		_brilho.albedo_color = Color(0.45, 0.75, 1.0, 0.45)
	else:
		_brilho.albedo_color = Color(1, 1, 1, _brilho.albedo_color.a)
	var transp := 0.45 if m.inv > 0.0 else 0.0
	if m.midas_t > 0.0:
		transp = 0.0   # estatua de ouro e solida, nao pisca de invulneravel
	# invisivel: inimigo nem desenha o corpo (seen_by). Voce e aliados veem o
	# modelo normal opaco com overlay fantasma aplicado em _sinais, sem
	# transparencia do corpo e sem tinta ciano por cima.
	if m.invis_t > 0.0 and m.hp > 0.0:
		transp = 0.0   # nem o piscar de invulneravel abre o corpo invisivel
	# escondido na moita: você e seus aliados se veem meio transparentes (o inimigo nem vê o corpo).
	# Quanto: data/balance.json geral.moita_transparencia_aliado
	if sim != null and not sim.P.is_empty() and m.team == sim.visao_time() and sim.escondido_na_moita(m):
		transp = maxf(transp, sim.gv("moita_transparencia_aliado", 0.5))
	_tempo_morto = _tempo_morto + dt if m.hp <= 0.0 else 0.0
	var dissolucao := 0.0
	if m.hp <= 0.0 and not holograma:
		var tempo := _tempo_morto
		if sim != null and sim.mode in ["3x3", "ffa", "runas"]:
			tempo = sim.respawn_time() - m.respawn
		dissolucao = clampf((tempo - 0.8) / 0.6, 0.0, 1.0)
		transp = dissolucao
	# Aion duas formas, leitura imediata: Ponteiro do Ocaso maior (corpo a
	# corpo) e Tecelão das Eras menor (distância), espada contra círculos nas
	# mãos e costas diferentes. Sem tinta aditiva permanente por cima do
	# corpo: era ela, alfa 0,30 dourado e 0,24 azul somando luz sem parar,
	# que lavava o Aion até quase branco no print do Christopher e ainda
	# apagava o piscar de dano. Tinta de forma só se o número modular
	# data/herois_3d.json aion.luz.tinta_forma_alfa sair do zero, e nunca
	# por cima de dano, congelado ou invisível.
	if cls == "aion" and modelo != null:
		var alvo_escala := 1.10 if int(m.aion_forma) == 1 else 0.96
		modelo.scale = modelo.scale.lerp(Vector3.ONE * alvo_escala * _escala_base, clampf(dt * 8.0, 0.0, 1.0))
		var luz_aion: Dictionary = cfg.get("luz", {})
		var tinta_alfa := clampf(float(luz_aion.get("tinta_forma_alfa", 0.0)), 0.0, 0.12)
		if tinta_alfa > 0.0 and m.flash <= 0.0 and m.frz <= 0.0 and m.invis_t <= 0.0:
			_brilho.albedo_color = Color(1.0, 0.78, 0.25, tinta_alfa) if int(m.aion_forma) == 1 else Color(0.35, 0.55, 1.0, tinta_alfa)
		_aion_arma(int(m.aion_forma), dt)
	if cls == "aurelia":
		_passo_asas(dt, SkAurelia.na_ult(m))
		brilhos.passo(1.0 - transp, {"aura": _asas_k}, dt)   # a aura dourada acende e apaga junto com as asas
	if cls == "gravion":
		_passo_laminas(dt, m)
	if cls == "tekton":
		_passo_obeliscos(dt, m)
		if is_instance_valid(_vidro):   # vidro e estrelas somem junto com o corpo
			var visto: float = 0.0 if _vulto or dissolucao > 0.0 else 1.0 - transp
			_vidro.visible = visto > 0.01
			(_vidro.material_override as ShaderMaterial).set_shader_parameter("forca", visto)
			brilhos.passo(visto, {}, dt)
	if cls == "sirius":
		_passo_raijin(0.0 if parado else dt, m, sim, transp)
	_sinais(m, sim)
	_passo_vulto(sim != null and m.duelo_com != null and sim.visao_quem() != null and not m.no_plano(sim.visao_quem()))
	if cls == "anthares" and sim != null:
		var nivel_fogo: int = SkAnthares.nivel(sim, m) if m.hp > 0.0 else 0
		_passo_lamina_acesa(0.0 if parado else dt, nivel_fogo)
		if is_instance_valid(_lamina):
			_lamina.visible = _lamina.visible and m.hp > 0.0 and modo_debug == 0
			_lamina.transparency = transp
	if is_instance_valid(_coveiro):
		var aceso: bool = m.hp > 0.0 and not _vulto and is_visible_in_tree()
		_coveiro.passo(correndo and m.dash <= 0.0 and not parado, aceso, get_viewport().get_camera_3d(),
			dt, 1.0 - transp, _camada_status if _camada_status != null else _brilho)
		brilhos.passo(1.0 - transp if aceso else 0.0, {}, dt)
	for mi in malhas:
		(mi as MeshInstance3D).transparency = 0.0 if holograma or dissolucao > 0.0 else transp
	_dissolver_corpo(dissolucao)
	if cls == "mori" and sim != null:
		var vela: float = 0.25 if not SkMori.chama_pronta(sim, m) else 1.0   # vela fraca = a Chama Teimosa já foi gasta
		var forte: float = 1.5 if SkMori.em_vigilia(m) else 1.0
		brilhos.passo(1.0 - transp, {"chama": vela * forte, "lanterna": 0.0 if SkMori.tem_lanterna(m) else (1.8 if SkMori.elo_aceso(m) else forte), "": forte}, dt)
	# Escudos orbitais leem as placas da passiva: 1, 2 ou 3 escudos.
	# Fog: este visual so sincroniza quando o corpo esta visivel
	# (jogo_base seen_by), entao escudo some junto do Atlas, sem xray.
	if cls == "atlas" and _atlas_escudos != null:
		_atlas_escudos.definir_visivel_no_fog(true)
		_atlas_escudos.set_charges(0 if m.hp <= 0.0 else mini(3, int(m.atlas_placas)))


	# Pocao de Midas: ouro sobe em 0,35 s, petrifica, quebra nos ultimos 0,4 s.
	if m.midas_t > 0.0 and m.hp > 0.0:
		if _midas_mat == null:
			_midas_mat = ShaderMaterial.new()
			_midas_mat.shader = preload("res://arena3d/midas_ouro.gdshader")
		var decorrido: float = 2.5 - m.midas_t
		_midas_mat.set_shader_parameter("altura_frente", lerpf(-0.15, 3.55, clampf(decorrido / 0.35, 0.0, 1.0)))
		_midas_mat.set_shader_parameter("quebra", clampf((0.4 - m.midas_t) / 0.4, 0.0, 1.0))
		_midas_mat.set_shader_parameter("pulso", 0.45 + 0.35 * sin(decorrido * 4.4))
		_midas_mat.set_shader_parameter("tempo", decorrido)
		for mi in malhas:
			(mi as MeshInstance3D).material_overlay = _midas_mat
		_midas_vestido = true
	elif _midas_vestido:
		_midas_vestido = false
		for mi in malhas:
			(mi as MeshInstance3D).material_overlay = _camada_status if _camada_status != null else _brilho


# Gravion: cada lâmina cravada no chão some do leque nas costas e volta a crescer quando ele a recebe.
# A primeira a sair é a do lado que lançou; a contagem é a mesma que a simulação usa.
const LAMINAS_ORDEM := [0, 1, 2, 3, 4, 5]
var _lam_k: Array = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]

func _passo_laminas(dt: float, m) -> void:
	if esqueleto == null:
		return
	var fora: int = m.gravion_laminas.size()
	for n in 6:
		var tem: bool = n >= fora
		_lam_k[n] = move_toward(_lam_k[n], 1.0 if tem else 0.0, dt / (0.16 if tem else 0.05))
		var i := esqueleto.find_bone("lam_%d" % (LAMINAS_ORDEM[n] + 1))
		if i >= 0 and (_lam_k[n] < 1.0 or esqueleto.get_bone_pose_scale(i) != Vector3.ONE):
			esqueleto.set_bone_pose_scale(i, Vector3.ONE * maxf(0.001, _lam_k[n]))


# Sirius: lobo e humano nunca aparecem juntos. O corpo escondido continua recebendo os clipes, então a volta já nasce na pose certa.
func _passo_raijin(dt: float, m, sim, transp: float) -> void:
	var lobo: bool = int(m.sirius_forma) == 1 and m.hp > 0.0
	if _raijin == null:
		if not lobo:
			return
		_raijin = load("res://arena3d/raijin_3d.gd").new()
		_raijin.vestir_pele(_skin_atual)
		_raijin.visible = false
		add_child(_raijin)
	if lobo and not _raijin.visible:
		_raijin.nascer()
	_raijin.visible = lobo
	modelo.visible = not lobo
	if lobo:
		_raijin.passo(m, sim, dt, 1.0 - transp)


## Onde está um osso do corpo que aparece agora (cristal, tambores, boca). Usado por arena3d/sirius_3d.gd.
func ponto_do_osso(nome: String) -> Vector3:
	if _raijin != null and _raijin.visible:
		return _raijin.osso(nome)
	var i := esqueleto.find_bone(nome) if esqueleto != null else -1
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(i).origin if i >= 0 else global_position + Vector3.UP


# Tekton: cada obelisco erguido no chão some das costas dele e volta a crescer quando ele o recebe.
var _vidro: MeshInstance3D       # vidro por cima do globo da skin Grand Circus
var _obe_k: Array = [1.0, 1.0, 1.0]

func _passo_obeliscos(dt: float, m) -> void:
	if esqueleto == null:
		return
	var fora: int = m.tekton_obes.size()
	for n in 3:
		var tem: bool = n >= fora
		_obe_k[n] = move_toward(_obe_k[n], 1.0 if tem else 0.0, dt / (0.30 if tem else 0.10))
		var i := esqueleto.find_bone("obe_%d" % (n + 1))
		if i >= 0 and (_obe_k[n] < 1.0 or esqueleto.get_bone_pose_scale(i) != Vector3.ONE):
			esqueleto.set_bone_pose_scale(i, Vector3.ONE * maxf(0.001, _obe_k[n]))


# Fogo da passiva preso ao osso da arma.
var _fogo_k := 0.0
var _lamina: MeshInstance3D
var _pulso_lamina := 0.0

func _passo_lamina_acesa(dt: float, nivel: int) -> void:
	if esqueleto == null:
		return
	var i := esqueleto.find_bone("fogo")
	if i < 0:
		return
	if not is_instance_valid(_lamina) and nivel > 0 and not holograma:
		var encaixe := BoneAttachment3D.new()
		esqueleto.add_child(encaixe)
		encaixe.bone_idx = i
		_lamina = MeshInstance3D.new()
		_lamina.mesh = QuadMesh.new()
		_lamina.custom_aabb = AABB(Vector3(-1,-1.6,-1),Vector3(2,3.2,2))
		_lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/anthares_lamina.gdshader")
		_lamina.material_override = mat
		encaixe.add_child(_lamina)
	if nivel > ceili(_fogo_k):
		_pulso_lamina = 1.0
	_pulso_lamina = maxf(0., _pulso_lamina - dt * 3.6)
	_fogo_k = move_toward(_fogo_k, float(nivel), dt * 9.0)
	var grosso := clampf(_fogo_k, 0.001, 1.0) * (0.9 + 0.14 * _fogo_k)
	if is_instance_valid(_lamina):
		_lamina.visible = _fogo_k > 0.0 and not _vulto and not holograma
		if _lamina.visible:
			grosso *= .32
			var mat := _lamina.material_override as ShaderMaterial
			mat.set_shader_parameter("nivel", _fogo_k)
			mat.set_shader_parameter("pulso", _pulso_lamina)
	esqueleto.set_bone_pose_scale(i, Vector3(grosso, maxf(0.001, minf(1.0, _fogo_k) + 0.32 * _fogo_k), grosso))


# Duelo Real visto de fora: os dois viram vultos escuros de beirada vermelha. Material trocado só quando muda.
static var _mat_vulto: ShaderMaterial
var _vulto := false

func _passo_vulto(sim_vulto: bool) -> void:
	if holograma or sim_vulto == _vulto:
		return
	_vulto = sim_vulto
	if _mat_vulto == null:
		_mat_vulto = ShaderMaterial.new()
		_mat_vulto.shader = load("res://shaders/holograma_aion.gdshader")
		_mat_vulto.set_shader_parameter("cor", Color(0.10, 0.01, 0.02))
		_mat_vulto.set_shader_parameter("cor_borda", Color(0.95, 0.16, 0.08))
		_mat_vulto.set_shader_parameter("opacidade", 0.34)
		_mat_vulto.set_shader_parameter("opacidade_borda", 0.5)
		_mat_vulto.set_shader_parameter("scanlines_forca", 0.0)
	for mi in malhas:
		(mi as MeshInstance3D).material_override = _mat_vulto if _vulto else null


# Aurelia: asas e auréola são uma malha do próprio modelo ("asas" em data/herois_3d.json). Crescem das costas quando a
# ult começa, recolhem quando acaba e, fechadas, nem são desenhadas.
var _asas_k := 0.0

func _passo_asas(dt: float, abertas: bool) -> void:
	var dados: Dictionary = cfg.get("asas", {})
	if dados.is_empty() or esqueleto == null:
		return
	_asas_k = move_toward(_asas_k, 1.0 if abertas else 0.0, dt / maxf(0.05, float(dados.get("abre_s" if abertas else "fecha_s", 0.35))))
	var k := maxf(0.02, _asas_k * _asas_k * (3.0 - 2.0 * _asas_k) * (1.0 + 0.35 * sin(_asas_k * PI)))   # passa um pouco e assenta
	for mi in malhas:
		if str(mi.name).contains(str(dados.get("malha", "Asas"))):
			(mi as MeshInstance3D).visible = _asas_k > 0.0
	if _asas_k > 0.0:
		for osso in dados.get("ossos", []):
			var i := esqueleto.find_bone(str(osso))
			if i >= 0:
				esqueleto.set_bone_pose_scale(i, Vector3.ONE * k)


## Pose de punho e dedos do Aion por forma e skill, por cima do clipe do
## corpo. Tecelao mao aberta de conjurador, Ponteiro punho fechado no cabo
## da espada. Mapa em data/herois_3d.json, aion.poses_mao.
func _pose_mao_aion(dt: float, golpe: bool, slot: String) -> void:
	if cls != "aion" or ap == null or esqueleto == null:
		return
	var mapa: Dictionary = cfg.get("poses_mao", {})
	var chave := "ponteiro" if _aion_forma == 1 else "tecelao"
	if golpe:
		match slot:
			"q": chave += "_q"
			"e": chave += "_e"
			"r": chave += "_ult"
			"s": chave += "_dash"
			_: chave += "_basico"
	elif estado == "dash":
		chave += "_dash"
	var nome := str(mapa.get(chave, mapa.get("ponteiro" if _aion_forma == 1 else "tecelao", "")))
	if nome == "" or not ap.has_animation(nome):
		return
	_pose_mao = nome
	# NUNCA um segundo AnimationPlayer aqui: ele tocava o clipe parcial da mao
	# depois do clipe do corpo e o mixer devolvia todos os ossos sem canal
	# para a pose de descanso, Aion inteiro em T-pose em partida na build-167,
	# mesmo com idle, run e golpes tocando. A pose assentada do clipe da mao
	# entra direto nos ossos de punho e dedos, por cima do corpo ja avancado.
	var an := ap.get_animation(nome)
	var t := minf(0.35, an.length)
	for tr in an.get_track_count():
		if an.track_get_type(tr) != Animation.TYPE_ROTATION_3D:
			continue
		# o importador do Godot injeta trilha de repouso do corpo inteiro no
		# clipe parcial da mao (53 trilhas, so 32 sao punho e dedos): aplicar
		# tudo devolve o corpo para a T-pose. So punho, dedos e polegar entram.
		var nome_osso := an.track_get_path(tr).get_concatenated_subnames()
		if not (nome_osso.begins_with("punho") or nome_osso.begins_with("dedo") or nome_osso.begins_with("polegar")):
			continue
		var osso := esqueleto.find_bone(nome_osso)
		if osso >= 0:
			esqueleto.set_bone_pose_rotation(osso, an.rotation_track_interpolate(tr, t))


## Clipes pedidos por acontecimento, sem golpe na simulação: "troca" (Aion mudou de forma) e
## "chegada" (sumiu e apareceu longe sem dash: Passo Anterior). Só valem se o herói os declarar em "clipes".
func _pedido_extra_de(m) -> String:
	var lugar := Vector2(m.x, m.y)
	var pedido := ""
	if _lugar_ant != Vector2.INF and m.hp > 0.0:
		if _forma_ant >= 0 and int(m.aion_forma) != _forma_ant:
			pedido = "troca"
		elif m.dash <= 0.0 and lugar.distance_to(_lugar_ant) > SALTO_CHEGADA_PX:
			pedido = "chegada"
	_forma_ant = int(m.aion_forma)
	_lugar_ant = lugar
	return pedido


func _golpe(m) -> void:
	# golpe novo = sequência diferente, ou a mesma sequência recomeçou (combo repetindo atk1)
	var novo: bool = m.seq != _seq_ref or m.seq_left > _seq_left_ant + 0.02
	if not novo:
		return
	_seq_ref = m.seq
	if _mare != null:
		var efeito := str(MareCorsario.GOLPES.get(str(m.seq[0]), ""))
		if efeito != "":
			_mare.disparar(efeito, global_position, Vector3(cos(m.f), 0, sin(m.f)), _colosso_ativo,
				maxf(0.0, float(m.seq_t) - float(m.seq_left)))
	var info := golpe_info(m.seq, str(m.last_cast))
	var n := str(info.get("clipe", ""))
	if n == "":
		return   # sem clipe para esta skill: continua a pose que estava (nunca T-pose)
	# "alternar": golpe repetido troca de clipe a cada acerto do combo (Aion Ponteiro: corte e revés),
	# na mesma conta que escolhe o lado do rastro da lâmina em herois/skills_aion.gd
	var alternar: Array = info.get("alternar", [])
	if not alternar.is_empty():
		var acertos := int(m.get_meta("aion_combo_ponteiro", 0)) if m.has_meta("aion_combo_ponteiro") else _alterna_n
		_alterna_n += 1
		var alt := str(alternar[acertos % alternar.size()])
		if ap.has_animation(alt):
			n = alt
	if info.has("loop"):
		ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR if bool(info["loop"]) else Animation.LOOP_NONE
	var plano := plano_golpe(n, float(m.seq_t), float(m.seq_hit), info)
	# Daiken andando enquanto bate: pernas do pacote na direcao real, palma e
	# badalada nossas por cima. Parado, continua o golpe de sempre.
	if not _pernas.is_empty():
		var vel_ms := Vector2(m.vx, m.vy).length() / PPM
		var chave := str(m.seq[0])
		var ba: Dictionary = _pernas.get("basico_andando", {})
		var qa: Dictionary = _pernas.get("q_andando", {})
		if chave in ["atk1", "atk2"] and vel_ms >= float(ba.get("velocidade_minima_m_s", 0.8)):
			var clipes_ba: Array = ba.get("clipes", [])
			var setor := _setor_pernas_de(m)
			if setor < clipes_ba.size() and ap.has_animation(str(clipes_ba[setor])):
				n = str(clipes_ba[setor])
				# o clipe traz as duas palmas em 0,75 s: cada clique toca a sua metade
				plano = [float(ba.get("velocidade_clipe", 1.125)), float(ba.get("inicio_segunda_palma_s", 0.375)) if chave == "atk2" else 0.0]
		elif chave in ["q1", "q2", "q3", "q1u", "q2u"] and vel_ms >= float(qa.get("velocidade_minima_m_s", 0.8)):
			var clipes_qa: Dictionary = qa.get("clipes", {})
			var nq := str(clipes_qa.get(chave.trim_suffix("u"), ""))
			if nq != "" and ap.has_animation(nq):
				n = nq
				plano = plano_golpe(n, float(m.seq_t), float(m.seq_hit), info)
	# o convidado pode receber a sequência já andando (snapshot chega ~33 ms depois): compensa
	var ja := maxf(0.0, float(m.seq_t) - float(m.seq_left))
	_tocar("golpe:" + str(m.seq[0]), n, true, plano[0], MISTURA_GOLPE, float(plano[1]) + ja * float(plano[0]))


func _virar(m, golpe: bool, correndo: bool, dt: float) -> void:
	# Para onde o modelo olha (estilo arena de cima, WASD nos eixos da tela):
	# - em combate (atacando, segurando o clique, mirando skill, bloqueando, carregando)
	#   olha para a mira e CONTINUA olhando por JANELA_COMBATE s depois do último golpe;
	#   antes ele virava para a mira no golpe e voltava para o movimento entre golpes,
	#   e isso fazia o herói girar no próprio eixo ao correr atirando.
	# - só correndo: olha para onde anda (direção pedida sx/sy, sem o tremido dos empurrões).
	# - o giro tem velocidade máxima (GIRO_GRAUS_S), então nunca "estala" 180 graus num quadro.
	var em_combate: bool = golpe or bool(m.fire) or m.blk or m.ch > 0.0 or m.aim != "" or m.lock > 0.0
	if em_combate:
		_combate_t = JANELA_COMBATE
	else:
		_combate_t = maxf(0.0, _combate_t - dt)
	# Lyra: mira responde na hora, corpo visual gira atras, data/feedback_combate.json
	var ang: float = m.corpo_f if m.cls == "arc" else m.f
	# virar_para "mira" (data/herois_3d.json) = fica de frente para a mira mesmo só correndo
	var segue_mov := str(cfg.get("virar_para", "movimento")) == "movimento"
	if segue_mov and _combate_t <= 0.0 and correndo:
		var d := Vector2(m.sx, m.sy)
		if d.length() < 0.2:
			d = Vector2(m.vx, m.vy)
		if d.length() > 0.01:
			ang = d.angle()
	# x da simulação = x do mundo, y da simulação = z do mundo; o GLB olha para +Z
	var alvo := atan2(cos(ang), sin(ang)) + deg_to_rad(float(cfg.get("giro_graus", 0.0)))
	var dif := angle_difference(_yaw, alvo)
	var giro := deg_to_rad(GIRO_GRAUS_S * (1.6 if golpe else 1.0)) * dt
	if not em_combate and _combate_t <= 0.0:
		# corpo pesado vira devagar só na corrida; ataque e mira continuam na velocidade de sempre
		giro = deg_to_rad(float((cfg.get("locomocao", {}) as Dictionary).get("giro_graus_s", GIRO_GRAUS_S))) * dt
	var passo := clampf(dif * minf(1.0, dt * 20.0), -giro, giro) if absf(dif) > 0.0 else 0.0
	if absf(dif) < deg_to_rad(2.0):
		passo = dif
	_yaw = wrapf(_yaw + passo, -PI, PI)
	rotation.y = _yaw


# Rework visual dos personagens em partida: os 4 GLBs ganham o mesmo
# acabamento (toon, sem brilho plastico, luz de borda na cor do heroi e
# contorno escuro), para lerem como um elenco so ao lado dos sprites com
# contorno de Lyra e Thalion. So material: geometria, clipes e gameplay
# nao mudam. Cores por classe iguais as da interface (interface/ui.gd).
const COR_HEROI := {
	"war": Color(0.9, 0.5, 0.28), "arc": Color(0.5, 0.82, 0.42),
	"mag": Color(0.45, 0.78, 1.0), "dk": Color(0.72, 0.4, 1.0),
	"brom": Color(1.0, 0.42, 0.2), "ves": Color(0.6, 0.36, 1.0),
	"aion": Color(0.94, 0.75, 0.32), "atlas": Color(0.62, 0.65, 0.70),
	"vorana": Color(1.0, 0.56, 0.2),
	"mori": Color(0.96, 0.84, 0.6),
	"aurelia": Color(1.0, 0.85, 0.48),
	"gravion": Color(0.42, 0.6, 1.0),
	"anthares": Color(1.0, 0.36, 0.22),
	"solenne": Color(1.0, 0.82, 0.36),
	"tekton": Color(0.5, 0.62, 1.0),
	"sirius": Color(0.36, 0.62, 1.0),
}

## Troca um material do GLB por um shader próprio: data/herois_3d.json, bloco do herói,
## "materiais_shader": {"começo do nome do material": "res://shaders/x.gdshader"}.
func _material_por_shader(base: Material) -> ShaderMaterial:
	if base == null or not cfg.has("materiais_shader"):
		return null
	for prefixo in cfg["materiais_shader"]:
		if base.resource_name.begins_with(str(prefixo)):
			var mat := ShaderMaterial.new()
			mat.shader = load(str(cfg["materiais_shader"][prefixo]))
			return mat
	return null


## Máscara de metal do herói: PNG binário não sobe pelo conector de texto,
## então ela viaja em .b64.txt ao lado e decodifica aqui, uma vez só.
static func _mascara_metal(caminho: String) -> Texture2D:
	if caminho == "":
		return null
	if _mascaras_metal.has(caminho):
		return _mascaras_metal[caminho]
	var tex: Texture2D = null
	if ResourceLoader.exists(caminho):
		tex = load(caminho)
	else:
		var b64 := caminho + ".b64.txt"
		if FileAccess.file_exists(b64):
			var img := Image.new()
			if img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string(b64).strip_edges())) == OK:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	_mascaras_metal[caminho] = tex
	return tex

func _rework_materiais() -> void:
	var cor: Color = COR_HEROI.get(cls, Color(0.94, 0.7, 0.29))
	# Exposição do herói, números em data/herois_3d.json bloco luz de cada
	# classe. Padrão contido: sol e ambiente do mapa ficam como estão, quem
	# baixa é o herói, para a cor do modelo aparecer sem estourar no branco.
	var luz: Dictionary = cfg.get("luz", {})
	var exposicao := clampf(float(luz.get("exposicao", 0.92)), 0.5, 1.1)
	var levantar_escuro := clampf(float(luz.get("levantar_escuro", 0.08)), 0.0, 0.3)
	var rim_forca := clampf(float(luz.get("rim", 0.16)), 0.0, 0.6)
	var rim_tinta := clampf(float(luz.get("rim_tinta", 0.45)), 0.0, 1.0)
	var emissao_teto := clampf(float(luz.get("emissao_teto", 0.45)), 0.0, 1.5)
	var emissao_escuro := clampf(float(luz.get("emissao_escuro", 0.07)), 0.0, 0.4)
	var contorno := StandardMaterial3D.new()
	contorno.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contorno.albedo_color = Color(0.03, 0.04, 0.10)
	contorno.cull_mode = BaseMaterial3D.CULL_FRONT
	contorno.grow = true
	contorno.grow_amount = 0.016
	_brasa.clear()
	_malha_forma = null
	for mi in malhas:
		var inst := mi as MeshInstance3D
		if inst.mesh == null:
			continue
		if inst.find_blend_shape_by_name("colosso_corpo") >= 0:
			_malha_forma = inst
		for i in range(inst.mesh.get_surface_count()):
			var base := inst.get_surface_override_material(i)
			if base == null:
				base = inst.mesh.surface_get_material(i)
			var por_shader := _material_por_shader(base)
			if por_shader != null:
				inst.set_surface_override_material(i, por_shader)
				continue
			if not (base is StandardMaterial3D):
				continue
			var m := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			m.metallic = 0.0
			m.roughness = 0.85
			# Metal dourado bem leve (data/herois_3d.json, bloco metal_dourado):
			# a máscara marca só as partes de ouro e bronze da pintura, canal R
			# é a força do metal e o G é o fator de rugosidade. Cor perto da
			# atual, só um reflexo curto quando a luz passa.
			var metal: Dictionary = cfg.get("metal_dourado", {})
			if not metal.is_empty():
				var mascara := _mascara_metal(str(metal.get("mascara", "")))
				if mascara != null:
					m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
					m.metallic = clampf(float(metal.get("forca", 0.45)), 0.0, 1.0)
					m.metallic_texture = mascara
					m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
					m.roughness_texture = mascara
					m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			# escuro levantado de leve: leitura no chão claro sem lavar a cor
			var c := m.albedo_color
			var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			if lum < 0.30:
				c = c.lightened(levantar_escuro)
			m.albedo_color = Color(c.r * exposicao, c.g * exposicao, c.b * exposicao, c.a)
			m.rim_enabled = rim_forca > 0.0
			m.rim = rim_forca
			m.rim_tint = rim_tinta
			# emissão que já vem no GLB ganha teto, senão ouro e runa somam
			# com sol, ambiente e rim e estouram. Nos materiais escuros,
			# emissão fraca na cor do herói para capa e capuz não virarem
			# massa única (caso da Vesper).
			if m.emission_enabled:
				m.emission_energy_multiplier = minf(m.emission_energy_multiplier, emissao_teto)
				if luz.has("emissao_colosso"):
					_brasa.append(m)
			if lum < 0.30:
				m.emission_enabled = true
				m.emission = cor.darkened(0.35)
				m.emission_energy_multiplier = emissao_escuro
			m.next_pass = contorno
			inst.set_surface_override_material(i, m)


# Leitura visual das formas do Aion, sem palavra nenhuma na partida:
# Ponteiro usa SOMENTE a espada que já vem modelada na mão dentro do GLB
# (malha nomeada em data/herois_3d.json, bloco aion.arma_forma). Nunca criar
# uma segunda espada solta no corpo: era isso que duplicava a arma no print.
# Tecelão esconde essa malha e mostra círculos presos aos ossos das mãos.
func _aion_arma(forma: int, dt: float) -> void:
	_aion_t += dt
	var arma: Dictionary = cfg.get("arma_forma", {})
	# Malhas de equipamento que ja vem no GLB novo ficam escondidas:
	# circulos, aura e lancas gerados por codigo sao a fonte unica, senao
	# duplica equipamento nas duas formas. Lista em arma_forma.malhas_ocultas.
	var ocultas: Array = arma.get("malhas_ocultas", [])
	if not ocultas.is_empty():
		for mi in malhas:
			if str((mi as Node).name) in ocultas:
				(mi as MeshInstance3D).visible = false
	if _aion_espada == null:
		var nome_malha := str(arma.get("malha_espada", "Aion_espada_ponteiro"))
		for mi in malhas:
			if str((mi as Node).name) == nome_malha:
				_aion_espada = mi as MeshInstance3D
				break
	if _aion_circulos.is_empty():
		var ossos: Array = arma.get("ossos_circulos", ["hand.L", "hand.R"])
		var cores: Array = arma.get("cores_circulos", ["ffd76a", "5fe3f5"])
		for i in range(ossos.size()):
			var ancora := Node3D.new()
			ancora.name = "CirculoConjuracao" + str(ossos[i]).replace(".", "")
			var preso := false
			if esqueleto != null and esqueleto.find_bone(str(ossos[i])) >= 0:
				var anexo := BoneAttachment3D.new()
				anexo.name = ancora.name + "Anexo"
				anexo.bone_name = str(ossos[i])
				esqueleto.add_child(anexo)
				anexo.add_child(ancora)
				preso = true
			if not preso:
				ancora.position = Vector3(-0.52 if i == 0 else 0.52, 1.08, 0.22)
				add_child(ancora)
			# Runas do mago legiveis na camera do jogo: anel maior, marcas de
			# hora, losangos arcanos e brilho sem teste de profundidade, para
			# a mao nao esconder o circulo. Numeros em arma_forma.runas.
			var runas: Dictionary = arma.get("runas", {})
			if preso:
				ancora.position = Vector3(0.0, float(runas.get("altura_mao_m", 0.04)), float(runas.get("afastamento_mao_m", 0.10)))
			else:
				ancora.position += Vector3(0.0, float(runas.get("altura_mao_m", 0.04)), float(runas.get("afastamento_mao_m", 0.10)))
			var mats: Array = []
			for cor_txt in cores:
				var mat := StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color = Color(str(cor_txt), 0.96)
				mat.emission_enabled = true
				mat.emission = Color(str(cor_txt))
				mat.emission_energy_multiplier = float(runas.get("brilho", 2.4))
				mat.no_depth_test = bool(runas.get("sem_profundidade", true))
				mat.render_priority = 20
				mats.append(mat)
			var raios_lista: Array = arma.get("raios_circulos", [[0.20, 0.27], [0.11, 0.15]])
			for ri in range(raios_lista.size()):
				var raios: Array = raios_lista[ri]
				var anel := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = float(raios[0])
				tm.outer_radius = float(raios[1])
				tm.rings = 36
				tm.ring_segments = 8
				anel.mesh = tm
				anel.rotation.x = PI * 0.5  # anel no mesmo plano XY das marcas e runas
				anel.material_override = mats[(i + ri) % mats.size()]
				anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ancora.add_child(anel)
			var marcas := int(runas.get("marcas", 12))
			var raio_marca := float(runas.get("raio_marcas_m", 0.235))
			for mi2 in range(marcas):
				var ang := TAU * float(mi2) / float(maxi(marcas, 1))
				var marca := MeshInstance3D.new()
				var caixa := BoxMesh.new()
				caixa.size = Vector3(0.018, 0.07 if mi2 % 3 == 0 else 0.042, 0.012)
				marca.mesh = caixa
				marca.position = Vector3(cos(ang) * raio_marca, sin(ang) * raio_marca, 0.012)
				marca.rotation.z = ang + PI * 0.5
				marca.material_override = mats[(mi2 + i) % mats.size()]
				marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ancora.add_child(marca)
			var qtd_runas := int(runas.get("quantidade", 6))
			for ri2 in range(qtd_runas):
				var ang2 := TAU * float(ri2) / float(maxi(qtd_runas, 1)) + 0.26
				var runa := MeshInstance3D.new()
				var prisma := PrismMesh.new()
				prisma.size = Vector3(0.035, 0.075, 0.018)
				runa.mesh = prisma
				runa.position = Vector3(cos(ang2) * 0.145, sin(ang2) * 0.145, 0.025)
				runa.rotation.z = ang2
				runa.material_override = mats[(ri2 + 1) % mats.size()]
				runa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ancora.add_child(runa)
			_aion_circulos.append(ancora)
	_aion_costas(forma, dt, arma)
	if holograma and _holo_mat != null:
		for no in [_aion_espada, _aion_aura_costas, _aion_lancas_costas] + _aion_circulos:
			if no != null and not no.has_meta("holo"):   # uma vez por peça: ela nasce depois do corpo
				no.set_meta("holo", true)
				_aplicar_holo(no)
	var forma_espada := int(arma.get("forma_com_espada", 1))
	if _aion_espada != null:
		_aion_espada.visible = forma == forma_espada
	for i in range(_aion_circulos.size()):
		var ancora: Node3D = _aion_circulos[i]
		ancora.visible = forma != forma_espada
		ancora.rotation.x = PI * 0.5 + sin(_aion_t * 2.2 + float(i)) * 0.22
		ancora.rotation.z = _aion_t * (2.6 if i % 2 == 0 else -3.4)
		var pulso := 1.0 + sin(_aion_t * 3.2 + float(i) * 1.7) * 0.07
		ancora.scale = Vector3.ONE * pulso


# Movimento secundario que acompanha o corpo, sem teleporte:
# - Esfera do Atlas: os clipes so balancam a altura. O giro e um angulo
#   absoluto acumulado aqui e aplicado depois do AnimationPlayer no osso
#   "esfera", cujo pivot fica no centro do globo e e filho do suporte nas
#   costas. Nunca girar o no da malha tambem chamado "esfera": a origem dele
#   fica no corpo e o globo inteiro orbita ao redor do Atlas.
# - Tecido: mola amortecida nos ossos cape/coat/skirt/hair/beard e nos nos
#   rigidos toga_torso/toga_quadril do Atlas. Aceleracao e giro do corpo
#   puxam o tecido para tras, a mola devolve com atraso. Numeros em
#   data/herois_3d.json, bloco tecido_fisica.
func _movimento_secundario(dt: float, velocidade_px: Vector2) -> void:
	if dt <= 0.0 or modelo == null:
		return
	_tecido_t += dt
	if cls == "atlas" and esqueleto != null:
		if _atlas_esfera_osso == -2:
			# O importador renomeia o osso para "esfera_2" porque a malha do
			# globo ja usa o nome "esfera" no GLB.
			_atlas_esfera_osso = esqueleto.find_bone("esfera")
			if _atlas_esfera_osso < 0:
				_atlas_esfera_osso = esqueleto.find_bone("esfera_2")
		if _atlas_esfera_osso >= 0:
			var giro: Dictionary = cfg.get("esfera_giro", {})
			if bool(giro.get("ativo", true)):
				# Slider em porcentagem: 100 = 1,1 rad/s antigo, volta em 5,7 s.
				# Atual 38 = 0,418 rad/s, volta calma em cerca de 15,0 s.
				# dt acumulado pelo tempo, sem depender de FPS nem do clipe.
				var velocidade_esfera := float(giro.get("velocidade_rad_s", 0.418))
				if giro.has("velocidade_porcentagem"):
					velocidade_esfera = float(giro.get("velocidade_base_rad_s", 1.1)) * float(giro.get("velocidade_porcentagem", 38.0)) / 100.0
				_atlas_esfera_angulo = wrapf(_atlas_esfera_angulo + dt * velocidade_esfera, 0.0, TAU)
				# Compoe com a rotacao que o clipe acabou de aplicar: o eixo Y
				# local do osso atravessa o centro do globo e o suporte, entao
				# a superficie gira no proprio eixo sem deslocar o centro.
				var base := esqueleto.get_bone_pose_rotation(_atlas_esfera_osso)
				var giro_proprio := Quaternion(Vector3.UP, _atlas_esfera_angulo)
				esqueleto.set_bone_pose_rotation(_atlas_esfera_osso, base * giro_proprio)
	var fisica: Dictionary = config().get("tecido_fisica", {})
	if not bool(fisica.get("ativo", true)) or not GRAFICOS.em_uso("tecido"):
		for alvo in _tecido_alvos:
			if alvo[2] != null:   # nó rígido não volta sozinho para o lugar; osso volta com a animação
				(alvo[2] as Node3D).rotation = Vector3.ZERO
		_tecido_estado.clear()
		if _pano != null:
			_pano.parar()
		_vel_ant = velocidade_px
		_yaw_ant = _yaw
		return
	var rigidez := float(fisica.get("rigidez", 58.0))
	var amortecimento := float(fisica.get("amortecimento", 10.5))
	# fluidez em porcentagem (slider no editor): 100 e o padrao aprovado
	# da toga do Atlas, Aion e Valeron rodam acima para a capa e a tunica
	# atrasarem atras do corpo como tecido, nao como tabua.
	var fluidez := float(cfg.get("tecido_fluidez_porcentagem",
			fisica.get("fluidez_porcentagem", 100.0))) / 100.0
	var angulo_max := deg_to_rad(float(cfg.get("tecido_angulo_max_graus",
			fisica.get("angulo_max_graus", 16.0))) * fluidez)
	var balanco := deg_to_rad(float(fisica.get("balanco_graus", 2.2))) * fluidez
	var aceleracao := (velocidade_px - _vel_ant) / maxf(dt, 0.001)
	var giro_corpo := angle_difference(_yaw_ant, _yaw) / maxf(dt, 0.001)
	_vel_ant = velocidade_px
	_yaw_ant = _yaw
	# velocidade/aceleracao da simulacao (x direita, y baixo) no espaco do corpo
	var frente := Vector2(sin(_yaw), cos(_yaw))
	var lado := Vector2(frente.y, -frente.x)
	var acel_frente := aceleracao.dot(frente) / PPM
	var acel_lado := aceleracao.dot(lado) / PPM
	var vel_frente := velocidade_px.dot(frente) / PPM
	var forca_vel := float(cfg.get("tecido_forca_velocidade", 0.012)) * fluidez
	var alvo_x := clampf(-acel_frente * 0.018 * fluidez - vel_frente * forca_vel, -angulo_max, angulo_max)
	var alvo_z := clampf((acel_lado * 0.018 - giro_corpo * 0.035) * fluidez, -angulo_max, angulo_max)
	# Regra do tecido fluido: amplitude por heroi (data/herois_3d.json) e
	# empurrao extra no golpe e no dash, para capa e casaco atrasarem atras
	# do gesto em vez de ficarem duros colados no corpo.
	var amplitude := float(cfg.get("tecido_amplitude", 1.0))
	alvo_x = clampf(alvo_x * amplitude, -angulo_max, angulo_max)
	alvo_z = clampf(alvo_z * amplitude, -angulo_max, angulo_max)
	balanco *= amplitude
	if estado.begins_with("golpe") or estado == "dash":
		alvo_x = clampf(alvo_x - 0.07 * amplitude * fluidez, -angulo_max, angulo_max)
		balanco *= 1.6
	if not _tecido_pronto:
		_tecido_pronto = true
		_tecido_alvos = _achar_tecido()
		_pano = _novo_pano()
	if _pano != null:
		_pano.passo(esqueleto, dt, _tecido_t, alvo_x, alvo_z, balanco, rigidez, amortecimento, angulo_max)
	else:
		_balancar_tecido(dt, alvo_x, alvo_z, balanco, rigidez, amortecimento, angulo_max)


# A mesma conta existe em C++ (nativo/src/pano.cpp), que cuida dos modelos só com ossos. Mudou aqui, mude lá.
func _balancar_tecido(dt: float, alvo_x: float, alvo_z: float, balanco: float, rigidez: float, amortecimento: float, angulo_max: float) -> void:
	for alvo in _tecido_alvos:
		var chave := str(alvo[0])
		if not _tecido_estado.has(chave):
			_tecido_estado[chave] = [0.0, 0.0, 0.0, 0.0,
					float(alvo[5]) if alvo.size() > 5 else 0.0, float(alvo[3])]
		var st: Array = _tecido_estado[chave]
		var peso := float(st[5])
		# sinal: capa e tunica atrasam PARA TRAS do movimento. Com o sinal
		# antigo a barra girava para a frente e atravessava perna e corpo,
		# o tecido bugando que Christopher apontou. Toga do Atlas mantem o
		# sinal aprovado, so osso de capa, tunica, casaco e saia inverte.
		var sinal := -1.0 if alvo.size() > 6 and float(alvo[6]) > 0.5 else 1.0
		var tx := (alvo_x * sinal + sin(_tecido_t * 2.1 + float(st[4])) * balanco) * peso
		var tz := (alvo_z + cos(_tecido_t * 1.7 + float(st[4])) * balanco * 0.7) * peso
		var nivel_elo := float(alvo[4]) if alvo.size() > 4 else 1.0
		var rig_elo := rigidez / (1.0 + (nivel_elo - 1.0) * 0.85)
		var amo_elo := amortecimento / (1.0 + (nivel_elo - 1.0) * 0.45)
		var passos := maxi(1, int(ceil(dt / 0.016)))
		var h := dt / float(passos)
		for _passo in range(passos):
			st[2] = float(st[2]) + ((tx - float(st[0])) * rig_elo - float(st[2]) * amo_elo) * h
			st[3] = float(st[3]) + ((tz - float(st[1])) * rig_elo - float(st[3]) * amo_elo) * h
			var teto := angulo_max * maxf(peso, 0.30) * 1.7
			st[0] = clampf(float(st[0]) + float(st[2]) * h, -teto, teto)
			st[1] = clampf(float(st[1]) + float(st[3]) * h, -teto, teto)
		_tecido_estado[chave] = st
		if int(alvo[1]) >= 0 and esqueleto != null:
			var base := esqueleto.get_bone_pose_rotation(int(alvo[1]))
			var extra := Quaternion(Vector3.RIGHT, float(st[0])) * Quaternion(Vector3.BACK, float(st[1]))
			esqueleto.set_bone_pose_rotation(int(alvo[1]), base * extra)
		elif alvo[2] != null:
			(alvo[2] as Node3D).rotation = Vector3(float(st[0]), 0.0, float(st[1]))


# a versão em C++ deste modelo; null se a biblioteca não abriu ou se há nó rígido de roupa (toga do Atlas)
func _novo_pano():
	if esqueleto == null or _tecido_alvos.is_empty() or _tecido_alvos.any(func(alvo): return int(alvo[1]) < 0):
		return null
	var pano = CONTAS.criar(&"PanoNativo")
	if pano != null:
		for alvo in _tecido_alvos:
			pano.osso(int(alvo[1]), float(alvo[3]), float(alvo[4]), float(alvo[5]), -1.0 if float(alvo[6]) > 0.5 else 1.0)
	return pano


# ossos e nós de tecido do modelo: a lista não muda, só o balanço
func _achar_tecido() -> Array:
	var alvos: Array = []
	if esqueleto != null:
		for i in range(esqueleto.get_bone_count()):
			var nome_osso := esqueleto.get_bone_name(i).to_lower()
			# todo tecido entra: capa, casaco, saia, cabelo, barba, capuz,
			# tabardo, manto, tranca e faixa, nos nomes que os GLBs usam
			var tecido := false
			for prefixo in ["cape", "capa", "tunica", "coat", "skirt", "hair", "beard", "hood",
					"tabard", "mantle", "braid", "sash", "capuz", "manto", "faixa"]:
				if nome_osso.begins_with(prefixo):
					tecido = true
					break
			if tecido:
				# cadeia de tecido: elo mais fundo balanca mais e atrasa
				# mais (mola mais mole abaixo), onda descendo ate a barra
				var nivel := 1.0
				if nome_osso.ends_with("_2"):
					nivel = 2.0
				elif nome_osso.ends_with("_3"):
					nivel = 3.0
				# peso e a FATIA do angulo total de cada elo, nao o angulo
				# absoluto: somando os elos da o total, sem a barra voar
				# com 50 graus de soma. Tunica da frente gira menos para
				# nao atravessar a perna.
				var peso_elo: float = [0.0, 0.38, 0.34, 0.28][int(nivel)]
				if nome_osso.begins_with("tunica"):
					peso_elo *= 0.45
				var fase_elo := nivel * 1.3 + (0.7 if "l" in nome_osso else 1.4 if "r" in nome_osso else 0.0)
				alvos.append(["osso:" + str(i), i, null, peso_elo, nivel, fase_elo,
						1.0 if nome_osso.begins_with("cape") or nome_osso.begins_with("capa")
						or nome_osso.begins_with("tunica") or nome_osso.begins_with("coat")
						or nome_osso.begins_with("skirt") else 0.0])
	for nome_no in ["toga_torso", "toga_quadril"]:
		var no_tecido := modelo.find_child(nome_no, true, false) as Node3D
		if no_tecido != null:
			alvos.append(["no:" + nome_no, -1, no_tecido, 1.0 if nome_no == "toga_torso" else 0.72, 1.0, 0.0, 0.0])
	return alvos


# ------------------------------------------------------------------ holograma do Aion
# Costas do Aion, leitura da forma de cima e de trás, sem nome nenhum:
# Tecelão (distância) ganha AURA CELESTIAL DE RELÓGIO, anel grande flutuando
# atrás dos ombros com marcas de horas e ponteiros curtos girando devagar,
# ciano e dourado. Ponteiro (corpo a corpo) troca a aura por PONTEIROS COMO
# LANÇAS douradas irradiando das costas, leque de lâminas apontando para fora.
# A malha Aion_anel_costas do GLB (emblema estrela da sheet oficial, vista de
# costas) fica como base e encolhe no Ponteiro para as lanças mandarem.
# Números em data/herois_3d.json, aion.arma_forma.costas.
func _mat_costas(cor: String, energia: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(cor)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = energia
	return mat


func _aion_costas(forma: int, dt: float, arma: Dictionary) -> void:
	var costas: Dictionary = arma.get("costas", {})
	if _aion_anel_costas == null:
		var nome_anel := str(costas.get("malha_anel", "Aion_anel_costas"))
		for mi in malhas:
			if str((mi as Node).name) == nome_anel:
				_aion_anel_costas = mi as MeshInstance3D
				break
	if _aion_aura_costas == null and modelo != null:
		var pos: Array = costas.get("posicao", [0.0, 1.34, -0.36])
		var ancora := Node3D.new()
		ancora.name = "CostasAion"
		ancora.position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		modelo.add_child(ancora)
		# aura relógio: dois anéis no plano das costas (XY), marcas de horas e ponteiros
		_aion_aura_costas = Node3D.new()
		_aion_aura_costas.name = "AuraRelogioCostas"
		ancora.add_child(_aion_aura_costas)
		var mat_aura := _mat_costas(str(costas.get("cor_aura", "5fe3f5")), 1.5)
		var mat_ouro := _mat_costas(str(costas.get("cor_ouro", "ffd76a")), 1.7)
		for raios in costas.get("raios_aura", [[0.46, 0.52], [0.34, 0.375]]):
			var anel := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = float(raios[0])
			tm.outer_radius = float(raios[1])
			tm.rings = 40
			tm.ring_segments = 8
			anel.mesh = tm
			anel.rotation.x = PI * 0.5
			anel.material_override = mat_aura if raios == costas.get("raios_aura", [[0.46, 0.52]])[0] else mat_ouro
			_aion_aura_costas.add_child(anel)
		var marcas := int(costas.get("marcas_horas", 12))
		var raio_marca := float(costas.get("raio_marcas", 0.49))
		for i in range(marcas):
			var ang := TAU * float(i) / float(maxi(marcas, 1))
			var marca := MeshInstance3D.new()
			var caixa := BoxMesh.new()
			var grande := i % 3 == 0
			caixa.size = Vector3(0.035, 0.13 if grande else 0.075, 0.035)
			marca.mesh = caixa
			marca.position = Vector3(sin(ang) * raio_marca, cos(ang) * raio_marca, 0.0)
			marca.rotation.z = -ang
			marca.material_override = mat_ouro if grande else mat_aura
			_aion_aura_costas.add_child(marca)
		for ponteiro in costas.get("ponteiros_aura", [[0.30, 0.045], [0.40, 0.032]]):
			var mao := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = float(ponteiro[1])
			cone.height = float(ponteiro[0])
			cone.radial_segments = 6
			mao.mesh = cone
			mao.position.y = float(ponteiro[0]) * 0.5
			mao.material_override = mat_ouro
			var giro := Node3D.new()
			giro.name = "PonteiroAura"
			giro.add_child(mao)
			_aion_aura_costas.add_child(giro)
		# lanças ponteiro: leque de lâminas douradas irradiando das costas
		_aion_lancas_costas = Node3D.new()
		_aion_lancas_costas.name = "LancasPonteiroCostas"
		ancora.add_child(_aion_lancas_costas)
		var qtd := int(costas.get("lancas_quantidade", 7))
		var abertura := deg_to_rad(float(costas.get("lancas_abertura_graus", 150.0)))
		for i in range(qtd):
			var frac := 0.5 if qtd == 1 else float(i) / float(qtd - 1)
			var ang := lerpf(-abertura * 0.5, abertura * 0.5, frac)
			var comp := float(costas.get("lancas_comprimento", 0.78)) * (1.0 - 0.34 * absf(frac - 0.5) * 2.0)
			var lanca := MeshInstance3D.new()
			var cone2 := CylinderMesh.new()
			cone2.top_radius = 0.0
			cone2.bottom_radius = float(costas.get("lancas_largura", 0.055))
			cone2.height = comp
			cone2.radial_segments = 6
			lanca.mesh = cone2
			lanca.scale.z = 0.38
			lanca.position = Vector3(sin(ang), cos(ang), 0.0) * (comp * 0.5 + 0.10)
			lanca.rotation.z = -ang
			lanca.material_override = mat_ouro
			_aion_lancas_costas.add_child(lanca)
			var gema := MeshInstance3D.new()
			var esfera := SphereMesh.new()
			esfera.radius = 0.045
			esfera.height = 0.09
			esfera.radial_segments = 10
			esfera.rings = 6
			gema.mesh = esfera
			gema.position = Vector3(sin(ang), cos(ang), 0.02) * 0.16
			gema.material_override = mat_aura
			_aion_lancas_costas.add_child(gema)
	if _aion_aura_costas == null:
		return
	var alvo := 1.0 if forma == int(arma.get("forma_com_espada", 1)) else 0.0
	_aion_costas_t = move_toward(_aion_costas_t, alvo, dt * float(costas.get("troca_velocidade", 3.2)))
	var t := _aion_costas_t
	var suave := t * t * (3.0 - 2.0 * t)
	_aion_aura_costas.visible = t < 0.98
	_aion_aura_costas.scale = Vector3.ONE * lerpf(1.0, 0.55, suave)
	_aion_aura_costas.rotation.z = _aion_t * float(costas.get("aura_giro", 0.35))
	var ponteiros := _aion_aura_costas.get_children().filter(func(n): return str(n.name) == "PonteiroAura")
	for i in range(ponteiros.size()):
		(ponteiros[i] as Node3D).rotation.z = -_aion_t * (0.5 if i == 0 else 2.4)
	_aion_lancas_costas.visible = t > 0.02
	_aion_lancas_costas.scale = Vector3.ONE * lerpf(0.45, 1.0, suave)
	_aion_lancas_costas.rotation.z = sin(_aion_t * 1.7) * 0.045
	if _aion_anel_costas != null:
		# escala em volta do centro do emblema (costas.centro_anel_m), para não descer
		var esc := Vector3(lerpf(1.0, 0.72, suave), lerpf(1.0, 1.10, suave), 1.0)
		_aion_anel_costas.scale = esc
		_aion_anel_costas.position.y = float(costas.get("centro_anel_m", 1.27)) * (1.0 - esc.y)

# Clone do Passo Anterior: ESTE MESMO modelo animado, transformado em projeção
# translúcida ciano com scanlines (shaders/holograma_aion.gdshader). Nada de cone
# nem polígono desenhado por cima. Números em data/holograma_aion.json.
func virar_holograma(cfg_holo: Dictionary) -> void:
	holograma = true
	_holo_mat = ShaderMaterial.new()
	_holo_mat.shader = load("res://shaders/holograma_aion.gdshader")
	var cor: Array = cfg_holo.get("cor", [0.35, 0.9, 1.0])
	var borda: Array = cfg_holo.get("cor_borda", [0.75, 0.98, 1.0])
	_holo_mat.set_shader_parameter("cor", Vector3(float(cor[0]), float(cor[1]), float(cor[2])))
	_holo_mat.set_shader_parameter("cor_borda", Vector3(float(borda[0]), float(borda[1]), float(borda[2])))
	for chave in ["opacidade", "opacidade_borda", "scanlines_por_metro", "scanlines_forca",
			"scanlines_velocidade", "pulso_forca", "pulso_velocidade"]:
		if cfg_holo.has(chave):
			_holo_mat.set_shader_parameter(chave, float(cfg_holo[chave]))
	_aplicar_holo(self)


func _aplicar_holo(no: Node) -> void:
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		mi.material_overlay = null
		mi.material_override = _holo_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transparency = 0.0
	for filho in no.get_children():
		_aplicar_holo(filho)


## O clone repete o que o Aion fazia segundos atrás: anda (velocidade do marcador),
## ataca (clipe do básico da forma) e troca de forma (espada ou círculos nas mãos).
## forma/atacando/angulo vêm dos campos aion_marcador_* do lutador (herois/skills_aion.gd).
func sincronizar_holograma(forma: int, atacando: int, angulo: float, velocidade_px: float, dt: float) -> void:
	if ap == null or modelo == null:
		return
	# forma antes de escolher clipe e passada: senao o clone atrasa um quadro
	_aion_forma = forma
	if atacando > 0 and (_holo_atacando_ant <= 0 or estado == ""):
		var n := str(golpe_info(["atk1"] if forma == 1 else ["basico"]).get("clipe", "attack"))
		if ap.has_animation(n):
			_tocar("golpe:holograma", n, true, 1.0, MISTURA_GOLPE)
	elif atacando <= 0 and estado != "golpe:holograma":
		if velocidade_px > 25.0:
			var ref := maxf(1.0, _vel_ref_forma())
			_tocar("run", _nome_clipe("run"), false, clampf(velocidade_px / ref, 0.6, 1.6), MISTURA)
		else:
			_tocar("idle", _nome_clipe("idle"), false, 1.0, MISTURA)
	elif estado == "golpe:holograma" and not ap.is_playing():
		estado = ""
	_holo_atacando_ant = atacando
	# mesma escala e arma da forma daquele momento, sem nome nenhum na tela
	var alvo_escala := 1.10 if forma == 1 else 0.96
	modelo.scale = modelo.scale.lerp(Vector3.ONE * alvo_escala * _escala_base, clampf(dt * 8.0, 0.0, 1.0))
	_aion_arma(forma, dt)
	# olha para onde olhava, com o mesmo giro suave do corpo real
	var alvo := atan2(cos(angulo), sin(angulo)) + deg_to_rad(float(cfg.get("giro_graus", 0.0)))
	var dif := angle_difference(_yaw, alvo)
	var giro := deg_to_rad(GIRO_GRAUS_S) * dt
	_yaw = wrapf(_yaw + clampf(dif, -giro, giro), -PI, PI)
	rotation.y = _yaw
	ap.advance(dt)
	_pose_mao_aion(dt, atacando > 0, "")
	_movimento_secundario(dt, Vector2(cos(angulo), sin(angulo)) * velocidade_px)
