# Áudio completo — Arena of Ascendants

Pacote gerado a partir do documento de áudio (11/12/2026, ~220 sons
+ 9 músicas), no estilo aprovado: limpo, curto, seco, transiente
claro, identidade por elemento, reverb de sala pequeno, sem saturação.

## Contagem

- `assets/sfx/`: **501 .ogg** (349 mono posicionais/combate/heróis/vozes +
  152 estéreo UI/ambiente/stingers; inclui variações `_1.._5`)
  - 149 do pacote P1 aprovado (impactos, menu/cartas com nomes exatos do
    código, base por herói, prefixos `war_/arc_/mag_/dk_/brom_/ves_`)
  - 101 UI/progressão/seleção/cidade/cartas/HUD/pings/treino/fim de partida
  - 106 heróis (variações por skill, passos por herói) + combate geral
  - 65 zona/buffs/eventos/ambiente/biomas/passos por chão
  - 80 vozes sem palavras (66) + stingers de narrador (14)
- `assets/musica/`: **9 .ogg** estéreo com motivo central recorrente
  D4–F4–A4–G4–F4 (Ré dórico): tema_principal 75s, tema_calmo 73s, selecao 61s,
  combate 73s, combate_final 59s, cidade 76s, mercado 58s (loops limpos,
  durações reduzidas dos 1:30–3:00 do doc para ~60–75s), vitoria 7,2s e
  derrota 6,8s (jingles sem loop).

## Loops (emenda limpa por crossfade)

Ambientes de 60s estéreo: `amb_ceu, amb_floresta, amb_deserto, amb_gelo,
amb_vulcao, amb_cidade`. Demais: `heart, charge, rain, portal_fila, bau_loop,
xp_sobe, zona_fecha, zona_borda, zona_fora, zona_final, buff_loop,
lua_sangue_loop, mag_nevasca_loop, dk_marca_loop, ves_invisivel,
cachoeira_agua, cachoeira_areia, cachoeira_lava, braseiro_deserto,
braseiro_gelo, tocha_loop, estandarte_loop, fonte_loop` e as 7 músicas de loop.

## Verificação

510 arquivos decodificados e medidos: nenhum clipando (pico máximo 0,89 após
redução de ganho em 11 arquivos mono do P1 que somavam acima disso), nenhum
silencioso (RMS mínimo 0,021), todos Vorbis 44,1 kHz. Música com pico ≤0,62,
ambientes com pico ~0,34. Validação numérica — timbre final pede o ouvido do
Christopher no jogo.

## Precisa de gancho novo no código (sons "novo" do documento)

Copiar para `assets/sfx/` já substitui os nomes que o `mundo/sfx.gd` chama
(hover, click, hit, swing, parry, card_legend, shot, frost, orb, blackhole,
pocao_cura etc.). Os demais precisam de chamada/mapeamento novo, em especial:

- UI/progressão: aba, slider, notificacao, splash, digitar, login_ok/erro/trava,
  fila_entra/sai, partida_achada, maestria_sobe (+por herói), conquista,
  titulo_equipa, missao_ok, material/material_raro, venda, forja_item,
  apresenta_<classe>, modo, time, sala_entra/sai, interagir, portal_fila,
  emote_*, carta_comum/rara/rerola/combo, bau_loop, contagem, match_point,
  tempo_30, tempo_tique, evento_* (10), escudo_quebra, skill_pronta/nao,
  furia_cheia, assist, aliado_cai, morte, renascer_tique, placar,
  ping_atacar/caminho/ajuda/sumiu/roda, boneco_*, adm, fim_partida, mvp,
  xp_sobe, jogar_denovo, rede_caiu, pausa.
- Heróis: todos os prefixos `war_/arc_/mag_/dk_/brom_/ves_` por skill (incl.
  preparos `war_sismico_prep`, impactos `arc_flecha_hit`, `mag_frio`,
  `dk_corrente_puxa`, `ves_costas/ponto/explosao/executa`), passos
  `passo_<classe>` e estados lento/queima/empurrao/bate_parede/imparavel/
  invencivel/cura/projetil_bloqueia/carta_explode/bomba_tique.
- Zona/buffs/ambiente: zona_fecha/borda/fora/dano/final, buff_*, pocao_pronta,
  meteoro_impacto, trovao, lua_sangue_loop, amb_* e pontuais de bioma
  (cachoeira_*, brilho_cristal, nuvem_passa, folhas_rajada, vagalume,
  areia_rajada, braseiro_*, gelo_estala, lava_bolha, erupcao, tocha_loop,
  estandarte_loop, fonte_loop, prop_quebra), passo_chao_*.
- Vozes/narrador: voz_<classe>_dor/morte/ult/abate/select, round_1..6/final/
  prorrogacao, primeiro_sangue, sequencia_2/3/4, voz_vitoria/derrota.
- Música: selecao, combate, combate_final, cidade, mercado, vitoria, derrota
  em `assets/musica/` (tema_principal/tema_calmo substituem as atuais).

## Ressalvas

- Voz falada de verdade (frases de herói, narrador falando) não existe:
  vozes são grunhidos/gritos/respirações sintetizados e o narrador é stinger
  instrumental, como o próprio documento sugere para esta etapa.
- Música de bioma (camadas P3 sobre o combate) não foi gerada como faixa
  separada; os ambientes por bioma cobrem a identidade de cada mapa.
- Scripts de geração em `scripts/` (ui, herois, ambiente, musica, vozes),
  usando o motor de `../audio-p1/engine.py`.

## Christopher (passos e skills)

Fontes fornecidas pelo Christopher para uso no jogo, sem credito nem royalties. Cortes individuais masterizados (fade curto, limiter, pico de passos entre -12 e -10 dB): jardim/grama, deserto/areia (terra), gelo e lava (cascalho modulado), pedra (geral + cascalho) e madeira. Som no contato do pe (pisou), sincronizado com a corrida, fallback sintetizado, volume discreto (-18 dB). Skills: whoosh de fogo no Q da Vorana, gelo no Q do Boreas, arco curto no basico da Lyra e arco longo no Q, cortados com compressor e limiter.


## Confirmacao de parry (`parry_confirmacao`)

'
        '- Fonte aprovada por Christopher: `03-espada-basico.mp3` - "Fantasy Game Sword Cut", Pixabay: https://pixabay.com/sound-effects/film-special-effects-fantasy-game-sword-cut-339824/
'
        '- Licenca: Pixabay Content License (uso comercial permitido; credito nao obrigatorio). Proveniencia registrada aqui por rastreabilidade, sem atribuicao obrigatoria no jogo.
'
        '- Processamento: corte de silencio nas pontas, teto de 1,10 s, highpass 70 Hz, loudnorm I=-15 LUFS / TP=-2,0 dB, fade-out de 80 ms, OGG Vorbis 44,1 kHz em `assets/sfx/parry_confirmacao.ogg`.
'
        '- Evento: toca somente no acerto confirmado do parry/defesa (`combate/combate.gd`: `res["parry"]` dentro da janela `blk_t` frontal -> `IMPACTO.parry`, receita `war/e_parry`). Nao toca no cast da Guarda de Ferro (`e_guard`/`guard`) nem no ataque basico (`swing`/`hit`).
'
        '- Variacao discreta por dados em `data/audio.json` (`variacao_sons.parry_confirmacao`): pitch 0,97-1,03 e volume +/-0,8 dB, aplicados em `mundo/sfx.gd`.
