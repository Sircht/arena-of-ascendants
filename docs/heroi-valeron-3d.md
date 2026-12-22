# Valeron 3D: modelo, animação, VFX e SFX

Tudo é gerado por código. Nada depende de arte de terceiros.

| O quê | Onde mudar | Como gerar de novo |
|---|---|---|
| Corpo, capa, espada | `ferramentas/valeron/modelo.py` | `python3 ferramentas/valeron/gerar.py` |
| Cores e desenhos do tecido | `PALETA`, `CAPA_DESENHO` em `ferramentas/valeron/pintura.py` | o mesmo |
| Poses e física da capa | listas `ATK1`, `Q_`, `ULT`... em `ferramentas/valeron/animacao.py` | `gerar.py --so-clipes` (mais rápido) |
| Desenhos 2D dos efeitos | imagens do Codex (`docs/PECAS_2D_CODEX.md`); o desenho antigo por script é `ferramentas/valeron/pecas_2d.py` | `python3 ferramentas/valeron/pecas_2d.py [nome]` (grava em `_arquivo/`) |
| Sons | `ferramentas/valeron/sons.py` | `python3 ferramentas/valeron/sons.py` |
| Que efeito e som entram, e quando | `data/efeitos_skill/war.json` | não precisa gerar |
| Velocidade dos clipes, luz, impacto | bloco `war` de `data/herois_3d.json` | não precisa gerar |

Precisa de numpy, scipy, pillow, bpy (só para a sombra de contato) e ffmpeg (sons). As ferramentas de forma vêm de `ferramentas/brom/malha.py`, só leitura.

## Medidas
- 2,25 m até a ponta do cabelo, 5,9 cabeças. Espada de 1,70 m do pomo à ponta, lâmina de 1,25 m.
- 15.710 triângulos, 41 ossos, uma textura de cor e uma de brilho (2048).
- A espada é filha da mão direita e nunca muda de lugar nela. A mão da espada fica no lado `.R` do esqueleto, igual aos outros heróis.
- Corrida: 0,60 s por ciclo, passada medida em 104 px/s. No jogo (122 px/s) o clipe toca a 1,18x e o pé não escorrega.

## Clipes e skills reais
O segundo do impacto está em `data/herois_3d.json`; o jogo acerta a velocidade para esse quadro cair no instante do dano.

| Skill (`herois/skills_war.gd`) | Clipe | Leitura |
|---|---|---|
| Combo 1 | `attack` | corte de entrada, uma mão, da direita para a esquerda |
| Combo 2 | `attack2` | reverso que sobe, a outra perna entra |
| Combo 3 | `attack3` | talho de duas mãos, passo fundo |
| Q Golpe Sísmico | `q_sismico` | enrola atrás, joelho alto, desaba a lâmina no chão |
| E Guarda de Ferro | `guarda` | lâmina atravessada, mão esquerda no aço |
| R Quebra-Terra | `ult_quebra` | salto, espada para baixo, crava e fica de joelho |
| Shift Investida | `dash` | ombro na frente, espada esticada para trás |

Também há `idle`, `run`, `parar`, `hurt`, `stun` e `die`. O clipe `parar` e o bloco `locomocao` (tronco que atrasa na arrancada e tomba na curva) só funcionam com o código da branch `modelo/atlas-pacote-3d`. Sem ela são ignorados.

## Capa
A física é gravada em cada clipe: corda de 3 colunas e 4 elos, com peso, vento, corpo, pernas, saia e lâmina sólidos. Ela tem limite para não passar por cima da cabeça nem para a frente do peito. No jogo, a mola comum só acrescenta a reação a giro e freada.

## Conferir
```
godot --headless --path . -s res://ferramentas/testar.gd
xvfb-run -a godot --path . --rendering-driver opengl3 -s res://ferramentas/prova_valeron.gd -- <pasta> - vistas perto clipe:run:jogo:8
xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 -s res://ferramentas/prova_valeron_partida.gd -- <pasta> war basico,q,guarda,parry,r,shift dojo
python3 ferramentas/montar_prova_efeitos.py <pasta>
```
