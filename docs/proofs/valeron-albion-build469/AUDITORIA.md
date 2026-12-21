# Proporções do elenco — build-469 / branch de trabalho

## Base e segurança

- Base solicitada: `f636ee148920d1e2673398365ab36d865d1990d2` (build-469).
- A branch foi criada diretamente desse commit. `main` estava nesse SHA na primeira verificação.
- Branch: `codex/valeron-albion-proportions-build469`.
- Não houve merge na main.
- A câmera de gameplay está configurada em `data/camera.json`: perspectiva, inclinação 60°, largura 32 m, FOV 44°, escala global de herói 1,0. A cena `arena3d/jogo_base.gd` também documenta os mesmos defaults. O print comparativo antigo `print_camera_50_60_75.gd` inclui 60°/24 m, mas não representa o enquadramento atual de gameplay.

## Inspeção textual real feita

### Valeron / GLB

Foi lido o GLB `assets/war/3d/imperial.glb` por seu chunk JSON (arquivo binário de 2.389.588 bytes). Estrutura encontrada:
- Nó raiz `Valeron`; esqueleto `Root → hips → spine → chest → neck → head`.
- Ossos de membros: `thigh.R/L`, `shin.R/L`, `foot.R/L`, `upper_arm.R/L`, `forearm.R/L`, `hand.R/L`.
- O nó `Espada` é filho do osso `hand.R`; não é MeshInstance separado. O modelo tem uma malha `Imperial` e animações `idle`, `walk`, `run`, `dash`, `attack`, `attack2`, `attack3final`, `q_sismico`, `guarda`, `ult_quebra`, `hurt`, `die`.
- Isso prova que a arma está rigada à mão direita e que o gancho apropriado para escala é o osso/socket `Espada`, não uma malha solta. Não prova alinhamento visual de grip em cada pose; isso ainda requer Godot/viewport.

### Runtime e pacing

- `arena3d/heroi_visual_3d.gd` normaliza a altura pelo AABB de MeshInstance e `altura_corpo_geo_m`; posiciona o modelo para os pés ficarem no chão.
- O AnimationPlayer é manual e sincronizado com a simulação; crossfade normal 0,12 s e golpe 0,05 s.
- `vel_ref` ajusta playback de run; o teste `ferramentas/testes/teste_passada.gd` mede o pé de apoio no GLB e exige tolerância de 10%.
- Não alterei `vel_ref`, duração de clipes, impacto, frame data, dano, hitbox nem colisão. A mudança de escala visual não altera o deslocamento da simulação. A passada precisa ser revalidada localmente depois de mudar proporções.

## Implementação na branch

### Dados alterados

| Personagem | Antes: altura alvo | Depois: altura alvo | Régua normal |
|---|---:|---:|---|
| Valeron | 2,20 m | 2,28 m | sim |
| Daiken | 2,05 m | 2,12 m | sim |
| Nyxar / Daiken alias `dk` | 2,055 m | 2,12 m | sim |
| Vesper | 2,05 m | 2,12 m | sim |
| Lyra | 2,05 m | 2,12 m | sim |
| Thalion | 2,05 m | 2,12 m | sim |
| Atlas | 2,85 m | 2,85 m | exceção golem |
| Brom | 1,85 m | 1,85 m | exceção Colosso |
| Aion | 2,05 m | 2,05 m | exceção primordial |

A altura geométrica declarada `altura_corpo_geo_m` não foi alterada. As alturas da tabela são alvos de normalização, não medições independentes de bounding box pós-importação.

### Fatores ósseos configurados

Para os seis personagens normais, `proporcoes_albion.ossos` aplica fatores locais sem copiar arte/asset de Albion:
- cabeça: 1,04 nos três eixos;
- tronco: 1,05 / 0,99 / 1,05;
- pernas: 0,95 nos três eixos;
- mãos: aproximadamente 1,10–1,12;
- pés: aproximadamente 1,10–1,12, com pequena variação vertical.

Atlas, Brom e Aion têm `ativo=false` e uma razão de exceção explícita. A rotina procura ossos semânticos por nome e reaplica os fatores depois do avanço do AnimationPlayer. Se o rig não tiver nomes reconhecíveis, emite warning em vez de inventar uma deformação.

### Valeron: espada

- Configuração: `data/herois_3d.json → war.arma_visual.escala = 1.10`.
- A inspeção do GLB confirmou `Espada` como osso filho de `hand.R`; a rotina escala esse osso, preservando a hierarquia animada do grip.
- Offset de posição/rotação fica em zero, pois não há prova visual suficiente para justificar deslocamento arbitrário.
- **Importante:** 110% é o fator configurado no osso, não uma medida visual comprovada da lâmina; comprimento projetado e contato mão/empunhadura precisam de validação no Godot.

### Antes/depois realmente aplicado

| Parâmetro | Antes | Depois |
|---|---:|---:|
| Valeron altura alvo | 2,20 m | 2,28 m |
| Demais normais (alvo típico) | 2,05 m | 2,12 m |
| Cabeça | sem régua dedicada | 1,04× |
| Tronco | sem régua dedicada | 1,05× / 0,99× / 1,05× |
| Pernas | sem régua dedicada | 0,95× |
| Mãos | sem régua dedicada | 1,10–1,12× |
| Pés | sem régua dedicada | 1,10–1,12× |
| Espada Valeron (osso Espada) | 1,00× | 1,10× |
| Câmera de gameplay | 60° / 32 m | mantida 60° / 32 m |
| `vel_ref` e tempos de golpe | valores build-469 | sem alteração |
| Hitbox / colisão | valores build-469 | sem alteração |

Os fatores são escalas locais de ossos, não remodelagem de topologia. Podem variar no efeito final conforme hierarquia e rig de cada GLB.

## Provas reproduzíveis

Foi adicionado `ferramentas/prova_regua_albion.gd`. Com Godot 4.7+ instalado e assets importados:

```bash
godot --path . -s res://ferramentas/prova_regua_albion.gd -- user://provas-valeron-albion
```

Gera:
- `lineup_elenco_60deg.png`: lineup dos oito modelos configurados, idle, mesmo viewport/câmera 60°, nomes e marcações de régua.
- `comparacao_valeron_60deg.png`: Valeron, Daiken, Atlas, Aion e Vesper no mesmo viewport e câmera.

A régua no script é uma escala visual comum; não é um relatório de medidas automáticas de bounding box. Para medições exatas, capturar AABB de cada instância depois de importar os GLBs e registrar em pixels/metragem.

### Dojo e partida

O script de lineup não substitui a gravação de gameplay. Para gerar prova real local:
1. Abrir Dojo pelo modo treino e posicionar Valeron com idle/corrida/ataque em sequência, sem trocar câmera ou zoom.
2. Gravar a janela em 60 fps (OBS ou captura do sistema) e exportar GIF com FFmpeg, por exemplo:

```bash
ffmpeg -i valeron-dojo-60fps.mp4 -vf "fps=15,scale=960:-1:flags=lanczos" -loop 0 docs/proofs/valeron-albion-build469/valeron-dojo.gif
```

3. Para prova em partida, executar a cena de jogo com câmera padrão e gravar uma luta real; exportar print PNG e/ou GIF no mesmo diretório.
4. Conferir visualmente grip em idle, run, attack, retorno e mão/dedos. Não aceitar a prova apenas pela presença da espada.

## Testes e limitações

**Não executados neste ambiente:** Godot headless, Blender, `ferramentas/testar.bat`, `ferramentas/testes/teste_visual_3d.gd`, `ferramentas/testes/teste_passada.gd`, captura real do Dojo e partida. O conector GitHub usado aqui só expõe operações de texto/JSON e não fornece terminal para rodar o engine. Nenhum resultado de teste é declarado como aprovado.

**Ainda depende de Godot/Blender:**
- confirmar nomes de ossos em todos os GLBs (só o GLB do Valeron foi inspecionado estruturalmente);
- validar se a escala óssea fica natural em todos os rigs e animações;
- confirmar comprimento projetado da espada 110% e ausência de clipping/flutuação;
- medir bounding boxes, largura, proporções e dimensões de mãos/pés;
- revisar foot sliding e stride após a alteração;
- confirmar hitboxes/colisores visualmente, apesar de não terem sido alterados;
- produzir os arquivos PNG/GIF finais e anexá-los nesta pasta.

## Commits da branch

- `e3e8f84b8fba2928a4e4b2d87d178f196b1da173` — auditoria inicial.
- `4227d933180e9667e23e070cb0535eaa0c932af2` — dados de proporções e alvos de altura.
- `5b13a32631e3e1e0196db6ec4d6fa2236df1923d` — aplicação da régua e arma configurável.
- `0c8fe3fb9427d0e2d6b916904e17bb9d2e3c11e7` — apontar a espada Valeron ao osso rigado.
- `f30d66a8160e6ff4127fcbe4030cc8a9e19d3502` — escala de arma pelo socket/ossos.
- `bfbbbc5fa6feb9a2219791e71a699d544cbd19f8` — moderar fatores acumulados de tronco/pernas.
- `82e787eff883ea28b740052285da4326c130c6a0` — gerador de lineup/comparação 60°.
- `e0e5bf058f2bd35c7fda9b407ab2d145b0c79a3a` — reaplicar proporções depois do avanço dos clipes.

## Integração

Muse: checkout da branch `codex/valeron-albion-proportions-build469`, rodar o script de lineup e a suíte, revisar os rigs e a arma no viewport, anexar as provas e só então propor integração. Não fazer merge direto na main. Rebase/integração sobre commits posteriores deve ser revisado manualmente.
