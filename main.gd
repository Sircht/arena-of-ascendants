extends Node2D
# Arena Skill-Based - protótipo Godot 4.x
# Seleção: clique no herói (ou 1-4), escolha 1x1 ou 3x3 e a dificuldade, ENTER/PRONTO começa. ESC volta.
# Jogo: WASD mover, mouse mirar, botão esquerdo básico, Q/E/R skills, ESPAÇO dash (SHIFT também), tecla 1 poção, TAB placar, ENTER chat, segurar T roda de emotes.
# F5 recarrega data/balance.json sem reiniciar (todos os números de dano, velocidade, recarga etc.).

const ARENA := Rect2(60, 60, 840, 480)
const CENTER := Vector2(468, 334)
const BASE_RAD := Vector2(800, 266)     # elipse onde dá para andar na ilha em escala 1
const BASE_BG_POS := Vector2(-574, -229) # canto da imagem assets/arena/ilha.png (centro do chão = CENTER)
const BASE_BG_SIZE := Vector2(2090, 1176)
const ARENA_PATH := "res://data/arena.json"
const MAPS_DIR := "res://data/mapas/"
const PROPS_DIR := "res://assets/props/"
# mapa atual (data/arena.json ou data/mapas/<nome>.json); a escala aumenta a ilha inteira
var RAD := BASE_RAD
var BG_POS := BASE_BG_POS
var BG_SIZE := BASE_BG_SIZE
var map_name := "arena"
var map_scale := 1.0
var map_info: Dictionary = {}     # o JSON do mapa como foi lido (o editor usa)
# arenas com cenário pronto (floresta, gelo, vulcão, deserto): imagem de fundo inteira em vez da ilha
#   "fundo": "floresta" -> assets/arena/fundo_floresta.png; "fundo_centro": [x, y] = pixel da imagem que fica no centro;
#   "fundo_escala": tamanho da imagem no mundo; "area": [rx, ry] = elipse de andar (em pixels da imagem);
#   "luzes": [[x, y, "laranja"], ...] em pixels da imagem; "clima": {"particula", "tom", "nuvens", "cor_fundo"}
var map_bg_tex: Texture2D = null
var map_bg_cache := {}
var map_fill := Color(0.05, 0.05, 0.07)
var map_emit: Array = []   # cachoeiras e brilhos de cristal do cenário pronto (em pixels do mundo)
var arena_pick := ""   # escolha do hub: "" = padrão do modo, "aleatoria" ou o nome de um mapa
var map_lights: Array = []        # LIGHTS na escala do mapa + luzes dos props
var prop_tex: Dictionary = {}     # nome -> Texture2D de assets/props/*.png
const ACC := preload("res://nucleo/accounts.gd")
const SUPA := preload("res://nucleo/supabase_cliente.gd")   # conta online (data/supabase.json)
const SFX := preload("res://mundo/sfx.gd")
const FX := preload("res://mundo/fx.gd")
const UI := preload("res://interface/ui.gd")
const UIM := preload("res://interface/ui_menu.gd")
const TELA_LOGIN := preload("res://interface/tela_login.gd")   # tela de login modular
const SESSAO := preload("res://nucleo/sessao_login.gd")   # travas de entrada desta abertura
# telas modulares (peças em assets/interface/<tela>/, layout e textos em data/): seleção de herói da
# sala, carregamento versus e fim de partida. Elas só mostram; a regra fica na rede e no boletim.
const TELA_SELECAO := preload("res://interface/tela_selecao.gd")
const TELA_VERSUS := preload("res://interface/tela_versus.gd")
const TELA_FIM := preload("res://interface/tela_fim_partida.gd")
const CARREGAMENTO := preload("res://nucleo/carregamento_partida.gd")
const SPL := preload("res://interface/splash.gd")
const UIS := preload("res://interface/ui_select.gd")
const UIH := preload("res://interface/ui_hub.gd")
const COMBATE := preload("res://combate/combate.gd")
const IMPACTO := preload("res://combate/impacto.gd")   # efeitos de cura/golpe (usado pela poção)
const FEEDBACK := preload("res://combate/feedback.gd")
const CONTAS := preload("res://nucleo/contas.gd")   # contas em C++, quando a biblioteca abre
const BARRA_VIDA := preload("res://interface/barra_vida.gd")   # barra fina + faixa da passiva, data/nome_jogador.json
const BARRA_QUEBRAVEL := preload("res://interface/barra_quebravel.gd")   # mini barra do que dá para quebrar, data/quebraveis.json
const STATUS := preload("res://interface/status_personagem.gd")
const CORES := preload("res://interface/cores_leitura.gd")   # nome branco, relacao so barra, anel e seta   # status no personagem, data/status_personagem.json   # mira, marca, tracer, ult legivel, data/feedback_combate.json
const BOARD := preload("res://interface/ui_board.gd")
const PRG := preload("res://nucleo/progress.gd")
const UIA := preload("res://interface/ui_adm.gd")
const UIP := preload("res://interface/ui_pick.gd")
const DOJO := preload("res://nucleo/dojo.gd")
const EM_SI := preload("res://nucleo/em_si.gd")   # ALT + skill no próprio herói
const RECARGA := preload("res://nucleo/recarga.gd")  # buff de recarga: Dojo zera ult, fora só reduz percentual limitado
const UIE := preload("res://interface/ui_editor.gd")
const UIPA := preload("res://interface/ui_pause.gd")
const UIHA := preload("res://interface/ui_hub_adm.gd")
const NET := preload("res://rede/net.gd")
const PONTOS := preload("res://nucleo/pontos_partida.gd")
const RUNAS := preload("res://nucleo/modo_runas.gd")   # Disputa das Runas (5 x 5): regra do modo
const HUD_RUNAS := preload("res://interface/hud_runas.gd")
const MOVIMENTO := preload("res://nucleo/movimento.gd")   # Dojo 2 local dev, so ADM no treino
const SALA := preload("res://rede/sala_personalizada.gd")  # cor de equipe/matchpoint da sala   # meta de pontos da partida (data/pontos_partida.json)
const UILAN := preload("res://interface/ui_lan.gd")
const ADMINC := preload("res://nucleo/admin_console.gd")
const UIADMIN := preload("res://interface/ui_admin_console.gd")
const UICHAT := preload("res://interface/ui_chat.gd")
const TEL := preload("res://nucleo/telemetria.gd")
const MEDIDOR := preload("res://nucleo/medidor_quadro.gd")   # peso de cada parte do quadro
const CH := preload("res://mundo/chao.gd")
const MUS := preload("res://nucleo/musica.gd")
const NARRACAO := preload("res://nucleo/narracao_helmy.gd")  # Helmy narrador: 60 falas, fila com prioridade
const ATM := preload("res://mundo/atmos.gd")
var atmos = ATM.new()
var music
const DATA_PATH := "res://data/balance.json"
const HEROIS := preload("res://herois/herois.gd")   # registro dos heróis (lista, skills, quadros...)
const SK := HEROIS.SKILLS
const SPR_H := 80.0
const DIFF_NAMES := ["Fácil", "Normal", "Difícil"]
# heróis que dá para escolher agora, sempre em ordem alfabética pelo nome visível.
# Os de HEROIS.EM_TESTE entram só para o administrador, fora da rede, na posição alfabética deles.
var _ordem: Array = HEROIS.LISTA.duplicate()
var ORDER: Array:
	get:
		if not testa_herois():
			return _ordem
		var todos: Array = _ordem + HEROIS.EM_TESTE
		todos.sort_custom(func(a, b): return str(CLS.get(a, {}).get("name", a)).to_lower() < str(CLS.get(b, {}).get("name", b)).to_lower())
		return todos
	set(v):
		_ordem = v
const BOT_NAMES := ["Nara", "Torin", "Kaz", "Mira", "Bolt", "Nyx", "Zed", "Luma", "Brakk", "Iris", "Dante", "Sora"]

var CLS: Dictionary = HEROIS.DADOS.duplicate(true)   # o load do balance.json troca pelos números de lá
var FR: Dictionary = HEROIS.QUADROS.duplicate(true)   # quadros de cada estado (veja herois/herois.gd)
# Brom é maior que os outros; transformado (Colosso) cresce mais ainda
const BROM_SIZE := 1.15
const COLOSSUS_SIZE := 1.4
const REFS := HEROIS.ALTURA_REF
const FILTRO_PX := preload("res://mundo/filtro_pixel.gd")
const ZONA_VIS := preload("res://mundo/zona_visual.gd")
const BUFF_VIS := preload("res://mundo/buffs_visual.gd")

# dados de cada lutador na partida (campos comentados em nucleo/lutador.gd)
const SKINS_HEROI := preload("res://nucleo/skins_heroi.gd")
const COL := preload("res://nucleo/colecao.gd")   # Coleção, Loja rotativa e ouro por partida
const Fighter := preload("res://nucleo/lutador.gd")

var P: Array = []
# ---- todos contra todos (mode "ffa")
const UIC := preload("res://interface/ui_cards.gd")
const CARTAS := preload("res://nucleo/cartas.gd")    # regras das cartas, conjuntos, eventos e coroa
const BOT := preload("res://nucleo/bot.gd")          # IA dos bots (alvo, caminho, mira, skills)
const ZoneManager := preload("res://nucleo/zone_manager.gd")  # zona segura circular: centro, raio, tempo e dano
const CTRL := preload("res://nucleo/controles.gd")    # teclas e controle (trocáveis nas configurações)
const MINIMAPA := preload("res://interface/minimapa.gd")   # minimapa da partida 3D
const CAMADA_PLACAR := preload("res://interface/camada_placar.gd")   # placar do topo, refeito quando muda
const CAMADA_HUD := preload("res://interface/camada_hud.gd")   # skills e minimapa, refeitos menos vezes
const PINGS := preload("res://nucleo/pings.gd")       # pings no mapa para o time (G, ALT + clique, V)
const EMOTES := preload("res://nucleo/emotes.gd")     # roda de emotes (segurar T, mouse aponta, soltar confirma)
const NAVHUB := preload("res://nucleo/navegacao_hub.gd")   # regra de abas, engrenagem, Enter e sair da conta
const UIT := preload("res://interface/ui_teclas.gd")  # tela de trocar teclas
const CARDS_PATH := "res://data/cartas.json"
var ffa_n := 6                 # jogadores na partida (você + bots); Ascensão normal fixa em data/ascensao_bots.json
# Ascensão em duplas: times de 2 (você + um bot parceiro), quantidade fixa no hub.
# Sala criada ou personalizada define ffa_n pelo formato livre da sala.
var ffa_duplas := false        # placar, meta e vitória por equipe (cor), mesmo com equipe de um só
var equipes_partida: Array = []   # cores em jogo na sala, em ordem, para spawn e placar por cor
var spawn_ring := false        # começo da partida: todos numa roda
var test_map := ""             # editor de mapa: TESTAR abre a sala de treino neste mapa
var ed: Dictionary = {}        # estado do editor de mapa (ui_editor.gd)
# títulos de situação: o que aconteceu no golpe final e na partida
var last_hit: Dictionary = {}
var first_blood := false
var last_killer = null
var spect_idx := -1            # espectador pós-morte: índice em P de quem você assiste (-1 = automático)
var spect_botoes := {}         # botões anterior/próximo do espectador (Rect2 na tela, refeitos no desenho)
var last_parry_t := -99.0
var last_ult_kill_t := -99.0
var was_last := false
var favs: Array = []           # conquistas favoritas (ids)
var hadm_open := false         # painel ADM do lobby (ui_hub_adm.gd)
var hadm_acc := ""
var hadm_hero := 0
var hadm_confirm := ""
var hadm_msg := ""
var hadm_msg_t := 0.0
var admin_cargo_servidor := ""
var admin_console_aberto := false
var adm_observar_bots_pendente := false
var admin_console_texto := ""
var admin_linhas: Array = []
var slider_ativo := ""
var pause_open := false        # menu do ESC
var logout_confirm := false   # espelho para o desenho, regra em navegacao_hub
var navegacao_hub := NAVHUB.new()
var pause_page := "main"
var settings: Dictionary = {}  # volume, tela cheia, números de dano, tremor (ui_pause.gd)
var snd_cd_prev := {}   # recargas do jogador no frame anterior (skill_pronta/pocao_pronta)
var snd_zona_fechando := false
var narracao = null            # nucleo/narracao_helmy.gd
var legenda_helmy := ""
var legenda_helmy_ate := 0       # msec
var helmy_primeira_round := false
var helmy_ultimos10 := false
var helmy_lider := 0             # 1 seu time na frente, -1 atrás, 0 empate/sem anúncio
var pings: Array = []          # pings na tela (nucleo/pings.gd)
var CARDS: Array = []          # data/cartas.json
var CARD_CFG: Dictionary = {}
var CARD_INFO: Dictionary = {}  # cartas.json "efeitos_info": rótulo de cada efeito
var CARD_FAM: Dictionary = {}   # cartas.json "familias": cor, ícone e bônus de conjunto
var CARD_COMBOS: Array = []     # cartas.json "combos": pares de cartas com bônus escondido (nucleo/cartas.gd)
var BAU_LOOT: Dictionary = {}   # data/bau_loot.json: o que vem no baú, por qualidade (nucleo/bau_loot.gd)
var CARD_EVENTS: Array = []     # cartas.json "eventos": modificadores de rodada para todos
var evento: Dictionary = {}     # evento da rodada atual ({} = nenhum)
var ev_mods: Dictionary = {}    # efeitos do evento atual (somados em modv para todo mundo)
var evento_ant := ""            # evento da rodada anterior (não repete)
var card_rivais: Array = []    # o que os bots escolheram nesta rodada ({m, c}): aparece na tela de cartas
var bau: Dictionary = {}        # baú de cartas da rodada (nucleo/cartas.gd, bau_passo): {x, y, cai, abre, quem}
var bau_fim: Dictionary = {}    # último baú aberto: {rar, n}, só para o desenho (arena3d/bau_3d.gd)
var bau_sorteado := false
var meteoros: Array = []        # evento Chuva de Meteoros: avisos no chão {x, y, t} (nucleo/cartas.gd)
var meteoro_t := 0.0           # tempo até o próximo meteoro       # esta rodada já tentou soltar o baú
var crown = null                # quem usa a coroa (líder no começo da rodada); derrubar dá pontos
var rodada := 0                # rodada atual (começa em 1 na primeira escolha de cartas)
var rodada_t := 0.0            # tempo dentro da rodada
var card_open := false         # escolhendo carta (o jogo fica parado)
var card_opts: Array = []      # cartas oferecidas ao jogador (3; o último colocado vê 4)
var card_t := 0.0
var card_rolls := 0            # rerolls restantes NESTE rodada (renova a cada rodada)
var card_rolls_max := 0        # rerolls por rodada (para o contador da tela de cartas)
var card_pick := -1            # carta escolhida (animação)
var card_anim := 0.0
var card_focus := -1           # carta destacada pelo teclado/controle (-1 = segue o mouse)
var card_stick := 0.0          # analógico do controle: trava até voltar ao centro
var zone_k := 1.0              # espelho para rede e HUD: fração do raio inicial
var zone_from := 1.0
var zone_to := 1.0
var zone_anim := 0.0           # espelho para rede e HUD: progresso do fechamento
var zona_finais: Array = []      # lugares onde a zona pode terminar, do mapa: {nome, pos em metros}
var zona_destino := -1           # lugar sorteado nesta rodada (posição em zona_finais); -1 = centro do mapa
var zone_manager = ZoneManager.new()  # regra da zona; dano continua em step_ffa via dmg()
var _zona_cfg_chave := ""
var round_end_t := -1.0        # fim de rodada: contagem até o próximo (-1 = rodada rolando)
var round_winner = null
var round_timeout_team := -999999  # time vencedor no limite de 90 s, -999999 = ainda não
var round_timeout_criterio := ""   # texto visível do encerramento aos 90 s
var proj: Array = []
var _proj_seq := 0
const PROJETEIS := preload("res://nucleo/projeteis.gd")
var proj_visual := PROJETEIS.new()
var _proj_cfg := {}
var areas: Array = []
var _indicadores_range_cfg := {}
var _indicadores_range_lido := false
const IND_CHAO := preload("res://interface/indicadores.gd")   # todo desenho de mira, aviso e zona no chão
var walls: Array = []
var traps: Array = []
var pegadas: Array = []        # pegadas na areia do deserto, so desenho
var acerto_x_t := 0.0          # X de acerto na mira, tempo que ainda aparece
var acerto_x_abate := false    # X vermelho quando o acerto foi abate
var buffs: Array = []   # buffs lootáveis no mapa: {tipo, x, y, t, ativo}
var txt: Array = []
var cura_soma := {}   # cura aos poucos ainda não mostrada, por lutador (combate/impacto.gd numero_cura)
var state := "menu"
var score := [0, 0]   # rodadas vencidos por time
var pontos_time := [0, 0]   # pontos da partida por time (meta em data/pontos_partida.json)
var meta_pontos_partida := 1300   # alvo do matchpoint; a sala ajusta com slider
var pontos_vencedor := -1   # quem fechou o matchpoint vencendo a rodada; -1 ninguém
var runas := {}                 # Disputa das Runas: estado do modo (nucleo/modo_runas.gd)
var pontos_encerrada := false   # partida já virou fim (matchpoint fechado ou limite)
var pontos_matchpoint := []   # times que começaram ESTE rodada em matchpoint (foto do começo)
var matchpoint_avisados := []   # times na meta que este PC já anunciou
var matchpoint_rodada_avisada := []   # rodada decisiva que este PC já anunciou
var quase_avisado := false   # banner de quase lá (matchpoint_pct) já saiu
var msg := ""
var msg_t := 0.0
var my_cls := "war"
var my_pocao := "cura"   # tipo de poção do loadout ("cura" ou "escudo")
var enemy_cls := "mag"
var diff := 1
var res_text := ""
var DT := 0.016
var texs := {}
var sfx
var fx
var acc_name := ""
var acc_title := ""
var acc_guild := ""     # tag da guild, sem colchetes (nucleo/guild.gd)
var accounts
var supabase   # nucleo/supabase_cliente.gd: login online, nome único e progresso (offline cai no local)
var f_name := ""               # nome da conta que entrou (chave da conta em nucleo/accounts.gd)
var focus := 0
var heart_t := 0.0
# tela de login (interface/tela_login.gd): peças em assets/interface/login/, números em data/login_layout.json
var tela_login
var login_layer: CanvasLayer
var telas_layer: CanvasLayer   # camada das telas modulares (seleção, versus, fim de partida)
var tela_selecao
var tela_versus
var tela_fim
var nomes_bots: Array = []    # nomes sorteados no menu; o loading e a luta mostram os mesmos
var carga_partida             # nucleo/carregamento_partida.gd: etapas reais do carregamento versus
var fim_eu := 0               # minha linha no boletim (fim de partida -> estatísticas)
var bg_tex: Texture2D
# "dopamina": combo do jogador, maior combo da partida
var combo_n := 0
var combo_left := 0.0
var best_combo := 0
var vs_t := 0.0
var vs_tip := ""        # dica e lore da tela de VS (data/dicas.json)
var vs_lore := ""
var vs_lore_by := ""
var dicas_data := {}
# transição entre telas: a última imagem da tela anterior some por cima da nova (com um leve escurecido)
var trans_layer: CanvasLayer
var trans_img: TextureRect
var trans_dark: ColorRect
var trans_t := 0.0
var last_screen := ""
const TRANS_DUR := 0.38
# modo 3D (HD-2D): quando a simulação roda dentro de hd2d/game3d.tscn
var render3d := false
var modo3d := true   # só existe modo 3D: toda partida roda na cena arena3d/ (2D é legado morto)
var buffs_3d := false   # partida 3D: os buffs do mapa são malhas 3D (arena3d/buffs_3d.gd); o desenho 2D sai
var obstacles: Array = []        # Rect2 em pixels da simulação (pilares, muros, caixas): para o corpo
var obstacles_tiro: Array = []   # só classe média/marco: cobertura baixa o tiro passa por cima (vazio = usa obstacles)
var spawns_mapa: Array = []      # mapa base 3D: pontos de nascimento do FFA (Vector2 em px); vazio = roda antiga
var spawns_times_mapa: Array = []  # mapa base 3D: nascimento dos 2 times no 1x1/3x3 (Vector2 em px); vazio = SPAWN3D antigo
var los_mapa: Callable           # mapa base 3D: (time, lutador) -> bool, teste extra de linha de visão do fog
var obs_draw: Array = []         # arena 2D: {r, h, tipo} para desenhar os obstáculos
var cam := Vector2(468, 334)     # arena 2D: ponto do mundo no centro da tela
var sky_tex := {}                # céu: nuvens, ilhas ao fundo e sprites dos obstáculos
var sky_clouds: Array = []
# luz e sombras da arena 2D
const SUN_SHADOW := Vector2(0.6, -0.34)   # para onde as sombras se esticam (sol no alto, à direita)
const CLOUD_DRIFT := Vector2(30.0, 6.0)   # velocidade das sombras das nuvens (px/s)
const LIGHTS := [
	# x, y (mundo), raio, intensidade, cor, tipo
	[-341.0, 91.0, 170.0, 0.55, Color(0.35, 0.65, 1.0), "cristal"],
	[1276.0, 94.0, 170.0, 0.55, Color(0.35, 0.65, 1.0), "cristal"],
	[-350.0, 498.0, 170.0, 0.55, Color(0.35, 0.65, 1.0), "cristal"],
	[1297.0, 490.0, 170.0, 0.55, Color(0.35, 0.65, 1.0), "cristal"],
	[468.0, -73.0, 190.0, 0.6, Color(0.45, 0.75, 1.0), "cristal"],
	[474.0, 306.0, 150.0, 0.45, Color(0.4, 0.9, 1.0), "simbolo"],
	[-46.0, 152.0, 130.0, 0.7, Color(1.0, 0.6, 0.25), "tocha"],
	[981.0, 151.0, 130.0, 0.7, Color(1.0, 0.6, 0.25), "tocha"],
	[281.0, 620.0, 130.0, 0.7, Color(1.0, 0.6, 0.25), "tocha"],
	[666.0, 620.0, 130.0, 0.7, Color(1.0, 0.6, 0.25), "tocha"],
]
var layer_sky: Node2D
var layer_island: Node2D
var layer_floor: Node2D
# chão pintado do mapa (chao.gd)
var floor_on := false
var floor_free := false
var floor_cols := 56
var floor_rows := 22
var floor_cells := PackedByteArray()
var floor_mats: Array = []
var floor_img: Image
var floor_tex: ImageTexture
var mat_png: Dictionary = {}
var mat_cache: Dictionary = {}
var layer_front: Node2D
var filtro_px: Node2D            # filtro de pixel do cenário (F6 painel, F7/F8 tamanho, F9 liga)
var zona_vis: Node2D             # borda e chamas da zona que fecha (mundo/zona_visual.gd)
# sombras projetadas desenhadas numa tela com metade da resolução: borda em degraus (pixel art),
# poucos tons e sem escurecer mais onde duas sombras se cruzam
const SHADOW_PIX := 2
const SHADOW_COL := Color(0.05, 0.04, 0.12, 0.36)
var shadow_vp: SubViewport
var shadow_canvas: Node2D
var island_mat: ShaderMaterial
var cloud_img: Image
var light_now: Array = []      # [pos, raio, intensidade, cor] já com o brilho do momento
var vignette_tex: Texture2D
var proj3d: Callable             # (x, y, altura_m) -> posição na tela, fornecido pela cena 3D
var mira3d: Callable             # () -> mouse no chão em px (câmera em perspectiva), fornecido pela cena 3D
var minimapa_tex: Texture2D     # imagem do minimapa, fornecida pelo mapa 3D (null = sem minimapa)
var altura_tiro_m := 0.0         # 3D: altura (m) em que os tiros são desenhados (0 = chão, como no 2D)
var ancora_pose: Callable        # (lutador) -> âncora da barra na pose animada, em coordenadas do canvas
var centro_pose: Callable        # (lutador) -> eixo do tronco na pose animada, em px da simulação
var HALF3D := Vector2(480.0, 336.0)     # arena 3D: meia-largura/profundidade em px (24 px/m); o mapa base (arena3d/) ajusta para 90x64 m
const SPAWN3D := 384.0
# caixas de texto nativas (login e chat) numa camada de interface fixa
var ui_layer: CanvasLayer
var le_chat: LineEdit
var chat_open := false
var chat_config_open := false
var chat_slider_ativo := ""
var chat_resize_ativo := ""
var chat_ultima_atividade := 0.0
var chat_historico_visto := false   # histórico antigo não vira aviso de mensagem nova
var chat_aviso_msg := {}            # última mensagem de jogador com o chat fechado
var chat_aviso_ate := 0.0           # quando o aviso de uma linha some
var chat_tab := "geral"
var chat_scroll := 0
var chat_nao_lidas := {}
var chat_ultimo_id := 0
var chat_alvo := ""
var bot_reply_t := 0.0
const SAY_TIME := 4.5
const BOT_REPLIES := ["gg", "só isso?", "kkkkk", "vem!", "boa sorte", "tá com medo?", "foi sorte", "agora é sério", "ok ok", "..."]
const BOT_WIN := ["gg ez", "mais uma?", "treina mais", "fácil", "gg"]
const BOT_LOSE := ["foi sorte", "gg wp", "lag!", "de novo!", "ok, essa foi boa"]
var vs_hit := false
const COMBO_WINDOW := 2.2
# balanceamento (data/balance.json), modos e placar
var BAL := {}
var bal_err := ""
var mode := "1x1"
var team_kills := [0, 0]
var match_t := 0.0
var gtime := 0.0
var overtime := false
var feed: Array = []
var streak_n := 0
var streak_t := 0.0
var ally_cls: Array = []
var foe_cls: Array = []
var auto_play := false      # P[0] também é bot (testes e relatório de balanceamento)
var boletim := preload("res://nucleo/pos_partida.gd").new()
var tel_balance := preload("res://nucleo/telemetria_balance.gd").new()  # balance por herói: dano/morte/skill/carta/tempo vivo
var pos_ui := preload("res://interface/ui_pos_partida.gd").new()
var headless := false
var max_frames_over := 0
var force_board := false   # testes: mostra o placar sem apertar TAB
# hub, perfil e histórico
var hub_tab := "jogar"
var city := {}
var layer_city: Node2D = null          # estado do lobby-cidade (ui_city.gd)
var party: Array = []   # grupo montado na taverna: [{n, cls}] (amigos que entram como aliados no 3x3)
# aba HERÓIS: herói mostrado, animação ("auto" passa por todas), tempo dela e skill em destaque
var gal_cls := ""
var gal_anim := "auto"
var gal_t := 0.0
var gal_pop := 0.0
var gal_auto_i := 0
var gal_skill := 0
var gal_list_scroll := 0   # quantos heróis a lista da esquerda rolou (interface/hub/aba_personagens.gd)
var gal_fit := {}   # escala de cada animação para caber no palco (cache)
var prof := {}
var hist: Array = []
var last_rec := {}
var lvl_up := 0
var lvl_up_t := 0.0
var hub_anim := 0.0
var match_vs := "bots"
var match_t0 := 0.0
var hub_msg := ""
var hub_msg_t := 0.0
var pvp_available := true
var net                        # partidas em rede (net.gd)
var lan_open := false          # painel da sala em rede (ui_lan.gd) aberto no hub
# conquistas, maestria, ADM e sala de treino
var mstats := {}              # estatísticas da partida atual (parries, esquivas...)
var id_partida := ""          # id única da partida: o ouro paga uma vez só (nucleo/colecao.gd)
var _partida_fechada := ""    # última id já gravada: fim duplicado não grava de novo
var ouro_val := {}            # rede: números do anfitrião para o ouro do convidado (k, a, dmg, rank, dur, win)
var round_log: Array = []     # quem ganhou cada rodada do 1x1 (0 = você)
var unlocks: Array = []       # títulos novos para mostrar no hub
var unlock_t := 0.0
var is_adm := false:          # ADM usa a coleção inteira (nucleo/progress.gd, tudo_liberado)
	set(v):
		is_adm = v
		PRG.tudo_liberado = v
var adm_open := false
var adm_used := false         # partida com trapaça do ADM não conta no perfil
var adm := {"god": false, "nocd": false, "ult": false, "freeze": false, "speed": 1.0}
var adm_hero := "war"
var adm_part := 0
var adm_scroll := 0
var adm_msg := ""
var adm_msg_t := 0.0
# câmera de inspeção do painel ADM (data/adm.json, bloco observador):
# zoom destravado e modo fantasma, só observador, sem personagem nenhum
var adm_zoom_livre := false
var adm_fantasma := false
var adm_obs_pos := Vector2.ZERO      # ponto do mapa que a câmera observa (px da simulação)
var adm_obs_altura_m := 0.0          # altura do ponto observado (Espaço sobe, Ctrl desce)
var adm_obs_vel_pct := 100.0         # slider de velocidade do voo, em porcentagem
var adm_obs_inclinacao := 60.0       # slider de inclinação da câmera, em graus
var adm_obs_giro_graus := 0.0        # arrastar o botão direito gira a câmera em volta do ponto
var adm_obs_sem_fog := true
var adm_obs_esconder_hud := false
var adm_obs_slider_ativo := ""       # slider do painel sendo arrastado ("" = nenhum)
var adm_obs_arrastando := false      # botão direito segurando para girar e inclinar
var adm_zoom_antes := 0.8            # zoom normal para restaurar ao sair do fantasma
var _adm_obs_cfg := {}
var tr_god := true
var tr_nocd := false
var dojo_inimigo_modo := "atirando"   # parado, atirando (reto, na raia), andando, atacando ou lutando (o herói simulado joga de verdade)
var dojo_ult_cheia := false
var dojo_bot := {}            # controles do bot do simulador no ESC: por cima do perfil (nucleo/bot.gd, perfil)
var _dojo_cfg := {}
var dojo_sim_cls := ""        # herói do simulador ("" = o heroi_inicial de data/dojo.json)
var dojo_sim_skin := ""
var dojo_carga_t := 0.0       # tempo até a carga suprema voltar
var dojo_recarga_t := 0.0     # tempo até o círculo de recarga voltar
var dojo_dentro := {}         # círculo -> o jogador está em cima dele (carga suprema e recarga)
var dojo_tiros := {}          # dummy -> hora do próximo tiro
var le_adm: LineEdit
var pick_open := false         # seleção de herói na sala de treino (tecla H)
var pick_sel := "war"
var pick_alvo := "eu"         # "eu" ou "simulador": para quem é o herói escolhido (interface/ui_pick.gd)
var pick_skin := ""           # skin do herói do simulador
var pick_t := 0.0
var adm_edit := ""               # campo sendo digitado no painel ADM ("" = nenhum)
# zoom da câmera escolhido pelo jogador (rodinha do mouse na partida); fica salvo
# (limites e padrão em data/configuracoes.json, linha "zoom")
var ZOOM_MIN: float = UIPA.CFG.limites("zoom")[0]
var ZOOM_MAX: float = UIPA.CFG.limites("zoom")[1]
var view_zoom := 0.8
var view_zoom_target := 0.8
# tela de seleção
var sel_skill := 0
var sel_phase := "pick"     # pick -> lock (bots escolhendo) -> vs
var sel_t := 0.0
var sel_anim := 0.0


## Tela inicial: so a logo branca no meio da tela, fundo limpo, sem janela/caixa/texto.
## Prova visual (Actions): --prova captura boot, login e loading equipes/FFA e sai.
func _prova_visual() -> void:
	if not OS.get_cmdline_user_args().has("--prova"):
		return
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prova-boot.png")
	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prova-login.png")
	mode = "3v3"
	state = "vs"
	iniciar_versus()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prova-loading.png")
	mode = "ffa"
	iniciar_versus()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prova-loading-ffa.png")
	state = "hub"
	queue_redraw()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prova-menu.png")
	state = "selecao"
	queue_redraw()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prova-selecao.png")
	mode = "ffa"
	my_cls = "daiken"
	state = "play"
	P = [{"x": 0.0, "y": 0.0, "hp": 100.0, "maxhp": 100.0, "cls": "daiken", "nome": "VOCE", "escudo": 40.0}]
	card_open = true
	card_t = 20.0
	rodada = 2
	evento = {"nome": "ULT LIBERADA", "desc": "A ultimate carrega mais rapido nesta rodada.", "cor": Color(0.98, 0.78, 0.25)}
	queue_redraw()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prova-evento.png")
	card_open = false
	for i in 8:
		if P.size() > 0:
			P[0]["x"] = float(P[0].get("x", 0.0)) + 0.6
		queue_redraw()
		await get_tree().create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/prova-daiken-%d.png" % i)
	get_tree().quit()

func _tela_inicial_logo() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.03, 0.06, 1.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var logo := TextureRect.new()
	logo.texture = logo_tex
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.anchor_left = 0.25
	logo.anchor_right = 0.75
	logo.anchor_top = 0.32
	logo.anchor_bottom = 0.68
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(logo)
	get_tree().create_timer(1.6).timeout.connect(camada.queue_free); _prova_visual()

func _ready() -> void:
	STATUS.cfg()
	# guarda este código na memória entre o menu e a partida: sem isto o Godot joga fora e compila
	# tudo de novo a cada troca de cena (era a maior espera do loading)
	# (fica num nó da raiz, que some junto com o jogo; guardado no Engine, o jogo caía ao fechar)
	if not get_tree().root.has_node("CodigoDoJogo"):
		var guarda := Node.new()
		guarda.name = "CodigoDoJogo"
		guarda.set_meta("codigo", get_script())
		get_tree().root.add_child.call_deferred(guarda)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ThemeDB.fallback_font = UI.body_font()   # fonte do jogo todo (troque em interface/ui.gd)
	randomize()
	bal_err = load_balance()
	if bal_err != "":
		push_warning(bal_err)
	sfx = SFX.new()
	sfx.enabled = not headless
	music = MUS.new()
	music.enabled = not headless
	add_child(music)
	add_child(sfx)
	net = NET.new()
	net.name = "Net"
	net.g = self
	add_child(net)
	novo_fx()
	setup_cursors()
	if not render3d:
		# Ascension 3D não usa fundo, chão, céu nem props do 2D. Recarregar
		# isso aqui era parte da travada ao entrar na partida.
		bg_tex = load("res://assets/arena/ilha.png")
		CH.clear(self)
		CH.load_pngs(self)
		load_sky()
		load_props()
	logo_tex = load_png("res://assets/logo/logo.png")
	marca_tex = load_png("res://assets/logo/marca.png")
	var cerr := load_cards()
	if cerr != "":
		push_warning(cerr)
	if not render3d:
		setup_lighting()
	if not render3d:
		var aerr := load_arena()
		if aerr != "":
			push_warning(aerr)
	if not headless:
		setup_transition()
	accounts = ACC.new()
	supabase = SUPA.new(accounts)
	add_child(supabase)
	view_zoom_target = clampf(float(accounts.cf.get_value("meta", "zoom", 0.8)), ZOOM_MIN, ZOOM_MAX)
	arena_pick = str(accounts.cf.get_value("meta", "arena", ""))
	view_zoom = view_zoom_target
	UIPA.load_settings(self)
	narracao = NARRACAO.new()
	add_child(narracao)
	narracao.definir_volume(float(settings.get("narracao", 0.9)))
	narracao.legenda.connect(_legenda_helmy)
	TEL.start(self)
	f_name = ""
	state = "login"
	build_text_inputs()
	montar_tela_login()
	montar_telas()
	# "Entrar automaticamente" marcado e "Lembrar de mim" ainda valendo: entra direto (ESC cancela)
	var auto_conta: String = accounts.auto_login_user()
	if auto_conta != "" and not headless and not Engine.has_meta("arena3d_volta"):
		tela_login.iniciar_auto(auto_conta)
	if Engine.has_meta("arena3d_volta"):
		var volta: Dictionary = Engine.get_meta("arena3d_volta")
		Engine.remove_meta("arena3d_volta")
		if str(volta.get("acc_name", "")) != "":
			if not headless and bool(supabase.config.get("ligado", true)) and not _conta_online_confirmada(str(volta["acc_name"])):
				SESSAO.encerrar()
				tela_login._msg(tela_login.erro_tx("sessao_online_necessaria"), "erro")
				sync_text_inputs()
				return
			f_name = str(volta.get("f_name", ""))
			acc_name = str(volta["acc_name"])
			acc_title = str(volta.get("acc_title", ""))
			acc_guild = str(volta.get("acc_guild", ""))
			favs = volta.get("favs", [])
			is_adm = bool(volta.get("is_adm", false))
			my_cls = str(volta.get("my_cls", my_cls))
			diff = int(volta.get("diff", diff))
			ffa_n = int(volta.get("ffa_n", ffa_n))
			ffa_duplas = bool(volta.get("ffa_duplas", false))
			mode = str(volta.get("mode", "ffa"))
			modo3d = true
			PRG.load_all()
			go_hub()
			sync_text_inputs()
			# resultado da partida 3D: títulos novos, nível, missões e ouro aparecem no hub
			var res: Dictionary = volta.get("hub_resultado", {})
			if not res.is_empty():
				res_text = str(res.get("res_text", res_text))
				unlocks = res.get("unlocks", [])
				unlock_t = float(res.get("unlock_t", 0.0))
				lvl_up = int(res.get("lvl_up", 0))
				lvl_up_t = float(res.get("lvl_up_t", 0.0))
				hub_msg = str(res.get("hub_msg", ""))
				hub_msg_t = float(res.get("hub_msg_t", 0.0))
				last_rec = res.get("last_rec", {})
				UIH.OURO.aberto = last_rec.has("ouro_det")
			# Ascensão em rede: volta direto para a sala, com a mesma conexão
			var rede: Dictionary = volta.get("rede", {})
			if not rede.is_empty() and multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
				hub_tab = "jogar"
				net.restaurar(rede)
				lan_open = true
				if net.role == "host":
					net.send_lobby()
				else:
					net.c_hello.rpc_id(1, net.my_info())
			if volta.has("resultado"):
				boletim.final = volta.resultado
				pos_ui.abrir(self, volta.eu)


# ---------------------------------------------------------------- hub e perfil
func refresh_profile() -> void:
	if accounts == null or acc_name == "":
		return
	accounts.ensure_daily(acc_name)
	prof = accounts.get_profile(acc_name)
	hist = accounts.get_history(acc_name)
	TEL.profile(self)


# sair da partida pelo menu do ESC (conta como abandono, menos na sala de treino)
func leave_match() -> void:
	adm_obs_resetar()
	adm_open = false
	pause_open = false
	close_chat()
	if net.is_client_match():
		net.in_match = false
		finish_match(false, true)
		net.leave()
		net.say_status("Você saiu da partida em rede.")
		UIS.reset(self)
		go_hub()
		return
	if mode != "treino":
		finish_match(false, true)
	else:
		mode = "1x1"
	if test_map != "":
		UIE.open(self, test_map)
		return
	UIS.reset(self)
	go_hub()


func go_hub() -> void:
	state = "hub"
	arena_opts = []   # relê a lista (o editor pode ter criado mapas novos)
	hub_anim = 0.0
	close_chat_if_open()
	refresh_profile()
	UIH.ao_entrar(self)


func close_chat_if_open() -> void:
	if chat_open and le_chat != null:
		close_chat()


# ---------------------------------------------------------------- narração do Helmy
func narracao_anunciar(evento: String) -> void:
	if narracao != null and not headless:
		narracao.anunciar(evento)


func _legenda_helmy(texto: String, segundos: float) -> void:
	legenda_helmy = texto
	legenda_helmy_ate = Time.get_ticks_msec() + int(segundos * 1000.0)


func _helmy_reset_round() -> void:
	helmy_primeira_round = false
	helmy_ultimos10 = false


# liderança só anuncia quando muda, nada de repetir a cada rodada
func _helmy_lideranca() -> void:
	if P.is_empty():
		return
	var lider := 0
	if mode == "ffa":
		lider = 1 if ffa_rank(P[0]) == 1 else -1
	elif score[0] != score[1]:
		lider = 1 if score[0] > score[1] else -1
	if lider != 0 and lider != helmy_lider:
		narracao_anunciar("time_frente" if lider > 0 else "time_atras")
	helmy_lider = lider


func mostrar_resultado(eu := 0) -> void:
	if headless or boletim.final.is_empty():
		UIS.reset(self)
		go_hub()
	elif tela_fim != null:
		# fim de partida (VITÓRIA / DERROTA / EMPATE) primeiro; CONTINUAR abre as estatísticas
		fim_eu = eu
		state = "fim"
		pause_open = false
		card_open = false
		close_chat_if_open()
		tela_fim.abrir(boletim.final, eu)
		sync_telas()
	else:
		pos_ui.abrir(self, eu)


## Botão CONTINUAR da tela de fim de partida: vai para as estatísticas que já existiam.
func fim_continuar() -> void:
	if state != "fim":
		return
	sfx.play("click")
	pos_ui.abrir(self, fim_eu)
	sync_telas()


# grava a partida no perfil (histórico, XP, K/D/A) e mostra o resultado na hub
func finish_match(win: bool, left: bool = false) -> void:
	if P.is_empty():
		return
	if id_partida != "" and id_partida == _partida_fechada:
		return   # fim duplicado (rede, reconexão): a partida já foi gravada e paga
	_partida_fechada = id_partida
	if not headless and mode != "treino":
		sfx.play("fim_partida", -2.0)
		if not left:
			narracao_anunciar("vitoria" if win else "derrota")
		if music != null:
			music.play_jingle("vitoria" if win else "derrota")
	if not left and mode != "treino" and net.role != "client" and boletim.ativo:
		boletim.fechar(self)
		TEL.balance(self, tel_balance.montar(boletim.final.lista, {"modo": mode, "mapa": str(map_name), "duracao_s": boletim.final.tempo, "bots": P.map(func(f): return f.bot)}))
	if net.role == "host" and net.in_match:
		net.host_finish(left)
	var me: Fighter = P[0]
	var rec := {"mode": mode, "3d": modo3d, "vs": match_vs, "diff": diff, "hero": me.cls, "win": win, "left": left,
		"allies": P.filter(func(o): return o.team == me.team and o != me).map(func(o): return o.cls),
		"foes": P.filter(func(o): return o.team != me.team).map(func(o): return o.cls),
		"score": ("%dº/%d" % [ffa_rank(me), ffa_times()]) if mode == "ffa" else placar_pontos_texto(),
		"k": me.kills, "d": me.deaths, "a": me.assists, "dmg": int(me.dmg_done), "dur": int(gtime - match_t0), "combo": best_combo,
		"rank": ffa_rank(me) if mode == "ffa" else ((1 if win else 2) if mode == "runas" else 0), "id_partida": id_partida}
	if not left and not boletim.final.is_empty():
		var fim: Dictionary = boletim.final
		var r: Dictionary = fim.lista[net.my_idx if net.role == "client" else 0]
		rec.merge({"k":r.k, "d":r.d, "a":r.a, "dmg":r.dano, "dur":int(fim.tempo)}, true)
		if mode == "ffa":
			rec.score = "%dº/%d" % [r.lugar, ffa_times()]
			rec.rank = int(r.lugar)
	if not ouro_val.is_empty():
		# convidado em rede: ouro pelos números do anfitrião, não pelos do próprio PC
		for key in ["k", "a", "dmg", "rank", "dur", "win"]:
			if ouro_val.has(key):
				rec[key] = ouro_val[key]
	TEL.match_end(self, rec)
	var st: Dictionary = mstats.duplicate()
	if win and not left and me.hp > 0.0 and me.hp < me.maxhp * PRG.LOW_HP:
		st["por_um_fio"] = 1
	if win and mode == "1x1" and round_log.size() > 0 and round_log[0] == 1:
		st["viradas"] = 1
	if mode == "ffa" and not left:
		var rk := ffa_rank(me) if boletim.final.is_empty() else int(boletim.final.lista[net.my_idx if net.role == "client" else 0].lugar)
		if rk == 1:
			st["ffa_vitorias"] = 1
			if me.deaths == 0:
				st["ffa_imortal"] = 1
			if was_last:
				st["ffa_fenix"] = 1
		if rk <= 3:
			st["ffa_top3"] = 1
		if int(st.get("cartas_lendarias", 0)) >= 3:
			st["build_divina"] = 1
		if me.kills >= 20:
			st["ffa_20_abates"] = 1
	if mode == "runas":
		st["runas"] = me.runas_capturadas
		if win and not left and me.deaths == 0:
			st["runas_sem_morrer"] = 1
	if render3d and modo3d and not left:
		# ASCENSÃO 3D: conquistas próprias do modo (as de ffa/abates/cartas já contam acima)
		st["ascensao_partidas"] = 1
		if mode == "ffa" and ffa_rank(me) == 1:
			st["ascensao_vitorias"] = 1
	rec["st"] = st
	last_rec = rec
	if headless or acc_name == "" or mode == "treino":
		return
	if adm_used:
		hub_msg = "Partida com painel ADM não conta no perfil"
		hub_msg_t = 3.0
		return
	var before: int = accounts.level_of(int(accounts.get_profile(acc_name)["xp"]))[0]
	rec["xp"] = accounts.record_match(acc_name, rec)
	if rec.has("ouro_det"):
		UIH.OURO.aberto = true   # hub abre com o detalhe do ouro (Caos e Ascensão)
	var after: int = accounts.level_of(int(accounts.get_profile(acc_name)["xp"]))[0]
	if supabase != null and supabase.configurado():
		supabase.salvar_progresso(accounts.get_profile(acc_name), accounts.get_title(acc_name))
	if after > before:
		lvl_up = after
		lvl_up_t = 3.0
		sfx.play("nivel_sobe")
		sfx.play("xp_sobe", -6.0)
	for t in rec.get("novos", []):
		unlocks.append("Novo título: " + str(t))
	for mo in rec.get("missoes_ok", []):
		unlocks.append("Missão do dia: %s  +%d XP" % [str(mo["desc"]).replace("{heroi}", str(BAL.get(mo.get("heroi", ""), {}).get("heroi", ""))), int(mo["xp"])])
	if int(rec.get("ouro", 0)) > 0:
		hub_msg = "+%d XP  ·  +%d de Prata" % [int(rec["xp"]), int(rec["ouro"])]
		if not rec.get("drops", {}).is_empty():
			hub_msg += "  ·  " + UIH.UICITY.MERC.drops_text(rec["drops"])
		hub_msg_t = 5.0
	if not rec.get("missoes_ok", []).is_empty():
		sfx.play("missao_ok", -2.0)
	if rec.has("maestria_up"):
		sfx.play("maestria_sobe_" + me.cls, -2.0)
	if rec.get("missoes_todas", false):
		unlocks.append("Todas as missões de hoje!  +%d XP" % int(PRG.missions_data().get("bonus_todas", 100)))
	if rec.has("maestria_up"):
		unlocks.append("Maestria de %s: %s" % [BAL.get(me.cls, {}).get("heroi", me.cls), rec["maestria_up"]])
	if not unlocks.is_empty():
		unlock_t = 3.5 if lvl_up_t <= 0.0 else 6.5


# ---------------------------------------------------------------- Dojo
# Arena limpa de treinar: sem partida, sem zona, sem buff de mapa e sem bots.
# Textos, alvos e teclas em data/dojo.json para Christopher trocar sem código.
func dojo_cfg() -> Dictionary:
	if _dojo_cfg.is_empty() and FileAccess.file_exists("res://data/dojo.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dojo.json"))
		if d is Dictionary:
			_dojo_cfg = d
	return _dojo_cfg


# bordas baixas do tatame em pixels da simulação (24 px = 1 m), dos números do
# bloco mapa em data/dojo.json: a colisão é o mesmo retângulo que o mapa desenha
func _dojo_bordas() -> Array:
	var m: Dictionary = dojo_cfg().get("mapa", {})
	var tl := float(m.get("tatame_largura_m", 32.0)) * 24.0
	var tp := float(m.get("tatame_profundidade_m", 20.0)) * 24.0
	var esp := float(m.get("borda_espessura_m", 0.45)) * 24.0
	var x := tl * 0.5 + esp * 0.5
	var z := tp * 0.5 + esp * 0.5
	var out: Array = []
	for b in [[0.0, -z, tl + esp * 2.0, esp], [0.0, z, tl + esp * 2.0, esp],
			[-x, 0.0, esp, tp], [x, 0.0, esp, tp]]:
		out.append(Rect2(CENTER + Vector2(float(b[0]), float(b[1]))
			- Vector2(float(b[2]), float(b[3])) * 0.5,
			Vector2(float(b[2]), float(b[3]))))
	# base do terminal do simulador, a mesma de arena3d/mapa_dojo.gd (_terminal_solido)
	var S := DOJO.bloco(self, "simulador")
	if not S.is_empty():
		var lado := Vector2.ONE * float(S.get("terminal_lado_px", 26.0))
		out.append(Rect2(DOJO.ponto(self, S) - lado * 0.5, lado))
	return out


# Começo do treino: recargas, cargas, ult, poção e vida cheias.
func dojo_reset_skills() -> void:
	if P.is_empty():
		return
	var m: Fighter = P[0]
	for k in ["b", "q", "e", "s", "r", "p", "f"]:
		m.cd[k] = 0.0
		m.cd_prev[k] = 0.0
	m.chg.clear()
	m.chg_t.clear()
	m.ult = 100.0
	m.ult_ready = true
	m.hp = m.maxhp
	m.ghost_hp = m.hp
	m.dash = 0.0
	m.lock = 0.0
	m.stun = 0.0
	m.root = 0.0
	m.frz = 0.0
	m.aim = ""
	m.pq = false
	m.pe = false
	m.pr = false
	m.ps = false
	m.pf = false
	in_buf.clear()


# ---------------------------------------------------------------- sala de treino
# Você contra bonecos que não revidam. 1-4 troca de herói ali mesmo; o boneco mostra dano, DPS e maior golpe.
func start_training() -> void:
	P = [make_team_fighter(my_cls, 0, 0)]
	P[0].pname = acc_name
	P[0].guild_tag = acc_guild
	P[0].title = acc_title
	P[0].icone = str(COL.visual(prof).get("icone", "")) if prof is Dictionary else ""
	P[0].emote_eq = str(COL.visual(prof).get("emote", "")) if prof is Dictionary else ""
	P[0].moldura_eq = str(COL.visual(prof).get("moldura", "")) if prof is Dictionary else ""
	P[0].adorno_eq = str(COL.visual(prof).get("adorno", "")) if prof is Dictionary else ""
	var inicio := DOJO.ponto(self, DOJO.bloco(self, "inicio"))
	P[0].x = inicio.x
	P[0].y = inicio.y
	# mapa do Dojo (arena3d/mapa_dojo.gd): só as bordas baixas colidem, lidas de
	# data/dojo.json; nada de partida vaza para o treino
	obstacles = _dojo_bordas()
	obstacles_tiro.clear()
	obs_draw.clear()
	buffs.clear()
	bau = {}
	meteoros = []
	evento = {}
	ev_mods = {}
	crown = null
	card_open = false
	snap_cam()
	novo_fx()
	DOJO.montar(self)   # dummies e herói do simulador
	proj.clear()
	proj_visual.limpar()
	areas.clear()
	walls.clear()
	traps.clear()
	pegadas.clear()
	txt.clear()
	cura_soma.clear()
	combo_n = 0
	combo_left = 0.0
	tr_nocd = false
	state = "play"
	dojo_reset_skills()
	fx.banner(str(dojo_cfg().get("titulo", "DOJO")), Color(0.94, 0.7, 0.29), 40, 1.2, 200.0)
	narracao_anunciar("dojo")


func go_training() -> void:
	modo3d = true
	mode = "treino"
	match_vs = "treino"
	begin()   # em 3D troca para jogo_base e o begin de lá abre o Dojo; sem partida
	sfx.play("fight")


func add_dummy(at: Vector2, nome: String = "Boneco", time: int = 1) -> void:
	var d := make_fighter("war", at.x, false)
	d.dummy = true
	d.team = time
	d.y = at.y
	d.maxhp = 1000.0
	d.hp = d.maxhp
	d.ghost_hp = d.hp
	d.pname = nome
	d.title = ""
	d.f = PI
	d.dhome = at
	for r in obstacles:
		push_out(d, r, 14.0)
	P.append(d)


func remove_dummies() -> void:
	P = P.filter(func(o): return not o.dummy)


func dummy_ai(m: Fighter) -> void:
	if DOJO.lutando(self, m):
		run_ai(m, P[0], DT)   # herói do simulador joga com o cérebro dos bots
		return
	m.fire = false
	m.ax = P[0].x
	m.ay = P[0].y
	var vel := float(dojo_cfg().get("velocidade_bonecos", 1.0))
	if dojo_inimigo_modo == "atacando" and m.team != P[0].team:
		var d := Vector2(P[0].x - m.x, P[0].y - m.y)
		if d.length() > 150.0:
			m.mx = clampf(d.x / 60.0, -1.0, 1.0) * vel
			m.my = clampf(d.y / 60.0, -1.0, 1.0) * vel
		else:
			m.mx = 0.0
			m.my = 0.0
			m.fire = true
	elif dojo_inimigo_modo == "andando":
		var t := gtime * 0.8 + m.dhome.x * 0.01
		var want := m.dhome + Vector2(sin(t) * 120.0, cos(t * 0.7) * 50.0)
		var d := want - Vector2(m.x, m.y)
		m.mx = clampf(d.x / 40.0, -1.0, 1.0) * vel
		m.my = clampf(d.y / 40.0, -1.0, 1.0) * vel
	else:
		m.mx = 0.0
		m.my = 0.0
		if bool(dojo_cfg().get("dummies", {}).get("travar_orientacao", true)) or not m.dojo_sim:   # dummy de raia olha reto para o da frente
			m.ax = m.x + cos(DOJO.frente(self, m)) * 200.0
			m.ay = m.y
		# empurrado para longe: volta para o lugar dele quando param de bater
		var casa := m.dhome - Vector2(m.x, m.y)
		if casa.length() > 8.0 and gtime - m.dlast_t > 1.5:
			m.mx = clampf(casa.x / 40.0, -1.0, 1.0)
			m.my = clampf(casa.y / 40.0, -1.0, 1.0)


func dummy_dps(m: Fighter) -> float:
	var tot := 0.0
	for h in m.dhits:
		tot += float(h[1])
	if m.dhits.is_empty():
		return 0.0
	var span := clampf(gtime - float(m.dhits[0][0]), 1.0, 5.0)
	return tot / span


func training_step() -> void:
	for m in P:
		if not m.dummy:
			continue
		m.dhits = m.dhits.filter(func(h): return gtime - float(h[0]) <= 5.0)
		# um tempo sem apanhar (data/dojo.json, medidor.recupera_s), o boneco se cura
		# o aliado não: ele fica ferido de propósito (DOJO._ferir_aliados)
		if not DOJO.aliado(self, m) and gtime - m.dlast_t > DOJO.recupera_s(self) and m.hp < m.maxhp:
			m.hp = m.maxhp
			m.ghost_hp = m.hp
	if tr_god or P[0].hp <= 0.0:
		P[0].hp = P[0].maxhp
		P[0].ghost_hp = P[0].hp
	if dojo_ult_cheia:
		P[0].ult = 100.0
		P[0].ult_ready = true
	DOJO.passo(self)


func swap_hero(c: String) -> void:
	if not CLS.has(c) or P.is_empty():
		return
	var old: Fighter = P[0]
	var nf := make_team_fighter(c, 0, 0)
	nf.x = old.x
	nf.y = old.y
	nf.pname = old.pname
	nf.title = old.title
	nf.ult = old.ult
	P[0] = nf
	my_cls = c
	proj = proj.filter(func(p): return p["o"] != old)
	areas = areas.filter(func(a): return a["o"] != old)
	fx.burst(nf.x, nf.y - 20.0, UI.CLS_COL.get(c, Color.WHITE), 20, 220.0, 0.5, 3.0)
	sfx.play("select")
	sfx.play("apresenta_" + c, -4.0)
	sfx.play_voice(c, "select", -4.0)
	ft(nf, str(BAL.get(c, {}).get("heroi", c)).to_upper(), UI.CLS_COL.get(c, Color.WHITE), 22, 1.0)


# Dojo: H abre a escolha de herói; o resto fica na aba do ESC (interface/ui_config.gd, linhas dojo_*)
func training_key(code) -> bool:
	if code == KEY_H:
		UIP.open(self)
		return true
	return false


## Muda uma opção do Dojo. "heroi" abre a escolha de herói; as outras recebem o valor novo.
func dojo_acao(id: String, valor: Variant = null) -> void:
	match id:
		"heroi": UIP.open(self)
		"simulador": UIP.open(self, "simulador")
		"ult":
			dojo_ult_cheia = valor   # ligada, o passo do treino mantém a ult cheia
			if valor and not P.is_empty():
				P[0].ult = 100.0
				P[0].ult_ready = true
		"cd": tr_nocd = valor
		"vida": tr_god = valor
		"inimigo": dojo_inimigo_modo = valor
		"agressividade", "limiar_recuo", "valor_buff": dojo_bot[id] = float(valor)
	queue_redraw()


func draw_dummy(m: Fighter) -> void:
	var foot := m.y + 16.0
	var lc := light_at(m.x, m.y)
	var hit := clampf((m.flash) / 0.12, 0.0, 1.0)
	var wob := sin(gtime * 30.0) * 4.0 * hit
	if island_mat != null and shadow_vp == null:
		# sombra projetada simples (poste + corpo)
		var xf := Transform2D(Vector2(1, 0), SUN_SHADOW, Vector2(m.x, foot - 2.0))
		draw_set_transform_matrix(xf)
		draw_rect(Rect2(-4, -70, 8, 70), Color(0.05, 0.04, 0.12, 0.3))
		draw_circle(Vector2(0, -52), 15.0, Color(0.05, 0.04, 0.12, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if shadow_vp == null:
		draw_set_transform(Vector2(m.x, foot - 4.0), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 18.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(m.x, foot), wob * 0.02, Vector2.ONE)
	var wood := Color(0.45 * lc.r, 0.3 * lc.g, 0.18 * lc.b)
	var straw := Color(0.86 * lc.r, 0.72 * lc.g, 0.4 * lc.b)
	var straw_d := Color(0.66 * lc.r, 0.52 * lc.g, 0.28 * lc.b)
	if m.flash > 0.0:
		straw = Color(1.6, 1.5, 1.3)
	draw_rect(Rect2(-4, -74, 8, 74), wood)
	draw_rect(Rect2(-24, -58, 48, 7), wood)
	draw_circle(Vector2(0, -44), 17.0, straw_d)
	draw_circle(Vector2(0, -46), 15.0, straw)
	draw_circle(Vector2(0, -74), 11.0, straw)
	draw_arc(Vector2(0, -46), 10.0, 0.0, TAU, 20, Color(0.8, 0.2, 0.2), 2.5)
	draw_circle(Vector2(0, -46), 4.0, Color(0.8, 0.2, 0.2))
	draw_line(Vector2(-5, -77), Vector2(-2, -74), Color(0.2, 0.15, 0.1), 2.0)
	draw_line(Vector2(5, -77), Vector2(2, -74), Color(0.2, 0.15, 0.1), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



# ---------------------------------------------------------------- observador ADM
# Zoom destravado e modo fantasma do painel ADM: só observador, sem
# personagem nenhum. Números em data/adm.json, bloco observador. Só conta
# ADM, só fora de rede, e partida com painel ADM não conta no perfil.
func adm_obs_cfg() -> Dictionary:
	if _adm_obs_cfg.is_empty() and FileAccess.file_exists("res://data/adm.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/adm.json"))
		if d is Dictionary and d.get("observador") is Dictionary:
			_adm_obs_cfg = d["observador"]
	return _adm_obs_cfg


func adm_obs_num(chave: String, reserva: float) -> float:
	return float(adm_obs_cfg().get(chave, reserva))


# mesma trava do F1: conta ADM, dentro da partida ou do Dojo, nunca em rede
func adm_pode_observador() -> bool:
	return is_adm and state in ["play", "over"] and (net == null or not net.playing()) and not P.is_empty()


func adm_zoom_limites() -> Vector2:
	if adm_zoom_livre or adm_fantasma:
		return Vector2(adm_obs_num("zoom_min", 0.12), adm_obs_num("zoom_max", 6.0))
	return Vector2(ZOOM_MIN, ZOOM_MAX)


# rodinha do mouse: dir 1 aproxima, dir -1 afasta. Devolve o zoom alvo.
func adm_aplicar_roda_zoom(dir: int) -> float:
	var passo := 1.12 if (adm_zoom_livre or adm_fantasma) else 1.1
	var lim := adm_zoom_limites()
	view_zoom_target = clampf(view_zoom_target * (passo if dir > 0 else 1.0 / passo), lim.x, lim.y)
	if not adm_zoom_livre and not adm_fantasma:
		save_zoom()   # zoom destravado é inspeção, não vira preferência salva
	return view_zoom_target


func adm_zoom_pct() -> int:
	return int(round(view_zoom_target / 0.8 * 100.0))


func adm_definir_zoom_livre(ligar: bool) -> bool:
	if ligar and not adm_pode_observador():
		return false
	if not ligar and not adm_zoom_livre and not adm_fantasma:
		return false
	adm_zoom_livre = ligar
	adm_used = true
	if not ligar and not adm_fantasma:
		# desligou, volta o limite normal e a câmera não fica presa fora da faixa
		view_zoom_target = clampf(view_zoom_target, ZOOM_MIN, ZOOM_MAX)
		adm_obs_inclinacao = adm_obs_num("inclinacao_padrao_graus", 60.0)
		adm_obs_giro_graus = 0.0
		save_zoom()
	adm_note("Zoom destravado: rodinha aproxima e afasta sem limite de partida" if ligar else "Zoom normal de partida")
	queue_redraw()
	return true


func _adm_limpar_input_heroi() -> void:
	if P.is_empty():
		return
	var m: Fighter = P[0]
	m.mx = 0.0
	m.my = 0.0
	m.sx = 0.0
	m.sy = 0.0
	m.kx = 0.0
	m.ky = 0.0
	m.fire = false
	m.eh = false
	m.aim = ""
	m.pq = false
	m.pe = false
	m.pr = false
	m.ps = false
	m.pf = false
	in_buf.clear()


func adm_entrar_fantasma() -> bool:
	if adm_fantasma:
		return true
	if not adm_pode_observador() or card_open or pick_open or pause_open:
		return false
	adm_zoom_antes = clampf(view_zoom_target, ZOOM_MIN, ZOOM_MAX)
	adm_obs_pos = Vector2(P[0].x, P[0].y)
	adm_obs_altura_m = 0.0
	adm_fantasma = true
	adm_zoom_livre = true   # voando, a rodinha também destrava
	adm_used = true
	adm_open = false   # painel recolhe para voar sem caixa tampando a tela, F1 volta
	adm_cancel_edit()
	_adm_limpar_input_heroi()
	queue_redraw()
	return true


func adm_sair_fantasma() -> bool:
	if not adm_fantasma:
		return false
	adm_fantasma = false
	adm_zoom_livre = false
	adm_obs_altura_m = 0.0
	adm_obs_giro_graus = 0.0
	adm_obs_inclinacao = adm_obs_num("inclinacao_padrao_graus", 60.0)
	adm_obs_arrastando = false
	view_zoom_target = clampf(adm_zoom_antes, ZOOM_MIN, ZOOM_MAX)
	_adm_limpar_input_heroi()
	adm_note("Voltou ao herói, câmera e zoom normais")
	queue_redraw()
	return true


# botão Voltar ao herói ou Resetar câmera do painel
func adm_resetar_camera() -> void:
	if adm_fantasma:
		adm_sair_fantasma()
		return
	adm_zoom_livre = false
	adm_obs_giro_graus = 0.0
	adm_obs_inclinacao = adm_obs_num("inclinacao_padrao_graus", 60.0)
	view_zoom_target = 0.8
	save_zoom()
	adm_used = true
	adm_note("Câmera resetada para o padrão de partida")
	queue_redraw()


# sair da partida, do Dojo ou começar outra: observador nunca vaza para a próxima tela
func adm_obs_resetar() -> void:
	adm_fantasma = false
	adm_zoom_livre = false
	adm_obs_altura_m = 0.0
	adm_obs_giro_graus = 0.0
	adm_obs_inclinacao = adm_obs_num("inclinacao_padrao_graus", 60.0)
	adm_obs_arrastando = false
	adm_obs_slider_ativo = ""
	view_zoom_target = clampf(view_zoom_target, ZOOM_MIN, ZOOM_MAX)


# voo do observador: eixo é o WASD da tela, subir é Espaço positivo e Ctrl
# negativo. Separado do Input para o teste mover a câmera sem teclado.
func adm_obs_mover(dt: float, eixo: Vector2, subir: float, acelerar: bool) -> void:
	if not adm_fantasma or dt <= 0.0:
		return
	var vel := adm_obs_num("velocidade_m_s", 14.0) * 24.0 * adm_obs_vel_pct / 100.0
	if acelerar:
		vel *= adm_obs_num("multiplicador_shift", 3.0)
	# WASD acompanha o giro da câmera: W voa para onde a câmera olha
	var giro := deg_to_rad(adm_obs_giro_graus)
	var frente := Vector2(-sin(giro), -cos(giro))
	var direita := Vector2(cos(giro), -sin(giro))
	var dir := direita * eixo.x + frente * -eixo.y
	if dir.length() > 1.0:
		dir = dir.normalized()
	adm_obs_pos += dir * vel * dt
	var margem := adm_obs_num("margem_mapa_m", 18.0) * 24.0
	adm_obs_pos.x = clampf(adm_obs_pos.x, CENTER.x - RAD.x - margem, CENTER.x + RAD.x + margem)
	adm_obs_pos.y = clampf(adm_obs_pos.y, CENTER.y - RAD.y - margem, CENTER.y + RAD.y + margem)
	adm_obs_altura_m = clampf(adm_obs_altura_m + subir * vel / 24.0 * dt,
		adm_obs_num("altura_min_m", 0.0), adm_obs_num("altura_max_m", 30.0))


func adm_obs_passo(dt: float) -> void:
	if not adm_fantasma or pause_open or chat_open or adm_open or card_open or pick_open:
		return
	var eixo := Vector2(Input.get_axis(CTRL.A("esq"), CTRL.A("dir")),
		Input.get_axis(CTRL.A("cima"), CTRL.A("baixo")))
	var subir := (1.0 if Input.is_key_pressed(KEY_SPACE) else 0.0) \
		- (1.0 if Input.is_key_pressed(KEY_CTRL) else 0.0)
	adm_obs_mover(dt, eixo, subir, Input.is_key_pressed(KEY_SHIFT))


# cliques da seção de câmera do painel ADM (interface/ui_adm.gd chama aqui)
func adm_obs_acao(id: String) -> bool:
	match id:
		"zoom_livre":
			return adm_definir_zoom_livre(not adm_zoom_livre)
		"fantasma":
			return adm_sair_fantasma() if adm_fantasma else adm_entrar_fantasma()
		"obs_sem_fog":
			if not adm_pode_observador():
				return false
			adm_obs_sem_fog = not adm_obs_sem_fog
			adm_used = true
		"obs_hud":
			if not adm_pode_observador():
				return false
			adm_obs_esconder_hud = not adm_obs_esconder_hud
			adm_used = true
		"voltar_heroi":
			if not adm_pode_observador():
				return false
			adm_resetar_camera()
		_:
			return false
	queue_redraw()
	return true


# ---------------------------------------------------------------- painel ADM
func adm_action(id: String) -> void:
	adm_used = true
	match id:
		"reset_cd":
			for m in P:
				for k in m.cd:
					m.cd[k] = 0.0
			adm_note("Recargas zeradas")
		"heal":
			for m in P:
				if m.hp > 0.0:
					m.hp = m.maxhp
			adm_note("Todos curados")
		"dummy":
			var c := clamp_point(Vector2(P[0].x + cos(P[0].f) * 120.0, P[0].y + sin(P[0].f) * 60.0))
			add_dummy(c)
			adm_note("Boneco criado (perto de você)")
		"clear_dummy":
			remove_dummies()
			adm_note("Bonecos removidos")
		"kill":
			for m in P:
				if m.team != P[0].team and m.hp > 0.0 and not m.dummy:
					dmg(m, m.hp + 1.0, P[0], {"src": "adm"})
			adm_note("Inimigos derrotados")
		"reload":
			reload_balance()
			adm_note("JSON recarregado")


# clique no número do painel ADM: abre a caixa de texto em cima dele
func adm_begin_edit(field: String, r: Rect2) -> void:
	adm_edit = field
	if P.size() > 0:
		P[0].aim = ""
	var v := UIA.get_field(self, field)
	le_adm.text = ("%d" % int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.001))
	le_adm.position = r.position - Vector2(6, 3)
	le_adm.size = Vector2(r.size.x + 12, r.size.y + 6)
	le_adm.visible = true
	le_adm.grab_focus()
	le_adm.select_all()


func adm_cancel_edit() -> void:
	adm_edit = ""
	if le_adm != null:
		le_adm.visible = false


func _on_adm_submit(t: String) -> void:
	var f := adm_edit
	var txt_v := t.strip_edges().replace(",", ".")
	adm_cancel_edit()
	le_adm.release_focus()
	if f == "":
		return
	if not txt_v.is_valid_float():
		adm_note("Número inválido: " + t)
		sfx.play("block", -6.0)
		return
	var v := float(txt_v)
	if v < 0.0 and f != "aceleracao":
		adm_note("Não pode ser negativo")
		sfx.play("block", -6.0)
		return
	if f == "cargas":
		v = clampf(roundf(v), 1.0, 9.0)
	elif UIA.is_int_field(f):
		v = roundf(v)
	UIA.set_field(self, f, v)
	apply_balance()
	adm_used = true
	adm_note("%s = %s (lembre de salvar)" % [f.replace("tiro/", "tiro · "), txt_v])
	sfx.play("click")


func adm_note(t: String) -> void:
	adm_msg = t
	adm_msg_t = 2.5


func adm_save_balance() -> void:
	var f := FileAccess.open(DATA_PATH, FileAccess.WRITE)
	if f == null:
		adm_note("Não consegui salvar o balance.json")
		return
	f.store_string(JSON.stringify(BAL, "  ", false))
	f.close()
	adm_note("Salvo em data/balance.json")
	sfx.play("ultready", -6.0)


# ---------------------------------------------------------------- balanceamento por arquivo
# Lê data/balance.json. Devolve "" se deu certo ou a mensagem de erro (o jogo continua com os valores antigos).
func load_balance() -> String:
	if not FileAccess.file_exists(DATA_PATH):
		return "Arquivo %s não encontrado" % DATA_PATH
	var txt_data := FileAccess.get_file_as_string(DATA_PATH)
	var js := JSON.new()
	if js.parse(txt_data) != OK:
		return "Erro no balance.json, linha %d: %s" % [js.get_error_line(), js.get_error_message()]
	if not (js.data is Dictionary):
		return "balance.json precisa ser um objeto { ... }"
	BAL = js.data
	apply_balance()
	return ""


# monta a tabela dos heróis a partir de BAL (também usado pelo painel ADM ao mexer nos números)
func apply_balance() -> void:
	# o 3x3 virou "por rodadas": as chaves antigas não fazem mais nada, então saem do painel ADM
	# e as que valem aparecem lá (são gravadas no balance.json ao salvar)
	if BAL.has("geral") and BAL["geral"] is Dictionary:
		var G: Dictionary = BAL["geral"]
		G.erase("abates_para_vencer_3x3")
		G.erase("tempo_partida_3x3")
		if not G.has("rounds_para_vencer_3x3"):
			G["rounds_para_vencer_3x3"] = 3.0
		if not G.has("segundos_entre_rounds_3x3"):
			G["segundos_entre_rounds_3x3"] = 3.5
	var order: Array = []
	for c in BAL.keys():
		if c == "geral" or c.begins_with("_") or not SK.has(c):
			continue
		if not c in HEROIS.EM_TESTE:
			order.append(c)
		var d: Dictionary = BAL[c]
		var sks: Dictionary = d.get("skills", {})
		var names: Array = []
		for k in ["b", "q", "e", "r", "s"]:
			names.append(sks.get(k, {}).get("nome", k.to_upper()))
		CLS[c] = {"name": str(d.get("heroi", c)), "classe": str(d.get("nome", c)), "titulo": str(d.get("titulo", HEROIS.DADOS.get(c, {}).get("titulo", ""))), "hp": float(d.get("vida", 100)),
			"spd": float(d.get("velocidade", 170)), "q": float(sks.get("q", {}).get("recarga", 5.0)),
			"e": float(sks.get("e", {}).get("recarga", 6.0)), "s": float(sks.get("s", {}).get("recarga", 3.5)), "keys": names}
	if not order.is_empty():
		# fonte única da ordem nas telas: alfabética pelo nome visível do balance,
		# não pela ordem das chaves do arquivo. Filtro de classe só recorta esta lista.
		order.sort_custom(func(a, b): return str(BAL[a].get("heroi", a)).to_lower() < str(BAL[b].get("heroi", b)).to_lower())
		ORDER = order


## Heróis em teste aparecem na escolha? Só com conta de administrador e fora de sala online.
func testa_herois() -> bool:
	return is_adm and (net == null or net.role == "") and not state in ["login", "hub"]


# ---------------------------------------------------------------- cartas (todos contra todos)
func load_cards() -> String:
	return CARTAS.carregar(self, CARDS_PATH)


func ccfg(k: String, def: float) -> float:
	return float(CARD_CFG.get(k, def))


# rerolls do draft: cada jogador pode sortear as cartas de novo este tanto de
# vezes POR ROUND (data/cartas.json, config.rerolls_por_round; a chave antiga
# rolar_de_novo ainda vale se a nova não existir). Renova no começo da rodada.
func rerolls_por_round() -> int:
	return maxi(0, int(ccfg("rerolls_por_round", ccfg("rolar_de_novo", 2.0))))


func reiniciar_rerolls_do_round() -> void:
	card_rolls_max = rerolls_por_round()
	card_rolls = card_rolls_max


# ---------------------------------------------------------------- meta de pontos
# Eliminação, rodada vencido e objetivo somam para o time. Quem atingir a meta
# entra em MATCHPOINT e só vence ganhando uma rodada que comece depois disso;
# no limite de rodadas, mais pontos vence e igual empata.
# Só a simulação local/anfitriã soma: o convidado recebe o placar no snapshot.
func pcfg(k: String, def: int) -> int:
	return PONTOS.valor(k, def)


func definir_meta_pontos(bruta) -> void:
	meta_pontos_partida = PONTOS.meta_limpa(bruta)


func somar_pontos_time(time: int, quantos: int, motivo := "") -> void:
	if mode in ["treino", "runas"] or pontos_encerrada or quantos <= 0 or time < 0:
		return
	if net.is_client_match():
		return
	var r: Dictionary = PONTOS.somar(pontos_time, time, quantos, meta_pontos_partida)
	pontos_time = r["pontos"]
	# Popup acima das skills e SO do seu time: ponto de kill alheia (outro
	# time no FFA, rival no 3x3) lia como se fosse seu. Rival le no placar
	# e nos avisos de matchpoint (passo_matchpoint).
	if motivo != "" and not P.is_empty() and fx != null and time == P[0].team:
		fx.pontos("+%d %s" % [quantos, motivo], Color(1, 0.85, 0.3))   # acima das skills, nao no meio da tela


# times que já bateram a meta pelo placar (matchpoint pendente ou armado)
func times_em_matchpoint() -> Array:
	return PONTOS.times_em_matchpoint(pontos_time, meta_pontos_partida)


func em_matchpoint(time: int) -> bool:
	return time in times_em_matchpoint()


# foto do começo da rodada: quem já estava na meta joga esta rodada pelo título.
# Quem bater a meta no meio da rodada só entra na rodada seguinte.
func armar_matchpoint_do_round() -> void:
	pontos_matchpoint = times_em_matchpoint()


# Avisos de matchpoint, olhando só o placar que cada PC já tem (o convidado
# recebe pelo snapshot). Assim cada jogador lê do ponto de vista dele: "vença"
# para quem está em matchpoint, "não deixe fechar" para os outros.
func passo_matchpoint() -> void:
	if mode == "runas":
		HUD_RUNAS.avisar(self)
		return
	if state != "play" or mode == "treino" or P.is_empty() or fx == null or pontos_vencedor != -1:
		return
	var na_meta := times_em_matchpoint()
	# rodada decisiva começou (cartas já escolhidas): avisa uma vez por rodada
	if not card_open and round_end_t < 0.0 and not pontos_matchpoint.is_empty():
		var chave := [rodada, score.duplicate(), pontos_matchpoint.duplicate()]
		if chave != matchpoint_rodada_avisada:
			matchpoint_rodada_avisada = chave
			matchpoint_avisados = na_meta.duplicate()
			var meu: bool = P[0].team in pontos_matchpoint
			_aviso_local(matchpoint_texto() + (" · VENÇA O ROUND E FECHE!" if meu else " RIVAL · NÃO DEIXE FECHAR!"),
				Color(1.0, 0.85, 0.3) if meu else Color(1.0, 0.5, 0.4), 40, "match_point")
			narracao_anunciar("matchpoint_jogador" if meu else "matchpoint_rival")
			return
	# alguém acabou de bater a meta: a próxima rodada é a decisiva
	var novos := na_meta.filter(func(t): return not t in matchpoint_avisados)
	if not novos.is_empty():
		matchpoint_avisados = na_meta.duplicate()
		var eu: bool = P[0].team in novos
		_aviso_local("MATCHPOINT! VENÇA O PRÓXIMO ROUND" if eu else "MATCHPOINT RIVAL NO PRÓXIMO ROUND",
			Color(1.0, 0.85, 0.3) if eu else Color(1.0, 0.5, 0.4), 40, "round_final")
		return
	# quase lá: só o seu time, uma vez por partida
	var meus := pontos_do_time(P[0].team)
	var limiar := int(ceil(float(meta_pontos_partida) * float(pcfg("matchpoint_pct", 90)) / 100.0))
	if not quase_avisado and meus >= limiar and meus < meta_pontos_partida:
		quase_avisado = true
		_aviso_local("QUASE LÁ · FALTAM %d PONTOS PARA O MATCHPOINT" % (meta_pontos_partida - meus), Color(1.0, 0.85, 0.3), 30)


# aviso e som só deste PC: não vai para os convidados, que montam o deles
func _aviso_local(texto: String, cor: Color, tamanho: int, som := "") -> void:
	var gravando = fx.rec
	fx.rec = null
	fx.banner(texto, cor, tamanho, 2.0, 220.0)
	fx.rec = gravando
	if som != "":
		var gravando_som = sfx.rec
		sfx.rec = null
		sfx.play(som, -2.0)
		sfx.rec = gravando_som


# fim de rodada: fecha a partida só se o vencedor da rodada começou em
# matchpoint. Perdeu a rodada, continua em matchpoint no próximo.
func fechar_matchpoint(vencedor_do_round: int) -> bool:
	var v := PONTOS.vencedor_matchpoint(pontos_matchpoint, vencedor_do_round)
	if v == -1:
		return false
	pontos_vencedor = v
	return true


# teto de rodadas (maximo_rounds em data/pontos_partida.json): é só uma trava
# para a partida não ficar sem fim. Se alguém já bateu a meta, mesmo que na
# última rodada, o teto espera a rodada decisiva (rounds_extra_matchpoint).
func limite_de_rounds(rounds_jogados: int, teto: int) -> bool:
	if rounds_jogados < teto:
		return false
	if times_em_matchpoint().is_empty():
		return true
	return rounds_jogados >= teto + pcfg("rounds_extra_matchpoint", 6)


func matchpoint_texto() -> String:
	var n := times_em_matchpoint().size()
	if n == 0:
		return ""
	return "MATCHPOINT" if n == 1 else ("MATCHPOINT DUPLO" if n == 2 else "MATCHPOINT MÚLTIPLO")


func pontos_do_time(time: int) -> int:
	return int(pontos_time[time]) if time >= 0 and time < pontos_time.size() else 0


func placar_pontos_texto() -> String:
	# formato livre por cor: só as cores em jogo, na ordem das cores
	var cores: Array = equipes_partida.duplicate()
	if cores.is_empty() and mode == "ffa":
		for m in P:
			if not m.team in cores:
				cores.append(m.team)
		cores.sort()
	if not cores.is_empty():
		return " x ".join(cores.map(func(c): return _pontos_marcados(int(c))))
	if pontos_time.size() == 2:
		return "%s x %s" % [_pontos_marcados(0), _pontos_marcados(1)]
	var partes: Array = []
	for i in range(pontos_time.size()):
		partes.append(_pontos_marcados(i))
	return " x ".join(partes)


# placar marca quem está em matchpoint com estrela: 1350★ x 900
func _pontos_marcados(time: int) -> String:
	return str(pontos_do_time(time)) + ("★" if em_matchpoint(time) else "")


# Nome do formato pelo tamanho das equipes: todos contra todos, duplas ou equipes.
func ffa_rotulo_formato() -> String:
	var tamanhos := {}
	for m in P:
		tamanhos[m.team] = int(tamanhos.get(m.team, 0)) + 1
	if tamanhos.is_empty():
		return "TODOS CONTRA TODOS"
	var maior := 0
	for cor in tamanhos:
		maior = maxi(maior, int(tamanhos[cor]))
	if maior == 1:
		return "TODOS CONTRA TODOS"
	if maior == 2 and tamanhos.size() > 2:
		return "DUPLAS"
	return "EQUIPES POR COR"


# vencedor final: quem fechou o matchpoint, senão mais pontos no limite (-2 empate)
func vencedor_pontos_final() -> int:
	if pontos_vencedor != -1:
		return pontos_vencedor
	return PONTOS.vencedor_por_pontos(pontos_time)


# bônus de carta do lutador (cartas + conjuntos) somado ao evento da rodada, que vale para todos
func modv(m, k: String) -> float:
	if m == null:
		return 0.0
	return float(m.mods.get(k, 0.0)) + (float(ev_mods.get(k, 0.0)) if mode == "ffa" else 0.0)


# raio do corpo para LEVAR golpe (14 px; a carta Titã aumenta). Parede e corredor continuam no 14:
# o gigante passa por onde todo mundo passa.
func corpo(m) -> float:
	return 14.0 * (1.0 + modv(m, "corpo"))


func card_by_id(id: String) -> Dictionary:
	for c in CARDS:
		if str(c["id"]) == id:
			return c
	return {}


# sorteia as cartas oferecidas (regras em nucleo/cartas.gd)
func roll_cards(m: Fighter, quantas: int = 3) -> Array:
	return CARTAS.sortear(self, m, quantas)


func apply_card(m: Fighter, c: Dictionary) -> void:
	var combos_antes := CARTAS.combos_ativos(self, m.cards)
	m.cards.append(str(c["id"]))
	tel_balance.registrar_carta(P.find(m), str(c["id"]))
	CARTAS.recalcular(self, m)
	# Coringa: puxa cartas surpresa da pilha
	var extra := int(c.get("efeitos", {}).get("coringa", 0))
	if extra > 0:
		var puxadas := CARTAS.puxar_surpresa(self, m, extra)
		if m == P[0] and not puxadas.is_empty():
			fx.banner("CORINGA: " + " + ".join(puxadas.map(func(p): return str(p.get("nome", "")).to_upper())), Color(0.85, 0.55, 1.0), 22, 2.2, 330.0)
	CARTAS.anunciar_combos(self, m, combos_antes)   # combo secreto que ligou agora (também pelo Coringa)
	if m == P[0]:
		mstats["cartas"] = int(mstats.get("cartas", 0)) + 1
		if str(c.get("raridade", "")) == "lendaria":
			mstats["cartas_lendarias"] = int(mstats.get("cartas_lendarias", 0)) + 1


# começo de cada rodada: todos escolhem uma carta (bots na hora) e a zona fecha um pouco
# começo de cada rodada: todo mundo volta vivo, a zona abre de novo e cada um escolhe uma carta (bots na hora)
func start_card_round() -> void:
	rodada += 1
	armar_matchpoint_do_round()
	reiniciar_rerolls_do_round()   # 2 rerolls novos para cada jogador nesta rodada
	_helmy_reset_round()
	if rodada == 1:
		narracao_anunciar("abertura")
	else:
		narracao_anunciar("comeco_round")
		_helmy_lideranca()
	rodada_t = 0.0
	round_end_t = -1.0
	round_winner = null
	sortear_zona()
	reiniciar_zona()
	proj.clear()
	proj_visual.limpar()
	areas.clear()
	walls.clear()
	traps.clear()
	pegadas.clear()
	init_buffs()
	if rodada > 1:
		spawn_ring = true
		for m in P:
			respawn(m)
			m.inv = 0.0
			m.ult = maxf(m.ult, gv("ult_inicial", 30.0))
			for k in m.cd:
				if k != "p":
					m.cd[k] = 0.0
			m.chg.clear()
		spawn_ring = false
	# evento da rodada (vale para todos) e coroa do líder
	CARTAS.sortear_evento(self)
	CARTAS.escolher_coroa(self)
	bau = {}
	bau_sorteado = false
	meteoros = []
	meteoro_t = 0.0
	card_rivais = []
	var remotos: Array = []
	for m in P:
		if m == P[0] and not m.bot:
			continue
		var opts := roll_cards(m, CARTAS.quantas_ofertas(self, m))
		# jogador de outro PC (sala em rede): ele escolhe na tela dele (rede/net.gd oferecer_cartas)
		if m.peer > 1 and net.role == "host" and net.in_match and not opts.is_empty():
			remotos.append([m, opts])
			continue
		if not opts.is_empty():
			var pega := CARTAS.escolha_do_bot(self, m, opts)
			apply_card(m, pega)
			card_rivais.append({"m": m, "c": pega})
		CARTAS.bonus_de_round(self, m)
	for r in remotos:
		net.oferecer_cartas(r[0], r[1])
	fx.banner("RODADA %d" % rodada, Color(0.94, 0.7, 0.29), 44, 1.2, 200.0)
	sfx.play("round_final" if not pontos_matchpoint.is_empty() else "round_%d" % clampi(rodada, 1, 6), -2.0)
	snd_zona_fechando = false
	if not evento.is_empty():
		fx.banner("EVENTO: " + str(evento.get("nome", "")).to_upper(), UIC.arr_col(evento.get("cor", []), Color(0.94, 0.7, 0.29)), 26, 1.6, 140.0)
	if crown != null:
		fx.banner("%s USA A COROA  ·  DERRUBE PARA +%d PTS" % [crown.pname.to_upper(), int(ccfg("pontos_por_derrubar_coroa", 2))], Color(1.0, 0.85, 0.35), 18, 1.6, 330.0)
	snap_cam()
	if P[0].bot:
		return
	card_opts = roll_cards(P[0], CARTAS.quantas_ofertas(self, P[0]))
	if card_opts.is_empty():
		CARTAS.bonus_de_round(self, P[0])
		return
	card_open = true
	card_t = 0.0
	card_focus = -1
	card_pick = -1
	card_anim = 0.0
	P[0].aim = ""
	sfx.play("riser")


# 3x3: nova rodada com todo mundo de volta no seu lado
func next_team_round() -> void:
	rodada += 1
	armar_matchpoint_do_round()
	_helmy_reset_round()
	narracao_anunciar("comeco_round")
	_helmy_lideranca()
	rodada_t = 0.0
	round_end_t = -1.0
	reiniciar_zona()
	proj.clear()
	proj_visual.limpar()
	areas.clear()
	walls.clear()
	traps.clear()
	pegadas.clear()
	for m in P:
		respawn(m)
		m.inv = 0.0
		for k in m.cd:
			if k != "p":
				m.cd[k] = 0.0
		m.chg.clear()
	init_buffs()
	snap_cam()
	fx.banner("RODADA %d" % rodada, Color(0.94, 0.7, 0.29), 44, 1.0, 200.0)
	fx.banner("LUTE!", Color.WHITE, 50, 1.0, 270.0)
	sfx.play("round_%d" % clampi(rodada, 1, 6), -2.0)
	sfx.play("fight")
	snd_zona_fechando = false


func choose_card(i: int) -> void:
	if not card_open or card_pick >= 0 or i < 0 or i >= card_opts.size():
		return
	card_pick = i
	card_anim = 0.0
	if net.is_client_match():
		net.c_carta.rpc_id(1, i)   # quem aplica a carta é o anfitrião; ela volta no estado do lutador
	else:
		apply_card(P[0], card_opts[i])
		CARTAS.bonus_de_round(self, P[0])
	sfx.play("lockin")
	sfx.play("carta_escolhe", -4.0)
	match str(card_opts[i].get("raridade", "comum")):
		"comum":
			sfx.play("carta_comum", -6.0)
		"rara":
			sfx.play("carta_rara", -4.0)
		"lendaria":
			sfx.play("card_legend")
		"maldita":
			sfx.play("card_curse")
	var c: Dictionary = card_opts[i]
	fx.banner(str(c.get("nome", "")).to_upper(), UIC.rar_col(str(c.get("raridade", "comum"))), 30, 1.2, 200.0)
	fx.banner("LUTE!", Color.WHITE, 50, 1.0, 270.0)


func reroll_cards() -> void:
	if not card_open or card_pick >= 0 or card_rolls <= 0:
		return
	card_rolls -= 1
	if net.is_client_match():
		net.c_rerolar.rpc_id(1)   # o anfitrião sorteia de novo e manda as opções
		return
	card_opts = roll_cards(P[0], card_opts.size())   # o último colocado continua vendo 4
	card_anim = 0.0
	sfx.play("carta_rerola")


# Zona Juízo Celestial: ZoneManager calcula centro, raio contínuo, tempo e
# dano. main.gd só espelha zone_k para rede e HUD e aplica dano por dmg(),
# a via existente de combate. Números em data/balance.json, bloco "zona";
# no todos contra todos, data/cartas.json sobrescreve início, final e dano.
func _zona_config() -> Dictionary:
	var cfg: Dictionary = BAL.get("zona", {}).duplicate(true)
	if not cfg.has("raio_inicial_fracao_diagonal"):
		cfg["raio_inicial_fracao_diagonal"] = gv("zona_raio_inicial_fracao_diagonal", 0.85)
	return cfg


func _configurar_zona(forcar: bool = false) -> void:
	var cfg := _zona_config()
	var chave := "%s|%s|%s" % [mode, str(HALF3D), str(hash(cfg))]
	if forcar or chave != _zona_cfg_chave:
		var tempo_antes: float = zone_manager.tempo
		zone_manager.configurar(cfg, CENTER, HALF3D.length())
		zone_manager.tempo = tempo_antes
		zone_manager.raio_atual_px = zone_manager.raio_em(tempo_antes)
		_zona_cfg_chave = chave
	_sincronizar_zona_legado()


func _sincronizar_zona_legado() -> void:
	zone_k = zone_manager.fracao_atual()
	zone_from = 1.0
	zone_to = zone_manager.fracao_final()
	zone_anim = zone_manager.progresso()


func reiniciar_zona() -> void:
	_configurar_zona(true)
	zone_manager.reiniciar()
	_sincronizar_zona_legado()
	snd_zona_fechando = false
	round_timeout_team = -999999
	round_timeout_criterio = ""
	for m in P:
		m.zone_t = 0.0
		m.zone_graca_usada = false
		m.ai_zona_t = 0.0
		m.ai_zona_rumo = Vector2.ZERO


# Ascensão: sorteia onde a zona termina nesta rodada, sem repetir o lugar da rodada anterior.
# Lugares em data/mapas3d/arena_definitiva.json, zona_finais. Mapa sem lista fecha no centro, como antes.
# O lugar não aparece na tela: quem joga lê pelo círculo que se move no chão e no minimapa.
# Só o anfitrião sorteia; o convidado recebe o número do lugar no estado da partida.
func sortear_zona() -> void:
	if net.is_client_match():
		return
	if mode != "ffa" or zona_finais.is_empty():
		definir_zona_destino(-1)
		return
	var opcoes := range(zona_finais.size()).filter(func(i): return i != zona_destino)
	definir_zona_destino(int(opcoes.pick_random()) if not opcoes.is_empty() else 0)


func definir_zona_destino(i: int) -> void:
	zona_destino = i if i >= 0 and i < zona_finais.size() else -1
	var p: Array = zona_finais[zona_destino]["pos"] if zona_destino >= 0 else [0.0, 0.0]
	zone_manager.destino_m = Vector2(float(p[0]), float(p[1]))


# No convidado, espelha o relógio e o raio enviados pelo anfitrião.
# Não avança a simulação, não aplica dano nem repete avisos.
func receber_zona(tempo: float, fracao: float, destino: int = -1) -> void:
	_configurar_zona()
	definir_zona_destino(destino)
	zone_manager.tempo = clampf(tempo, 0.0, zone_manager.tempo_maximo_round)
	zone_manager.raio_atual_px = zone_manager.raio_inicial_px * clampf(fracao, 0.0, 1.0)
	_sincronizar_zona_legado()


func zona_centro_px() -> Vector2:
	_configurar_zona()
	return zone_manager.centro_px


func zona_centro_m() -> Vector2:
	_configurar_zona()
	return zone_manager.centro_m


func zona_estado() -> Dictionary:
	_configurar_zona()
	var estado: Dictionary = zone_manager.estado()
	estado["raio_m"] = zona_raio_px() / 24.0
	estado["fracao"] = zone_k
	return estado


func zona_ponto_seguro(pos: Vector2) -> Vector2:
	_configurar_zona()
	return zone_manager.ponto_seguro(pos)


func zona_precisa_seguranca(pos: Vector2) -> bool:
	_configurar_zona()
	return zone_manager.precisa_buscar_seguranca(pos)


func zona_raio_px(k: float = -1.0) -> float:
	_configurar_zona()
	if k >= 0.0:
		return zone_manager.raio_inicial_px * clampf(k, 0.0, 1.0)
	return zone_manager.raio_atual_px


func zone_u(x: float, y: float) -> float:
	if rodada_t >= zone_manager.tempo_maximo_round:
		return INF
	if render3d:
		return Vector2(x, y).distance_to(zona_centro_px()) / maxf(1.0, zona_raio_px())
	return hyp((x - CENTER.x) / RAD.x, (y - CENTER.y) / RAD.y) / maxf(0.05, zone_k)


func step_ffa(dt: float) -> void:
	if round_end_t >= 0.0:
		return
	_configurar_zona()
	var limite: float = zone_manager.tempo_maximo_round
	var antes: float = rodada_t
	# Relógio chegou a zero fica em zero na tela, mas a rodada continua em
	# morte súbita: zona zerada, dano crescente, só fecha com morte decisiva.
	rodada_t += maxf(0.0, dt)
	var dt_round := maxf(0.0, rodada_t - antes)
	CARTAS.bau_passo(self, dt_round)   # baú de cartas (só no todos contra todos)
	CARTAS.meteoros_passo(self, dt_round)   # evento Chuva de Meteoros
	if absf(zone_manager.tempo - antes) > maxf(0.1, dt_round * 1.5):
		zone_manager.tempo = maxf(0.0, antes)
	if limite - rodada_t <= 10.0 and rodada_t > 0.0 and not helmy_ultimos10:
		helmy_ultimos10 = true
		narracao_anunciar("ultimos_10")
	var eventos: Dictionary = zone_manager.avancar(dt_round)
	_sincronizar_zona_legado()
	if bool(eventos.get("aviso", false)):
		fx.banner("A ZONA VAI FECHAR", Color(0.94, 0.7, 0.29), 30, 1.4, 200.0)
		sfx.play("zona_aviso", -2.0)
		if not net.is_client_match():
			net.add_chat("", "A zona vai fechar.", "sistema")
	if bool(eventos.get("pulso_fase", false)):
		sfx.play("zona_aviso", -10.0)
	if bool(eventos.get("comecou", false)) and not snd_zona_fechando:
		snd_zona_fechando = true
		sfx.play("zona_fecha", -4.0)
		narracao_anunciar("zona")
	sfx.set_loop("zona_borda", state == "play" and zone_manager.tempo >= zone_manager.comeca_em, -16.0)
	sfx.set_loop("zona_final", state == "play" and zone_manager.progresso() >= 1.0, -14.0)
	if not P.is_empty():
		sfx.set_loop("zona_fora", state == "play" and P[0].hp > 0.0 and zone_u(P[0].x, P[0].y) > 1.0, -10.0)
	var dano_pct := zona_dano_atual()
	for m in P:
		if m.hp <= 0.0:
			continue
		if zone_u(m.x, m.y) > 1.0 and dano_pct > 0.0:
			m.zone_t += dt_round
			var espera: float = zone_manager.tolerancia_primeira_exposicao if not m.zone_graca_usada else zone_manager.tick_dano
			if m.zone_t >= espera:
				m.zone_graca_usada = true
				m.zone_t = 0.0
				m.inv = 0.0
				# Dano percentual sem lentidão, atordoamento ou interrupção.
				dmg(m, m.maxhp * dano_pct * zone_manager.tick_dano, null, {"src": "zona", "snd": "", "dot": true})
				if m == P[0]:
					sfx.play("zona_dano", -6.0)
					fx.screen(Color(0.8, 0.1, 0.4), 0.2)
		else:
			m.zone_t = 0.0




# Morte súbita: relógio em zero, zona zerada e dano crescente até alguém
# morrer para a zona ou para outra pessoa. Sem empate por tempo.
func _resolver_limite_round() -> void:
	if round_timeout_team != -999999:
		return
	var times := {}
	for m in P:
		if m.hp > 0.0:
			times[m.team] = true
	if times.size() == 1:
		round_timeout_team = int(times.keys()[0])
		round_timeout_criterio = "tempo esgotado, um time vivo"
	else:
		round_timeout_team = -999999
		round_timeout_criterio = "morte súbita, relógio em zero"


# Fração da vida máxima por segundo na fase atual.
func zona_dano_atual() -> float:
	_configurar_zona()
	return zone_manager.dano_pct_maxhp_s()


# ---------------------------------------------------------------- buffs lootáveis no mapa
# 3 pontos fixos relativos ao centro (balance.json "buffs"): Fúria +25% dano 12 s,
# Vento +20% velocidade 12 s, Regeneração 2% da vida máx/s 10 s. Primeiro spawn
# aos 10 s, respawn 25 s após a coleta, tipo sorteado por ponto. Mesmo tipo
# renova a duração; tipos diferentes acumulam. Morrer limpa os buffs.
func init_buffs() -> void:
	var BC: Dictionary = buffs_cfg()
	var pts: Array = BC.get("pontos", [[0, 0], [-450, 0], [450, 0]])
	buffs.clear()
	if not evento_ligado("buffs"):
		return   # dono desligou os buffs do mapa nesta sala
	for p in pts:
		var q := Vector2(float(p[0]), float(p[1]))
		buffs.append({"tipo": "", "x": CENTER.x + q.x, "y": CENTER.y + q.y, "t": float(BC.get("primeiro_spawn", 10.0)), "ativo": false})


func step_buffs() -> void:
	if state != "play":
		return
	var BC: Dictionary = buffs_cfg()
	var raio := float(BC.get("raio_coleta", 40.0))
	for b in buffs:
		if not bool(b.get("ativo", false)):
			b["t"] = float(b.get("t", 0.0)) - DT
			if float(b["t"]) <= 0.0:
				if mode in ["ffa", "3x3"] and zone_u(float(b["x"]), float(b["y"])) > 1.0:
					b["t"] = 2.0   # ponto fora da zona não spawna (a zona fecha)
					continue
				if not b.get("fixo", false):   # no Dojo cada ponto tem sempre o mesmo buff
					b["tipo"] = ["dano", "vel", "regen"][randi() % 3]
				b["ativo"] = true
				sfx.play("buff_surge", -8.0 + dist_db(float(b["x"]), float(b["y"])))
			continue
		for m in P:
			if m.hp <= 0.0 or m.dummy or (adm_fantasma and m == P[0]):
				continue
			if hyp(m.x - float(b["x"]), m.y - float(b["y"])) <= float(b.get("raio_px", raio)):
				aplicar_buff(m, str(b["tipo"]))
				b["ativo"] = false
				b["t"] = float(b.get("volta_s", BC.get("respawn", 25.0)))
				break


func aplicar_buff(m: Fighter, tipo: String) -> void:
	var BC: Dictionary = buffs_cfg()
	match tipo:
		"dano":
			m.buff_dano_t = maxf(m.buff_dano_t, float(BC.get("dano", {}).get("duracao", 12.0)))
			_aviso_buff(m, "DANO +%d%%", float(BC.get("dano", {}).get("bonus", 0.25)), Color(1, 0.55, 0.25))
		"vel":
			var tempo_vel := float(BC.get("velocidade", {}).get("duracao", 12.0))
			STATUS.registrar(m, "aceleracao", tempo_vel)
			m.buff_vel_t = maxf(m.buff_vel_t, tempo_vel)
			_aviso_buff(m, "VELOCIDADE +%d%%", float(BC.get("velocidade", {}).get("bonus", 0.20)), Color(0.35, 0.9, 1.0))
		"regen":
			m.regen_t = maxf(m.regen_t, float(BC.get("regeneracao", {}).get("duracao", 10.0)))
			m.regen = float(BC.get("regeneracao", {}).get("pct_por_seg", 0.02))
			_aviso_buff(m, "CURA +%d%% POR SEGUNDO", float(BC.get("regeneracao", {}).get("pct_por_seg", 0.02)), Color(0.4, 0.95, 0.5))
		"recarga":
			# Fora do Dojo nunca reseta a ult: só reduz percentual limitado (balance.json); no treino zera.
			var cfg_recarga = BC.get("recarga", {})
			RECARGA.aplicar(m.cd, cfg_recarga if cfg_recarga is Dictionary else {}, mode == "treino")
			aviso_circulo(m, tr("+RECARGA"), Color(0.4, 0.8, 1))
	sfx.play("confirm", -6.0 + dist_db(m.x, m.y), 1.2)
	sfx.play({"dano": "buff_dano", "vel": "buff_velocidade", "regen": "buff_regen"}.get(tipo, "buff_surge"), -4.0 + dist_db(m.x, m.y))
	fx.ring(m.x, m.y + 12.0, 40.0, Color(1, 0.85, 0.4), 0.4, 3.0)


## Aviso de buff pego: um por vez (o novo tira o anterior) e acima do nome e dos status, sem embolar.
func _aviso_buff(m: Fighter, texto: String, bonus: float, cor: Color) -> void:
	aviso_circulo(m, tr(texto) % roundi(bonus * 100.0), cor)


func aviso_circulo(m: Fighter, texto: String, cor: Color) -> void:
	txt = txt.filter(func(tx): return tx.get("dono", 0) != m.get_instance_id() or str(tx.get("fonte", "")) != "buff")
	ft(m, texto, cor, 17, 1.1, {"fonte": "buff"})
	var novo: Dictionary = txt[-1]
	novo["oy"] = -58.0
	novo["vx"] = 0.0
	novo["desloc_x"] = 0.0


func draw_buffs() -> void:
	if buffs_3d:
		return   # arena3d/buffs_3d.gd desenha pedestal, símbolo e recarga em 3D
	for b in buffs:
		draw_buff(b)   # apagado também: mostra o pedestal e quanto falta para voltar


# desenho do pedestal e do ícone: mundo/buffs_visual.gd
func draw_buff(b: Dictionary) -> void:
	BUFF_VIS.draw_ponto(self, b, gtime, float(buffs_cfg().get("respawn", 25.0)))


func ffa_alive() -> Array:
	return P.filter(func(o): return o.hp > 0.0)


# ponto de renascer: o mais longe possível dos inimigos, dentro da zona
func ffa_spawn(m: Fighter) -> Vector2:
	var best := CENTER
	var bs := -1.0
	for i in range(14):
		var a := randf() * TAU
		var r := randf_range(0.35, 0.8) * minf(1.0, zone_k)
		var q := zona_centro_px() + Vector2(cos(a), sin(a)) * zona_raio_px() * r if render3d else CENTER + Vector2(cos(a) * RAD.x, sin(a) * RAD.y) * r
		var blocked := false
		for o in obstacles:
			if o.grow(26.0).has_point(q):
				blocked = true
		if blocked:
			continue
		var near := INF
		for o in P:
			if o != m and o.team != m.team and o.hp > 0.0:
				near = minf(near, q.distance_to(Vector2(o.x, o.y)))
		if near > bs:
			bs = near
			best = q
	return best


# ordem do placar: quem fechou o matchpoint é sempre o 1º; depois os pontos da
# meta, rodadas vencidas e abates do lado. Dentro da dupla, quem fez mais.
func ffa_better(a, b) -> bool:
	if a.team != b.team:
		var ta := _ordem_do_lado(a.team)
		var tb := _ordem_do_lado(b.team)
		if ta != tb:
			return _score_better(ta, tb)
		if ffa_duplas:
			return a.team < b.team   # empate em tudo: só para a lista ficar sempre na mesma ordem
	return _score_better([a.pts, a.rwins, a.kills], [b.pts, b.rwins, b.kills])


func _ordem_do_lado(time: int) -> Array:
	return [1 if time == pontos_vencedor else 0] + ffa_team_score(time)


func _score_better(a: Array, b: Array) -> bool:
	for i in range(a.size()):
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


# colocação: sozinho, a sua; em duplas, a da sua dupla (os dois dividem o lugar)
func ffa_rank(m) -> int:
	var r := 1
	if ffa_duplas:
		var mine := _ordem_do_lado(m.team)
		var seen := {}
		for o in P:
			if o.team != m.team and not seen.has(o.team):
				seen[o.team] = true
				if _score_better(_ordem_do_lado(o.team), mine):
					r += 1
		return r
	for o in P:
		if o != m and ffa_better(o, m):
			r += 1
	return r


# duplas: em que time entra o lutador da posição i (0 = você, 1 = seu parceiro, 2 e 3 = segunda dupla...)
func ffa_team_of(i: int) -> int:
	return i / 2 if ffa_duplas else i


# quantos lados disputam o Caos: jogadores (sozinho) ou duplas
func ffa_times() -> int:
	if not ffa_duplas:
		return P.size()
	var seen := {}
	for o in P:
		seen[o.team] = true
	return seen.size()


# soma do lado: [pontos da meta, rodadas vencidos, abates]
func ffa_team_score(team: int) -> Array:
	var s := [pontos_do_time(team), 0, 0]
	for o in P:
		if o.team == team:
			s[1] += o.rwins
			s[2] += o.kills
	return s


# um lutador por lado, do melhor para o pior (em duplas, o melhor de cada dupla): topo e pódio
func ffa_lados() -> Array:
	var order: Array = P.duplicate()
	order.sort_custom(func(a, b): return ffa_better(a, b))
	if not ffa_duplas:
		return order
	var out: Array = []
	var seen := {}
	for o in order:
		if not seen.has(o.team):
			seen[o.team] = true
			out.append(o)
	return out


# nome do lado no placar: o lutador, ou os dois da dupla ("Ana & Bot")
func ffa_nome(m) -> String:
	if not ffa_duplas:
		return m.pname
	return " & ".join(P.filter(func(o): return o.team == m.team).map(func(o): return o.pname))


# pontos do lado no placar: os do lutador, ou a soma da dupla
func ffa_pts(m) -> int:
	return pontos_do_time(m.team)


# quem ainda tem alguém vivo (a rodada acaba quando sobra só um time)
func ffa_times_vivos() -> Array:
	var out: Array = []
	for o in ffa_alive():
		if not o.team in out:
			out.append(o.team)
	return out


# ---------------------------------------------------------------- mapas
# data/arena.json é o mapa "arena" (1x1, 3x3, treino); outros mapas ficam em data/mapas/<nome>.json
const LIGHT_COLS := {"azul": Color(0.35, 0.65, 1.0), "laranja": Color(1.0, 0.6, 0.25), "verde": Color(0.4, 1.0, 0.55),
	"roxa": Color(0.75, 0.45, 1.0), "branca": Color(1.0, 0.95, 0.85), "vermelha": Color(1.0, 0.3, 0.3), "dourada": Color(1.0, 0.82, 0.35)}
# materiais (variações de cor) de cada objeto: o editor tem o botão MATERIAL; no JSON é "material": "rubi"
const MAT_SETS := {
	"cristal": ["azul", "rubi", "esmeralda", "ametista", "dourado"],
	"pedra": ["cinza", "marmore", "arenito", "obsidiana", "bronze", "jade"],
	"fogo": ["laranja", "azul", "verde", "roxo"],
	"tecido": ["vermelho", "azul", "verde", "roxo", "dourado"],
	"metal": ["ouro", "prata", "bronze"],
	"arcano": ["roxo", "azul", "verde", "vermelho", "dourado"],
}
const PROP_MAT := {"cristal_gelo": "cristal", "cristal": "cristal", "pedestal_cristal": "cristal",
	"estatua_guerreiro": "pedra", "muro_ruina": "pedra", "pilar_runico": "pedra", "portal_estandartes": "pedra", "altar_circular": "pedra", "pilar": "pedra", "bloco": "pedra", "muro": "pedra",
	"braseiro": "fogo", "braseiro_alto": "fogo",
	"rochas_musgo": "pedra", "arco_ruina": "pedra", "laje_rachada": "pedra",
	"altar_lava": "fogo", "poco_lava": "fogo", "arvore_queimada": "fogo", "cristal_obsidiana": "fogo",
	"estandarte_rasgado": "tecido", "selo_dourado": "metal",
	"rochas_lava": "fogo", "muro_gelo": "cristal", "cachoeira_gelo": "cristal",
	"lapide": "pedra", "altar_maldito": "arcano", "pilar_sombrio": "arcano"}
# luz que acompanha o material (quando o objeto não tem uma luz escolhida à mão)
const MAT_LUZ := {"azul": "azul", "rubi": "vermelha", "esmeralda": "verde", "ametista": "roxa", "dourado": "dourada",
	"laranja": "laranja", "verde": "verde", "roxo": "roxa", "vermelho": "vermelha", "ouro": "dourada", "prata": "branca", "bronze": "laranja"}
var mat_tex := {}
# padrões de cada prop quando colocado no editor (o PNG em assets/props define a arte)
const PROP_INFO := {
	"pedestal_cristal": {"largura": 56, "profundidade": 30, "luz": "azul", "solido": true},
	"cristal": {"largura": 34, "profundidade": 20, "luz": "azul", "solido": true},
	"braseiro": {"largura": 30, "profundidade": 22, "luz": "laranja", "solido": true},
	"pilar_runico": {"largura": 50, "profundidade": 30, "solido": true, "escala": 1.4},
	"portal_estandartes": {"largura": 200, "profundidade": 40, "luz": "roxa", "solido": true},
	"altar_circular": {"largura": 300, "profundidade": 150, "luz": "azul", "solido": false, "plano": true},
	"cristal_gelo": {"largura": 60, "profundidade": 30, "luz": "azul", "solido": true},
	"barril": {"largura": 30, "profundidade": 20, "solido": true},
	"estatua_guerreiro": {"largura": 54, "profundidade": 30, "solido": true, "escala": 1.2},
	"braseiro_alto": {"largura": 30, "profundidade": 20, "luz": "laranja", "solido": true},
	"muro_ruina": {"largura": 110, "profundidade": 30, "solido": true},
	"ilhota_arvore": {"largura": 140, "profundidade": 40, "solido": false},   # enfeite flutuando fora da arena
	"rochas_musgo": {"largura": 90, "profundidade": 40, "solido": true},
	"estandarte_rasgado": {"largura": 34, "profundidade": 16, "solido": true, "escala": 1.6},
	"arco_ruina": {"largura": 130, "profundidade": 40, "solido": true},
	"altar_lava": {"largura": 150, "profundidade": 70, "luz": "laranja", "solido": true},
	"arvore_queimada": {"largura": 70, "profundidade": 26, "luz": "laranja", "solido": true, "escala": 1.3},
	"cristal_obsidiana": {"largura": 60, "profundidade": 30, "luz": "laranja", "solido": true},
	# planos: ficam no chão, por baixo dos personagens (dá para andar por cima)
	"laje_rachada": {"largura": 140, "profundidade": 70, "solido": false, "plano": true},
	"selo_dourado": {"largura": 150, "profundidade": 70, "luz": "dourada", "solido": false, "plano": true, "achatar": 0.5},
	"poco_lava": {"largura": 160, "profundidade": 60, "luz": "laranja", "solido": false, "plano": true},
	"moita": {"largura": 110, "profundidade": 50, "solido": false, "moita": true},
	"moita_florida": {"largura": 118, "profundidade": 54, "solido": false, "moita": true},
	# lote 2: lava, gelo, deserto, floresta e cripta
	"rochas_lava": {"largura": 100, "profundidade": 46, "luz": "laranja", "solido": true},
	"muro_gelo": {"largura": 130, "profundidade": 34, "solido": true},
	"cachoeira_gelo": {"largura": 90, "profundidade": 40, "luz": "azul", "solido": true, "escala": 1.2},
	"potes_barro": {"largura": 64, "profundidade": 34, "solido": true},
	"palmeira": {"largura": 36, "profundidade": 20, "solido": true, "escala": 3.5},
	"obelisco": {"largura": 34, "profundidade": 22, "solido": true, "escala": 1.3},
	"toco_fada": {"largura": 80, "profundidade": 40, "solido": true, "escala": 1.1},
	"tronco_musgo": {"largura": 110, "profundidade": 34, "solido": true},
	"poste_lanterna": {"largura": 20, "profundidade": 14, "luz": "laranja", "solido": true, "escala": 3.2},
	"jaula": {"largura": 64, "profundidade": 40, "solido": true, "escala": 1.2},
	"lapide": {"largura": 50, "profundidade": 26, "solido": true, "escala": 1.2},
	"altar_maldito": {"largura": 120, "profundidade": 60, "luz": "roxa", "solido": true},
	"pilar_sombrio": {"largura": 44, "profundidade": 28, "luz": "roxa", "solido": true, "escala": 1.4},
}
const BASE_TYPES := ["pilar"]


# "muro" e "bloco" antigos (arte recortada da arena, com o fundo mal cortado) viram as
# peças novas ao abrir qualquer mapa: muro em pé -> muro em ruína; muro deitado e bloco -> rochas.
func convert_old_prop(o: Dictionary) -> void:
	var tipo := str(o.get("tipo", "bloco"))
	if tipo == "muro":
		var l := float(o.get("largura", 112))
		var a := float(o.get("profundidade", 30))
		o["tipo"] = "muro_ruina" if l >= a else "rochas_musgo"
		if l < a and not o.has("escala"):
			o["escala"] = minf(3.0, a / maxf(l, 1.0) * 0.6)  # pedras em pé: desenha do tamanho do muro
	elif tipo == "bloco":
		o["tipo"] = "rochas_musgo"


func map_path(n: String) -> String:
	return ARENA_PATH if n == "arena" else MAPS_DIR + n + ".json"


func list_maps() -> Array:
	var out := ["arena"]
	var d := DirAccess.open(MAPS_DIR)
	if d != null:
		var names: Array = []
		for f in d.get_files():
			if f.ends_with(".json"):
				names.append(f.get_basename())
		names.sort()
		out.append_array(names)
	return out


var force_map := ""   # ferramentas/testar.gd usa para jogar em todos os mapas


# opções do seletor de arena do hub: padrão do modo, aleatória e cada mapa (com nome e cenário)
var arena_opts: Array = []

func arena_options() -> Array:
	if arena_opts.is_empty():
		arena_opts = [{"id": "", "nome": "Padrão", "fundo": "ceu" if FileAccess.file_exists(map_path("ceu")) else ""}, {"id": "aleatoria", "nome": "Aleatória", "fundo": ""}]
		for n in list_maps():
			var nome: String = "Santuário" if n == "arena" else n.capitalize()
			var fundo := ""
			var f := FileAccess.open(map_path(n), FileAccess.READ)
			if f != null:
				var d = JSON.parse_string(f.get_as_text())
				if d is Dictionary:
					nome = str(d.get("nome", nome))
					fundo = str(d.get("fundo", ""))
			arena_opts.append({"id": n, "nome": nome, "fundo": fundo})
	return arena_opts


func arena_current() -> Dictionary:
	for it in arena_options():
		if it["id"] == arena_pick:
			return it
	return arena_options()[0]


func cycle_arena(d: int) -> void:
	var opts := arena_options()
	var i := 0
	for k in range(opts.size()):
		if opts[k]["id"] == arena_pick:
			i = k
	arena_pick = str(opts[posmod(i + d, opts.size())]["id"])
	if accounts != null and not headless:
		accounts.cf.set_value("meta", "arena", arena_pick)
		accounts.cf.save(ACC.FILE)


func arena_thumb(fundo: String) -> Texture2D:
	if fundo == "":
		return bg_tex
	if not map_bg_cache.has(fundo):
		map_bg_cache[fundo] = load_png("res://assets/arena/fundo_%s.png" % fundo)
	return map_bg_cache[fundo]


func map_for_mode(m: String) -> String:
	if force_map != "":
		return force_map
	if arena_pick == "aleatoria":
		var all := list_maps()
		return all[randi() % all.size()]
	if arena_pick != "" and FileAccess.file_exists(map_path(arena_pick)):
		return arena_pick
	if m == "ffa":
		return "grande" if FileAccess.file_exists(map_path("grande")) else "arena"
	return "ceu" if FileAccess.file_exists(map_path("ceu")) else "arena"


# PNGs de assets/props (funciona até com um PNG recém-colado que o Godot ainda não importou)
func load_props() -> void:
	prop_tex.clear()
	var d := DirAccess.open(PROPS_DIR)
	if d == null:
		return
	var seen := {}
	for f in d.get_files():
		var fn: String = f.trim_suffix(".import").trim_suffix(".remap")
		if not fn.to_lower().ends_with(".png") or seen.has(fn):
			continue
		seen[fn] = true
		var path := PROPS_DIR + fn
		var tex: Texture2D = null
		# lê o PNG direto do disco (pega na hora os que acabaram de ser importados no editor); no jogo exportado usa o importado
		var full := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(full):
			var img := Image.load_from_file(full)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
		if tex == null and ResourceLoader.exists(path):
			tex = load(path)
		if tex != null:
			prop_tex[fn.get_basename()] = tex


func obstacle_tex(tipo: String, mat: String = "") -> Texture2D:
	var base: Texture2D
	if prop_tex.has(tipo):
		base = prop_tex[tipo]
	else:
		base = sky_tex.get("pilar" if tipo == "pilar" else "bloco", null)
	if mat == "" or base == null or not PROP_MAT.has(tipo) or MAT_SETS[PROP_MAT[tipo]][0] == mat:
		return base
	var k := tipo + "@" + mat
	if not mat_tex.has(k):
		mat_tex[k] = recolor(base, PROP_MAT[tipo], mat)
	return mat_tex[k]


# pinta uma variação: cristal e fogo trocam de matiz; pedra troca a cor da rocha (musgo e runas ficam)
func recolor(tex: Texture2D, kind: String, mat: String) -> Texture2D:
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var hues := {"rubi": 0.985, "esmeralda": 0.36, "ametista": 0.78, "dourado": 0.12, "azul": 0.58, "verde": 0.33, "roxo": 0.8}
	var stone := {"marmore": [Color(0.97, 0.95, 0.92), 0.7, 1.25], "arenito": [Color(0.9, 0.72, 0.48), 1.0, 1.1],
		"obsidiana": [Color(0.42, 0.34, 0.58), 1.3, 0.65], "bronze": [Color(0.85, 0.58, 0.3), 1.0, 1.05], "jade": [Color(0.5, 0.85, 0.62), 1.0, 1.0]}
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a < 0.02:
				continue
			if kind == "cristal":
				# só os tons azul-ciano do cristal mudam
				if c.s > 0.15 and absf(c.h - 0.53) < 0.16:
					c.h = hues.get(mat, c.h)
					if mat == "dourado":
						c.s = minf(1.0, c.s * 1.1)
			elif kind == "tecido":
				# pano vermelho
				if c.s > 0.4 and (c.h < 0.05 or c.h > 0.93):
					c.h = {"azul": 0.6, "verde": 0.33, "roxo": 0.78, "dourado": 0.12}.get(mat, c.h)
			elif kind == "metal":
				# dourado vira prata ou bronze (as gemas azuis ficam)
				if c.h > 0.07 and c.h < 0.2 and c.s > 0.3:
					if mat == "prata":
						c.s *= 0.08
						c.v = minf(1.0, c.v * 1.02)
					elif mat == "bronze":
						c.h = 0.065
						c.s = minf(1.0, c.s * 1.05)
						c.v *= 0.85
			elif kind == "arcano":
				# chama e cristais roxos (a pedra escura, pouco saturada, fica como está)
				if c.h > 0.68 and c.h < 0.93 and (c.s > 0.58 or (c.v > 0.5 and c.s > 0.35)):
					c.h = {"azul": 0.58, "verde": 0.36, "vermelho": 0.985, "dourado": 0.12}.get(mat, c.h)
			elif kind == "fogo":
				# chama: laranja/amarelo forte e claro
				if c.s > 0.35 and c.v > 0.55 and (c.h < 0.17 or c.h > 0.97):
					c.h = hues.get(mat, c.h)
			else:
				var s: Array = stone.get(mat, [])
				if s.is_empty():
					continue
				# rocha = pouco saturada; quanto mais cinza, mais muda
				var k := clampf(1.0 - (c.s - 0.18) / 0.34, 0.0, 1.0)
				if c.s > 0.2 and c.h > 0.17 and c.h < 0.45:
					k = 0.0   # musgo e folhas ficam verdes
				if k <= 0.0:
					continue
				var lum := pow(c.get_luminance(), float(s[1])) * float(s[2])
				var tc: Color = s[0]
				var nc := Color(clampf(tc.r * lum, 0, 1), clampf(tc.g * lum, 0, 1), clampf(tc.b * lum, 0, 1), c.a)
				c = c.lerp(nc, k)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# lê o mapa e monta os obstáculos, a escala da ilha e as luzes
func load_arena(n: String = "") -> String:
	if n != "":
		map_name = n
	obstacles.clear()
	obs_draw.clear()
	CH.clear(self)
	if prop_tex.is_empty():
		load_props()
	var f := FileAccess.open(map_path(map_name), FileAccess.READ)
	if f == null:
		map_info = {"obstaculos": []}
		setup_map_look()
		set_map_scale(1.0)
		return "Falta o arquivo %s (arena fica sem obstáculos)" % map_path(map_name)
	var js := JSON.new()
	if js.parse(f.get_as_text()) != OK:
		set_map_scale(1.0)
		return "%s: erro na linha %d (%s)" % [map_path(map_name), js.get_error_line(), js.get_error_message()]
	if typeof(js.data) != TYPE_DICTIONARY:
		return "%s: formato inválido" % map_path(map_name)
	map_info = js.data
	for o in map_info.get("obstaculos", []):
		if typeof(o) == TYPE_DICTIONARY:
			convert_old_prop(o)
	setup_map_look()
	set_map_scale(clampf(float(map_info.get("escala", 1.0)), 0.5, 3.0))
	CH.load_from(self, map_info)
	for o in map_info.get("obstaculos", []):
		if typeof(o) != TYPE_DICTIONARY:
			continue
		add_obstacle_from(o)
	add_map_blocks()
	return ""


# cenário pronto: "bloqueios" são retângulos [x, y, largura, altura] em pixels da imagem
# (pilares, tochas e paredes desenhados no fundo) que bloqueiam sem desenhar nada por cima
func add_map_blocks() -> void:
	if map_bg_tex == null:
		return
	var e := float(map_info.get("fundo_escala", 1.0)) * map_scale
	var c := v2(map_info.get("fundo_centro", []), map_bg_tex.get_size() * 0.5)
	for b in map_info.get("bloqueios", []):
		if b is Array and b.size() >= 4:
			obstacles.append(Rect2(CENTER + (Vector2(float(b[0]), float(b[1])) - c) * e, Vector2(float(b[2]), float(b[3])) * e))


func add_obstacle_from(o: Dictionary) -> void:
	convert_old_prop(o)
	var tipo := str(o.get("tipo", "rochas_musgo"))
	var info: Dictionary = PROP_INFO.get(tipo, {})
	var l := float(o.get("largura", info.get("largura", 40)))
	var a := float(o.get("profundidade", info.get("profundidade", 30)))
	var r := Rect2(CENTER.x + float(o.get("x", 0)) - l * 0.5, CENTER.y + float(o.get("y", 0)) - a * 0.5, l, a)
	var solid := bool(o.get("solido", info.get("solido", true)))
	if solid:
		obstacles.append(r)
	var mat := str(o.get("material", ""))
	var luz := str(o.get("luz", info.get("luz", "")))
	if mat != "" and not o.has("luz") and str(info.get("luz", "")) != "":
		luz = MAT_LUZ.get(mat, luz)
	obs_draw.append({"r": r, "h": float(o.get("altura", 40)), "tipo": tipo, "solido": solid,
		"escala": clampf(float(o.get("escala", info.get("escala", 1.0))), 0.2, 5.0), "luz": luz, "mat": mat, "plano": bool(info.get("plano", false))})
	if luz != "" and LIGHT_COLS.has(luz) and map_lights.size() < 24:
		var big := clampf(float(o.get("escala", 1.0)), 0.5, 2.5)
		map_lights.append([r.get_center().x, r.end.y - 6.0, 140.0 * big, 0.6, LIGHT_COLS[luz], "tocha" if luz == "laranja" else "cristal"])


# a ilha inteira cresce em volta do centro (o símbolo dourado fica sempre em CENTER)
func set_map_scale(k: float) -> void:
	map_scale = k
	RAD = BASE_RAD * k
	BG_POS = CENTER + (BASE_BG_POS - CENTER) * k
	BG_SIZE = BASE_BG_SIZE * k
	map_lights.clear()
	map_emit.clear()
	if map_bg_tex != null:
		# cenário pronto: imagem, elipse e luzes vêm do JSON (em pixels da imagem)
		var e := float(map_info.get("fundo_escala", 1.0)) * k
		var c := v2(map_info.get("fundo_centro", []), map_bg_tex.get_size() * 0.5)
		BG_POS = CENTER - c * e
		BG_SIZE = map_bg_tex.get_size() * e
		RAD = v2(map_info.get("area", []), Vector2(600, 330)) * e
		map_emit.clear()
		for m in map_info.get("emissores", []):
			if m is Dictionary:
				var at := CENTER + (Vector2(float(m.get("x", 0)), float(m.get("y", 0))) - c) * e
				map_emit.append({"tipo": str(m.get("tipo", "brilho")), "p": at, "w": float(m.get("w", 60)) * e,
					"h": float(m.get("h", 200)) * e, "cor": str(m.get("cor", "agua")), "acc": randf()})
		for L in map_info.get("luzes", []):
			if not L is Array or L.size() < 3 or map_lights.size() >= 18:
				continue
			var at := CENTER + (Vector2(float(L[0]), float(L[1])) - c) * e
			var cn := str(L[2])
			var big := float(L[3]) if L.size() > 3 else 1.0
			map_lights.append([at.x, at.y, 130.0 * big * sqrt(e), 0.7 if cn == "laranja" else 0.55, LIGHT_COLS.get(cn, Color.WHITE), "tocha" if cn == "laranja" else "cristal"])
	else:
		for L in LIGHTS:
			var q: Array = L.duplicate()
			var at := CENTER + (Vector2(L[0], L[1]) - CENTER) * k
			q[0] = at.x
			q[1] = at.y
			q[2] = float(L[2]) * sqrt(k)
			map_lights.append(q)
	CH.after_scale(self)


const EMIT_COLS := {"agua": [Color(0.86, 0.95, 1.0), Color(0.6, 0.82, 1.0)], "lava": [Color(1.0, 0.62, 0.2), Color(1.0, 0.85, 0.4)],
	"areia": [Color(0.93, 0.78, 0.5), Color(0.78, 0.6, 0.36)]}

# partículas do cenário: gotas, respingos e névoa nas cachoeiras (água, lava ou areia) e brilhos nos cristais
func map_particles(dt: float) -> void:
	if map_emit.is_empty():
		return
	for m in map_emit:
		var p: Vector2 = m["p"]
		if m["tipo"] == "cachoeira":
			var cs: Array = EMIT_COLS.get(m["cor"], EMIT_COLS["agua"])
			var w: float = m["w"]
			var h: float = m["h"]
			m["acc"] += dt * clampf(w / 3.0, 8.0, 34.0)
			while m["acc"] >= 1.0:
				m["acc"] -= 1.0
				var x: float = p.x + randf_range(-0.5, 0.5) * w
				if m["cor"] == "lava":
					# brasas subindo da lava que cai
					fx.parte({"x": x, "y": p.y + randf() * h, "vx": randf_range(-12, 12), "vy": randf_range(-70, -30),
						"life": randf_range(0.8, 1.6), "col": cs[randi() % 2], "size": randf_range(2.0, 3.5), "grav": -10.0})
				else:
					# gota caindo pela cachoeira
					fx.parte({"x": x, "y": p.y + randf() * h * 0.3, "vx": randf_range(-6, 6), "vy": randf_range(60, 120),
						"life": randf_range(0.5, 0.9), "col": cs[randi() % 2], "size": randf_range(2.0, 3.0), "grav": 420.0})
				if randf() < 0.35:
					# respingo / névoa na beirada de cima
					var c0: Color = cs[0]
					fx.parte({"x": p.x + randf_range(-0.6, 0.6) * w, "y": p.y + randf_range(-4, 10), "vx": randf_range(-20, 20), "vy": randf_range(-26, -8),
						"life": randf_range(0.5, 1.0), "col": Color(c0.r, c0.g, c0.b, 0.8), "size": randf_range(3.0, 5.0), "grav": 30.0})
		else:
			m["acc"] += dt * 3.0
			while m["acc"] >= 1.0:
				m["acc"] -= 1.0
				var col: Color = LIGHT_COLS.get(m["cor"], Color.WHITE)
				fx.parte({"x": p.x + randf_range(-18, 18), "y": p.y + randf_range(-30, 16), "vx": randf_range(-6, 6), "vy": randf_range(-30, -14),
					"life": randf_range(0.9, 1.6), "col": col.lightened(0.35), "size": randf_range(2.0, 3.0), "grav": -4.0})


func v2(a, def: Vector2) -> Vector2:
	if a is Array and a.size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return def


# fundo, cor do céu, tom da luz, sombra das nuvens e partículas do clima de cada mapa
func setup_map_look() -> void:
	map_bg_tex = null
	var fundo := str(map_info.get("fundo", ""))
	if fundo != "":
		if not map_bg_cache.has(fundo):
			map_bg_cache[fundo] = load_png("res://assets/arena/fundo_%s.png" % fundo)
		map_bg_tex = map_bg_cache[fundo]
	var cl: Dictionary = map_info.get("clima", {}) if map_info.get("clima", {}) is Dictionary else {}
	map_fill = Color.html(str(cl.get("cor_fundo", "#0d0d12")))
	if atmos != null:
		atmos.set_kind(str(cl.get("particula", "ilha")))
	if island_mat != null:
		var tl: Array = cl.get("tom", [1.06, 1.01, 0.93]) if cl.get("tom", []) is Array and cl.get("tom", []).size() >= 3 else [1.06, 1.01, 0.93]
		island_mat.set_shader_parameter("sun_tint", Vector3(float(tl[0]), float(tl[1]), float(tl[2])))
		island_mat.set_shader_parameter("cloud_strength", float(cl.get("nuvens", 0.6)))


func reload_balance() -> void:
	if not render3d:
		var aerr := load_arena()
		if aerr != "":
			print(aerr)
	var err := load_balance()
	var cerr := load_cards()
	if err == "" and cerr != "":
		err = cerr
	if err == "":
		fx.banner("BALANCEAMENTO RECARREGADO", Color(0.5, 1.0, 0.6), 24, 1.4, 120.0)
		sfx.play("ultready", -6.0)
	else:
		fx.banner("ERRO NO balance.json", Color(1, 0.4, 0.35), 26, 2.5, 120.0)
		msg = err
		print(err)
		sfx.play("block")


func gv(key: String, def: float) -> float:
	return float(BAL.get("geral", {}).get(key, def))


func sk(m, key: String) -> Dictionary:
	if m.cls == "sirius" and m.sirius_forma == 1:   # Raijin: a mesma tecla, outra skill (C continua a de sempre)
		var R: Dictionary = BAL["sirius"]["raijin"]
		if R.has(key):
			return R[key]
	return BAL.get(m.cls, {}).get("skills", {}).get(key, {})


# poção e buffs de mapa (balance.json; blocos "pocao" e "buffs")
func pocao_cfg() -> Dictionary:
	return BAL.get("pocao", {})


func buffs_cfg() -> Dictionary:
	return BAL.get("buffs", {})


# Evento ligável na sala (meteoro, baú, buffs): o dono decide, o anfitrião valida
# e manda sala_cfg para todos. Fora de sala (solo) tudo ligado, como sempre foi.
func evento_ligado(chave: String) -> bool:
	if net != null and (net.in_match or net.role == "host") and not net.sala_cfg.is_empty():
		return SALA.evento_ligado(net.sala_cfg, chave)
	return true


func projeteis_cfg() -> Dictionary:
	if _proj_cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/projeteis.json")) if FileAccess.file_exists("res://data/projeteis.json") else null
		_proj_cfg = d if d is Dictionary else {}
	return _proj_cfg


# Origem visual e física do tiro: mão/arma à frente e ao lado do tronco, nunca
# o centro do corpo. Números em data/projeteis.json.
func origem_tiro(m: Fighter, a: float) -> Vector2:
	var cfg := projeteis_cfg()
	var lados: Dictionary = cfg.get("origem_lado_por_classe", {})
	var lado := float(lados.get(m.cls, cfg.get("origem_lado_px", 9.0)))
	# Nyxar alterna as mãos a cada orbe; os demais usam a mão da arma.
	if m.cls == "dk":
		var vez := int(m.get_meta("orbe_mao", 0))
		m.set_meta("orbe_mao", vez + 1)
		if vez % 2 == 1:
			lado = -lado
	var frente := Vector2(cos(a), sin(a))
	return Vector2(m.x, m.y) + frente * float(cfg.get("origem_frente_px", 24.0)) + Vector2(-frente.y, frente.x) * lado


# dispara um "skill shot" a partir dos números do balance.json (veja o _LEIA lá dentro)
func shoot(m: Fighter, S: Dictionary, a: float, look: Dictionary = {}, src: String = "") -> void:
	# Mira de verdade no instante do disparo: m.f pode estar preso pela trava da
	# animação anterior. Se a skill pediu uma direção perto da mira (tiro normal),
	# usa o ponto do mouse/alvo do bot; direção intencional longe da mira fica.
	var cfg := projeteis_cfg()
	var alvo := Vector2(m.ax, m.ay)
	var mira_a := a
	if alvo.distance_to(Vector2(m.x, m.y)) >= float(cfg.get("mira_distancia_minima_px", 24.0)):
		var candidato := atan2(alvo.y - m.y, alvo.x - m.x)
		if absf(adiff(candidato, a)) <= deg_to_rad(float(cfg.get("mira_diferenca_maxima_graus", 35.0))):
			mira_a = candidato
	# Um disparo = um projétil. Bônus de cartas são expressos em perfuração,
	# tamanho, velocidade e dano, nunca em instâncias adicionais.
	var extra := {"bonus": float(S.get("bonus_distancia", 0.0)), "pierce": int(S.get("perfura", 0)),
		"bounce": int(S.get("quica", 0)), "chain": int(S.get("salta", 0)), "homing": deg_to_rad(float(S.get("teleguiado", 0.0))),
		"accel": float(S.get("aceleracao", 0.0)), "kb": float(S.get("empurrao", 0.0)), "stun": float(S.get("atordoa", 0.0)),
		"cold": float(S.get("frio", 0.0)), "slow": float(S.get("lentidao", 0.0)), "src": src,
		"bloqueia_proj": bool(S.get("bloqueia_projeteis", false))}
	extra.merge(look, true)
	if m.cls == "arc":
		extra["conjuro"] = COMBATE.nova_conjuracao_lyra(m)
	if not m.mods.is_empty():
		extra["bounce"] += int(modv(m, "quica"))
		extra["pierce"] += int(modv(m, "perfura"))
	# só desenho: quanto as cartas aumentaram o tiro (Bolhas Gigantes...). Vai no snapshot junto com o tiro.
	extra["tam_carta"] = 1.0 + modv(m, "tamanho_projetil")
	extra["alvo_x"] = alvo.x
	extra["alvo_y"] = alvo.y
	extra["corrigir_mira"] = alvo.distance_to(Vector2(m.x, m.y)) >= float(cfg.get("mira_distancia_minima_px", 24.0)) and absf(adiff(mira_a, a)) <= deg_to_rad(float(cfg.get("mira_diferenca_maxima_graus", 35.0)))
	var quantidade := maxi(1, int(S.get("quantidade", 1)))
	var espalhamento := float(S.get("espalhamento", 0.0))
	for desloc in proj_visual.angulos(quantidade, espalhamento):
		var extra_i := extra.duplicate()
		extra_i["quantidade"] = quantidade
		spawn_proj(m, mira_a + desloc, float(S.get("velocidade", 600.0)) * (1.0 + modv(m, "velocidade_projetil")),
				float(S.get("alcance", 500.0)) * (1.0 + modv(m, "alcance")), float(S.get("raio", 6.0)) * (1.0 + modv(m, "tamanho_projetil")),
				float(S.get("dano", 5.0)), extra_i)


# ---------------------------------------------------------------- times
func alive(m) -> bool:
	return m != null and m.hp > 0.0

func enemies(m) -> Array:
	# observador fantasma não é alvo de ninguém: sem personagem nenhum
	return P.filter(func(o): return o.team != m.team and o.hp > 0.0 and not (adm_fantasma and o == P[0]) and o.no_plano(m))


func _tem_inimigo(m: Fighter) -> bool:
	for o: Fighter in P:
		if o.team != m.team and o.hp > 0.0 and not (adm_fantasma and o == P[0]) and o.no_plano(m):
			return true
	return false

func is_ally(m) -> bool:
	# relativo a quem a tela assiste: morto assistindo um inimigo, o time dele é o "seu"
	return P.size() > 0 and m.team == visao_time()

# o evento envolve o jogador? (efeitos fortes como câmera lenta e tremor só nesses casos no 3x3)
func near_player(a, b = null) -> bool:
	return mode == "1x1" or a == P[0] or b == P[0]

# atenuação de som pela distância até o jogador (no 3x3 tem muita coisa acontecendo)
# Som por distância: dB pela distância (m) até o seu herói, curva em data/audio.json.
# Longe demais (corte_m) devolve SOM_MUDO e o sfx.gd nem toca o som.
const SOM_MUDO := -80.0
var _audio_cfg := {}


func audio_cfg() -> Dictionary:
	if _audio_cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json")) if FileAccess.file_exists("res://data/audio.json") else null
		_audio_cfg = d if d is Dictionary else {"distancia": {}}
	return _audio_cfg


static func db_por_metros(d_m: float, cfg: Dictionary) -> float:
	var pontos: Array = cfg.get("pontos_m", [[3.0, 0.0], [8.0, -6.0], [13.0, -14.0], [20.0, -24.0]])
	if d_m >= float(cfg.get("corte_m", 26.0)):
		return SOM_MUDO
	if pontos.is_empty() or d_m <= float(pontos[0][0]):
		return float(pontos[0][1]) if not pontos.is_empty() else 0.0
	for i in range(1, pontos.size()):
		var a: Array = pontos[i - 1]
		var b: Array = pontos[i]
		if d_m <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (d_m - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0])))
	return float(pontos[pontos.size() - 1][1])


func dist_db(x: float, y: float) -> float:
	if P.is_empty():
		return 0.0
	return db_por_metros(hyp(x - P[0].x, y - P[0].y) / 24.0, audio_cfg().get("distancia", {}))


func style_le(le: LineEdit, size: int, bg: bool) -> void:
	var sb: StyleBox = StyleBoxEmpty.new()
	if bg:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.05, 0.05, 0.09, 0.92)
		flat.border_color = Color(0.94, 0.7, 0.29)
		flat.set_border_width_all(2)
		flat.content_margin_left = 10.0
		flat.content_margin_right = 10.0
		sb = flat
	for k in ["normal", "focus", "read_only"]:
		le.add_theme_stylebox_override(k, sb)
	le.add_theme_font_size_override("font_size", size)
	le.add_theme_color_override("font_color", Color.WHITE)
	le.add_theme_color_override("caret_color", Color(0.94, 0.7, 0.29))
	le.add_theme_color_override("font_placeholder_color", Color(0.7, 0.72, 0.82, 0.7))


func build_text_inputs() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	le_chat = LineEdit.new()
	style_le(le_chat, 15, true)
	le_chat.max_length = 100
	le_chat.placeholder_text = UICHAT.placeholder(self)
	var entrada := UICHAT.entrada_rect(UICHAT.painel_partida(self))
	le_chat.position = entrada.position
	le_chat.size = entrada.size
	le_chat.text_submitted.connect(_on_chat_submit)
	le_chat.visible = false
	ui_layer.add_child(le_chat)
	# caixa para digitar um número no painel ADM
	le_adm = LineEdit.new()
	style_le(le_adm, 12, true)
	le_adm.max_length = 12
	le_adm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le_adm.text_submitted.connect(_on_adm_submit)
	le_adm.focus_exited.connect(func(): adm_cancel_edit())
	le_adm.visible = false
	ui_layer.add_child(le_adm)
	sync_text_inputs()


# monta a tela de login nova numa camada própria, por cima do jogo (interface/tela_login.gd)
func montar_tela_login() -> void:
	login_layer = CanvasLayer.new()
	login_layer.layer = 2
	add_child(login_layer)
	tela_login = TELA_LOGIN.new(self)
	login_layer.add_child(tela_login)
	login_layer.hide(); if not headless and not render3d: _tela_inicial_logo()  # força abrir() também na primeira exibição, antes do auto-login
	sync_text_inputs()


# monta as telas modulares numa camada própria, por cima do jogo (só aparecem no estado delas)
func montar_telas() -> void:
	telas_layer = CanvasLayer.new()
	telas_layer.layer = 3
	add_child(telas_layer)
	tela_selecao = TELA_SELECAO.new(self)
	# na partida 3D a tela de loading já está aberta desde antes (arena3d/jogo_base.gd): usa a mesma
	if tela_versus == null:
		tela_versus = TELA_VERSUS.new(self)
		tela_versus.mouse_filter = Control.MOUSE_FILTER_IGNORE   # clique e ESPAÇO do versus: main.gd (_input)
		tela_versus.visible = false
		telas_layer.add_child(tela_versus)
	tela_versus.g = self
	tela_fim = TELA_FIM.new(self)
	for t in [tela_selecao, tela_fim]:
		t.visible = false
		telas_layer.add_child(t)
	sync_telas()


func sync_telas() -> void:
	if telas_layer == null:
		return
	var sel := state == "selecao" and not pause_open
	if sel and not tela_selecao.visible:
		tela_selecao.olhando = ""
	tela_selecao.visible = sel
	var vs: bool = state in ["vs", "rede"] or tela_versus.segurar   # "rede" = esperando a sala carregar
	if vs and not tela_versus.visible:
		tela_versus.abrir()
	tela_versus.visible = vs
	tela_fim.visible = state == "fim"


# começa a tela de carregamento versus: monta as etapas reais deste PC (mapa já lido + heróis da partida)
func iniciar_versus() -> void:
	if not render3d or carga_partida == null:
		carga_partida = CARREGAMENTO.new()
		carga_partida.montar(self, [my_cls] + ally_cls + foe_cls)
	vs_hit = false
	sync_telas()
	tela_versus.atualizar_dados()
	vs_t = (Time.get_ticks_msec() - tela_versus.aberta_ms) / 1000.0 if render3d else 0.0   # o tempo mínimo conta desde que a tela apareceu


## Regras do carregamento (data/versus_layout.json -> regras): tempo mínimo e máximo na tela.
func versus_regra(chave: String, padrao: float) -> float:
	if tela_versus != null:
		return float(tela_versus.L.get("regras", {}).get(chave, padrao))
	return padrao


func versus_pronto() -> bool:
	if carga_partida != null and not carga_partida.pronto():
		return false
	if net.role == "host" and net.in_match:
		return net.todos_carregados()
	return true


## ESPAÇO ou clique no versus: só começa quando tudo carregou de verdade.
func versus_pular() -> void:
	if state == "vs" and vs_t > 0.6 and not net.is_client_match() and versus_pronto():
		start_round()


# mostra a tela de login só no estado "login" (e esconde enquanto as configurações estão abertas)
func sync_text_inputs() -> void:
	if login_layer == null:
		return
	var on_login := state == "login"
	var estava := login_layer.visible
	login_layer.visible = on_login and not pause_open
	if on_login and not estava and login_layer.visible:
		tela_login.abrir()


# idioma trocou nas configurações: a tela de login refaz os textos dos campos
func update_pass_hint() -> void:
	if tela_login != null:
		tela_login._atualizar_dicas()



func chat_painel() -> Rect2:
	return UICHAT.painel_lobby(self) if state == "hub" and lan_open else UICHAT.painel_partida(self)


func open_chat(canal := "") -> void:
	UICHAT.tocar(self)
	chat_config_open = false
	chat_aviso_msg = {}
	chat_aviso_ate = 0.0
	UICHAT.selecionar(self, canal if canal != "" else chat_tab)
	chat_open = true
	chat_scroll = 0
	if P.size() > 0:
		P[0].aim = ""
	le_chat.text = ""
	le_chat.placeholder_text = UICHAT.placeholder(self)
	UICHAT.aplicar_layout(self)
	le_chat.visible = true
	le_chat.grab_focus()


func close_chat() -> void:
	chat_open = false
	chat_config_open = false
	chat_slider_ativo = ""
	chat_resize_ativo = ""
	chat_aviso_msg = {}
	chat_aviso_ate = 0.0
	if le_chat != null:
		le_chat.visible = false
		le_chat.release_focus()


## Console admin: crase + /admin. Saint supremo; admin/moderador via Supabase.
func admin_email() -> String:
	var e: String = supabase.email_online() if supabase != null else ""
	if e == "" and accounts != null and acc_name != "":
		e = str(accounts.email_of(acc_name)).strip_edges().to_lower()
	return e

func admin_cargo_atual() -> String:
	return ADMINC.cargo_efetivo(acc_name, admin_cargo_servidor, admin_email())

func admin_tem_cargo() -> bool:
	return acc_name != "" and admin_cargo_atual() != ""

func admin_online() -> bool:
	return supabase != null and supabase.configurado() and supabase.logado_online()

func admin_offline_local() -> bool:
	# Sem internet: Saint ou conta em data/adm.json neste PC abre painel local.
	# Online continua valendo cargo do servidor, jogador comum nunca entra.
	return not admin_online() and (ADMINC.eh_saint(acc_name, admin_email()) or PRG.is_adm(acc_name))

func admin_pode_abrir() -> bool:
	return bool(settings.get("modo_admin", true)) and (admin_offline_local() or (admin_cargo_atual() != "" and admin_online()))

func admin_atualizar_cargo() -> void:
	if not admin_online():
		admin_cargo_servidor = ""
		is_adm = ADMINC.eh_saint(acc_name, admin_email())
		return
	var r: Dictionary = await supabase.meu_cargo()
	if bool(r.get("ok", false)):
		admin_cargo_servidor = String(r.get("cargo", ""))
	is_adm = admin_cargo_atual() in ["saint", "admin"]
	if not admin_pode_abrir():
		admin_console_aberto = false

func admin_saida(linhas: Array, origem: String) -> void:
	for l in linhas:
		admin_linhas.append(String(l))
		if origem == "chat":
			net.add_chat("", String(l), "sistema", [multiplayer.get_unique_id()] if net.role != "" else [])
	while admin_linhas.size() > 120:
		admin_linhas.pop_front()
	queue_redraw()

func admin_salvar() -> void:
	accounts.save_profile(acc_name, prof)
	if admin_online():
		supabase.salvar_progresso(prof.duplicate(true), accounts.get_title(acc_name))

func admin_executar(texto: String, origem: String) -> void:
	var cargo := admin_cargo_atual()
	if cargo == "" and admin_offline_local():
		cargo = "saint" if ADMINC.eh_saint(acc_name, admin_email()) else "admin"
	if cargo == "" or (not admin_online() and not admin_offline_local()):
		if origem == "chat":
			admin_saida(["Comando indisponivel."], origem)
		return
	var analise: Dictionary = ADMINC.analisar(texto)
	var cmd := String(analise.get("comando", ""))
	# Validacao no servidor quando possivel: atualiza cargo antes de agir.
	if not admin_online() and cmd in ["gold", "item", "cargos", "amigos"]:
		admin_saida(["Offline: comando de servidor indisponivel. Use ajuda, status, obs e balance."], origem)
		return
	if admin_online() and cmd in ["gold", "item", "cargos", "hub", "obs", "balance"]:
		await admin_atualizar_cargo()
		cargo = admin_cargo_atual()
		if cargo == "":
			admin_saida(["Sem permissao (cargo nao confirmado no servidor)."], origem)
			return
	prof["gold"] = accounts.gold_of(acc_name)
	var gold_antes := int(prof["gold"])
	var ctx := {"cargo": cargo, "online": admin_online(), "offline_local": admin_offline_local(), "amigos": party.size(), "loja_aberta": false}
	var r: Dictionary = ADMINC.executar(texto, acc_name, prof, ctx)
	if bool(r.get("alterou", false)):
		var delta := int(prof.get("gold", gold_antes)) - gold_antes
		if delta != 0:
			accounts.add_gold(acc_name, delta)
		admin_salvar()
	admin_saida(r.get("linhas", []), origem)
	match String(r.get("acao", "")):
		"fechar":
			admin_console_aberto = false
		"limpar":
			admin_linhas.clear()
		"cargos":
			await admin_cargos(r.get("args", []), origem)
		"hub":
			admin_hub(r.get("args", []), origem)
		"obs":
			admin_obs(r.get("args", []), origem)
		"balance":
			admin_balance(r.get("args", []), origem)
	queue_redraw()

func admin_cargos(args: Array, origem: String) -> void:
	if admin_cargo_atual() != "saint":
		admin_saida(["Somente Saint gerencia cargos."], origem)
		return
	var sub := String(args[0]).to_lower() if not args.is_empty() else "listar"
	if sub in ["listar", "lista"]:
		var r: Dictionary = await supabase.cargos_listar()
		if not bool(r.get("ok", false)):
			admin_saida(["Cargos indisponiveis no servidor: " + String(r.get("erro", ""))], origem)
			return
		var linhas := ["Cargos (Saint e supremo, nao listado):"]
		for c in r.get("cargos", []):
			linhas.append("%s - %s" % [String(c.get("nome", "?")), String(c.get("cargo", "?"))])
		if linhas.size() == 1:
			linhas.append("(nenhum admin/moderador)")
		admin_saida(linhas, origem)
		return
	if sub in ["adicionar", "add"] and args.size() == 3 and String(args[2]).to_lower() in ["admin", "moderador"]:
		var r2: Dictionary = await supabase.cargo_definir(String(args[1]), String(args[2]).to_lower())
		admin_saida([String(r2.get("msg", "")) if bool(r2.get("ok", false)) else "Falhou no servidor: " + String(r2.get("erro", ""))], origem)
		return
	if sub in ["remover", "remove"] and args.size() == 2:
		var r3: Dictionary = await supabase.cargo_definir(String(args[1]), "")
		admin_saida([String(r3.get("msg", "")) if bool(r3.get("ok", false)) else "Falhou no servidor: " + String(r3.get("erro", ""))], origem)
		return
	admin_saida(["Uso: cargos listar | cargos adicionar <nome> <admin|moderador> | cargos remover <nome>"], origem)

func admin_hub(args: Array, origem: String) -> void:
	if args.is_empty() or String(args[0]).to_lower() in ["listar", "lista"]:
		var linhas := ["hub <id> [heroi] - acoes do antigo painel do lobby:"]
		for b in UIHA.buttons(self):
			linhas.append("%s - %s" % [String(b[0]), String(b[1])])
		admin_saida(linhas, origem)
		return
	if args.size() > 1:
		hadm_hero = maxi(0, ORDER.find(String(args[1])))
	UIHA.press(self, String(args[0]))
	admin_saida([hadm_msg if hadm_msg != "" else "hub: " + String(args[0])], origem)

func admin_obs(args: Array, origem: String) -> void:
	if args.is_empty() or String(args[0]).to_lower() in ["listar", "lista"]:
		var linhas := ["obs <id> - observador da partida:"]
		for b in UIA.buttons():
			linhas.append("%s - %s" % [String(b[0]), String(b[1])])
		for t in UIA.obs_toggles():
			linhas.append("%s - %s" % [String(t[0]), String(t[1])])
		admin_saida(linhas, origem)
		return
	var oid := String(args[0]).to_lower()
	if oid in ["bots", "observar_bots", "partida_bots"]:
		admin_observar_bots(origem)
		return
	if oid == "zoom_atual":
		adm_msg = "Zoom atual: %d%%" % adm_zoom_pct()
	elif not adm_obs_acao(oid):
		adm_action(oid)
	admin_saida([adm_msg if adm_msg != "" else "obs: " + String(args[0])], origem)

func admin_observar_bots(origem: String) -> void:
	# Partida local so de bots para observar: entra fantasma, zoom livre,
	# heroi fora de alvo e sem input. Nunca em sala online.
	if net != null and net.playing():
		admin_saida(["Observador de bots e local, nao entra em sala online."], origem)
		return
	mode = "ffa"
	ffa_n = maxi(ffa_n, 6)
	foe_cls.clear()
	pick_teams()
	admin_console_aberto = false
	adm_observar_bots_pendente = true
	begin()
	adm_entrar_fantasma()
	adm_obs_sem_fog = true
	admin_saida(["Partida de bots em observador fantasma. WASD voa, Espaco sobe, Ctrl desce, rodinha zoom."], origem)

func admin_balance(args: Array, origem: String) -> void:
	if args.is_empty() or String(args[0]).to_lower() in ["listar", "lista"]:
		var linhas := ["balance <campo> <valor> | balance salvar:"]
		for f in UIA.field_list(self):
			var fid := String(f.get("id", f.get("campo", ""))) if f is Dictionary else String(f)
			linhas.append("%s = %s" % [fid, str(UIA.get_field(self, fid))])
		admin_saida(linhas, origem)
		return
	if String(args[0]).to_lower() == "salvar":
		adm_save_balance()
		admin_saida([adm_msg if adm_msg != "" else "Balance salvo."], origem)
		return
	if args.size() == 2 and String(args[1]).is_valid_float():
		UIA.set_field(self, String(args[0]), float(args[1]))
		admin_saida(["%s = %s (balance salvar para gravar)" % [String(args[0]), String(args[1])]], origem)
		return
	admin_saida(["Uso: balance listar | balance <campo> <valor> | balance salvar"], origem)

func _on_chat_submit(t: String) -> void:
	UICHAT.tocar(self)
	var analise: Dictionary = UICHAT.analisar(t, chat_tab, chat_alvo)
	if not analise.get("ok", false):
		if str(analise.get("erro", "")) != "":
			net.add_chat("", str(analise["erro"]), "sistema", [multiplayer.get_unique_id()] if net.role != "" else [])
			UICHAT.selecionar(self, "sistema")
			le_chat.grab_focus()
		return
	var canal := str(analise["canal"])
	var alvo := str(analise.get("alvo", ""))
	var msg_txt := str(analise["texto"])
	UICHAT.selecionar(self, canal)
	if canal == "sussurro":
		chat_alvo = alvo
	var na_sala: bool = state == "hub" and lan_open
	le_chat.text = ""
	if na_sala:
		le_chat.grab_focus()
	else:
		le_chat.release_focus()
		UICHAT.tocar(self)
	if t.strip_edges().to_lower().begins_with("/admin"):
		chat_tab = "sistema"
		admin_executar(t, "chat")
		le_chat.grab_focus()
		return
		le_chat.grab_focus()
	if net.playing() or (na_sala and net.role != ""):
		net.send_chat(msg_txt, canal, alvo)
		return
	if state == "hub" and not na_sala:
		UIH.UICITY.on_chat(self, msg_txt)
		return
	net.chat_local_jogador(canal, msg_txt, alvo, f_name if f_name != "" else "Você", P[0].team if P.size() > 0 else -1)
	if canal == "geral" and P.size() >= 2:
		say(P[0], msg_txt)
		if randf() < 0.6:
			bot_reply_t = randf_range(0.8, 1.8)


func say(m: Fighter, t: String) -> void:
	m.say = t
	m.say_t = SAY_TIME
	sfx.play("chat", -6.0, 1.3 if m == P[0] else 0.9)


func draw_bubble(m: Fighter, is_player: bool) -> void:
	if m.say_t <= 0.0 or m.say == "":
		return
	var f := ThemeDB.fallback_font
	var fs := 13
	var tw := minf(f.get_string_size(m.say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 220.0)
	var lines := f.get_multiline_string_size(m.say, HORIZONTAL_ALIGNMENT_LEFT, 220.0, fs)
	var w := tw + 18.0
	var h := maxf(24.0, lines.y + 10.0)
	var pop := 1.0 + 0.25 * maxf(0.0, 1.0 - (SAY_TIME - m.say_t) * 8.0)
	var a := minf(1.0, m.say_t * 2.0)
	var base := head(m.x, m.y, 98.0 + m.z)
	screen_begin()
	var r := Rect2(base.x - w * 0.5 * pop, base.y - h * pop, w * pop, h * pop)
	var bg := Color(1, 1, 1, 0.94 * a) if is_player else (Color(0.9, 0.95, 1, 0.94 * a) if is_ally(m) else Color(1, 0.92, 0.9, 0.94 * a))
	var fg := Color(0.08, 0.08, 0.12, a)
	# balão comprado no Mercado da cidade
	var bs: Dictionary = UIH.UICITY.equipped(self, "balao") if is_player and m == P[0] else {}
	if not bs.is_empty():
		bg = UIH.UICITY.item_col(bs)
		bg.a = 0.94 * a
		if bg.get_luminance() < 0.5:
			fg = Color(1, 0.95, 0.88, a)
	draw_rect(r, bg)
	draw_rect(r, Color(0, 0, 0, 0.8 * a), false, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - 6, r.end.y), Vector2(base.x + 6, r.end.y), Vector2(base.x, r.end.y + 8)]), bg)
	draw_multiline_string(f, Vector2(r.position.x + 9.0 * pop, r.position.y + 17.0 * pop), m.say, HORIZONTAL_ALIGNMENT_LEFT, 220.0 * pop, int(fs * pop), -1, fg)
	world_begin()


# ---------------------------------------------------------------- conta / nome do personagem
const LOGIN_DX := 222.0
var logo_tex: Texture2D
var marca_tex: Texture2D


func load_png(path: String) -> Texture2D:
	# no jogo publicado o PNG solto não existe (só o importado): tentar abrir gerava um erro por imagem
	var solto := ProjectSettings.globalize_path(path)
	var img: Image = Image.load_from_file(solto) if FileAccess.file_exists(solto) else null
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(path):
		return load(path)
	return null


# Geometria da engrenagem do hub mora em interface/hub/cabecalho.gd (28x28,
# separada do perfil e de sair da conta). Clique nela só abre configurações.
func gear_rect() -> Rect2:
	return UIH.CABECALHO.gear_rect()


func open_settings() -> void:
	# A engrenagem do hub passa pela regra antes de chegar aqui. Login e
	# pausa chamam direto e seguem abrindo configurações do mesmo jeito.
	pause_open = true
	pause_page = "config"
	sfx.play("click")


func logout_rect() -> Rect2:
	return Rect2(800.0, 14.0, 140.0, 30.0)

# login deu certo (tela_login.gd chama com o nome da conta): carrega a conta e vai para o lobby
func _conta_online_confirmada(n: String) -> bool:
	return supabase != null and supabase.logado_online() and str(supabase.perfil.get("nome", "")).to_lower() == n.to_lower()


func entrar_conta(n: String) -> void:
	if not headless and supabase != null and bool(supabase.config.get("ligado", true)) and not _conta_online_confirmada(n):
		SESSAO.encerrar()
		tela_login._msg(tela_login.erro_tx("sessao_online_necessaria"), "erro")
		return
	f_name = accounts.display_name(n)
	acc_name = f_name
	PRG.load_all()
	is_adm = PRG.is_adm(acc_name)
	admin_atualizar_cargo()
	acc_title = accounts.get_title(f_name)
	favs = accounts.get_favs(f_name)
	res_text = ""
	# fase de testes ligada (data/testers.json): a conta ganha o título Alpha/Beta Tester para sempre
	var ph := PRG.tester_phase()
	if PRG.TESTER_TITLES.has(ph) and accounts.mark_tester(acc_name, ph):
		unlocks.append("Novo título: " + str(PRG.TESTER_TITLES[ph]))
		unlock_t = 3.5
	go_hub()
	sync_text_inputs()
	_reabrir_conta_online(acc_name)

# "Lembrar de mim" também volta para a conta online (correio, progresso), sem travar a entrada
func _reabrir_conta_online(n: String) -> void:
	if supabase == null or not await supabase.ao_entrar_conta(n):
		return
	admin_atualizar_cargo()
	if acc_name == n and state == "hub":
		prof = accounts.get_profile(acc_name)
		UIH.recarregar_conta(self)

func logout() -> void:
	SESSAO.encerrar()
	# a cidade e o grupo são da conta: zera para a próxima
	net.leave()
	lan_open = false
	for k in ["le", "adm_le", "lan_ip", "lan_chat"]:
		if city.has(k) and is_instance_valid(city[k]):
			city[k].queue_free()
	city = {}
	party = []
	hub_tab = "jogar"
	logout_confirm = false
	navegacao_hub.sincronizar(hub_tab, logout_confirm)
	hadm_open = false
	hadm_acc = ""
	acc_name = ""
	admin_cargo_servidor = ""
	admin_console_aberto = false
	admin_linhas.clear()
	is_adm = false
	acc_title = ""
	UIH.NUCLEO_GUILD.limpar(self)
	favs = []
	# sair da conta = esquecer a senha lembrada (e o entrar automático) neste computador
	accounts.forget()
	if supabase != null:
		supabase.sair()
	f_name = ""
	state = "login"
	sync_text_inputs()

# câmera da arena 2D: segue o jogador, puxando um pouco para o inimigo mais próximo
# ---------------------------------------------------------------- espectador pós-morte
# Caiu no 3x3 ou no Caos: a câmera assiste um lutador vivo e a FOG é a dele, igualzinha
# (moita, parede, alcance de visão e zona pelo time de quem você assiste, visao_time()).
# Troca com clique, Tab, setas ou os botões na faixa de baixo. Começa no aliado vivo
# (3x3 e duplas) ou em quem te derrubou. É só ponto de vista local: não manda nada para
# a rede, o snapshot continua o mesmo e o anfitrião não precisa validar nada.
func assistindo() -> bool:
	return state == "play" and mode in ["ffa", "3x3", "runas"] and P.size() > 1 and P[0].hp <= 0.0


# partida de time: espectador só assiste aliado, para não virar ghosting
func spect_modo_time() -> bool:
	if mode in ["3x3", "runas"]:
		return true
	if mode != "ffa" or not ffa_duplas or P.is_empty():
		return false
	# Sala personalizada liga ffa_duplas mesmo com cores unicas (equipe de um
	# so, para placar/meta por equipe). Sem aliado de verdade nao e partida de
	# time para o espectador: assiste os vivos, como no Caos solo. Com aliado
	# (vivo ou morto), continua so aliado, sem ghosting para o inimigo.
	for i in range(1, P.size()):
		if P[i].team == P[0].team:
			return true
	return false


# quem dá para assistir agora: vivos permitidos, menos você, na ordem da partida.
# Em time, só aliado vivo. No Caos solo, qualquer vivo, sempre com a fog dele.
func spect_vivos() -> Array:
	var vivos: Array = []
	for i in range(1, P.size()):
		if P[i].hp > 0.0 and (not spect_modo_time() or P[i].team == P[0].team):
			vivos.append(i)
	return vivos


func spect_target() -> Fighter:
	if P.is_empty():
		return null
	if not assistindo():
		spect_idx = -1
		return P[0]
	var vivos := spect_vivos()
	if spect_idx in vivos:
		return P[spect_idx]
	# alvo morreu, ficou proibido ou ainda não escolheu. Em time, nunca cai
	# para inimigo: sem aliado vivo, fica no seu corpo caído, sem fog inimiga.
	spect_idx = -1
	if spect_modo_time():
		spect_idx = int(vivos[0]) if not vivos.is_empty() else -1
	elif alive(last_killer) and last_killer in P and last_killer != P[0] and last_killer.hp > 0.0:
		spect_idx = P.find(last_killer)
	if spect_idx < 0 and not spect_modo_time():
		spect_idx = int(vivos[0]) if not vivos.is_empty() else -1
	return P[spect_idx] if spect_idx >= 0 else P[0]


# troca quem você assiste: dir 1 próximo, -1 anterior, dando a volta na lista de vivos
func trocar_espectador(dir: int) -> Fighter:
	if not assistindo():
		return spect_target()
	var vivos := spect_vivos()
	if vivos.is_empty():
		return P[0]
	var atual := vivos.find(spect_idx)
	if atual < 0:
		spect_target()
		atual = vivos.find(spect_idx)
	spect_idx = int(vivos[posmod(atual + dir, vivos.size())])
	sfx.play("click", -8.0, 1.2)
	return P[spect_idx]


# de quem são os olhos da tela agora: você vivo, ou quem você assiste morto.
# Câmera, fog, moita, parede, seta fora da tela e cores de time leem daqui,
# para a tela ser exatamente a do assistido, sem vazar o que ele não vê.
func visao_quem() -> Fighter:
	if P.is_empty():
		return null
	if not assistindo():
		spect_idx = -1   # renasceu ou rodada novo: esquece quem estava assistindo
		return P[0]
	return spect_target()


func visao_time() -> int:
	var quem := visao_quem()
	return quem.team if quem != null else -1


func cam_target() -> Vector2:
	if P.is_empty():
		return CENTER
	var p0: Fighter = P[0]
	if assistindo() and p0.respawn <= 1.5:
		var sp := spect_target()
		return Vector2(sp.x, sp.y - 30.0)
	var t := Vector2(p0.x, p0.y - 30.0)
	var best := INF
	var foe_p := t
	for o in P:
		if o.team != p0.team and o.hp > 0.0:
			var d := hyp(o.x - p0.x, o.y - p0.y)
			if d < best:
				best = d
				foe_p = Vector2(o.x, o.y - 30.0)
	if best < 560.0:
		t = t.lerp(foe_p, 0.3)
	# olha um pouco para onde o mouse aponta (mais campo de visão na direção da mira)
	if p0.hp > 0.0 and state == "play" and not auto_play:
		var look := Vector2(p0.ax - p0.x, p0.ay - p0.y) * 0.14
		t += look.limit_length(70.0)
	return t


func save_zoom() -> void:
	if accounts == null or (headless and accounts.path == ACC.FILE):
		return
	accounts.cf.set_value("meta", "zoom", snappedf(view_zoom_target, 0.001))
	accounts.cf.save(accounts.path)


# arena com cenário pronto: a câmera não mostra além da imagem (se a tela for maior, centraliza)
func clamp_to_bg(c: Vector2, z: float) -> Vector2:
	var vs := (scr_size if scr_size.x > 0.0 else Vector2(960, 600)) / maxf(z, 0.01)
	var h := vs * 0.5
	var out := c
	for i in range(2):
		var lo: float = BG_POS[i] + h[i]
		var hi: float = BG_POS[i] + BG_SIZE[i] - h[i]
		out[i] = (lo + hi) * 0.5 if lo > hi else clampf(c[i], lo, hi)
	return out


func update_cam(dt: float) -> void:
	# suavização exponencial: igual em 30, 60 ou 144 FPS
	cam = cam.lerp(cam_target(), 1.0 - exp(-dt * 7.0))


func snap_cam() -> void:
	cam = cam_target()


# ---------------------------------------------------------------- luz e camadas de fundo (arena 2D)
# três camadas filhas desenhadas ANTES deste nó: céu, ilha (com shader de luz) e nuvens da frente
func setup_lighting() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.006
	noise.fractal_octaves = 3
	cloud_img = noise.get_seamless_image(256, 256)
	var cloud_tex := ImageTexture.create_from_image(cloud_img)
	island_mat = ShaderMaterial.new()
	island_mat.shader = load("res://shaders/ilha.gdshader")
	island_mat.set_shader_parameter("cloud_noise", cloud_tex)
	island_mat.set_shader_parameter("center", CENTER)
	island_mat.set_shader_parameter("sun_dir", Vector2(-SUN_SHADOW.x, -1.0).normalized())
	layer_sky = make_layer(func(): draw_sky(layer_sky))
	layer_island = make_layer(func(): draw_island(layer_island))
	layer_island.material = island_mat
	layer_floor = make_layer(func(): CH.draw(self, layer_floor))
	layer_floor.material = island_mat
	layer_floor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# filtro de pixel do cenário (mundo/filtro_pixel.gd): fica logo depois do chão, antes dos heróis
	var copia := BackBufferCopy.new()   # copia a tela neste ponto: o filtro lê só o cenário
	copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	copia.show_behind_parent = true
	add_child(copia)
	filtro_px = FILTRO_PX.new()
	add_child(filtro_px)
	filtro_px.montar(self)
	# zona que fecha: depois do filtro (fica nítida) e antes dos heróis
	zona_vis = ZONA_VIS.new()
	add_child(zona_vis)
	zona_vis.montar(self)
	layer_front = make_layer(func(): draw_front_clouds(layer_front))
	# fundo da cidade (lobby) num nó próprio, com o shader de líquido na fonte
	layer_city = make_layer(func(): UIH.UICITY.draw_ground(self, layer_city))
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/liquido.gdshader")
	layer_city.material = cm
	shadow_vp = SubViewport.new()
	shadow_vp.size = Vector2i(960 / SHADOW_PIX, 600 / SHADOW_PIX)
	shadow_vp.transparent_bg = true
	shadow_vp.disable_3d = true
	shadow_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	shadow_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	shadow_canvas = Node2D.new()
	var shm := ShaderMaterial.new()
	shm.shader = load("res://shaders/sombra.gdshader")
	shadow_canvas.material = shm
	shadow_canvas.draw.connect(func(): draw_shadows(shadow_canvas))
	shadow_vp.add_child(shadow_canvas)
	add_child(shadow_vp)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.05, 0.04, 0.12, 0.3))
	g.add_point(0.55, Color(0, 0, 0, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	gt.width = 128
	gt.height = 80
	vignette_tex = gt
	update_lighting()


func make_layer(fn: Callable) -> Node2D:
	var n := Node2D.new()
	n.show_behind_parent = true
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.visible = false
	n.draw.connect(fn)
	add_child(n)
	return n


func update_lighting() -> void:
	if island_mat == null:
		return
	var t := sky_time()
	var fight := (state == "play" or state == "over" or state == "editor") and not render3d
	for n in [layer_sky, layer_island, layer_floor, layer_front]:
		n.visible = fight
		if fight:
			n.queue_redraw()
	if zona_vis != null:
		zona_vis.atualizar(self)
	if layer_city != null:
		layer_city.visible = state == "hub" and hub_tab == "cidade"
		if layer_city.visible:
			layer_city.queue_redraw()
	if shadow_canvas != null:
		shadow_canvas.visible = fight
		if fight:
			var want := Vector2i(int(ceil(scr_size.x / SHADOW_PIX)), int(ceil(scr_size.y / SHADOW_PIX)))
			if shadow_vp.size != want:
				shadow_vp.size = want
			shadow_canvas.transform = Transform2D(0.0, scale / SHADOW_PIX, 0.0, (position + scr_off) / SHADOW_PIX)
			shadow_canvas.queue_redraw()
	light_now.clear()
	var pos := PackedVector4Array()
	var cols := PackedVector4Array()
	for i in range(map_lights.size()):
		var L: Array = map_lights[i]
		var k: float = L[3]
		if L[5] == "tocha":
			k *= 0.8 + 0.12 * sin(t * 13.0 + i * 1.7) + 0.08 * sin(t * 29.0 + i)
		else:
			k *= 0.85 + 0.15 * sin(t * 2.0 + i)
		light_now.append([Vector2(L[0], L[1]), float(L[2]), k, L[4]])
		pos.append(Vector4(L[0], L[1], L[2], k))
		var c: Color = L[4]
		cols.append(Vector4(c.r, c.g, c.b, 1.0))
	island_mat.set_shader_parameter("lights", pos)
	island_mat.set_shader_parameter("lcols", cols)
	island_mat.set_shader_parameter("n_lights", map_lights.size())
	update_fluids()
	island_mat.set_shader_parameter("cloud_off", -CLOUD_DRIFT * t)


# cachoeiras do cenário ondulam e escorrem no shader da ilha (água, lava e areia com ritmos diferentes)
const FLUID_CFG := {"agua": Vector4(3.0, 2.2, 14.0, 60.0), "lava": Vector4(2.4, 0.9, 18.0, 25.0), "areia": Vector4(1.8, 1.4, 12.0, 40.0)}

func update_fluids() -> void:
	var rects := PackedVector4Array()
	var cfg := PackedVector4Array()
	if map_bg_tex != null and state in ["play", "over"]:
		for m in map_emit:
			if m["tipo"] == "cachoeira" and rects.size() < 8:
				var p: Vector2 = m["p"]
				rects.append(Vector4(p.x - m["w"] * 0.6, p.y - 6.0, m["w"] * 1.2, m["h"] + 12.0))
				cfg.append(FLUID_CFG.get(m["cor"], FLUID_CFG["agua"]))
	while rects.size() < 8:
		rects.append(Vector4.ZERO)
		cfg.append(Vector4.ZERO)
	island_mat.set_shader_parameter("fluids", rects)
	island_mat.set_shader_parameter("fluid_cfg", cfg)
	island_mat.set_shader_parameter("n_fluids", mini(8, 0 if map_bg_tex == null or not state in ["play", "over"] else map_emit.filter(func(m): return m["tipo"] == "cachoeira").size()))
	island_mat.set_shader_parameter("uv_per_px", Vector2.ONE / BG_SIZE if BG_SIZE.x > 0.0 else Vector2.ZERO)


# mesma conta do shader, para os personagens e obstáculos escurecerem na sombra das nuvens
func cloud_shadow(x: float, y: float) -> float:
	if cloud_img == null:
		return 0.0
	var t := sky_time()
	var u := (Vector2(x, y) - CLOUD_DRIFT * t) / 1100.0
	var w := cloud_img.get_width()
	var h := cloud_img.get_height()
	var px := int(fposmod(u.x, 1.0) * w) % w
	var py := int(fposmod(u.y, 1.0) * h) % h
	return smoothstep(0.47, 0.66, cloud_img.get_pixel(px, py).r)


# cor da luz num ponto do chão (multiplica o sprite)
func light_at(x: float, y: float) -> Color:
	if render3d or island_mat == null:
		return Color.WHITE
	var s := cloud_shadow(x, y) * 0.6
	var c := Color(1.06, 1.01, 0.93).lerp(Color(1.06 * 0.6, 1.01 * 0.66, 0.93 * 0.84), s)
	for L in light_now:
		var d: Vector2 = Vector2(x, y) - L[0]
		d.y *= 1.6
		var a := clampf(1.0 - d.length() / float(L[1]), 0.0, 1.0)
		if a > 0.0:
			var lc: Color = L[3]
			var k: float = a * a * float(L[2]) * 0.9
			c = Color(c.r + lc.r * k, c.g + lc.g * k, c.b + lc.b * k)
	return c


# a tela das sombras (metade da resolução) esticada por cima do chão, em coordenadas da tela
func draw_pix_shadows() -> void:
	if shadow_vp == null:
		return
	var inv := get_global_transform().affine_inverse()
	draw_set_transform_matrix(inv)
	draw_texture_rect(shadow_vp.get_texture(), screen_rect(), false, SHADOW_COL)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# todas as sombras (contato + projetada) de lutadores, bonecos e objetos, desenhadas em "ci"
# (a tela de meia resolução). Branco com alfa: o shader corta em poucos tons.
func draw_shadows(ci: CanvasItem) -> void:
	if render3d:
		return
	for ob in obs_draw:
		if ob.get("plano", false):
			continue
		var r: Rect2 = ob["r"]
		var esc: float = ob.get("escala", 1.0)
		ci.draw_set_transform(Vector2(r.get_center().x, r.end.y - 2.0), 0.0, Vector2(1.0, 0.32))
		ci.draw_circle(Vector2.ZERO, r.size.x * 0.6 * esc, Color(1, 1, 1, 0.55))
		var tex: Texture2D = obstacle_tex(ob["tipo"], ob.get("mat", ""))
		if tex != null:
			var sz := tex.get_size() * (r.size.x * 1.12 * esc / tex.get_size().x)
			shadow_shape(ci, tex, Vector2(r.get_center().x, r.end.y + 2.0), sz, false, 1.0)
	if state == "editor":
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	for m in P:
		if not body_visible(m) or not seen_by(visao_time(), m):
			continue
		var foot: float = m.y + 16.0
		if m.dummy:
			ci.draw_set_transform_matrix(Transform2D(Vector2(1, 0), SUN_SHADOW, Vector2(m.x, foot - 2.0)))
			ci.draw_rect(Rect2(-4, -70, 8, 70), Color.WHITE)
			ci.draw_circle(Vector2(0, -52), 15.0, Color.WHITE)
			ci.draw_set_transform(Vector2(m.x, foot - 4.0), 0.0, Vector2(1.0, 0.35))
			ci.draw_circle(Vector2.ZERO, 18.0, Color(1, 1, 1, 0.8))
			continue
		var fade: float = (0.55 if m.inv > 0.0 else 1.0) * (1.0 - m.z / 260.0)
		if m.hp <= 0.0 and mode in ["3x3", "ffa", "runas"]:
			fade *= clampf((m.respawn - (respawn_time(m) - 1.4)) / 0.6, 0.0, 1.0)
		ci.draw_set_transform(Vector2(m.x, foot - 4.0), 0.0, Vector2(1.0, 0.35))
		ci.draw_circle(Vector2.ZERO, 20.0 * (1.0 - m.z / 220.0), Color(1, 1, 1, 0.8 * fade))
		var stex := get_tex(m.cls, sprite_name(m))
		if stex != null:
			var ssz := stex.get_size() * (SPR_H / sprite_ref(m.cls, sprite_name(m)))
			if m.cls == "brom":
				ssz *= COLOSSUS_SIZE if m.rage_t > 0.0 else BROM_SIZE
			shadow_shape(ci, stex, Vector2(m.x + m.z * 0.4, foot - 2.0), ssz, cos(m.f) < 0.0, fade)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func shadow_shape(ci: CanvasItem, tex: Texture2D, foot: Vector2, sz: Vector2, flip: bool, alpha: float) -> void:
	ci.draw_set_transform_matrix(Transform2D(Vector2(-1.0 if flip else 1.0, 0.0), SUN_SHADOW, foot))
	ci.draw_texture_rect(tex, Rect2(-sz.x * 0.5, -sz.y, sz.x, sz.y), false, Color(1, 1, 1, alpha))


# sombra projetada de um sprite, esticada para longe do sol
func draw_cast_shadow(tex: Texture2D, foot: Vector2, sz: Vector2, flip: bool, alpha: float, lift: float = 0.0) -> void:
	var k := 1.0 - cloud_shadow(foot.x, foot.y) * 0.7
	var xf := Transform2D(Vector2(-1.0 if flip else 1.0, 0.0), SUN_SHADOW, foot + Vector2(lift * 0.4, 0.0))
	draw_set_transform_matrix(xf)
	draw_texture_rect(tex, Rect2(-sz.x * 0.5, -sz.y, sz.x, sz.y), false, Color(0.05, 0.04, 0.12, alpha * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# fundo das telas principais (hub e abas, selecao, menu): arte modular em
# assets/interface/hub/fundo-hub.png, caminho e veu em data/fundo_hub.json
var fundo_hub_cfg := {}

func draw_bg(dim: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if fundo_hub_cfg.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/fundo_hub.json")) if FileAccess.file_exists("res://data/fundo_hub.json") else null
		fundo_hub_cfg = d if d is Dictionary else {}
	draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.02, 0.03, 0.09))
	var fundo_menu: Texture2D = ui_tex(str(fundo_hub_cfg.get("arquivo", "res://assets/interface/hub/fundo-hub.png")))
	if fundo_menu != null:
		# cobre a viewport inteira (aspect expand) sem distorcer e sem borda
		var ts := fundo_menu.get_size()
		var tela := get_viewport_rect().size
		var vp := Vector2(600.0 * tela.x / maxf(1.0, tela.y), 600.0)
		var origem := Vector2((960.0 - vp.x) * 0.5, 0.0)
		var esc := maxf(vp.x / ts.x, vp.y / ts.y) * 1.02
		var tam := ts * esc
		draw_texture_rect(fundo_menu, Rect2(origem + (vp - tam) * 0.5, tam), false)
	elif bg_tex != null:
		draw_texture_rect(bg_tex, Rect2(-40, 20, 1040, 585), false)
	var veu := dim * float(fundo_hub_cfg.get("veu_escala", 0.45))
	if veu > 0.0:
		draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.02, 0.03, 0.09, veu))


func draw_island(cv: CanvasItem) -> void:
	if map_bg_tex != null and state in ["play", "over", "editor"]:
		cv.draw_rect(Rect2(BG_POS - Vector2(3000, 3000), BG_SIZE + Vector2(6000, 6000)), map_fill)
		cv.draw_texture_rect(map_bg_tex, Rect2(BG_POS, BG_SIZE), false)
		return
	if bg_tex != null and not (floor_on and floor_free):
		cv.draw_texture_rect(bg_tex, Rect2(BG_POS, BG_SIZE), false)


# escurece os cantos (por cima do mundo, por baixo da interface)
func draw_vignette() -> void:
	if vignette_tex != null:
		draw_texture_rect(vignette_tex, screen_rect(), false)


# Fora da zona no 3D: vinheta violeta pulsante nas bordas, sem cobrir o combate.
# O flash de dano a cada meio segundo continua no step_ffa.
func draw_zona_vinheta() -> void:
	# so leitura visual: regra, tamanho e dano da zona nao mudam aqui
	if state != "play" or mode not in ["ffa", "3x3"] or P.is_empty():
		return
	var m = visao_quem()
	if m == null or m.hp <= 0.0 or zone_u(m.x, m.y) <= 1.0 or vignette_tex == null:
		return
	var pulso := 0.72 + 0.28 * sin(gtime * TAU * FEEDBACK.num("zona_vinheta_pulso_hz", 1.1))
	draw_texture_rect(vignette_tex, screen_rect(), false,
		Color(1.5, 0.35, 2.4, FEEDBACK.num("zona_vinheta_alfa", 0.82) * pulso))
	UI.text(self, str(FEEDBACK.cfg().get("zona_fora_texto", "FORA DA ZONA")),
		Vector2(330, 92), 18, Color(1, 0.55, 0.75, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 300.0, true)


# ---------------------------------------------------------------- céu (fica atrás da ilha e se mexe sozinho)
func load_sky() -> void:
	for n in ["pilar", "bloco", "ilha_1", "ilha_2", "ilha_3", "nuvem_1", "nuvem_2", "nuvem_3", "nuvem_4", "nuvem_5", "nuvem_6", "nuvem_7", "nuvem_8"]:
		var path := "res://assets/arena/%s.png" % n
		if ResourceLoader.exists(path):
			sky_tex[n] = load(path)
	# nuvens: [camada, x inicial, y na tela, escala, velocidade px/s]
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(22):
		var layer := 0 if i < 9 else (1 if i < 17 else 2)
		sky_clouds.append({
			"layer": layer,
			"tex": "nuvem_%d" % (rng.randi_range(1, 8)),
			"x": rng.randf_range(0.0, 2400.0),
			"y": rng.randf_range(-40.0, 620.0) if layer < 2 else rng.randf_range(0.0, 140.0),
			"s": [0.55, 0.85, 1.25][layer] * rng.randf_range(0.8, 1.2),
			"v": [5.0, 11.0, 18.0][layer] * rng.randf_range(0.8, 1.25),
		})


func sky_time() -> float:
	return Time.get_ticks_msec() / 1000.0


# desenhado em coordenadas da tela; a câmera mexe as camadas devagar (parallax)
func draw_sky(cv: CanvasItem) -> void:
	cv.draw_set_transform_matrix(transform.affine_inverse())
	var top := Color(0.27, 0.49, 0.8)
	var mid := Color(0.52, 0.7, 0.92)
	var low := Color(0.78, 0.84, 0.95)
	cv.draw_polygon(PackedVector2Array([Vector2(-400, -300), Vector2(1360, -300), Vector2(1360, 330), Vector2(-400, 330)]), PackedColorArray([top, top, mid, mid]))
	cv.draw_polygon(PackedVector2Array([Vector2(-400, 330), Vector2(1360, 330), Vector2(1360, 900), Vector2(-400, 900)]), PackedColorArray([mid, mid, low, low]))
	var off := cam - CENTER
	var t := sky_time()
	# raios de sol
	for k in range(4):
		var x0 := 760.0 + k * 70.0 - off.x * 0.05
		cv.draw_colored_polygon(PackedVector2Array([Vector2(x0, -10), Vector2(x0 + 40.0, -10), Vector2(x0 - 220.0, 600), Vector2(x0 - 300.0, 600)]), Color(1, 0.97, 0.85, 0.035 + 0.015 * sin(t * 0.6 + k)))
	draw_cloud_layer(cv, 0, off, t)
	# ilhas flutuantes ao fundo
	var isl := [["ilha_2", Vector2(40, 40), 0.75, 0.18], ["ilha_3", Vector2(250, 120), 0.6, 0.12], ["ilha_3", Vector2(620, 30), 0.45, 0.08],
		["ilha_1", Vector2(700, 60), 0.85, 0.22], ["ilha_3", Vector2(900, 300), 0.5, 0.1], ["ilha_2", Vector2(-60, 360), 0.5, 0.1]]
	for it in isl:
		if not sky_tex.has(it[0]):
			continue
		var tex: Texture2D = sky_tex[it[0]]
		var sc: float = it[2]
		var p: Vector2 = it[1] - off * float(it[3]) + Vector2(0.0, sin(t * 0.5 + it[1].x) * 5.0)
		cv.draw_texture_rect(tex, Rect2(p, tex.get_size() * sc), false, Color(0.88, 0.92, 1.0, 0.95))
	draw_cloud_layer(cv, 1, off, t)


func draw_cloud_layer(cv: CanvasItem, layer: int, off: Vector2, t: float) -> void:
	var par: float = [0.08, 0.2, 0.0][layer]
	var span := 2400.0
	for c in sky_clouds:
		if c["layer"] != layer or not sky_tex.has(c["tex"]):
			continue
		var tex: Texture2D = sky_tex[c["tex"]]
		var sz: Vector2 = tex.get_size() * float(c["s"])
		var x: float = fposmod(float(c["x"]) + t * float(c["v"]) - off.x * par, span) - 500.0
		var y: float = float(c["y"]) - off.y * par
		var a := 0.75 if layer == 0 else 0.92
		cv.draw_texture_rect(tex, Rect2(Vector2(x, y), sz), false, Color(1, 1, 1, a))


# nuvens que passam na frente da base da ilha (escondem o corte de baixo da imagem)
func draw_front_clouds(cv: CanvasItem) -> void:
	if map_bg_tex != null:
		return   # arena fechada (floresta, gelo...): sem nuvens passando na frente
	var t := sky_time()
	var base := BG_POS.y + BG_SIZE.y - 70.0
	for c in sky_clouds:
		if c["layer"] != 2 or not sky_tex.has(c["tex"]):
			continue
		var tex: Texture2D = sky_tex[c["tex"]]
		var sz: Vector2 = tex.get_size() * float(c["s"])
		var x: float = BG_POS.x + fposmod(float(c["x"]) + t * float(c["v"]), BG_SIZE.x + 600.0) - 400.0
		cv.draw_texture_rect(tex, Rect2(Vector2(x, base + float(c["y"]) * 0.5 - sz.y * 0.5), sz), false, Color(1, 1, 1, 0.97))


func ellipse_u(x: float, y: float) -> float:
	if render3d:
		return maxf(absf(x - CENTER.x) / HALF3D.x, absf(y - CENTER.y) / HALF3D.y)
	if floor_on and floor_free:
		# forma livre: "dentro" = em cima do chão pintado
		return 0.5 if CH.has_floor(self, x, y) else 1.2
	return hyp((x - CENTER.x) / RAD.x, (y - CENTER.y) / RAD.y)


# empurra um círculo (lutador) para fora de um retângulo (obstáculo)
func push_out(m: Fighter, r: Rect2, rad: float) -> void:
	var cx := clampf(m.x, r.position.x, r.end.x)
	var cy := clampf(m.y, r.position.y, r.end.y)
	var dx := m.x - cx
	var dy := m.y - cy
	var d := hyp(dx, dy)
	if d >= rad:
		return
	if d > 0.001:
		m.x = cx + dx / d * rad
		m.y = cy + dy / d * rad
	else:
		var left := m.x - r.position.x
		var right := r.end.x - m.x
		var top := m.y - r.position.y
		var bottom := r.end.y - m.y
		var mn := minf(minf(left, right), minf(top, bottom))
		if mn == left:
			m.x = r.position.x - rad
		elif mn == right:
			m.x = r.end.x + rad
		elif mn == top:
			m.y = r.position.y - rad
		else:
			m.y = r.end.y + rad


func blocked(x: float, y: float) -> bool:
	for r in obstacles:
		if r.has_point(Vector2(x, y)):
			return true
	return false


# posição na tela de um ponto acima do lutador (barra de vida, nome, balão)
func _hud_3d(x: float, y: float, altura_m: float) -> Vector2:
	# A câmera já projeta na janela inteira. fit_screen desloca o canvas
	# da interface depois de screen_begin, então remova esse deslocamento aqui.
	return proj3d.call(x, y, altura_m) - scr_off


func head(x: float, y: float, up_px: float) -> Vector2:
	if render3d and proj3d.is_valid():
		return _hud_3d(x, y, up_px / 24.0 * 0.78)
	return transform * Vector2(x, y - up_px)


# Barra colada no eixo do tronco animado. Sem pose 3D, volta ao pivô da simulação.
func ancora_vida(m: Fighter) -> Vector2:
	if _desenhando_luta:
		if not _ancoras.has(m):
			_ancoras[m] = _projetar_vida(m)
		return _ancoras[m]
	return _projetar_vida(m)


func _projetar_vida(m: Fighter) -> Vector2:
	if render3d and ancora_pose.is_valid():
		var a: Vector2 = ancora_pose.call(m)
		if a.is_finite():
			return a
	if render3d and proj3d.is_valid():
		# Mesmo salto de _sincronizar_corpo. Folga fixa para os marcadores sob a barra.
		var altura_m := (78.0 * 0.78 + m.z * 0.6) / 24.0
		# sprite billboard fica mais alto na tela que o corpo 3D achatado a 75 graus
		var folga := 30.0 if m.cls in ["arc", "mag"] else 10.0
		return _hud_3d(m.x, m.y, altura_m) + Vector2.UP * folga
	return head(m.x, m.y, 78.0 + m.z)


## Skin do lutador neste PC (nucleo/skins_heroi.gd): dá a cor da variante nos efeitos de skill.
func _skin_de(m) -> String:
	return SKINS_HEROI.na_luta(self, m)


func centro_visual(m: Fighter) -> Vector2:
	if _desenhando_luta:
		if not _centros.has(m):
			_centros[m] = _projetar_centro(m)
		return _centros[m]
	return _projetar_centro(m)


func _projetar_centro(m: Fighter) -> Vector2:
	if render3d and centro_pose.is_valid():
		var c: Vector2 = centro_pose.call(m)
		if c.is_finite():
			return c
	return Vector2(m.x, m.y)


func screen_begin() -> void:
	draw_set_transform_matrix(transform.affine_inverse())


const FOLGA_FORA_DA_TELA := 240.0   # px em volta da tela onde a barra e o nome ainda são desenhados

## Desenho no chão com a projeção da câmara 3D linearizada no ponto (x, y) da simulação:
## exato nesse ponto (e muito perto dele), em vez da aproximação única feita junto ao herói.
func chao_local(x: float, y: float) -> void:
	draw_set_transform_matrix(transform.affine_inverse() * _chao_em(x, y))


func _chao_em(x: float, y: float) -> Transform2D:
	var o := _hud_3d(x, y, 0.0)
	var bx := (_hud_3d(x + 8.0, y, 0.0) - o) / 8.0
	var by := (_hud_3d(x, y + 8.0, 0.0) - o) / 8.0
	return Transform2D(bx, by, o - bx * x - by * y)


## Um círculo no chão com este raio (px da simulação) tem algum pedaço na tela? Na dúvida, sim.
func na_tela_chao(x: float, y: float, raio: float) -> bool:
	var t := _chao_em(x, y)
	return screen_rect().grow(raio * (t.x.length() + t.y.length()) + 60.0).has_point(t * Vector2(x, y))


func world_begin() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func clamp_point(v: Vector2) -> Vector2:
	if not (floor_on and floor_free) or render3d:
		var u := ellipse_u(v.x, v.y)
		if u > 0.94:
			v = CENTER + (v - CENTER) * (0.94 / u)
	if floor_on and not render3d:
		v = CH.nearest_walkable(self, v)
	return v

func clamp_arena(m: Fighter) -> void:
	if not (floor_on and floor_free) or render3d:
		var u := ellipse_u(m.x, m.y)
		if u > 0.96:
			var k := 0.96 / u
			m.x = CENTER.x + (m.x - CENTER.x) * k
			m.y = CENTER.y + (m.y - CENTER.y) * k
	if not floor_on or render3d:
		return
	if CH.walk_ok(self, m.x, m.y):
		m.okx = m.x
		m.oky = m.y
		return
	# saiu do chão (ou entrou na água): volta pelo eixo que ainda dá, ou para o último ponto bom
	var far := m.okx == INF or Vector2(m.x, m.y).distance_to(Vector2(m.okx, m.oky)) > CH.cell_size(self) * 3.0
	if far:
		var q := CH.nearest_walkable(self, Vector2(m.x, m.y))
		m.x = q.x
		m.y = q.y
	elif CH.walk_ok(self, m.x, m.oky):
		m.y = m.oky
	elif CH.walk_ok(self, m.okx, m.y):
		m.x = m.okx
	else:
		m.x = m.okx
		m.y = m.oky
	m.okx = m.x
	m.oky = m.y


# bot perto da beirada? (forma livre: olha se tem chão um pouco à frente em volta)
func near_edge(x: float, y: float) -> bool:
	if floor_on and floor_free and not render3d:
		for d in [Vector2(70, 0), Vector2(-70, 0), Vector2(0, 50), Vector2(0, -50)]:
			if not CH.walk_ok(self, x + d.x, y + d.y):
				return true
		return false
	return ellipse_u(x, y) > 0.8


# ---------------------------------------------------------------- utilidades
func hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)

func adiff(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


# numeros do feedback de combate, data/feedback_combate.json
func feedback_cfg() -> Dictionary:
	return FEEDBACK.cfg()


# X de acerto na mira do jogador, chamado por combate/impacto.gd
func registrar_acerto(abate: bool) -> void:
	acerto_x_t = FEEDBACK.num("acerto_x_s", 0.22)
	acerto_x_abate = abate

# primeiro inimigo vivo (ou qualquer inimigo); no 1x1 é o oponente
func foe(m: Fighter) -> Fighter:
	for o in P:
		if o.team != m.team and o.hp > 0.0:
			return o
	for o in P:
		if o.team != m.team:
			return o
	return m

# Texto flutuante sobre o lutador. meta (opcional): "fonte" identifica quem causou
# (atacante + habilidade, montado em combate/impacto.gd) e "critico" marca o crítico.
# Números do mesmo alvo e da mesma fonte somam numa janela curta (0,30 s entre golpes,
# 0,55 s desde o primeiro). Fontes diferentes ocupam vagas fixas em grade de tela
# (3 colunas x 2 linhas, no máximo 6 por alvo), então não se sobrepõem nem com zoom.
func ft(t: Fighter, s: String, c: Color, sz: int = 15, life: float = 0.8, meta: Dictionary = {}) -> void:
	var centro := centro_visual(t)
	if not is_finite(centro.x) or not is_finite(centro.y):
		centro = Vector2(t.x, t.y)
	var numero := s.trim_suffix("!").is_valid_int() or (s.begins_with("+") and s.substr(1).is_valid_int())
	var critico := numero and bool(meta.get("critico", false))
	var sinal := "+" if s.begins_with("+") else ""
	var fonte := str(meta.get("fonte", str(c)))
	if numero:
		sz = clampi(sz, 14, 28 if critico else 24)
		for tx in txt:
			if tx.get("dono", 0) != t.get_instance_id() or not tx.get("numero", false):
				continue
			var nasc := float(tx.get("nasc", gtime - (float(tx.get("life", life)) - float(tx["t"]))))
			var ultimo := float(tx.get("ultimo", nasc))
			if str(tx.get("fonte", "")) != fonte or bool(tx.get("critico", false)) != critico or str(tx.get("sinal", "")) != sinal:
				continue
			if gtime - ultimo > 0.30 or gtime - nasc > 0.55:
				continue
			var total := int(str(tx["s"]).trim_prefix("+").trim_suffix("!")) + int(s.trim_prefix("+").trim_suffix("!"))
			var exclamacao := critico or (sinal == "" and total >= 180) or s.ends_with("!") or str(tx["s"]).ends_with("!")
			tx["s"] = sinal + str(total) + ("!" if exclamacao else "")
			if critico:
				tx["c"] = c
			elif sinal == "" and total >= 180:
				tx["c"] = Color(1, 0.82, 0.3, c.a)
			else:
				tx["c"] = c
			tx["sz"] = clampi(maxi(int(tx["sz"]), 14 + int(sqrt(float(total)) * 0.55) + (4 if critico else 0)), 14, 28 if critico else 24)
			tx["t"] = maxf(float(tx["t"]), minf(life, 0.5))
			tx["ultimo"] = gtime
			tx["x"] = centro.x   # somou: ancora no dono de novo, nao no ponto velho
			tx["y"] = centro.y - 50.0
			tx["gy"] = centro.y
			return
	while txt.size() >= 24:
		txt.pop_front()
	var vagas := [Vector2(0, -18), Vector2(-56, -20), Vector2(56, -20), Vector2(-56, -58), Vector2(56, -58), Vector2(0, -62)]   # linha de baixo acima da barra e do nome
	var vaga := -1
	var desloc := Vector2.ZERO
	if numero:
		var ocupadas := {}
		for tx in txt:
			if tx.get("dono", 0) == t.get_instance_id():
				if tx.get("numero", false) and int(tx.get("slot", -1)) >= 0:
					ocupadas[int(tx["slot"])] = tx
				elif not tx.get("numero", false):
					tx["oy"] = minf(float(tx.get("oy", 0.0)), -96.0)   # rótulo sobe para fora da grade
		if ocupadas.size() >= vagas.size():
			# grade cheia: o número mais antigo (de preferência não crítico) sai
			var velho = null
			for tx in ocupadas.values():
				if velho == null or (bool(velho.get("critico", false)) and not bool(tx.get("critico", false))) or (bool(tx.get("critico", false)) == bool(velho.get("critico", false)) and float(tx.get("ultimo", 0.0)) < float(velho.get("ultimo", 0.0))):
					velho = tx
			ocupadas.erase(int(velho["slot"]))
			txt.erase(velho)
		for i in range(vagas.size()):
			if not ocupadas.has(i):
				vaga = i
				desloc = vagas[i]
				break
	else:
		for tx in txt:
			if tx.get("dono", 0) == t.get_instance_id() and tx.get("numero", false):
				desloc = Vector2(0, -96)
				break
	var desloc_x := 0.0 if numero else randf_range(-6.0, 6.0)
	txt.append({"pop": float(meta.get("pop", 0.20)), "dono_ref": t, "desloc_x": desloc_x,
		"x": centro.x + desloc_x, "y": centro.y - 50.0, "gy": centro.y, "s": s, "c": c, "t": life, "life": life,
		"sz": sz, "vx": 0.0 if numero else randf_range(-10.0, 10.0), "vy": -46.0 if numero else -56.0,
		"dono": t.get_instance_id(), "numero": numero, "slot": vaga, "ox": desloc.x, "oy": desloc.y,
		"fonte": fonte, "critico": critico, "sinal": sinal, "nasc": gtime, "ultimo": gtime})

func get_tex(cls: String, nm: String) -> Texture2D:
	var k := cls + "/" + nm
	if not texs.has(k):
		var path := "res://assets/%s/%s.png" % [cls, nm]
		# herói sem idle.png (ex.: Vesper, quadros por lado): retratos usam o 1º quadro do "idle"
		if not ResourceLoader.exists(path) and FR.has(cls) and FR[cls].has("idle"):
			var idl = FR[cls]["idle"]
			path = "res://assets/%s/%s.png" % [cls, idl[0] if idl is Array else idl]
		if not ResourceLoader.exists(path):
			path = "res://assets/%s/selecao.png" % cls
		texs[k] = load(path) if ResourceLoader.exists(path) else null
	return texs[k]

func set_sp(m: Fighter, frames: Array, t: float) -> void:
	m.seq = frames
	m.seq_t = t
	m.seq_left = t
	m.seq_hit = -1.0   # o add_area/spawn_proj logo em seguida diz quando o golpe acerta

func cur(m: Fighter, maxd: float) -> Vector2:
	var dx := m.ax - m.x
	var dy := m.ay - m.y
	var d := maxf(1.0, hyp(dx, dy))
	var k := minf(1.0, maxd / d)
	return clamp_point(Vector2(m.x + dx * k, m.y + dy * k))

# vida do herói antes das cartas. Na Ascensão ela é maior para todos: data/cartas.json, config.vida_mult
func vida_base(c: String) -> float:
	return float(CLS[c]["hp"]) * (ccfg("vida_mult", 1.0) if mode == "ffa" else 1.0)


func make_fighter(c: String, x: float, bot: bool) -> Fighter:
	var m := Fighter.new()
	m.cls = c
	m.bot = bot
	m.x = x
	m.y = CENTER.y
	m.maxhp = vida_base(c)
	m.hp = m.maxhp
	m.f = PI if bot else 0.0
	m.ult = gv("ult_inicial", 30.0)
	m.ghost_hp = m.hp
	m.ax = x
	m.ay = CENTER.y
	return m


# ---------------------------------------------------------------- dano / CC
# na_hora: o número verde sobe já, sem esperar a soma dos pulsos (poção e abate)
func curar(m: Fighter, valor: float, na_hora := false) -> void:
	if SK["mori"].trava_cura(self, m):
		return   # Vigília Eterna: no piso de vida ninguém cai nem se cura
	var antes := m.hp
	if m.ferida_t > 0.0:
		valor *= 1.0 - m.ferida   # carta Ferro em Brasa e luz da Solenne: ferido cura menos
	if m.luz_cura_t > 0.0:
		valor *= 1.0 + m.luz_cura   # luz do frasco da Solenne: cura mais
	if m.cls == "mori":
		valor *= SK["mori"].fator_cura(self, m)   # Chama Teimosa acesa cura mais
	m.hp = minf(m.maxhp, antes + valor)
	boletim.somar(self, m, "cura", m.hp - antes)
	IMPACTO.numero_cura(self, m, m.hp - antes, na_hora)

func escudar(m: Fighter, valor: float) -> void:
	boletim.somar(self, m, "oferta", valor - m.escudo)
	m.escudo = valor

# `forca` = fração da velocidade que some (a mais forte vale enquanto houver lentidão)
func lentidao(t: Fighter, duracao: float, origem, forca: float = 0.5) -> void:
	if t.na_base or gtime < float(t.get_meta("rugido_ate", 0.0)):
		return
	if origem is Fighter and not t.no_plano(origem) or gtime < t.anthares_marcha_ate:
		return   # em outro plano (Duelo Real) ou na Marcha do Rei
	duracao *= CARTAS.fator_menos(modv(t, "tenacidade"))   # carta Vontade de Ferro
	var novo := t.slow <= 0.0 and t.hp > 0.0 and duracao > 0.0
	if novo:
		boletim.somar(self, origem, "cc")
	if duracao > 0.0:
		t.slow_forca = maxf(t.slow_forca, forca) if t.slow > 0.0 else forca
	STATUS.registrar(t, "slow", duracao)
	t.slow = maxf(t.slow, duracao)

func add_cold(t: Fighter, n: float, origem = null) -> void:
	COMBATE.frio(self, t, n, origem)

func cc(t: Fighter, k: String, d: float, origem = null) -> void:
	if adm_fantasma and not P.is_empty() and t == P[0]:
		return
	if origem is Fighter and not t.no_plano(origem):
		return
	COMBATE.controle(self, t, k, d, origem)

# regras em combate/combate.gd, efeitos em combate/impacto.gd
func dmg(t: Fighter, n: float, s, o: Dictionary = {}) -> Dictionary:
	if (adm_fantasma and not P.is_empty() and t == P[0]) or (s != null and not t.no_plano(s)):
		return {"aplicado": 0.0, "esquiva": false, "bloqueado": false, "parry": false, "morreu": false, "critico": false}
	var r: Dictionary = COMBATE.dano(self, t, n, s, o)
	if s != null:
		tel_balance.registrar_dano(P.find(s), str(o.get("src", "ataque")), float(r.get("aplicado", 0.0)))
	return r


# cura da skill pela fórmula do balance (fração da vida + escala x força)
func formula_cura(m: Fighter, src: String) -> float:
	return COMBATE.formula_cura(self, m, src)


# abate: K/D/A, feed de abates, sequência de abates do jogador e renascimento no 3x3
func on_death(t: Fighter, s) -> void:
	COMBATE.morte(self, t, s)
	if not net.is_client_match():
		if s != null and s is Fighter and s.bot and s.hp > 0.0 and randf() < EMOTES.num("bot_chance_abate", 0.18):
			tocar_emote(s, ["feliz", "rindo", "provocacao"][randi() % 3])
		elif t.bot and randf() < EMOTES.num("bot_chance_morte", 0.12):
			tocar_emote(t, ["chorando", "bravo", "chocado"][randi() % 3])


# conta as situações que dão títulos (só para o jogador)
func add_st(k: String, n: int = 1) -> void:
	mstats[k] = int(mstats.get(k, 0)) + n


func track_kill(t: Fighter, killer) -> void:
	var src := str(last_hit.get("src", ""))
	if t.dummy:
		return
	if mode != "treino" and not helmy_primeira_round:
		helmy_primeira_round = true
		narracao_anunciar("primeira_eliminacao")
	if t == P[0]:
		narracao_anunciar("jogador_eliminado")
	elif killer == P[0]:
		narracao_anunciar("eliminacao_jogador")
	if not net.is_client_match():
		var evento := "%s abateu %s." % [killer.pname, t.pname] if killer != null else "%s caiu." % t.pname
		if src == "zona":
			evento = "%s caiu para a zona." % t.pname
		elif src == "base":
			evento = "%s caiu na base inimiga." % t.pname
		net.add_chat("", evento, "combate")
	if killer != null and not first_blood:
		first_blood = true
		IMPACTO.som_meu(self, "primeiro_sangue", -2.0)
		if killer == P[0]:
			add_st("primeiro_sangue")
			fx.banner("PRIMEIRO SANGUE!", Color(1, 0.3, 0.3), 34, 1.2, 130.0)
	if t == P[0]:
		last_killer = killer
		if src == "zona":
			add_st("mortes_zona")
		return
	if killer != P[0]:
		return
	var me: Fighter = P[0]
	if last_killer != null and t == last_killer:
		add_st("vingancas")
		last_killer = null
		fx.banner("VINGANÇA!", Color(1, 0.5, 0.2), 30, 1.0, 130.0)
	if me.hp > 0.0 and me.hp < me.maxhp * 0.1:
		add_st("abates_sangue_frio")
	if src == "espinhos":
		add_st("abates_espinhos")
	if last_hit.get("ric", false):
		add_st("abates_ricochete")
		fx.banner("RICOCHETE!", Color(0.6, 0.95, 1.0), 28, 1.0, 130.0)
	if src == "zona":
		add_st("abates_zona")
	if gtime - last_parry_t < 2.5:
		add_st("contra_ataques")
	if src == "r":
		if gtime - last_ult_kill_t < 2.5:
			add_st("ult_multipla")
		last_ult_kill_t = gtime


# ---------------------------------------------------------------- spawns
func spawn_proj(o: Fighter, a: float, sp: float, rng: float, r: float, dm: float, extra: Dictionary = {}) -> void:
	# Convidado recebe o estado pelo snapshot; nem input, nem animação podem criar tiro local.
	if net != null and net.is_client_match():
		return
	# Um callback não pode pedir novo spawn de um disparo que já possui id.
	if extra.has("id_ativacao") or o == null or not proj_visual.reservar(o, str(extra.get("src", "")), gtime, maxi(1, int(extra.get("quantidade", 1)))):
		return
	_proj_seq += 1
	var origem := Vector2(float(extra["origem_x"]), float(extra["origem_y"])) if extra.has("origem_x") and extra.has("origem_y") else origem_tiro(o, a)
	if extra.get("corrigir_mira", false):
		a = atan2(float(extra["alvo_y"]) - origem.y, float(extra["alvo_x"]) - origem.x)
	var p := {"id": _proj_seq, "o": o, "x": origem.x, "y": origem.y, "ox": origem.x, "oy": origem.y, "vx": cos(a) * sp, "vy": sin(a) * sp,
		"dist": 0.0, "rng": rng, "r": r, "dmg": dm, "bonus": 0.0, "cold": 0.0, "pierce": false, "kb": 0.0,
		"pull": false, "stun": 0.0, "tex": "", "spin": 0.0, "tsize": 0.0, "hitsnd": "hit",
		"bounce": 0, "chain": 0, "homing": 0.0, "accel": 0.0, "slow": 0.0, "src": "",
		"col": Color.WHITE, "hit": [], "dead": false,
		# bloqueia_proj: se true, este projétil destrói os projéteis INIMIGOS que encostarem nele e continua
		# voando (use para uma "parede de vento" que bloqueia tiros). Padrão false: projéteis se atravessam.
		"bloqueia_proj": false}
	p.merge(extra, true)
	# O id e a aparência só podem vir do anfitrião, nunca de extra/VFX.
	p["id"] = _proj_seq
	p["id_ativacao"] = _proj_seq
	p["pele"] = str(SKINS_HEROI.dados(o.cls, _skin_de(o)).get("tiro_folha", PROJETEIS.pele(o.cls, str(p["src"]))))   # a skin pode ter folha própria
	p["time"] = o.team
	if p["pierce"] is bool:
		p["pierce"] = 99 if p["pierce"] else 0
	proj.append(p)
	_marcar_impacto(o, 0.0)   # projétil sai na hora


# boneco 3D (arena3d/heroi_visual_3d.gd): o 1º golpe criado no mesmo passo do set_sp
# diz quando a animação deve mostrar o impacto. Só informação de desenho: não muda regra.
func _marcar_impacto(o, delay: float) -> void:
	if o == null or not (o is Fighter):
		return
	if o.seq_left > 0.0 and o.seq_hit < 0.0 and o.seq_t - o.seq_left < 0.001:
		o.seq_hit = delay

func add_area(d: Dictionary) -> void:
	var a := {"k": "c", "x": 0.0, "y": 0.0, "a": 0.0, "r": 50.0, "arc": 0.0, "delay": 0.2, "dur": 0.0, "tick": 0.5,
		"dmg": 0.0, "stun": 0.0, "kb": 0.0, "zone": false, "cold": 0.0, "col": Color(1, 0.3, 0.25),
		"t": 0.0, "tk": 0.0, "done": false, "dead": false, "fx": "", "snd": "", "started": false, "pull": 0.0, "slow": 0.0, "end_dmg": 0.0, "end_stun": 0.0, "decal": "", "spin": 0.0}
	a.merge(d, true)
	a["r"] = float(a["r"]) * CARTAS.mult_alcance_perto(self, a)   # carta Titã: golpe de perto vai mais longe
	a["hit"] = []
	if a.get("o") != null and a["o"].cls == "arc" and not a.has("conjuro"):
		a["conjuro"] = COMBATE.nova_conjuracao_lyra(a["o"])
	if a.get("o") != null and a["o"].cls == "war" and str(a.get("src", "")) == "b" and not a.has("war_golpe"):
		a["war_golpe"] = COMBATE.novo_golpe_valeron(a["o"])
	if a.has("efx") and not fx.EFEITOS.existe(str(a["efx"])):
		push_warning("efx sem receita em data/efeitos_skill/: " + str(a["efx"]))
		a.erase("efx")   # volta para o efeito genérico: a skill nunca fica muda
	areas.append(a)
	if str(a.get("src", "")) != "explosao":   # explosão de carta não é golpe: não mexe na animação do dono
		_marcar_impacto(a.get("o"), float(a["delay"]))
	if a.has("efx"):
		fx.skill_da_area(a)   # visual e som em camadas: data/efeitos_skill/, guia docs/EFEITOS_SKILL.md
	if a["delay"] >= 0.35 and not a.has("cb") and bool(fx.EFEITOS.receita(str(a.get("efx", ""))).get("aviso_padrao", true)):
		sfx.play("riser", (-8.0 if a["o"] == P[0] else 0.0) + dist_db(a["x"], a["y"]))

func in_shape(a: Dictionary, px: float, py: float, pad: float = 14.0) -> bool:
	var dx: float = px - a["x"]
	var dy: float = py - a["y"]
	var d := hyp(dx, dy)
	if d > a["r"] + pad:
		return false
	if a["k"] == "c":
		return true
	return absf(adiff(atan2(dy, dx), a["a"])) < a["arc"] * 0.5 + 0.12


# ---------------------------------------------------------------- dash
const DASH_PRECISO_HEROIS := ["war", "arc", "mag", "dk", "brom", "ves", "daiken", "vorana", "mori", "aurelia", "gravion", "tekton"]


static func destino_dash_preciso(origem: Vector2, mouse: Vector2, alcance: float) -> Vector2:
	var delta := mouse - origem
	var dist := delta.length()
	if dist <= 0.001 or alcance <= 0.0:
		return origem
	return origem + delta * (minf(dist, alcance) / dist)


func _dash_preciso(m: Fighter) -> bool:
	return gv("dash_preciso", 1.0) > 0.5 and not P.is_empty() and m == P[0] and not m.bot and m.atlas_corrida_t < 0.0 and m.cls in DASH_PRECISO_HEROIS


func alcance_dash_preciso(m: Fighter) -> float:
	var S: Dictionary = sk(m, "s")
	if S.has("distancia"):
		return float(S.get("distancia", 0.0))
	return float(S.get("velocidade", 0.0)) * float(S.get("duracao", 0.0))


# Rastro do Nocthar em tres circulos dentro do trecho real percorrido.
# O primeiro comeca na origem e o ultimo termina no destino, sem sobrar
# comprimento alem do pouso em dash curto. Vector3 guarda x, y e raio.
static func pontos_rastro_dash(origem: Vector2, destino: Vector2, raio_maximo: float) -> Array:
	var distancia := origem.distance_to(destino)
	if distancia <= 0.001 or raio_maximo <= 0.0:
		return []
	var direcao := (destino - origem) / distancia
	var raio := minf(raio_maximo, distancia * 0.25)
	var meio := origem.lerp(destino, 0.5)
	return [
		Vector3(origem.x + direcao.x * raio, origem.y + direcao.y * raio, raio),
		Vector3(meio.x, meio.y, raio),
		Vector3(destino.x - direcao.x * raio, destino.y - direcao.y * raio, raio),
	]


# Onde um dash até o mouse para: no ponto do mouse ou no limite do alcance, nunca dentro de parede.
# Usado pelo SHIFT e por skill que também dá dash (ult da Vorana).
func medir_destino_dash(m: Fighter, alcance: float) -> Vector2:
	return medir_destino_dash_ate(m, destino_dash_preciso(Vector2(m.x, m.y), Vector2(m.ax, m.ay), alcance))


# o mesmo, para um ponto já escolhido (Mori puxado até a lanterna)
func medir_destino_dash_ate(m: Fighter, ponto: Vector2) -> Vector2:
	var destino := ponto
	# destino parede: nunca dentro de borda/obstaculo; recua pelo segmento
	var origem_dash := Vector2(m.x, m.y)
	if render3d:
		destino = destino.clamp(CENTER - HALF3D + Vector2(20.0, 20.0), CENTER + HALF3D - Vector2(20.0, 20.0))
	var destino_final := destino
	for i_dash in range(1, 25):
		var ponto_dash := origem_dash.lerp(destino_final, float(i_dash) / 24.0)
		var dentro_dash := false
		for r_dash in obstacles:
			if r_dash.grow(16.0).has_point(ponto_dash):
				dentro_dash = true
				break
		if dentro_dash:
			destino = origem_dash.lerp(destino_final, float(i_dash - 1) / 24.0)
			break
	return destino


func do_shift(m: Fighter) -> void:
	var cancel := m.lock > 0.0
	var a := m.f
	var preciso := _dash_preciso(m)
	m.dash_preciso = preciso
	if preciso and not m.bot:
		m.sx = 0.0
		m.sy = 0.0
	if preciso:
		a = atan2(m.ay - m.y, m.ax - m.x)
		var destino := medir_destino_dash(m, alcance_dash_preciso(m))
		m.dash_destino_x = destino.x
		m.dash_destino_y = destino.y
	elif m.mx != 0.0 or m.my != 0.0:
		a = atan2(m.my, m.mx)
	m.cd["s"] = CLS[m.cls]["s"] + (1.5 if cancel else 0.0)
	# dash cancela a acao em curso: mira aberta, carga, sequencia e trava saem
	m.lock = 0.0
	m.armor = maxf(0.0, float(m.get_meta("rugido_ate", 0.0)) - gtime)
	m.blk = false
	m.ch = 0.0
	m.tiro_carregado_buf = 0.0
	m.tiro_carregado_carga = 0.0
	m.fire_antes = m.fire
	m.aim = ""
	m.seq = []
	m.pushed = false
	m.seq_left = 0.0
	m.seq_hit = -1.0
	m.ghost_t = 0.0
	m.push_list = []
	m.last_cast = "s"
	if m.cls != "ves":
		revelar_na_moita(m)   # dash de dentro da moita revela (o da Vesper some: não)
	CARTAS.ao_dar_dash(self, m)   # Rastro de Pólvora: a carga fica de onde ele saiu
	SK[m.cls].shift(self, m, a)
	if preciso and m.dash > 0.0:
		# Destino medido antes da skill para Boreas, Nocthar e Vesper usarem o
		# mesmo ponto no efeito e no pouso. Dentro para exatamente no mouse,
		# alem para no limite. Duracao intacta, mortal do Daiken segue 0,40 s.
		var destino := Vector2(m.dash_destino_x, m.dash_destino_y)
		m.dvx = (destino.x - m.x) / m.dash
		m.dvy = (destino.y - m.y) / m.dash
		m.steer = false   # WASD nao curva e nao tira do destino medido


# Os ataques de cada classe ficam em herois/skills_<classe>.gd (lista em herois/herois.gd).

func spawn_ghost(m: Fighter) -> void:
	if m.cls in ["brom", "daiken"]:
		return  # dash novo sem rastro antigo
	# rastro do dash no chao, vale no 2D e no 3D, cor do heroi
	fx.sparks(m.x, m.y - 26.0, atan2(m.dvy, m.dvx) + PI, Color(1,1,1,0.9), 6, 380.0, 0.55) # dash risco branco atras corpo sem linha chao
	if render3d:
		return
	var nm := sprite_name(m)
	var t := get_tex(m.cls, nm)
	if t == null:
		return
	var ref := sprite_ref(m.cls, nm)
	fx.ghost(t, m.x, m.y + 16.0 - m.z, t.get_size() * (SPR_H / ref), cos(m.f) < 0.0, UI.CLS_COL[m.cls], 0.25)

# Efeito animado de terceiros (fx.anim). v = {"nm": nome, "w": largura, "oy": desloca y, + opções do fx.anim}
func play_vfx(v: Dictionary, x: float, y: float, extra: Dictionary = {}) -> bool:
	var o := v.duplicate()
	o.merge(extra)
	return fx.anim(o["nm"], x, y + float(o.get("oy", 0.0)), float(o.get("w", 60.0)), o)

func area_impact(a: Dictionary) -> void:
	if a.has("efx"):
		return   # a receita em camadas cuida de tudo: sem anel, faísca e som genéricos por cima
	var near := near_player(a["o"]) or hyp(a["x"] - P[0].x, a["y"] - P[0].y) < 260.0
	var col: Color = a["col"]
	col.a = 1.0
	var cx: float = a["x"]
	var cy: float = a["y"]
	if a["k"] == "f":
		cx += cos(a["a"]) * a["r"] * 0.6
		cy += sin(a["a"]) * a["r"] * 0.6
	fx.light(cx, cy + 10.0, a["r"] * 0.9, col, 0.28)
	if a.has("vfx"):
		play_vfx(a["vfx"], cx, cy, {"flip": cos(a["a"]) < 0.0} if a["k"] == "f" else {})
	match a["fx"]:
		"slash":
			fx.burst(cx, cy, col, 8, 200.0, 0.25, 2.5, 0.0, a["a"], 1.4)
			fx.sparks(cx, cy - 6.0, a["a"], col.lightened(0.3), 6, 360.0, 1.0)
		"quake":
			fx.ring(cx, cy + 10.0, a["r"] * 0.8, col, 0.4, 5.0)
			# rachaduras: pedrinhas pulando em volta
			for i in range(10):
				var ra := randf() * TAU
				var rd: float = randf_range(0.3, 0.9) * float(a["r"])
				fx.burst(cx + cos(ra) * rd, cy + sin(ra) * rd * 0.6, Color(0.55, 0.48, 0.38), 1, 60.0, 0.45, 3.0, 500.0, -PI * 0.5, 0.6)
			fx.burst(cx, cy + 8.0, Color(0.85, 0.75, 0.55), 18, 220.0, 0.5, 4.0, 300.0)
			if near:
				fx.add_shake(5.0)
				fx.stop(0.04)
		"smash":
			fx.ring(cx, cy + 10.0, a["r"], col, 0.5, 7.0)
			fx.pixel_burst(cx, cy - 6.0, col, 20, 300.0)
			fx.sparks(cx, cy - 6.0, -PI * 0.5, col.lightened(0.3), 14, 460.0, TAU)
			fx.ring(cx, cy + 10.0, a["r"] * 0.6, Color.WHITE, 0.35, 4.0)
			fx.burst(cx, cy + 8.0, Color(0.85, 0.75, 0.55), 30, 320.0, 0.6, 5.0, 350.0)
			if near:
				fx.add_shake(11.0)
				fx.stop(0.09)
	if a["snd"] != "":
		sfx.play(a["snd"], dist_db(a["x"], a["y"]))

func _area_end_generico(a: Dictionary) -> void:
	var col: Color = a["col"]
	col.a = 1.0
	fx.ring(a["x"], a["y"] + 8.0, a["r"] * 1.1, col, 0.5, 8.0)
	if not (a.has("vfx_end") and play_vfx(a["vfx_end"], a["x"], a["y"])):
		fx.sprite("spikes2", a["x"], a["y"] + 8.0 - a["r"] * 0.73, a["r"] * 2.2, 0.55)
	fx.burst(a["x"], a["y"], col, 30, 380.0, 0.6, 4.0, 200.0)
	if near_player(a["o"]) or hyp(a["x"] - P[0].x, a["y"] - P[0].y) < 260.0:
		fx.add_shake(12.0)
		fx.stop(0.1)
		fx.screen(col, 0.35)
	sfx.play("bhend", dist_db(a["x"], a["y"]))


func area_end(a: Dictionary) -> void:
	if a["end_dmg"] <= 0.0:
		return
	if not a.has("efx"):   # com receita em camadas, o fim é a fase "saida" dela
		_area_end_generico(a)
	for tg in enemies(a["o"]):
		if in_shape(a, tg.x, tg.y, corpo(tg) - 4.0):
			dmg(tg, a["end_dmg"], a["o"], {"stun": a["end_stun"], "kb": 450.0, "ka": atan2(tg.y - a["y"], tg.x - a["x"]), "snd": "", "src": a.get("src", ""), "conjuro": a.get("conjuro", 0), "war_golpe": a.get("war_golpe", 0)})
			if a.has("efx"):
				fx.skill_acerto(str(a["efx"]), a["o"], tg, fx.opcoes_area(a))

func area_ambient(a: Dictionary) -> void:
	if a.has("efx"):
		return
	var col: Color = a["col"]
	col.a = 1.0
	if not a["started"]:
		a["started"] = true
		if a["r"] >= 60.0:
			fx.ring(a["x"], a["y"], a["r"], col, 0.5, 6.0)
			if near_player(a["o"]):
				fx.add_shake(4.0)
		var vl := a.has("vfx_loop") and play_vfx(a["vfx_loop"], a["x"], a["y"], {"loop": a["dur"]})
		if a["fx"] == "blackhole":
			fx.sprite("swirl1", a["x"], a["y"], a["r"] * 1.7, a["dur"], 0.0, 3.0, 0.0, true, 0.85)
			if not vl:
				fx.sprite("orb", a["x"], a["y"] - 6.0, 64.0, a["dur"], 0.0, 2.0, 0.25)
		if a["snd"] != "":
			sfx.play(a["snd"], dist_db(a["x"], a["y"]))
	var ang := randf() * TAU
	var rr: float = a["r"] * sqrt(randf())
	var px: float = a["x"] + cos(ang) * rr
	var py: float = a["y"] + sin(ang) * rr * 0.6
	if a["fx"] == "rain":
		fx.burst(px, py - 110.0, Color(0.85, 1.0, 0.6), 1, 60.0, 0.22, 2.0, 1500.0, PI * 0.5, 0.1)
		if randf() < 0.3:
			fx.burst(px, py, col, 2, 80.0, 0.2, 2.0)
	elif a["fx"] == "zone":
		fx.burst(px, py, Color(0.8, 0.95, 1.0), 1, 20.0, 0.9, 2.5, -30.0)
	elif a["fx"] == "shadow":
		fx.burst(px, py, Color(0.55, 0.25, 0.85), 1, 25.0, 0.7, 3.0, -50.0)
	elif a["fx"] == "blackhole":
		for i in range(3):
			var ga := randf() * TAU
			var gx: float = a["x"] + cos(ga) * a["r"] * 1.5
			var gy: float = a["y"] + sin(ga) * a["r"] * 1.1
			fx.parte({"x": gx, "y": gy, "vx": (a["x"] - gx) * 2.4, "vy": (a["y"] - gy) * 2.4,
				"life": 0.42, "col": Color(0.7, 0.4, 1.0), "size": 3.0, "grav": 1.0})


# ---------------------------------------------------------------- update de um lutador
func upd(m: Fighter, dt: float) -> void:
	vez_de(m)
	if m.duelo_com == null:
		if m.has_meta("an_volta"):
			SK["anthares"].voltar_ao_mapa(self, m)
		_passo_lutador(m, dt)
		return
	# Duelo Real é outro plano: para quem está nele o cenário não existe (nem parede, nem pedra)
	var cenario := [obstacles, obstacles_tiro]
	obstacles = []
	obstacles_tiro = []
	_passo_lutador(m, dt)
	obstacles = cenario[0]
	obstacles_tiro = cenario[1]


func _passo_lutador(m: Fighter, dt: float) -> void:
	sfx.bias = dist_db(m.x, m.y)
	var ox := m.x
	var oy := m.y
	var haste := 1.0 + modv(m, "recarga")
	for k in m.cd:
		m.cd[k] = maxf(0.0, m.cd[k] - dt * (haste + modv(m, "recarga_dash" if k == "s" else "recarga_" + k)))
	step_charges(m, dt)
	# Aion tem passo próprio todo quadro (passiva, histórico, canalização, áreas temporais)
	if m.cls == "aion":
		SK["aion"].passo(self, m, dt)
	if m.cls == "atlas":
		SK["atlas"].passo(self, m, dt)   # passiva Placas do Firmamento
	if m.cls == "mori":
		SK["mori"].passo(self, m, dt)   # guarda, Jazigo, Elo e Vigília andam mesmo com ele atordoado
	if m.cls == "gravion":
		SK["gravion"].passo(self, m)   # lâminas, corte da Atração e arremesso andam também no meio do dash
	if m.cls == "tekton":
		SK["tekton"].passo(self, m)   # obeliscos, linhas, viagem e pirâmide andam mesmo com ele atordoado
	if m.cls == "anthares":
		SK["anthares"].passo(self, m)   # espetado, brasa e o fim do duelo andam mesmo com ele atordoado
	if m.duelo_com != null:
		SK["anthares"].passo_duelo(self, m)   # vale para o rival também, de qualquer herói
	if m.cls == "aurelia":
		SK["aurelia"].passo(self, m, dt)   # Égide, ult e a queda do salto andam também no meio do dash
	if m.cls == "sirius":
		SK["sirius"].passo(self, m, dt)   # energia, forma, carga da Lança, rastro e feixe andam mesmo com ele atordoado
	if m.cls == "solenne":
		SK["solenne"].passo(self, m, dt)   # canos, frasco e a carga da ult andam mesmo com ela atordoada
	if modv(m, "regeneracao") > 0.0 and m.hp > 0.0:
		curar(m, m.maxhp * modv(m, "regeneracao") * dt)
	elif modv(m, "regeneracao") < 0.0 and m.hp > 1.0:
		# cartas malditas: sangra devagar, mas nunca mata (para em 1 de vida)
		m.hp = maxf(1.0, m.hp + m.maxhp * modv(m, "regeneracao") * dt)
	CARTAS.passo(self, m, dt)
	if m.regen_t > 0.0 and m.hp > 0.0:
		curar(m, m.maxhp * m.regen * dt)
	var invis_antes: float = m.invis_t
	# um por um, sem procurar o campo pelo nome: são 26 contagens por lutador em todo passo
	if m.lock != 0.0:
		m.lock = maxf(0.0, m.lock - dt)
	if m.stun != 0.0:
		m.stun = maxf(0.0, m.stun - dt)
	if m.root != 0.0:
		m.root = maxf(0.0, m.root - dt)
	if m.frz != 0.0:
		m.frz = maxf(0.0, m.frz - dt)
	if m.slow != 0.0:
		m.slow = maxf(0.0, m.slow - dt)
	if m.inv != 0.0:
		m.inv = maxf(0.0, m.inv - dt)
	if m.armor != 0.0:
		m.armor = maxf(0.0, m.armor - dt)
	if m.imm != 0.0:
		m.imm = maxf(0.0, m.imm - dt)
	if m.blk_t != 0.0:
		m.blk_t = maxf(0.0, m.blk_t - dt)
	if m.combo_t != 0.0:
		m.combo_t = maxf(0.0, m.combo_t - dt)
	if m.pd != 0.0:
		m.pd = maxf(0.0, m.pd - dt)
	if m.seq_left != 0.0:
		m.seq_left = maxf(0.0, m.seq_left - dt)
	if m.flash != 0.0:
		m.flash = maxf(0.0, m.flash - dt)
	if m.mark_t != 0.0:
		m.mark_t = maxf(0.0, m.mark_t - dt)
	if m.reveal_t != 0.0:
		m.reveal_t = maxf(0.0, m.reveal_t - dt)
	if m.escudo_t != 0.0:
		m.escudo_t = maxf(0.0, m.escudo_t - dt)
	if m.buff_dano_t != 0.0:
		m.buff_dano_t = maxf(0.0, m.buff_dano_t - dt)
	if m.buff_vel_t != 0.0:
		m.buff_vel_t = maxf(0.0, m.buff_vel_t - dt)
	if m.regen_t != 0.0:
		m.regen_t = maxf(0.0, m.regen_t - dt)
	if m.invis_t != 0.0:
		m.invis_t = maxf(0.0, m.invis_t - dt)
	if m.aion_marcado_t != 0.0:
		m.aion_marcado_t = maxf(0.0, m.aion_marcado_t - dt)
	if m.ves_marcado_t != 0.0:
		m.ves_marcado_t = maxf(0.0, m.ves_marcado_t - dt)
	if m.lyra_marca_t != 0.0:
		m.lyra_marca_t = maxf(0.0, m.lyra_marca_t - dt)
	if m.recuo_t != 0.0:
		m.recuo_t = maxf(0.0, m.recuo_t - dt)
	if m.boreas_ritmo_t != 0.0:
		m.boreas_ritmo_t = maxf(0.0, m.boreas_ritmo_t - dt)
	if m.ferida_t != 0.0:
		m.ferida_t = maxf(0.0, m.ferida_t - dt)
	if m.luz_cura_t != 0.0:
		m.luz_cura_t = maxf(0.0, m.luz_cura_t - dt)
	if m.luz_fraco_t != 0.0:
		m.luz_fraco_t = maxf(0.0, m.luz_fraco_t - dt)
	if m.boreas_ritmo_t <= 0.0:
		m.boreas_ritmo = 0   # Boreas parou de atacar: a passiva Ritmo Glacial recomeça
	for id in m.status_flash.keys():
		m.status_flash[id] = maxf(0.0, float(m.status_flash[id]) - dt)
	if invis_antes > 0.0 and m.invis_t <= 0.0 and not P.is_empty() and m == P[0]:
		sfx.play("ves_invisivel", -4.0, 1.5)  # voltou a aparecer
	if m.escudo_t <= 0.0:
		m.escudo = 0.0
	m.anim += dt
	if m.hp > 0.0:
		m.dead_t = 0.0
	if m.rage_t > 0.0:
		m.rage_t = maxf(0.0, m.rage_t - dt)
		if m.rage_t <= 0.0:
			if m == P[0]:
				sfx.play("block", -6.0, 0.7)
	if m.ghost_d > 0.0:
		m.ghost_d -= dt
	else:
		m.ghost_hp = move_toward(m.ghost_hp, maxf(0.0, m.hp), m.maxhp * 0.9 * dt)
	if m.jump > 0.0:
		m.jump = maxf(0.0, m.jump - dt)
		m.z = sin(PI * (1.0 - m.jump / m.jump_len)) * 105.0
	else:
		m.z = 0.0
	if m.cold_t > 0.0:
		m.cold_t -= dt
		if m.cold_t <= 0.0:
			m.cold = 0.0
	m.x += m.kx * dt
	m.y += m.ky * dt
	var kk := pow(0.0005, dt)
	m.kx *= kk
	m.ky *= kk
	var busy := m.stun > 0.0 or m.frz > 0.0
	if busy:
		m.blk = false
		m.ch = 0.0
		m.tiro_carregado_buf = 0.0
		m.tiro_carregado_carga = 0.0
		m.fire_antes = m.fire
	elif m.cls == "arc" and m.hp > 0.0:
		# Carga da Lyra anda fora do lock de animação: soltar completo entra no
		# buffer e sai assim que der; soltar incompleto não guarda progresso.
		SK["arc"].passo_carga(self, m, dt)
	elif m.cls == "vorana":
		SK["vorana"].passo(self, m)   # janela da ult, que também anda no meio do dash
	# mira aparece antes do corpo virar: mira_f responde na hora, corpo_f gira
	# atras com teto de velocidade, so desenho. Tiro da Lyra sai pela mira_f.
	if absf(m.ax - m.x) + absf(m.ay - m.y) > 1.0:
		m.mira_f = atan2(m.ay - m.y, m.ax - m.x)
	if m.cls == "arc":
		m.corpo_f = FEEDBACK.girar_corpo(m.corpo_f, m.mira_f, dt,
			FEEDBACK.num("giro_corpo_graus_s", 620.0))
	else:
		m.corpo_f = m.mira_f
	if m.lock <= 0.0 or m.blk:
		m.f = m.mira_f
	if m.dash > 0.0:
		var tempo_dash := minf(dt, m.dash)   # ultimo quadro parcial nao passa do destino
		if m.dash <= tempo_dash and not m.bot:
			sfx.play("dash_pouso", -2.0)
			fx.add_shake(MOVIMENTO.valor(str(m.cls), "dash_impacto") * 6.0)
		var dl := hyp(m.dvx, m.dvy)
		if dl > 0.0:
			# dash para exatamente no destino do mouse, sem herdar velocidade
			if m.dash_preciso and not m.bot and m.dash <= tempo_dash and hyp(m.dash_destino_x - m.x, m.dash_destino_y - m.y) < 48.0:
				m.x = m.dash_destino_x
				m.y = m.dash_destino_y
			if m.dash_preciso and not m.bot:
				m.sx = 0.0
				m.sy = 0.0
				if m.dash <= tempo_dash:
					m.dvx = 0.0
					m.dvy = 0.0
			elif not (m.dash_preciso and not m.bot):
				m.sx = m.dvx / dl
				m.sy = m.dvy / dl
		# dashes (não os blinks) curvam para onde o WASD aponta
		if m.steer and not m.dash_preciso and absf(m.mx) + absf(m.my) > 0.1:
			var dsp := hyp(m.dvx, m.dvy)
			var cur := atan2(m.dvy, m.dvx)
			var turn := gv("dash_controle", 12.0) * dt
			var na := cur + clampf(adiff(atan2(m.my, m.mx), cur), -turn, turn)
			m.dvx = cos(na) * dsp
			m.dvy = sin(na) * dsp
		if m.dash <= 0.0:
			m.steer = false
		m.ghost_t -= dt
		if m.ghost_t <= 0.0:
			m.ghost_t = FEEDBACK.num("dash_rastro_intervalo_s", 0.028)
			spawn_ghost(m)
		m.x += m.dvx * tempo_dash
		m.y += m.dvy * tempo_dash
		m.dash = maxf(0.0, m.dash - tempo_dash) # dash timer decrementa
		# parede encerra dash: bater encerra na hora, WASD volta imediato
		if m.dash_preciso and not m.bot:
			for r_parede in obstacles:
				if r_parede.grow(14.0).has_point(Vector2(m.x, m.y)):
					m.dash = 0.0
					m.sx = 0.0
					m.sy = 0.0
					m.dvx = 0.0
					m.dvy = 0.0
					break
		if m.cls in ["war", "brom", "mori"] and not m.pushed:
			var S := sk(m, "s")
			for f in enemies(m):
				if not m.push_list.has(f) and hyp(m.x - f.x, m.y - f.y) < 10.0 + corpo(m) + corpo(f):
					m.push_list.append(f)
					dmg(f, float(S.get("dano", 6.0)), m, {"kb": float(S.get("empurrao", 420.0)), "ka": atan2(m.dvy, m.dvx), "src": "s"})
					if fx.EFEITOS.existe(m.cls + "/s"):   # investida com receita própria: camadas de acerto na vítima
						fx.skill_acerto(m.cls + "/s", m, f)
	elif not busy:
		# carta "volta da morte": dash e skill têm invulnerabilidade própria, mais curta, e não podem cortar a da volta
		var inv_volta: float = m.inv if m.voltas > 0 else 0.0
		andar(m, dt)
		if m.ps and m.cd["s"] <= 0.0 and m.root <= 0.0:
			do_shift(m)
		elif m.lock <= 0.0 or m.blk:
			var cd0: Dictionary = m.cd.duplicate()
			var u0 := m.ult
			CARTAS.travar_skills(self, m)
			var mira_antes: Dictionary = EM_SI.aplicar(self, m, in_buf if not P.is_empty() and m == P[0] else m.buf) if not m.em_si.is_empty() else {}
			SK[m.cls].act(self, m)
			EM_SI.devolver(m, mira_antes)
			# descobre qual skill saiu (a recarga subiu ou a ult foi gasta)
			var usou := ""
			if m.ult < u0 - 1.0 or float(m.cd.get("r", 0.0)) > float(cd0.get("r", 0.0)):
				m.last_cast = "r"
				usou = "r"
			else:
				for k in ["q", "e", "b"]:
					if float(m.cd.get(k, 0.0)) > float(cd0.get(k, 0.0)) + 0.01:
						m.last_cast = k
						usou = k
						break
			if usou != "":  # telemetria de balance: uso de skill por herói
				tel_balance.registrar_skill(P.find(m), usou)
			# usar qualquer skill quebra a invisibilidade (menos a ult da Vesper, que some)
			if usou != "" and m.invis_t > 0.0 and not (m.cls == "ves" and usou == "r"):
				m.invis_t = 0.0
			# atacar ou usar skill de dentro da moita revela, mesmo errando (menos a
			# ult da Vesper, que some de propósito)
			if usou != "" and not (m.cls == "ves" and usou == "r"):
				revelar_na_moita(m)
		m.inv = maxf(m.inv, inv_volta)
	colidir_cenario(m)
	for f in P:
		if f == m or f.hp <= 0.0 or m.dash > 0.0 or f.dash > 0.0 or not f.no_plano(m):
			continue
		if adm_fantasma and (f == P[0] or m == P[0]):
			continue   # observador não colide com ninguém
		var ddx: float = m.x - f.x
		var ddy: float = m.y - f.y
		var d2 := hyp(ddx, ddy)
		var perto := 2.0 + corpo(m) + corpo(f)
		if d2 < perto and d2 > 0.0:
			m.x += ddx / d2 * (perto - d2) * 0.5
			m.y += ddy / d2 * (perto - d2) * 0.5
	if m.duelo_com != null:
		SK["anthares"].prender_no_anel(self, m)
	clamp_arena(m)
	m.vx = (m.x - ox) / dt
	m.vy = (m.y - oy) / dt
	m.lean = lerpf(m.lean, clampf(m.vx / 300.0, -0.18, 0.18), minf(1.0, dt * 12.0))
	# poeirinha ao andar e pegada alternada na areia do deserto, so desenho
	var andou := hyp(m.x - ox, m.y - oy)
	if m.dash <= 0.0 and m.hp > 0.0 and andou > 0.01:
		m.passo_dist += andou
		if m.passo_dist >= FEEDBACK.num("passo_distancia_px", 34.0):
			m.passo_dist = 0.0
			m.passo_lado = -m.passo_lado
			if m.passo_lado > 0.0 and modv(m, "corpo") > 0.0:
				fx.skill("cartas/tita_passo", m, {"x": m.x, "y": m.y})
			var ang_passo := atan2(m.vy, m.vx)
			var lado_passo := Vector2(-sin(ang_passo), cos(ang_passo)) * 7.0 * m.passo_lado
			if FEEDBACK.no_deserto(Vector2(m.x, m.y), CENTER):
				if pegadas.size() > 220:
					pegadas.pop_front()
				pegadas.append({"x": m.x + lado_passo.x, "y": m.y + 14.0 + lado_passo.y,
					"a": ang_passo, "t": 0.0, "life": FEEDBACK.num("pegada_s", 2.8)})
				fx.burst(m.x, m.y + 14.0, FEEDBACK.cor("poeira_areia_cor", "e8c48a"),
					3, 42.0, 0.38, 2.6, -24.0)
			else:
				fx.burst(m.x, m.y + 14.0, Color(0.75, 0.68, 0.58, 0.8), 1, 30.0, 0.3, 2.5)
	sfx.bias = 0.0


# andar com WASD (m.mx, m.my): velocidade do herói com lentidão, bloqueio, buffs etc. e aceleração curtinha.
# Usado pela simulação (upd) e pela previsão do convidado na rede (rede/net.gd), por isso fica separado:
# mudou o jeito de andar aqui, a previsão online acompanha sozinha.
func andar(m: Fighter, dt: float) -> void:
	var dir8 := MOVIMENTO.oito_direcoes(Vector2(m.mx, m.my)) if not m.bot and (absf(m.mx) < 0.01 or absf(m.mx) > 0.99) and (absf(m.my) < 0.01 or absf(m.my) > 0.99) else Vector2(m.mx, m.my)
	m.mx = dir8.x; m.my = dir8.y
	var sp: float = CLS[m.cls]["spd"] * (1.0 + modv(m, "velocidade"))
	if m.cls == "aion":
		sp *= SK["aion"].velocidade_forma(self, m)
	elif m.cls == "mori":
		sp *= SK["mori"].fator_andar(self, m)
	elif m.cls == "aurelia":
		sp *= SK["aurelia"].fator_andar(self, m)
	elif m.cls == "anthares":
		sp *= SK["anthares"].fator_andar(self, m)
	elif m.cls == "sirius":
		sp *= SK["sirius"].fator_andar(self, m)
	if m.buff_vel_t > 0.0:
		sp *= 1.0 + float(buffs_cfg().get("velocidade", {}).get("bonus", 0.20))
	if m.rage_t > 0.0:
		sp *= 1.0 + float(sk(m, "r").get("velocidade_extra", 0.15))
	if m.lock > 0.0:
		sp *= m.lmv
	if m.slow > 0.0:
		sp *= 1.0 - m.slow_forca
	if m.blk:
		sp *= 0.5
	if m.root > 0.0:
		sp = 0.0
	if m.ch > 0.0:
		# tiro andando da Lyra: carregar nao lentifica, fator no JSON
		sp *= FEEDBACK.num("tiro_andando_carga_fator", 1.0) if m.cls == "arc" else 0.6
	# aceleração curta: chega na velocidade máxima em aceleracao_s e para em parada_s
	# (data/balance.json -> geral). Tira o "tranco" do passo sem deixar o controle mole.
	var l := hyp(m.mx, m.my)
	var wx := m.mx / l if l > 0.0 else 0.0
	var wy := m.my / l if l > 0.0 else 0.0
	var rate := (1.0 / maxf(0.01, MOVIMENTO.valor("" if m.bot else str(m.cls), "aceleracao_s"))) if l > 0.0 else (1.0 / maxf(0.01, MOVIMENTO.valor("" if m.bot else str(m.cls), "parada_s")))
	if wx * m.sx + wy * m.sy < 0.0:
		rate *= 2.0  # virar para o lado oposto é ainda mais rápido
	var sv := Vector2(m.sx, m.sy).move_toward(Vector2(wx, wy), rate * dt)
	m.sx = sv.x
	m.sy = sv.y
	m.x += m.sx * sp * dt
	m.y += m.sy * sp * dt


func novo_fx() -> void:
	fx = FX.new()
	fx.skills.pele = _skin_de   # sem isto os golpes saem na cor normal da skin
	fx.fora = fora_da_tela
	fx.skills.fora = fora_da_tela
	sfx.fora = fora_da_tela


## De quem é a vez na simulação: os efeitos e sons soltos daqui em diante são dele. null = do mapa.
func vez_de(m) -> void:
	fx.autor = m
	sfx.autor = m


## Duelo Real: quem está nele não vê nem ouve o que é de fora. `m` = dono do efeito; null = coisa do mapa.
## Para quem está fora do duelo nada muda.
func fora_da_tela(m) -> bool:
	if adm_fantasma:
		return false
	var eu = visao_quem()
	return eu != null and eu.duelo_com != null and eu.hp > 0.0 and (m == null or not m.no_plano(eu))


## Áreas, tiros e armadilhas que esta tela mostra. Quem desenha lê daqui, nunca da lista da luta.
func na_tela(lista: Array) -> Array:
	if not fora_da_tela(null):
		return lista
	return lista.filter(func(a): return a is Dictionary and not fora_da_tela(a.get("o")))


func paredes_na_tela() -> Array:
	if not fora_da_tela(null):
		return walls
	var plano := plano_de(visao_quem())
	return walls.filter(func(w): return int(w.get("plano", -1)) == plano)


# de qual Duelo Real é este lutador: a vaga de quem chamou, ou -1 no plano de todo mundo
func plano_de(m: Fighter) -> int:
	return -1 if m.duelo_com == null else P.find(m if m.duelo_rei else m.duelo_com)


# empurra o lutador para fora das paredes de gelo/pedra (walls) e dos obstáculos do mapa
func colidir_cenario(m: Fighter) -> void:
	if m.duelo_com != null:
		SK["anthares"].prender_no_anel(self, m)
	SK["tekton"].barrar(self, m)   # paredes da Pirâmide Celeste inimiga
	var plano := plano_de(m)
	for w in walls:
		if int(w.get("plano", -1)) != plano:
			continue
		var dx: float = m.x - w["x"]
		var dy: float = m.y - w["y"]
		var dd := hyp(dx, dy)
		if dd < w["r"] + 14.0 and dd > 0.0:
			m.x = w["x"] + dx / dd * (w["r"] + 14.0)
			m.y = w["y"] + dy / dd * (w["r"] + 14.0)
	if m.duelo_com != null:
		return   # a arena do duelo não tem o cenário do mapa
	var pos_corpo := Vector2(m.x, m.y)
	if CONTAS.mapa != null:
		var i: int = CONTAS.mapa.dentro(obstacles, pos_corpo, 14.0, 0)
		while i >= 0:
			push_out(m, obstacles[i], 14.0)
			pos_corpo = Vector2(m.x, m.y)
			i = CONTAS.mapa.dentro(obstacles, pos_corpo, 14.0, i + 1)
	else:
		for r: Rect2 in obstacles:
			if r.grow(14.0).has_point(pos_corpo):
				push_out(m, r, 14.0)
				pos_corpo = Vector2(m.x, m.y)
	# vão mais estreito que o corpo: uma peça empurra para dentro da outra e ele nunca sai.
	# Nesse caso volta para o último ponto livre (guardado aqui a cada passo).
	if not render3d:
		return   # no mapa pintado quem cuida disso é o clamp_arena
	if not corpo_apertado(m.x, m.y):
		m.okx = m.x
		m.oky = m.y
	elif m.okx != INF and not blocked(m.okx, m.oky):
		m.x = m.okx
		m.y = m.oky


# o corpo (raio 14) está entalado em alguma peça? Aceita encostar até 4 px, normal em quina.
# Só olhar o centro não basta: numa fresta o centro cabe, o corpo não, e o lutador nunca saía dela.
func corpo_apertado(x: float, y: float) -> bool:
	var p := Vector2(x, y)
	if CONTAS.mapa != null:
		return CONTAS.mapa.apertado(obstacles, p, 10.0)
	for r: Rect2 in obstacles:
		if r.grow(10.0).has_point(p) and p.distance_to(p.clamp(r.position, r.end)) < 10.0:
			return true
	return false


# ---------------------------------------------------------------- bot
# ---------------------------------------------------------------- moitas e névoa (fog of war)
const FOG_PX := 6.0         # cada "pixel" da névoa cobre 6 px do mundo
const FOG_COL := Color(0.03, 0.03, 0.09)
var fog_tex: ImageTexture
var fog_key := ""


# textura da névoa: transparente no meio, escurece em degraus pontilhados até a força máxima
func fog_texture(rad: float, k: float) -> ImageTexture:
	var key := "%d/%.2f" % [int(rad), k]
	if fog_tex != null and key == fog_key:
		return fog_tex
	var soft := 140.0
	var half := int(ceil((rad + soft) / FOG_PX)) + 2
	var n := half * 2
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var bayer := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	for y in range(n):
		for x in range(n):
			var d := Vector2(x - half + 0.5, (y - half + 0.5) * 1.15).length() * FOG_PX
			var v := clampf((d - rad + soft * 0.5) / soft, 0.0, 1.0)
			var q := v * 3.0
			var lvl := floorf(q) + (1.0 if fmod(q, 1.0) > (bayer[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0 else 0.0)
			img.set_pixel(x, y, Color(FOG_COL, k * clampf(lvl / 3.0, 0.0, 1.0)))
	fog_tex = ImageTexture.create_from_image(img)
	fog_key = key
	return fog_tex


func draw_fog() -> void:
	if adm_fantasma and adm_obs_sem_fog:
		return
	if render3d or not fog_on() or P.is_empty() or not state in ["play", "over"]:
		return
	var k := clampf(gv("neblina_forca", 0.4), 0.0, 1.0)
	if k <= 0.0:
		return
	var quem := visao_quem()
	var c := Vector2(quem.x, quem.y - 10.0)
	var tex := fog_texture(gv("visao_raio", 460.0), k)
	var sz := tex.get_size() * FOG_PX
	var r := Rect2(c - sz * 0.5, sz)
	draw_texture_rect(tex, r, false)
	var col := Color(FOG_COL, k)
	var big := 6000.0
	draw_rect(Rect2(r.position.x - big, r.position.y - big, sz.x + big * 2.0, big), col)
	draw_rect(Rect2(r.position.x - big, r.end.y, sz.x + big * 2.0, big), col)
	draw_rect(Rect2(r.position.x - big, r.position.y, big, sz.y), col)
	draw_rect(Rect2(r.end.x, r.position.y, big, sz.y), col)

# Dentro de uma moita você some para os inimigos, a não ser que eles estejam na mesma moita,
# bem perto, ou que você tenha batido/apanhado há pouco. A névoa esconde quem está longe
# de você e dos seus aliados (raio em geral.visao_raio; geral.neblina 0 desliga).
# (x, y) é o centro do lutador. A área que esconde é o retângulo visual da moita
# (data/mapas3d/kit_modular.json, peça moita) com cantos arredondados e uma margem
# pequena (geral.moita_margem_px): a elipse antiga cortava os cantos e, com o ponto
# do pé 10 px ao sul, a borda sul visual já não escondia.
var _moitas: Array = []    # índices de obs_draw que são moita, refeitos quando a lista do mapa muda
var _moitas_de: Array = []
var _moitas_n := -1

func bush_at(x: float, y: float) -> int:
	var margem := gv("moita_margem_px", 6.0)
	if not is_same(_moitas_de, obs_draw) or _moitas_n != obs_draw.size():
		_moitas_de = obs_draw
		_moitas_n = obs_draw.size()
		_moitas = range(_moitas_n).filter(func(k): return PROP_INFO.get(obs_draw[k]["tipo"], {}).get("moita", false))
	for i: int in _moitas:
		var r: Rect2 = obs_draw[i]["r"]
		var c := r.get_center()
		var dx := absf(x - c.x) / (r.size.x * 0.5 + margem)
		var dy := absf(y - c.y) / (r.size.y * 0.5 + margem)
		if pow(dx, 4.0) + pow(dy, 4.0) <= 1.0:
			return i
	return -1


# Atacar ou usar skill de dentro da moita revela pelo mesmo tempo de bater
# (geral.moita_revela_ao_bater), mesmo se errar: o projétil saindo da folhagem
# entregaria o ponto de qualquer jeito. Fora da moita não faz nada.
func revelar_na_moita(m: Fighter) -> void:
	if bush_at(m.x, m.y) >= 0:
		m.reveal_t = maxf(m.reveal_t, gv("moita_revela_ao_bater", 1.0))


# "o" está dentro de uma moita e escondido agora (não bateu nem apanhou há pouco)?
# Serve para o sinal de "escondido" que você e seus aliados veem (main.gd e o corpo 3D).
func escondido_na_moita(o: Fighter) -> bool:
	return o.hp > 0.0 and o.reveal_t <= 0.0 and bush_at(o.x, o.y) >= 0


# o ponto (x, y) está dentro de uma moita ou a menos de "margem" px da borda dela?
# Usado pelo bot: alvo que sumiu colado numa moita entrou nela, então ele não vai atrás.
func perto_de_moita(x: float, y: float, margem: float) -> bool:
	for ob in obs_draw:
		if not PROP_INFO.get(ob["tipo"], {}).get("moita", false):
			continue
		var r: Rect2 = ob["r"]
		if r.grow(margem).has_point(Vector2(x, y)):
			return true
	return false


# Dojo e Disputa das Runas: mapa aberto, todo mundo se vê. Invisível e moita continuam escondendo (seen_by).
const MODOS_SEM_NEVOA := ["treino", "runas"]

func modo_sem_nevoa() -> bool:
	return mode in MODOS_SEM_NEVOA


func fog_on() -> bool:
	return (gv("neblina", 0.0) > 0.5 or los_mapa.is_valid()) and not modo_sem_nevoa() \
		and state != "editor" and (not render3d or los_mapa.is_valid())


# "team" enxerga "o"?
func seen_by(team: int, o: Fighter) -> bool:
	# A sonda muda de posição entre chamadas, mesmo durante o desenho.
	if _desenhando_luta and o != _sonda and team == _time_desenho:
		if not _visiveis.has(o):
			_visiveis[o] = _verificar_visao(team, o)
		return _visiveis[o]
	return _verificar_visao(team, o)


func _verificar_visao(team: int, o: Fighter) -> bool:
	if adm_fantasma and adm_obs_sem_fog:
		return true   # inspeção de mapa sem fog, só no observador ADM
	if o.team == team or o.hp <= 0.0:
		return true
	if o.invis_t > 0.0:
		return false  # invisível: só o próprio time vê (aliado já voltou true acima)
	if o.duelo_com != null and o.duelo_com.team == team:
		return true   # Duelo Real: a arena não tem parede nem moita entre os dois
	# Q marcadora da Lyra: o time que marcou enxerga o marcado, mesmo longe
	if o.lyra_marca_t > 0.0 and o.lyra_marca_time == team:
		return true
	# armadilha sensor: o time dono enxerga quem estiver perto dela armada
	for tr in traps:
		if tr["o"].team == team and tr["t"] > float(tr.get("arm", 0.6)) \
				and hyp(o.x - tr["x"], o.y - tr["y"]) < float(tr.get("visao_raio", 0.0)):
			return true
	var near_d := gv("moita_revela_distancia", 40.0)   # data/balance.json geral
	var vis_r := gv("visao_raio", 460.0)
	# bater ou apanhar revela na moita, mas não através de parede nem de longe:
	# reveal_t só cancela o esconderijo da moita, o resto segue fog e linha de visão
	var ob := bush_at(o.x, o.y) if o.reveal_t <= 0.0 else -1
	var fog := fog_on()
	if not fog and ob < 0:
		return true   # mapa aberto e fora de moita: não há o que conferir com cada aliado
	var seen := not fog
	for a: Fighter in P:
		if a.team != team or a.hp <= 0.0:
			continue
		var d := hyp(a.x - o.x, a.y - o.y)
		if ob >= 0:
			if d < near_d or bush_at(a.x, a.y) == ob:
				return true
		elif fog and d < vis_r:
			seen = true
			break
	var visivel := seen and ob < 0
	if visivel and fog and los_mapa.is_valid():  # Dojo sem fog: LOS nao esconde inimigos   # mapa base: parede alta esconde de verdade
		visivel = bool(los_mapa.call(team, o))
	return visivel


var _sonda: Fighter   # lutador de mentira, parado no ponto que ponto_visto_por pergunta

# O ponto do chão está visível para o time? Serve para projeção, área e
# projétil de quem está escondido não vazarem na tela do espectador.
func ponto_visto_por(time: int, x: float, y: float) -> bool:
	if not fog_on():
		return true
	var eu = visao_quem()
	if eu != null and eu.duelo_com != null and eu.team == time:
		return true   # na arena do Duelo Real não há véu
	# a mesma sonda serve para todas as perguntas: criar um lutador inteiro a cada uma pesava no quadro
	if _sonda == null:
		_sonda = Fighter.new()
		_sonda.team = -999
		_sonda.hp = 1.0
	_sonda.x = x
	_sonda.y = y
	return seen_by(time, _sonda)


# IA dos bots: tudo mora em nucleo/bot.gd (alvo, caminho sem prender em parede, mira, skills).
# A dificuldade (reação, erro de mira, desvio...) fica em data/balance.json -> "bots".
func ai_target(m: Fighter) -> Fighter:
	return BOT.alvo(self, m)


func run_ai(m: Fighter, f: Fighter, dt: float) -> void:
	var medida := MEDIDOR.agora()
	BOT.pensar(self, m, f, dt)
	MEDIDOR.somar(MEDIDOR.BOTS, medida)


# ---------------------------------------------------------------- fluxo de jogo
# Sorteia entre os heróis menos usados, preservando a variedade da partida.
func _pick_bot_hero(usados: Array, evitar: Array) -> String:
	var candidatos: Array = _ordem.filter(func(k): return not k in evitar)   # sem os heróis em teste
	if candidatos.is_empty():
		candidatos = _ordem.duplicate()
	var melhores: Array = []
	var menor := usados.size() + 1
	for k in candidatos:
		var total := usados.count(k)
		if total < menor:
			menor = total
			melhores = [k]
		elif total == menor:
			melhores.append(k)
	return str(melhores.pick_random())


# Monta os times: escolhas humanas primeiro, bots equilibram a frequência global.
func pick_teams() -> void:
	ally_cls = []
	foe_cls = []
	var usados: Array = [my_cls]
	if mode == "ffa":
		if ffa_duplas and not party.is_empty() and ffa_n > 1:
			foe_cls.append(party[0]["cls"])
			usados.append(foe_cls[0])
		while foe_cls.size() < ffa_n - 1:
			var evitar: Array = []
			if ffa_duplas:
				if foe_cls.is_empty():
					evitar = [my_cls]
				elif foe_cls.size() % 2 == 0:
					evitar = [foe_cls.back()]
			var cls := _pick_bot_hero(usados, evitar)
			foe_cls.append(cls)
			usados.append(cls)
	elif mode == "runas":
		var por_time := int(RUNAS.n("jogadores_por_time", 5))
		for i in range(por_time - 1):
			ally_cls.append(_pick_bot_hero(usados, [my_cls] + ally_cls))
			usados.append(ally_cls.back())
		for i in range(por_time):
			foe_cls.append(_pick_bot_hero(usados, foe_cls))
			usados.append(foe_cls.back())
	elif mode == "3x3":
		for i in range(mini(2, party.size())):
			ally_cls.append(party[i]["cls"])
			usados.append(ally_cls.back())
		while ally_cls.size() < 2:
			var cls := _pick_bot_hero(usados, [my_cls] + ally_cls)
			ally_cls.append(cls)
			usados.append(cls)
		for i in range(3):
			var cls := _pick_bot_hero(usados, foe_cls)
			foe_cls.append(cls)
			usados.append(cls)
	else:
		foe_cls = [_pick_bot_hero(usados, [my_cls])]
	if not foe_cls.is_empty():
		enemy_cls = foe_cls[0]


func begin() -> void:
	boletim.iniciar()
	tel_balance.iniciar()
	if not render3d and not headless:
		# Só modo 3D (headless é a suíte de testes, que roda a simulação direto): toda partida roda na cena do mapa base, com a mesma conta e herói;
		# ao terminar (ou sair pelo ESC), jogo_base.gd devolve para cá, direto no hub.
		modo3d = true
		if foe_cls.is_empty() and mode in ["ffa", "runas"]:
			pick_teams()
		var bot_names = BOT_NAMES.duplicate()
		bot_names.shuffle()
		Engine.set_meta("arena3d_partida", {"acc_name": acc_name, "f_name": f_name,
			"acc_title": acc_title, "acc_guild": acc_guild, "favs": favs, "is_adm": is_adm, "my_cls": my_cls,
			"diff": diff, "ffa_n": ffa_n, "ffa_duplas": ffa_duplas, "my_pocao": my_pocao,
			"mode": mode, "match_vs": match_vs, "foe_cls": foe_cls, "ally_cls": ally_cls,
			"enemy_cls": enemy_cls, "bot_names": bot_names,
			"adm_observar_bots": adm_observar_bots_pendente, "visual": COL.visual(prof) if prof is Dictionary else {}, "skin": SKINS_HEROI.equipada(my_cls, prof if prof is Dictionary else {})})
		get_tree().change_scene_to_file("res://arena3d/jogo_base.tscn")
		return
	score = [0, 0]
	pontos_time = []
	pontos_time.resize(SALA.total_cores() if mode == "ffa" else 2)
	pontos_time.fill(0)
	pontos_vencedor = -1
	pontos_encerrada = false
	pontos_matchpoint = []
	matchpoint_avisados = []
	matchpoint_rodada_avisada = []
	quase_avisado = false
	definir_meta_pontos(net.sala_cfg.get("meta_pontos", pcfg("meta_padrao", 1300)) if net.in_match or net.role == "host" else pcfg("meta_padrao", 1300))
	team_kills = [0, 0]
	match_t = 0.0
	overtime = false
	best_combo = 0
	match_t0 = gtime
	if not net.is_client_match():
		id_partida = "%s-%d-%d" % [acc_name, int(Time.get_unix_time_from_system()), Time.get_ticks_usec() % 1000000]   # sem randi(): não mexe na sequência aleatória da partida
	ouro_val = {}
	feed.clear()
	mstats = {}
	round_log = []
	first_blood = false
	helmy_lider = 0
	_helmy_reset_round()
	last_killer = null
	spect_idx = -1
	last_parry_t = -99.0
	last_ult_kill_t = -99.0
	was_last = false
	adm_used = my_cls in HEROIS.EM_TESTE   # partida com herói em teste não conta no perfil
	adm_obs_resetar()
	if foe_cls.is_empty() or (mode == "3x3" and foe_cls.size() < 3) or (mode == "1x1" and foe_cls.size() != 1) or (mode == "ffa" and foe_cls.size() != ffa_n - 1) \
			or (mode == "runas" and not net.in_match and foe_cls.size() != int(RUNAS.n("jogadores_por_time", 5))):
		pick_teams()
	if not render3d:
		var aerr := load_arena(test_map if mode == "treino" and test_map != "" else map_for_mode(mode))
		if aerr != "":
			print(aerr)
	rodada = 0
	rodada_t = 0.0
	card_open = false
	bau = {}
	bau_sorteado = false
	meteoros = []
	definir_zona_destino(-1)
	reiniciar_zona()
	reiniciar_rerolls_do_round()
	round_end_t = -1.0
	evento = {}
	ev_mods = {}
	evento_ant = ""
	crown = null
	if mode == "treino":
		# Dojo não é partida: sem versus, carta, zona, buff, baú, meteoro ou placar.
		buffs.clear()
		start_training()
		return
	if mode == "ffa":
		team_kills = []
		team_kills.resize(SALA.total_cores())
		team_kills.fill(0)
		if ffa_duplas:
			res_text = ""
			start_round()
			return
	res_text = ""
	TEL.match_start(self)
	roll_tip()
	# carregamento versus (interface/tela_versus.gd) antes da rodada 1, com progresso real
	state = "vs"
	iniciar_versus()
	sfx.play("ultcast")

# sorteia a dica e o trecho de lore que aparecem na tela de VS
func roll_tip() -> void:
	if dicas_data.is_empty():
		var f := FileAccess.open("res://data/dicas.json", FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				dicas_data = d
	var tips: Array = dicas_data.get("dicas", [])
	vs_tip = str(tips[randi() % tips.size()]) if not tips.is_empty() else ""
	var lore: Dictionary = dicas_data.get("lore", {})
	var roll := randf()
	var who := my_cls if roll < 0.5 else enemy_cls
	var lst: Array = lore.get(who, [])
	vs_lore_by = str(CLS.get(who, {}).get("name", ""))
	if roll >= 0.8 or lst.is_empty():
		lst = dicas_data.get("mundo", [])
		vs_lore_by = "Crônicas da Arena"
	vs_lore = str(lst[randi() % lst.size()]) if not lst.is_empty() else ""


# Golpe final da partida: câmera lenta, zoom no derrotado, clarão, explosão e selo da rodada
# (a câmera lenta, o zoom e o som ficam em IMPACTO.golpe_final, o mesmo do último golpe de cada rodada)
func knockout(loser: Fighter) -> void:
	var w := foe(loser)
	var a := atan2(loser.y - w.y, loser.x - w.x)
	loser.kx += cos(a) * 700.0
	loser.ky += sin(a) * 700.0
	IMPACTO.golpe_final(self, loser)
	fx.stop(0.12)
	fx.burst(loser.x, loser.y - 14.0, UI.CLS_COL[loser.cls], 24, 300.0, 0.7, 3.0)
	sfx.play("bhend")
	sfx.play("parry", -2.0, 0.7)
	if randf() < 0.7:
		var lines: Array = BOT_WIN if loser.team == P[0].team else BOT_LOSE
		bot_reply_t = 0.0
		say(foe(P[0]), lines[randi() % lines.size()])
	fx.banner("K.O.!", Color(1, 0.3, 0.25) if loser.team == P[0].team else Color(1, 0.85, 0.3), 72, 1.6, 230.0)
	if loser.team != P[0].team:
		var pct := w.hp / w.maxhp
		var tag := ""
		if pct >= 0.9:
			tag = "IMPECÁVEL!"
		elif pct <= 0.15:
			tag = "NO LIMITE!"
		if tag != "":
			fx.banner(tag, Color(0.6, 0.95, 1.0), 30, 1.6, 300.0)


# Ultimate: congela o tempo por um instante, escurece a tela e anuncia o nome
# ---------------------------------------------------------------- cargas
# Skill com "cargas": N guarda até N usos. Cada uso gasta uma carga; elas voltam uma de cada vez
# (uma a cada "recarga" segundos). Entre um uso e outro há um intervalo curto (geral.intervalo_entre_cargas).
const CHARGE_KEYS := ["q", "e", "s", "r"]

func max_charges(m: Fighter, k: String) -> int:
	return maxi(1, int(sk(m, k).get("cargas", 1)) + int(modv(m, "cargas_" + k)))


func charges(m: Fighter, k: String) -> int:
	return int(m.chg.get(k, max_charges(m, k)))


func step_charges(m: Fighter, dt: float) -> void:
	for k in CHARGE_KEYS:
		var mx := max_charges(m, k)
		var cur: float = m.cd.get(k, 0.0)
		if mx <= 1:
			m.cd_prev[k] = cur
			m.chg.erase(k)
			continue
		var full := float(sk(m, k).get("recarga", CLS[m.cls].get(k, 5.0) if k != "r" else 35.0))
		if not m.chg.has(k):
			m.chg[k] = mx
			m.chg_t[k] = 0.0
		var prev: float = m.cd_prev.get(k, 0.0)
		# a skill acabou de ser usada (a recarga pulou para cima)
		if cur > prev + 0.05:
			m.chg[k] = int(m.chg[k]) - 1
			if int(m.chg[k]) > 0:
				m.cd[k] = gv("intervalo_entre_cargas", 0.3)
			else:
				m.cd[k] = maxf(0.0, full - float(m.chg_t[k]))
		# recarrega uma carga por vez
		if int(m.chg[k]) < mx:
			m.chg_t[k] = float(m.chg_t[k]) + dt
			if float(m.chg_t[k]) >= full:
				m.chg_t[k] = 0.0
				m.chg[k] = int(m.chg[k]) + 1
				if int(m.chg[k]) == 1:
					m.cd[k] = 0.0
		else:
			m.chg_t[k] = 0.0
		m.cd_prev[k] = m.cd[k]


# ultimate: precisa da barra cheia E da recarga zerada
func ult_ready(m: Fighter) -> bool:
	return m.ult >= 100.0 and m.cd.get("r", 0.0) <= 0.0


# chamada pelas skills ao soltar a ultimate: zera a barra e começa a recarga
func spend_ult(m: Fighter) -> void:
	if not P.is_empty() and m == P[0]:
		narracao_anunciar("ult")
	m.ult = 0.0
	m.cd["r"] = float(sk(m, "r").get("recarga", 40.0))


# Nenhuma ult escreve o nome na tela: quem avisa é o decal no chão, o efeito, o som e a narração.
func ult_cinematic(m: Fighter) -> void:
	m.ult_ready = false
	if not near_player(m):
		return
	fx.slow(0.32, 0.2)
	if m.cls != "anthares":   # a ult dele já troca a tela inteira: mais um zoom antes disso enjoa
		fx.punch_zoom(1.15, Vector2(m.x, m.y - 20.0), 0.35)
	fx.screen(Color(0.02, 0.02, 0.06), 0.45)


func make_team_fighter(c: String, team: int, slot: int) -> Fighter:
	var m := make_fighter(c, 0.0, team != 0 or slot != 0)
	m.team = team
	m.slot = slot
	# tipo de poção: o jogador usa o do loadout; bots sorteiam cura/escudo
	m.pocao_tipo = my_pocao if team == 0 and slot == 0 else (["cura", "escudo"][randi() % 2])
	m.f = PI if team == 1 else 0.0
	place_at_spawn(m)
	return m


func place_at_spawn(m: Fighter) -> void:
	if mode == "ffa":
		var q: Vector2
		if render3d and not spawns_mapa.is_empty() and not equipes_partida.is_empty():
			# sala de formato livre: spawn por cor, equipes espalhadas em volta
			# do centro e membros da mesma cor lado a lado (rede/sala_personalizada.gd)
			var membros := P.filter(func(o): return o.team == m.team).size()
			q = SALA.ponto_spawn_equipe(spawns_mapa, CENTER, equipes_partida.find(m.team),
				equipes_partida.size(), m.slot, maxi(1, membros))
		elif render3d and not spawns_mapa.is_empty():
			q = spawns_mapa[m.slot % spawns_mapa.size()]   # nascimento nos distritos do mapa base
		elif spawn_ring:
			# começo: todos numa roda em volta do centro
			var a := TAU * float(m.slot) / float(maxi(1, ffa_n)) + PI
			if ffa_duplas:
				# duplas: os dois do time nascem lado a lado, cada dupla num ponto da roda
				a = TAU * float(m.team) / float(maxi(1, ffa_times())) + PI + (0.2 if m.slot % 2 == 1 else -0.2)
			q = CENTER + Vector2(cos(a) * RAD.x, sin(a) * RAD.y) * (0.8 if render3d else 0.62)
		else:
			q = ffa_spawn(m)
		m.x = q.x
		m.y = q.y
		m.f = atan2(CENTER.y - q.y, CENTER.x - q.x)
		m.ax = CENTER.x
		m.ay = CENTER.y
		for r in obstacles:
			push_out(m, r, 14.0)
		spawn_fix(m)
		return
	if mode == "runas" and spawns_mapa.size() >= 10:
		# Disputa das Runas: cinco lugares em volta do santuário de cada time
		var vaga: Vector2 = spawns_mapa[clampi(m.team, 0, 1) * 5 + posmod(m.slot, 5)]
		m.x = vaga.x
		m.y = vaga.y
		m.ax = CENTER.x
		m.ay = CENTER.y
		m.f = atan2(CENTER.y - m.y, CENTER.x - m.x)
		m.okx = m.x
		m.oky = m.y
		return
	var sx := SPAWN3D if render3d else 420.0
	var side := -1.0 if m.team == 0 else 1.0
	m.x = CENTER.x + side * sx
	m.y = CENTER.y
	if render3d and spawns_times_mapa.size() >= 2:
		# o mapa modular diz onde cada time nasce (data/mapas3d/<mapa>.json, spawns_times)
		var base: Vector2 = spawns_times_mapa[clampi(m.team, 0, 1)]
		m.x = base.x
		m.y = base.y
	if mode == "3x3":
		m.x -= side * absf(m.slot - 1) * 30.0
		m.y += (m.slot - 1) * (110.0 if render3d else 80.0)
	m.ax = CENTER.x
	m.ay = m.y
	for r in obstacles:
		push_out(m, r, 14.0)
	spawn_fix(m)


# nasceu fora do chão pintado ou na água: vai para o chão mais perto
func spawn_fix(m: Fighter) -> void:
	if floor_on and not render3d:
		var q := CH.nearest_walkable(self, Vector2(m.x, m.y))
		m.x = q.x
		m.y = q.y
	m.okx = m.x
	m.oky = m.y


func start_round() -> void:
	for m in P:
		if m.has_meta("rugido_ate"):
			m.remove_meta("rugido_ate")
	armar_matchpoint_do_round()
	in_buf.clear()
	spect_idx = -1   # rodada novo: câmera volta para você
	if mode == "treino":
		start_training()
		return
	# o cooldown da poção persiste entre rodadas (o resto é refeito com os lutadores)
	var keep_pocao: Array = []
	for m in P:
		keep_pocao.append(float(m.cd.get("p", 0.0)))
	if net.role == "host" and net.in_match:
		P = net.build_fighters()
	elif mode == "ffa":
		spawn_ring = true
		P = [make_team_fighter(my_cls, 0, 0)]
		var fnames: Array = (nomes_bots if not nomes_bots.is_empty() else BOT_NAMES).duplicate()   # os mesmos nomes do loading
		for i in range(foe_cls.size()):
			var e := make_team_fighter(foe_cls[i], ffa_team_of(i + 1), i + 1)
			e.pname = fnames.pop_back() if not fnames.is_empty() else "Bot %d" % (i + 1)
			e.title = "BOT " + DIFF_NAMES[diff].to_upper()
			if ffa_duplas and e.team == 0:
				e.title = "SUA DUPLA · " + e.title
			P.append(e)
		spawn_ring = false
	elif mode in ["3x3", "runas"]:
		P = [make_team_fighter(my_cls, 0, 0)]
		var names: Array = (nomes_bots if mode == "runas" and not nomes_bots.is_empty() else BOT_NAMES).duplicate()   # runas: os mesmos nomes do loading
		if mode == "3x3":
			names.shuffle()
		for i in range(ally_cls.size()):
			var a := make_team_fighter(ally_cls[i], 0, i + 1)
			a.pname = names.pop_back()
			a.title = "BOT"
			if i < party.size() and party[i]["cls"] == ally_cls[i]:
				a.pname = party[i]["n"]
				a.title = "GRUPO"
			P.append(a)
		for i in range(foe_cls.size()):
			var e := make_team_fighter(foe_cls[i], 1, i)
			e.pname = names.pop_back()
			e.title = "BOT " + DIFF_NAMES[diff].to_upper()
			P.append(e)
	else:
		var keep: Array = P.duplicate() if P.size() == 2 and score[0] + score[1] > 0 else []
		P = [make_team_fighter(my_cls, 0, 0), make_team_fighter(enemy_cls, 1, 0)]
		P[1].pname = "Bot " + DIFF_NAMES[diff]
		P[1].title = ""
		# K/D/A continua de uma rodada para o outro
		for i in range(keep.size()):
			for k in ["kills", "deaths", "assists", "dmg_done", "dmg_src"]:
				P[i].set(k, keep[i].get(k))
	for i in range(mini(P.size(), keep_pocao.size())):
		P[i].cd["p"] = float(keep_pocao[i])
	P[0].pname = acc_name
	P[0].guild_tag = acc_guild
	P[0].title = acc_title
	P[0].icone = str(COL.visual(prof).get("icone", "")) if prof is Dictionary else ""
	P[0].emote_eq = str(COL.visual(prof).get("emote", "")) if prof is Dictionary else ""
	P[0].moldura_eq = str(COL.visual(prof).get("moldura", "")) if prof is Dictionary else ""
	P[0].adorno_eq = str(COL.visual(prof).get("adorno", "")) if prof is Dictionary else ""
	P[0].bot = auto_play
	snap_cam()
	novo_fx()
	sfx.play("fight")
	proj.clear()
	proj_visual.limpar()
	areas.clear()
	walls.clear()
	traps.clear()
	pegadas.clear()
	txt.clear()
	cura_soma.clear()
	init_buffs()
	combo_n = 0
	combo_left = 0.0
	streak_n = 0
	state = "play"
	if mode == "ffa":
		fx.banner("MODO CAOS · " + ffa_rotulo_formato(), Color(0.94, 0.7, 0.29), 40, 1.2, 200.0)
		fx.banner("META: %d PONTOS · BATEU, MATCHPOINT: VENÇA MAIS UM ROUND" % meta_pontos_partida, Color.WHITE, 24, 1.6, 260.0)
		start_card_round()
	elif mode == "runas":
		RUNAS.iniciar(self, RUNAS.pontos_do_mapa(), RUNAS.pontos_do_mapa("bases"))
		HUD_RUNAS.comecar(self)
	elif mode == "3x3":
		fx.banner("3 x 3", Color(0.94, 0.7, 0.29), 40, 1.0, 200.0)
		rodada = 1
		rodada_t = 0.0
		round_end_t = -1.0
		reiniciar_zona()
		fx.banner("META: %d PONTOS · BATEU, MATCHPOINT: VENÇA MAIS UM ROUND" % meta_pontos_partida, Color.WHITE, 22, 1.4, 260.0)
	else:
		_helmy_reset_round()
		if score[0] + score[1] == 0:
			narracao_anunciar("abertura")
		else:
			narracao_anunciar("comeco_round")
			_helmy_lideranca()
		fx.banner("RODADA %d" % (score[0] + score[1] + 1), Color(0.94, 0.7, 0.29), 40, 0.9, 200.0)
		fx.banner("LUTE!", Color.WHITE, 54, 1.1, 270.0)
		sfx.play("round_%d" % clampi(score[0] + score[1] + 1, 1, 6), -2.0)
	snd_zona_fechando = false


func respawn(m: Fighter) -> void:
	var k := m.kills
	var d := m.deaths
	m.hp = m.maxhp
	m.ghost_hp = m.hp
	for key in ["stun", "root", "frz", "slow", "dash", "lock", "armor", "cold", "jump", "z", "kx", "ky", "ch", "tiro_carregado_buf", "tiro_carregado_carga", "mark_t", "escudo_t", "buff_dano_t", "buff_vel_t", "regen_t", "invis_t", "aion_marcado_t", "ves_marcado_t", "boreas_ritmo_t"]:
		m.set(key, 0.0)
	m.boreas_ritmo = 0
	# Passivas por cargas reiniciam ao renascer; o contador de ids da Lyra
	# permanece monotônico para não colidir com conjurações que ainda estão no mundo.
	m.war_impeto = 0
	m.war_impeto_golpe = 0
	m.lyra_cargas = 0
	m.lyra_conjuro_carga = 0
	m.lyra_conjuros_carga.clear()
	m.lyra_conjuro_bonus = 0
	m.lyra_bonus_t = -1.0
	m.escudo = 0.0
	m.regen = 0.0
	m.status_total.clear()
	m.status_flash.clear()
	m.blk = false
	m.inv = gv("invencivel_ao_renascer", 1.5)
	m.zone_t = 0.0
	m.zone_graca_usada = false
	m.ult = maxf(m.ult, gv("ult_inicial", 30.0) * 0.5)
	place_at_spawn(m)
	m.kills = k
	m.deaths = d
	fx.ring(m.x, m.y + 12.0, 60.0, Color(1, 1, 1), 0.5, 4.0)
	fx.burst(m.x, m.y - 10.0, UI.CLS_COL[m.cls], 20, 220.0, 0.5, 3.0, -100.0)
	if m == P[0] and mode != "ffa":
		snap_cam()
		sfx.play("respawn")
		fx.banner("DE VOLTA!", Color(0.6, 1.0, 0.7), 30, 0.8, 200.0)


# buffer de comandos: Q/E/R/SHIFT apertados um pouco antes da hora (durante um golpe ou
# no fim da recarga) saem assim que der, em vez de serem perdidos
const BUF_T := 0.2
var in_buf := {}
var clique_basico = preload("res://nucleo/clique_basico.gd").new()   # apertar, segurar e soltar o ataque
var clique_runa := false        # o botão de ataque está segurado por um clique na runa: não ataca até soltar

# ---------------------------------------------------------------- poção (tecla 1)
# 1 tipo por partida, escolhido no loadout (my_pocao): cura 30% da vida máx ou
# escudo 25% da vida máx por 4 s. Recarga 40 s, começa pronta. O uso vai pelo
# caminho padrão de skill (queue_press "p" / c_press "p"), então a detecção de
# uso do PR da invisibilidade (quebra ao usar skill) passa a cobri-la no merge.
func use_pocao(m: Fighter) -> void:
	if m == null or m.hp <= 0.0:
		return
	var helmy_pocao: bool = not P.is_empty() and m == P[0] and m.hp < m.maxhp * 0.4
	if float(m.cd.get("p", 0.0)) > 0.0:
		return
	var PC: Dictionary = pocao_cfg()
	var rec := float(PC.get("recarga", 40.0))
	if m.pocao_tipo == "escudo":
		escudar(m, m.maxhp * float(PC.get("escudo_pct", 0.25)))
		m.escudo_t = float(PC.get("escudo_duracao", 4.0))
		m.cd["p"] = rec
		fx.ring(m.x, m.y + 12.0, 44.0, Color(0.45, 0.75, 1.0), 0.7, 3.0)
		sfx.play("pocao_escudo", -6.0 + dist_db(m.x, m.y), 1.0)
		if helmy_pocao:
			narracao_anunciar("pocao")
		return
	if m.hp >= m.maxhp - 0.01:
		if not P.is_empty() and m == P[0]:
			sfx.play("block", -6.0)
		return
	curar(m, m.maxhp * float(PC.get("cura_pct", 0.30)), true)
	m.cd["p"] = rec
	IMPACTO.som_cura(self)
	fx.ring(m.x, m.y + 12.0, 44.0, Color(0.95, 0.3, 0.35), 0.7, 3.0)
	sfx.play("pocao_cura", -6.0 + dist_db(m.x, m.y), 1.0)
	if helmy_pocao:
		narracao_anunciar("pocao")


## Emote: só desenho, sem efeito no jogo. Com `emocao` é a roda do T (nucleo/emotes.gd,
## números em data/emotes.json); sem ela, o emote de texto equipado na Coleção.
## Quem decide é sempre o anfitrião (ou o jogo local): o balão vai no snapshot para todos.
func tocar_emote(m: Fighter, emocao: String = "") -> void:
	if emocao != "":
		if not emocao in EMOTES.IDS or m.emote_cd > 0.0:
			return
		m.emote = emocao
		m.emote_t = EMOTES.num("duracao_balao", 2.0)
		m.emote_cd = EMOTES.num("antispam", 1.5)
		sfx.play("emote_pop", -6.0)
		return
	var txt_emote := COL.texto_emote(m.emote_eq)
	if txt_emote == "" or m.emote_t > 2.0:
		return
	m.emote = txt_emote
	m.emote_t = 2.5
	if not P.is_empty() and m == P[0]:
		sfx.play("emote_pop", -6.0)


## Jogador deste PC escolheu na roda: convidado manda a intenção, anfitrião valida e distribui.
func pedir_emote(emocao: String) -> void:
	if emocao == "" or P.is_empty():
		return
	if net.is_client_match():
		net.send_emote(emocao)
	else:
		tocar_emote(P[0], emocao)


# em_si = ALT + skill: pede para cair no próprio herói (nucleo/em_si.gd)
func queue_press(m: Fighter, k: String, em_si := false) -> void:
	if k == "p":
		if net.is_client_match() and not P.is_empty() and m == P[0]:
			net.send_press("p")   # em rede quem usa a poção é o anfitrião
			return
		use_pocao(m)
		return
	if net.is_client_match() and not P.is_empty() and m == P[0]:
		net.send_press(k, em_si)   # em rede quem usa a skill é o anfitrião
		return
	if m.cls == "sirius" and k in ["q", "qs", "qc"]:
		SK["sirius"].tecla(m, k)
	if k in ["qs", "qc"]:
		return   # soltar e cancelar a Lança não são skill
	if em_si:
		m.em_si[k] = true
	else:
		m.em_si.erase(k)
	m.set("p" + k, true)
	if not P.is_empty() and m == P[0]:
		in_buf[k] = BUF_T
	elif m.peer != 0:
		m.buf[k] = BUF_T


func read_input() -> void:
	if not FocoJanela.ativo(): _adm_limpar_input_heroi(); return
	var m: Fighter = P[0]
	if adm_fantasma:
		_adm_limpar_input_heroi()   # WASD voa a câmera, o herói não anda nem usa skill
		return
	if auto_play:
		run_ai(m, ai_target(m), DT)
		return
	var ctl := local_controls()
	m.mx = ctl["mx"]
	m.my = ctl["my"]
	if adm_edit != "" or pick_open:
		m.mx = 0.0
		m.my = 0.0
	elif UICHAT.digitando(self):
		# Digitar não congela o boneco: setas e controle continuam movendo.
		# WASD vira texto enquanto o foco está no chat.
		m.mx = Input.get_axis("ui_left", "ui_right")
		m.my = Input.get_axis("ui_up", "ui_down")
		var eixo := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if eixo.length() > 0.2:
			m.mx = eixo.x
			m.my = eixo.y
	m.ax = ctl["aim"].x
	m.ay = ctl["aim"].y
	m.fire = ctl["fire"]
	if admin_console_aberto or pick_open:
		m.fire = false
	m.eh = ctl["eh"] and not UICHAT.digitando(self)


# teclado + mouse + controle do jogador deste PC (as teclas vêm de nucleo/controles.gd)
const BARRA_SKILLS := Rect2(305, 510, 560, 85)   # skills e ícones ao lado, com folga
var camada_hud: Node2D = null
var camada_usada := false
var camada_placar: Node2D = null
var placar_usado := false
var mira_lida := Vector2.ZERO   # mira do jogador na última leitura e o quadro dela
var mira_quadro := -1

func local_controls() -> Dictionary:
	var mx := Input.get_axis(CTRL.A("esq"), CTRL.A("dir"))
	var my := Input.get_axis(CTRL.A("cima"), CTRL.A("baixo"))
	var aim := get_local_mouse_position()
	if render3d and mira3d.is_valid():
		var a3: Vector2 = mira3d.call()
		if a3.is_finite():
			aim = a3
	if CTRL.usando_controle and not P.is_empty():
		aim = CTRL.mira_mundo(P[0])
	# WASD continua nos eixos da tela, mas o mouse influencia o ângulo (slider
	# "Mouse no WASD" nas Configurações, padrão em data/balance.json geral.mouse_no_wasd):
	# 0% = WASD puro da tela, 100% = WASD em volta da mira (W para o mouse, A/D de lado)
	if not P.is_empty() and not CTRL.usando_controle and (mx != 0.0 or my != 0.0):
		var geral: Dictionary = BAL.get("geral", {})
		var influencia: float = 0.0  # WASD puro, mouse so mira (Christopher)
		if influencia > 0.0:
			var v := mover_com_influencia_mouse(Vector2(mx, my), aim - Vector2(P[0].x, P[0].y), influencia,
				float(geral.get("mouse_no_wasd_perto_px", 48.0)), float(geral.get("mouse_no_wasd_longe_px", 168.0)))
			mx = v.x
			my = v.y
	mira_lida = aim
	mira_quadro = Engine.get_process_frames()
	return {"mx": mx, "my": my, "aim": aim, "fire": clique_basico.fogo,
		"eh": Input.is_action_pressed(CTRL.A("e"))}


# lê o botão do básico uma vez por quadro (a regra de toque e segurar está em nucleo/clique_basico.gd)
func passo_clique_basico(delta: float) -> void:
	if not _indicadores_range_lido:
		_decal_confirmacao_ligado()   # carrega data/indicadores_range.json
	# ALT + clique e a roda de pings não atacam
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		PINGS.bloquear_clique = false
	if not Input.is_action_pressed(CTRL.A("ataque")) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		clique_runa = false
	var pinging: bool = clique_runa or PINGS.bloquear_clique or Input.is_key_pressed(KEY_ALT) or not PINGS.segurando.is_empty()
	var m: Fighter = P[0] if not P.is_empty() else null
	# menu, carta, chat do ADM ou janela sem foco com a tecla segurada: a mira cancela em vez de ficar presa
	if m != null and m.aim != "" and not (play_controls_ok() and FocoJanela.ativo()):
		m.aim = ""
	var livre: bool = FocoJanela.ativo() and m != null and state == "play" and m.hp > 0.0 and not pinging and not pause_open and not pick_open \
		and not card_open and not admin_console_aberto and adm_edit == "" and not adm_fantasma
	var recarga: float = float(m.cd["b"]) if m != null else 0.0
	var pronto: bool = livre and recarga <= 0.0 and m.lock <= 0.0 and m.dash <= 0.0 and m.stun <= 0.0 and m.frz <= 0.0
	clique_basico.passo(Input.is_action_pressed(CTRL.A("ataque")), livre, livre and m.cls == "arc",
		bool(UIPA.CFG.valor(self, "atacar_segurando")), pronto, recarga, delta)


# W = para a mira, S = de costas, D = direita da mira, A = esquerda (eixo da tela: y para baixo)
static func mover_pela_mira(wasd: Vector2, para_mira: Vector2) -> Vector2:
	if para_mira.length() < 8.0:
		return wasd   # mouse em cima do herói: a direção ficaria girando, usa os eixos da tela
	var f := para_mira.normalized()
	var dir := Vector2(-f.y, f.x)
	return f * -wasd.y + dir * wasd.x


# pode usar os comandos da luta agora? (sem chat, pausa, cartas, escolha de herói ou edição ADM abertos)
static func mover_com_influencia_mouse(wasd: Vector2, para_mira: Vector2, influencia: float, perto_px := 48.0, longe_px := 168.0) -> Vector2:
	if wasd.length() < 0.001 or influencia <= 0.0:
		return wasd
	var dist := para_mira.length()
	if dist < 8.0:
		return wasd
	var alvo := mover_pela_mira(wasd, para_mira)
	var dif := wrapf(alvo.angle() - wasd.angle(), -PI, PI)
	# perto do herói a influência entra aos poucos; mirando para trás ela some
	var forca := clampf(influencia, 0.0, 1.0) * smoothstep(perto_px, maxf(longe_px, perto_px + 1.0), dist)
	forca *= clampf((PI - absf(dif)) / (PI * 0.5), 0.0, 1.0)
	return Vector2.from_angle(wasd.angle() + dif * forca) * wasd.length()


# W = para a mira, S = de costas, D = direita da mira, A = esquerda (eixo da tela: y para baixo)
func play_controls_ok() -> bool:
	# Cursor livre do Dojo só libera clique no menu. Ele nunca pode travar
	# Q/E/R/Shift, senão sobra só o ataque básico de skill shot.
	return state == "play" and P.size() >= 1 and not pause_open and not pick_open and not card_open and adm_edit == "" and not adm_fantasma


# comandos da luta vindos de qualquer lugar (tecla, botão do mouse ou do controle). true = usou o evento.
const PLAY_ACTIONS := ["ping", "ping_perigo", "ping_caminho", "ping_sumiu", "ping_ajuda", "cancelar", "q", "e", "r", "dash", "pocao", "forma"]
var pad_axis_prev := {}   # gatilhos/analógicos: o evento repete enquanto segura, aqui só conta a borda

func play_action(event: InputEvent) -> bool:
	# ALT + clique: ping (segurar e arrastar abre a roda)
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and not PINGS.segurando.is_empty():
		PINGS.bloquear_clique = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		PINGS.segurando.clear()
		return true
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and (mb.alt_pressed or mb.ctrl_pressed or PINGS.segurando.get("fonte", "") == "alt"):
		if mb.pressed:
			PINGS.comecar_roda(self, "alt")
		else:
			PINGS.soltar_roda(self, "alt")
		return true
	if mode == "runas" and not clique_runa and ((mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed) or event.is_action_pressed(CTRL.A("ataque"))):
		if clicar_runa():
			return true
	var pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	# ALT + skill: no próprio herói (tecla ou botão do mouse; o controle não tem ALT)
	var mod := event as InputEventWithModifiers
	var em_si: bool = mod != null and mod.alt_pressed
	var used := false
	for id in PLAY_ACTIONS:
		if not event.is_action(CTRL.A(id)):
			continue
		if event is InputEventJoypadMotion:
			var now := Input.is_action_pressed(CTRL.A(id))
			if now == bool(pad_axis_prev.get(id, false)):
				used = true
				continue
			pad_axis_prev[id] = now
			used = play_press(id, now, pad) or used
		elif event.is_action_pressed(CTRL.A(id)):
			used = play_press(id, true, pad, em_si) or used
		elif event.is_action_released(CTRL.A(id)):
			used = play_press(id, false, pad) or used
	return used


## Clique em cima de uma runa ao alcance: começa a canalizar em vez de atacar. Longe dela, o clique ataca normal.
func clicar_runa() -> bool:
	var i: int = HUD_RUNAS.no_cursor(self)
	if i < 0 or not RUNAS.pode_pedir(P[0], runas["lista"][i]):
		return false
	clique_runa = true
	if net.is_client_match():
		net.send_runa(i)   # em rede quem começa a canalização é o anfitrião
	else:
		RUNAS.pedir(self, P[0], i)
	return true


func play_press(id: String, down: bool, pad: bool, em_si := false) -> bool:
	var m: Fighter = P[0]
	var alive: bool = m.hp > 0.0
	match id:
		"ping":   # funciona até caído
			if pad:
				if down:
					var w := CTRL.mira_mundo(m)
					PINGS.pingar(self, PINGS.tipo_no_ponto(self, w.x, w.y), w.x, w.y)
			elif down:
				PINGS.comecar_roda(self, "tecla")
			else:
				PINGS.soltar_roda(self, "tecla")
		"ping_perigo", "ping_caminho", "ping_sumiu", "ping_ajuda":
			if down:
				if not pad and id == "ping_perigo":
					var ponto: Vector2 = PINGS.ponto_mouse(self)
					PINGS.pingar(self, "alerta", ponto.x, ponto.y)
				else:
					PINGS.pingar(self, id.trim_prefix("ping_"), m.ax, m.ay)
		"cancelar":
			if not down or m.aim == "":
				return false   # sem mira aberta o botão segue o caminho normal
			m.aim = ""
			if lanca_segura:
				lanca_segura = false
				queue_press(m, "qc")
			sfx.play("click", -8.0, 0.8)
		"q", "e", "r":
			# segura para mirar e solta para usar
			if down:
				if alive and em_si and EM_SI.vale(self, m, id):
					m.aim = ""
					queue_press(m, id, true)
				elif alive:
					press_skill(m, id)
			elif id == "q" and lanca_segura:
				lanca_segura = false
				m.aim = ""
				if alive:
					queue_press(m, "qs")
			elif m.aim == id:
				m.aim = ""
				if alive:
					queue_press(m, id)
		"dash":
			if down and alive:
				queue_press(m, "s")
		"pocao":
			if down and alive:
				queue_press(m, "p")
		"forma":
			if mode == "treino" and not m.cls in ["aion", "sirius"]:
				return false   # no Dojo, C sem recarga para quem nao troca de forma
			if down and alive:
				queue_press(m, "f")
	return true


# botões do controle fora da luta (e START/BACK sempre): A clica, B volta, START pausa
func pad_menu_event(event: InputEvent) -> void:
	var jb := event as InputEventJoypadButton
	if jb == null:
		return
	if jb.button_index == JOY_BUTTON_START and jb.pressed:
		CTRL.tecla(KEY_ESCAPE)
		return
	if jb.button_index == JOY_BUTTON_A:
		if state in ["over", "vs"] and not pause_open:
			if jb.pressed:
				CTRL.tecla(KEY_SPACE)
		else:
			CTRL.clicar(self, jb.pressed)
		return
	if jb.button_index == JOY_BUTTON_B and jb.pressed:
		CTRL.tecla(KEY_ESCAPE)
		return
	# aba HERÓIS: D-pad para cima/baixo troca de herói (a lista rola junto), esquerda/direita troca a skill
	if jb.pressed and state == "hub" and hub_tab == "herois" and not pause_open:
		match jb.button_index:
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_LEFT_SHOULDER:
				UIH.PERSONAGENS.cycle(self, -1)
			JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_RIGHT_SHOULDER:
				UIH.PERSONAGENS.cycle(self, 1)
			JOY_BUTTON_DPAD_LEFT:
				UIH.PERSONAGENS.key(self, KEY_UP)
			JOY_BUTTON_DPAD_RIGHT:
				UIH.PERSONAGENS.key(self, KEY_DOWN)

# Q/E/R: segura para mirar (indicador na tela) e solta para usar; skills sem indicador saem na hora
var lanca_segura := false   # Sirius: a tecla da Lança do Trovão está presa neste PC

func press_skill(m: Fighter, k: String) -> void:
	var ind: String = sk(m, k).get("indicador", "linha")
	var instant: bool = ind == "nenhum" or gv("conjurar_ao_soltar", 1.0) < 0.5 or (m.cls == "dk" and k == "e" and m.mark_t > 0.0) \
		or (m.cls == "aurelia" and k == "r" and SK["aurelia"].na_ult(m)) \
		or (m.cls == "sirius" and ((k == "r" and SK["sirius"].na_ult(m)) or (k == "q" and SK["sirius"].lobo(m) and SK["sirius"].orbe(self, m) != null))) \
		or (m.cls == "gravion" and k == "q" and SK["gravion"].esfera(self, m) != null)   # o segundo toque sai na hora
	if m.cls == "sirius" and k == "r" and not SK["sirius"].lobo(m):
		sfx.play("click", -8.0, 0.7)   # a ult só existe como Raijin
		return
	if instant:
		queue_press(m, k)
	else:
		m.aim = k
		if m.cls == "sirius" and k == "q" and not SK["sirius"].lobo(m):
			lanca_segura = true
			queue_press(m, "q")   # a Lança carrega enquanto a tecla está presa


func admin_abrir_console() -> void:
	admin_console_aberto = true
	if admin_linhas.is_empty():
		admin_saida(ADMINC.ajuda(admin_cargo_atual()), "console")
	queue_redraw()

func admin_abrir_apos_cargo() -> void:
	await admin_atualizar_cargo()
	if admin_pode_abrir() and admin_tela_ok():
		admin_abrir_console()

## So abre onde o console e desenhado, e nunca no meio de um texto (no teclado
## brasileiro a mesma tecla faz o acento agudo).
func admin_tela_ok() -> bool:
	var foco := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return state in ["hub", "play", "over"] and not (foco is LineEdit) and not UICHAT.digitando(self)

## Tem cargo mas entrou so neste PC: mostra a aba Admin, que explica o que falta.
func admin_mostrar_motivo() -> void:
	if admin_online() or not bool(settings.get("modo_admin", true)):
		return
	UIPA.CFG.aba = "admin"
	open_settings()
	queue_redraw()

## Clique na frase do canto (so para quem tem cargo, na partida) abre o console.
## Com ele aberto, o X fecha e o clique nao atravessa para a tela de tras.
func admin_clique_hint(event) -> bool:
	if not (event is InputEventMouseButton) or not event.pressed:
		return false
	var mp: Vector2 = get_canvas_transform().affine_inverse() * event.position
	if admin_console_aberto:
		if event.button_index == MOUSE_BUTTON_LEFT and UIADMIN.fechar_rect(self).has_point(mp):
			admin_console_aberto = false
			queue_redraw()
			return true
		return state == "hub" or UIADMIN.caixa_rect(self).has_point(mp)
	if event.button_index != MOUSE_BUTTON_LEFT or pause_open or not is_adm:
		return false
	if state != "play" or not ADMINC.hint_rect().has_point(mp):
		return false
	if admin_pode_abrir():
		admin_abrir_console()
	else:
		admin_mostrar_motivo()
	return true

func admin_tecla(event) -> bool:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	var crase: bool = ADMINC.eh_tecla_crase(event)
	if crase and admin_console_aberto:
		admin_console_aberto = false
		queue_redraw()
		return true
	if crase:
		if not admin_tela_ok():
			return false
		if admin_pode_abrir():
			admin_abrir_console()
			return true
		if admin_tem_cargo():
			admin_mostrar_motivo()
			return true
		if admin_online() and bool(settings.get("modo_admin", true)):
			admin_abrir_apos_cargo()
		return false
	if not admin_console_aberto:
		return false
	if not admin_pode_abrir():
		admin_console_aberto = false
		return false
	match event.keycode:
		KEY_ESCAPE:
			admin_console_aberto = false
		KEY_ENTER, KEY_KP_ENTER:
			var cmd := admin_console_texto
			admin_console_texto = ""
			admin_saida(["> " + cmd], "console")
			admin_executar(cmd, "console")
		KEY_BACKSPACE:
			if admin_console_texto.length() > 0:
				admin_console_texto = admin_console_texto.substr(0, admin_console_texto.length() - 1)
		_:
			if event.unicode >= 32:
				admin_console_texto += char(event.unicode)
	queue_redraw()
	return true

func _input(event: InputEvent) -> void:
	if FocoJanela.deve_consumir_evento(event): get_viewport().set_input_as_handled(); return
	if admin_tecla(event) or admin_clique_hint(event):
		get_viewport().set_input_as_handled()
		return
	# ESC na tela de login: confirma e fecha o jogo (nao abre menu nem trava).
	if state == "login" and not tela_login.aguardando and tela_login.auto_t <= 0.0 and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if has_meta("confirma_fechar") and is_instance_valid(get_meta("confirma_fechar")) and get_meta("confirma_fechar").visible: get_meta("confirma_fechar").hide(); return
		var confirma := ConfirmationDialog.new()
		confirma.title = "Fechar o jogo"
		confirma.dialog_text = "Fechar o Arena of Ascendants?"
		confirma.ok_button_text = "Fechar"
		confirma.cancel_button_text = "Continuar"
		var painel := StyleBoxFlat.new()
		painel.bg_color = Color(0.04, 0.09, 0.22, 0.98)
		painel.border_color = Color(0.98, 0.78, 0.25)
		painel.set_border_width_all(2)
		painel.set_corner_radius_all(6)
		painel.set_content_margin_all(18.0)
		confirma.add_theme_stylebox_override("panel", painel)
		confirma.add_theme_color_override("font_color", Color.WHITE)
		confirma.add_theme_color_override("title_color", Color(0.98, 0.78, 0.25))
		add_child(confirma)
		confirma.confirmed.connect(get_tree().quit)
		confirma.canceled.connect(confirma.queue_free)
		set_meta("confirma_fechar", confirma); confirma.popup_centered()
		return
	# observador fantasma: arrastar o botão direito gira e inclina a câmera
	if adm_fantasma and state in ["play", "over"] and not adm_open and not pause_open:
		var mb_obs := event as InputEventMouseButton
		if mb_obs != null and mb_obs.button_index == MOUSE_BUTTON_RIGHT:
			adm_obs_arrastando = mb_obs.pressed
			get_viewport().set_input_as_handled()
			return
		var mm_obs := event as InputEventMouseMotion
		if mm_obs != null and adm_obs_arrastando:
			adm_obs_giro_graus = wrapf(adm_obs_giro_graus + mm_obs.relative.x * 0.25, -180.0, 180.0)
			adm_obs_inclinacao = clampf(adm_obs_inclinacao - mm_obs.relative.y * 0.2,
				adm_obs_num("inclinacao_min_graus", 25.0), adm_obs_num("inclinacao_max_graus", 85.0))
			get_viewport().set_input_as_handled()
			return
	if state == "pos":
		pos_ui.entrada(self, event)
		return
	if state in ["selecao", "fim"]:
		return   # as telas modulares (interface/tela_selecao.gd, tela_fim_partida.gd) cuidam do mouse e do teclado
	# tela de trocar teclas esperando a tecla nova: ela pega o evento antes de tudo
	if pause_open and pause_page == "teclas" and UIT.capturando():
		if UIT.capturar(self, event):
			get_viewport().set_input_as_handled()
		return
	# escolha de cartas com controle: D-pad/analógico escolhe, A pega, Y sorteia de novo
	if card_open and state == "play" and not pause_open and UIC.pad(self, event):
		get_viewport().set_input_as_handled()
		return
	# usou mouse/teclado de novo: a mira e os nomes das teclas voltam para o mouse/teclado
	var mm := event as InputEventMouseMotion
	if CTRL.usando_controle and ((mm != null and state == "play" and not pause_open and mm.relative.length() > 3.0) or (event is InputEventKey and event.is_pressed() and event.device != CTRL.DEV_FALSO)):
		CTRL.usando_controle = false
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if not CTRL.valido(event.device):
			return   # teclado analógico/aparelho que não é controle: ignora
		if event is InputEventJoypadButton and event.is_pressed():
			CTRL.usando_controle = true
		var jb := event as InputEventJoypadButton
		var fixed: bool = jb != null and jb.button_index == JOY_BUTTON_START
		if assistindo() and jb != null and jb.pressed and not pause_open and not UICHAT.digitando(self) \
				and jb.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			trocar_espectador(-1 if jb.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER] else 1)
			return
		if play_controls_ok() and not fixed:
			play_action(event)
		elif state != "editor":
			pad_menu_event(event)
		return
	if state == "editor":
		UIE.input(self, event)
		return
	# roda de emotes: segurar T abre, soltar T confirma na direção do mouse, Esc cancela.
	# Não consome movimento nem skills: WASD, mouse e Q/E/R/SHIFT seguem normais com ela aberta.
	var ke_emote := event as InputEventKey
	if ke_emote != null and state == "play" and not UICHAT.digitando(self) and not pause_open and not card_open and not pick_open and not adm_fantasma:
		if ke_emote.keycode == KEY_T and not ke_emote.echo:
			if ke_emote.pressed:
				EMOTES.abrir(self)
			else:
				pedir_emote(EMOTES.soltar(self))
			return
		if ke_emote.keycode == KEY_ESCAPE and ke_emote.pressed and EMOTES.aberta:
			EMOTES.cancelar()
			return
	if mode == "treino" and state == "play" and not pause_open and not pick_open and not UICHAT.digitando(self) and not adm_fantasma:
		var ke_dojo := event as InputEventKey
		if ke_dojo != null and ke_dojo.pressed and not ke_dojo.echo and ke_dojo.keycode == KEY_ESCAPE and not EMOTES.aberta:
			UIPA.open(self)   # ESC no Dojo abre só a aba do Dojo; sair é por ela
			get_viewport().set_input_as_handled()
			return
		# perto do terminal a tecla é dele, mesmo que o jogador use F em outra ação
		if ke_dojo != null and ke_dojo.pressed and not ke_dojo.echo and ke_dojo.keycode == DOJO.TECLA and DOJO.perto_terminal(self):
			UIP.open(self, "simulador")
			get_viewport().set_input_as_handled()
			return
	if play_controls_ok() and not (UICHAT.digitando(self) and event is InputEventKey) and not (event is InputEventMouseButton and UICHAT.sobre_painel_visivel(self)) and not event is InputEventMouseMotion and play_action(event):
		return
	var mb := event as InputEventMouseButton
	# controle deslizante das configurações preso no mouse (menu do ESC ou aba do hub): interface/ui_config.gd
	if slider_ativo != "" and event is InputEventMouse:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			UIPA.CFG.arrastar(self, get_canvas_transform().affine_inverse() * event.position)
		elif event is InputEventMouseMotion or (mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed):
			UIPA.CFG.soltar(self)
		get_viewport().set_input_as_handled()
		return
	if pause_open and state in ["play", "over", "hub", "login"] and event is InputEventMouse:
		if state == "hub":
			get_viewport().set_input_as_handled()   # overlay modal, clique não atravessa
		var pos_menu: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			UIPA.click(self, pos_menu)
		return
	if chat_resize_ativo != "" and (state in ["play", "over"] or (state == "hub" and lan_open)):
		var mp_resize := get_global_mouse_position()
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			UICHAT.soltar_resize(self)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				UICHAT.arrastar_resize(self, chat_painel(), mp_resize)
			else:
				UICHAT.soltar_resize(self)
			get_viewport().set_input_as_handled()
			return
	if chat_slider_ativo != "" and (state in ["play", "over"] or (state == "hub" and lan_open)):
		var mp_slider := get_global_mouse_position()
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			UICHAT.soltar_slider(self)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				UICHAT.arrastar_slider(self, chat_painel(), mp_slider)
			else:
				UICHAT.soltar_slider(self)
			get_viewport().set_input_as_handled()
			return
	if mb != null and mb.pressed and (state in ["play", "over"] or (state == "hub" and lan_open)):
		var painel_chat := chat_painel()
		var mp_chat := get_global_mouse_position()
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and UICHAT.roda(self, painel_chat, mp_chat, 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1):
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and (painel_chat.grow(8).has_point(mp_chat) or chat_config_open) and UICHAT.clique(self, painel_chat, mp_chat):
			get_viewport().set_input_as_handled()
			return
	if mb != null and mb.pressed and pick_open and state == "play" and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		UIP.wheel(self, 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1, get_canvas_transform().affine_inverse() * mb.position)
		return
	if mb != null and mb.pressed and state in ["play", "over"] and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# rodinha em cima do minimapa: zoom dele. No resto da tela: câmera, para cima aproxima, para baixo afasta (destravada no observador ADM)
		var giro := 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1
		if not MINIMAPA.roda(self, get_canvas_transform().affine_inverse() * mb.position, giro):
			adm_aplicar_roda_zoom(giro)
		return
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and assistindo() \
			and not card_open and not pick_open and not pause_open and not UICHAT.digitando(self) and not adm_open:
		var mp_spect := get_global_mouse_position()
		if (spect_botoes.get("anterior", Rect2()) as Rect2).has_point(mp_spect):
			trocar_espectador(-1)
		elif (spect_botoes.get("proximo", Rect2()) as Rect2).has_point(mp_spect):
			trocar_espectador(1)
		else:
			trocar_espectador(1)   # clique em qualquer lugar da arena: próximo lutador
		return
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and card_open and state == "play":
		UIC.click(self, get_global_mouse_position())
		return
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and pick_open and state == "play":
		UIP.click(self, get_canvas_transform().affine_inverse() * mb.position)
		return
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and state == "hub" and not admin_console_aberto and not logout_confirm:
		if UIH.CONQUISTAS.adm_alternar(self, get_global_mouse_position()):
			return
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if state == "vs":
			if not net.is_client_match():
				versus_pular()
			return
		var mp := get_global_mouse_position()
		if state == "hub":
			# posição do próprio evento, no espaço do desenho, não a do cursor
			mp = get_global_transform_with_canvas().affine_inverse() * mb.position
			if logout_confirm:
				# modal de saída manda: engrenagem atrás dele não atravessa
				UIH.click(self, mp)
				get_viewport().set_input_as_handled()
				return
		if state == "hub" and gear_rect().has_point(mp):
			# Consome sempre: engrenagem nunca vira perfil, sair da conta ou
			# fechar painel. Com modal de saída ou painel ADM abertos, não faz
			# nada; fora isso, só abre configurações sem trocar a aba.
			if not admin_console_aberto and not lan_open and UIH.janela(self) == null:
				navegacao_hub.sincronizar(hub_tab, logout_confirm)
				if navegacao_hub.ao_clicar_engrenagem(pause_open) == NAVHUB.ACAO_ABRIR_CONFIGURACOES:
					open_settings()
			get_viewport().set_input_as_handled()
			return
		if state == "login":
			pass   # a tela de login (interface/tela_login.gd) cuida dos próprios cliques
		if state == "menu":
			UIS.click(self, mp)
		if state == "hub":
			if lan_open:
				UILAN.click(self, mp)
			else:
				UIH.click(self, mp)
				if logout_confirm or pause_open:
					get_viewport().set_input_as_handled()
		return
	# selecao solo (estado menu): rodinha sobre a grade rola a grade, fora
	# troca de heroi. Faltava este roteamento e so o clique na barra rolava.
	if mb != null and mb.pressed and state == "menu" and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		UIS.wheel(self, 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1,
			get_canvas_transform().affine_inverse() * mb.position)
		return
	if state == "menu" and UIS.arrastando_barra:
		if event is InputEventMouseMotion:
			UIS.arrastar_barra(self, get_canvas_transform().affine_inverse() * event.position)
			return
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			UIS.soltar_barra()
			return
	if mb != null and mb.pressed and state == "hub" and not logout_confirm and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var wd := 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		if not lan_open and not admin_console_aberto and not pause_open:
			UIH.wheel(self, wd, get_canvas_transform().affine_inverse() * mb.position)
		return
	var ke := event as InputEventKey
	if ke == null or not ke.pressed:
		return
	if state == "login" and pause_open:
		UIPA.key(self, ke.keycode)
		get_viewport().set_input_as_handled()
		return
	if state == "login":
		if ke.keycode == KEY_ESCAPE and not ke.echo:
			# ESC no login só cancela o automático. Nunca abre menu nem fecha o jogo.
			tela_login.cancelar_auto()
			get_viewport().set_input_as_handled()
		return   # o texto e o TAB ficam com a tela de login (interface/tela_login.gd)
	if ke.keycode == KEY_F5:
		reload_balance()
		return
	if ke.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
	if ke.echo:
		return
	if state == "vs":
		if net.playing():
			return
		if ke.keycode == KEY_ESCAPE:
			state = "menu"
			UIS.reset(self)
		elif ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			versus_pular()
		return
	if state == "menu":
		UIS.key(self, ke.keycode)
		return
	if state == "hub":
		navegacao_hub.sincronizar(hub_tab, logout_confirm)
		var nome_tecla := "enter" if ke.keycode == KEY_ENTER else ("kp_enter" if ke.keycode == KEY_KP_ENTER else ("esc" if ke.keycode == KEY_ESCAPE else "outra"))
		if logout_confirm:
			# Modal de sair da conta: ESC cancela, Enter e o resto não atravessam.
			if navegacao_hub.ao_teclar(nome_tecla) == NAVHUB.ACAO_CANCELAR_SAIDA:
				logout_confirm = false
			get_viewport().set_input_as_handled()
			return
		# a sala online tem campos próprios (chat, código, senha): lá o Enter é decidido por UILAN.key
		if NAVHUB.eh_enter(nome_tecla) and not pause_open and not lan_open and not UICHAT.digitando(self) and not UIH.CAMPOS.com_foco(self):
			get_viewport().set_input_as_handled()
			return
		if lan_open and not pause_open and UILAN.key(self, ke.keycode):
			return
			get_viewport().set_input_as_handled()
			return
		if UIH.CAMPOS.com_foco(self):
			if ke.keycode == KEY_ESCAPE:
				UIH.CAMPOS.soltar(self)
			return   # digitando: nenhuma tecla vira atalho do hub
		if pause_open:
			UIPA.key(self, ke.keycode)
			return
		if chat_open and not UICHAT.digitando(self) and ke.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			open_chat()
			return
		if UICHAT.digitando(self):
			if ke.keycode == KEY_ESCAPE:
				close_chat()
				get_viewport().set_input_as_handled()
			return
		if city.has("le") and city["le"].has_focus():
			if ke.keycode == KEY_ESCAPE:
				city["le"].release_focus()
			return
		if ke.keycode == KEY_ESCAPE and hub_tab == "cidade" and UIH.UICITY.has_panel(self):
			UIH.UICITY.close_panel(self)
			return
		if ke.keycode == KEY_ESCAPE and UIH.voltar(self):
			get_viewport().set_input_as_handled()
			return
		if ke.keycode == KEY_ESCAPE:
			# nas abas do hub o ESC volta para a tela principal do hub (Jogar),
			# sem sair do jogo e sem voltar para o login. Diferente do Dojo,
			# onde ESC so abre pausa/configuracoes e nao sai do treino.
			if hub_tab != "jogar":
				UIH.set_tab(self, "jogar")
				sfx.play("click")
				get_viewport().set_input_as_handled()
				return
			# ja na tela principal do hub, o ESC abre o menu: continuar,
			# configurações e fechar jogo
			UIPA.open(self)
			return
		UIH.key(self, ke.keycode)
		return
	else:
		if chat_open:
			if ke.keycode == KEY_ESCAPE:
				close_chat()
				get_viewport().set_input_as_handled()
			return
		if pause_open:
			UIPA.key(self, ke.keycode)
			get_viewport().set_input_as_handled()
			return
		if pick_open:
			UIP.key(self, ke.keycode)
			get_viewport().set_input_as_handled()
			return
		if card_open and state == "play" and ke.keycode != KEY_ESCAPE:
			UIC.key(self, ke.keycode)
			get_viewport().set_input_as_handled()
			return
		if adm_edit != "":
			if ke.keycode == KEY_ESCAPE:
				adm_cancel_edit()
				le_adm.release_focus()
				get_viewport().set_input_as_handled()
			return
		if state == "over" and ke.keycode == KEY_SPACE and not adm_fantasma and msg_t > 0.35 and not UICHAT.digitando(self) and not net.is_client_match():
			msg_t = 0.35  # pula a espera do fim da rodada
			sfx.play("click", -6.0)
			return
		if ke.keycode in [KEY_ENTER, KEY_KP_ENTER] and P.size() >= 2:
			open_chat()
			get_viewport().set_input_as_handled()
			return
		if ke.keycode == KEY_ESCAPE:
			if admin_console_aberto:
				adm_open = false
				return
			UIPA.open(self)   # também no fim da rodada: sair da partida ou fechar o jogo
			return
		if mode == "treino" and state == "play" and not adm_fantasma and training_key(ke.keycode):
			return
		if assistindo() and not UICHAT.digitando(self) and ke.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
			# morto, Tab troca de assistido (segurar continua mostrando o placar)
			var dir_spect := -1 if ke.keycode in [KEY_LEFT, KEY_A] or (ke.keycode == KEY_TAB and ke.shift_pressed) else 1
			trocar_espectador(dir_spect)
			get_viewport().set_input_as_handled()
			return
		# Q/E/R/SHIFT e pings: play_action() no começo do _input (teclas trocáveis)

# telas mais largas (16:9) ou mais altas que 960x600: a área do jogo fica no meio e o
# fundo/arena preenche as laterais (project.godot: stretch aspect = expand)
var scr_off := Vector2.ZERO
var scr_size := Vector2(960, 600)

func screen_rect() -> Rect2:
	return Rect2(-scr_off, scr_size)


func fit_screen() -> void:
	var vs := get_viewport().get_visible_rect().size
	var off := ((vs - Vector2(960, 600)) * 0.5).floor()
	off = Vector2(maxf(0.0, off.x), maxf(0.0, off.y))
	if off != scr_off or vs != scr_size:
		scr_off = off
		scr_size = vs
		get_viewport().canvas_transform = Transform2D(0.0, scr_off)
		if ui_layer != null:
			ui_layer.offset = scr_off


func _process(delta: float) -> void:
	var medida := MEDIDOR.agora()
	if not headless:
		fit_screen()
	passo_clique_basico(delta)
	tick(delta)
	sync_telas()
	# hub e seleção mostram arte grande esticada até a tela: sem suavizar, ela serrilha
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if state in ["hub", "menu"] else CanvasItem.TEXTURE_FILTER_NEAREST
	if not headless:
		update_transition(delta)
		queue_redraw()
	MEDIDOR.somar(MEDIDOR.LUTA, medida)


func setup_transition() -> void:
	trans_layer = CanvasLayer.new()
	trans_layer.layer = 100
	add_child(trans_layer)
	trans_dark = ColorRect.new()
	trans_dark.color = Color(0, 0, 0, 0)
	trans_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trans_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	trans_layer.add_child(trans_dark)
	trans_img = TextureRect.new()
	trans_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trans_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trans_img.stretch_mode = TextureRect.STRETCH_SCALE
	trans_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	trans_img.visible = false
	trans_layer.add_child(trans_img)


# telas que contam como "lugares" diferentes (o fim de partida fica na mesma tela da luta)
func screen_key() -> String:
	if state == "over":
		return "play"
	if state == "hub":
		return "hub:" + hub_tab
	return state


func update_transition(delta: float) -> void:
	if trans_img == null:
		return
	var key := screen_key()
	if key != last_screen:
		if last_screen != "" and gv("transicoes", 1.0) > 0.5:
			var img := get_viewport().get_texture().get_image()
			if img != null and not img.is_empty():
				trans_img.texture = ImageTexture.create_from_image(img)
				trans_t = 1.0
		last_screen = key
	if trans_t > 0.0:
		trans_t = maxf(0.0, trans_t - delta / TRANS_DUR)
		var k := trans_t * trans_t * (3.0 - 2.0 * trans_t)
		trans_img.visible = trans_t > 0.0
		trans_img.modulate = Color(1, 1, 1, k)
		trans_dark.color = Color(0.02, 0.02, 0.04, sin(PI * (1.0 - trans_t)) * 0.4)
	else:
		trans_img.visible = false
		trans_dark.color = Color(0, 0, 0, 0)


# faixa por contexto. tema_principal é o tema épico do login/menu e
# tema_calmo é a mix contida do mesmo tema no hub/treino/editor.
func musica_contexto() -> String:
	match state:
		"login", "menu":
			return "tema_principal"
		"vs", "selecao":
			return "selecao"
		"fim":
			return "tema_calmo"
		"hub":
			if hub_tab == "cidade":
				return "cidade"
			if hub_tab == "herois":
				return "selecao"
			return "tema_calmo"
		"editor":
			return "tema_calmo"
		"play", "over":
			if mode == "treino":
				return "tema_calmo"
			return "combate_final" if match_point() else "combate"
	return "tema_principal"


# música da decisão: só quando a rodada em jogo pode mesmo fechar a partida
func match_point() -> bool:
	return not pontos_matchpoint.is_empty()


func amb_do_mapa() -> String:
	match map_name:
		"floresta":
			return "amb_floresta"
		"deserto":
			return "amb_deserto"
		"gelo":
			return "amb_gelo"
		"vulcao":
			return "amb_vulcao"
	return "amb_ceu"


# loops de ambiente/zona/buff e avisos de recarga pronta (só o jogador)
func snd_step() -> void:
	if headless:
		return
	var amb := ""
	if state in ["play", "over"]:
		amb = amb_do_mapa()
	elif state == "hub" and hub_tab == "cidade":
		amb = "amb_cidade"
	for k in ["amb_ceu", "amb_floresta", "amb_deserto", "amb_gelo", "amb_vulcao", "amb_cidade"]:
		sfx.set_loop(k, k == amb, -14.0)
	if state != "play":
		sfx.stop_loops_except([amb])
		snd_zona_fechando = false
	if P.is_empty() or state != "play":
		return
	var me: Fighter = P[0]
	var buff_on := me.buff_dano_t > 0.0 or me.buff_vel_t > 0.0 or me.regen_t > 0.0
	if sfx.loops.has("buff_loop") and sfx.loops["buff_loop"].playing and not buff_on:
		sfx.play("buff_acaba", -8.0)
	sfx.set_loop("buff_loop", buff_on and me.hp > 0.0, -16.0)
	for k in ["q", "e", "s", "p"]:
		var cur := float(me.cd.get(k, 0.0))
		var prev := float(snd_cd_prev.get(k, 0.0))
		if prev > 0.0 and cur <= 0.0 and me.hp > 0.0:
			sfx.play("pocao_pronta" if k == "p" else "skill_pronta", -8.0)
		snd_cd_prev[k] = cur
	if me.cls == "brom" and me.ult >= 100.0 and not bool(snd_cd_prev.get("furia", false)):
		snd_cd_prev["furia"] = true
		sfx.play("furia_cheia", -4.0)
	elif me.ult < 100.0:
		snd_cd_prev["furia"] = false


# um passo do jogo inteiro (separado do _process para as ferramentas rodarem partidas em alta velocidade)
func tick(delta: float) -> void:
	if state == "pos":
		pos_ui.atualizar(delta)
	DT = minf(delta, 0.033)
	if fx.hitstop > 0.0:
		fx.hitstop -= delta
		DT *= 0.08
	DT *= fx.time_scale()
	if state == "play" or state == "over":
		DT *= float(adm.get("speed", 1.0))
	adm_msg_t = maxf(0.0, adm_msg_t - delta)
	adm_obs_passo(delta)
	hadm_msg_t = maxf(0.0, hadm_msg_t - delta)
	unlock_t = maxf(0.0, unlock_t - delta) if state == "hub" else unlock_t
	if state == "play" and not net.is_client_match():
		for m in P:
			if m.emote_t > 0.0:
				m.emote_t = maxf(0.0, m.emote_t - delta)
			if m.emote_cd > 0.0:
				m.emote_cd = maxf(0.0, m.emote_cd - delta)
	if state != "play":
		EMOTES.cancelar()
	if login_layer != null and login_layer.visible != (state == "login" and not pause_open):
		sync_text_inputs()
	fx.shake_mul = float(settings.get("tremor", 1.0))
	fx.update(delta)
	PINGS.atualizar(self, delta)
	# na escolha de cartas o analógico anda o destaque (interface/ui_cards.gd, pad), não a setinha
	if not headless and not (card_open and state == "play" and not pause_open):
		CTRL.atualizar(self, delta, play_controls_ok())
	if not headless and state in ["play", "over"] and not render3d:
		atmos.update(delta)
		map_particles(delta)
	if music != null:
		music.play(musica_contexto())
		if Time.get_ticks_msec() < sfx.duck_until:
			music.duck(0.2)
	passo_matchpoint()
	snd_step()
	if not headless:
		update_lighting()
	if render3d:
		pass  # a cena 3D controla a câmera e o mapeamento do mundo para a tela
	elif state == "editor":
		UIE.update(self, delta)
		var ez: float = ed["zoom"]
		scale = Vector2(ez, ez)
		position = Vector2(480.0, 300.0) - ed["cam"] * ez
	elif state == "play" or state == "over":
		view_zoom = lerpf(view_zoom, view_zoom_target, minf(1.0, delta * 10.0))
		var z: float = fx.zoom * view_zoom
		scale = Vector2(z, z)
		update_cam(delta)
		# zoom puxando a câmera para o foco (golpe final, ult)
		var pan := clampf((fx.zoom - 1.0) / 0.4, 0.0, 1.0) * 0.9
		var cc := cam.lerp(fx.focus, pan)
		if map_bg_tex != null:
			cc = clamp_to_bg(cc, z)
		position = Vector2(480.0, 300.0) - cc * z + fx.offset()
	else:
		scale = Vector2.ONE
		position = Vector2.ZERO
	pick_t += delta
	if state != "play" or mode != "treino":
		pick_open = false
	if not state in ["play", "over", "hub", "login"]:
		pause_open = false
	var want := Input.MOUSE_MODE_HIDDEN if state == "play" and not admin_console_aberto and not pick_open and not card_open and not pause_open else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want and not headless:
		Input.mouse_mode = want
	if state == "menu":
		sel_anim += delta
		UIS.update(self, delta)
	if state == "hub":
		hub_anim += delta
		if hub_tab == "herois":
			UIH.PERSONAGENS.update(self, delta)
		elif hub_tab == "cidade":
			UIH.UICITY.update(self, delta)
		lvl_up_t = maxf(0.0, lvl_up_t - delta)
		hub_msg_t = maxf(0.0, hub_msg_t - delta)
	if state == "play" or state == "over":
		for m in P:
			m.say_t = maxf(0.0, m.say_t - delta)
		if bot_reply_t > 0.0:
			bot_reply_t -= delta
			var bots: Array = P.filter(func(o): return o != P[0] and not o.dummy)
			if bot_reply_t <= 0.0 and not bots.is_empty():
				say(bots[randi() % bots.size()], BOT_REPLIES[randi() % BOT_REPLIES.size()])
		if net.is_client_match():
			if card_open:
				card_tick(delta)   # convidado: a tela de cartas dele (as opções vêm do anfitrião)
			net.client_update(delta)   # convidado: quem roda a luta é o anfitrião
		elif pause_open and not net.playing():
			pass
		elif card_open:
			card_tick(delta)
		elif net.role == "host" and net.in_match and net.cartas_pendentes():
			net.cartas_passo(delta)   # o anfitrião já escolheu: espera os outros (o jogo fica parado)
		else:
			step()
			# puxões e teleportes depois do passo do lutador: garante que ninguém fique fora do chão pintado
			if floor_on and not render3d:
				for f in P:
					if f.hp > 0.0:
						clamp_arena(f)
	else:
		# fora da partida o chat só fica aberto na praça da cidade (antes ele fechava a cada quadro e não dava para digitar)
		if chat_open and not (state == "hub" and (hub_tab == "cidade" or lan_open)):
			close_chat()
	_depois_do_tick(delta)


# escolha de carta: o jogo fica parado até todos escolherem (no anfitrião e no convidado)
func card_tick(delta: float) -> void:
	if net.role == "host" and net.in_match:
		net.cartas_passo(delta)
	card_t += delta
	var anim0 := card_anim
	card_anim += delta
	# som de cada carta virando (no meio da virada, igual ao desenho de interface/ui_cards.gd)
	if card_pick < 0:
		for i in range(card_opts.size()):
			var meio := i * 0.1 + 0.4 / 2.6
			if anim0 < meio and card_anim >= meio:
				sfx.play("card_flip", 0.0, randf_range(0.92, 1.08))
				var rar := str(card_opts[i].get("raridade", ""))
				if rar == "lendaria":
					sfx.play("card_legend")
				elif rar == "maldita":
					sfx.play("card_curse")
	if card_pick < 0 and card_t >= ccfg("segundos_para_escolher", 15.0) - 5.0 and card_t - delta < ccfg("segundos_para_escolher", 15.0) - 5.0:
		sfx.play("carta_tempo", -4.0)
	if card_pick < 0 and card_t >= ccfg("segundos_para_escolher", 15.0):
		choose_card(randi() % card_opts.size())
	if card_pick >= 0 and card_anim >= 0.7:
		card_open = false
		if net.role == "host" and net.in_match:
			net.enviar_rivais()   # a carta do anfitrião aparece na lista dos outros


func _depois_do_tick(delta: float) -> void:
	if state in ["play", "over"]:
		if net.is_client_match() or not (card_open or (pause_open and not net.playing())):
			fx.skills.passo(self, DT)   # camadas de efeito e som das skills, no anfitrião e no convidado
		proj_visual.atualizar(proj, delta, float(projeteis_cfg().get("visual", {}).get("dissipacao_s", 0.18)))
	else:
		proj_visual.limpar()
	net.status_t = maxf(0.0, net.status_t - delta)
	UILAN.sync_inputs(self)
	UIH.CAMPOS.sincronizar(self)
	if city.has("adm_le") and is_instance_valid(city["adm_le"]) and not (state == "hub" and admin_console_aberto):
		city["adm_le"].visible = false
	if state == "vs":
		vs_t += delta
		if vs_t >= 0.45 and not vs_hit:
			vs_hit = true
			sfx.play("slam")
			sfx.play("apresenta_" + my_cls, -4.0)
			sfx.play_voice(my_cls, "select", -4.0)
			sfx.play("parry", -4.0, 0.8)
		# uma etapa real de carregamento por passo; a fração vai para a sala (rede)
		if carga_partida == null:
			iniciar_versus()
		carga_partida.passo(self)
		net.informar_carga(carga_partida.fracao())
		# começa quando todos carregaram e passou o tempo mínimo (ou, em rede, no tempo máximo)
		if not net.is_client_match() and state == "vs":
			var minimo := versus_regra("tempo_minimo_s", 3.5)
			var maximo := versus_regra("tempo_maximo_s", 25.0)
			if (versus_pronto() and vs_t >= minimo) or (vs_t >= maximo and carga_partida.pronto()):
				start_round()
	net.host_update(delta)

func step() -> void:
	if state == "play":
		boletim.passo(self, DT)
	gtime += DT
	for m in P:
		m.renascer_cargas_t = maxf(0.0, m.renascer_cargas_t - DT)
	for e in feed:
		e["t"] -= DT
	feed = feed.filter(func(e): return e["t"] > 0.0)
	streak_t = maxf(0.0, streak_t - DT)
	if state == "over":
		msg_t -= DT
		for m in P:
			m.anim += DT
			if m.hp <= 0.0:
				m.dead_t += DT
			m.x += m.kx * DT
			m.y += m.ky * DT
			var kk := pow(0.002, DT)
			m.kx *= kk
			m.ky *= kk
			clamp_arena(m)
			m.ghost_hp = move_toward(m.ghost_hp, maxf(0.0, m.hp), m.maxhp * 0.9 * DT)
		if msg_t <= 0.0:
			if mode == "ffa":
				var rk := ffa_rank(P[0])
				var venc_f := vencedor_pontos_final()
				var empate_f: bool = venc_f == -2
				res_text = ("Empate! " if empate_f else ("Você venceu! 1º lugar " if venc_f == P[0].team else "%dº lugar de %d. " % [rk, ffa_times()])) + ("  |   dupla com %s" % ffa_nome(P[0]) if ffa_duplas else "") + "  |   %s pontos (meta %d), %d rodadas vencidos, %d abates" % [placar_pontos_texto(), meta_pontos_partida, P[0].rwins, P[0].kills]
				if P[0].cards.size() > 0:
					res_text += "   |   Build: " + ", ".join(P[0].cards.map(func(id): return str(card_by_id(id).get("nome", id))))
				finish_match(venc_f == P[0].team)
				mostrar_resultado()
			elif mode == "runas":
				var venc_r := vencedor_pontos_final()
				res_text = ("Empate! " if venc_r == -2 else ("Vitória do seu time! " if venc_r == P[0].team else "Derrota. ")) + "%s pontos" % placar_pontos_texto()
				res_text += "   |   Você: %d/%d/%d, %d runas" % [P[0].kills, P[0].deaths, P[0].assists, P[0].runas_capturadas]
				finish_match(venc_r == P[0].team)
				mostrar_resultado()
			elif mode == "3x3":
				var venc3 := vencedor_pontos_final()
				var won: bool = venc3 == P[0].team
				res_text = ("Empate! " if venc3 == -2 else ("Vitória do seu time! " if won else "Derrota. ")) + "%s pontos (meta %d), %d x %d rodadas" % [placar_pontos_texto(), meta_pontos_partida, score[0], score[1]]
				res_text += "   |   Você: %d/%d/%d" % [P[0].kills, P[0].deaths, P[0].assists]
				finish_match(won)
				mostrar_resultado()
			elif pontos_encerrada or limite_de_rounds(score[0] + score[1], pcfg("maximo_rounds", 12)):
				var venc1 := vencedor_pontos_final()
				res_text = ("Empate! " if venc1 == -2 else ("Você venceu a partida! " if venc1 == P[0].team else "Você perdeu a partida. ")) + "%s pontos (meta %d)" % [placar_pontos_texto(), meta_pontos_partida]
				if best_combo >= 3:
					res_text += "   |   Maior combo: %d" % best_combo
				finish_match(venc1 == P[0].team)
				mostrar_resultado()
			else:
				start_round()
	else:
		read_input()
		if net.role == "host" and net.in_match:
			net.apply_inputs()
		for m in P:
			if m != P[0] and m.peer == 0 and m.hp > 0.0:
				if m.dummy:
					dummy_ai(m)
				elif adm.get("freeze", false):
					m.mx = 0.0
					m.my = 0.0
					m.fire = false
				elif mode != "runas" and (round_end_t >= 0.0 or not _tem_inimigo(m)):
					# rodada decidido (ou nenhum inimigo vivo): o bot para e não ataca ninguém
					m.mx = 0.0
					m.my = 0.0
					m.fire = false
					m.pq = false
					m.pe = false
					m.pr = false
					m.ps = false
					m.pf = false
					m.eh = false
				else:
					# alvo escondido (moita/névoa), zona fechando e paredes: tudo tratado em nucleo/bot.gd
					run_ai(m, ai_target(m), DT)
		if combo_left > 0.0:
			combo_left -= DT
			if combo_left <= 0.0:
				combo_n = 0
		for m in P:
			vez_de(m)
			if m.hp <= 0.0:
				# caído: escorrega com o impacto e renasce no 3x3
				if m.cls in ["mori", "aurelia", "gravion", "anthares", "solenne", "tekton", "sirius"] or m.duelo_com != null:
					SK[m.cls if m.duelo_com == null else "anthares"].caido(self, m)
				m.anim += DT
				m.dead_t += DT
				m.x += m.kx * DT
				m.y += m.ky * DT
				var kd := pow(0.002, DT)
				m.kx *= kd
				m.ky *= kd
				clamp_arena(m)
				m.ghost_hp = move_toward(m.ghost_hp, 0.0, m.maxhp * 0.9 * DT)
				if mode in ["3x3", "ffa", "runas"]:
					m.respawn = maxf(0.0, m.respawn - DT)
					pass
				m.pq = false
				m.pe = false
				m.pr = false
				m.ps = false
				m.pf = false
				if m == P[0]:
					in_buf.clear()
				m.buf.clear()
				continue
			var bufd: Dictionary = in_buf if m == P[0] else m.buf
			var buffered: bool = not bufd.is_empty()
			var cd0: Dictionary = m.cd.duplicate() if buffered else {}
			var dash0: float = m.dash
			var ult0: float = m.ult
			if buffered:
				for k in bufd:
					m.set("p" + k, true)
			upd(m, DT)
			if buffered:
				# saiu? (a recarga dela subiu; dash começou; barra da ult gasta)
				for k in bufd.keys():
					var fired: bool = float(m.cd.get(k, 0.0)) > float(cd0.get(k, 0.0)) + 0.01
					fired = fired or (k == "s" and m.dash > dash0 + 0.01) or (k == "r" and m.ult < ult0 - 1.0)
					if fired:
						bufd.erase(k)
					else:
						bufd[k] = float(bufd[k]) - DT
						if float(bufd[k]) <= 0.0:
							bufd.erase(k)
			if m.ult_ready and m.ult < 100.0:
				ult_cinematic(m)
			m.pq = false
			m.pe = false
			m.pr = false
			m.ps = false
			m.pf = false
			if ult_ready(m) and not m.ult_ready:
				m.ult_ready = true
				if m == P[0]:
					sfx.play("ultready")
			elif m.ult < 100.0:
				m.ult_ready = false
		vez_de(null)
		if adm.get("nocd", false) or (mode == "treino" and tr_nocd):
			for k in P[0].cd:
				P[0].cd[k] = 0.0
				P[0].cd_prev[k] = 0.0
			P[0].chg.clear()
		if adm.get("ult", false):
			P[0].ult = 100.0
		var hp0: Fighter = P[0]
		if hp0.hp > 0.0 and hp0.hp < hp0.maxhp * 0.3:
			heart_t -= DT
			if heart_t <= 0.0:
				heart_t = 0.85
				sfx.play("heart")
		step_traps()
		step_areas()
		step_proj()
		step_buffs()
		IMPACTO.passo_cura(self, DT)
		for w in walls:
			w["t"] -= DT
		for w in walls:
			vez_de(P[int(w["plano"])] if int(w.get("plano", -1)) in range(P.size()) else null)
			if w.get("gelo", false) and (w["hp"] <= 0.0 or w["t"] <= 0.0):
				# parede do Boreas: cacos 3D ao quebrar, névoa ao derreter (data/efeitos_skill/mag.json)
				fx.skill("mag/e_quebra" if w["hp"] <= 0.0 else "mag/e_some", null, {"x": w["x"], "y": w["y"], "raio_px": w["r"]})
				if w["hp"] <= 0.0:
					sfx.play("shatter", -4.0 + dist_db(w["x"], w["y"]))
			elif w["hp"] <= 0.0:
				fx.burst(w["x"], w["y"] - 10.0, Color(0.8, 0.95, 1.0), 12, 220.0, 0.5, 3.0, 400.0)
				sfx.play("shatter", -4.0 + dist_db(w["x"], w["y"]))
			elif w["t"] <= 0.0:
				fx.burst(w["x"], w["y"] - 10.0, Color(0.8, 0.95, 1.0), 5, 60.0, 0.5, 2.0, 100.0)
		vez_de(null)
		walls = walls.filter(func(w): return w["t"] > 0.0 and w["hp"] > 0.0)
		check_end()
	acerto_x_t = maxf(0.0, acerto_x_t - DT)
	for pg in pegadas:
		pg["t"] += DT
	pegadas = pegadas.filter(func(pg): return pg["t"] < pg["life"])
	for tx in txt:
		tx["t"] -= DT
		tx["x"] += tx.get("vx", 0.0) * DT
		tx["y"] += tx.get("vy", -30.0) * DT
		tx["vy"] = tx.get("vy", -30.0) * pow(0.02, DT)
	txt = txt.filter(func(t): return t["t"] > 0.0)


# quem caiu no abate mais recente (linha de cima do feed); null se ninguém caiu agora
func ultimo_abatido():
	if feed.is_empty() or float(feed[0]["t"]) < 4.5:
		return null
	return feed[0]["v"]


func check_end() -> void:
	if mode == "treino":
		training_step()
		return
	if mode == "runas":
		match_t += DT
		RUNAS.passo(self, DT)
		return
	if mode == "ffa":
		match_t += DT
		step_ffa(DT)
		# bater a meta no meio da rodada não fecha nada: matchpoint é o próximo
		var alive := ffa_alive()
		var vivos_t := ffa_times_vivos()
		if round_end_t < 0.0 and (vivos_t.size() <= 1 or round_timeout_team != -999999):
			# fim da rodada: último de pé ou última dupla, sem empate por tempo
			round_end_t = ccfg("segundos_entre_rounds", 4.0)
			round_winner = alive[0] if vivos_t.size() == 1 else null
			IMPACTO.golpe_final(self, ultimo_abatido())
			if round_winner != null:
				for o in P:
					if o.team != round_winner.team:
						continue
					# quem ficou de pé ganha 1 por inimigo que durou mais; a dupla inteira ganha o bônus e a rodada
					if o.hp > 0.0:
						o.pts += P.filter(func(x): return x.team != o.team).size()
					o.pts += int(ccfg("pontos_por_vencer_round", 3))
					o.rwins += 1
				somar_pontos_time(round_winner.team, pcfg("pontos_round", 200), "ROUND")
				fechar_matchpoint(round_winner.team)
				if round_winner.team == P[0].team:
					add_st("ffa_rounds")
					# rodada vencido de vida cheia (Ascensão e Caos): mesma conquista do 1x1
					if P[0].hp >= P[0].maxhp - 0.01 and not adm.get("god", false):
						add_st("impecavel")
			if not was_last and ffa_rank(P[0]) == ffa_times():
				was_last = true
			var last := limite_de_rounds(rodada, pcfg("maximo_rounds", 12)) or pontos_vencedor != -1
			var ganhei: bool = round_winner != null and round_winner.team == P[0].team
			if round_timeout_team == -1:
				fx.banner("EMPATE", Color(0.94, 0.7, 0.29), 44, 2.0, 200.0)
				narracao_anunciar("empate")
				sfx.play("zona_aviso")
			elif ganhei:
				fx.banner("SUA DUPLA VENCEU O ROUND!" if ffa_duplas else "VOCÊ VENCEU O ROUND!", Color(1, 0.85, 0.3), 44, 2.0, 200.0)
				sfx.play("round_win")
			else:
				fx.banner(("%s VENCEU O ROUND" % ffa_nome(round_winner).to_upper()) if round_winner != null else "NINGUÉM SOBROU", Color(1, 0.6, 0.4), 34, 2.0, 200.0)
				sfx.play("round_lose", -4.0)
			fx.banner("Você está em %dº" % ffa_rank(P[0]) if not last else "FIM DE PARTIDA", Color.WHITE, 26, 2.0, 260.0)
			fx.slow(0.8, 0.3)
		if round_end_t >= 0.0:
			round_end_t -= DT
			if round_end_t <= 0.0:
				if limite_de_rounds(rodada, pcfg("maximo_rounds", 12)) or pontos_vencedor != -1:
					pontos_encerrada = true
					var vencf := vencedor_pontos_final()
					var wonf: bool = vencf == P[0].team
					msg = "EMPATE" if vencf == -2 else ("VITÓRIA! MATCHPOINT FECHADO" if wonf and pontos_vencedor != -1 else ("VITÓRIA! 1º LUGAR" if wonf else "%dº LUGAR" % ffa_rank(P[0])))
					state = "over"
					msg_t = ccfg("segundos_no_podio", 8.0)   # tempo do pódio (ESPAÇO pula)
					fx.banner("FIM DE PARTIDA", Color(0.94, 0.7, 0.29), 50, 2.0, 200.0)
					sfx.play("round_win" if wonf else "round_lose")
				else:
					start_card_round()
		return
	if mode == "3x3":
		# quem cai só volta no próxima rodada; eliminação e rodada somam pontos para a meta
		match_t += DT
		step_ffa(DT)
		var need := pcfg("maximo_rounds", 12)
		var vivos := [0, 0]
		for m in P:
			if m.hp > 0.0:
				vivos[m.team] += 1
		if round_end_t < 0.0 and (vivos[0] == 0 or vivos[1] == 0 or round_timeout_team != -999999):
			round_end_t = gv("segundos_entre_rounds_3x3", 3.5)
			if round_timeout_team == -1 or (vivos[0] == 0 and vivos[1] == 0):
				# Os dois times caíram juntos na morte súbita, sem ponto.
				round_log.append(-1)
				fx.banner("EMPATE", Color(0.94, 0.7, 0.29), 44, 2.0, 200.0)
				narracao_anunciar("empate")
				fx.banner("%s pontos · meta %d%s" % [placar_pontos_texto(), meta_pontos_partida, " · " + matchpoint_texto() if matchpoint_texto() != "" else ""], Color.WHITE, 30, 2.0, 260.0)
				sfx.play("zona_aviso")
			else:
				var w := 0 if vivos[0] > 0 else 1
				score[w] += 1
				round_log.append(w)
				somar_pontos_time(w, pcfg("pontos_round", 200), "ROUND")
				fechar_matchpoint(w)
				var won_r: bool = w == P[0].team
				var caido = ultimo_abatido()
				if caido == null:
					for m in P:
						if m.team != w:
							caido = m
				if pontos_vencedor != -1 or limite_de_rounds(score[0] + score[1], need):
					knockout(caido)
				else:
					IMPACTO.golpe_final(self, caido)
					fx.banner("ROUND DO SEU TIME!" if won_r else "ROUND PERDIDO", Color(1, 0.85, 0.3) if won_r else Color(1, 0.4, 0.35), 44, 2.0, 200.0)
					fx.banner("%s pontos · meta %d%s" % [placar_pontos_texto(), meta_pontos_partida, " · " + matchpoint_texto() if matchpoint_texto() != "" else ""], Color.WHITE, 30, 2.0, 260.0)
				fx.slow(0.8, 0.3)
				sfx.play("round_win" if won_r else "round_lose")
		if round_end_t >= 0.0:
			round_end_t -= DT
			if round_end_t <= 0.0:
				if pontos_vencedor != -1 or limite_de_rounds(score[0] + score[1], need):
					pontos_encerrada = true
					var venc3 := vencedor_pontos_final()
					var won: bool = venc3 == P[0].team
					msg = "EMPATE" if venc3 == -2 else ("VITÓRIA! MATCHPOINT FECHADO" if won and pontos_vencedor != -1 else ("VITÓRIA!" if won else "DERROTA"))
					state = "over"
					msg_t = 3.5
				else:
					next_team_round()
		return
	var a0: Fighter = P[0]
	var a1: Fighter = P[1]
	if a0.hp <= 0.0 or a1.hp <= 0.0:
		if a0.hp > 0.0:
			score[0] += 1
			round_log.append(0)
			somar_pontos_time(a0.team, pcfg("pontos_round", 200), "ROUND")
			fechar_matchpoint(a0.team)
			msg = "Rodada ganho!"
			if a0.hp >= a0.maxhp - 0.01 and not adm.get("god", false):
				mstats["impecavel"] = int(mstats.get("impecavel", 0)) + 1
		elif a1.hp > 0.0:
			score[1] += 1
			round_log.append(1)
			somar_pontos_time(a1.team, pcfg("pontos_round", 200), "ROUND")
			fechar_matchpoint(a1.team)
			msg = "Rodada perdido"
		else:
			msg = "Empate"
		if pontos_vencedor != -1 or limite_de_rounds(score[0] + score[1], pcfg("maximo_rounds", 12)):
			pontos_encerrada = true
			var venc1 := vencedor_pontos_final()
			msg = "EMPATE" if venc1 == -2 else ("VITÓRIA! MATCHPOINT FECHADO" if venc1 == P[0].team and pontos_vencedor != -1 else msg)
		state = "over"
		msg_t = 2.6
		knockout(a1 if a1.hp <= 0.0 else a0)
		sfx.play("round_win" if a0.hp > 0.0 else "round_lose")


func step_traps() -> void:
	for tr in traps:
		vez_de(tr["o"])
		tr["t"] += DT
		if tr["t"] <= tr.get("arm", 0.6):
			continue
		for tf in enemies(tr["o"]):
			if hyp(tf.x - tr["x"], tf.y - tr["y"]) < tr.get("rad", 42.0) + corpo(tf) - 14.0:
				cc(tf, "root", tr.get("root", 1.0), tr.o)
				tf.reveal_t = maxf(tf.reveal_t, float(tr.get("revela", 2.5)))
				dmg(tf, tr.get("dmg", 8.0), tr["o"], {"snd": "", "src": "e", "conjuro": tr.get("conjuro", 0)})
				sfx.play("arc_armadilha_prende", dist_db(tr["x"], tr["y"]))
				fx.burst(tr["x"], tr["y"], Color(0.7, 0.9, 0.4), 12, 200.0, 0.4, 2.5)
				tr["dead"] = true
				break
	vez_de(null)
	traps = traps.filter(func(t): return not t["dead"])


func step_areas() -> void:
	for a in areas:
		vez_de(a["o"])
		a["t"] += DT
		if a["t"] < a["delay"]:
			continue
		var targets := enemies(a["o"])
		if a["dur"] > 0.0:
			area_ambient(a)
			if a["pull"] > 0.0:
				for tg in targets:
					if tg.dash > 0.0 or tg.armor > 0.0:
						continue
					var pdx: float = a["x"] - tg.x
					var pdy: float = a["y"] - tg.y
					var pd := hyp(pdx, pdy)
					if pd <= a["r"] and pd > 8.0:
						var ps: float = a["pull"] * (1.0 - pd / a["r"] * 0.5)
						tg.x += pdx / pd * ps * DT
						tg.y += pdy / pd * ps * DT
			a["tk"] -= DT
			if a["tk"] <= 0.0:
				a["tk"] = a["tick"]
				for tg in targets:
					if in_shape(a, tg.x, tg.y, corpo(tg)):
						if a["slow"] > 0.0:
							lentidao(tg, a["slow"], a.o, float(a.get("slow_forca", 0.5)))
						if a["zone"]:
							# zona de gelo (Zero Absoluto): lentidão mínima de 0,6 s + Frio a cada tick
							lentidao(tg, 0.6, a.o)
							add_cold(tg, a["cold"], a.o)
						# dano por tick (zonas de gelo também machucam se a skill tiver "dano")
						if a["dmg"] > 0.0:
							dmg(tg, a["dmg"], a["o"], {"src": a.get("src", ""), "dot": true, "tipo_dano": a.get("tipo_dano", ""), "sem_escala": a.get("sem_escala", false), "conjuro": a.get("conjuro", 0), "war_golpe": a.get("war_golpe", 0)})
							if a.has("efx"):
								fx.skill_acerto(str(a["efx"]), a["o"], tg, fx.opcoes_area(a))
			if a["t"] >= a["delay"] + a["dur"]:
				a["dead"] = true
				area_end(a)
		else:
			if not a["done"]:
				a["done"] = true
				area_impact(a)
				SK["mori"].golpe_na_lanterna(self, a)
				SK["tekton"].golpe_na_area(self, a)
				if a.has("cb"):
					# golpe agendado por um herói (ex.: Vesper): a função decide quem acerta e quanto
					if a["o"] != null and a["o"].hp > 0.0:
						a["cb"].call(self, a)
					a["dead"] = true
					continue
				for tg in targets:
					if in_shape(a, tg.x, tg.y, corpo(tg)):
						dmg(tg, a["dmg"], a["o"], {"stun": a["stun"], "kb": a["kb"], "ka": atan2(tg.y - a["y"], tg.x - a["x"]), "snd": "", "src": a.get("src", ""), "elo": a.get("elo", 0), "cold": a["cold"], "conjuro": a.get("conjuro", 0), "war_golpe": a.get("war_golpe", 0)})
						if a.has("efx"):
							fx.skill_acerto(str(a["efx"]), a["o"], tg, fx.opcoes_area(a))
				for w in walls:
					if in_shape(a, w["x"], w["y"], w["r"]):
						# golpe leve em área (básico do Boreas) só racha o bloco; os outros quebram
						w["hp"] = float(w["hp"]) - float(a["dmg"]) if a.get("dano_muralha", false) else 0.0
			if a["t"] > a["delay"] + 0.15:
				a["dead"] = true
	vez_de(null)
	areas = areas.filter(func(a): return not a["dead"])


# rebate a velocidade do projétil numa parede/pilar (Rect2) ou na borda da arena
func bounce_proj(p: Dictionary, ox: float, oy: float, r = null) -> void:
	if r != null:
		var hit_x: bool = r.has_point(Vector2(p["x"], oy))
		var hit_y: bool = r.has_point(Vector2(ox, p["y"]))
		if hit_x or not hit_y:
			p["vx"] = -p["vx"]
		if hit_y or not hit_x:
			p["vy"] = -p["vy"]
	elif render3d:
		if absf(p["x"] - CENTER.x) / HALF3D.x >= 0.97:
			p["vx"] = -p["vx"]
		if absf(p["y"] - CENTER.y) / HALF3D.y >= 0.97:
			p["vy"] = -p["vy"]
	else:
		var nx: float = (p["x"] - CENTER.x) / (RAD.x * RAD.x)
		var ny: float = (p["y"] - CENTER.y) / (RAD.y * RAD.y)
		var nl := maxf(0.000001, hyp(nx, ny))
		nx /= nl
		ny /= nl
		var dot: float = p["vx"] * nx + p["vy"] * ny
		if dot > 0.0:
			p["vx"] -= 2.0 * dot * nx
			p["vy"] -= 2.0 * dot * ny
	p["x"] = ox
	p["y"] = oy
	p["bounce"] -= 1
	p["ric"] = true
	p["hit"] = []
	fx.burst(ox, oy - 10.0, p["col"], 6, 160.0, 0.25, 2.0)
	sfx.play("ricochet", -4.0 + dist_db(ox, oy), randf_range(0.9, 1.15))


func obstacle_at(x: float, y: float):
	# tiro: cobertura baixa não para o projétil, média e marco param
	for r in (obstacles_tiro if not obstacles_tiro.is_empty() else obstacles):
		if r.has_point(Vector2(x, y)):
			return r
	return null


# o projétil q encostou num projétil inimigo com "bloqueia_proj"? Se sim, apaga q (com efeito) e devolve true
func blocked_by_wind(q: Dictionary) -> bool:
	if q["bloqueia_proj"]:
		return false
	for p in proj:
		if p["bloqueia_proj"] and not p["dead"] and p["o"].team != q["o"].team \
				and hyp(p["x"] - q["x"], p["y"] - q["y"]) < p["r"] + q["r"]:
			q["dead"] = true
			sfx.play("block", -4.0 + dist_db(q["x"], q["y"]), 1.5)
			return true
	return false


# alvo do projétil teleguiado: inimigo mais perto (até 380 px) que o time do dono enxerga.
# Quem está na moita ou invisível não puxa a curva (senão o tiro entrega onde ele está).
func alvo_teleguiado(p: Dictionary):
	var best = null
	var bd := 380.0
	for e in enemies(p["o"]):
		var dd: float = hyp(e.x - p["x"], e.y - p["y"])
		if dd < bd and not p["hit"].has(e) and seen_by(p["o"].team, e):
			bd = dd
			best = e
	return best


# Distância de um ponto ao segmento percorrido neste passo: projétil rápido
# não atravessa corpo/parede entre dois quadros (colisão varrida, visual = hitbox).
static func distancia_segmento(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx := bx - ax
	var dy := by - ay
	var len2 := dx * dx + dy * dy
	var t := 0.0 if len2 <= 0.0001 else clampf(((px - ax) * dx + (py - ay) * dy) / len2, 0.0, 1.0)
	return Vector2(px, py).distance_to(Vector2(ax + dx * t, ay + dy * t))


func step_proj() -> void:
	for p in proj:
		vez_de(p["o"])
		if p.has("si_arco"):
			SK["sirius"].curvar(self, p)   # presas do Raijin: saem abertas e se cruzam na mira
		# Fim das Eras (Aion): projétil inimigo parado na área volta a voar ao sair dela
		if p.has("aion_congelado_ate") and gtime >= float(p["aion_congelado_ate"]):
			p["vx"] = p.get("aion_vx", p["vx"])
			p["vy"] = p.get("aion_vy", p["vy"])
			p.erase("aion_vx")
			p.erase("aion_vy")
			p.erase("aion_congelado_ate")
		var sp := hyp(p["vx"], p["vy"])
		# teleguiado: curva em direção ao inimigo mais próximo à frente
		if p["homing"] > 0.0:
			var best = alvo_teleguiado(p)
			if best != null:
				var cur_a := atan2(p["vy"], p["vx"])
				var want := atan2(best.y - p["y"], best.x - p["x"])
				var na := cur_a + clampf(adiff(want, cur_a), -p["homing"] * DT, p["homing"] * DT)
				p["vx"] = cos(na) * sp
				p["vy"] = sin(na) * sp
		if p["accel"] != 0.0 and sp > 0.001:
			var ns := maxf(60.0, sp + p["accel"] * DT)
			p["vx"] *= ns / sp
			p["vy"] *= ns / sp
			sp = ns
		var ox: float = p["x"]
		var oy: float = p["y"]
		p["x"] += p["vx"] * DT
		p["y"] += p["vy"] * DT
		p["dist"] += sp * DT
		var edge := ellipse_u(p["x"], p["y"]) > (0.97 if render3d else 1.0)
		if p["dist"] >= p["rng"]:
			# Volta ampliada do Aion reutiliza o mesmo id e estado. Sem callback atrasado.
			if _retornar_aion(p):
				continue
			p["dead"] = true
			continue
		if edge:
			if p["bounce"] > 0:
				bounce_proj(p, ox, oy)
				continue
			if ellipse_u(p["x"], p["y"]) > 1.12 or render3d:
				p["dead"] = true
				continue
		var ob = null
		var passos := maxi(1, int(ceil(Vector2(p["x"] - ox, p["y"] - oy).length() / maxf(2.0, float(projeteis_cfg().get("colisao_passo_maximo_px", 7.0))))))
		for passo in range(1, passos + 1):
			var sx := lerpf(ox, p["x"], float(passo) / float(passos))
			var sy := lerpf(oy, p["y"], float(passo) / float(passos))
			ob = obstacle_at(sx, sy) if p["o"].duelo_com == null else null
			if ob != null:
				p["x"] = sx
				p["y"] = sy
				break
		if ob != null:
			if p["bounce"] > 0:
				bounce_proj(p, ox, oy, ob)
				continue
			p["dead"] = true
			sfx.play("block", -8.0 + dist_db(p["x"], p["y"]), 1.6)
			continue
		for w in walls:
			if not p["dead"] and int(w.get("plano", -1)) == plano_de(p["o"]) and hyp(p["x"] - w["x"], p["y"] - w["y"]) < w["r"] + p["r"]:
				w["hp"] -= p["dmg"]
				sfx.play("block", -6.0 + dist_db(p["x"], p["y"]), 1.4)
				if p["bounce"] > 0:
					bounce_proj(p, ox, oy, Rect2(w["x"] - w["r"], w["y"] - w["r"], w["r"] * 2.0, w["r"] * 2.0))
				else:
					p["dead"] = true
		if p["dead"]:
			continue
		# parede de vento inimiga: apaga o tiro ANTES de ele acertar alguém neste quadro
		if blocked_by_wind(p):
			continue
		# escudo de caixão do Mori e a lanterna dele no chão
		if SK["mori"].barra_tiro(self, p, ox, oy) or SK["mori"].tiro_na_lanterna(self, p, ox, oy):
			continue
		if p.get("solenne", false):
			SK["solenne"].no_voo(self, p, ox, oy)   # cura o time no caminho e fortalece o tiro
		SK["tekton"].tiro_no_obelisco(self, p, ox, oy)
		for pt in enemies(p["o"]):
			if p.get("gravion", false) and str(p["src"]) != "b":
				# esfera e onda do Gravion: encostou, estoura; quem fere é a área
				if distancia_segmento(pt.x, pt.y, ox, oy, p["x"], p["y"]) < p["r"] + corpo(pt):
					p["dead"] = true
					break
				continue
			if str(p.get("sirius", "")) == "orbe":
				# orbe do Raijin: encostou, estoura; quem fere é a explosão
				if distancia_segmento(pt.x, pt.y, ox, oy, p["x"], p["y"]) < p["r"] + corpo(pt):
					p["dead"] = true
					break
				continue
			if p["hit"].has(pt) or distancia_segmento(pt.x, pt.y, ox, oy, p["x"], p["y"]) >= p["r"] + corpo(pt):
				continue
			p["hit"].append(pt)
			var dm: float = p["dmg"] + p["bonus"] * minf(1.0, p["dist"] / p["rng"])
			if p["hit"].size() > 1:
				dm *= float(p.get("dano_apos_primeiro", 1.0))   # Corte do Segundo: 2º alvo leva menos
			if p.has("sirius"):
				dm = SK["sirius"].dano_do_tiro(self, p, pt, dm)   # o segundo e o terceiro lobo no mesmo alvo ferem menos
			var golpe := dmg(pt, dm, p["o"], {"cold": p["cold"], "kb": p["kb"], "ka": atan2(p["vy"], p["vx"]) + (PI if p["pull"] else 0.0),
				"stun": p["stun"], "slow": p["slow"], "snd": p["hitsnd"], "src": p["src"], "ric": p.get("ric", false), "conjuro": p.get("conjuro", 0), "escala_mult": p.get("tk_mult", 1.0)})
			CARTAS.trocar_de_lugar(self, p, pt, golpe)   # Troca de Destino
			if p.get("marca_lyra", false) and pt.hp > 0.0:
				pt.lyra_marca_t = FEEDBACK.num("q_marca_s", 4.0)
				pt.lyra_marca_time = p["o"].team
				ft(pt, str(FEEDBACK.cfg().get("q_marca_texto", "MARCADO")),
					FEEDBACK.cor("q_marca_cor", "b6ff5e"), 17, 0.9)
				fx.ring(pt.x, pt.y + 10.0, 34.0, FEEDBACK.cor("q_marca_cor", "b6ff5e"), 0.35, 3.0)
			if p.get("aion_q", false):
				SK["aion"].registrar_acerto(self, p["o"], pt, "q")   # passiva Última Hora
			if p.get("aion_basico", false):
				SK["aion"].registrar_basico(self, p["o"], pt)   # básico do Tecelão: passiva e 3º golpe
			if p.get("aion_e_ponteiro", false):
				SK["aion"].acertou_e_ponteiro(self, p["o"], pt, atan2(p["vy"], p["vx"]))
			if p.get("anthares", false):
				SK["anthares"].onda_acertou(self, p["o"], pt, golpe)
			if p.get("solenne", false):
				SK["solenne"].acertou(self, p["o"], pt, p, golpe)
			if p.has("sirius"):
				SK["sirius"].acertou(self, p, pt, golpe)   # energia, bônus das duas presas e lentidão
			if p.get("vorana", false):
				SK["vorana"].acertou(self, p["o"], pt, str(p["src"]))   # Brasa: o Q acende, o tiro seguinte explode
			if p["chain"] > 0:
				# salta: vai para o próximo inimigo que ainda não foi atingido
				var nxt = null
				var nd := 300.0
				for e in enemies(p["o"]):
					var dd: float = hyp(e.x - p["x"], e.y - p["y"])
					if not p["hit"].has(e) and dd < nd and e.invis_t <= 0.0:
						nd = dd
						nxt = e
				if nxt != null:
					p["chain"] -= 1
					var na := atan2(nxt.y - p["y"], nxt.x - p["x"])
					p["vx"] = cos(na) * sp
					p["vy"] = sin(na) * sp
					p["dist"] = maxf(0.0, p["dist"] - 200.0)
					sfx.play("chainhop", -6.0 + dist_db(p["x"], p["y"]), 1.0 + (3 - p["chain"]) * 0.1)
					break
			if p["pierce"] > 0:
				p["pierce"] -= 1
			else:
				if not _retornar_aion(p):
					p["dead"] = true
				break
		if p.get("tekton", false) and not p["dead"]:
			SK["tekton"].dobrar(self, p, ox, oy)   # passou por um obelisco dele: dobra
	# projéteis NÃO colidem entre si. A exceção é quem tem "bloqueia_proj" (ex.: parede de vento):
	# ele apaga os projéteis do time inimigo que tocar e segue inteiro. Repetido aqui no fim para pegar
	# os tiros que já tinham andado antes de a parede se mexer neste quadro.
	for q in proj:
		vez_de(q["o"])
		if not q["dead"]:
			blocked_by_wind(q)
	# E do Ponteiro que morreu sem acertar ninguém (alcance, parede, vento):
	# erro com recarga menor, sem teleporte
	for q in proj:
		vez_de(q["o"])
		if q["dead"] and q.get("aion_e_ponteiro", false) and q["hit"].is_empty() and not q.get("aion_e_erro", false):
			q["aion_e_erro"] = true
			SK["aion"].errou_e_ponteiro(self, q["o"])
	for p in proj:
		vez_de(p["o"])
		if p["dead"]:
			proj_visual.encerrar(p)
			if p.has("sirius"):
				SK["sirius"].projetil_acabou(self, p)   # o orbe estoura
			if p.get("gravion", false):
				SK["gravion"].projetil_acabou(self, p)   # a lâmina crava, a esfera estoura, a onda ergue
	vez_de(null)
	proj = proj.filter(func(p): return not p["dead"])


# O Q ampliado volta como a mesma entidade (inclusive para a rede).
func _retornar_aion(p: Dictionary) -> bool:
	if not p.get("aion_volta", false):
		return false
	p["aion_volta"] = false
	var delta := Vector2(p["o"].x - p["x"], p["o"].y - p["y"])
	var velocidade := Vector2(p["vx"], p["vy"]).length()
	var vel := delta.normalized() * velocidade
	p["vx"] = vel.x
	p["vy"] = vel.y
	p["dist"] = 0.0
	p["rng"] = delta.length() + 40.0
	p["dmg"] = float(p["aion_dano_volta"])
	p["pierce"] = 1
	p["hit"] = []
	return true


# ---------------------------------------------------------------- desenho
func draw_spr(cls: String, nm: String, x: float, foot_y: float, ref_h: float, flip: bool, mod: Color, sx: float = 1.0, sy: float = 1.0, rot: float = 0.0) -> void:
	var t := get_tex(cls, nm)
	if t == null:
		return
	var ref := sprite_ref(cls, nm)
	var sz := t.get_size() * (ref_h / ref)
	draw_set_transform(Vector2(x, foot_y), rot, Vector2(-sx if flip else sx, sy))
	draw_texture_rect(t, Rect2(-sz.x * 0.5, -sz.y, sz.x, sz.y), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func sprite_ref(cls: String, nm: String) -> float:
	if REFS.has(cls):
		return REFS[cls]
	return 225.0 if nm == "idle" else 132.0

func sprite_name(m: Fighter) -> String:
	var fr: Dictionary = FR[m.cls]
	if m.hp <= 0.0:
		var dn = fr["down"]
		# lista: sequência da queda, para no último quadro
		return dn[mini(dn.size() - 1, int(m.dead_t * 8.0))] if dn is Array else dn
	if m.stun > 0.0 or m.frz > 0.0:
		var st = fr["stun"]
		return st[int(m.anim * 4.0) % st.size()] if st is Array else st
	if m.flash > 0.0 and fr.has("hurt") and m.seq_left <= 0.0 and m.dash <= 0.0 and m.ch <= 0.0:
		var hu: Array = fr["hurt"]
		return hu[clampi(int((1.0 - m.flash / 0.12) * hu.size()), 0, hu.size() - 1)]
	if m.dash > 0.0:
		var dsh = fr["dash"]
		if dsh is Array:
			var dur := maxf(0.05, float(sk(m, "s").get("duracao", 0.22)))
			return dsh[clampi(int((1.0 - m.dash / dur) * dsh.size()), 0, dsh.size() - 1)]
		return dsh
	if m.blk and fr.has("block"):
		return fr["block"]
	if m.ch > 0.0 and fr.has("charge"):
		var chg = fr["charge"]
		if chg is Array:
			var cmax := maxf(0.1, float(sk(m, "b").get("carga_max", 0.8)))
			if m.ch >= cmax:
				return chg[chg.size() - 2 + int(m.anim * 10.0) % 2]   # carga cheia: brilho pulsando
			return chg[clampi(int(m.ch / cmax * float(chg.size() - 1)), 0, chg.size() - 2)]
		return chg
	var moving := hyp(m.vx, m.vy) > 60.0 and m.lock <= 0.0
	if m.seq_left > 0.0 and not m.seq.is_empty() and moving and fr.get("soft", false) and (str(m.seq[0]).begins_with("trap") or str(m.seq[0]).begins_with("ult")):
		pass   # já voltou a andar: a pose agachada/da ult não fica "deslizando"
	elif m.seq_left > 0.0 and not m.seq.is_empty():
		var p := 1.0 - m.seq_left / m.seq_t
		return m.seq[mini(m.seq.size() - 1, int(p * m.seq.size()))]
	if hyp(m.vx, m.vy) > 25.0:
		if fr.has("up") and absf(m.vy) > absf(m.vx) * 1.4:
			var wv = fr["up"] if m.vy < 0.0 else fr["down_run"]
			return wv[int(m.anim * float(fr.get("walk_fps", 8.0))) % wv.size()] if wv is Array else wv
		var rr: Array = fr["run"]
		return rr[int(m.anim * float(fr.get("run_fps", 12.0))) % rr.size()]
	var idl = fr["idle"]
	if fr.has("idle_up") and sin(m.f) < -0.6:
		idl = fr["idle_up"]   # mirando para cima: parado de costas
	if idl is Array:
		return idl[int(m.anim * 4.0) % idl.size()]
	return idl

# Cor do time do proprio jogador: so o circulo e a seta abaixo dele usam.
func cor_time_proprio() -> Color:
	var eu = visao_quem()
	if eu == null:
		return CORES.cor_relacao("proprio")
	if mode == "ffa":
		return SALA.cor_equipe(eu.team)
	if net != null and net.in_match and ffa_duplas and net.sala_cfg.has("cores_sim"):
		return SALA.cor_time({"cores_time": net.sala_cfg["cores_sim"]}, clampi(eu.team, 0, 1))
	return CORES.cor_relacao("proprio")


# Anel nos pes e seta de borda: proprio na cor do time, aliado azul, inimigo
# vermelho (data/cores_leitura.json). Barra segue a relacao, nome e branco.
func team_col(m) -> Color:
	if m == visao_quem():
		return cor_time_proprio()
	return CORES.cor(self, m)


# zona do todos contra todos: a borda e as chamas de fora são o shader (mundo/zona_visual.gd);
# aqui fica só a marcação tracejada de onde a zona vai parar
func draw_zone() -> void:
	if zone_k >= 0.999 and zone_to >= 0.999:
		return
	var t := sky_time()
	var ry := RAD.y / RAD.x
	draw_set_transform(CENTER, 0.0, Vector2(1.0, ry))
	# linha brilhante exatamente na borda atual da regra
	draw_arc(Vector2.ZERO, RAD.x * zone_k, 0.0, TAU, 96,
		Color(1.0, 0.82, 0.38, 0.95), 3.5 / ry)
	draw_arc(Vector2.ZERO, RAD.x * zone_k, 0.0, TAU, 96,
		Color(1, 1, 1, 0.85), 1.4 / ry)
	# onde a zona vai parar
	if zone_anim < 1.0:
		var r2 := RAD.x * zone_to
		var dest_col := Color(0.6, 1.0, 0.9, 0.7)
		if _zone_pre_close():
			dest_col = Color(0.94, 0.7, 0.29, 0.5 + 0.5 * sin(t * 8.0))
		for i in range(48):
			var a0 := TAU * i / 48.0 + t * 0.2
			draw_arc(Vector2.ZERO, r2, a0, a0 + TAU / 96.0, 4, dest_col, 4.5 / ry)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# 3 s antes de a zona começar a fechar (mesmo t0 do step_ffa)
func _zone_pre_close() -> bool:
	var t0 := ccfg("zona_comeca_em", 10.0) if mode == "ffa" else gv("zona_3x3_comeca_em", 40.0)
	return zone_manager.avisando() or zone_manager.pulsando_para_fase()


# Respawn gradual (debuff): a base de cada modo comeca menor e cada morte
# dentro da janela apos renascer soma 1 carga, que aumenta o tempo ate o teto.
func respawn_base() -> float:
	if mode == "runas":
		return RUNAS.n("renascer_s", 8.0)
	return ccfg("tempo_renascer", 3.0) if mode == "ffa" else gv("tempo_renascer_3x3", 4.0)

func respawn_cargas(m) -> int:
	if m == null or m.renascer_cargas_t <= 0.0:
		return 0
	return maxi(0, m.renascer_cargas)

func respawn_time(m = null) -> float:
	var teto: float = gv("tempo_renascer_maximo", 15.0)
	return minf(teto, respawn_base() + float(respawn_cargas(m)) * gv("tempo_renascer_acrescimo_por_carga", 1.0))

# Registra a morte no debuff e devolve o tempo de renascer ja com as cargas.
# Sobreviver a janela inteira apos renascer zera as cargas na proxima morte.
func registrar_morte_renascer(m) -> float:
	if m.renascer_cargas_t > 0.0:
		m.renascer_cargas += 1
	else:
		m.renascer_cargas = 0
	var tempo := respawn_time(m)
	m.renascer_cargas_t = tempo + gv("tempo_renascer_janela_cargas", 60.0)
	return tempo


# no 3x3 o corpo some um pouco depois de cair
func body_visible(m) -> bool:
	var eu = visao_quem()
	if eu != null and eu.duelo_com != null and not m.no_plano(eu):
		return false   # Duelo Real: quem está dentro só vê o rival
	return m.hp > 0.0 or mode == "1x1" or m.respawn > respawn_time(m) - 1.4


func draw_fighter(m: Fighter, is_player: bool) -> void:
	var foot := m.y + 16.0
	var dead := m.hp <= 0.0
	if render3d:
		draw_fighter_marks(m, is_player, dead)
		return
	var ring_col := team_col(m)
	# invisibilidade: só aliados e você chegam aqui (inimigo é filtrado por seen_by no _draw)
	var invis_a := 1.0
	if m.invis_t > 0.0 and not dead:
		invis_a = 0.5 if (not P.is_empty() and m == visao_quem()) else 0.4
	if m.dummy:
		draw_dummy(m)
		draw_fighter_marks(m, false, false)
		return
	if shadow_vp == null:
		draw_set_transform(Vector2(m.x, foot - 4.0), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 20.0 * (1.0 - m.z / 220.0), Color(0, 0, 0, 0.3 * invis_a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var stex := get_tex(m.cls, sprite_name(m))
	if stex != null and island_mat != null and shadow_vp == null:
		var ssz := stex.get_size() * (SPR_H / sprite_ref(m.cls, sprite_name(m)))
		var sa := 0.32 * (0.55 if m.inv > 0.0 else 1.0) * (1.0 - m.z / 260.0) * invis_a
		if dead and mode in ["3x3", "ffa", "runas"]:
			sa *= clampf((m.respawn - (respawn_time(m) - 1.4)) / 0.6, 0.0, 1.0)
		draw_cast_shadow(stex, Vector2(m.x, foot - 2.0), ssz, cos(m.f) < 0.0, sa, m.z)
	# aura comprada no Mercado (só a do jogador)
	if is_player and not dead and P.size() > 0 and m == P[0]:
		var au: Dictionary = UIH.UICITY.equipped(self, "aura")
		if not au.is_empty():
			var ac: Color = UIH.UICITY.item_col(au)
			UIH.UICITY.draw_aura(self, Vector2(m.x, foot - 4.0), ac, gtime)
			if randf() < 0.25:
				fx.parte({"x": m.x + randf_range(-18, 18), "y": foot - 6.0, "vx": 0.0, "vy": -randf_range(30, 60),
					"life": 0.5, "col": ac.lightened(0.2), "size": 2.5, "grav": 0.0})
	draw_set_transform(Vector2(m.x, foot - 4.0), 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(ring_col, ring_col.a * invis_a), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# animação procedural por cima dos frames
	var t := m.anim
	var sx := 1.0
	var sy := 1.0
	var rot := m.lean
	var soft: bool = FR.get(m.cls, {}).get("soft", false)
	var dx := 0.0
	var dy := 0.0
	if dead:
		rot = 0.0
		sy = 0.9
	elif m.stun > 0.0:
		rot = sin(t * 22.0) * 0.1
	elif soft and m.dash > 0.0:
		dy = -sin(clampf(1.0 - m.dash / maxf(0.05, float(sk(m, "s").get("duracao", 0.22))), 0.0, 1.0) * PI) * 6.0
	elif m.dash > 0.0:
		sx = 1.2
		sy = 0.88
	elif m.seq_left > 0.0 and m.seq_t > 0.0:
		# heróis com quadros de ataque desenhados (Lyra) só ganham um empurrãozinho, sem esticar a arte
		var k := sin((1.0 - m.seq_left / m.seq_t) * PI)
		var w := 0.25 if soft else 1.0
		sx = 1.0 + 0.14 * k * w
		sy = 1.0 - 0.07 * k * w
		dx = cos(m.f) * 9.0 * k * w
		dy = sin(m.f) * 4.0 * k * w
	elif soft and hyp(m.vx, m.vy) > 25.0:
		var fr: Dictionary = FR[m.cls]
		if fr.has("up") and absf(m.vy) > absf(m.vx) * 1.4:
			# andando para cima/baixo (costas/frente): passinhos com balanço de lado
			dy = -absf(sin(t * 11.0)) * 1.5
			rot = sin(t * 11.0) * 0.02
		else:
			# os quadros da corrida já sobem e descem; aqui só um pulinho leve por ciclo
			var cyc := float(fr["run"].size()) / float(fr.get("run_fps", 9.0))
			dy = -absf(sin(t * PI / cyc)) * 2.5
	elif hyp(m.vx, m.vy) > 25.0:
		dy = -absf(sin(t * 12.0)) * 3.5
		sy = 1.0 + 0.03 * sin(t * 24.0)
	else:
		sy = 1.0 + 0.018 * sin(t * 3.0)
		sx = 1.0 - 0.01 * sin(t * 3.0)
	var mod := Color(1, 1, 1, 0.55 if m.inv > 0.0 else 1.0)
	if m.frz > 0.0:
		mod = Color(0.7, 0.9, 1.0, 1.0)
	if m.flash > 0.0:
		# piscar branco: primeiro quadro bem estourado (silhueta branca), depois volta
		var wf := 6.0 if m.flash > 0.07 else 2.2
		mod = Color(wf, wf, wf, mod.a)
	if dead and mode in ["3x3", "ffa", "runas"]:
		mod.a = clampf((m.respawn - (respawn_time(m) - 1.4)) / 0.6, 0.0, 1.0)
	if m.flash <= 0.0:
		var lc := light_at(m.x, m.y)
		mod = Color(mod.r * lc.r, mod.g * lc.g, mod.b * lc.b, mod.a)
	if not P.is_empty() and m.team == visao_time() and bush_at(m.x, m.y) >= 0:
		mod.a *= 0.6  # escondido na moita (você e seus aliados se veem meio transparentes)
	if m.invis_t > 0.0 and not dead:
		mod.a *= invis_a  # invisível: aliado vê a silhueta (40%), você se vê a 50%
	var hgt := SPR_H
	if m.cls == "brom":
		hgt *= BROM_SIZE
		if m.rage_t > 0.0:
			# Colosso: cresce no começo, encolhe nos últimos 0,4 s, brilha vermelho
			var grow := clampf((float(sk(m, "r").get("duracao", 8.0)) - m.rage_t) / 0.35, 0.0, 1.0) * clampf(m.rage_t / 0.4, 0.0, 1.0)
			hgt *= lerpf(1.0, COLOSSUS_SIZE / BROM_SIZE, grow)
			var pulse := 0.5 + 0.5 * sin(gtime * 10.0)
			draw_set_transform(Vector2(m.x, foot - 4.0), 0.0, Vector2(1.0, 0.45))
			draw_arc(Vector2.ZERO, 30.0 + 4.0 * pulse, 0.0, TAU, 32, Color(1, 0.3, 0.12, 0.7), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if m.flash <= 0.0:
				mod = Color(mod.r * 1.35, mod.g * (0.75 + 0.1 * pulse), mod.b * 0.65, mod.a)
	var recuo_k := clampf(m.recuo_t / maxf(0.01, FEEDBACK.num("recuo_s", 0.14)), 0.0, 1.0)
	var recuo_px := FEEDBACK.num("recuo_px", 7.0) * recuo_k
	draw_spr(m.cls, sprite_name(m), m.x + dx - cos(m.recuo_f) * recuo_px,
		foot + dy - m.z - sin(m.recuo_f) * recuo_px * 0.4, hgt,
		cos(m.corpo_f if m.cls == "arc" else m.f) < 0.0, mod, sx, sy, rot)
	draw_fighter_marks(m, is_player, dead)


# Sinal de "escondido na moita" (só você e aliados veem): folhinha verde ao lado da barra.
# Revelado (bateu/apanhou dentro da moita): a folha fica laranja e pisca até sumir o reveal_t.
func draw_icone_moita(c: Vector2, revelado: bool) -> void:
	var col := Color(0.45, 0.95, 0.45, 0.95)
	if revelado:
		col = Color(1.0, 0.6, 0.2, 0.55 + 0.4 * absf(sin(gtime * 9.0)))
	var k := 1.5   # tamanho da folha (1 = 10 px de altura)
	var folha := PackedVector2Array()
	for v in [Vector2(0, -5), Vector2(4, -1), Vector2(3, 3), Vector2(0, 5), Vector2(-3, 3), Vector2(-4, -1)]:
		folha.append(c + v * k)
	draw_colored_polygon(folha, Color(0.02, 0.05, 0.02, 0.85))   # contorno escuro (lê em qualquer chão)
	var dentro := PackedVector2Array()
	for p in folha:
		dentro.append(c + (p - c) * 0.7)
	draw_colored_polygon(dentro, col)
	draw_line(c + Vector2(0, -3) * k, c + Vector2(0, 4) * k, Color(0.02, 0.05, 0.02, 0.7), 1.0)


# Seta de direção do 3D, em px da simulação (24 px = 1 m), desenhada no chão em volta do pé.
# O anel do pé (arena3d/jogo_base.gd) tem raio externo de 0,67 m = 16 px. A seta é um chevron
# que gira em volta do pivô: base a SETA_BASE, ponta a SETA_PONTA, meia largura SETA_MEIA.
const SETA_BASE := 19.0    # 0,79 m: logo fora do anel
const SETA_PONTA := 25.0   # 1,21 m
const SETA_MEIA := 5.5     # 0,29 m
const SETA_ENTALHE := 3.5  # quanto o meio da base entra (forma de chevron)


func seta_direcao(m) -> PackedVector2Array:
	# Eixo visual do personagem (pose animada no 3D), não só o pivô da simulação:
	# no dash o tronco inclina e a seta precisa continuar centrada nele.
	var c := centro_visual(m)
	var ang_seta: float = m.mira_f if m.cls == "arc" else m.f
	var d := Vector2(cos(ang_seta), sin(ang_seta))
	var pp := Vector2(-d.y, d.x)
	return PackedVector2Array([c + d * SETA_PONTA, c + d * SETA_BASE + pp * SETA_MEIA,
		c + d * (SETA_BASE + SETA_ENTALHE), c + d * SETA_BASE - pp * SETA_MEIA])


# Pontos da seta já projetados pela câmera 3D. A transformação afim do chão só é exata
# na ortográfica; na perspectiva ela descentralizava a seta longe do centro da tela.
func seta_direcao_tela(m) -> PackedVector2Array:
	var pts := seta_direcao(m)
	if not proj3d.is_valid():
		return pts
	var tela := PackedVector2Array()
	for p in pts:
		tela.append(_hud_3d(p.x, p.y, 0.0))
	return tela


# A única apresentação do projétil: arte orientada pelo vetor projetado na câmera.
func _draw_proj_3d(p: Dictionary) -> void:
	var x: float = p["x"]
	var y: float = p["y"]
	var pos := _hud_3d(x, y, altura_tiro_m)
	var frente := _hud_3d(x + float(p["vx"]) * 0.05, y + float(p["vy"]) * 0.05, altura_tiro_m)
	var k := pos.distance_to(_hud_3d(x + 24.0, y, altura_tiro_m)) / 24.0
	screen_begin()
	proj_visual.desenhar(self, p, pos, frente - pos, k, int(p["time"]) == visao_time(), projeteis_cfg(), transform.affine_inverse())
	world_begin()


# seta de mira, guarda, carga, barra de vida e nome (comum ao 2D e ao 3D)
func draw_fighter_marks(m: Fighter, is_player: bool, dead: bool) -> void:
	if render3d and not is_player and not screen_rect().grow(FOLGA_FORA_DA_TELA).has_point(ancora_vida(m)):
		return   # barra, nome e marcas cairiam todos fora da tela
	var centro := centro_visual(m)
	if not dead and not STATUS.visivel(self, m):
		return
	if is_player and state == "play" and not dead:
		if render3d:
			# 3D: seta curta colada no anel do pé, centrada no personagem e projetada
			# ponto a ponto pela câmera (perspectiva não aceita a transformação afim).
			var pts := seta_direcao_tela(m)
			screen_begin()
			var cor_seta := cor_time_proprio()
			draw_colored_polygon(pts, cor_seta)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.02, 0.03, 0.05, 0.95), 2.5)
			draw_line(pts[2], pts[0], Color(1, 1, 1, 0.9), 1.5)   # fio claro: le sem depender da cor
			world_begin()
		else:
			var c := Vector2(centro.x, centro.y - 6.0)
			var d := Vector2(cos(m.f), sin(m.f))
			var pp := Vector2(-d.y, d.x)
			var cor_seta2 := cor_time_proprio()
			draw_line(c + d * 34.0, c + d * 54.0, Color(cor_seta2, 0.55), 3.0)
			draw_colored_polygon(PackedVector2Array([c + d * 66.0, c + d * 54.0 + pp * 5.0, c + d * 54.0 - pp * 5.0]), cor_seta2)
	if m.blk:
		var bc := Color(1, 1, 1) if m.blk_t > 0.0 else Color(1, 0.82, 0.3)
		draw_arc(Vector2(centro.x, centro.y - 10.0), 30.0, m.f - 1.4, m.f + 1.4, 16, bc, 5.0)
	if m.ch > 0.0:
		draw_arc(Vector2(centro.x, centro.y - 10.0), 24.0, -PI * 0.5, -PI * 0.5 + TAU * (SK["sirius"].carga(self, m) if m.cls == "sirius" else m.ch / 0.8), 24, Color(0.8, 1, 0.5), 3.0)
	# barra, frio e nome ficam em coordenadas de tela (não deformam com a câmera)
	if dead:
		return
	var a := ancora_vida(m)
	screen_begin()
	# Barra fina, com a faixa da passiva embaixo: interface/barra_vida.gd.
	var bcfg: Dictionary = BARRA_VIDA.cfg(UI.nome_cfg())
	var bw := float(bcfg.get("largura", 72.0))
	var by := a.y
	BARRA_VIDA.desenhar(self, m, is_player, a, bcfg)
	# forma do Aion sem texto nem círculo grudado no personagem: só o banner
	# da troca e o ícone da HUD dizem a forma. Nome e barra ficam limpos.
	if m.aion_marcado_t > 0.0:
		# Última Hora: relógio dourado girando ao lado da barra do marcado
		var cc := Vector2(a.x + bw * 0.5 + 13.0, by + 4.0)
		draw_circle(cc, 8.5, Color(0.05, 0.06, 0.12, 0.85))
		draw_arc(cc, 8.5, 0.0, TAU, 24, Color(0.94, 0.75, 0.32), 2.0)
		var giro := gtime * 4.0
		draw_line(cc, cc + Vector2(cos(giro), sin(giro)) * 6.0, Color(0.94, 0.75, 0.32), 2.0)
		draw_line(cc, cc + Vector2(cos(giro * 0.2), sin(giro * 0.2)) * 4.0, Color(0.98, 0.9, 0.6), 1.5)
	if m.ves_marcado_t > 0.0:
		# Marca da Morte da Vesper: símbolo SOBRE A CABEÇA seguindo a pessoa
		# (antes ficava no chão). Arte modular em assets/ui/marca_morte.png,
		# trocar o arquivo troca o símbolo; skin com "marca" usa o dela. O arco mostra o tempo que resta.
		var flutua := sin(gtime * 6.0) * 2.5
		var cc2 := Vector2(a.x, by - 82.0 + flutua)
		var total_marca := maxf(0.1, float(BAL.get("ves", {}).get("skills", {}).get("e", {}).get("duracao", 4.0)))
		var skin_marca: Dictionary = SKINS_HEROI.dados("ves", m.ves_marca_skin)
		var tex_marca: Texture2D = UI.tex_suave(str(skin_marca.get("marca", "res://assets/ui/marca_morte.png")))
		if tex_marca != null:
			var tam_marca := 40.0 if skin_marca.is_empty() else 46.0
			draw_texture_rect(tex_marca, Rect2(cc2 - Vector2(tam_marca, tam_marca) * 0.5, Vector2(tam_marca, tam_marca)), false)
		else:
			draw_circle(cc2, 13.0, Color(0.05, 0.03, 0.10, 0.88))
			draw_arc(cc2, 13.0, 0.0, TAU, 32, Color(1.0, 0.18, 0.32, 0.9), 2.5)
		draw_arc(cc2, 23.0 if skin_marca.is_empty() else 27.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(m.ves_marcado_t / total_marca, 0.0, 1.0), 32, Color(Color(str(skin_marca.get("marca_cor", "52F0FF"))), 0.95), 2.5)
	if m.lyra_marca_t > 0.0:
		# marca da Q da Lyra: losango verde com arco do tempo que resta
		var cm := FEEDBACK.cor("q_marca_cor", "b6ff5e")
		var cc3 := Vector2(a.x, by - (136.0 if m.ves_marcado_t > 0.0 else 72.0) + sin(gtime * 6.0) * 2.0)
		draw_colored_polygon(PackedVector2Array([cc3 + Vector2(0, -11), cc3 + Vector2(8, 0),
			cc3 + Vector2(0, 11), cc3 + Vector2(-8, 0)]), Color(cm.r, cm.g, cm.b, 0.92))
		draw_circle(cc3, 3.0, Color(0.05, 0.08, 0.03, 0.95))
		draw_arc(cc3, 16.0, -PI * 0.5,
			-PI * 0.5 + TAU * clampf(m.lyra_marca_t / maxf(0.1, FEEDBACK.num("q_marca_s", 4.0)), 0.0, 1.0),
			32, Color(cm.r, cm.g, cm.b, 0.95), 2.5)
	if not P.is_empty() and m.team == visao_time() and bush_at(m.x, m.y) >= 0:
		draw_icone_moita(Vector2(a.x - bw * 0.5 - 10.0, by + 3.5), m.reveal_t > 0.0)
	if m.invis_t > 0.0 and not P.is_empty() and m.team == visao_time():
		# invisível intencional (Shift e R da Vesper): você e aliados veem anel ciano
		# pulsante no pé, barra do tempo restante e rótulo. Inimigo não vê nada (seen_by).
		var pulso := 0.65 + 0.35 * sin(gtime * 10.0)
		draw_arc(a + Vector2(0, 16), 26.0, 0, TAU, 40, Color(0.32, 0.94, 1.0, pulso), 3.0)
		var total_inv := maxf(0.1, float(sk(m, "s").get("invis_duracao", 1.5)))
		draw_rect(Rect2(a.x - 30.0, by - 51.0, 60.0, 5.0), Color(0.05, 0.06, 0.12, 0.9))
		draw_rect(Rect2(a.x - 30.0, by - 51.0, 60.0 * clampf(m.invis_t / total_inv, 0.0, 1.0), 5.0), Color(0.32, 0.94, 1.0))
		if is_player:
			UI.text(self, "INVISÍVEL %.1fs" % m.invis_t, Vector2(a.x - 70.0, by - 58.0), 15, Color(0.32, 0.94, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 140.0, true)
	STATUS.desenhar(self, m, a, bw, by)   # chips acima do nome, barra acima da vida
	UI.name_tag(self, m, is_player, a - Vector2(0, 5))
	if m.dummy:
		DOJO.desenhar_medidor(self, m, a, bw)
	if m == crown and mode == "ffa":
		UIC.crown_mark(self, a + Vector2(0, -22.0))
	world_begin()

# Regra de Christopher, 18/12/2026: skills e basicos sem decal de
# confirmacao, so checagem de range. Liga e desliga em
# data/indicadores_range.json, trocando arquivo.
func _decal_confirmacao_ligado() -> bool:
	if not _indicadores_range_lido:
		_indicadores_range_lido = true
		var txt := FileAccess.get_file_as_string("res://data/indicadores_range.json")
		var parsed = JSON.parse_string(txt)
		if typeof(parsed) == TYPE_DICTIONARY:
			_indicadores_range_cfg = parsed
			clique_basico.configurar(parsed.get("clique_basico", {}))
			IND_CHAO.configurar(parsed.get("mira", {}))
	return bool(_indicadores_range_cfg.get("decal_confirmacao_ligado", false))

# área no chão: enquanto carrega, um preenchimento cresce do centro até a borda (chega na borda = acerta).
# Borda vermelha = perigo (inimigo), azul = sua ou do seu time.
func draw_area(a: Dictionary) -> void:
	# exceção: básico que cai do céu (Boreas) avisa o INIMIGO onde vai cair, para dar para desviar
	if str(a.get("src", "")) == "b" and not (a.get("aviso_inimigo", false) and a["o"].team != visao_time()):
		return   # básico efetivado sem decal no chão; range só segurando, em draw_aim()
	# Skill propria ou do time, sem decal de confirmacao: nada de
	# preenchimento crescendo nem textura de decal confirmando onde caiu.
	# Fica a checagem de range em draw_aim, o efeito do golpe e o impacto.
	# Aviso de perigo de inimigo e zona persistente continuam, porque sao
	# leitura de perigo e de terreno, nao confirmacao do proprio golpe.
	if not _decal_confirmacao_ligado() and float(a.get("dur", 0.0)) <= 0.0 \
			and a.get("o") != null and a["o"].team == visao_time():
		return
	if render3d and (a.get("aion_ult", false) or a.get("aion_aviso", false) or a.get("aion_bolha", false) or a.get("aion_lancas", false)):
		return   # no 3D quem desenha é o selo arcano procedural (arena3d/selo_arcano.gd)
	if a.has("cb"):
		return   # golpe agendado de herói: não tem desenho próprio
	if a["o"] != null and a["o"].team != visao_time() and not ponto_visto_por(visao_time(), float(a["x"]), float(a["y"])):
		return   # projeção inimiga fora da fog do espectado não vaza
	var active: bool = a["t"] >= a["delay"]
	if render3d and a["dur"] > 0.0 and a["k"] == "c" and a["decal"] == "" and (active or a.has("trilha") or a["o"].team == visao_time()):
		return   # área que fica: o chão dela é 3D, sem círculo em volta (arena3d/chao_vivo_3d.gd). Só o aviso do inimigo continua aqui
	var col: Color = a["col"]
	var c := Vector2(a["x"], a["y"])
	var enemy: bool = a["o"].team != visao_time()
	var tcol := Color(1.0, 0.25, 0.2) if enemy else Color(0.35, 0.7, 1.0)
	var t_ms := Time.get_ticks_msec() / 1000.0   # marcas de relógio do Aion, no fim
	# o chão desta zona já é desenhado em 3D (ult do Boreas): aqui fica só a borda, o tempo e o aviso vermelho do inimigo
	var chao_proprio: bool = render3d and a.get("chao_proprio", false)
	if not active:
		var prog: float = clampf(a["t"] / maxf(0.01, a["delay"]), 0.0, 1.0)
		# aviso de inimigo: recheio vermelho crescendo até a borda (vermelho = perigo, sempre)
		var rc: Color = tcol if enemy else col
		if chao_proprio and not enemy:
			rc.a = 0.0
		var forca: float = 1.0 if enemy else rc.a
		if a["k"] == "f":
			IND_CHAO.aviso_cone(self, c, a["r"], a["a"], a["arc"], prog, rc, tcol, forca)
		else:
			IND_CHAO.aviso_area(self, c, a["r"], prog, rc, tcol, forca, enemy and a["delay"] >= 0.3)
	else:
		var dur: float = a["dur"]
		var passou: float = a["t"] - a["delay"]
		var al: float = 0.0 if chao_proprio else 1.0 if dur > 0.0 else maxf(0.0, 1.0 - passou / 0.15)
		if a["k"] == "f":
			IND_CHAO.zona_cone(self, c, a["r"], a["a"], a["arc"], col, al)
		else:
			# quanto tempo a zona ainda dura: o arco de fora vai fechando
			IND_CHAO.zona(self, c, a["r"], col, tcol, al, 1.0 - passou / dur if dur > 0.0 else 0.0)
	if a.get("aion_bolha", false) or a.get("aion_ult", false) or a.get("aion_aviso", false):
		# marcas de relógio girando na borda (Bolha de Duração e Fim das Eras)
		for k in range(12):
			var an := t_ms * 0.6 + k * TAU / 12.0
			var r1: float = a["r"] - (10.0 if k % 3 == 0 else 6.0)
			draw_line(c + Vector2(cos(an), sin(an)) * r1, c + Vector2(cos(an), sin(an)) * a["r"],
				Color(0.94, 0.75, 0.32, 0.9), 2.5 if k % 3 == 0 else 1.5)
	if a["decal"] != "":
		var dt: Texture2D = fx.tex(a["decal"])
		var dsc: float = a["r"] * 2.0 / dt.get_size().x
		draw_set_transform(c, a["t"] * a["spin"], Vector2(dsc, dsc))
		draw_texture_rect(dt, Rect2(-dt.get_size() * 0.5, dt.get_size()), false, Color(1, 1, 1, 0.9 if active else 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# caminho previsto de um tiro, incluindo os ricochetes (para o indicador de mira)
func preview_path(start: Vector2, ang: float, length: float, bounces: int) -> PackedVector2Array:
	var pts := PackedVector2Array([start])
	var p := start
	var v := Vector2(cos(ang), sin(ang))
	var left := length
	var guard := 0
	while left > 0.0 and guard < 400:
		guard += 1
		var np := p + v * 6.0
		var edge := ellipse_u(np.x, np.y) > (0.97 if render3d else 1.0)
		var ob = obstacle_at(np.x, np.y)
		if edge or ob != null:
			pts.append(p)
			if bounces <= 0:
				return pts
			bounces -= 1
			if ob != null:
				var hx: bool = ob.has_point(Vector2(np.x, p.y))
				var hy: bool = ob.has_point(Vector2(p.x, np.y))
				if hx or not hy:
					v.x = -v.x
				if hy or not hx:
					v.y = -v.y
			elif render3d:
				if absf(np.x - CENTER.x) / HALF3D.x >= 0.97:
					v.x = -v.x
				if absf(np.y - CENTER.y) / HALF3D.y >= 0.97:
					v.y = -v.y
			else:
				var n := Vector2((np.x - CENTER.x) / (RAD.x * RAD.x), (np.y - CENTER.y) / (RAD.y * RAD.y)).normalized()
				if v.dot(n) > 0.0:
					v = v - 2.0 * v.dot(n) * n
			continue
		p = np
		left -= 6.0
	pts.append(p)
	return pts


# até onde o básico do herói chega agora, com as cartas e a forma do Aion (px da simulação)
func alcance_do_basico(m: Fighter) -> float:
	var S := SK["aion"].numeros(self, m, "b") if m.cls == "aion" else sk(m, "b")
	match "linha" if m.cls == "solenne" else str(S.get("indicador", "linha")):   # o leque da Solenne é de projéteis
		"cone", "em_volta":
			var acesa: float = SK["anthares"].alcance_extra(self, m) if m.cls == "anthares" else 0.0
			return (float(S.get("raio", 60.0)) + acesa) * CARTAS.mult_alcance_mira(self, m, "b")
		"area":
			return float(S.get("alcance", 300.0)) * (1.0 + modv(m, "alcance"))
	var alc := float(S.get("alcance", 300.0))
	if m.cls == "arc":
		# a carga estica o tiro, e o círculo cresce junto (mesma conta de skills_arc.gd _disparar)
		var p := clampf(m.ch / maxf(0.01, float(S.get("carga_max", 0.8))), 0.0, 1.0)
		alc = lerpf(alc, float(S.get("alcance_carregado", alc)), p) * (1.0 + modv(m, "alcance_tiro_carregado") * p)
	return 18.0 + alc * (1.0 + modv(m, "alcance"))   # o projétil nasce 18 px à frente do herói


# indicador de mira do jogador enquanto segura Q/E/R, e o círculo de alcance ao segurar o básico
func draw_aim(m: Fighter) -> void:
	if state != "play" or m.hp <= 0.0:
		return
	var k := m.aim
	if k == "":
		# segurar o básico mostra o range só para o próprio jogador (draw_aim é só P[0]):
		# um círculo com o herói no centro, batendo ou não (opção "Atacar ao segurar")
		if clique_basico.mirando or m.ch > 0.0:
			IND_CHAO.alcance_basico(self, Vector2(m.x, m.y), alcance_do_basico(m))
		return
	var S := SK["aion"].numeros(self, m, k) if m.cls == "aion" else sk(m, k)
	if m.cls == "sirius" and k == "q" and m.sirius_forma == 0:
		S = SK["sirius"].mira_da_lanca(self, m, S)   # a linha cresce com a carga
	var ind: String = S.get("indicador", "linha")
	if m.cls == "mori" and k == "e":
		ind = SK["mori"].indicador_do_elo(self, m, ind)
	var ready: bool = (ult_ready(m) or (m.cls in ["vorana", "aurelia"] and SK[m.cls].na_ult(m))) if k == "r" else m.cd[k] <= 0.0
	# cores, opacidade e espessura da mira: data/indicadores_range.json, bloco "mira" (cinza = recarregando)
	var o := Vector2(m.x, m.y)
	var a := atan2(m.ay - m.y, m.ax - m.x)
	# desenho procedural (interface/indicadores.gd). Os PNGs de assets/ui/indicadores/ saíram
	# da mira das skills (continuam no disco; draw_ind ainda serve a outros usos).
	var IND := IND_CHAO
	match ind:
		"linha":
			# mesmos números do shoot()/spawn_proj(): alcance e raio com as cartas, e o projétil
			# nasce 18 px à frente do pivô, então a ponta real fica em 18 + alcance (QC 2026-12-13, IND-1)
			var rng := float(S.get("alcance", 500.0)) * (1.0 + modv(m, "alcance"))
			var rad := float(S.get("raio", 6.0))
			rad *= 1.0 + modv(m, "tamanho_projetil")
			if int(S.get("quica", 0)) == 0:
				IND.linha(self, o, a, rng + 18.0, rad, ready)
			else:
				var start := o + Vector2(cos(a), sin(a)) * 18.0
				IND.caminho(self, preview_path(start, a, rng, int(S.get("quica", 0))), rad, ready)
		"area":
			var rng := float(S.get("alcance", 300.0))
			var rad := float(S.get("raio", S.get("raio_gatilho", 50.0)))
			var t := cur(m, rng)
			IND.alcance(self, o, rng, ready)
			IND.guia(self, o, t, ready)
			IND.area(self, t, rad, ready)
		"em_volta":
			# skill no próprio lugar (não dá para mirar): só mostra a área real em volta do herói.
			# "deslocamento" = quanto a área sai para a frente do herói (o mesmo valor que a skill usa).
			var rad := float(S.get("raio", 100.0)) * CARTAS.mult_alcance_mira(self, m, k)
			var c := o + Vector2(cos(a), sin(a)) * float(S.get("deslocamento", 0.0))
			IND.area(self, c, rad, ready)
		"cone":
			var rad := float(S.get("raio", 100.0)) * CARTAS.mult_alcance_mira(self, m, k)
			if m.cls == "anthares" and k == "b":
				rad = alcance_do_basico(m)
			var arc := deg_to_rad(float(S.get("arco", 100.0)))
			IND.cone(self, o, rad, a, arc, ready)
		"alvo":
			# trava em alguém: o alcance em volta e uma marca no pé de quem seria levado agora
			IND.alcance(self, o, float(S.get("alcance", 144.0)), ready)
			var quem = SK["anthares"].alvo_do_duelo(self, m)
			if quem != null:
				IND.area(self, Vector2(quem.x, quem.y), 12.0 + corpo(quem), ready)
		"muro":
			var t := cur(m, float(S.get("alcance", 230.0)))
			IND.alcance(self, o, float(S.get("alcance", 230.0)), ready)
			IND.guia(self, o, t, ready)
			# 1 círculo por pilar, nos mesmos números que levantam a parede
			IND.muro(self, t, a + PI * 0.5, int(S.get("blocos", 4)), ready,
				float(S.get("espacamento", 45.0)), float(S.get("raio_bloco", 26.0)))
	if not ready:
		var left: float = m.cd[k]
		var lbl := "%.1f" % left if k != "r" or m.ult >= 100.0 else ("FÚRIA %d%%" if m.cls == "brom" else "ULT %d%%") % int(m.ult)
		var sp := head(m.ax, m.ay, 10.0)
		screen_begin()
		UI.text(self, lbl, Vector2(sp.x - 60.0, sp.y - 14.0), 14, Color(1, 0.6, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)
		world_begin()


# Clone do Passo Anterior do Aion: na partida 3D quem desenha é o MODELO do
# personagem transformado em holograma translúcido ciano com scanlines
# (arena3d/jogo_base.gd _sincronizar_hologramas_aion, números em
# data/holograma_aion.json). Aqui fica só o fallback 2D legado, com a arte do
# personagem tingida de ciano. Nada de cone nem polígono (reprovado em 15/12/2026).
# Inimigo só vê se estiver vendo o Aion (moita e névoa escondem o clone junto).
func draw_aion_marcador(f: Fighter) -> void:
	if f.cls != "aion" or f.aion_marcador_ativo <= 0 or f.hp <= 0.0:
		return
	if f.team != visao_time() and not seen_by(visao_time(), f):
		return
	if render3d:
		return   # clone 3D em arena3d/jogo_base.gd, modelo holograma de verdade
	var c := Vector2(f.aion_marcador_x, f.aion_marcador_y)
	var t := Time.get_ticks_msec() / 1000.0
	var pulso := 0.75 + 0.25 * sin(t * 5.0)
	draw_arc(c, 20.0, 0.0, TAU, 36, Color(0.40, 0.90, 1.0, 0.50 * pulso), 2.0)
	var tex := ui_tex("res://assets/aion/selecao.png")
	if tex == null:
		return
	var alt := 78.0
	var larg := alt * float(tex.get_width()) / float(maxi(1, tex.get_height()))
	var rect := Rect2(c + Vector2(-larg * 0.5, -alt), Vector2(larg, alt))
	if cos(f.aion_marcador_f) < 0.0:
		rect.position.x += larg
		rect.size.x = -larg
	draw_texture_rect(tex, rect, false, Color(0.45, 0.95, 1.0, 0.55 * pulso))
	# scanlines subindo pelo corpo da projeção
	for i in range(9):
		var yy := c.y - alt + fmod(t * 26.0 + float(i) * 9.0, alt)
		draw_line(Vector2(c.x - larg * 0.32, yy), Vector2(c.x + larg * 0.32, yy),
			Color(0.75, 0.98, 1.0, 0.35 * pulso), 1.5)
	world_begin()


func draw_mark(f: Fighter) -> void:
	var tt: Texture2D = fx.tex("circle")
	var sc := 56.0 / tt.get_size().x
	var xf := Transform2D(0.0, Vector2(1.0, 0.6), 0.0, Vector2(f.mark_x, f.mark_y)) * Transform2D(Time.get_ticks_msec() / 400.0, Vector2(sc, sc), 0.0, Vector2.ZERO)
	draw_set_transform_matrix(xf)
	draw_texture_rect(tt, Rect2(-tt.get_size() * 0.5, tt.get_size()), false, Color(1, 1, 1, 0.55 + 0.3 * sin(Time.get_ticks_msec() / 150.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(Vector2(f.mark_x, f.mark_y), 30.0, -PI * 0.5, -PI * 0.5 + TAU * f.mark_t / 4.0, 24, Color(0.8, 0.5, 1.0, 0.9), 2.0)

# ---- Cursores e indicadores com arte (assets/ui/). Sem o PNG, cai no desenho por código.
const CURSOR_DIR := "res://assets/ui/cursores/"
const IND_DIR := "res://assets/ui/indicadores/"
const CURSOR_TAM := 40.0   # tamanho da mira/espada na tela, em px
var ui_tex_cache := {}

# carrega um PNG (lê do disco primeiro, para pegar PNG recém-colado que o Godot ainda não importou)
func ui_tex(path: String) -> Texture2D:
	if not ui_tex_cache.has(path):
		var t: Texture2D = null
		var full := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(full):
			var img := Image.load_from_file(full)
			if img != null and not img.is_empty():
				t = ImageTexture.create_from_image(img)
		if t == null and ResourceLoader.exists(path):
			t = load(path)
		ui_tex_cache[path] = t
	return ui_tex_cache[path]


# cursor do sistema nos menus: seta dourada (normal) e mão (botões). O número é a ponta (hotspot).
func setup_cursors() -> void:
	if headless:
		return
	var seta := ui_tex(CURSOR_DIR + "seta.png")
	if seta != null:
		Input.set_custom_mouse_cursor(seta, Input.CURSOR_ARROW, Vector2(1, 1))
	var mao := ui_tex(CURSOR_DIR + "mao.png")
	if mao != null:
		Input.set_custom_mouse_cursor(mao, Input.CURSOR_POINTING_HAND, Vector2(9, 1))


# inimigo embaixo da mira? (aí o cursor vira espada)
func enemy_under_aim() -> bool:
	if P.is_empty():
		return false
	var me: Fighter = P[0]
	for o in enemies(me):
		if Vector2(o.x - me.ax, o.y - 30.0 - me.ay).length() < 46.0:
			return true
	return false


# desenha um indicador de assets/ui/indicadores/ pintado com col. pivot: ponto da imagem que fica em c (0..1)
func draw_ind(nm: String, c: Vector2, w: float, h: float, rot: float, col: Color, pivot: Vector2 = Vector2(0.5, 0.5)) -> bool:
	var t := ui_tex(IND_DIR + nm + ".png")
	if t == null:
		return false
	draw_set_transform(c, rot, Vector2.ONE)
	draw_texture_rect(t, Rect2(-w * pivot.x, -h * pivot.y, w, h), false, col)
	world_begin()
	return true


var _cursor_cfg: Dictionary = {}   # data/cursor.json

## Cor da mira: branca, carmesim no inimigo, azul no aliado. Sempre opaca, em qualquer distância.
func mira_cor() -> Color:
	# lido do disco uma vez só: aqui passa todo quadro
	if _cursor_cfg.is_empty() and FileAccess.file_exists("res://data/cursor.json"):
		_cursor_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cursor.json"))
	var cfg: Dictionary = _cursor_cfg
	var cor := Color.html(str(cfg.get("cor_neutra", "ffffff")))
	if not P.is_empty():
		var me: Fighter = P[0]
		var alvo := Vector2(me.ax, me.ay)
		var sobre_inimigo := false
		var sobre_aliado := false
		for o in P:
			if o == me or o.hp <= 0.0:
				continue
			if Vector2(o.x - alvo.x, o.y - 30.0 - alvo.y).length() < 46.0:
				if o.team != me.team:
					sobre_inimigo = true
				else:
					sobre_aliado = true
		if sobre_inimigo:
			cor = Color.html(str(cfg.get("cor_inimigo", "ff5a46")))
		elif sobre_aliado:
			cor = Color.html(str(cfg.get("cor_aliado", "4ade80")))
	return Color(cor, 0.95)


func draw_crosshair() -> void:
	if state != "play":
		return
	var p := get_global_mouse_position()
	if CTRL.usando_controle and not P.is_empty():
		p = head(P[0].ax, P[0].ay, 0.0)
	# Mira simples própria, modular em data/cursor.json: ponto central e
	# 4 arcos curtos nos cantos. A cor muda só por alvo.
	var cor := mira_cor()
	var cfg: Dictionary = _cursor_cfg
	var tam := float(cfg.get("tamanho_px", 28.0))
	var alfa := cor.a
	screen_begin()
	# Só ponto e 4 arcos nos cantos, sem traços cardinais nem círculo fechado.
	# Contorno escuro por baixo mantém a leitura em piso claro ou escuro.
	var raio := clampf(tam, 20.0, 40.0) * 0.5
	var espessura := clampf(float(cfg.get("espessura_px", 3.0)), 1.5, 6.0)
	var ponto_raio := clampf(float(cfg.get("ponto_raio_px", 2.2)), 1.0, 5.0)
	var arco := deg_to_rad(clampf(float(cfg.get("arco_graus", 54.0)), 20.0, 80.0))
	var contorno := Color.html(str(cfg.get("cor_contorno", "101018")))
	contorno.a = 0.9 * alfa
	cor.a = alfa
	for canto in range(4):
		var centro_arco := PI * 0.25 + canto * PI * 0.5
		draw_arc(p, raio, centro_arco - arco * 0.5, centro_arco + arco * 0.5, 16, contorno, espessura + 1.6, true)
	for canto in range(4):
		var centro_arco := PI * 0.25 + canto * PI * 0.5
		draw_arc(p, raio, centro_arco - arco * 0.5, centro_arco + arco * 0.5, 16, cor, espessura, true)
	draw_circle(p, ponto_raio + 0.9, contorno)
	draw_circle(p, ponto_raio, cor)
	if acerto_x_t > 0.0:
		# hit confirm: X curto na mira, vermelho no abate
		var kx := clampf(acerto_x_t / maxf(0.01, FEEDBACK.num("acerto_x_s", 0.22)), 0.0, 1.0)
		var tam_x := FEEDBACK.num("acerto_x_tamanho_px", 13.0) * (1.25 - 0.25 * kx)
		var cx := FEEDBACK.cor("acerto_x_abate_cor" if acerto_x_abate else "acerto_x_cor",
			"ff3b30" if acerto_x_abate else "ffffff")
		for sg in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(p + sg * tam_x * 0.45, p + sg * tam_x,
				Color(cx.r, cx.g, cx.b, kx), 3.0, true)
	world_begin()


func draw_sector(c: Vector2, r: float, a: float, arc: float, col: Color) -> void:
	var pts := PackedVector2Array([c])
	var n := 20
	for i in range(n + 1):
		var an := a - arc * 0.5 + arc * float(i) / float(n)
		pts.append(c + Vector2(cos(an), sin(an)) * r)
	draw_colored_polygon(pts, col)
	pts.append(c)
	draw_polyline(pts, Color(col.r, col.g, col.b, 0.9), 2.0)

func draw_text(s: String, pos: Vector2, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	draw_string(ThemeDB.fallback_font, pos, s, align, w, size, col)

# Projeção e visibilidade são constantes somente dentro da mesma chamada de desenho.
var _desenhando_luta := false
var _time_desenho := 0
var _visiveis := {}
var _ancoras := {}
var _centros := {}


func _draw() -> void:
	var medida := MEDIDOR.agora()
	camada_usada = false
	placar_usado = false
	_desenhar_tela()
	if camada_hud != null and not camada_usada:
		camada_hud.visible = false
	if camada_placar != null and not placar_usado:
		camada_placar.visible = false
	MEDIDOR.somar(MEDIDOR.INTERFACE, medida)


# a camada pronta, ou uma nova; a do placar nasce antes e fica por baixo do minimapa, como no desenho de sempre
func _camada(atual: Node2D, roteiro: GDScript) -> Node2D:
	if atual != null:
		return atual
	var nova: Node2D = roteiro.new()
	nova.set("jogo", self)
	nova.visible = false
	add_child(nova)
	if roteiro == CAMADA_PLACAR and camada_hud != null:
		move_child(nova, camada_hud.get_index())
	return nova


## Desfaz a câmera: quem desenha com esta matriz fica parado na tela.
func tela_base() -> Transform2D:
	return transform.affine_inverse()


## Skills e minimapa podem sair na camada própria (interface/camada_hud.gd)? Só com a luta correndo e nada para
## abrir por cima deles: a camada fica na frente do resto. Mouse na barra de skills abre explicação, que é
## maior que a barra e também precisa da ordem de sempre.
func _painel_na_camada() -> bool:
	if not render3d or state != "play" or assistindo() or force_board:
		return false
	if pause_open or card_open or pick_open or admin_console_aberto:
		return false
	if Input.is_action_pressed(CTRL.A("placar")):
		return false
	return not BARRA_SKILLS.has_point(get_global_mouse_position())


func _desenhar_tela() -> void:
	if state == "pos":
		draw_set_transform_matrix(transform.affine_inverse())
		pos_ui.desenhar(self)
		return
	UI.hover_tick(self)   # som quando o mouse entra num botão (interface/ui.gd)
	var in_fight := state == "play" or state == "over" or state == "editor"
	if not in_fight and not (layer_city != null and layer_city.visible):
		draw_rect(Rect2(-400, -300, 1760, 1200), Color(0.04, 0.05, 0.07))
	if state == "rede":
		return   # quem aparece é a tela de loading, esperando os outros jogadores
	if state == "login":
		# a tela de login é desenhada pela própria camada (interface/tela_login.gd);
		# aqui só o fundo e o painel de configurações, quando ele está aberto
		if pause_open:
			draw_bg(0.35)
			UIPA.draw(self)
		return
	if state == "menu":
		UIS.draw(self)
		return
	if state == "hub":
		UIH.draw(self)
		if lan_open:
			UILAN.draw(self, get_global_mouse_position())
		elif hub_tab == "cidade":
			UICHAT.desenhar(self, UICHAT.painel_partida(self), get_global_mouse_position())
		if pause_open:
			UIPA.draw(self)
		if logout_confirm:
			UIH.AVISOS.draw_sair(self, get_global_mouse_position())
		UIADMIN.desenhar(self)
		return
	if state in ["vs", "selecao", "fim"]:
		return   # desenhadas pela camada das telas modulares (interface/tela_versus.gd, tela_selecao.gd, tela_fim_partida.gd)
	if state == "editor":
		UIE.draw(self)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	_desenhando_luta = render3d and not P.is_empty()
	if _desenhando_luta:
		_time_desenho = visao_time()
	_desenhar_luta()
	_desenhando_luta = false
	_visiveis.clear()
	_ancoras.clear()
	_centros.clear()


func _desenhar_luta() -> void:
	for pg in (pegadas if not fora_da_tela(null) else []):   # pegadas são do chão do mapa
		var kp: float = 1.0 - pg["t"] / pg["life"]
		var cp := FEEDBACK.cor("pegada_cor", "8a5a33")
		draw_set_transform(Vector2(pg["x"], pg["y"]), pg["a"], Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 6.0, Color(cp.r, cp.g, cp.b, 0.42 * kp))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for t in na_tela(traps):
		var armed: bool = t["t"] > float(t.get("arm", 0.6))
		var minha: bool = t["o"].team == visao_time()
		if minha and armed:
			# sensor local: circulo fino mostra onde a armadilha enxerga
			var cv := FEEDBACK.cor("armadilha_visao_cor", "b6ff5e")
			draw_arc(Vector2(t["x"], t["y"]), float(t.get("visao_raio", 170.0)), 0.0, TAU, 64,
				Color(cv.r, cv.g, cv.b, 0.20), 1.5)
			draw_circle(Vector2(t["x"], t["y"]), float(t.get("visao_raio", 170.0)),
				Color(cv.r, cv.g, cv.b, 0.045))
		draw_arc(Vector2(t["x"], t["y"]), 14.0, 0.0, TAU, 20, Color(0.6, 0.85, 0.4) if armed else Color(0.4, 0.45, 0.33), 2.0)
		for k in range(6):
			var an := k * 1.05
			draw_line(Vector2(t["x"], t["y"]), Vector2(t["x"] + cos(an) * 12.0, t["y"] + sin(an) * 12.0), Color(0.6, 0.85, 0.4), 2.0)
	draw_buffs()
	if mode == "ffa":
		if not render3d:
			UIC.draw_bau(self)   # na partida 3D o baú é malha (arena3d/bau_3d.gd)
			UIC.draw_meteoros(self, true)   # aviso no chão (no 3D quem desenha é arena3d/meteoro_3d.gd)
	for a in na_tela(areas):
		# Ascensão 3D: cada área é desenhada com a perspetiva linearizada no SEU centro
		# (exata ali), não perto do herói; longe dele a aproximação única desviava ~60 px.
		if render3d and proj3d.is_valid() and not a.has("cb"):
			if not na_tela_chao(float(a["x"]), float(a["y"]), float(a["r"])):
				continue
			chao_local(float(a["x"]), float(a["y"]))
		draw_area(a)
	world_begin()
	if mode in ["ffa", "3x3"] and not render3d:
		draw_zone()
	if P.size() > 0 and not adm_fantasma:
		draw_aim(P[0])
	for w in ([] if render3d else walls):
		var r := Rect2(w["x"] - 13.0, w["y"] - 30.0, 26.0, 38.0)
		draw_rect(r, Color(0.62, 0.89, 1.0))
		draw_rect(r, Color(0.91, 0.98, 1.0), false, 2.0)
		draw_rect(Rect2(w["x"] - 9.0, w["y"] - 28.0, 6.0, 30.0), Color(1, 1, 1, 0.4))
	# objetos planos (selo, laje, poço) ficam no chão, por baixo de tudo
	if not render3d:
		for ob in obs_draw:
			if ob.get("plano", false):
				draw_obstacle(ob)
	for mk in P:
		if mk.mark_t > 0.0 and not fora_da_tela(mk) and (mk.team == visao_time() or ponto_visto_por(visao_time(), mk.mark_x, mk.mark_y)):
			draw_mark(mk)
		draw_aion_marcador(mk)
	fx.draw_under(self)
	if state == "play":
		BARRA_QUEBRAVEL.desenhar(self)   # antes dos heróis: a barra deles fica por cima
	var order: Array = P.filter(func(o): return body_visible(o) and not (adm_fantasma and o == P[0]) and (P.is_empty() or seen_by(visao_time(), o)))
	order.sort_custom(func(a, b): return a.y < b.y)
	# personagens e obstáculos desenhados de trás para frente (quem está mais abaixo na tela fica na frente)
	var layers: Array = []
	for m in order:
		layers.append([m.y, m])
	if not render3d:
		for ob in obs_draw:
			if not ob.get("plano", false):
				layers.append([ob["r"].end.y - 2.0, ob])
	layers.sort_custom(func(a, b): return a[0] < b[0])
	if not render3d:
		if shadow_vp != null:
			draw_pix_shadows()
		else:
			for ob in obs_draw:
				if not ob.get("plano", false):
					draw_obstacle(ob, true)
	for it in layers:
		if it[1] is Dictionary:
			draw_obstacle(it[1])
		else:
			draw_fighter(it[1], it[1] == visao_quem())
	for m in order:
		BUFF_VIS.draw_pegou(self, m, buffs_cfg(), not buffs_3d)   # ícone do buff ativo (o voo da coleta é 3D na partida 3D)
	for m in order:
		draw_bubble(m, m == visao_quem())
	for p in proj_visual.visuais():
		if fora_da_tela(p.get("dono")):
			continue
		if int(p["time"]) != visao_time() and not ponto_visto_por(visao_time(), float(p["x"]), float(p["y"])):
			continue   # tiro inimigo ainda dentro da fog do espectado não aparece
		if render3d and proj3d.is_valid() and altura_tiro_m > 0.0:
			_draw_proj_3d(p)
		else:
			proj_visual.desenhar(self, p, Vector2(p["x"], p["y"] - 10.0), Vector2(p["vx"], p["vy"]), 1.0,
				int(p["time"]) == visao_time(), projeteis_cfg())
	fx.draw_over(self)
	if mode == "ffa" and not render3d:
		UIC.draw_meteoros(self, false)   # a pedra caindo, por cima de tudo (3D: meteoro_3d.gd)
	for tx in txt:
		var life: float = tx.get("life", 0.8)
		var age: float = life - tx["t"]
		# pop curto e contido: número comum até 1,20x, crítico até 1,34x (antes era 1,55x)
		var age_pop: float = gtime - float(tx.get("ultimo", gtime - age))
		var pop := 1.0
		if tx.get("numero", false):
			pop += float(tx.get("pop", 0.20)) * maxf(0.0, 1.0 - age_pop * 7.0)
		else:
			pop += 0.45 * maxf(0.0, 1.0 - age * 9.0)
		var tsz := int(tx.get("sz", 15) * pop)
		if tx.get("numero", false):
			tsz = mini(tsz, 38 if tx.get("critico", false) else 29)
		var tc: Color = tx["c"]
		tc.a = minf(1.0, tx["t"] * 4.0)
		var rise: float = tx.get("gy", tx["y"] + 50.0) - 50.0 - tx["y"]
		# Texto tem dono: segue o lutador vivo (knockback/dash nao deixam
		# "ATORDOADO!" boiando onde nao tem ninguem) e nao aparece se o dono
		# esta escondido de voce (fog, moita, invisivel, atras de parede).
		var base_x: float = tx["x"]
		var base_gy: float = tx.get("gy", tx["y"] + 50.0)
		var dono = tx.get("dono_ref", null)
		if dono != null:
			if not is_instance_valid(dono) or not (dono in P) or fora_da_tela(dono):
				continue   # dono de rodada/partida anterior: texto velho, fora
			if dono.hp > 0.0:
				if dono.team != visao_time() and not seen_by(visao_time(), dono):
					continue
				var centro_dono := centro_visual(dono)
				if centro_dono.is_finite():
					base_x = centro_dono.x + float(tx.get("desloc_x", 0.0))
					base_gy = centro_dono.y
			elif dono.team != visao_time():
				# caiu: fica no ponto da queda, mas so se o seu time ve o ponto
				var ve_ponto := not fog_on()
				if not ve_ponto:
					for a in P:
						if a.team == visao_time() and a.hp > 0.0 and hyp(a.x - base_x, a.y - base_gy) < gv("visao_raio", 460.0):
							ve_ponto = true
							break
				if not ve_ponto:
					continue
		var sp: Vector2 = head(base_x, base_gy, 60.0) + Vector2(0.0, -rise * 0.8) if render3d else transform * Vector2(base_x, base_gy - 50.0 - rise)
		sp += Vector2(float(tx.get("ox", 0.0)), float(tx.get("oy", 0.0)))   # vaga da grade, em px de tela
		screen_begin()
		if tx.get("numero", false):
			if tx.get("critico", false):
				sp.y += 6.0
				UI.text(self, "CRÍTICO", Vector2(sp.x - 60.0, sp.y - tsz - 2.0), 10, Color(1, 0.55, 0.2, tc.a), HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)
			UI.title(self, tx["s"], Vector2(sp.x - 60.0, sp.y), tsz, tc, HORIZONTAL_ALIGNMENT_CENTER, 120.0, true)
		else:
			UI.text(self, tx["s"], Vector2(sp.x - 150.0, sp.y), tsz, tc, HORIZONTAL_ALIGNMENT_CENTER, 300.0, true)
		world_begin()
	draw_fog()
	if mode == "treino" and state == "play":
		DOJO.desenhar_rotulos(self)
	if mode == "runas" and state == "play":
		HUD_RUNAS.no_mundo(self)
	if not adm_fantasma:
		draw_crosshair()
	# daqui em diante, interface fixa na tela (não treme nem dá zoom)
	draw_set_transform_matrix(transform.affine_inverse())
	if not render3d:
		atmos.draw(self, cam - CENTER)
		draw_vignette()
	draw_zona_vinheta()
	fx.draw_screen(self)
	var hud_oculto: bool = adm_fantasma and adm_obs_esconder_hud
	if not hud_oculto:
		if not adm_fantasma:
			draw_offscreen()
		PINGS.desenhar(self)
		EMOTES.desenhar_roda(self)
		var na_camada := _painel_na_camada()
		if na_camada and mode in ["ffa", "runas"] and not UICHAT.visivel(self):   # chat aberto pode cobrir a coluna de aliados
			camada_placar = _camada(camada_placar, CAMADA_PLACAR)
			camada_placar.mostrar(tela_base())
			placar_usado = true
		elif mode == "ffa":
			BOARD.top_ffa(self)
		elif mode == "3x3":
			BOARD.top_3x3(self)
		elif mode == "runas":
			HUD_RUNAS.desenhar(self)
		elif mode != "treino":   # Dojo: tela limpa, tudo fica na aba do ESC
			UI.top_bars(self)
		if na_camada:
			camada_hud = _camada(camada_hud, CAMADA_HUD)
			camada_hud.mostrar(tela_base())
			camada_usada = true
		else:
			UI.hud(self)
			MINIMAPA.desenhar(self)
		UICHAT.desenhar(self, UICHAT.painel_partida(self), get_global_mouse_position())
		BOARD.feed(self)
		draw_combo()
	if assistindo() and round_end_t < 0.0:
		var alvo_spect := spect_target()
		var vivos_spect := spect_vivos()
		var pos_spect := vivos_spect.find(spect_idx) + 1
		draw_rect(Rect2(0, 414, 960, 56), Color(0, 0, 0, 0.55))
		if vivos_spect.is_empty():
			UI.text(self, "VOCÊ CAIU  ·  sem aliado vivo para assistir", Vector2(0, 438), 17, Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
			UI.text(self, "Em partida de time o espectador não assiste inimigo", Vector2(0, 460), 12, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
			spect_botoes = {}
		else:
			UI.text(self, "VOCÊ CAIU  ·  assistindo %s  ·  %d/%d" % [alvo_spect.pname, pos_spect, vivos_spect.size()], Vector2(0, 438), 17, Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
			UI.text(self, "Clique, Tab ou setas para trocar  ·  você vê a fog de %s" % alvo_spect.pname, Vector2(0, 460), 12, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 960.0, true)
		# botões anterior e próximo nas pontas da faixa (clique tratado no _input)
			spect_botoes = {"anterior": Rect2(18, 420, 44, 44), "proximo": Rect2(898, 420, 44, 44)}
			for lado in ["anterior", "proximo"]:
				var r_spect: Rect2 = spect_botoes[lado]
				var dentro_spect: bool = r_spect.has_point(get_global_mouse_position())
				draw_rect(r_spect, Color(1, 0.85, 0.5, 0.28 if dentro_spect else 0.14))
				draw_rect(r_spect, Color(1, 0.85, 0.5, 0.8), false, 1.5)
				var c_spect := r_spect.get_center()
				var sinal_spect := -1.0 if lado == "anterior" else 1.0
				draw_colored_polygon(PackedVector2Array([c_spect + Vector2(8.0 * sinal_spect, 0), c_spect + Vector2(-6.0 * sinal_spect, -9), c_spect + Vector2(-6.0 * sinal_spect, 9)]), Color(1, 0.9, 0.6))
	else:
		spect_botoes = {}

	if state == "over" and mode == "ffa":
		BOARD.podio_ffa(self)   # pódio com os 3 primeiros e as builds
	elif state == "over" and mode == "runas":
		HUD_RUNAS.fim(self)
	elif state == "over":
		draw_rect(Rect2(0, 330, 960, 50), Color(0, 0, 0, 0.45))
		draw_text(msg, Vector2(0, 366), 30, Color(0.94, 0.7, 0.29), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
		if msg_t > 0.35:
			UI.text(self, "ESPAÇO continua", Vector2(0, 396), 11, Color(1, 1, 1, 0.55 + 0.25 * sin(gtime * 4.0)), HORIZONTAL_ALIGNMENT_CENTER, 960.0)
	var final_over: bool = state == "over" and (mode in ["3x3", "ffa"] or pontos_encerrada)
	fx.draw_banners(self)
	if legenda_helmy != "" and Time.get_ticks_msec() < legenda_helmy_ate:
		draw_rect(Rect2(180, 512, 600, 34), Color(0, 0, 0, 0.55))
		UI.text(self, "HELMY: " + legenda_helmy, Vector2(190, 535), 15, Color(1, 0.92, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 580.0, true)
	if mode != "treino" and ((Input.is_action_pressed(CTRL.A("placar")) and not UICHAT.digitando(self)) or force_board or (final_over and msg_t < 3.0 and not mode in ["ffa", "runas"])):
		BOARD.board(self)
	if card_open:
		UIC.draw(self)
	if settings.get("mostrar_fps", false):
		UI.text(self, "%d FPS" % Engine.get_frames_per_second(), Vector2(6, 596), 10, Color(0.7, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT, 80.0, true)
	# latência da partida em rede (verde até 60 ms, amarelo até 120, vermelho acima)
	var lat: int = net.latencia_ms()
	if lat >= 0:
		var lc := Color(0.5, 1.0, 0.55) if lat <= 60 else (Color(1.0, 0.85, 0.35) if lat <= 120 else Color(1.0, 0.4, 0.35))
		UI.text(self, "%d ms" % lat, Vector2(62.0 if settings.get("mostrar_fps", false) else 6.0, 596), 10, lc, HORIZONTAL_ALIGNMENT_LEFT, 80.0, true)
	if pause_open:
		UIPA.draw(self)
	if pick_open:
		UIP.draw(self)
	if admin_console_aberto:
		UIADMIN.desenhar(self)
	elif adm_fantasma and not adm_obs_esconder_hud:
		draw_rect(Rect2(8, 572, 430, 22), Color(0.03, 0.035, 0.06, 0.82))
		UI.text(self, "OBSERVADOR · WASD voa · Espaço sobe · Ctrl desce · crase console",
			Vector2(16, 587), 11, Color(0.94, 0.85, 0.6, 0.95), HORIZONTAL_ALIGNMENT_LEFT, 420.0, true)
	elif is_adm and state == "play" and not adm_fantasma:
		UI.text(self, "crase console ADM", Vector2(846, 590), 9, Color(0.94, 0.7, 0.29, 0.8), HORIZONTAL_ALIGNMENT_LEFT, 110.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# obstáculos com a arte recortada da própria arena (pilar e bloco de pedra)
func draw_obstacle(ob: Dictionary, shadow_only: bool = false, tint: Color = Color.WHITE) -> void:
	var r: Rect2 = ob["r"]
	var tipo: String = ob["tipo"]
	var esc: float = ob.get("escala", 1.0)
	var tex: Texture2D = obstacle_tex(tipo, str(ob.get("mat", "")))
	var is_prop := prop_tex.has(tipo)
	# altura do desenho (para a transparência quando o jogador passa atrás)
	var hgt: float = 125.0 if tipo == "pilar" else 100.0
	if tex != null:
		hgt = tex.get_size().y * (r.size.x * 1.12 * esc / tex.get_size().x)
	var a := tint.a
	if P.size() > 0 and state != "editor" and not ob.get("plano", false):
		var p0: Fighter = P[0]
		if p0.y < r.end.y and p0.y > r.end.y - hgt and p0.x > r.position.x - 24.0 and p0.x < r.end.x + 24.0:
			a *= 0.45
	# sombra de contato no chão (desenhada antes de tudo, junto com a sombra projetada)
	if shadow_only:
		draw_set_transform(Vector2(r.get_center().x, r.end.y - 2.0), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, r.size.x * 0.6 * esc, Color(0, 0, 0, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tex == null:
		if not shadow_only:
			draw_rect(Rect2(r.position.x, r.end.y - hgt, r.size.x, hgt), Color(0.6 * tint.r, 0.52 * tint.g, 0.45 * tint.b, a))
		return
	var ts := tex.get_size()
	# muro: vários blocos em fila no lado mais comprido
	var n := 1
	if tipo == "muro":
		n = maxi(1, int(round(r.size.y / (r.size.x * 0.9)))) if r.size.y > r.size.x else maxi(1, int(round(r.size.x / 56.0)))
	var vertical := tipo == "muro" and r.size.y > r.size.x
	for k in range(n):
		var w: float = r.size.x if vertical else r.size.x / float(n)
		var sc := w * 1.12 * esc / ts.x
		var foot_y: float = r.position.y + r.size.y * (float(k) + 1.0) / float(n) if vertical else r.end.y
		var cx: float = r.get_center().x if vertical else r.position.x + w * (float(k) + 0.5)
		var sz := ts * sc
		if ob.get("plano", false):
			# visto de cima (como o selo): achata para deitar no chão
			sz.y *= float(PROP_INFO.get(tipo, {}).get("achatar", 1.0))
			foot_y = r.get_center().y + sz.y * 0.5 - 4.0   # plano: a imagem fica centrada no retângulo do chão
		if shadow_only:
			draw_cast_shadow(tex, Vector2(cx, foot_y + 2.0), sz, false, 0.42)
			continue
		var lc := light_at(cx, foot_y)
		if is_prop and ob.get("luz", "") != "":
			lc = Color(maxf(lc.r, 1.0), maxf(lc.g, 1.0), maxf(lc.b, 1.0))
		draw_texture_rect(tex, Rect2(Vector2(cx - sz.x * 0.5, foot_y + 4.0 - sz.y), sz), false, Color(lc.r * tint.r, lc.g * tint.g, lc.b * tint.b, a))


# setas na borda da tela apontando para inimigos fora da visão
func draw_offscreen() -> void:
	if P.is_empty():
		return
	var scr := Rect2(18, 70, 924, 440)
	for o in P:
		if o.team == visao_time() or o.hp <= 0.0 or not seen_by(visao_time(), o):
			continue
		var sp: Vector2 = ancora_vida(o) if render3d else transform * Vector2(o.x, o.y - 30.0)
		if Rect2(0, 0, 960, 600).has_point(sp):
			continue
		if mode == "runas" and hyp(o.x - visao_quem().x, o.y - visao_quem().y) > RUNAS.n("seta_ate_m", 30.0) * 24.0:
			continue   # sem névoa os cinco apareceriam sempre, um por cima do outro
		var c := Vector2(480, 300)
		var d := sp - c
		var k := minf(absf((scr.size.x * 0.5) / maxf(absf(d.x), 0.001)), absf((scr.size.y * 0.5) / maxf(absf(d.y), 0.001)))
		var at := c + d * k
		var ang := d.angle()
		var col := team_col(o)
		var pts := PackedVector2Array([at + Vector2(14, 0).rotated(ang), at + Vector2(-8, -9).rotated(ang), at + Vector2(-8, 9).rotated(ang)])
		draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, Color(0.02, 0.03, 0.05, 0.95), 3.0)
		draw_circle(at, 3.0, Color.WHITE)   # miolo claro da seta de inimigo
		UI.text(self, "%dm" % int(Vector2(o.x - visao_quem().x, o.y - visao_quem().y).length() / 24.0), at + Vector2(-30, 26).rotated(0.0) - Vector2(0, 0), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60.0, true)
		if o == crown and mode == "ffa":
			UIC.crown_mark(self, at - Vector2(0, 16))   # quem usa a coroa, fora da tela


# Contador de golpes seguidos: uma linha pequena no canto, em cima do minimapa, fora da luta.
# Posição, tamanho e a partir de quantos golpes aparece: data/feedback_combate.json, bloco combo_tela.
func draw_combo() -> void:
	var c: Dictionary = FEEDBACK.combo_tela()
	if combo_n < int(c["minimo"]):
		return
	var cor := Color(Color.html(str(c["cor"])), float(c["opacidade"]))
	var x := float(c["x_direita"])
	var y := MINIMAPA.desviar(self, Rect2(x - 100.0, float(c["y"]) - 14.0, 100.0, 22.0)) + 14.0
	var barra := float(c["barra_px"])
	UI.text(self, "COMBO x%d" % combo_n, Vector2(x - 200.0, y), int(c["tamanho"]), cor, HORIZONTAL_ALIGNMENT_RIGHT, 200.0, true)
	# risco fino: quanto tempo falta para o combo acabar
	var k := clampf(combo_left / COMBO_WINDOW, 0.0, 1.0)
	draw_rect(Rect2(x - barra * k, y + 4.0, barra * k, 2.0), cor)
