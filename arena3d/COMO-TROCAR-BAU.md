# Como trocar a arca de cartas 3D

A arca que cai na Ascensão tem quatro partes, cada uma no seu arquivo:

| O quê | Onde |
|---|---|
| O que pode vir dentro, por qualidade | `data/bau_loot.json` |
| Quando cai, quanto demora para abrir, tamanho do anel | `data/cartas.json`, `config`, campos `bau_*` e `chance_bau` |
| Cor e força da luz, tempos, ângulo da tampa | `data/bau_3d.json` |
| Forma e pintura | `ferramentas/blender/bau_cartas.py` |

## O que vem dentro

`data/bau_loot.json` tem uma tabela para cada qualidade: `comum`, `rara`, `lendaria` e `maldita`.

- `peso` e `peso_por_rodada`: quanto essa qualidade aparece quando a arca cai.
- `a_partir_da_rodada`: antes dela, essa qualidade não cai.
- `cartas`: quantas cartas a arca dá.
- `itens`: o que pode sair. As chances de cada tabela somam 100.
  - `{"raridade": "rara", "chance": 30}`: qualquer carta dessa raridade.
  - `{"carta": "ima_de_ouro", "chance": 5}`: uma carta certa, pelo id em `data/cartas.json`.

Carta que não serve para o herói, ou que já está no nível máximo, dá lugar a outro item da mesma tabela.

## A luz

Fechada, a arca acende os sinais de leve na cor da **qualidade** dela. Aberta, tudo acende na cor da
**raridade do que veio**. As duas usam as cores de `raridades` em `data/bau_3d.json`:

- `cor`: a cor da luz, dos sinais, da carta e das partículas.
- `halo`: força da luz em volta. `raios`: feixes (só a lendária usa).
- `particulas`, `sobe`, `gira`: quantidade, velocidade (negativo desce pela borda) e rodopio.
- `pulsa`: tremida da luz. `dura_s`: tempo que a arca fica aberta.

`brilho_fechado`, `brilho_abrindo` e `brilho_aberto` valem para todas. Para esconder a pista de qualidade,
use `"brilho_fechado": 0`.

## A forma

Mude `ferramentas/blender/bau_cartas.py` e rode `python3 ferramentas/blender/bau_cartas.py`. Se mudar a altura
ou o fundo da arca, copie a `dobradica_m` que o script mostra para `data/bau_3d.json`.

Depois rode `ferramentas/testar.bat` procurando TUDO OK. Fotos: `ferramentas/print_bau_3d.gd`.
