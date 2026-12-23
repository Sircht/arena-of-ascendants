# Atlas 3D: golem pesado, efeitos e sons

Pacote só do Atlas. **Não muda dano, recarga, alcance nem regra.** A identidade aprovada continua: globo do céu com anéis dourados, faixa e capa azuis, selo no peito, veios ciano, pilares e as skins Alpha e Beta. O Brom não foi tocado.

## Skills reais conferidas
Fonte: `herois/skills_atlas.gd` e `data/balance.json`.

| Tecla | O que o jogo faz | Clipe |
|---|---|---|
| Básico | Três golpes: soco (dano em 0,18 s), soco do outro braço (0,18 s) e marretada em círculo (0,34 s) | `attack_dir`, `attack_esq`, `attack_marretada` |
| Q Órbita Celeste | Área no ponto da mira que puxa por 1,6 s, começa em 0,30 s | `q` |
| E Pilares do Firmamento | Palmada em 0,32 s, quatro pilares do meio para fora, 0,07 s entre um e outro | `e` |
| R Queda do Firmamento | Canaliza 0,7 s e o céu cai no fim da área, em 1,2 s | `ult` |
| Shift Marcha do Colosso | Corrida de até 2,4 s pelo mouse, acelera, carrega o inimigo e bate | `dash`, `dash_fim` |
| Passiva | Parado, ganha placas | `idle` |

**Divergências achadas:** o texto do Shift em `balance.json` diz 3,2 s, o jogo usa 2,4 s. Animei pelos 2,4 s e não mexi no texto.

## O que mudou
**Modelo e pedras.** 113 pedras, cada uma encaixada na vizinha e presa ao osso da junta. Em todos os clipes, menos a morte (que desmonta de propósito), a pedra mais rasa continua de 5 a 8 cm para dentro da vizinha (`ferramentas/atlas/medir_juntas.py`).

**Movimento.** Corrida, giro, parada, atordoado e fim da marcha próprios. O tronco atrasa quando arranca, passa do ponto quando para e tomba para dentro da curva. Capa e faixa têm ossos próprios com atraso. Nenhum clipe passa do chão.

**Efeitos e sons, em camadas:**

| Skill | Preparação | Impacto | Saída |
|---|---|---|---|
| Socos | Rastro no punho, ronco curto | 0,18 s: meia-lua 2D, poeira, baque de pedra; estouro e lascas só em quem apanhou | Poeira some |
| Marretada | Rastro nos dois punhos, ronco mais grave | 0,34 s: rachadura, onda no raio real, lascas, tremor | Estrelas sobem |
| Q | Constelação abre no chão, globo acende | 0,30 s: órbita gira e suga estrelas e pedras até 1,9 s, som contínuo | Órbita fecha no centro com um estalo |
| E | Rastro dourado nas mãos | 0,32 s: choque dourado e fenda que corre até a parede; cada pilar tem rachadura, poeira e som no instante em que nasce | Fenda apaga |
| R | Aviso do tamanho certo, céu se abrindo, som subindo | 0,7 s: o Atlas puxa. **1,2 s: a pedra cai**, com rachadura, onda, lascas, tremor e o som mais forte dele | Estrelas sobem |
| Shift | Arranque com rachadura | Contínuo: onda na frente, poeira, pedras e ronco crescem com a velocidade; cada pé racha o chão | Choque fraco ou forte, conforme o embalo; esmagar na parede tem efeito próprio |
| Passo | | Poeira e som no quadro em que o pé toca o chão | |

A cor acompanha a skin: ciano no normal, azul claro na Alpha, vermelho na Beta, inclusive na pedra que cai no R. O quadro de cada camada está nos arquivos `qc-atlas-3d/sincronia-*.md`.

Os desenhos 2D e os 22 sons são próprios, gerados por código (`ferramentas/atlas/pecas2d.py` e `sons.py`). O Atlas não usa mais som emprestado do Brom.

**Volume.** Pico medido na mistura de cada skill: socos −6,2 dB, Q −6,5, E −9,0, R −2,1, Shift −1,0, corrida −19,5. Nenhuma passa de 0 dB.

## Erros antigos corrigidos no caminho
- O pilar do Atlas dava erro de script quando acabava, em `arena3d/jogo_base.gd`.

## Limites conhecidos
- A textura é pintada por código, não à mão.
- O pilar do E agora muda de cor com a skin: cinza-azulado no normal, pedra clara com veio azul na Alpha, pedra escura com veio vermelho na Beta. A forma é a mesma. Cores em `data/atlas_3d.json`, `pilares.variantes`. Prova: `docs/qc-atlas-3d/pilares-por-skin.jpg`. Os veios são pintados na pedra (`assets/atlas/3d/veio_pilar_*.png`, gerados por `ferramentas/atlas/veios_pilar.py`); a força da luz é `veio_brilho`. Antes e depois: `docs/qc-atlas-3d/veios-antes-depois.jpg`.
- A skin dos efeitos segue a mesma regra que já valia para o corpo e os pilares: lê o perfil do PC que roda a partida. Em rede, um convidado de Atlas aparece com a skin do anfitrião. Não mudei isso.
- Na partida com 60, os bots foram postos em volta do Atlas e mantidos vivos e o Atlas não era interrompido, para testar a tela cheia com todas as skills. É mais apertado que uma partida comum.
- Com 60 lutadores juntos, a mistura geral da gravação encosta no teto de 0 dB. É a soma de todos os heróis; o Atlas sozinho fica abaixo.
- Um convidado de verdade em rede não foi testado, só o teste automático da base.

## Provas
![Frente, lado e costas](qc-atlas-3d/vistas.jpg)

| Dojo | |
|---|---|
| Parado ![](qc-atlas-3d/dojo-idle.gif) | Corrida ![](qc-atlas-3d/dojo-corrida.gif) |
| Giro ![](qc-atlas-3d/dojo-giro.gif) | Básico ![](qc-atlas-3d/dojo-basico.gif) |
| Q ![](qc-atlas-3d/dojo-q.gif) | E ![](qc-atlas-3d/dojo-e.gif) |
| R ![](qc-atlas-3d/dojo-r.gif) | Shift ![](qc-atlas-3d/dojo-shift.gif) |

| Partida | |
|---|---|
| Alpha ![](qc-atlas-3d/partida-alpha.gif) | Beta ![](qc-atlas-3d/partida-beta.gif) |
| Dano ![](qc-atlas-3d/partida-dano.gif) | Atordoado ![](qc-atlas-3d/partida-stun.gif) |
| Morte ![](qc-atlas-3d/partida-morte.gif) | 60 lutadores ![](qc-atlas-3d/partida-60.gif) |

## Onde mexer
- Efeito, cor, volume, tempo: `data/efeitos_skill/atlas.json`
- Peso do corpo e passo: bloco `locomocao` do Atlas em `data/herois_3d.json`
- Modelo, pintura e clipes: `ferramentas/atlas/`, depois `python3 ferramentas/atlas/gerar.py`
- Gravar de novo: `ferramentas/prova_atlas.gd` e `ferramentas/prova_efeitos.gd`

## Arquivos compartilhados que mudaram
- `arena3d/peso_corpo.gd` e o bloco `locomocao` de `arena3d/heroi_visual_3d.gd` nasceram aqui e já chegaram à main junto do #210. Herói sem o bloco fica igual.
- `arena3d/jogo_base.gd`: passo no quadro do pé, conserto do pilar, cor do R pela skin.
- `ferramentas/testar.gd`: chama `teste_atlas_modelo` e `teste_atlas_efeitos`.
- Geradores antigos do Atlas só rodam com `--antigo`, para não escrever por cima do modelo novo.

## Integração
Não depende de outro PR: a base de efeitos já está na main e já foi juntada aqui.

## Asas e halo do Atlas Alpha
Peças soltas, só da skin Alpha. `atlas_alpha.glb` não foi aberto nem regravado: corpo, rosto, proporções e materiais são os aprovados. A capa que já existia continua igual; não entrou capa nem ombreira nova.

- **Asas** (`assets/atlas/3d/asas_alpha.glb`, 2.708 triângulos): braço de ouro em dois ossos, 9 penas de mármore que abrem em leque e 8 penas curtas com ponta de ouro em cada lado. Usam a mesma paleta de pedra, ouro, azul e ciano da Alpha.
- **Halo** (`assets/atlas/3d/halo_alpha.glb`, 544 triângulos): aro de ouro com oito raios e fio de luz ciano, flutuando sobre a cabeça.
- **Encaixe:** `arena3d/pecas_atlas.gd` prende as duas no osso `torso`. As asas entram nas costas por um pino de ouro, entre a capa e o ombro. O halo segue a cabeça e, quando o globo chega perto, inclina e passa por fora dele.
- **Para tirar:** apague os campos `asas` e `halo` da Alpha em `data/skins_atlas.json`.
- **Para ajustar:** quanto a asa abre em cada ação e a altura do halo ficam em `data/pecas_atlas.json`. A forma fica em `ferramentas/atlas/asas.py`.
- **Morte:** as peças encolhem e somem em 0,35 s, enquanto o corpo desmonta.

**Prova de que nada atravessa:** `ferramentas/atlas/medir_pecas.py` cruza os triângulos das peças com os do corpo em todos os clipes, com qualquer abertura das asas e com a capa balançando. Deu 0 cruzamentos. Só o pino toca a pedra das costas, de propósito. Mudou forma ou ângulo? Rode de novo.

GIFs a 60 graus em `qc-atlas-3d/asas-alpha/`: `dojo.gif`, `partida.gif`, e as imagens `quadros.jpg` e `vistas.jpg`.
