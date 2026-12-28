# Arquitetura (v51)

## Visão geral
```
main.gd  (loop de 30 passos/s, telas, física, bot, entrada)
  ├── herois/herois.gd ──> herois/skills_<classe>.gd     act(g, m): decide e usa as skills
  │                           └── g.add_area / g.shoot ──> áreas e projéteis (main.gd)
  │                                                          └── g.dmg / g.cc ──> combate/combate.gd (REGRA)
  │                                                                                  └── combate/impacto.gd (EFEITO)
  ├── nucleo/lutador.gd      dados de um lutador (vida, recargas, estados, placar)
  ├── nucleo/bot.gd          IA dos bots: alvo, caminho (A*), mira, desvio, skills (dificuldade em balance.json -> "bots"); previsão usa velocidade atual, sem ler input futuro
  │     ├── nucleo/bot_estado.gd   o que o bot enxerga: vida, recargas, zona, buffs, inimigos e aliados perto
  │     └── nucleo/bot_decisao.gd  o que ele resolve fazer (não toca no jogo); números em data/ia_bots.json
  ├── nucleo/zone_manager.gd zona segura circular: centro fixo, fases, raio, dano percentual e ponto seguro dos bots
  ├── nucleo/guild.gd       guild da conta: a tag aparece antes do nome ([AOA] Saint) ──> servidor em supabase/guild.sql; guia em docs/GUILD.md
  ├── nucleo/emotes.gd      roda de emotes (segurar T): 6 emoções, balão acima da cabeça, números em data/emotes.json
  ├── rede/net.gd            anfitrião simula; convidado manda teclas  ──> rede/validacao.gd
  ├── interface/*.gd         telas e HUD (só desenham e chamam main.gd)
  │     ├── interface/ui_config.gd   lista única de configurações (hub, menu do ESC e aba do Dojo) ──> data/configuracoes.json
  │     └── interface/idioma.gd   tradução na hora de desenhar (UI.text/title/botões) ──> data/idioma_en.json
  │     └── interface/tela_login.gd  login modular: peças em assets/interface/login/, números em data/login_layout.json, textos em data/textos_login.json
  │     └── interface/tela_modular.gd  base das telas modulares (layout e textos em data/, peças em assets/interface/<tela>/)
  │           ├── tela_selecao.gd     seleção de herói da sala 1x1/3x3 (só mostra; regra em rede/selecao_herois.gd)
  │           ├── tela_versus.gd      única tela de loading da partida (Ascensão, sala, duelo e Dojo): foto real do mapa, cartões e progresso real
  │           │     ├── nucleo/carregamento_partida.gd  contador: tarefas prontas / total, a única fonte da barra
  │           │     ├── nucleo/dados_loading.gd         mapa, modo, objetivo e jogadores que aparecem na tela
  │           │     └── arena3d/preaquecimento.gd       ensaio atrás da tela: mapa, heróis e skills desta partida desenhados uma vez
  │           └── tela_fim_partida.gd VITÓRIA/DERROTA/EMPATE com MVP, lê o boletim; CONTINUAR -> ui_pos_partida.gd
  ├── mundo/*.gd             chão, atmosfera, fx (partículas), sfx (sons)
  ├── nucleo/efeitos_skill.gd  relógio dos efeitos de skill em camadas (VFX + SFX) ──> data/efeitos_skill/<heroi>.json; desenho em arena3d/vfx_camadas_3d.gd; guia em docs/EFEITOS_SKILL.md
  └── data/*.json            todos os números e conteúdos
```

## Pastas e donos
| Pasta | Dono | O que tem |
|---|---|---|
| `main.gd`, `nucleo/` | arquitetura / movimento | loop, estados de partida, movimento, câmera, física, bot, regras das cartas (`nucleo/cartas.gd`), zona segura (`nucleo/zone_manager.gd`, dano aplicado por `main.gd` via combate) |
| `combate/` | combate | dano, bloqueio, parry, esquiva, armadura, controle (atordoar, congelar, prender), morte, K/D/A |
| `herois/`, `assets/<classe>/` | heróis | heróis, skills, sprites, lista única de heróis |
| `rede/` | rede | lobby, partida em rede, snapshot, validação |
| `interface/` | interface | menus, hub, HUD, placar, seleção |
| `ferramentas/` | testes | `testar.gd`, `testes/`, balanceamento |
| `data/` | todos (cada um no seu bloco) | números e conteúdo |

## Interfaces (contratos que não podem quebrar)

### Herói (`herois/skills_<classe>.gd`)
- `static func act(g, m) -> void` — chamado todo passo. Leia `m.fire` (botão esquerdo), `m.pq / m.pe / m.pr / m.ps` (Q, E, R, SHIFT apertados), `m.cd["b"|"q"|"e"|"r"|"s"]` (recargas).
- `static func shift(g, m, a: float) -> void` — dash.
- Pode usar: `g.sk(m, "q")` (números do balance.json), `g.add_area({...})`, `g.shoot(m, S, ângulo)`, `g.spawn_proj(...)`, `g.dmg(alvo, n, m, {...})`, `g.cc(alvo, "stun", s)`, `g.set_sp(m, quadros, tempo)`, `g.cur(m, distância)`, `g.ult_ready(m)`, `g.spend_ult(m)`, `g.enemies(m)`, `g.fx.*`, `g.sfx.play(...)`.
- Registro: `herois/herois.gd` (`LISTA`, `SKILLS`, `DADOS`, `QUADROS`, `ALTURA_REF`).

### Combate (`combate/combate.gd`, só `static func`)
- `dano(g, alvo, valor, atacante, opcoes = {}) -> {aplicado, esquiva, bloqueado, parry, morreu}`
  - `opcoes`: `src` (b/q/e/r/s), `stun`, `slow`, `cold`, `kb` + `ka` (empurrão e ângulo), `snd`, `dot`.
- `controle(g, alvo, "stun"|"frz"|"root", duração)`, `frio(g, alvo, n)`, `morte(g, alvo, atacante)`.
- `main.gd` mantém `dmg()`, `cc()`, `add_cold()`, `on_death()` como atalhos para estas funções.
- **Regra** fica em `combate.gd`; **efeito** (números na tela, faíscas, som, hitstop, tremor) fica em `impacto.gd`.

### Boneco 3D (`arena3d/heroi_visual_3d.gd` + `data/herois_3d.json`)
- Só desenha: lê o `Fighter` e escolhe o clipe do GLB. Nunca causa dano nem muda estado.
- `m.seq_hit`: o `main.gd` guarda quando o 1º golpe do `set_sp` acerta (`delay` da área; 0 no projétil); o clipe é acelerado/freado para o frame de impacto cair ali. Detalhes e passo a passo em `arena3d/HEROIS_3D.md`.
- Herói sem GLB no JSON continua em sprite.

### Lutador (`nucleo/lutador.gd`)
- Só dados. Em `main.gd` ele se chama `Fighter` (`const Fighter := preload(...)`). A rede copia os campos pela lista de propriedades, então **campo novo entra automaticamente no snapshot**.

### Rede (`rede/net.gd` + `rede/validacao.gd`)
- Convidado → anfitrião: `c_input([mx, my, ax, ay, fire, eh], n)` (n = número do comando, para a previsão), `c_press(tecla)` (`q*`, `e*`, `r*` = com ALT, no próprio herói), `c_set(chave, valor)`, `c_chat(texto)`, `c_hello(info)`, `c_emote(id)` (roda do T, antispam no anfitrião, balão vai no snapshot).
- Anfitrião → convidados: `h_lobby`, `h_start`, `h_snap` (estado comprimido), `h_end`.
- **Seleção de heróis (1x1 e 3x3 na sala):** COMEÇAR abre a seleção (estado `selecao`). Convidado → anfitrião: `c_sel_olhar(cls)`, `c_sel_confirmar(cls)`. Anfitrião → cada convidado: `h_selecao` (só o time dele), `h_sel_aviso(código)` (ex.: `repetido`, só para quem tentou), `h_sel_cancelar`. A regra (herói confirmado por aliado fica bloqueado; pedidos tratados em ordem de chegada; bots escolhem por último sem repetir) fica em `rede/selecao_herois.gd`. Quando acaba, o `start()` monta a partida com as escolhas.
- **Carregamento versus:** cada PC manda `c_carga(fração)` (só sobe, 0..1) e o anfitrião repassa `h_carga` para todos. A partida começa quando todos chegaram a 100% (ou no tempo máximo de `data/versus_layout.json`).
- Tudo que chega passa por `validacao.gd`: `limpar_entrada`, `limpar_seq`, `pode_apertar` (12/s), `escolha_valida`, `limpar_texto`.
- Tudo que chega passa por `validacao.gd`: `limpar_entrada`, `limpar_seq`, `pode_apertar` (12/s), `escolha_valida`, `limpar_texto`, `limpar_emote` + `pode_emotar`.
- **Skins:** cada PC manda as que tem equipadas por herói (`skins` em `my_info`/`c_visual`), `validacao.limpar_skins` só deixa passar o que existe em `data/skins_*.json`, e o anfitrião põe a do herói escolhido no `roster` (`skin`) e no lutador (`skin_eq`). Quem desenha pergunta sempre a `skins_heroi.na_luta(g, m)`, nunca ao perfil deste PC. Prova com três cópias: `ferramentas/teste_lan_skins.gd`.
- O convidado **nunca** decide dano, recarga, posição ou resultado.
- **Previsão de movimento:** o convidado anda com o próprio herói na hora (`passo_previsto`, que usa `main.andar` + `main.colidir_cenario` + `clamp_arena`, as mesmas da simulação). O `h_snap` traz `ack` (último comando usado de cada lutador); o convidado parte da posição oficial, refaz os comandos depois dele e a diferença some aos poucos (`PREV_SUAVE`). Dash, atordoado, congelado e morto ficam só com o anfitrião. A posição na tela é só desenho: o anfitrião continua decidindo onde o herói está.

### Testes (`ferramentas/testar.gd`)
- Carrega todos os scripts, confere `data/balance.json` e os mapas, roda partidas bot x bot em todos os mapas e modos, o mercado, e `testes/teste_combate.gd` + `testes/teste_rede.gd` + `testes/teste_previsao.gd`. Resultado: **TUDO OK** ou a lista do que quebrou.

## Telemetria
`addons/glitchless` (autoload `Glitchless`) + `nucleo/telemetria.gd`. Ganchos `TEL.*` em `main.gd` (`_ready`, `refresh_profile`, `begin`, `finish_match`), `rede/net.gd` e `nucleo/mercado.gd`. Não remova.

## Pontos conhecidos para melhorar
- `main.gd` ainda tem ~5.200 linhas: próximos candidatos a módulo são projéteis/áreas (`step_proj`, `step_areas`) e desenho (`_draw`). O bot já saiu para `nucleo/bot.gd` (`run_ai`/`ai_target` em `main.gd` só repassam).
- A lista de heróis ainda se repete em algumas telas (cores, descrições, poses): veja `COMO_MODIFICAR.md`.
- Fúria do Brom (`rage_t`) só altera o dano quando o alvo tem cartas (modo todos contra todos). Parece bug; confirmar com o dono antes de mudar.
