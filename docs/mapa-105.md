# Mapa 105 m com respiro (issue #201)

## Estado real conferido na Latest build-469
- Jogavel era 76x76 m: 38x38 celulas de 2 m em arena_definitiva.json, 168 pecas.
- balance.json dizia mapa_lado_m 104, mas nenhum runtime lia esse campo.
- Camera 60 graus, largura 32 m, zoom +-10%; fog/visao raio 13,2 m.
- Zona aprovada: fracao 0,85 da diagonal, fases ate 0 em 90 s. Nao mudou.
- Spawns FFA ate +-34 m, times +-31 m; dash 3,5-5,2 m; travessia alvo 15-24 s.

## Novo mapa
- 105x105 m jogavel: grade 52x52, celula 2,019 m, respiro de 14,5 m por lado.
- Posicoes aprovadas escaladas por 105/76 com snap de 0,5 m; rotas, gargalos e
  cobertura validados por ferramentas/mapa/valida.py (BFS spawn/loot ao centro).
- Arena flutuante: cenario externo afastado, borda organica do terreno.
- Quadrantes: noroeste jardim, nordeste gelo, sudoeste deserto, sudeste lava.
- Centro com anel e marco_anel nos quatro gargalos.
- Props modulares separados em portugues no kit: arvore_jardim, cogumelo_jardim,
  pedra_musgo, arbusto_jardim, cristal_gelo, pinheiro_neve, pedra_gelo,
  arbusto_gelo, cacto_deserto, costela_deserto, pedra_areia, arbusto_deserto,
  obelisco_lava, pedra_vulcanica, cristal_lava, arbusto_lava, marco_anel.
- Estilo: chunky handpainted, manchas grandes, fundo dessaturado 15-35,
  acento saturado 65-85, sombra macia, skill como ponto saturado.
  Identidade propria: nenhum asset ou mapa de Albion copiado.
- Referencias anexadas na issue e versionadas em docs/referencias/mapa-105/.

## Prova
- ferramentas/prova_mapa_105.gd: mapa inteiro e cada quadrante a 60 graus,
  centro/anel/marco; GIF de partida montado dos quadros da prova.
- Teste: ferramentas/testes/teste_mapa_105.gd na suite ferramentas/testar.gd.
