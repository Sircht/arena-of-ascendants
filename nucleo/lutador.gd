extends RefCounted
# Lutador: todos os dados de UM herói dentro da partida (jogador, bot ou boneco de treino).
# O main.gd cria com Fighter.new() (veja make_fighter) e as skills em herois/skills_*.gd mexem nestes campos.
# A rede (rede/net.gd) copia automaticamente todos os campos daqui para os outros PCs,
# menos os da lista SKIP de net.gd. Campo novo aqui já vai junto na rede.

const GUILD := preload("res://nucleo/guild.gd")

# ---- identidade
var cls := "war"               # classe do herói (chave em herois/herois.gd e data/balance.json)
var bot := false               # controlado pela IA
var pname := "Jogador"         # nome mostrado em cima do herói
var title := ""                # título escolhido (aparece embaixo do nome)
var icone := ""                # imagem de perfil equipada na Coleção (placar e sala)
var emote_eq := ""             # emote equipado na Coleção (tecla T na partida)
var moldura_eq := ""           # moldura equipada na Coleção (pacote beta, placar e fim de partida)
var adorno_eq := ""            # adorno de nome equipado na Coleção (pacote beta, placar e sala)
var skin_eq := ""              # partida em rede: skin de quem joga com este lutador ("alpha"...). Vazio = visual normal
var emote := ""                # texto do emote tocando agora (balão em cima do nome)
var emote_t := 0.0             # segundos que o balão do emote ainda fica
var emote_cd := 0.0            # antispam da roda de emotes (só o anfitrião usa, fora do snapshot)
var team := 0                  # time (0 ou 1; no todos contra todos cada um tem o seu)
var slot := 0                  # posição na lista de jogadores do time

# ---- posição e movimento
var x := 0.0                   # posição no mundo
var y := 0.0
var vx := 0.0                  # velocidade atual
var vy := 0.0
var sx := 0.0                  # direção de andar suavizada (aceleração curta)
var sy := 0.0
var f := 0.0                   # para onde está virado (ângulo em radianos)
var mira_f := 0.0              # mira instantanea, responde antes do corpo virar
var corpo_f := 0.0             # corpo visual girando atras da mira, so desenho
var recuo_t := 0.0             # recuo do arco ou corpo ao atirar, so desenho
var recuo_f := 0.0             # direcao do tiro que gerou o recuo
var lyra_marca_t := 0.0        # marcado pela Q da Lyra: tempo que a marca ainda dura
var lyra_marca_time := -1      # time da Lyra que marcou, enxerga o marcado
var passo_dist := 0.0          # distancia desde a ultima pegada ou poeira
var passo_lado := 1.0          # alterna pe esquerdo e direito nas pegadas
var lean := 0.0                # inclinação do desenho ao andar
var anim := 0.0                # relógio da animação
var z := 0.0                   # altura (pulos)
var jump := 0.0                # tempo restante do pulo
var jump_len := 0.5            # duração total do pulo
var okx := INF                 # último ponto do chão onde dava para pisar
var oky := 0.0
var kx := 0.0                  # empurrão recebido (knockback)
var ky := 0.0
var pushed := false            # está sendo empurrado neste quadro
var push_list: Array = []      # quem já foi empurrado pelo golpe atual
var dash := 0.0                # tempo restante do dash
var dvx := 0.0                 # velocidade do dash
var dvy := 0.0
var steer := false             # dash que dá para guiar com WASD (blink e salto não)
var dash_preciso := false      # dash do jogador termina no mouse (ou no limite do alcance)
var dash_destino_x := 0.0      # destino medido do dash preciso, px da simulação
var dash_destino_y := 0.0

# ---- vida e defesa
var hp := 100.0                # vida atual
var maxhp := 100.0             # vida máxima
var armor := 0.0               # tempo restante de armadura (reduz dano)
var inv := 0.0                 # tempo restante de invulnerável
var invis_t := 0.0             # tempo restante de invisibilidade (Vesper: Shift e R)
var imm := 0.0                 # tempo restante imune a controle (stun, root...)
var blk := false               # segurando a guarda (bloqueio)
var blk_t := 0.0               # janela de parry que ainda resta (bloqueio perfeito)
var blk_d := 0.0               # há quanto tempo está segurando a guarda
var ghost_hp := 100.0          # vida "fantasma" (barra que desce devagar)
var ghost_d := 0.0             # atraso antes da barra fantasma descer
var flash := 0.0               # piscar branco ao levar dano
var dead_t := 0.0              # tempo desde que caiu (quadros da queda)
var respawn := 0.0          # segundos ate renascer (0 = vivo)
var renascer_cargas := 0   # debuff: cargas de respawn consecutivo (aumentam o tempo)
var renascer_cargas_t := 0.0  # segundos ate as cargas expirarem (conta tambem morto)
var na_base := false           # Disputa das Runas: dentro da própria base (não perde vida nem sofre controle)
var base_tique := 0.0          # Disputa das Runas: conta o dano por estar na base inimiga
var ai_cura := false           # Disputa das Runas: bot voltando à base para se curar
var runas_capturadas := 0      # Disputa das Runas: quantas runas pegou na partida

# ---- recargas, ultimate e skills
var cd := {"b": 0.0, "q": 0.0, "e": 0.0, "s": 0.0, "r": 0.0, "p": 0.0, "f": 0.0}   # recarga de cada tecla (b = básico, s = shift, p = poção)
var cd_prev := {}              # recarga do quadro anterior (para saber quando acabou)
var chg := {}                  # cargas das skills ("cargas" no balance.json): estoque
var chg_t := {}                # tempo de recarga da próxima carga
var ult := 0.0                 # barra da ultimate (0..100)
var ult_ready := false         # ultimate cheia (aviso já mostrado)
var lock := 0.0                # tempo preso numa animação de skill (não anda nem usa outra)
var lmv := 1.0                 # quanto ainda anda durante o lock (1 = normal, 0 = parado)
var ch := 0.0                  # tempo carregando uma skill (ex.: tiro carregado)
var tiro_carregado_buf := 0.0  # Lyra: tempo restante do buffer ao soltar com carga completa
var tiro_carregado_carga := 0.0 # Lyra: fração da carga completa aguardando sair (animação/rede não engole)
var fire_antes := false        # Lyra: estado anterior do botao, para detectar soltar uma vez so
var pd := 0.0                  # esquiva perfeita: espera até poder ganhar o bônus de novo
var combo := 0                 # passo do combo do básico
var combo_t := 0.0             # tempo para continuar o combo
var seq: Array = []            # sequência de golpes programados (combos com vários acertos)
var seq_t := 0.0
var seq_left := 0.0
var seq_hit := -1.0            # em quantos segundos depois do set_sp o 1º golpe acerta (-1 = sem golpe). O boneco 3D alinha o frame de impacto aqui
var ghost_t := 0.0             # tempo até o próximo rastro (sombra) do dash
var rage_t := 0.0              # Brom transformado (Colosso de Fúria): tempo que falta
# poção e buffs de mapa
var pocao_tipo := "cura"
var agilidade_t := 0.0
var inabalavel_t := 0.0
var midas_t := 0.0            # pocao de Midas: petrificado em ouro, frame congelado
var escudo := 0.0          # vida extra da poção de escudo / buff Égide (absorve antes da vida)
var escudo_t := 0.0        # tempo restante do escudo
var buff_dano_t := 0.0     # Fúria: +dano por tempo limitado
var buff_vel_t := 0.0      # Vento: +velocidade por tempo limitado
var regen := 0.0           # Regeneração: fração da vida máx curada por segundo
var regen_t := 0.0         # tempo restante da regeneração
var mark_x := 0.0              # marca no chão (ex.: Passo Sombrio volta para cá)
var mark_y := 0.0
var mark_t := 0.0              # tempo que a marca ainda dura
var last_cast := "b"           # última skill usada (ícone no kill feed)
var aim := ""                  # skill sendo mirada (segurando Q/E/R): mostra o indicador e usa ao soltar

# ---- estados de controle (tempo restante de cada um)
var stun := 0.0                # atordoado: não faz nada
var root := 0.0                # preso: não anda, mas ataca
var frz := 0.0                 # congelado
var slow := 0.0                # lento
var slow_forca := 0.5          # quanto da velocidade a lentidão atual tira
var cold := 0.0                # acúmulo de frio (vira congelado)
var cold_t := 0.0
var congelar_cd_ate := 0.0  # gtime ate quando o frio nao acumula neste alvo (Boreas)              # tempo até o frio sumir
var status_total := {}         # id do status -> duracao total (barra em data/status_personagem.json)
var status_flash := {}         # id do status -> tempo do flash de aplicacao no chip
var reveal_t := 0.0            # bateu ou apanhou: aparece mesmo dentro da moita
var guild_tag := ""          # tag da guild, sem colchetes (nucleo/guild.gd)
var aion_forma := 0            # Aion: 0 Tecelão das Eras (distância), 1 Ponteiro do Ocaso (corpo a corpo)
var atlas_placas := 0            # Atlas: placas da passiva Placas do Firmamento (0 ate placas_max)
var atlas_parado_t := 0.0        # Atlas: tempo parado acumulando placa
var atlas_corrida_t := -1.0      # Atlas: tempo da corrida do Shift (-1 = nao esta correndo)
var atlas_rebocado = null        # Atlas: inimigo rebocado na frente durante a corrida (referencia, fora da rede)
var atlas_reboque_dist := 0.0    # Atlas: distancia ja rebocada nesta corrida
var aion_areia := 0            # Aion: Areia acumulada da passiva Última Hora (0 até areia_max)
var aion_marcador_x := 0.0     # Aion: relógio do Passo Anterior no chão, onde ele estava há 3 s
var aion_marcador_y := 0.0     # Aion: o Shift volta exatamente para este ponto
var aion_marcador_ativo := 0   # Aion: 1 = holograma visível (0 = morto ou fora de partida)
var aion_marcador_f := 0.0     # Aion: direção do holograma, a de segundos atrás
var aion_marcador_forma := 0   # Aion: forma do holograma, espada ou círculos
var aion_marcador_atacando := 0 # Aion: holograma repetindo ataque
var aion_marcado_t := 0.0      # marcado pela Última Hora do Aion: tempo que a marca ainda dura
var boreas_ritmo := 0          # Boreas: ataques básicos seguidos da passiva Ritmo Glacial (0 até ritmo_max)
var ferida := 0.0              # carta Ferro em Brasa: fração da cura que some enquanto ferida_t > 0
var ferida_t := 0.0            # quanto tempo o ferimento ainda dura
var luz_cura := 0.0            # luz do frasco da Solenne: fração a mais de toda cura enquanto luz_cura_t > 0
var luz_cura_t := 0.0
var luz_fraco := 0.0           # luz do frasco da Solenne inimiga: fração do dano causado que some enquanto luz_fraco_t > 0
var luz_fraco_t := 0.0
var boreas_ritmo_t := 0.0      # Boreas: tempo que o ritmo ainda dura sem atacar de novo
var ves_marcado_t := 0.0       # marcado pela Marca da Morte da Vesper (E): tempo que o símbolo sobre a cabeça ainda dura
var ves_marca_skin := ""       # skin de quem marcou: troca o símbolo da marca (campo "marca" em data/skins_vesper.json)
var war_impeto := 0            # Valeron: acúmulos de Ímpeto da passiva Postura de Vanguarda (0 até impeto_max)
var war_golpe_seq := 0         # Valeron: id crescente de cada ataque básico
var war_impeto_golpe := 0      # Valeron: id do básico que já consumiu o Ímpeto, para o bônus valer em todos os alvos
var gravion_laminas: Array = []   # Gravion: lâminas cravadas e voltando, [x, y, ângulo, nasceu, some, saiu] em gtime (herois/skills_gravion.gd)
var gravion_marca_ate := 0.0   # marcado pelo Retorno do Gravion: gtime em que a marca acaba
var gravion_marca_de = null    # Gravion que marcou
var tekton_obes: Array = []    # Tekton: obeliscos de pé e caindo, [x, y, hora em que toca o chão, golpes que levou] (herois/skills_tekton.gd)
var tekton_linha: Array = []   # Tekton: [acende, apaga] do Fechar a Linha, em gtime
var tekton_pir: Array = []     # Tekton: Pirâmide Celeste, [x0, y0, x1, y1, x2, y2, sobe, acaba, cantos quebrados]
var sirius_energia := 0.0      # Sirius: Energia Arcana, 0 a 100 (herois/skills_sirius.gd)
var sirius_forma := 0          # Sirius: 0 humano, 1 Raijin
var sirius_caindo := false     # Sirius: tempo demais sem acertar, a energia está caindo
var sirius_feixe: Array = []   # Raijin: Ira de Raijin, [começa a ferir, acaba], em gtime
var sirius_feixe_ang := 0.0    # Raijin: para onde o feixe aponta agora
var sirius_feixe_comp := 0.0   # Raijin: comprimento do feixe até a parede, em px
var anthares_nivel := 0        # Anthares: nível da Lâmina Acesa (herois/skills_anthares.gd)
var anthares_ate := 0.0        # Anthares: gtime em que a lâmina apaga
var anthares_marcha_ate := 0.0 # Anthares: gtime em que a Marcha do Rei acaba
var duelo_com = null           # Duelo Real: contra quem ele está em outro plano. null = no plano de todo mundo
var duelo_rei := false         # Duelo Real: foi ele que chamou
var duelo_desde := 0.0         # Duelo Real: gtime em que começou
var duelo_ate := 0.0           # Duelo Real: gtime em que a lança desce
var duelo_x := 0.0             # Duelo Real: centro do anel
var duelo_y := 0.0
var lyra_cargas := 0           # Lyra: cargas da passiva Ressonância Astral (0 até ressonancia_max)
var lyra_conjuro := 0          # Lyra: id da última conjuração disparada
var lyra_conjuro_carga := 0    # Lyra: última conjuração que já deu carga
var lyra_conjuros_carga: Array = []  # Lyra: conjurações que já deram carga, inclusive a Chuva ainda ativa
var lyra_conjuro_bonus := 0    # Lyra: conjuração ofensiva que já consumiu as cargas
var lyra_bonus_t := -1.0       # Lyra: instante do tick da Chuva que recebeu o bônus, para os ticks seguintes não repetirem

# ---- entrada (teclas e mouse deste quadro; jogador, bot ou rede preenchem)
var mx := 0.0                  # para onde quer andar (WASD)
var my := 0.0
var ax := 0.0                  # ponto mirado (mouse)
var ay := 0.0
var fire := false              # botão esquerdo segurado (básico)
var eh := false                # E segurado
var pq := false                # apertou Q neste quadro
var pe := false                # apertou E neste quadro
var pr := false                # apertou R (ultimate) neste quadro
var pf := false                # apertou C neste quadro (trocar de forma, Aion)
var ps := false                # apertou SHIFT (dash) neste quadro
var buf := {}                  # comandos guardados um instante (como o in_buf do jogador local)
var em_si := {}                # Q/E/R pedidos com ALT: caem no próprio herói (nucleo/em_si.gd)
var say := ""                  # balão de fala
var say_t := 0.0               # tempo que o balão ainda aparece

# ---- IA (bots)
var ai_t := 0.0                # relógio de decisões
var ai_sd := 1.0               # lado para onde anda em círculo
var ai_st := 0.0               # tempo até trocar o lado
var ai_fire := 0.0             # vontade de atacar
var ai_nx := 0.0               # direção de desvio
var ai_ny := 0.0
var ai_nt := 0.0               # tempo do desvio
var ai_tg = null               # alvo atual
var ai_tg_t := 0.0             # tempo até escolher outro alvo
var ai_nivel := -1             # dificuldade só deste bot (0 fácil, 1 normal, 2 difícil; -1 = a do menu)
var ai_pausa := 0.0            # pausa entre rajadas de ataque
var ai_path := PackedVector2Array()   # caminho pela grade (nucleo/bot.gd)
var ai_path_t := 0.0           # tempo até recalcular o caminho
var ai_path_alvo := Vector2.INF
var ai_linha_ok := false       # dá para ir reto até o destino? (guardado um instante)
var ai_linha_t := 0.0
var ai_linha_alvo := Vector2.INF
var ai_tiro_ok := false        # tem linha de tiro até o alvo? (guardado um instante)
var ai_tiro_t := 0.0
var ai_visto := Vector2.INF    # onde viu o alvo pela última vez
var ai_passeio := Vector2.INF  # ponto para onde anda procurando alguém
var ai_passeio_t := 0.0
var ai_chk_t := 0.0            # relógio do "estou preso?"
var runa_pedida := -1           # Disputa das Runas: runa em que ele clicou (só no anfitrião)
var runa_pedida_t := 0.0        # quanto tempo o clique ainda vale
var ai_runa := -1               # Disputa das Runas: runa que o bot escolheu
var ai_ult_pos := Vector2.INF
var ai_preso := 0
var ai_fuga := Vector2.ZERO    # direção para sair de onde encalhou
var ai_fuga_t := 0.0
var ai_lado := 1.0             # lado para contornar obstáculo
var ai_desvio := Vector2.ZERO   # direção do último desvio de obstáculo
var ai_desvio_t := 0.0         # tempo que ainda não dá meia-volta desse desvio
var ai_recua := true           # herói de longe: recua agora ou anda de lado
var ai_desv_t := 0.0           # espera até tentar desviar de outra ameaça
var ai_esquiva := Vector2.ZERO # direção para sair andando da frente de um tiro/área
var ai_esquiva_t := 0.0
var ai_retirada_t := -99.0     # > 0 = se afastando com pouca vida; negativo = tempo desde a última vez
var ai_perfil := ""            # perfil do cérebro só deste bot (data/ia_bots.json; "" = o da dificuldade)
var ai_dec := {}               # última decisão do cérebro (nucleo/bot_decisao.gd)
var ai_dec_t := 0.0            # tempo até pensar de novo
var ai_ult_t := 0.0            # há quanto tempo a ultimate está pronta

# ---- placar e estatísticas
var kills := 0
var deaths := 0
var assists := 0
var dmg_done := 0.0            # dano total causado
var dmg_by := {}               # atacante -> último momento em que causou dano (assistências)
var hit_src := ""              # skill do último golpe recebido
var dmg_src := {}              # skill -> dano total (relatório de balanceamento)

# ---- todos contra todos (cartas e zona)
var mods := {}                 # cartas: bônus somados de todas as cartas escolhidas
var cards: Array = []          # ids das cartas escolhidas
var zone_t := 0.0              # fora da zona: tempo acumulado até o próximo tick
var zone_graca_usada := false  # tolerância da primeira exposição, uma vez por rodada
var ai_zona_t := 0.0           # tempo até o bot rever a decisão da zona
var ai_zona_rumo := Vector2.ZERO  # última direção segura calculada pelo bot
var pts := 0                   # pontos da partida
var rwins := 0                 # rounds vencidos
var voltas := 0                # cartas "volta da morte" já usadas neste round
var burn_t := 0.0              # queimadura (cartas): tempo que falta
var burn_dps := 0.0            # queimadura: dano por segundo
var burn_tick := 0.0           # queimadura: tempo até o próximo dano
var burn_by = null             # queimadura: quem pôs fogo (leva o abate)
var nemesis = null             # quem te derrubou por último (carta Vingança dá dano extra nele)

# ---- boneco de treino (medidor de DPS)
var dummy := false             # é o boneco de treino
var dhits: Array = []          # [momento, dano] para o DPS
var dtotal := 0.0              # dano total recebido
var dbig := 0.0                # maior golpe
var dlast := 0.0               # último golpe
var dlast_t := -99.0           # momento do último golpe
var dhome := Vector2.ZERO      # lugar onde o boneco volta
var dojo_sim := false          # herói do simulador do Dojo (com vida e defesas reais), e não boneco de palha
var dgolpes := 0               # golpes da sequência atual
var dinicio := 0.0             # momento do primeiro golpe da sequência
var dqueda_t := -1.0           # segundos até cair na sequência atual (-1 = não caiu nela)
var dultima_queda_t := -1.0    # segundos da última queda, fica na tela a sessão toda (-1 = nunca caiu)
var dnova := true              # o próximo golpe começa uma sequência nova

# ---- rede
var peer := 0                  # partida em rede: id do PC que controla este lutador (0 = este PC ou bot)


## Nome como aparece na tela, com a tag da guild: [AOA] Saint. pname continua sem a tag.
## Está no mesmo plano que `o`? Quem está no Duelo Real do Anthares só alcança o rival, e só o rival o alcança.
func no_plano(o) -> bool:
	return duelo_com == o.duelo_com or duelo_com == o


func nome_tela() -> String:
	return GUILD.nome(guild_tag, pname)


# RefCounted não coleta ciclos. Só desvincular ao descartar o elenco inteiro.
# Quem sai antes espera em main.gd (descartar_lutador) por esse momento.
# Mantém o histórico, as estatísticas e a recarga usados na próxima rodada.
func desvincular() -> void:
	ai_tg = null
	atlas_rebocado = null
	gravion_marca_de = null
	duelo_com = null
	burn_by = null
	nemesis = null
	dmg_by = {}
	push_list = []
	ai_dec = {}
	seq = []
	# Históricos/estados transitórios de skills podem conter lutadores ou contêineres com eles.
	# O elenco já foi descartado; nenhum metadado deve sobreviver a esta operação.
	for chave in get_meta_list():
		remove_meta(chave)
