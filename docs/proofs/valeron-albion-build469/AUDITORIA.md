# Auditoria de proporções — build-469 (base f636ee1)

**Estado desta entrega: auditoria de base e plano reproduzível; não é uma remodelagem aprovada.**
Esta branch foi criada diretamente de `f636ee148920d1e2673398365ab36d865d1990d2`, que era o HEAD de `main` no momento da verificação. Não houve avanço de `main` em relação ao SHA solicitado.

## Limites da execução neste ambiente

A conexão GitHub disponível permite ler e escrever arquivos textuais e criar refs/commits, mas não disponibiliza checkout/terminal Godot/Blender nem leitura binária dos GLBs. Portanto, não foi possível:
- medir bounding boxes reais, dimensões projetadas, proporção cabeça/tronco/pernas, mãos/pés ou comprimento de espada dentro dos GLBs;
- inspecionar visualmente rig, origem/pés, colisores, grip e poses de idle/run/ataque;
- editar/exportar modelos GLB e texturas;
- abrir o Dojo ou uma partida real, nem gerar capturas/GIFs verificáveis;
- executar `ferramentas/testar.bat`, Godot headless ou validação de assets.

Nenhuma medida geométrica, teste, imagem ou GIF é alegado como executado. Não foram adicionados arquivos de prova fictícios. A alteração visual foi deliberadamente bloqueada em vez de inventar dimensões ou sobrescrever arte.

## Base confirmada

- Repositório: `Sircht/arena-of-ascendants`
- `main` no momento da verificação: `f636ee148920d1e2673398365ab36d865d1990d2`
- SHA completo corresponde ao prefixo solicitado `f636ee1`.
- Branch de trabalho: `codex/valeron-albion-proportions-build469`, criada a partir desse SHA.
- O commit de base já contém o modelo `assets/war/3d/imperial.glb` configurado para Valeron (`war`), com alvo de altura `2.2 m`, altura geométrica declarada `2.0 m` e `vel_ref=90`. O modelo anterior `assets/war/3d/valeron.glb` continua no repositório.
- O código declara `PPM=24 px/m` em `arena3d/heroi_visual_3d.gd`. A documentação de câmera no JSON descreve consenso 50°/26 m; o pedido atual exige 60°, que ainda precisa ser medido no viewport de prova. A câmera do jogo documentada em `arena3d/HEROIS_3D.md` é 38°/12,5 m. Não tratar essas três condições como equivalentes.

## Medidas que podem ser extraídas sem abrir os GLBs

Os números abaixo são **alvos/configuração**, não alturas medidas no binário nem pixels de captura. `altura_corpo_geo_m` é o valor de geometria declarado usado pelo normalizador; não equivale a bounding box independente validada.

| Personagem | Modelo configurado | Alvo altura (m) | Altura geométrica declarada (m) | Categoria |
|---|---|---:|---:|---|
| Valeron (`war`) | `assets/war/3d/imperial.glb` | 2,200 | 2,000 | normal |
| Daiken (`daiken`) | `assets/daiken/3d/daiken.glb` | 2,050 | 3,054 | normal |
| Atlas (`atlas`) | `assets/atlas/3d/atlas.glb` | 2,850 | 2,000 | exceção: golem |
| Aion (`aion`) | `assets/aion/3d/aion.glb` | 2,050 | 1,800 | exceção: primordial |
| Vesper (`ves`) | `assets/ves/3d/vesper.glb` | 2,050 | 2,023 | normal |
| Lyra (`arc`) | `assets/arc/3d/lyra.glb` | 2,050 | 1,706 | normal, feminina |
| Thalion (`mag`) | `assets/mag/3d/thalion.glb` | 2,050 | 1,801 | normal |
| Brom (`brom`) | `assets/brom/3d/brom.glb` | 1,850 | 1,502 | exceção: Colosso |

Não existe evidência suficiente nesta interface para preencher antes/depois de largura, cabeça/tronco/pernas, mãos/pés ou espada. Esses campos permanecem **não medidos**. A configuração atual também indica que o Daiken tem uma geometria alta (balde) e que a normalização deve usar 3,054 m para não o renderizar gigante; não reduzir esse valor sem validação visual.

## Regras de direção a aplicar no checkout Godot/Blender

1. Usar uma câmera ortográfica fixa de 60°, mesma distância, FOV/size, resolução, iluminação e linha de chão para todos os modelos. Não comparar capturas com enquadramentos diferentes.
2. Aplicar régua visual à silhueta: cabeça marcante sem caricatura, tronco largo, pernas curtas e robustas, mãos/pés ampliados e volumes simples. Não copiar assets/arte/texturas de Albion.
3. Aplicar a régua apenas a personagens normais: Valeron, Daiken, Vesper, Lyra e Thalion. Preservar identidade, cabelo, cores, arma e leitura de classe.
4. Manter Atlas (golem), Brom/Colosso e Aion (primordial) com proporção própria; só corrigir escala/legibilidade se a inspeção mostrar quebra.
5. Valeron: verificar espada em 110% do comprimento medido no GLB base; manter o osso/parent de grip, conferir mão e dedos em idle, run, ataque e retorno. Não alterar frame data, hit timing ou balanceamento por estética.
6. Recalibrar `vel_ref` apenas com teste de passada em pé de apoio. A escala do modelo não deve alterar velocidade da simulação nem causar foot sliding.
7. Recalcular colisão/hitbox somente se a mudança de escala afetar a área corporal relevante; registrar dimensões e justificativa antes/depois. Não alterar IDs, classes, nomes de clipes nem referências existentes.

## Procedimento reproduzível para completar as provas

Executar no checkout local da branch, com Godot 4.7.x e dependências do projeto instaladas:

1. Rodar `ferramentas/testar.bat` (Windows) ou `godot --headless --path . -s res://ferramentas/testar.gd`. Guardar stdout completo e código de saída.
2. Rodar os testes de passada existentes, incluindo `ferramentas/testes/teste_passada.gd` e `ferramentas/testes/teste_visual_3d.gd`, no harness adotado pelo projeto.
3. Criar captura de lineup com todos os modelos GLB configurados e a mesma câmera 60°, pés alinhados, nomes e régua; registrar também a lista de heróis que continuam em sprite.
4. Capturar comparação Valeron/Daiken/Atlas/Aion/Vesper antes e depois com os mesmos parâmetros e escala de viewport.
5. No Dojo, capturar sequência contínua idle → corrida → ataque → recuperação; conferir grip frame a frame e exportar GIF.
6. Capturar partida real com a câmera de gameplay e salvar print/GIF.
7. Preencher tabela geométrica com bounding box do GLB (metros), dimensões projetadas (px), razão cabeça/altura, tronco/altura, pernas/altura, largura de mão/pé e espada. Para espada, usar a distância entre extremos da lâmina, excluindo efeitos.
8. Salvar os arquivos em `docs/proofs/valeron-albion-build469/` e substituir este relatório por resultados efetivamente observados.

## Estado dos itens solicitados

| Item | Estado |
|---|---|
| Confirmação do commit-base | concluído |
| Auditoria de configuração declarada | concluída |
| Inspeção geométrica/visual dos GLBs | bloqueada: requer Godot/Blender local |
| Remodelagem Albion-like do elenco | não executada |
| Espada Valeron 110% e grip | não executado |
| Captura lineup/comparação/Dojo/partida | não executada |
| Suíte e validação de assets | não executadas neste ambiente |

## Integração

Não fazer merge automático. O Muse deve primeiro abrir esta branch no checkout local, completar a inspeção e remodelagem, rodar a suíte e anexar as provas reais. Depois, revisar o diff contra o SHA base `f636ee148920d1e2673398365ab36d865d1990d2` e integrar manualmente apenas após aprovação. Não rebasear sobre trabalho posterior sem revisar os conflitos e a diferença de base.
