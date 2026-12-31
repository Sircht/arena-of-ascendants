# Magnus — Kit completo V5
Kit V5 integrado ao combate em 31/12/2026 por ordem do Christopher, a partir do estudo, AoA, 31/12/2026. Godot 4.8 Compatibility, render real X11/llvmpipe; o projeto principal declara Godot 4.7. Modelo e animações originais do Magnus/Brom.
Fontes conferidas: main do Sircht/arena-of-ascendants, documentação e herois/skills_brom.gd no commit 7d23c76d7e14ae0b49b574ea114ecb3abeb1d259, data/balance.json. Escala 24 px/m.

## Kit
- B1 0,10 s, 3 m, cone 120°: rastro real do martelo e fagulhas, sem cratera.
- B2 0,14 s, cone de 3,5 m/150°: arco pesado e cratera visual local de 2,25 m, sem representar a hitbox completa.
- Q 0,35 s, raio 5,625 m, centro 1 m à frente: malha quebrada, magma, Poeira e debris. Sem salto.
- E instantâneo, raio 6,667 m, duração 3,2 s de imparável: pressão/poeira no chão, brasa vertical no corpo. Sem dano, sem martelada, sem cratera. Medidor ilustrativo +15 Fúria.
- Shift 0,20 s, 560 px/s = 23,333 m/s, 4,667 m: corrida de ombro com faixa de calor, poeira e fagulhas. Sem cratera.
- Passiva Fúria: medidor ilustrativo de acúmulo ao bater/apanhar; rampas artísticas de emissividade, não cálculo de dano.
- R 0,45 s de impacto, 6,25 m, transformação 8 segundos: morph original, ruptura magmática e ações ilustrativas transformadas (B1,B2,Q,E,Shift), retorno pelo clipe colosso_volta. As marteladas transformadas ampliam a onda de choque conforme raio de 4,05/4,725 m e arco 120/150°.
A coreografia do R é um roteiro de demonstração, não partida nem simulação real de dano. Medidores passiva/E/R são demonstrativos. Animações são retimadas na fase de impacto para a prévia, sem editar arquivos GLB ou balanceamento.

## Componentes
- assets/brom/efeitos/v5/terreno_fraturavel.tscn/gd, shaders/magnus_v5/solo.gdshader e terreno_fraturado_lava.gdshader: recorte geométrico real do piso de teste, células Voronoi irregulares, magma, restauração espacial por noise.
- rastro_martelo.tscn/gd, rastro_martelo.gdshader: fita gerada a partir de 41 amostras do osso martelo, com follow-through no golpe horizontal.
- kit_secundarios.tscn/gd: ondas de pressão e choque, trilhas da Avalanche, brasa de corpo e fagulhas/dust. shaders/magnus_v5/onda_pressao, avalanche_faixa e brasa_corpo.
- impacto_terreno.tscn/gd: detritos e brasas MultiMesh, poeira, luz.
- demo.gd: orquestração temporal e câmera. Execute `res://ferramentas/magnus_vfx_v5/demo.tscn` (F6).
Captura: godot --path . --fixed-fps 25 --resolution 960x540 res://ferramentas/magnus_vfx_v5/demo.tscn -- --capture --out=/caminho. Para amostras escuras: --test --dark. --key=E (ou B1/B2/Q/SHIFT/PASSIVA/R) isola um trecho.

## Limites
A malha de piso realmente recortada é do cenário de teste plano, não a arena jogável: a versão de produção exige chunks locais, tratamento de alturas, biomas, impactos sobrepostos, cache/pooling e perfil multiplayer. A geometria não modifica colisão, navegação ou dano. Integração: arena3d/vfx_piloto_3d.gd chama impacto e kit nos eventos reais shockwave, martelada grande, rugido, colosso e avalanche, com limite de 6 nós simultâneos. Sem alteração de rede, dano ou balanceamento. Nenhuma medida de FPS do jogo alegada.

## Etapa de produção (pendente)
- Adaptar o recorte para chunks de malha visual locais, alturas e materiais de bioma; suportar múltiplos impactos simultâneos e restauração independente.
- Conectar os componentes aos eventos existentes de Brom em vfx_piloto_3d.gd / vfx_camadas_3d.gd, sem duplicar camadas antigas; usar os dados reais do evento e animações do herói.
- Testar Godot 4.7, partida multiplayer, rede, custos de geometria e overdraw antes de ativar os efeitos.
